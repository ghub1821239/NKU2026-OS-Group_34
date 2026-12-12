// lab6 challenge 2411557。仅由测试脚本复制进临时内核，时钟开启前运行。
#include <assert.h>
#include <clock.h>
#include <default_sched.h>
#include <proc.h>
#include <stdio.h>
#include <string.h>

#define N 4
#define PRIORITY_COUNT 5
static struct proc_struct jobs[PRIORITY_COUNT];
static struct run_queue rq;

static void reset(struct sched_class *sc)
{
    ticks = 0;
    memset(&rq, 0, sizeof(rq));
    memset(jobs, 0, sizeof(jobs));
    sc->init(&rq);
    assert(sc->pick_next(&rq) == NULL && rq.proc_num == 0);
    assert(rq.max_time_slice == MAX_TIME_SLICE);
    for (int i = 0; i < PRIORITY_COUNT; i++)
    {
        jobs[i].pid = i + 1;
        jobs[i].state = PROC_RUNNABLE;
        jobs[i].lab6_priority = 1;
        list_init(&jobs[i].run_link);
        skew_heap_init(&jobs[i].lab6_run_pool);
    }
}

static void put(struct sched_class *sc, struct proc_struct *p)
{
    unsigned int count = rq.proc_num;
    assert(p->rq == NULL);
    p->need_resched = 0;
    sc->enqueue(&rq, p);
    assert(p->rq == &rq && rq.proc_num == count + 1);
}

static struct proc_struct *take(struct sched_class *sc)
{
    unsigned int count = rq.proc_num;
    struct proc_struct *p = sc->pick_next(&rq);
    assert(p && p->rq == &rq && rq.proc_num == count);
    sc->dequeue(&rq, p);
    assert(p->rq == NULL && rq.proc_num == count - 1);
    assert(list_empty(&p->run_link));
    skew_heap_entry_t *node = &p->lab6_run_pool;
    assert(!node->parent && !node->left && !node->right);
    return p;
}

static void check_single(struct sched_class *sc)
{
    reset(sc);
    struct proc_struct *p = &jobs[0];
    rq.max_time_slice = 3;
    p->time_slice = 4;
    put(sc, p);
    assert(take(sc) == p && p->time_slice == 3);
    assert(sc->pick_next(&rq) == NULL);
    sc->proc_tick(&rq, p);
    assert(!p->need_resched);
    put(sc, p);
    assert(take(sc) == p);
    bool nonpreemptive = sc == &fifo_sched_class || sc == &sjf_sched_class ||
                         sc == &hrrn_sched_class;
    if (!nonpreemptive) assert(p->time_slice == 2);
    sc->proc_tick(&rq, p);
    assert(!p->need_resched);
    sc->proc_tick(&rq, p);
    assert(p->need_resched == !nonpreemptive);
}

static void check_stride(void)
{
    struct sched_class *sc = &stride_sched_class;
    struct proc_struct *a = &jobs[0], *b = &jobs[1];
    reset(sc);
    a->lab6_stride = 0xFFFFFFF0U;
    b->lab6_stride = 3;
    a->lab6_priority = 0;
    b->lab6_priority = 0xFFFFFFFFU;
    put(sc, b);
    put(sc, a);
    assert(take(sc) == a && a->lab6_stride == 0x7FFFFFEFU);
    put(sc, a);
    assert(take(sc) == b && b->lab6_stride == 4);
    assert(take(sc) == a);
    // 让 a 独占数轮，过多个回绕点后再唤醒 b，并加入新进程。
    for (int i = 0; i < 8; i++)
    {
        put(sc, a);
        assert(take(sc) == a);
    }
    assert((rq.stride_floor >> 32) > 1);
    put(sc, b);
    put(sc, &jobs[2]);
    for (int i = 1; i <= 2; i++)
    {
        assert(jobs[i].lab6_stride == (uint32_t)rq.stride_floor);
        assert(jobs[i].stride_epoch == (rq.stride_floor >> 32));
    }
}

static void check_burst(struct sched_class *sc)
{
    reset(sc);
    struct proc_struct *p = &jobs[0];
    put(sc, p);
    assert(p->burst_estimate == MAX_TIME_SLICE && take(sc) == p);
    for (ticks = 0; ticks < 2; ticks++) sc->proc_tick(&rq, p);
    put(sc, p);
    assert(p->burst_estimate == (MAX_TIME_SLICE + 2 + 1) / 2);
    assert(p->ready_since == ticks && p->burst_ticks == 0);
}

static void check_priority(void)
{
    struct sched_class *sc = &priority_sched_class;
    reset(sc);
    struct proc_struct *a = &jobs[0], *b = &jobs[1];
    put(sc, a);
    assert(take(sc) == a);
    b->lab6_priority = 3;
    put(sc, b);
    sc->proc_tick(&rq, a);
    assert(a->time_slice > 0 && a->need_resched);
    put(sc, a);
    assert(take(sc) == b);
}

static void check_cfs(void)
{
    struct sched_class *sc = &cfs_sched_class;
    reset(sc);
    struct proc_struct *a = &jobs[0], *b = &jobs[1];
    a->lab6_priority = 0;
    put(sc, a);
    assert(take(sc) == a && a->vruntime == 0);
    sc->proc_tick(&rq, a);
    assert(a->vruntime == (1ULL << 32) && rq.min_vruntime == a->vruntime);
    b->lab6_priority = 0xFFFFFFFFU;
    put(sc, b);
    assert(b->vruntime == a->vruntime);
    put(sc, a);
    assert(take(sc) == b);
    sc->proc_tick(&rq, b);
    assert(b->vruntime == a->vruntime + 1 && b->need_resched);
    assert(rq.min_vruntime == a->vruntime);
}

// 每个作业只有一段 CPU 执行，估计值等于输入时长。每轮只改变调度策略。
struct job {
    int arrival, service, weight;
};

static const struct job batch[N] = {{0,18,1}, {0,3,1}, {0,6,1}, {0,1,1}};
static const struct job arrival[N] = {{0,8,1}, {1,6,1}, {5,4,1}, {7,1,1}};
static const struct job weighted[N] = {{0,13,1}, {0,13,4}, {0,13,2}, {0,13,4}};

static void replay(struct sched_class *sc, const char *name, const struct job input[N])
{
    reset(sc);
    int used[N] = {0};
    int response = 0, wait = 0, turnaround = 0, switches = 0, order = 0;
    struct proc_struct *running = NULL, *last = NULL;
    for (int done = 0; done < N; )
    {
        int now = ticks;
        assert(now < 100);
        for (int i = 0; i < N; i++)
        {
            if (input[i].arrival == now)
            {
                jobs[i].lab6_priority = input[i].weight;
                jobs[i].burst_estimate = input[i].service;
                put(sc, &jobs[i]);
            }
        }
        if (running == NULL)
        {
            running = take(sc);
            if (last != NULL && last != running) switches++;
            last = running;
        }
        int i = running->pid - 1;
        if (used[i] == 0)
        {
            response += now - input[i].arrival;
            order = order * 10 + running->pid;
        }
        ticks++;
        sc->proc_tick(&rq, running);
        if (++used[i] == input[i].service)
        {
            int elapsed = ticks - input[i].arrival;
            turnaround += elapsed;
            wait += elapsed - input[i].service;
            done++;
            running = NULL;
        }
        else if (running->need_resched)
        {
            put(sc, running);
            running = NULL;
        }
    }
    assert(rq.proc_num == 0 && sc->pick_next(&rq) == NULL);
    if (sc == &fifo_sched_class || sc == &default_sched_class) assert(order == 1234);
    if (sc == &sjf_sched_class && input == batch) assert(order == 4231);
    if (sc == &hrrn_sched_class && input == arrival) assert(order == 1243);
    if (sc == &priority_sched_class && input == weighted) assert(order == 2431);
    cprintf("[bench] %s %s n=%d response=%d wait=%d turnaround=%d switches=%d order=%d\n",
            name, sc->name, N, response, wait, turnaround, switches, order);
}

static void check_share(struct sched_class *sc, int count)
{
    reset(sc);
    int used[PRIORITY_COUNT] = {0};
    int duration = 0;
    for (int i = 0; i < count; i++)
    {
        jobs[i].lab6_priority = count == PRIORITY_COUNT ? i + 1 : 1U << i;
        duration += 1000 * jobs[i].lab6_priority;
        put(sc, &jobs[i]);
    }
    struct proc_struct *p = NULL;
    for (ticks = 0; ticks < duration; ticks++)
    {
        if (p == NULL) p = take(sc);
        used[p->pid - 1]++;
        sc->proc_tick(&rq, p);
        if (p->need_resched)
        {
            put(sc, p);
            p = NULL;
        }
    }
    cprintf("%s %s ticks=", count == PRIORITY_COUNT ? "[priority share]" : "[share]", sc->name);
    for (int i = 0; i < count; i++)
    {
        cprintf("%s%d", i == 0 ? "" : ",", used[i]);
        int diff = used[i] - 1000 * (int)jobs[i].lab6_priority;
        assert(-MAX_TIME_SLICE <= diff && diff <= MAX_TIME_SLICE);
    }
    cprintf("\n");
}

void test_sched(void)
{
    size_t saved = ticks;
    struct sched_class *classes[] = {
        &default_sched_class, &stride_sched_class, &fifo_sched_class, &sjf_sched_class,
        &hrrn_sched_class, &priority_sched_class, &cfs_sched_class
    };
    check_stride();
    check_burst(&sjf_sched_class);
    check_burst(&hrrn_sched_class);
    check_priority();
    check_cfs();
    for (int i = 0; i < sizeof(classes) / sizeof(classes[0]); i++)
    {
        struct sched_class *sc = classes[i];
        check_single(sc);
        replay(sc, "batch", batch);
        replay(sc, "arrival", arrival);
        replay(sc, "weighted", weighted);
    }
    check_share(&stride_sched_class, 3);
    check_share(&cfs_sched_class, 3);
    check_share(&stride_sched_class, PRIORITY_COUNT);
    ticks = saved;
    cprintf("[sched test] PASS\n");
}
