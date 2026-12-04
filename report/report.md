# Lab5 实验报告：用户程序

## 实验基本信息

| 项目 | 内容 |
| --- | --- |
| 小组 | 第 34 组 |
| 小组成员 | 焦宇堃、黄国天、徐夏茗 |
| 实验主题 | 用户进程、系统调用、进程生命周期与 Copy on Write |
| 代码基础 | 小组仓库 `lab5` 分支，在基线提交 `b02a0ff` 基础上完成 COW 扩展 |
| 验证日期 | 2026 年 12 月 4 日 |

### 小组分工

| 成员 | 负责模块 |
| --- | --- |
| 黄国天 | 功能模块二的进程初始化与 ELF 装载；两个 Challenge 的实现、分析与测试 |
| 焦宇堃 | 功能模块三的用户进程复制；功能模块四的退出、让出与终止流程 |
| 徐夏茗 | 用户态与内核态 Trap 返回、功能模块一的系统调用入口与分发，以及 `do_wait` 等待回收 |

## 一、实验目标与整体逻辑

Lab4 已经实现了内核线程的创建与调度。本次 Lab5 在此基础上引入独立的用户地址空间，让程序能够运行在 U 模式，并通过系统调用切入 S 模式请求内核服务。整体工作围绕用户进程启动、系统调用、进程复制和退出回收四条主线展开。

完整的启动链路对应 [init.c](../code/kern/init/init.c) 与 [proc.c](../code/kern/process/proc.c)：

```text
entry.S → kern_init
  → pmm_init：物理页、内核页表与内核动态分配器
  → idt_init：Trap 入口，允许内核访问用户数据
  → vmm_init：地址空间区域管理检查
  → proc_init：建立 idleproc，创建 initproc
  → clock_init、intr_enable → cpu_idle → schedule
  → init_main：创建运行 user_main 的内核线程
  → user_main → kernel_execve → do_execve → load_icode
  → 设置用户页表、用户栈和 trapframe
  → forkrets → __trapret → sret → 用户程序
```

用户进程跑起来之后，运行时的系统调用与进程管理按下面的流程流转：

```text
用户库 → ecall → __alltraps → trap → exception_handler
       → syscall → sys_* → do_* → 恢复上下文 → sret

fork：创建子进程 → 加入进程树 → 唤醒并等待调度
exit：释放用户地址空间 → 僵尸态 → 唤醒父进程
wait：取得退出码 → 摘除子进程 → 释放内核栈和 PCB
```

## 二、实验环境与 AI 使用

| 项目 | 配置 |
| --- | --- |
| 系统 | Ubuntu 22.04.5 LTS，x86_64 |
| 目标平台 | QEMU virt，RISC-V RV64，128 MiB RAM |
| 编译器 | riscv64-unknown-elf-gcc 10.2.0 |
| 模拟器与固件 | QEMU 4.1.1，OpenSBI v0.4 |
| 调试与构建 | GDB / gdb-multiarch 12.1，GNU Make 4.3 |

AI 工具使用情况记录如下：

| 成员 | AI 工具 | 模型 | 使用环节 |
| --- | --- | --- | --- |
| 黄国天 | Codex | GPT-6 系列 | Challenge 提示词、COW 实现、测试与错误定位和报告整理 |
| 焦宇堃 | Claude Code | DeepSeek-V4-Flash | 功能模块三（`copy_mm`、`copy_thread`、`do_fork`、`dup_mmap`、`copy_range`）、功能模块四（`do_exit`、`do_yield`、`do_kill`）的提示词、代码实现与QEMU调试 |
| 徐夏茗 | Claude Code | DeepSeek-V4-Flash | Trap 双向返回（`RESTORE_ALL`）、功能模块一（`exception_handler`、`syscall` 分发）及 `do_wait` 等待回收的提示词、代码实现 |

各模块的提示词保存在 [prompt.md](prompt.md)。实际开发时先根据已有接口和预期行为定好约束，生成代码后再结合源码和测试用例逐项核对执行路径、权限检查与内存回收。

## 三、核心功能与实现

### 3.1 前置升级：用户态与内核态的 Trap 返回

相关实现位于 [trapentry.S](../code/kern/trap/trapentry.S)。进入 Trap 时，`SAVE_ALL` 先交换 `sp` 和 `sscratch`。若异常来自用户态，就换出预先存好的内核栈顶；若来自内核态，`sscratch` 原值为零，继续沿用当前内核栈。接着在栈上保存 32 个通用寄存器和 4 个 CSR 组成 `trapframe`，并把 `sscratch` 清零。

返回时，`RESTORE_ALL` 检查栈帧中的 `sstatus.SPP`。如果目标是用户态，就先把退栈后的内核栈顶存回 `sscratch`，留给下次用户态陷入时切栈；如果是返回内核态则跳过这一步。随后依次恢复 `sstatus`、`sepc` 和其余通用寄存器，最后才恢复 `sp`，交由 `sret` 完成特权级切换。

`__alltraps` 把当前栈指针作为参数 `a0` 传给 C 语言的 `trap` 函数，处理完后再统一走 `__trapret` 返回。

### 3.2 功能模块一：系统调用入口与分发

这部分涉及 [用户库 syscall.c](../code/user/libs/syscall.c)、[trap.c](../code/kern/trap/trap.c) 和 [内核 syscall.c](../code/kern/syscall/syscall.c)。系统调用约定用 `a0` 传调用号，`a1` 到 `a5` 传参数，返回值也写回 `a0`。

`exception_handler` 捕获到来自用户态的 `CAUSE_USER_ECALL` 后，先将 `tf->epc` 加 4 跳过这条 4 字节的 `ecall` 指令，再调用 `syscall` 进行分发。

`syscall` 从当前 `trapframe` 读取编号和参数，检查调用号未越界且分发表对应项非空后，转交给对应的 `sys_*` 处理，非法调用号则返回 `-E_INVAL`。其中 `sys_exit`、`sys_fork`、`sys_wait`、`sys_exec` 等直接转发给对应的 `do_*` 函数，`sys_getpid` 返回当前进程 PID，`sys_putc` 调用字符输出接口。

[trap.c](../code/kern/trap/trap.c) 中的 `trap` 在处理期间会把本次栈帧临时挂到 `current->tf`，结束时再恢复原值。返回用户态前还会检查 `PF_EXITING` 和 `need_resched`，按需触发进程退出或重新调度。

### 3.3 功能模块二：创建并装载第一个用户进程

核心逻辑在 [proc.c](../code/kern/process/proc.c)。`alloc_proc` 在原有初始化基础上把 Lab5 新增的退出码、等待状态和父子兄弟指针一并清零，初始状态设为 `PROC_UNINIT`。

`proc_init` 建立 0 号 `idleproc` 和 1 号 `initproc`。`init_main` 启动过渡内核线程 `user_main` 后循环调用 `do_wait` 回收用户进程。`user_main` 选中嵌入内核镜像的用户程序，经由 `kernel_execve` 和 `do_execve` 调入 `load_icode` 完成 ELF 装载：

1. 校验 ELF 头、目标架构与程序头表范围，创建新的 `mm` 和根页表。
2. 遍历每个 `PT_LOAD` 段建立 VMA，按段权限配置用户态 PTE，逐页分配物理页、清零并拷贝文件内容，文件长度之外的部分保留为零作为 BSS。
3. 校验入口地址位于带可执行权限的 VMA 内，建立用户栈并在底部预留一页保护页。
4. 等新地址空间全部建好后再切换 `satp`、刷新 TLB 并释放旧 `mm`；如果中途出错，只清理新建的资源，不影响原有现场。
5. 设置 `tf->epc` 为程序入口、用户 `sp` 为 `USTACKTOP`，清 `SPP` 和 `SIE` 并置 `SPIE`，最后执行 `fence.i` 保证指令缓存一致。

`kernel_execve` 装载完成后调用 `forkrets(current->tf)`，切到新构造好的 `trapframe` 并通过 `sret` 真正进入用户态。

### 3.4 功能模块三：复制用户进程

实现分布在 [proc.c](../code/kern/process/proc.c)、[vmm.c](../code/kern/mm/vmm.c) 和 [pmm.c](../code/kern/mm/pmm.c)。

`do_fork` 依次分配 PCB、内核栈、地址空间和上下文现场，再在关中断保护下分配 PID、挂入哈希表与进程树，最后唤醒子进程。任一步骤失败都会按逆序释放前面申请的资源。

`copy_mm` 对内核线程直接跳过，带 `CLONE_VM` 时共享父进程 `mm`，普通 `fork` 则新建独立的 `mm` 和根页表，通过 `dup_mmap` 复制 VMA 与页表映射。

`copy_thread` 把父进程的 `trapframe` 拷到子进程内核栈顶，将子进程的 `a0` 设为 0，并让 `context.ra` 指向 `forkret`。这样父进程收到子进程 PID，子进程被调度上 CPU 后从同一位置返回 0。

基础版本中 `copy_range` 会直接为每一页分配新物理页并拷贝内容；完成 Challenge 一后，普通 `fork` 改为共享只读 COW 页，对外仍然保持独立的地址空间行为。

### 3.5 功能模块四：退出、等待、让出与终止

位于 [proc.c](../code/kern/process/proc.c)，配合 [sched.c](../code/kern/schedule/sched.c) 完成调度。

| 函数 | 核心行为 |
| --- | --- |
| `do_exit` | 切回内核页表，递减 `mm` 引用并在归零时释放；记录退出码、置为僵尸态，唤醒等待中的父进程，将遗留子进程过继给 `initproc`，最后调度切走 |
| `do_wait` | 查找匹配的子进程；找到僵尸子进程后先写回退出码，再从哈希表和进程树摘除并释放内核栈与 PCB；有活子进程则睡眠等待，无匹配项返回错误 |
| `do_yield` | 将 `need_resched` 置 1，在返回用户态前让出 CPU |
| `do_kill` | 给目标进程打上 `PF_EXITING` 标记，若处于可中断睡眠则立刻唤醒，由其在安全出口调用 `do_exit` |

`do_exit` 不会释放自身的内核栈和 PCB，而是留到父进程 `do_wait` 时统一回收，保证退出路径能一直在当前内核栈上跑完。`do_wait` 写回退出码时通过支持 COW 的 `copy_to_user` 完成，若写入失败则保留僵尸进程状态。

## 四、Spec 与 Prompt 设计

完整提示词见 [prompt.md](prompt.md)。每个模块都按 `prompt`、`rely`、`guarantee`、`specification` 四个字段组织，分别交代目标、依赖接口、允许改动的范围以及验收条件。

| 对应章节 | Spec 关注重点 |
| --- | --- |
| 第 0 节：Trap 返回升级 | 栈帧布局一致，区分 U/S 返回路径，最后恢复 `sp`，正确维护 `sscratch` |
| 第 1 节：系统调用 | 寄存器传参约定，`epc += 4`，分发表边界与空槽校验，返回值写回 `a0` |
| 第 2 节：首个用户进程 | ELF 边界与权限检查、栈底保护页、成功后切页表、失败清理及首次 `sret` |
| 第 3 节：fork | PCB、内核栈与地址空间复制，父子返回值区分，失败逆序回收 |
| 第 4 节：进程控制 | 退出与等待配对、孤儿进程过继、kill 延迟退出及 yield 调度触发 |
| 第 5 节：COW | 权限与引用计数维护、单引用原地恢复、内核写入适配、失败回滚与测试 |
| 第 6 节：双 GDB 调试 | 区分宿主机 QEMU 与客户机状态，验证 `ecall`/`sret` 前后变化与 TCG 链路 |

提示词中第 3 节先按基础实验要求实现整页拷贝，第 5 节再在此基础上切换为写时复制。

## 五、扩展练习 Challenge

### 5.1 Copy on Write

这里利用 Sv39 页表项的软件保留位定义 `PTE_COW = 0x100`。普通 `fork` 时依然为子进程建独立的 VMA 和页表，但不再立刻复制物理页，而是让父子共享原有物理页并增加引用计数。对于原本可写的私有页，父子双方页表都清掉 `PTE_W` 并置上 `PTE_COW`；原本只读的代码和常量页继续保持纯只读共享。

```text
fork → do_fork → copy_mm → dup_mmap → copy_range
     → 建立共享映射、增加引用、修改父子权限并刷新 TLB

写用户页 → store page fault → exception_handler → cow_resolve
         → 检查权限 → 多引用时复制，单引用时恢复可写 → 重试原指令
```

改动集中在 [mmu.h](../code/kern/mm/mmu.h) 的标志定义、[pmm.c](../code/kern/mm/pmm.c) 的共享映射与页表清理、[vmm.c](../code/kern/mm/vmm.c) 的 `cow_resolve` 与 `copy_to_user`，以及 [trap.c](../code/kern/trap/trap.c) 的写缺页分发。`copy_range` 保留了原有的 `share` 参数语义：`share=0` 走私有 COW，`share=1` 维持显式共享，`CLONE_VM` 继续共享同一份 `mm`。

#### 页面状态转换

VMA 的 `VM_WRITE` 记录该区域逻辑上是否可写，PTE 的 `PTE_W` 决定硬件当前是否放行写操作。合法的 COW 页满足 `VM_WRITE=1`、`PTE_W=0`、`PTE_COW=1`。下表中 `ref` 表示物理页引用计数。

| 当前状态 | 触发操作 | 转换结果 |
| --- | --- | --- |
| 独占可写：`ref=1, W=1, COW=0` | 私有 fork | 父子共享，`ref=2`；双方变为 `W=0, COW=1` |
| 共享 COW：`ref≥2, W=0, COW=1` | 再次 fork | 原物理页引用数加 1，新映射保持只读 COW |
| 共享 COW | 某个进程写入 | 写方获得内容相同的新页，`ref=1, W=1, COW=0`；原页引用数减 1 |
| 共享 COW | 其他进程退出或解除映射 | 原页引用数减 1，剩余映射继续保留 COW |
| 单引用 COW：`ref=1, W=0, COW=1` | 唯一持有者写入 | 原页清 COW 并恢复可写，不再申请新页 |
| 真正只读：`W=0, COW=0` | 写入 | 拒绝处理，用户进程按异常路径退出 |
| 任意有效映射 | 解除最后一个引用 | 清映射并失效 TLB，引用数归零后释放物理页 |
| 共享 COW | 分配新页失败 | 返回 `-E_NO_MEM`，原 PTE、引用数和页内容保持不变 |

#### 权限检查与失败处理

`cow_resolve` 先调用 `user_mem_check` 核对用户地址范围、VMA 写权限和栈保护页，再检查叶表项的 `V/U/R/COW` 位。真正只读段、未映射地址或已撤销写权限的 VMA 都会直接拒绝。分离成功后不修改 `tf->epc`，让刚才触发缺页的写指令重新执行即可。

内核向用户缓冲区写数据时同样必须处理 COW。`copy_to_user` 按页重新检查当前权限与映射，需要分离时先调 `cow_resolve`，再往最新物理页对应的内核虚拟地址写入。`do_wait` 也通过该接口写回退出码；如果写入失败，就保留僵尸进程供父进程后续重试。内核态直接解引用合法用户 COW 地址触发的写缺页，同样交由 `cow_resolve` 恢复。

修改页表项时严格按“更新 PTE → 编译器屏障 → 失效 TLB → 回收旧页”的顺序执行，并在单 hart 下通过关中断保护检查、复制与替换过程。若 `fork` 中途因内存不足失败，已建立的子映射会由清理路径回收，父进程里已改过的页暂留单引用 COW 状态，下次写入时原地恢复可写即可。

#### Dirty COW 类问题的模拟与修复

根据 [Dirty COW 公开说明](https://dirtycow.ninja/)，CVE-2016-5195 的根源是 Linux COW 路径中的竞争条件，导致受保护的只读私有映射被意外改写。[Linux 原始修复提交](https://github.com/torvalds/linux/commit/19be0eaffa3ac7d8eb6784ad9bdbc7d67ed8e619) 引入了 `FOLL_COW` 标志，并结合当前 PTE 状态重新判断写访问是否仍然有效。

由于 uCore 没有 Linux 的文件页缓存、`madvise` 和 `/proc/self/mem`，本实验无法完整复现 CVE-2016-5195 的全链路利用，而是把问题聚焦到“缓存旧页指针与 COW 映射变化脱节”这一核心风险上，在 [test_cow.c](../code/tools/test_cow.c) 中构造了确定性交错测试：

1. 父子进程共享物理页 A，测试代码提前记下父映射对应的旧 `Page *`。
2. 父进程触发 COW 分离，页表改指向新物理页 B，子进程继续使用页 A。
3. 模拟一个未重新查表的错误写入路径，仍沿旧指针写入页 A，结果子进程数据遭到污染，而父进程页 B 反而没变。
4. 在相同状态下换成修复后的 `copy_to_user`，每次写入前在临界区内重新核对当前 VMA 和 PTE，结果只更新父进程的页 B，子进程页 A 保持不变；额外测试也验证了撤销 VMA 写权限后写入会被拒绝。

测试套件包含内核态状态与失败注入测试 [test_cow.c](../code/tools/test_cow.c)、用户态隔离测试 [cowtest.c](../code/user/cowtest.c) 以及只读段写入测试 [cowreadonly.c](../code/user/cowreadonly.c)，具体命令与结果见第八节。

### 5.2 用户程序的预加载

本实验中用户程序进入内存并运行的过程可以分为三个阶段：

1. **编译链接阶段**，[Makefile](../code/Makefile) 先编出 `USER_BINS`，再通过链接选项 `--format=binary $(USER_BINS)` 把用户 ELF 直接作为二进制数据嵌进内核镜像，生成对应的 `_binary_obj___user_*_out_start` 和 `_size` 符号，最后经 `objcopy` 输出 `ucore.img`。这一步结束后，镜像还在宿主机磁盘上。
2. **QEMU 启动阶段**，`-device loader,file=bin/ucore.img,addr=0x80200000` 把整个 `ucore.img` 载入模拟物理内存。嵌在其中的用户 ELF 随之进入内存，因此早在 `exec` 执行前，ELF 原始字节就已经驻留在内核镜像里了。
3. **进程装载阶段**，[proc.c](../code/kern/process/proc.c) 中的 `user_main` 通过 `KERNEL_EXECVE` 或测试宏拿到对应 ELF 的起始地址和长度，依次调用 `kernel_execve → do_execve → load_icode` 解析程序头、分配用户物理页、拷贝各段、清零 BSS 并建好用户栈，最后经 `sret` 切入用户态执行。

一般操作系统通常从文件系统读取可执行文件，并结合按需分页在访问时才逐步调入内容。本实验采用预置镜像并一次性装载，主要是为了绕开磁盘驱动、文件系统和缺页换入等前置依赖，集中精力完成用户态切换与进程管理框架；相应的代价是镜像体积变大，每次修改用户程序都需要重新打包内核镜像。

## 六、分支任务：双 GDB 调试系统调用与返回

### 6.1 调试方法与实测结果

在临时构建目录中编译 `hello`，用宿主机 GDB 启动带调试信息的 QEMU，同时用 `gdb-multiarch` 连接客户机调试端口。宿主机侧用来观察 QEMU 源码和模拟 CPU 状态，客户机侧加载内核与用户程序符号来跟踪 RISC-V 指令流。

构建与启动宿主机 GDB 的命令如下：

```bash
make build-hello
gdb --args /home/huang/OS/tools/qemu-4.1.1/riscv64-softmmu/qemu-system-riscv64 \
    -machine virt -nographic -bios default \
    -device loader,file=bin/ucore.img,addr=0x80200000 -S -gdb tcp::1237
```

宿主机 GDB 在 `trans_ecall`、`trans_sret`、`riscv_cpu_do_interrupt` 和 `helper_sret` 下断点，并按客户机 PC、特权级和返回地址做条件过滤后运行。客户机侧通过以下命令接入并加载两份符号表：

```gdb
file bin/kernel
set architecture riscv:rv64
target remote localhost:1237
add-symbol-file obj/__user_hello.out
```

由于用户库和内核里都有名为 `syscall` 的函数，下断点时结合反汇编地址和源文件名进行区分，分别在用户态 `ecall`、`__alltraps`、内核 `syscall`、`sret` 以及用户返回地址设置硬件断点。

下面记录的是 `hello` 输出字符 `H` 时发起的 `SYS_putc` 系统调用全过程：

| 观察点 | 实测状态 |
| --- | --- |
| 用户态 `ecall` 前 | `pc=0x8000a2`，`a0=30`，`a1=0x48`，用户 `sp=0x7ffffe60` |
| 到达 `__alltraps` | `pc=0xffffffffc0200d44`，`scause=8`，`sepc=0x8000a2`，QEMU 中 `priv=1` |
| 进入内核 `syscall` | `current->tf->epc=0x8000a6`，调用号和字符参数仍为 `30`、`0x48` |
| 执行 `sret` 前 | `pc=0xffffffffc0200e0a`，`sepc=0x8000a6`，`sscratch` 保存内核栈顶，`sp` 已切回用户栈 |
| 返回用户态 | `pc=0x8000a6`，`sp=0x7ffffe60`，`a0=0`；QEMU 中 `priv=0` |

完整调试记录保存在 [gdb-guest.log](records/gdb-guest.log) 和 [gdb-qemu.log](records/gdb-qemu.log)。

### 6.2 QEMU 的处理路径与 TCG 机制

在 QEMU 4.1.1 中，`target/riscv/insn_trans/trans_privileged.inc.c` 的 `trans_ecall` 调用 `generate_exception`，把这条指令翻译成在运行时抛出异常的 TCG 操作。等生成的宿主机代码执行到此处时，会通过异常处理主循环进入 `target/riscv/cpu_helper.c` 的 `riscv_cpu_do_interrupt`。

`riscv_cpu_do_interrupt` 根据当前特权级确定异常号为 8，并检查委托寄存器 `medeleg`。实测 `medeleg=0xb109`，用户态 `ecall` 对应位为 1，因此异常被委托到 S 模式处理：QEMU 将原 PC 写入 `sepc`、异常号写入 `scause`、更新 `sstatus`，把 PC 设为 `stvec` 并将特权级切到 S 态。

返回路径上，`trans_sret` 会生成对 `target/riscv/op_helper.c` 中 `helper_sret` 的调用。运行时 `helper_sret` 检查权限并依据 `SPP`、`SPIE` 恢复特权级和中断使能，返回 `sepc` 的值，再由生成的宿主机代码写回客户机 PC。

从整个过程可以清楚看到 TCG 的两阶段划分：`trans_*` 发生在指令翻译阶段，负责把 RISC-V 指令转成中间操作并编译为宿主机机器码；`helper_*` 则是在运行时由生成代码调用的辅助函数。宿主机 GDB 调用栈里出现的 `code_gen_buffer` 就是动态生成的机器码缓存区。这与 Lab2 调试地址翻译时看到的执行框架一致，只是当时重点观察的是访存触发的页表查询路径。

## 七、实现与调试中遇到的问题

### 7.1 失败 fork 暴露的页表回收遗漏

在写 COW 失败注入测试时，我们故意在不同叶页表下创建两个 VMA 并限制空闲页数量，让子进程在 `fork` 中途失败。测试中页面数据和引用计数都正常，但清理结束后系统总空闲页数少了一页。

排查发现问题出在原有的 `exit_range`：它判断一张中间页目录能否释放时，只扫描了当前 VMA 覆盖的那几个目录项，忽略了同一页目录里还挂着其他 VMA 的页表。修改为检查整张目录的全部 512 项，且严格做到先清目录项、失效 TLB 再释放页表页后，内存泄漏消失，失败注入测试全部通过。

### 7.2 内核写入路径的 COW 适配

内核通过直接映射区往物理页写数据时，不会经过用户页表的硬件写保护位。如果 `copy_to_user` 或 `do_wait` 直接拿物理页地址去写，就会静默改写父子共享的 COW 页。因此改为逐页校验并先触发 `cow_resolve` 分离，同时在 `do_wait` 写回退出码失败时保留僵尸进程，避免子进程状态丢失。

### 7.3 跨特权级调试的细节

调试中遇到两个与 QEMU 4.1.1 相关的现象：

1. 客户机停在用户态时直接用 GDB 读 S 模式 CSR 会返回 `E14`，只能等执行流进入内核入口后再读，或者切到宿主机 GDB 直接查看模拟 CPU 结构体。
2. 在用户态 `ecall` 处直接 `si` 单步时，GDB 会直接跨过整个陷入过程停在返回后的用户指令上；改用分阶段硬件断点才完整抓到进入内核和返回前后的现场。另外，`helper_sret` 刚返回时 QEMU 里的 `env->pc` 还是旧的 `sret` 地址，要等后续生成的宿主机代码把返回值写回 PC 后，客户机断点才能看到 `0x8000a6`。

## 八、测试方法与结果

执行以下命令运行新增的 COW 测试并回归原评分项：

```bash
cd /home/huang/OS/lab5/code
python3 tools/run_challenges.py --grade \
    --qemu /home/huang/OS/tools/qemu-4.1.1/riscv64-softmmu/qemu-system-riscv64
```

脚本会在临时目录副本中编译、注入内核 COW 测试用例并跑完原有评分流程，不改动仓库原有的评分脚本。

| 验证内容 | 结果与记录 |
| --- | --- |
| 原评分中的进程创建、系统调用与控制断言，以及 13 个用户程序 | `make grade`：**130/130**，见 [grade.log](records/grade.log) |
| 共享 PPN、引用数、权限、分配失败、失败 fork、隔离模拟及内存回收 | 内核 COW 断言全部通过 |
| 用户态写故障、栈与全局区隔离、嵌套及重复 fork、waitpid 写入 | `cowtest pass.`，见 [cowtest.log](records/cowtest.log) |
| 对真正只读段的非法写入 | `cowreadonly pass.`，见 [cowreadonly.log](records/cowreadonly.log) |
| 内核直接写合法用户 COW 页 | `S-mode store fault and retry: PASS` |
| 双 GDB 观察 `ecall`、`sret`、TCG 翻译和运行时处理 | 记录完整 U → S → U 往返，见第六节 |

详细测试汇总见 [result.json](records/result.json)。源码中原先的 `YOUR CODE` 标记已替换为成员学号，新增的 Challenge 代码统一以 `lab5 challenge 2411557` 标出。

## 九、重要知识点与 OS 原理的联系

### 9.1 本实验涉及的三个核心知识点

| 知识点 | OS 原理与本实验的对应 |
| --- | --- |
| 特权级与系统调用 | 操作系统通过受控陷入入口向用户提供服务；本实验用 `ecall`、Trap 栈帧与系统调用分发表落盘，同时对用户传入的指针做合法性检查 |
| 地址空间与 COW | 进程间逻辑上拥有独立地址空间，物理内存则可按需延迟复制；本实验把 VMA 权限、PTE 写保护、缺页异常处理和物理页引用计数串联起来 |
| 进程生命周期与同步 | 退出、等待与唤醒需要协同配合；本实验用僵尸态暂存退出码，由父进程 `do_wait` 完成最终回收，孤儿进程交由 `initproc` 兜底 |

### 9.2 OS 原理中重要但本实验尚未实现的部分

1. **完整的文件系统与按需装载**：目前用户程序直接嵌在内核镜像里并一次性拷入物理页，还没实现从磁盘文件系统读取可执行文件和缺页时按需调入。
2. **页面置换与交换**：目前 COW 申请物理页失败只能直接报错返回，缺少内存紧张时的页面回收与换出机制。
3. **多核并发同步**：目前单核下靠开关中断就能保护页表和引用计数，真正的 SMP 内核还需要细粒度页表锁、原子引用计数和跨核 TLB 刷新的 IPI 机制。

## 十、AI 使用说明与经验总结

这次用 AI 辅助开发最明显的体会是，先把接口边界和验收条件写清楚，比直接让它生成整段代码省心得多。写 COW 时提前把权限位、引用计数变化、异常返回地址和失败回滚列成明确约束，生成完代码对着逐条核对，很快就能发现遗漏。

另一个收获是不能只看程序能不能跑通 `make grade`。比如普通测试根本不会触发半途内存耗尽，正是专门补了失败注入和 PPN/引用计数直检用例，才把原代码 `exit_range` 里藏着的跨 VMA 页表泄漏挖了出来；做 Dirty COW 模拟时也一样，把竞态拆成确定性步骤后，内核写入路径为什么必须实时重查页表就一目了然了。

双 GDB 调试虽然搭环境麻烦，但对照着把用户程序、内核和 QEMU 三个层面拆开看，亲眼看到 `trans_ecall`、`riscv_cpu_do_interrupt`、`helper_sret` 和 `sepc` 一步步对上号，比单纯看教材和源码对系统调用和 TCG 的理解扎实很多。