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


# 功能模块二：Round Robin

## 2.1 static void RR_init(struct run_queue *rq);
```md
[prompt]
你需要完成kern/schedule/default_sched.c 中static void RR_init(struct run_queue *rq);函数的实现，这个函数负责 Round Robin 算法的队列初始化功能。你只需要完成此函数相关的定义，除此之外不要更改其他文件、添加/修改其他的函数接口。
[rely]
参考sched.h 中的 struct run_queue 这个结构体，里面一些参数需要用到；
list.h 中的 list_init()（把哨兵头节点初始化成空循环双向链表）；
sched.c 中的 sched_init()（看调用方在调 RR_init 之前已经做了什么）。
[guarantee]
如果像时间片那个已经之前赋值过，就不应该再清零了；
只补全这一个 init 函数，其他部分不做修改和新增
[specification]
post-condition:
调用 list_init(&(rq->run_list))，使 rq->run_list 成为合法的空循环双向链表（prev、next 均指向自身，list_empty(&(rq->run_list)) 为真）、rq->proc_num == 0、rq->max_time_slice 保持调用前的值不变
```

## 2.2 RR_enqueue & RR_dequeue
```md
[prompt]
你需要完成kern/schedule/default_sched.c 中RR_enqueue和RR_dequeue两个函数的实现，这两个函数主要负责维护可运行的进程。
[rely]
code/kern/schedule/sched.h 中的 struct run_queue：
    list_entry_t run_list：运行队列的循环双向链表哨兵头
    unsigned int proc_num：当前在队列中排队的进程数量
    int max_time_slice：单次允许分配的最大时间片
code/kern/process/proc.h 中的 struct proc_struct：
    list_entry_t run_link：进程挂入运行队列用的内嵌链表节点
    struct run_queue *rq：记录该进程当前归属的运行队列
code/libs/list.h 中的循环双向链表辅助函数：
    list_add_before()、list_del_init()。
[guarantee]
你只需要完成函数相关的定义，除此之外不要更改其他文件、添加/修改其他的函数接口。
[specification] 
Post-Condition：
1. RR_enqueue(rq, proc)：
先用 list_empty 看一下，防止重复进入
调用 list_add_before将 proc->run_link 插入队列尾部
若 proc->time_slice <= 0 || proc->time_slice > rq->max_time_slice，将 proc->time_slice 设为 rq->max_time_slice；若原本在 1 到 rq->max_time_slice 之间，则保持不变。
设置 proc->rq = rq，并将 rq->proc_num 加 1。
2. RR_dequeue(rq, proc)：
用 list_empty 校验该进程确实属于当前运行队列。
调用 list_del_init(&(proc->run_link))，将 proc->run_link 从链表中摘除并重新初始化为孤立节点，使出队后 list_empty(&(proc->run_link)) 重新为真。
将 rq->proc_num - 1。
```

## 2.3 RR_pick_next
```md
[prompt]
你需要完成kern/schedule/default_sched.c 中RR_pick_next函数的实现，主要是负责选择队首的可运行进程返回指针的
[rely]
sched.h 的 struct run_queue（run_list）
proc.h 的 struct proc_struct（run_link）与宏 le2proc(le, member)
list.h 的 list_next()（以及可选的 list_empty()）
[guarantee]
你只需要完成函数相关的定义，除此之外不要更改其他文件、添加/修改其他的函数接口。
然后RR_pick_next 是只读操作，只返回队首进程指针，不会做任何增减操作
[specification]
Post-Condition：
如果 run_link 为空那么就需要返回一个NULL，得让那边知道目前没有进程了，需要切换到 idleproc
如果不为空正常的话那就拿出来队首的 le = list_next(&(rq->run_list))，返回 le2proc(le, run_link)
```

## 2.4 RR_proc_tick
```md
[prompt]
你需要完成kern/schedule/default_sched.c 中RR_proc_tick函数的实现，主要是负责消耗当前进程的时间片，如果时间片为 0 那就需要让他让出来 cpu
[rely]
proc.h 中 struct proc_struct 的 int time_slice 和 volatile bool need_resched。
sched.h 的 proc_tick 回调签名，以及 sched.c 中 sched_class_proc_tick()
[guarantee]
你只需要完成函数相关的定义，除此之外不要更改其他文件、添加/修改其他的函数接口。
[specification]
ost-Condition：
若 proc->time_slice > 0，将 proc->time_slice - 1
扣减后若 proc->time_slice <= 0（或 == 0），将 proc->need_resched 置为 1，从而让他能够让出 cpu
```

# 功能模块三：Stride Scheduling（黄国天，2411557）

## 3.1 斜堆、步长与时间片

【prompt】

在 `code/kern/schedule/default_sched_stride.c` 的模块三标记处实现 `proc_stride_comp_f`、`stride_init`、`stride_enqueue`、`stride_dequeue`、`stride_pick_next`、`stride_proc_tick`。将五个调度回调绑定到 `stride_sched_class`，名称为 `stride_scheduler`。用中文注释说明回绕比较和选中进程后的记账时机。

【rely】

参考 `sched.h` 的队列与调度类、`proc.h` 的 PCB 和 `le2proc`、`libs/skew_heap.h` 的斜堆操作、`tools/test_lab6.c` 的接口断言。斜堆的比较参数是内嵌节点，合并时用返回值是否等于 `-1` 判断先后。

【guarantee】

保留 `//lab6 function3 2411557`，保持已有接口。斜堆由运行队列持有，进程提供节点。调度类只选人和记账，上层负责出队与切换。

【specification】

**Pre-Condition**

PCB 已初始化。调度框架在关中断期间操作队列，每次选中后紧接着对该进程调用一次出队。

**Post-Condition**

1. 初始化链表、空堆和计数，保留正的时间片上限，非正时补为 `MAX_TIME_SLICE`。入队检查重复，保留有效剩余时间片，越界或耗尽才重置。插入和删除均接收返回的新堆根，同步 `proc_num` 与 `proc->rq`，出队后清理节点。
2. 两个 `uint32_t` 累计值先做无符号减法，再按有符号 32 位差值判序，返回 -1、0、1。取正的 `BIG_STRIDE < 2^31`，解释活跃进程累计值跨度须小于半个计数周期。考虑新建、长时间阻塞后重新入队的基准，正常轮转保留累计值。
3. 空堆返回 `NULL`。非空选堆顶，每次选中只增加一次步长。权重 0 按 1 计算，`BIG_STRIDE / 权重` 的整数商至少取 1。选中时保持队列人数不变。
4. 每个 tick 只扣一次正的剩余时间片，耗尽时置 `need_resched`，由统一出口调度。

## 3.2 接通调度框架

【prompt】

核对当前分支的实际调用路径，补齐从启动、唤醒、时钟中断到切换进程的链路。默认选 Stride 并启动 `priority`，支持通过 Make 选择 RR、Stride 和扩展策略。

【rely】

查看 `kern/schedule/sched.c`、`default_sched.c`、`default_sched.h`、`kern/process/proc.c` 的 `user_main`、`Makefile` 的 `build-%` 和原评分单测。

【guarantee】

保留模块一、二已有代码与署名，仅补必要的衔接。保持 `TEST` 指定程序优先，保留原有编译参数和评分入口。

【specification】

**Pre-Condition**

原分支的 `schedule()` 仍扫描 `proc_list`，RR 已实现五个回调，缺少导出的调度类，单测会传入清零的队列。

**Post-Condition**

1. 绑定 `default_sched_class`，名称为 `RR_scheduler`。RR 初始化仅在时间片上限非正时设默认值，出队后解除进程对队列的归属。
2. `schedule()` 关中断并清除重调度标记，将仍可运行的非空闲进程重新入队，调用 `pick_next` 并将选中者出队。空队列回退到 `idleproc`。保留运行次数统计、按需切换和中断状态恢复。
3. `sched_init()` 打印实际调度类。说明切换算法的构建命令，避免沿用上一种策略的目标文件。
4. 评分时优先使用原交叉 GDB。找不到该工具时可在 Makefile 中回退到 `gdb-multiarch bin/kernel`，让调试器从内核 ELF 识别架构。保留命令行 `GDB=` 覆盖能力。

# Challenge 1：基本调度算法与对照实验

【prompt】

在同一调度框架下增加 FIFO、非抢占 SJF、最高响应比优先 HRRN 和静态优先级调度。共用链表操作，分别实现选人和节拍规则。

【rely】

复用运行队列、`run_link`、`lab6_priority` 和系统节拍。普通进程由 `alloc_proc()` 清零初始化。测试可预设一次 CPU 执行段的预计长度。

【guarantee】

沿用五个调度回调。SJF 和 HRRN 使用独立的预计执行时长字段，普通进程缺少估计时给出正的默认值或依据历史估计。保持原优先级接口语义。

【specification】

**Pre-Condition**

候选进程已就绪，同等条件按入队先后选择。允许任务分批到达。

**Post-Condition**

1. FIFO 取队首，SJF 取预计时长最小者，HRRN 取 `(等待时间 + 预计时长) / 预计时长` 最大者。用足够宽的整数交叉相乘比较，等待时间从本次入队开始累计。这三种策略运行至退出、阻塞或主动让出。
2. 静态优先级策略优先选权重大的进程，同优先级按时间片轮转。所有算法都能处理空队列、单进程和重复调度，出入队后节点、归属和计数一致。

# Challenge 2：简化 CFS

【prompt】

在 uCore 中实现按实际运行时间和权重分配 CPU 的简化 CFS，记录每个进程的虚拟运行时间，优先运行累计虚拟时间最少的进程。

【rely】

复用 `sched_class` 的节拍与入队回调、进程权重和运行队列。可添加 64 位虚拟时间和队列基准字段。

【guarantee】

仅在该调度类内部实现公平性规则。说明队列组织方式、抢占粒度及与完整 Linux CFS 的区别。

【specification】

**Pre-Condition**

新进程的虚拟时间初始为零，队列维护单调不降的最小虚拟时间基准。

**Post-Condition**

1. 每实际运行一个 tick 才按权重反比增加虚拟时间，使用整数定点计算，处理零权重和舍入为零的情况。
2. 结合运行中和排队进程推进基准。新建或唤醒进程的虚拟时间至少为当前基准，保留更大的已有值。
3. 选择最小虚拟时间者，在规定的调度粒度上请求重调度，空队列返回 `NULL`。

# 模块三与 Challenge 验证

【prompt】

在 `code/tools/` 编写独立的测试脚本。在临时副本构建测试内核，用 QEMU 调用上述七种调度类的真实回调进行确定性负载回放。另用正式内核运行原版 `priority.c`，执行 `make grade`。给出命令、原始结果、指标和适用场景。

【rely】

使用 `code/tools/test_lab6.c`、`code/tools/grade.sh` 的验收条件、`code/user/priority.c` 的五个子进程及各调度类接口。

【guarantee】

保持原评分脚本、单测和 `priority.c` 不变。测试代码独立于正常启动路径，失败时明确报告。区分回放的逻辑 tick、QEMU 实际累计工作量和理论比例。

【specification】

**Pre-Condition**

各策略使用同一组到达时间、服务需求、预计时长和权重。每轮重建队列和 PCB。

**Post-Condition**

1. 断言空队列、单进程、时间片到期、出入队一致性、Stride 回绕及极端权重，检查各策略的关键选人顺序。用持续就绪的固定权重任务检验 Stride 与 CFS 长期份额。
2. 至少覆盖长短作业同时到达、分批到达和不同权重竞争。统计首次响应、等待、周转时间和进程切换次数，给出各指标口径，说明每种策略的取舍。
3. 对照 RR 与 Stride 的 `priority` 输出，记录各子进程 `acc` 和评分结果。解释相同初值、持续就绪且用满时间片时累计值跨度为何受最大步长约束，以及长期调度次数如何接近权重比例。只引用实际运行数据，记录复现的问题和修正方法。
