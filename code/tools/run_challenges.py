#!/usr/bin/env python3
"""Build and test Lab5 COW in temporary trees, leaving tracked build files alone."""
import argparse
import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import tempfile
import time


def copy_code(source, dest):
    shutil.copytree(source, dest, ignore=shutil.ignore_patterns(
        'bin', 'obj', '__pycache__', '.qemu.out', '.gdb.in'))


def run_command(cmd, cwd, env, log, timeout=180):
    with log.open('w') as output:
        proc = subprocess.Popen(cmd, cwd=cwd, env=env, stdout=output,
                                stderr=subprocess.STDOUT, start_new_session=True)
        try:
            rc = proc.wait(timeout=timeout)
        finally:
            try:
                os.killpg(proc.pid, signal.SIGTERM)
            except ProcessLookupError:
                pass
            proc.wait(timeout=5)
    if rc:
        raise RuntimeError(f'{cmd} failed; see {log}\n' + log.read_text(errors='replace')[-4000:])


def boot(qemu, code, log, sentinel):
    cmd = [str(qemu), '-machine', 'virt', '-nographic', '-bios', 'default',
           '-device', 'loader,file=bin/ucore.img,addr=0x80200000', '-monitor', 'none']
    with log.open('w') as output:
        proc = subprocess.Popen(cmd, cwd=code, stdout=output, stderr=subprocess.STDOUT,
                                start_new_session=True)
        try:
            deadline = time.monotonic() + 30
            while time.monotonic() < deadline:
                text = log.read_text(errors='replace')
                if 'kernel panic at' in text or 'user panic at' in text:
                    raise RuntimeError(f'kernel/user assertion failed: {log}\n{text[-3500:]}')
                if (sentinel in text and '[COW kernel] ALL PASS' in text
                        and '[COW kernel] S-mode store fault and retry: PASS' in text
                        and 'init check memory pass.' in text):
                    return
                if proc.poll() is not None:
                    break
                time.sleep(0.05)
            raise RuntimeError(f'boot timed out or exited: {log}\n' + log.read_text(errors='replace')[-3500:])
        finally:
            try:
                os.killpg(proc.pid, signal.SIGTERM)
            except ProcessLookupError:
                pass
            proc.wait(timeout=5)


def main():
    source = Path(__file__).resolve().parent.parent
    local_qemu = source.parent.parent / 'tools/qemu-4.1.1/riscv64-softmmu/qemu-system-riscv64'
    default_qemu = str(local_qemu) if local_qemu.is_file() else shutil.which('qemu-system-riscv64')
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--qemu', default=default_qemu)
    parser.add_argument('--grade', action='store_true', help='also run the unchanged official make grade')
    parser.add_argument('--output', type=Path, help='new directory for builds and logs')
    args = parser.parse_args()
    if not args.qemu:
        parser.error('pass --qemu /path/to/qemu-system-riscv64')
    qemu = Path(args.qemu).resolve()
    work = args.output or Path(tempfile.mkdtemp(prefix='lab5-challenges-'))
    work.mkdir(parents=True, exist_ok=True)
    code = work / 'code'
    if code.exists():
        parser.error(f'{code} already exists; choose a new output directory')
    print(f'Builds and logs: {work}', flush=True)
    copy_code(source, code)
    shutil.copy2(source / 'tools/test_cow.c', code / 'kern/mm/test_cow.c')
    init = code / 'kern/init/init.c'
    text = init.read_text()
    assert text.count('vmm_init();') == 1
    text = 'extern void check_cow(void);\n' + text.replace('vmm_init();', 'vmm_init();\n    check_cow();', 1)
    init.write_text(text)
    proc_source = code / 'kern/process/proc.c'
    text = proc_source.read_text()
    anchor = 'static int init_main(void *arg)\n{'
    assert text.count(anchor) == 1
    text = 'extern void check_cow_kernel_fault(void);\n' + text.replace(
        anchor, anchor + '\n    check_cow_kernel_fault();', 1)
    proc_source.write_text(text)
    env = os.environ.copy()
    env['PATH'] = str(qemu.parent) + os.pathsep + env['PATH']
    results = {'qemu': str(qemu), 'tests': {}}
    try:
        for name in ['cowtest', 'cowreadonly']:
            run_command(['make', '-j2', 'build-' + name], code, env, work / f'build-{name}.log')
            boot(qemu, code, work / f'{name}.log', name + ' pass.')
            results['tests'][name] = 'PASS'
            print(f'{name}: PASS (kernel assertions + user-mode test)', flush=True)
        if args.grade:
            grade_source = work / 'grade-source'
            copy_code(source, grade_source)
            wrapper = work / 'gdb-rv64'
            wrapper.write_text('#!/bin/sh\nexec gdb-multiarch -ex "set architecture riscv:rv64" '
                               '-ex "file bin/kernel" "$@"\n')
            wrapper.chmod(0o755)
            run_command(['make', 'grade', 'GDB=' + str(wrapper),
                         'GRADE_TMP=' + str(work / 'official-grade')],
                        grade_source, env, work / 'grade.log', timeout=300)
            score = [line for line in (work / 'grade.log').read_text().splitlines()
                     if line.startswith('Total Score:')]
            assert score
            results['grade'] = score[-1]
            print(score[-1], flush=True)
        results['status'] = 'PASS'
    except Exception as error:
        results['status'] = 'FAIL'
        results['error'] = str(error)
        print(str(error), flush=True)
    (work / 'result.json').write_text(json.dumps(results, indent=2))
    return 0 if results['status'] == 'PASS' else 1


if __name__ == '__main__':
    raise SystemExit(main())
