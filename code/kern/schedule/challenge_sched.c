#include <clock.h>
#include <default_sched.h>
#include <proc.h>

// lab6 challenge 2411557
// 五种策略共用 RR 的队尾插入和节点摘除。扫描时只在严格更优时替换，平局按入队顺序。
static void queue_init(struct run_queue *rq)
{
    default_sched_class.init(rq);
    rq->min_vruntime = 0;
}

static void queue_enqueue(struct run_queue *rq, struct proc_struct *proc)
{
    default_sched_class.enqueue(rq, proc);
}

static void queue_dequeue(struct run_queue *rq, struct proc_struct *proc)
{
    default_sched_class.dequeue(rq, proc);
}

static struct proc_struct *fifo_pick_next(struct run_queue *rq)
{
    return default_sched_class.pick_next(rq);
}

static struct proc_struct *best_of(struct run_queue *rq,
                                  bool (*better)(struct proc_struct *, struct proc_struct *))
{
    struct proc_struct *best = NULL;
    list_entry_t *head = &rq->run_list;
    for (list_entry_t *le = list_next(head); le != head; le = list_next(le))
    {
        struct proc_struct *p = le2proc(le, run_link);
        if (best == NULL || better(p, best))
        {
            best = p;
        }
    }
    return best;
}

// FIFO、SJF 和 HRRN 均运行到退出、阻塞或主动让出。
static void fifo_tick(struct run_queue *rq, struct proc_struct *proc)
{
}

static void burst_tick(struct run_queue *rq, struct proc_struct *proc)
{
    proc->burst_ticks++;
}

static void burst_enqueue(struct run_queue *rq, struct proc_struct *proc)
{
    if (proc->burst_estimate == 0)
    {
        proc->burst_estimate = rq->max_time_slice;
    }
    if (proc->burst_ticks != 0)
    {
        // 用最近一次执行时长和原估计的均值预测下一段，向上取整。
        proc->burst_estimate = ((uint64_t)proc->burst_estimate + proc->burst_ticks + 1) / 2;
        proc->burst_ticks = 0;
    }
    proc->ready_since = ticks;
    queue_enqueue(rq, proc);
}

static bool shorter(struct proc_struct *a, struct proc_struct *b)
{
    return a->burst_estimate < b->burst_estimate;
}

static struct proc_struct *sjf_pick_next(struct run_queue *rq)
{
    return best_of(rq, shorter);
}

static bool higher_response(struct proc_struct *a, struct proc_struct *b)
{
    // 比较 1 + 等待时长 / 预计时长，消去常数项后交叉相乘。
    uint64_t now = ticks;
    return (__uint128_t)(now - a->ready_since) * b->burst_estimate >
           (__uint128_t)(now - b->ready_since) * a->burst_estimate;
}

static struct proc_struct *hrrn_pick_next(struct run_queue *rq)
{
    return best_of(rq, higher_response);
}

static bool higher_priority(struct proc_struct *a, struct proc_struct *b)
{
    return a->lab6_priority > b->lab6_priority;
}

static struct proc_struct *priority_pick_next(struct run_queue *rq)
{
    return best_of(rq, higher_priority);
}

static void priority_tick(struct run_queue *rq, struct proc_struct *proc)
{
    default_sched_class.proc_tick(rq, proc);
    struct proc_struct *next = priority_pick_next(rq);
    if (next != NULL && higher_priority(next, proc))
    {
        proc->need_resched = 1;
    }
}

static bool less_runtime(struct proc_struct *a, struct proc_struct *b)
{
    return a->vruntime < b->vruntime;
}

static void cfs_enqueue(struct run_queue *rq, struct proc_struct *proc)
{
    if (proc->vruntime < rq->min_vruntime)
    {
        proc->vruntime = rq->min_vruntime;
    }
    queue_enqueue(rq, proc);
}

static struct proc_struct *cfs_pick_next(struct run_queue *rq)
{
    return best_of(rq, less_runtime);
}

static void cfs_tick(struct run_queue *rq, struct proc_struct *proc)
{
    // 以 2^32 为单位记一拍，权重越大，每拍增加的虚拟时间越短。
    uint32_t weight = proc->lab6_priority ? proc->lab6_priority : 1;
    proc->vruntime += (1ULL << 32) / weight;
    struct proc_struct *next = cfs_pick_next(rq);
    uint64_t minimum = proc->vruntime;
    if (next != NULL && next->vruntime <= minimum)
    {
        minimum = next->vruntime;
        proc->need_resched = 1;
    }
    if (minimum > rq->min_vruntime)
    {
        rq->min_vruntime = minimum;
    }
    default_sched_class.proc_tick(rq, proc);
}

#define DEFINE_SCHED(policy, add, tick)                         \
    struct sched_class policy##_sched_class = {                 \
        .name = #policy "_scheduler",                           \
        .init = queue_init,                                     \
        .enqueue = add,                                         \
        .dequeue = queue_dequeue,                               \
        .pick_next = policy##_pick_next,                         \
        .proc_tick = tick,                                      \
    }

DEFINE_SCHED(fifo, queue_enqueue, fifo_tick);
DEFINE_SCHED(sjf, burst_enqueue, burst_tick);
DEFINE_SCHED(hrrn, burst_enqueue, burst_tick);
DEFINE_SCHED(priority, queue_enqueue, priority_tick);
DEFINE_SCHED(cfs, cfs_enqueue, cfs_tick);
