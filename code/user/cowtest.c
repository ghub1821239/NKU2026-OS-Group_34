#include <ulib.h>
#include <stdio.h>

// lab5 challenge 2411557: real U-mode writes and nested fork/wait.
static volatile unsigned char data[8192] __attribute__((aligned(4096)));
static int status_code __attribute__((aligned(4096)));

int main(void)
{
    volatile int stack_value = 5;
    data[0] = 7;
    data[4095] = 8;
    data[4096] = 9;
    status_code = 0;
    int pid = fork();
    assert(pid >= 0);
    if (pid == 0) {
        assert(stack_value == 5 && data[0] == 7 && data[4096] == 9);
        stack_value = 50;
        data[4095] = 21;
        data[4096] = 22;
        int child = fork();
        assert(child >= 0);
        if (child == 0) {
            assert(stack_value == 50 && data[4096] == 22);
            data[4096] = 33;
            stack_value = 60;
            exit(23);
        }
        int code = 0;
        assert(waitpid(child, &code) == 0 && code == 23);
        assert(stack_value == 50 && data[4095] == 21 && data[4096] == 22);
        exit(17);
    }
    data[0] = 11;
    stack_value = 6;
    // This untouched global page remains COW: do_wait writes it from S-mode.
    assert(waitpid(pid, &status_code) == 0 && status_code == 17);
    assert(stack_value == 6 && data[0] == 11 && data[4095] == 8 && data[4096] == 9);
    for (int i = 0; i < 12; i++) {
        pid = fork();
        assert(pid >= 0);
        if (pid == 0) {
            assert(data[0] == 11);
            data[0] = 40 + i;
            exit(i);
        }
        int code = -1;
        assert(waitpid(pid, &code) == 0 && code == i);
        assert(data[0] == 11);
    }
    cprintf("cowtest pass.\n");
    return 0;
}
