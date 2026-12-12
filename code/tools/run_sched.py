#!/usr/bin/env python3
"""在临时目录中回放调度负载、启动用户程序，可选运行原版 make grade。"""
import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import time

SOURCE = Path(__file__).resolve().parents[1]
POLICIES = ("stride", "rr", "cfs", "fifo", "sjf", "hrrn", "priority")
BENCH = re.compile(r"\[bench\] (\w+) (\w+) n=(\d+) response=(\d+) wait=(\d+) "
                   r"turnaround=(\d+) switches=(\d+) order=(\d+)")


def copy_source(dest):
    shutil.copytree(SOURCE, dest, ignore=shutil.ignore_patterns(
        "obj", "bin", "__pycache__", ".gdb.in", ".qemu.out", "*.log"))


def make(tree, log, *targets):
    with log.open("w") as out:
        subprocess.run(["make", *targets], cwd=tree, check=True,
                       stdout=out, stderr=subprocess.STDOUT, timeout=120)


def boot(tree, qemu, log, policy):
    cmd = [qemu, "-machine", "virt", "-nographic", "-bios", "default",
           "-kernel", "bin/ucore.img", "-monitor", "none"]
    with log.open("w") as out:
        proc = subprocess.Popen(cmd, cwd=tree, stdout=out, stderr=subprocess.STDOUT)
        try:
            deadline = time.monotonic() + 30
            while time.monotonic() < deadline:
                text = log.read_text(errors="replace")
                if "panic at" in text or proc.poll() is not None:
                    break
                if "init check memory pass." in text:
                    name = "RR" if policy == "rr" else policy
                    if f"sched class: {name}_scheduler" not in text:
                        raise RuntimeError(f"{policy} 调度器未生效，详见 {log}")
                    return text
                time.sleep(0.05)
            raise RuntimeError(f"内核异常、提前退出或超时，详见 {log}\n{text[-1200:]}")
        finally:
            proc.terminate()
            proc.wait(timeout=5)


def replay(work, qemu):
    tree = work / "replay"
    copy_source(tree)
    shutil.copy2(tree / "tools/test_sched.c", tree / "kern/schedule/test_sched.c")
    init = tree / "kern/init/init.c"
    src = init.read_text()
    if src.count("sched_init();") != 1:
        raise RuntimeError("无法唯一定位 sched_init()")
    init.write_text("extern void test_sched(void);\n" + src.replace(
        "sched_init();", "sched_init();\n    test_sched();"))
    make(tree, work / "build-replay.log", "-j4", "SCHED=stride", "build-exit")
    text = boot(tree, qemu, work / "replay.log", "stride")
    rows = BENCH.findall(text)
    expected = {(case, p) for case in ("batch", "arrival", "weighted") for p in POLICIES}
    actual = {(case, name.split("_")[0].lower()) for case, name, *_ in rows}
    if (len(rows) != len(expected) or actual != expected or "[sched test] PASS" not in text
            or text.count("[share]") != 2 or "[priority share]" not in text):
        raise RuntimeError("回放结果不完整，详见 replay.log")
    print("负载      策略               平均响应  平均等待  平均周转  切换  首次运行顺序")
    for case, name, n, resp, wait, turn, switches, order in rows:
        avg = [int(total) / int(n) for total in (resp, wait, turn)]
        print(f"{case:9} {name:19} {avg[0]:7.2f} {avg[1]:9.2f} {avg[2]:9.2f} {switches:>5}  {order}")
    for line in text.splitlines():
        if line.startswith(("[share]", "[priority share]", "[sched test]")):
            print(line)


def user_tests(work, qemu):
    tree = work / "normal"
    copy_source(tree)
    for policy in POLICIES:
        # priority 用共同截止时间，非抢占策略改用含 yield 和 wait 的 exit 验证。
        program = "priority" if policy in ("stride", "rr", "cfs") else "exit"
        make(tree, work / f"build-{policy}.log", "-j4", f"SCHED={policy}", f"build-{program}")
        log = work / f"{policy}.log"
        text = boot(tree, qemu, log, policy)
        if program == "priority":
            acc = [int(v) for v in re.findall(r"main: pid \d+, acc (\d+),", text)]
            if len(acc) != 5 or min(acc) <= 0 or "main: wait pids over" not in text:
                raise RuntimeError(f"priority 数据不完整，详见 {log}")
            shares = [round(100 * v / sum(acc), 2) for v in acc]
            print(f"{policy} priority: acc={acc} 工作量占比(%)={shares}")
        elif "exit pass." not in text:
            raise RuntimeError(f"exit 失败，详见 {log}")
        else:
            print(f"{policy} exit: PASS")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--qemu", default=os.environ.get("QEMU", "qemu-system-riscv64"))
    parser.add_argument("--grade", action="store_true", help="另在独立副本中运行 make grade")
    args = parser.parse_args()
    qemu = shutil.which(args.qemu)
    if not qemu:
        parser.error("请用 --qemu 指定 qemu-system-riscv64 路径")
    qemu = str(Path(qemu).resolve())
    work = Path(tempfile.mkdtemp(prefix="lab6-check-"))
    print(f"构建与日志目录 {work}", flush=True)
    try:
        replay(work, qemu)
        user_tests(work, qemu)
        if args.grade:
            tree = work / "official"
            copy_source(tree)
            log = work / "grade.log"
            make(tree, log, "grade", "SCHED=stride", f"QEMU={qemu}", f"GRADE_TMP={work}/grading")
            score = log.read_text()
            print(score, end="")
            if "Total Score: 60/60" not in score:
                raise RuntimeError(f"未通过原版评分，详见 {log}")
        # 摘录串口中与评测有关的原始行，省略启动横幅和调试监视器提示。
        with (work / "results.log").open("w") as out:
            for name in ("replay", *POLICIES):
                print(f"--- {name} ---", file=out)
                for line in (work / f"{name}.log").read_text(errors="replace").splitlines():
                    if line.startswith(("[bench]", "[share]", "[priority share]", "[sched test]",
                                        "sched class:", "kernel_execve:", "main: pid ", "sched result:",
                                        "exit pass.", "init check memory pass.")):
                        print(line, file=out)
            if args.grade:
                print("--- make grade ---", file=out)
                out.write(score)
    except subprocess.CalledProcessError as error:
        raise SystemExit(f"{error}，请检查 {work} 中的编译与评分日志") from error


if __name__ == "__main__":
    main()
