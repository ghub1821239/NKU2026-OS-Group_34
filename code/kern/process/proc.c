#include <proc.h>
#include <kmalloc.h>
#include <string.h>
#include <sync.h>
#include <pmm.h>
#include <error.h>
#include <sched.h>
#include <elf.h>
#include <vmm.h>
#include <trap.h>
#include <stdio.h>
#include <stdlib.h>
#include <assert.h>
#include <unistd.h>
#include <kmonitor.h>

/* ------------- process/thread mechanism design&implementation -------------
(an simplified Linux process/thread mechanism )
introduction:
  ucore implements a simple process/thread mechanism. process contains the independent memory sapce, at least one threads
for execution, the kernel data(for management), processor state (for context switch), files(in lab6), etc. ucore needs to
manage all these details efficiently. In ucore, a thread is just a special kind of process(share process's memory).
------------------------------
process state       :     meaning               -- reason
    PROC_UNINIT     :   uninitialized           -- alloc_proc
    PROC_SLEEPING   :   sleeping                -- try_free_pages, do_wait, do_sleep
    PROC_RUNNABLE   :   runnable(maybe running) -- proc_init, wakeup_proc,
    PROC_ZOMBIE     :   almost dead             -- do_exit

-----------------------------
process state changing:

  alloc_proc                                 RUNNING
      +                                   +--<----<--+
      +                                   + proc_run +
      V                                   +-->---->--+
PROC_UNINIT -- proc_init/wakeup_proc --> PROC_RUNNABLE -- try_free_pages/do_wait/do_sleep --> PROC_SLEEPING --
                                           A      +                                                           +
                                           |      +--- do_exit --> PROC_ZOMBIE                                +
                                           +                                                                  +
                                           -----------------------wakeup_proc----------------------------------
-----------------------------
process relations
parent:           proc->parent  (proc is children)
children:         proc->cptr    (proc is parent)
older sibling:    proc->optr    (proc is younger sibling)
younger sibling:  proc->yptr    (proc is older sibling)
-----------------------------
related syscall for process:
SYS_exit        : process exit,                           -->do_exit
SYS_fork        : create child process, dup mm            -->do_fork-->wakeup_proc
SYS_wait        : wait process                            -->do_wait
SYS_exec        : after fork, process execute a program   -->load a program and refresh the mm
SYS_clone       : create child thread                     -->do_fork-->wakeup_proc
SYS_yield       : process flag itself need resecheduling, -- proc->need_sched=1, then scheduler will rescheule this process
SYS_sleep       : process sleep                           -->do_sleep
SYS_kill        : kill process                            -->do_kill-->proc->flags |= PF_EXITING
                                                                 -->wakeup_proc-->do_wait-->do_exit
SYS_getpid      : get the process's pid

*/

// the process set's list
list_entry_t proc_list;

#define HASH_SHIFT 10
#define HASH_LIST_SIZE (1 << HASH_SHIFT)
#define pid_hashfn(x) (hash32(x, HASH_SHIFT))

// has list for process set based on pid
static list_entry_t hash_list[HASH_LIST_SIZE];

// idle proc
struct proc_struct *idleproc = NULL;
// init proc
struct proc_struct *initproc = NULL;
// current proc
struct proc_struct *current = NULL;

static int nr_process = 0;

void kernel_thread_entry(void);
void forkrets(struct trapframe *tf);
void switch_to(struct context *from, struct context *to);

//lab4 2414025
void cpu_idle(void)
{
    while (1)
    {
        // 这里 1 号线程接棒
        if (current->need_resched)
        {
            schedule();
        }
    }
}

// proc_run - make "proc" the current running process and switch to its context
void proc_run(struct proc_struct *proc)
{
    if (proc != current)
    {
        bool intr_flag;
        struct proc_struct *prev = current, *next = proc;

        local_intr_save(intr_flag);
        {
            current = proc;
            // pgdir 保存物理地址，lsatp 内部转换为物理页号。
            lsatp(next->pgdir);
            flush_tlb();
            switch_to(&(prev->context), &(next->context));
        }
        local_intr_restore(intr_flag);
    }
}

//lab5 function2 2411557 update alloc_proc
//lab6 function1-1 2414025 update alloc_proc 
static struct proc_struct *alloc_proc(void)
{
    struct proc_struct *proc = kmalloc(sizeof(*proc));
    if (proc != NULL) {
        memset(proc, 0, sizeof(*proc));
        proc->pid = -1;
        proc->state = PROC_UNINIT;
        proc->pgdir = boot_pgdir_pa;

        // 新进程尚未入队，链表节点先指向自身，时间片留待入队时分配。
        proc->rq = NULL;
        list_init(&proc->run_link);
        proc->time_slice = 0;

        // Stride 从独立的堆节点和零累计值开始，默认权重与 lab6_set_priority 一致。
        skew_heap_init(&proc->lab6_run_pool);
        proc->lab6_stride = 0;
        proc->lab6_priority = 1;
    }
    return proc;
}


// set_proc_name - set the name of proc
char *
set_proc_name(struct proc_struct *proc, const char *name)
{
    memset(proc->name, 0, sizeof(proc->name));
    return memcpy(proc->name, name, PROC_NAME_LEN);
}

// get_proc_name - get the name of proc
char *
get_proc_name(struct proc_struct *proc)
{
    static char name[PROC_NAME_LEN + 1];
    memset(name, 0, sizeof(name));
    return memcpy(name, proc->name, PROC_NAME_LEN);
}

// set_links - set the relation links of process
static void
set_links(struct proc_struct *proc)
{
    list_add(&proc_list, &(proc->list_link));
    proc->yptr = NULL;
    if ((proc->optr = proc->parent->cptr) != NULL)
    {
        proc->optr->yptr = proc;
    }
    proc->parent->cptr = proc;
    nr_process++;
}

// remove_links - clean the relation links of process
static void
remove_links(struct proc_struct *proc)
{
    list_del(&(proc->list_link));
    if (proc->optr != NULL)
    {
        proc->optr->yptr = proc->yptr;
    }
    if (proc->yptr != NULL)
    {
        proc->yptr->optr = proc->optr;
    }
    else
    {
        proc->parent->cptr = proc->optr;
    }
    nr_process--;
}

// get_pid - alloc a unique pid for process
static int
get_pid(void)
{
    static_assert(MAX_PID > MAX_PROCESS);
    struct proc_struct *proc;
    list_entry_t *list = &proc_list, *le;
    static int next_safe = MAX_PID, last_pid = MAX_PID;
    if (++last_pid >= MAX_PID)
    {
        last_pid = 1;
        goto inside;
    }
    if (last_pid >= next_safe)
    {
    inside:
        next_safe = MAX_PID;
    repeat:
        le = list;
        while ((le = list_next(le)) != list)
        {
            proc = le2proc(le, list_link);
            if (proc->pid == last_pid)
            {
                if (++last_pid >= next_safe)
                {
                    if (last_pid >= MAX_PID)
                    {
                        last_pid = 1;
                    }
                    next_safe = MAX_PID;
                    goto repeat;
                }
            }
            else if (proc->pid > last_pid && next_safe > proc->pid)
            {
                next_safe = proc->pid;
            }
        }
    }
    return last_pid;
}






// forkret -- the first kernel entry point of a new thread/process
// NOTE: the addr of forkret is setted in copy_thread function
//       after switch_to, the current proc will execute here.
static void
forkret(void)
{
    forkrets(current->tf);
}

// hash_proc - add proc into proc hash_list
static void
hash_proc(struct proc_struct *proc)
{
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
}

// unhash_proc - delete proc from proc hash_list
static void
unhash_proc(struct proc_struct *proc)
{
    list_del(&(proc->hash_link));
}

// find_proc - find proc frome proc hash_list according to pid
struct proc_struct *
find_proc(int pid)
{
    if (0 < pid && pid < MAX_PID)
    {
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
        while ((le = list_next(le)) != list)
        {
            struct proc_struct *proc = le2proc(le, hash_link);
            if (proc->pid == pid)
            {
                return proc;
            }
        }
    }
    return NULL;
}

//lab5 function2 2411557 update kernel_thread
int kernel_thread(int (*fn)(void *), void *arg, uint32_t clone_flags)
{
    struct trapframe tf;
    memset(&tf, 0, sizeof(struct trapframe));

    // kernel_thread_entry: move a0, s1; jalr s0
    tf.gpr.s0 = (uintptr_t)fn;
    tf.gpr.s1 = (uintptr_t)arg;
    tf.epc = (uintptr_t)kernel_thread_entry;

    // return to supervisor mode, with interrupts enabled after sret
    tf.status = (read_csr(sstatus) | SSTATUS_SPP | SSTATUS_SPIE) & ~SSTATUS_SIE;

    return do_fork(clone_flags | CLONE_VM, 0, &tf);
}


// setup_kstack - alloc pages with size KSTACKPAGE as process kernel stack
static int
setup_kstack(struct proc_struct *proc)
{
    struct Page *page = alloc_pages(KSTACKPAGE);
    if (page != NULL)
    {
        proc->kstack = (uintptr_t)page2kva(page);
        return 0;
    }
    return -E_NO_MEM;
}

// put_kstack - free the memory space of process kernel stack
static void
put_kstack(struct proc_struct *proc)
{
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
}

// setup_pgdir - alloc one page as PDT
static int
setup_pgdir(struct mm_struct *mm)
{
    struct Page *page;
    if ((page = alloc_page()) == NULL)
    {
        return -E_NO_MEM;
    }
    pde_t *pgdir = page2kva(page);
    memcpy(pgdir, boot_pgdir_va, PGSIZE);

    mm->pgdir = pgdir;
    return 0;
}

// put_pgdir - free the memory space of PDT
static void
put_pgdir(struct mm_struct *mm)
{
    free_page(kva2page(mm->pgdir));
}

//lab5 function3 2413633 update copy_mm
//dup_mmap拷贝中途失败逆序恢复
static void destroy_mm(struct mm_struct *mm)
{
    //解除该 `mm` 下所有已建立的虚拟页到物理页的映射
    exit_mmap(mm);
    //释放 `setup_pgdir` 时分配的根页表页
    put_pgdir(mm);
    //释放所有 `vma_struct` 节点以及 `mm_struct` 结构体本身
    mm_destroy(mm);
}
//copy_mm（管内存）vs copy_thread（管 CPU 现场）
static int copy_mm(uint32_t clone_flags, struct proc_struct *proc)
{
    struct mm_struct *parent = current->mm, *mm = parent;
    if (parent == NULL) return 0;
    // 普通的 fork
    if (!(clone_flags & CLONE_VM)) {
        //创建新内存账本
        mm = mm_create();
        if (mm == NULL) return -E_NO_MEM;
        if (setup_pgdir(mm) != 0) {
            mm_destroy(mm);
            return -E_NO_MEM;
        }
        lock_mm(parent);
        //加锁深拷贝用户内存
        int ret = dup_mmap(mm, parent);
        unlock_mm(parent);
        if (ret != 0) {
            destroy_mm(mm);
            return ret;
        }
    }
    //如果是普通 fork，mm_count从 0 变成 1；如果是设置了 CLONE_VM 的线程共享场景，mm_count 会加 1（变为 2）
    mm_count_inc(mm);
    proc->mm = mm;
    proc->pgdir = PADDR(mm->pgdir);
    return 0;
}



//lab5 function2 2411557
static void activate_mm(struct mm_struct *mm)
{
    current->mm = mm;
    // 用户进程(mm!=NULL)用独立根页表(PDT)的物理地址；内核线程(mm==NULL)共用开机内核根页表 boot_pgdir_pa
    current->pgdir = mm ? PADDR(mm->pgdir) : boot_pgdir_pa;
    // satp 存分页模式(Sv39=8) + 根页表物理页号(pgdir>>12)，切页表必须写 satp
    lsatp(current->pgdir);
    // 换完页表必须刷 TLB(sfence.vma)，清掉旧地址翻译缓存
    flush_tlb();
}

static int load_segment(struct mm_struct *mm, const unsigned char *binary,
                        size_t size, const struct proghdr *ph)
{
    // 校验段大小和偏移合法：p_filesz <= p_memsz(多出部分是.bss补0区)、不越界且用减法防溢出
    if (ph->p_filesz > ph->p_memsz || ph->p_offset > size ||
        ph->p_filesz > size - ph->p_offset) return -E_INVAL_ELF;
    // 内存大小为 0 的空段直接跳过返回 0
    if (ph->p_memsz == 0) return 0;
    // 限定段落在用户空间 [USERBASE, USERTOP)，防覆盖内核高地址或低地址零页区，减法防溢出
    if (ph->p_va < USERBASE || ph->p_va >= USERTOP ||
        ph->p_memsz > USERTOP - ph->p_va) return -E_INVAL_ELF;
    // 初始带 PTE_U(用户态可访问)；将 ELF 权限同时翻译成 VMA 逻辑权限(flags)和硬件页表权限(perm)
    uint32_t flags = 0, perm = PTE_U;
    if (ph->p_flags & ELF_PF_R) { flags |= VM_READ; perm |= PTE_R; }
    // RISC-V Sv39 规定 R=0,W=1 为非法编码，可写页必须同时置 PTE_R 和 PTE_W
    if (ph->p_flags & ELF_PF_W) { flags |= VM_READ | VM_WRITE; perm |= PTE_R | PTE_W; }
    if (ph->p_flags & ELF_PF_X) { flags |= VM_EXEC; perm |= PTE_X; }
    if (flags == 0) return -E_INVAL_ELF;
    int ret = mm_map(mm, ph->p_va, ph->p_memsz, flags, NULL);
    if (ret != 0) return ret;
    // file_end 是需要从 ELF 拷贝数据的虚地址上界；[file_end, p_va+p_memsz) 为 .bss，靠下面 memset 清 0
    uintptr_t file_end = ph->p_va + ph->p_filesz;
    // p_va 未必页对齐，向下对齐到 4KB 页边界后逐页分配+映射+清零，再把落在本页内的文件段按偏移拷入
    for (uintptr_t va = ROUNDDOWN(ph->p_va, PGSIZE); va < ph->p_va + ph->p_memsz; va += PGSIZE) {
        struct Page *page = pgdir_alloc_page(mm->pgdir, va, perm);
        if (page == NULL) return -E_NO_MEM;
        unsigned char *dst = page2kva(page);
        memset(dst, 0, PGSIZE);
        uintptr_t begin = va < ph->p_va ? ph->p_va : va;
        uintptr_t end = va + PGSIZE < file_end ? va + PGSIZE : file_end;
        if (begin < end) memcpy(dst + (begin - va), binary + ph->p_offset + (begin - ph->p_va), end - begin);
    }
    return 0;
}

static int load_icode(unsigned char *binary, size_t size)
{
    // 这里只是读取并校验 ELF 头(魔数/64位/小端/RISC-V=243/程序头表不越界)
    struct elfhdr elf;
    if (size < sizeof(elf)) return -E_INVAL_ELF;
    memcpy(&elf, binary, sizeof(elf));
    if (elf.e_magic != ELF_MAGIC || elf.e_elf[0] != 2 || elf.e_elf[1] != 1 ||
        elf.e_machine != 243 || elf.e_phentsize != sizeof(struct proghdr) ||
        elf.e_phoff > size || elf.e_phnum > (size - elf.e_phoff) / sizeof(struct proghdr))
        return -E_INVAL_ELF;
    // mm_create 建新地址空间管理结构，setup_pgdir 分配 1 页新根页表并复制内核页表项
    struct mm_struct *mm = mm_create();
    if (mm == NULL) return -E_NO_MEM;
    if (setup_pgdir(mm) != 0) {
        mm_destroy(mm);
        return -E_NO_MEM;
    }
    int ret;
    for (size_t i = 0; i < elf.e_phnum; i++) {
        struct proghdr ph;
        memcpy(&ph, binary + elf.e_phoff + i * sizeof(ph), sizeof(ph));
        if (ph.p_type == ELF_PT_LOAD && (ret = load_segment(mm, binary, size, &ph)) != 0) goto fail;
    }
    // mm 是进程整本虚存户口本，挂着多段连续区间 vma；这里校验入口 elf.e_entry 落在可执行(VM_EXEC)vma 且 2 字节对齐
    struct vma_struct *entry = find_vma(mm, elf.e_entry);
    if (entry == NULL || !(entry->vm_flags & VM_EXEC) || (elf.e_entry & 1)) {
        ret = -E_INVAL_ELF;
        goto fail;
    }
    uintptr_t bottom = USTACKTOP - USTACKSIZE;
    ret = mm_map(mm, bottom, USTACKSIZE, VM_STACK | VM_READ | VM_WRITE, NULL);
    if (ret != 0) goto fail;
    // Leave the lowest stack page unmapped as a guard.
    for (uintptr_t va = bottom + PGSIZE; va < USTACKTOP; va += PGSIZE) {
        struct Page *page = pgdir_alloc_page(mm->pgdir, va, PTE_U | PTE_R | PTE_W);
        if (page == NULL) {
            ret = -E_NO_MEM;
            goto fail;
        }
        memset(page2kva(page), 0, PGSIZE);
    }
    // 先把新 mm 全部建完再切换(activate_mm)，最后删 old(防中途失败毁掉旧现场)；
    // 随后造 U 态 trapframe(入口/用户栈顶/清SPP置SPIE)，fence.i 刷指令缓存确保取到刚拷入的新代码
    struct mm_struct *old = current->mm;
    mm_count_inc(mm);
    activate_mm(mm);
    if (old != NULL && mm_count_dec(old) == 0) destroy_mm(old);
    struct trapframe *tf = current->tf;
    memset(tf, 0, sizeof(*tf));
    tf->epc = elf.e_entry;
    tf->gpr.sp = USTACKTOP;
    tf->status = (read_csr(sstatus) | SSTATUS_SPIE) & ~(SSTATUS_SPP | SSTATUS_SIE);
    asm volatile("fence.i" ::: "memory");
    return 0;
fail:
    destroy_mm(mm);
    return ret;
}

int do_execve(const char *name, size_t len, unsigned char *binary, size_t size)
{
    char saved[PROC_NAME_LEN + 1] = {0};
    if (len > PROC_NAME_LEN) len = PROC_NAME_LEN;
    if (!len || !copy_from_user(current->mm, saved, name, len, 0) ||
        !user_mem_check(current->mm, (uintptr_t)binary, size, 0)) return -E_INVAL;
    int ret = load_icode(binary, size);
    if (ret == 0) set_proc_name(current, saved);
    return ret;
}

static int kernel_execve(const char *name, unsigned char *binary, size_t size)
{
    // 关中断保护替换地址空间、改写 trapframe 与 forkrets 切走；成功后 sret 按 SPIE 回 U 态开中断，不返回下一行
    bool intr;
    local_intr_save(intr);
    int ret = do_execve(name, strlen(name), binary, size);
    if (ret == 0) forkrets(current->tf);
    local_intr_restore(intr);
    return ret;
}



//lab5 function3 2413633
static void
copy_thread(struct proc_struct *proc, uintptr_t esp, struct trapframe *tf)
{
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE - sizeof(struct trapframe));
    *(proc->tf) = *tf;

    // a0 = 0 tells the new thread that it is a child process
    proc->tf->gpr.a0 = 0;
    // esp == 0 means using the new thread's own kernel stack
    proc->tf->gpr.sp = (esp == 0) ? (uintptr_t)proc->tf : esp;

    proc->context.ra = (uintptr_t)forkret;
    proc->context.sp = (uintptr_t)(proc->tf);
}

// do_fork - create a new process/thread by duplicating current
int do_fork(uint32_t clone_flags, uintptr_t stack, struct trapframe *tf)
{
    //查进程数上限
    int ret = -E_NO_FREE_PROC;
    struct proc_struct *proc;

    if (nr_process >= MAX_PROCESS)
    {
        goto fork_out;
    }

    ret = -E_NO_MEM;
    //申请并初始化 PCB
    if ((proc = alloc_proc()) == NULL)
    {
        goto fork_out;
    }
    proc->parent = current;
    //分独立内核栈
    if (setup_kstack(proc) != 0)
    {
        goto bad_fork_cleanup_proc;
    }
    //准备地址空间
    if (copy_mm(clone_flags, proc) != 0)
    {
        goto bad_fork_cleanup_kstack;
    }
    //复制中断帧进子内核栈顶
    copy_thread(proc, stack, tf);

    bool intr_flag;
    local_intr_save(intr_flag);
    {
        proc->pid = get_pid();
        hash_proc(proc);
        set_links(proc);
    }
    local_intr_restore(intr_flag);

    wakeup_proc(proc);
    ret = proc->pid;
//向父进程返回 proc->pid
fork_out:
    return ret;

bad_fork_cleanup_kstack:
    put_kstack(proc);
bad_fork_cleanup_proc:
    kfree(proc);
    goto fork_out;
}


//lab5 function4 2413633
int do_yield(void)
{
    current->need_resched = 1;
    return 0;
}

int do_kill(int pid)
{
    bool intr;
    local_intr_save(intr);
    struct proc_struct *proc = find_proc(pid);
    int ret = -E_INVAL;
    // 存在且非 1
    if (proc != NULL && proc != initproc) {
        ret = -E_KILLED;
        // 不是 zombie 而且也没被打标 再进入打标
        if (proc->state != PROC_ZOMBIE && !(proc->flags & PF_EXITING)) {
            proc->flags |= PF_EXITING;
            // 喊醒命中标
            if (proc->wait_state & WT_INTERRUPTED) wakeup_proc(proc);
            ret = 0;
        }
    }
    local_intr_restore(intr);
    return ret;
}

int do_exit(int error_code)
{
    // 不是 0&1
    assert(current != idleproc && current != initproc);
    struct mm_struct *mm = current->mm;
    if (mm != NULL) {
        activate_mm(NULL);
        if (mm_count_dec(mm) == 0) destroy_mm(mm);
    }
    bool intr;
    local_intr_save(intr);
    //记下退出码和状态
    current->exit_code = error_code;
    current->state = PROC_ZOMBIE;
    if (current->parent->wait_state == WT_CHILD) wakeup_proc(current->parent);
    //cptr 作为最“小”的儿子 cptr 是弟 optr 是哥
    while (current->cptr != NULL) {
        struct proc_struct *child = current->cptr;
        current->cptr = child->optr;
        if (current->cptr) current->cptr->yptr = NULL;
        //// 头部选中后给了 1 号
        child->parent = initproc;
        child->optr = initproc->cptr;
        child->yptr = NULL;
        if (child->optr) child->optr->yptr = child;
        initproc->cptr = child;
        if (child->state == PROC_ZOMBIE && initproc->wait_state == WT_CHILD) wakeup_proc(initproc);
    }
    // 让出 cpu
    schedule();
    panic("zombie process resumed");
}

//lab5 function2 2414025
// 父进程收割子进程
int do_wait(int pid, int *code_store)
{
    if (pid < 0) return -E_BAD_PROC;
    if (code_store && !user_mem_check(current->mm, (uintptr_t)code_store, sizeof(*code_store), 1))
        return -E_INVAL;
    bool intr;
    local_intr_save(intr);
    for (;;) {
        bool has_child = 0;
        // 遍历他的子节点
        for (struct proc_struct *p = current->cptr; p != NULL; p = p->optr) {
            if (pid != 0 && p->pid != pid) continue;
            has_child = 1;
            if (p->state != PROC_ZOMBIE) continue;
            // lab5 challenge 2411557: copyout may need to split a COW page.
            // Keep the zombie available for retry if validation/allocation fails.
            if (code_store && !copy_to_user(current->mm, code_store,
                                            &p->exit_code, sizeof(*code_store))) {
                local_intr_restore(intr);
                return -E_INVAL;
            }
            // 删除掉 PID 查找的哈希表
            unhash_proc(p);
            // 删掉全局 link
            remove_links(p);
            // 删掉内核栈
            put_kstack(p);
            // 释放 p 自己这块 struct proc_struct 结构体内存
            kfree(p);
            local_intr_restore(intr);
            return 0;
        }
        if (!has_child) {
            local_intr_restore(intr);
            // 当前进程一个子进程都不剩 / 用户传入了一个不存在或不是自己亲儿子（或已被回收）的 pid
            return -E_BAD_PROC;
        }
        // 被贴了PF_EXITING直接 kill
        if (current->flags & PF_EXITING) do_exit(-E_KILLED);
        // 改成 Wait child 进入睡眠并让出 cpu
        current->state = PROC_SLEEPING;
        current->wait_state = WT_CHILD;
        schedule();
    }
}


#define __KERNEL_EXECVE(name, binary, size) ({           \
    cprintf("kernel_execve: pid = %d, name = \"%s\".\n", \
            current->pid, name);                         \
    kernel_execve(name, binary, (size_t)(size));         \
})

#define KERNEL_EXECVE(x) ({                                    \
    extern unsigned char _binary_obj___user_##x##_out_start[], \
        _binary_obj___user_##x##_out_size[];                   \
    __KERNEL_EXECVE(#x, _binary_obj___user_##x##_out_start,    \
                    _binary_obj___user_##x##_out_size);        \
})

#define __KERNEL_EXECVE2(x, xstart, xsize) ({   \
    extern unsigned char xstart[], xsize[];     \
    __KERNEL_EXECVE(#x, xstart, (size_t)xsize); \
})

#define KERNEL_EXECVE2(x, xstart, xsize) __KERNEL_EXECVE2(x, xstart, xsize)


//lab5 function2 2411557
static int user_main(void *arg)
{
#ifdef TEST
    return KERNEL_EXECVE2(TEST, TESTSTART, TESTSIZE);
#else
    return KERNEL_EXECVE(priority);
#endif
}

static int init_main(void *arg)
{
    int pid = kernel_thread(user_main, NULL, 0);
    assert(pid > 0);
    while (do_wait(0, NULL) == 0) {}
    assert(nr_process == 2 && current->cptr == NULL);
    assert(initproc->cptr == NULL && initproc->yptr == NULL && initproc->optr == NULL);
    assert(list_next(&proc_list) == &(initproc->list_link));
    assert(list_prev(&proc_list) == &(initproc->list_link));
    cprintf("all user-mode processes have quit.\n");
    cprintf("init check memory pass.\n");
    for (;;) kmonitor(NULL);
}


void proc_init(void)
{
    int i;

    list_init(&proc_list);
    // clear
    for (i = 0; i < HASH_LIST_SIZE; i++)
    {
        list_init(hash_list + i);
    }

    if ((idleproc = alloc_proc()) == NULL)
    {
        panic("cannot alloc idleproc.\n");
    }

    idleproc->pid = 0;
    idleproc->state = PROC_RUNNABLE;
    idleproc->kstack = (uintptr_t)bootstack;
    idleproc->need_resched = 1;
    set_proc_name(idleproc, "idle");
    nr_process++;

    current = idleproc;
    // 创建 1 号 initproc
    int pid = kernel_thread(init_main, "Hello world!!", 0);
    if (pid <= 0)
    {
        panic("create init_main failed.\n");
    }

    initproc = find_proc(pid);
    set_proc_name(initproc, "init");

    assert(idleproc != NULL && idleproc->pid == 0);
    assert(initproc != NULL && initproc->pid == 1);
}

// For lab6, set the process's priority (bigger value will get more CPU time)
void lab6_set_priority(uint32_t priority)
{
    cprintf("set priority to %d\n", priority);
    if (priority == 0)
        current->lab6_priority = 1;
    else
        current->lab6_priority = priority;
}
