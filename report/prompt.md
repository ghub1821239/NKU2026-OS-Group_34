# 0. 前置升级：支持用户态 / 内核态双向异常返回

## 0.1 .macro RESTORE_ALL(kern/trap/trapentry.S)

```markdown
【prompt】
在原 Lab3 的 kern/trap/trapentry.S 中 .macro RESTORE_ALL 宏基础上进行扩充，使其支持用户态和内核态双向异常返回。先读栈帧里的 sstatus 和 sepc，看 sstatus 的 SSTATUS_SPP 位：如果准备回用户态（SPP == 0），就把退栈后的内核栈顶（sp + 36 * REGBYTES）存回 sscratch，方便下次用户态进异常时切回内核栈；如果是回内核态就跳过这一步。之后恢复 sstatus、sepc 和通用寄存器，最后再恢复 x2（sp）。除此之外不要修改其他文件或已有接口。
【rely】
同文件上方的 SAVE_ALL 宏（进异常时用 csrrw sp, sscratch, sp 切栈）；trap.h 的 struct trapframe 布局；riscv.h 的 SSTATUS_SPP 等；
【guarantee】
只更新 kern/trap/trapentry.S 中的 .macro RESTORE_ALL 宏，其他代码和文件不做修改。
【specification】
post-condition:
1. 先从栈上读出 sstatus 和 sepc，根据 SSTATUS_SPP 区分目标特权级：回 U 态时把 sp + 36*REGBYTES 写进 sscratch，回 S 态不动 sscratch；
2. 恢复 sstatus、sepc 和除 x2 外的全部通用寄存器，最后一步再 LOAD x2 恢复栈指针。
```

# 1. 用户态系统调用功能

## 1.1 void exception_handler(struct trapframe *tf);(kern/trap/trap.c)

```markdown
【prompt】
更新 kern/trap/trap.c 中的 void exception_handler(struct trapframe *tf); 函数。目的就是区分是不是用户态发来的系统调用（CAUSE_USER_ECALL），如果是就把返回地址 epc 加 4 跳过 ecall，再调 syscall() 处理并返回；如果是其他异常，就先打印 trapframe，用户态引起的直接杀掉当前进程，内核态引起的直接 panic 停机。除此之外不要修改其他文件或已有函数接口。
【rely】
trap.h 的 struct trapframe、trap_in_kernel、print_trapframe；riscv.h 的 CAUSE_USER_ECALL；syscall.h 的 syscall；proc.h 的 current、do_exit 等；
【guarantee】
只更新 kern/trap/trap.c 中的 void exception_handler(struct trapframe *tf); 函数，不修改其他已有函数和文件。
【specification】
post-condition:
1. 若是用户态发来的 CAUSE_USER_ECALL：先把 tf->epc += 4，再调用 syscall() 后直接返回；
2. 异常分支：其他异常先 print_trapframe(tf)；来自用户态且 current 非空就调 do_exit(-E_KILLED) 终止当前进程，来自内核态则 panic 报错。
```

## 1.2 void syscall(void); & static int sys_*(uint64_t arg[]);(kern/syscall/syscall.c)

```markdown
【prompt】
补全 kern/syscall/syscall.c 中 //lab5 function1 YOUR CODE 处的 9 个 sys_* 函数（sys_exit、sys_fork、sys_wait、sys_exec、sys_yield、sys_kill、sys_getpid、sys_putc、sys_pgdir）以及 void syscall(void)。目的就是从 current->tf->gpr 里拿 a0 的系统调用号和 a1~a5 的参数，检查编号没越界且分发表对应项非空后调对应的 sys_*，再把返回值写回 a0 带回用户态；非法编号返回 -E_INVAL。除此之外不要修改其他文件或已有接口。
【rely】
unistd.h 的系统调用号宏；本文件已有的 syscalls[] 表与 NUM_SYSCALLS；proc.h 的 current 及各 do_* 接口；cputchar、print_pgdir 等；
【guarantee】
只在 kern/syscall/syscall.c 实现 9 个 sys_* 和 syscall()（含必要前置声明），保留原有 syscalls[] 表，不修改其他无关文件或接口。
【specification】
post-condition:
1. syscall() 从 current->tf->gpr 取 a0 为 num、a1~a5 为 args；同时检查 num < NUM_SYSCALLS（防越界）和 syscalls[num] 非空（防不连续编号的空槽位空指针），合法则调 syscalls[num](args) 并把返回值写回 r->a0，否则写回 -E_INVAL；
2. sys_fork 直接传 (0, current->tf->gpr.sp, current->tf) 给 do_fork；sys_getpid 返回 current->pid；sys_putc 调 cputchar 返回 0；sys_pgdir 调 print_pgdir 返回 0；其余转发给对应 do_*。
```

# 2. 创建加载第一个用户进程功能

## 2.1 alloc_proc & kernel_thread 更新(kern/process/proc.c)

```markdown
【prompt】
更新 kern/process/proc.c 中的 alloc_proc 和 kernel_thread。alloc_proc 在 Lab4 基础上把 Lab5 新增的 wait_state、exit_code 和父子兄弟指针（cptr/yptr/optr）一起清零初始化；kernel_thread 构造临时 trapframe 时把 tf.status 的 SSTATUS_SPP 和 SSTATUS_SPIE 置 1、SSTATUS_SIE 清 0，让新建内核线程经 sret 进 kernel_thread_entry 后保持在 S 态并开中断，再带 CLONE_VM 调 do_fork。除此之外不要修改其他文件或已有接口。
【rely】
proc.h 的 struct proc_struct、CLONE_VM、do_fork；pmm.h 的 boot_pgdir_pa；trap.h 的 struct trapframe；riscv.h 的 SSTATUS_SPP、SSTATUS_SPIE 等；
【guarantee】
只更新 kern/process/proc.c 中的 alloc_proc 和 kernel_thread，其他函数和文件不做修改。
【specification】
post-condition:
1. alloc_proc 分配失败返回 NULL；成功时 pid=-1、state=PROC_UNINIT、pgdir=boot_pgdir_pa，其余新增状态和亲属指针均初始化为 0/NULL；
2. kernel_thread 配好 s0=fn、s1=arg、epc=kernel_thread_entry 和 S 态开中断的 status 后，调用 do_fork(clone_flags | CLONE_VM, 0, &tf) 并返回结果。
```

## 2.2 init_main / user_main / kernel_execve / do_execve / load_icode(kern/process/proc.c)

```markdown
【prompt】
在 kern/process/proc.c 补全 init_main、user_main、kernel_execve、do_execve、load_icode（以及辅助的 activate_mm、load_segment）。整体就是让 1 号线程 init_main 创建过渡内核线程 user_main 并循环 do_wait 等待所有用户进程退出；user_main 通过 KERNEL_EXECVE / KERNEL_EXECVE2 调 kernel_execve；kernel_execve 调 do_execve 加载 ELF 后用 forkrets(current->tf) 切进用户态；load_icode 校验 ELF 头、建新 mm 和根页表、把各 PT_LOAD 段映射到用户区并拷入数据、检查入口地址合法、建带底部保护页的用户栈，全部成功后再切换新 mm 并释放旧 mm，最后把 trapframe 配成返回 U 态开中断的状态。除此之外不要修改其他文件或已有接口。
【rely】
proc.h 的 current、kernel_thread、do_wait、set_proc_name、KERNEL_EXECVE 宏；vmm.h 的 mm_struct、vma_struct、mm_create、mm_map、find_vma、copy_from_user、user_mem_check；pmm.h 的 setup_pgdir、pgdir_alloc_page、lsatp、flush_tlb、boot_pgdir_pa；elf.h 的 elfhdr、proghdr；trapentry.S 的 forkrets 等；
【guarantee】
只在 kern/process/proc.c 对应 function2 留空处实现上述函数，不改动其他文件和已有接口。
【specification】
post-condition:
1. load_icode：校验 ELF 头合法；每个 PT_LOAD 段必须在 [USERBASE, USERTOP) 内，可写段按 RISC-V Sv39 要求同时置 PTE_R | PTE_W，逐页清零再拷文件段（多出的部分作为 .bss 留 0）；入口 elf.e_entry 必须落在带 VM_EXEC 的 VMA 且 2 字节对齐；建立带底部保护页的用户栈；全部成功后再 activate_mm 切页表并销毁旧 mm（中途失败只清新建的 mm，不破坏旧现场）；最后把 tf->epc 设成入口、tf->gpr.sp 设成 USTACKTOP、tf->status 清 SSTATUS_SPP/SIE 并置 SSTATUS_SPIE，执行 fence.i；
2. do_execve 校验用户参数后调 load_icode，成功再更新进程名；kernel_execve 关中断调 do_execve，成功后用 forkrets(current->tf) 切入 U 态；
3. user_main 按是否定义 TEST 宏加载对应用户程序；init_main 循环 do_wait(0, NULL) 回收全部用户进程，检查进程数和进程树完整后打印退出与内存检查通过信息并进 kmonitor。
```

## 2.3 int do_wait(int pid, int *code_store);(kern/process/proc.c)

```markdown
【prompt】
在 kern/process/proc.c 实现 int do_wait(int pid, int *code_store);。目的是等待指定 pid（pid == 0 表示任意子进程）退出：如果找到已经是 PROC_ZOMBIE 的子进程，就把它的 exit_code 拷给 code_store，然后依次从哈希表、全局链表和父子兄弟树摘除，再释放它的内核栈和 PCB；如果子进程还活着就把自己置为 PROC_SLEEPING 和 WT_CHILD 调 schedule() 睡觉，等被唤醒后再重新扫；如果没有匹配的子进程就返回 -E_BAD_PROC。除此之外不要修改其他文件或已有接口。
【rely】
proc.h 的 current、PROC_SLEEPING、PROC_ZOMBIE、WT_CHILD、PF_EXITING、do_exit；proc.c 已有的 unhash_proc、remove_links、put_kstack；vmm.h 的 user_mem_check；sched.h 的 schedule；kfree 等；
【guarantee】
只在 kern/process/proc.c 实现 do_wait，不修改其他文件和已有接口。
【specification】
post-condition:
1. pid < 0 返回 -E_BAD_PROC；code_store 非空时用 user_mem_check(..., 1) 校验该用户内存合法且可写，不合法返回 -E_INVAL；
2. 关中断下遍历 current->cptr 经 optr 串起的子进程链：碰到匹配的 PROC_ZOMBIE 子进程 p，先拷出 exit_code，再按 unhash_proc → remove_links → put_kstack → kfree 顺序回收并返回 0；
3. 找不到任何匹配子进程返回 -E_BAD_PROC；存在活子进程时若自己被标了 PF_EXITING 就调 do_exit(-E_KILLED)，否则设 PROC_SLEEPING / WT_CHILD 并 schedule()，醒来继续循环检查。
```

# 3. 复制用户进程功能

## 3.1 do_fork / copy_thread / copy_mm(kern/process/proc.c)

```markdown
【prompt】
更新 kern/process/proc.c 中的 copy_mm、copy_thread 和 do_fork（含清理用的 destroy_mm）。copy_mm 在 Lab4 基础上补齐用户空间复制：内核线程（current->mm == NULL）直接返回 0；带 CLONE_VM 共享父进程 mm；普通 fork 新建 mm 和根页表，在加锁保护下调 dup_mmap 复制用户地址空间，最后增加 mm 引用计数并配好 proc->mm 和 proc->pgdir。copy_thread 把 tf 拷到子进程内核栈顶，设 a0 = 0（让 fork 子进程返回 0）、sp 继承传入栈顶，context.ra 指 forkret。do_fork 检查进程上限、分配 PCB 和内核栈、调 copy_mm 和 copy_thread、关中断下分配 pid 并挂入哈希表与进程树，最后唤醒子进程并返回其 pid。除此之外不要修改其他文件或已有接口。
【rely】
proc.h 的 proc_struct、current、CLONE_VM；proc.c 已有的 alloc_proc、setup_kstack、setup_pgdir、get_pid、hash_proc、set_links、forkret；vmm.h 的 mm_create、lock_mm/unlock_mm、dup_mmap、mm_count_inc；sched.h 的 wakeup_proc 等；
【guarantee】
只在 kern/process/proc.c 对应 function3 留空处实现上述函数，不修改其他文件和已有接口。
【specification】
post-condition:
1. copy_mm：内核线程直接返回 0；不带 CLONE_VM 时新建 mm 与 pgdir 并调 dup_mmap，失败释放已分配资源；成功时 mm_count_inc 并设 proc->mm 与 proc->pgdir；
2. copy_thread：子进程 tf 放内核栈顶且 a0 = 0、sp 正确，context.ra = forkret、context.sp = proc->tf；
3. do_fork：关中断下完成 get_pid、hash_proc、set_links，唤醒新进程返回 pid；任一步失败按逆序释放内核栈与 PCB，不污染链表。
```

## 3.2 int dup_mmap(struct mm_struct *to, struct mm_struct *from);(kern/mm/vmm.c)

```markdown
【prompt】
在 kern/mm/vmm.c 实现 int dup_mmap(struct mm_struct *to, struct mm_struct *from);。遍历父进程 from->mmap_list 里的每个 vma，为子进程 to 建一份同范围同权限的 vma 并插入 to 的链表，再调用 copy_range 把该区间对应的物理页和页表映射复制到 to->pgdir。除此之外不要修改其他文件或已有接口。
【rely】
vmm.h 的 mm_struct、vma_struct、vma_create、insert_vma_struct；pmm.h 的 copy_range；list.h 的链表宏等；
【guarantee】
只在 kern/mm/vmm.c 实现 dup_mmap，不修改其他文件和已有接口。
【specification】
post-condition:
1. 依次为 from->mmap_list 中每个 vma 创建副本并 insert_vma_struct 到 to，vma_create 失败返回 -E_NO_MEM；
2. 对每个区间调 copy_range(to->pgdir, from->pgdir, vma->vm_start, vma->vm_end, 0)，失败直接返回错误码，全部成功返回 0。
```

## 3.3 int copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share);(kern/mm/pmm.c)

```markdown
【prompt】
在 kern/mm/pmm.c 实现 int copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share);。按页遍历 [start, end)，跳过父页表里没映射的空洞页（比如栈底保护页）；对每个有效页，share == 0 时分配新物理页并拷贝整页内容，然后保留原权限位（PTE_U/R/W/X）用 page_insert 映射到目标页表 to。除此之外不要修改其他文件或已有接口。
【rely】
pmm.h 的 get_page、alloc_page、free_page、page_insert、page2kva；mmu.h 的 PGSIZE 和 PTE 权限位等；
【guarantee】
只在 kern/mm/pmm.c 实现 copy_range，不修改其他文件和已有接口。
【specification】
post-condition:
1. 按 PGSIZE 遍历 [start, end)，get_page 为 NULL 直接 continue 跳过；
2. !share 时 alloc_page（失败返回 -E_NO_MEM）并拷贝整页内容；用原页 PTE 权限位调 page_insert 映射进 to，若映射失败且 !share 要 free_page(dst) 防止内存泄漏，全部完成返回 0。
```

# 4. 其余系统调用功能

## 4.1 int do_exit(int error_code);(kern/process/proc.c)

```markdown
【prompt】
在 kern/process/proc.c 实现 int do_exit(int error_code);。完成当前进程的退出善后：禁止 idleproc 和 initproc 退出；有用户空间 mm 时先 activate_mm(NULL) 切回内核页表，再减 mm 引用计数并在归 0 时销毁 mm；随后关中断写 exit_code、把自己设为 PROC_ZOMBIE、唤醒正在 WT_CHILD 等待的父进程，并把当前进程名下还没回收的所有子进程全部过继给 1 号 initproc（若有过继的子进程本身已是僵尸且 initproc 在等则补唤醒）；最后调 schedule() 永久切走。除此之外不要修改其他文件或已有接口。
【rely】
proc.h 的 current、idleproc、initproc、PROC_ZOMBIE、WT_CHILD；proc.c 已有的 activate_mm、destroy_mm；vmm.h 的 mm_count_dec；sched.h 的 wakeup_proc、schedule 等；
【guarantee】
只在 kern/process/proc.c 实现 do_exit，不释放自己的 kstack 和 proc_struct（留给父进程 do_wait 回收），不修改其他文件和已有接口。
【specification】
post-condition:
1. 断言 current != idleproc && current != initproc；
2. current->mm 非空时必须先 activate_mm(NULL) 再 mm_count_dec，归 0 才 destroy_mm；
3. 关中断下设 exit_code 与 PROC_ZOMBIE，若父进程在 WT_CHILD 则唤醒父进程；把 current->cptr 下全部子进程头插过继到 initproc->cptr 并维护 parent/optr/yptr，对已是 ZOMBIE 的过继子进程按需唤醒 initproc；
4. 调 schedule() 切走，后接 panic 兜底。
```

## 4.2 int do_yield(void); & int do_kill(int pid);(kern/process/proc.c)

```markdown
【prompt】
在 kern/process/proc.c 实现 int do_yield(void); 和 int do_kill(int pid);。do_yield 直接把 current->need_resched 置 1 返回 0；do_kill 在关中断下通过 find_proc(pid) 找目标进程，不能杀不存在的进程或 initproc，对活着且未打标的进程置上 PF_EXITING 标志，如果它在可中断睡眠（wait_state & WT_INTERRUPTED）就立刻唤醒，让它自己走到安全出口时调 do_exit 退出。除此之外不要修改其他文件或已有接口。
【rely】
proc.h 的 current、initproc、PROC_ZOMBIE、PF_EXITING、WT_INTERRUPTED；proc.c 已有的 find_proc；sched.h 的 wakeup_proc 等；
【guarantee】
只在 kern/process/proc.c 实现 do_yield 和 do_kill，不直接强拆目标内存，不修改其他文件和已有接口。
【specification】
post-condition:
1. do_yield 将 current->need_resched 置 1 并返回 0；
2. do_kill 在关中断下查找目标：不存在或是 initproc 返回 -E_INVAL；已是 PROC_ZOMBIE 或已有 PF_EXITING 返回 -E_KILLED；否则置 PF_EXITING，若 wait_state & WT_INTERRUPTED 则 wakeup_proc(proc)，恢复中断返回 0。
```

# 5. Challenge 一：Copy on Write

## 5.1 COW 共享、写缺页与内核写入

```markdown
【prompt】
在现有 Lab5 用户进程框架上实现写时复制 COW。普通 fork 时让父子共享用户物理页并增加引用计数，把父子页表里原本可写的映射清掉 PTE_W 并打上基于 Sv39 软件保留位的 PTE_COW 标志，同时刷新父进程 TLB，原本只读的代码和数据继续只读共享。新增 cow_resolve 接口供写缺页和内核写入复用，触发合法的 CAUSE_STORE_PAGE_FAULT 时按引用计数决定复制新页还是原地恢复可写，处理完保持 tf->epc 不变重试原指令。内核的 copy_to_user 和 do_wait 写回退出码也要先完成 COW 检查与分离。另外检查跨 VMA 回收页表的路径，确认整张中间页目录为空后再清目录项、刷 TLB 并释放页表页。除此之外不要修改其他无关文件或已有接口。
【rely】
kern/mm/mmu.h 的 PTE_SOFT、PTE_V、PTE_U、PTE_R、PTE_W、PTE_X、PTE_A、PTE_D；pmm.c 的 copy_range、get_pte、page_insert、page_remove_pte、tlb_invalidate；pmm.h 的物理页引用计数与地址转换；vmm.c 的 dup_mmap、find_vma、user_mem_check、copy_to_user；trap.c 的 exception_handler；trapframe 的 tval 和 epc；riscv.h 的 CAUSE_STORE_PAGE_FAULT；单 hart 下的 local_intr_save 和 local_intr_restore 等；
【guarantee】
修改集中在 mmu.h、pmm.c、vmm.c、vmm.h、trap.c 以及直接涉及用户内存写回的路径，保留 copy_range 的 share 参数语义和 CLONE_VM 共享 mm 行为，保持原有系统调用接口与进程管理逻辑不变。
【specification】
post-condition:
1. share 为 0 的私有 fork 直接建立共享映射并增加引用计数，父子可写页清 PTE_W、置 PTE_COW 并刷父进程 TLB，重复 fork 保留已有 COW 标志；share 为 1 保持显式共享，纯只读页继续保持只读映射；
2. cow_resolve 同时校验用户地址范围、VMA 的 VM_WRITE、栈保护页约束以及带 PTE_COW 的有效用户叶项；引用数大于 1 时申请新页拷贝并替换映射，等于 1 时原地清 COW 恢复可写，分配失败返回 -E_NO_MEM 且保持原 PTE、页内容与引用计数不变；
3. 用户态和内核态访问合法用户 COW 页引起的写缺页都能恢复并重试原指令，非法异常沿用原有终止进程或 panic 路径；
4. copy_to_user 逐页重新检查权限并完成 COW 分离，检查到写入期间全程关中断，每次通过当前物理页的内核映射写入；页表更新先于 TLB 失效、TLB 失效先于旧页回收，用编译器屏障保序；跨 VMA 清理页表时检查整张中间目录为空后再清目录项、刷 TLB 并回收，确保退出、exec、wait 及失败 fork 后空闲页数完全恢复。

```

## 5.2 COW 测试与 Dirty COW 类问题模拟

```markdown
【prompt】
给上面的 COW 实现补一套内核态和用户态测试，用来区分立即复制、错误共享和正确的写时复制，同时回归验证原有的 Lab5 系统调用和用户程序。再对照 Dirty COW 里权限检查和映射变化脱节的思路，在当前内核中写一个确定性交错测试，先模拟缓存旧共享页指针、经历 COW 分离后仍沿旧指针写入导致跨进程污染的现象，再验证实时重查映射的写入路径能够拦截这类问题，以及 VMA 撤销写权限后的拦截效果。所有测试加超时运行并保留实测日志。
【rely】
tools/grade.sh、tools/inject.py、user/exit.c、forktest.c；Page 引用计数、nr_free_pages、get_page、get_pte；mm_create、mm_map、dup_mmap、exit_mmap；cow_resolve、copy_to_user；fork、waitpid、yield、exit；QEMU 4.1.1 和 gdb-multiarch 等；
【guarantee】
新增独立的 tools/test_cow.c、用户态 COW 测试和运行脚本，测试钩子和故意构造的错误写入只放在临时源码副本与测试文件中，构建产物和日志输出到临时目录，不改动原有评分脚本和仓库已有文件。
【specification】
post-condition:
1. 内核测试直接检查父子 PPN 相同、引用计数增加、双方可写位清零以及只读页无 COW 标志，覆盖双向写入隔离、连续 fork、单引用恢复可写、重复恢复、空洞和保护页拦截、分配失败回滚及退出后的引用与空闲页恢复；
2. 用户测试实际触发写缺页，覆盖全局数据、用户栈、跨页写入、父子各自写入、嵌套 fork、waitpid 向 COW 页写回退出码，以及写只读段触发子进程终止；
3. 确定性交错测试复现旧共享页指针写入破坏隔离的现象，并验证实时重查当前映射的写入路径和 VMA 撤销写权限后的拦截回归；
4. 所有测试均设置超时，完整记录实际得分与通过日志，失败时保留日志定位修复。

```

## 5.3 COW 设计说明

```markdown
【prompt】
根据实际完成的 COW 代码和测试日志，在 report/report.md 的扩展练习部分写清 Challenge 一设计说明。主要写清代码改动点、权限与引用计数不变量、页面状态转换、失败回滚处理、Dirty COW 类问题的模拟与修复，并附上测试命令和实测结果。
【rely】
本次 COW 实现与测试文件、指导书 Challenge 要求、实际运行日志、Dirty COW 公开说明及对应的 Linux 原始修复提交等；
【guarantee】
使用简洁清晰的 Markdown 编写 report/report.md 的对应部分，保留小组原始提示词，代码引用指向仓库内实际可访问的路径。
【specification】
post-condition:
1. 梳理独占可写、共享只读 COW、单引用 COW、分离后独占可写、纯只读和释放等页面状态与触发条件，说明权限与引用计数不变量和分配失败时的处理流程；
2. 解释写缺页恢复时 tf->epc 保持不变的原因，以及内核写入路径同样需要处理 COW 的原因；
3. 说明本实验旧页指针交错模拟与真实 Linux Dirty COW 在文件页缓存、madvise、/proc/self/mem 等机制上的范围差异，附上测试命令与实测日志结果。

```

# 6. 分支任务：双 GDB 观察系统调用与返回

```markdown
【prompt】
用带调试信息的 QEMU 4.1.1 和宿主机、客户机双 GDB 观察 hello 程序的一次系统调用和返回。客户机 GDB 同时加载内核和用户 ELF 符号，在 ecall、Trap 入口、内核 syscall、sret 和用户返回点记录寄存器状态；宿主机 GDB 跟踪 QEMU 的翻译函数和运行时异常处理函数。最后结合源码与调用栈解释 TCG 动态执行机制，并整理实际调试中遇到的问题。
【rely】
make build-hello；bin/kernel、obj/__user_hello.out；trapentry.S、trap.c、kern/syscall/syscall.c、user/libs/syscall.c；QEMU 中 trans_privileged.inc.c 的 trans_ecall 和 trans_sret、translate.c 的 generate_exception、cpu_helper.c 的 riscv_cpu_do_interrupt、op_helper.c 的 helper_sret；GDB 条件断点、反汇编与返回断点等；
【guarantee】
在临时源码副本中构建和调试，不修改仓库业务代码和原有评分脚本；宿主机 GDB 启动 QEMU 后通过独立端口接入客户机 GDB，断点地址按本次反汇编确定，调试日志留档到报告 records 目录。
【specification】
post-condition:
1. 在同一次系统调用上实测记录 ecall 前的 PC、sp、a0、a1，进内核后的 sepc、scause，以及 sret 返回后的 PC、sp、a0 和模拟特权级，验证 epc 前移 4 字节、U 到 S 再回 U 的切换和返回值传递；
2. 解释异常委托条件、CSR 更新及用户栈与内核栈关系，区分翻译阶段的 trans_* 函数和运行阶段的 helper_* 函数；
3. 针对本机跨特权级单步或 CSR 读取受限等调试问题，用前后断点结合宿主机模拟器状态交叉验证，并对照实际调用栈说明动态生成代码的执行过程，联系 Lab2 地址翻译调试中的 TCG 框架。

```
