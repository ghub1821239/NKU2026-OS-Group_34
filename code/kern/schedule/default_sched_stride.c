#include <defs.h>
#include <proc.h>
#include <assert.h>
#include <default_sched.h>

//lab6 function3 2411557
#define BIG_STRIDE 0x7FFFFFFFU

static int proc_stride_comp_f(void *a, void *b)
{
    struct proc_struct *p = le2proc(a, lab6_run_pool);
    struct proc_struct *q = le2proc(b, lab6_run_pool);
    // 活跃进程的跨度至多为最大步长，小于半圈。先无符号相减，再按符号判先后。
    int32_t diff = (int32_t)(p->lab6_stride - q->lab6_stride);
    return (diff > 0) - (diff < 0);
}

static void stride_init(struct run_queue *rq)
{
    list_init(&rq->run_list);
    rq->lab6_run_pool = NULL;
    rq->proc_num = 0;
    rq->stride_floor = 0;
    if (rq->max_time_slice <= 0)
    {
        rq->max_time_slice = MAX_TIME_SLICE;
    }
}

static void stride_enqueue(struct run_queue *rq, struct proc_struct *proc)
{
    assert(proc->rq == NULL);
    if (proc->time_slice <= 0 || proc->time_slice > rq->max_time_slice)
    {
        proc->time_slice = rq->max_time_slice;
    }
    // 新进程或长期睡眠的进程从当前基准起步，正常轮转保留已记的步长。
    uint64_t saved = ((uint64_t)proc->stride_epoch << 32) | proc->lab6_stride;
    if (saved < rq->stride_floor)
    {
        proc->stride_epoch = rq->stride_floor >> 32;
        proc->lab6_stride = (uint32_t)rq->stride_floor;
    }
    rq->lab6_run_pool = skew_heap_insert(rq->lab6_run_pool, &proc->lab6_run_pool,
                                         proc_stride_comp_f);
    proc->rq = rq;
    rq->proc_num++;
}

static void stride_dequeue(struct run_queue *rq, struct proc_struct *proc)
{
    assert(proc->rq == rq && rq->proc_num > 0);
    rq->lab6_run_pool = skew_heap_remove(rq->lab6_run_pool, &proc->lab6_run_pool,
                                         proc_stride_comp_f);
    skew_heap_init(&proc->lab6_run_pool);
    proc->rq = NULL;
    rq->proc_num--;
}

static struct proc_struct *stride_pick_next(struct run_queue *rq)
{
    if (rq->lab6_run_pool == NULL)
    {
        return NULL;
    }
    struct proc_struct *proc = le2proc(rq->lab6_run_pool, lab6_run_pool);
    uint32_t weight = proc->lab6_priority ? proc->lab6_priority : 1;
    uint32_t step = BIG_STRIDE / weight;
    if (step == 0)
    {
        step = 1;
    }
    // 基准先跟进堆顶，获选时只记一次步长。框架紧接着摘根并合并左右子堆。
    rq->stride_floor += (uint32_t)(proc->lab6_stride - (uint32_t)rq->stride_floor);
    proc->lab6_stride += step;
    proc->stride_epoch = (rq->stride_floor + step) >> 32;
    return proc;
}

static void stride_proc_tick(struct run_queue *rq, struct proc_struct *proc)
{
    if (proc->time_slice > 0)
    {
        proc->time_slice--;
    }
    if (proc->time_slice <= 0)
    {
        proc->need_resched = 1;
    }
}

struct sched_class stride_sched_class = {
    .name = "stride_scheduler",
    .init = stride_init,
    .enqueue = stride_enqueue,
    .dequeue = stride_dequeue,
    .pick_next = stride_pick_next,
    .proc_tick = stride_proc_tick,
};
