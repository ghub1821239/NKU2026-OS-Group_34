# Lab6 功能模块一：调度器框架准备与代码更新



## 任务一：更新进程控制块初始化


【prompt】

阅读当前 RISC-V uCore Lab6 工程中的进程控制块定义、调度框架和数据结构接口。在 `//lab6 function1-1 YOUR CODE update alloc_proc` 对应位置，为新分配的进程控制块初始化 `rq`、`run_link`、`time_slice`、`lab6_run_pool`、`lab6_stride` 和 `lab6_priority`。

【rely】

1. `code/kern/process/proc.h` 中的 `struct proc_struct` 和 `PROC_UNINIT`。
2. `code/libs/list.h` 中的 `list_init()`，用于建立独立的循环双向链表节点。
3. `code/libs/skew_heap.h` 中的 `skew_heap_init()`，用于初始化内嵌斜堆节点。
4. `code/kern/process/proc.c` 中原有的 PCB 分配与初始化逻辑，以及 `lab6_set_priority()` 对输入优先级为 0 时的处理。
5. `code/kern/schedule/sched.h` 和 `code/kern/schedule/sched.c` 中的运行队列与时间片配置。

【guarantee】

- 将新增初始化限定在 `alloc_proc()` 的分配成功分支，保留前序实验对其他 PCB 字段的初始化和原有返回逻辑。
- 保持函数签名和调用方式。进程创建阶段只初始化调度字段，入队与时间片分配由调度器负责。
- 在现有 `lab6` 工作区中完成修改，保留已有改动，留待人工审阅后统一提交。
- 执行 `git diff --check` 和 `make -C code obj/kern/process/proc.o`，汇报实际结果。

【specification】

**Pre-Condition：**

- `alloc_proc()` 已尝试通过 `kmalloc()` 分配 PCB。仅在返回的 `proc` 非空时访问其字段。

**Post-Condition**

1. `proc->rq = NULL`，表示新进程尚无关联的运行队列。
2. 调用 `list_init(&proc->run_link)`，使 `prev` 和 `next` 指向节点自身，建立合法的未入队状态。
3. `proc->time_slice = 0`，有效时间片留待调度器分配。
4. 调用 `skew_heap_init(&proc->lab6_run_pool)`，使节点的 `parent`、`left` 和 `right` 均为空。
5. `proc->lab6_stride = 0`，将 Stride 累计值设为零。
6. `proc->lab6_priority = 1`，沿用本地 `lab6_set_priority()` 将输入 0 归一为 1 的权重约定。
7. 分配成功时返回完成初始化的 PCB，分配失败时按原有逻辑返回 `NULL`。

## 任务二：更新时钟中断处理

目标函数：`void interrupt_handler(struct trapframe *tf)`  
目标文件：`code/kern/trap/trap.c`

【prompt】

阅读本地的中断分发、时钟驱动和调度框架，在 `//lab6 function1-2 YOUR CODE update interrupt_handler` 对应位置更新 `IRQ_S_TIMER` 路径。保留已有的时钟重新设置和节拍计数。将原先每次节拍直接设置 `current->need_resched` 的逻辑改为在 `current` 非空时调用 `sched_class_proc_tick(current)`。添加简洁的中文注释，说明时钟持续触发的要求和调度框架接收节拍的条件。

【rely】

1. `code/kern/trap/trap.h` 中的 `struct trapframe`，以及 `code/kern/trap/trap.c` 中原有的 `IRQ_S_TIMER` 判定。
2. 时钟驱动提供的 `clock_set_next_event()` 和全局节拍计数 `ticks`。
3. `code/kern/process/proc.h` 中的 `current` 与 `idleproc`，以及 `code/kern/process/proc.c` 中的 `cpu_idle()`。
4. `code/kern/schedule/sched.h` 和 `code/kern/schedule/sched.c` 中的 `sched_class_proc_tick()` 与调度类的 `proc_tick` 回调。
5. `code/kern/init/init.c` 中 `sched_init()`、`proc_init()`、`clock_init()`、`intr_enable()` 的调用顺序，以及 `trap()` 中的重新调度检查。

【guarantee】

- 将源代码改动限定在 `interrupt_handler()` 的时钟中断路径。保留原有的中断原因判定、其他中断与异常处理逻辑，以及已经定稿的任务一代码。
- 通过统一接口传递时钟节拍。具体时间片计算和重新调度请求由调度框架及其调度类处理，`interrupt_handler()` 中无需内嵌算法或直接调用 `schedule()`。
- 执行 `git diff --check`、`make -C code obj/kern/trap/trap.o`，并尝试完整构建。按实际结果汇报目标文件编译和内核链接状态，将调度模块的集成问题留在其各自的任务范围内。
- 使用原有 `lab6` 工作区，留待人工审阅后统一提交。

【specification】

**Pre-Condition：**

- `tf` 指向有效的中断帧，并且该中断已被识别为 `IRQ_S_TIMER`。
- 正常启动流程在开启中断前已初始化调度器、进程管理和时钟。节拍入口仍需检查 `current` 是否为空。

**Post-Condition**

1. 每次进入该时钟中断路径，调用一次 `clock_set_next_event()`，然后将 `ticks` 增加一次。
2. `current` 非空时，调用一次 `sched_class_proc_tick(current)`。通用框架处理空闲进程的调度请求，并将普通进程的节拍交给当前调度类的 `proc_tick` 回调。
3. `current` 为空时，仍安排下一次时钟事件并记录本次节拍，跳过调度节拍调用。
4. 调度请求仍在原有位置检查。来自用户态的中断在 `trap()` 返回路径中检查 `need_resched`，空闲进程则由 `cpu_idle()` 循环检查该标志。


