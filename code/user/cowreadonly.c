#include <ulib.h>
#include <stdio.h>

// lab5 challenge 2411557: true read-only pages must never gain COW write access.
static const char readonly_data[4096] __attribute__((aligned(4096))) = "original";

int main(void)
{
    int pid = fork();
    assert(pid >= 0);
    if (pid == 0) {
        *(volatile char *)readonly_data = 'X';
        exit(123); // reaching this means the read-only protection was lost
    }
    int code = 0;
    assert(waitpid(pid, &code) == 0 && code < 0);
    assert(readonly_data[0] == 'o');
    cprintf("cowreadonly pass.\n");
    return 0;
}
