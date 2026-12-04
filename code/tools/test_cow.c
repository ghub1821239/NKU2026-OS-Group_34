/* lab5 challenge 2411557: compiled only in the runner's temporary tree. */
#include <assert.h>
#include <error.h>
#include <pmm.h>
#include <vmm.h>
#include <string.h>
#include <stdio.h>
#include <proc.h>
#include <riscv.h>

#define TEST_VA 0x400000

static struct mm_struct *new_mm(uint32_t flags)
{
    struct mm_struct *mm = mm_create();
    assert(mm != NULL);
    struct Page *root = alloc_page();
    assert(root != NULL);
    mm->pgdir = page2kva(root);
    memcpy(mm->pgdir, boot_pgdir_va, PGSIZE);
    assert(mm_map(mm, TEST_VA, 2 * PGSIZE, flags, NULL) == 0);
    return mm;
}

static void drop_mm(struct mm_struct *mm)
{
    exit_mmap(mm);
    free_page(kva2page(mm->pgdir));
    mm_destroy(mm);
}

static struct Page *seed(struct mm_struct *mm, uintptr_t addr, int value, int perm)
{
    struct Page *page = alloc_page();
    assert(page != NULL);
    memset(page2kva(page), value, PGSIZE);
    assert(page_insert(mm->pgdir, page, addr, perm | PTE_U) == 0);
    return page;
}

static struct mm_struct *clone_mm(struct mm_struct *parent)
{
    struct mm_struct *child = mm_create();
    assert(child != NULL);
    struct Page *root = alloc_page();
    assert(root != NULL);
    child->pgdir = page2kva(root);
    memcpy(child->pgdir, boot_pgdir_va, PGSIZE);
    assert(dup_mmap(child, parent) == 0);
    return child;
}

static unsigned char *bytes(struct mm_struct *mm, uintptr_t addr)
{
    struct Page *page = get_page(mm->pgdir, addr, NULL);
    assert(page != NULL);
    return (unsigned char *)page2kva(page) + PGOFF(addr);
}

static void check_sharing(void)
{
    struct mm_struct *parent = new_mm(VM_READ | VM_WRITE);
    struct Page *old = seed(parent, TEST_VA, 7, PTE_R | PTE_W);
    struct mm_struct *child = clone_mm(parent);
    assert(get_page(child->pgdir, TEST_VA, NULL) == old && page_ref(old) == 2);
    pte_t *pp = get_pte(parent->pgdir, TEST_VA, 0);
    pte_t *cp = get_pte(child->pgdir, TEST_VA, 0);
    assert((*pp & PTE_COW) && !(*pp & PTE_W));
    assert((*cp & PTE_COW) && !(*cp & PTE_W));
    assert(cow_resolve(parent, TEST_VA) == 0);
    assert(get_page(parent->pgdir, TEST_VA, NULL) != old && page_ref(old) == 1);
    *bytes(parent, TEST_VA) = 11;
    assert(*bytes(child, TEST_VA) == 7);

    // A second fork must retain COW even though the original W bit is now clear.
    struct mm_struct *grandchild = clone_mm(child);
    assert(get_page(grandchild->pgdir, TEST_VA, NULL) == old && page_ref(old) == 2);
    assert(cow_resolve(grandchild, TEST_VA) == 0);
    *bytes(grandchild, TEST_VA) = 33;
    assert(*bytes(child, TEST_VA) == 7 && *bytes(parent, TEST_VA) == 11);
    size_t free_before = nr_free_pages();
    assert(cow_resolve(child, TEST_VA) == 0);
    assert(get_page(child->pgdir, TEST_VA, NULL) == old);
    assert(nr_free_pages() == free_before);
    assert(!(*cp & PTE_COW) && (*cp & PTE_W));
    assert(cow_resolve(child, TEST_VA) == -E_FAULT);
    drop_mm(grandchild);
    drop_mm(child);
    drop_mm(parent);
    cprintf("[COW kernel] sharing, nested fork, single-owner reuse: PASS\n");
}

static void check_copyout(void)
{
    struct mm_struct *parent = new_mm(VM_READ | VM_WRITE);
    seed(parent, TEST_VA, 7, PTE_R | PTE_W);
    seed(parent, TEST_VA + PGSIZE, 8, PTE_R | PTE_W);
    struct mm_struct *child = clone_mm(parent);
    const char input[] = {1, 2, 3, 4};
    assert(copy_to_user(parent, (void *)(TEST_VA + PGSIZE - 2), input, sizeof(input)));
    assert(bytes(parent, TEST_VA + PGSIZE - 2)[0] == 1);
    assert(bytes(parent, TEST_VA + PGSIZE - 1)[0] == 2);
    assert(bytes(parent, TEST_VA + PGSIZE)[0] == 3);
    assert(bytes(parent, TEST_VA + PGSIZE + 1)[0] == 4);
    assert(*bytes(child, TEST_VA + PGSIZE - 1) == 7);
    assert(*bytes(child, TEST_VA + PGSIZE) == 8);
    drop_mm(child);
    drop_mm(parent);
    cprintf("[COW kernel] kernel cross-page copyout: PASS\n");
}

static void check_permissions(void)
{
    char value = 42;
    struct mm_struct *parent = new_mm(VM_READ | VM_EXEC);
    struct Page *page = seed(parent, TEST_VA, 7, PTE_R | PTE_X);
    struct mm_struct *child = clone_mm(parent);
    assert(get_page(child->pgdir, TEST_VA, NULL) == page);
    assert(!(*get_pte(parent->pgdir, TEST_VA, 0) & (PTE_W | PTE_COW)));
    assert(!(*get_pte(child->pgdir, TEST_VA, 0) & (PTE_W | PTE_COW)));
    assert(cow_resolve(parent, TEST_VA) == -E_FAULT);
    assert(!copy_to_user(parent, (void *)TEST_VA, &value, 1));
    assert(*bytes(parent, TEST_VA) == 7);
    drop_mm(child);
    drop_mm(parent);

    parent = new_mm(VM_READ | VM_WRITE | VM_STACK);
    seed(parent, TEST_VA + PGSIZE, 7, PTE_R | PTE_W);
    child = clone_mm(parent);
    assert(cow_resolve(parent, TEST_VA) == -E_FAULT); // stack guard
    assert(cow_resolve(parent, 0) == -E_FAULT);
    assert(cow_resolve(parent, USERTOP) == -E_FAULT);
    drop_mm(child);
    drop_mm(parent);

    parent = new_mm(VM_READ | VM_WRITE);
    seed(parent, TEST_VA, 7, PTE_R | PTE_W);
    child = clone_mm(parent);
    assert(cow_resolve(parent, TEST_VA + PGSIZE) == -E_FAULT); // VMA hole
    find_vma(parent, TEST_VA)->vm_flags &= ~VM_WRITE; // revoke permission after fork
    pte_t old = *get_pte(parent->pgdir, TEST_VA, 0);
    assert(cow_resolve(parent, TEST_VA) == -E_FAULT);
    assert(!copy_to_user(parent, (void *)TEST_VA, &value, 1));
    assert(*get_pte(parent->pgdir, TEST_VA, 0) == old);
    assert(*bytes(child, TEST_VA) == 7);
    drop_mm(child);
    drop_mm(parent);
    cprintf("[COW kernel] read-only, guard, hole, revoked permission: PASS\n");
}

static void check_shared_mode(void)
{
    struct mm_struct *parent = new_mm(VM_READ | VM_WRITE);
    struct mm_struct *child = new_mm(VM_READ | VM_WRITE);
    struct Page *page = seed(parent, TEST_VA, 7, PTE_R | PTE_W);
    assert(copy_range(child->pgdir, parent->pgdir, TEST_VA, TEST_VA + PGSIZE, 1) == 0);
    assert(get_page(child->pgdir, TEST_VA, NULL) == page && page_ref(page) == 2);
    assert(*get_pte(parent->pgdir, TEST_VA, 0) & PTE_W);
    assert(*get_pte(child->pgdir, TEST_VA, 0) & PTE_W);
    assert(!(*get_pte(child->pgdir, TEST_VA, 0) & PTE_COW));
    drop_mm(child);
    drop_mm(parent);
    cprintf("[COW kernel] explicit shared mapping: PASS\n");
}

static void check_oom(void)
{
    struct mm_struct *parent = new_mm(VM_READ | VM_WRITE);
    struct Page *page = seed(parent, TEST_VA, 7, PTE_R | PTE_W);
    struct mm_struct *child = clone_mm(parent);
    pte_t old = *get_pte(parent->pgdir, TEST_VA, 0);
    size_t count = nr_free_pages();
    struct Page *held = NULL, *p;
    while ((p = alloc_page()) != NULL) {
        p->page_link.next = (list_entry_t *)held;
        held = p;
    }
    assert(nr_free_pages() == 0);
    assert(cow_resolve(parent, TEST_VA) == -E_NO_MEM);
    assert(*get_pte(parent->pgdir, TEST_VA, 0) == old && page_ref(page) == 2);
    assert(*bytes(child, TEST_VA) == 7);
    while (held != NULL) {
        p = held;
        held = (struct Page *)p->page_link.next;
        free_page(p);
    }
    assert(nr_free_pages() == count);
    assert(cow_resolve(parent, TEST_VA) == 0);
    drop_mm(child);
    drop_mm(parent);
    cprintf("[COW kernel] allocation failure leaves mapping intact: PASS\n");
}

static void check_stale_page(void)
{
    for (int fixed = 0; fixed < 2; fixed++) {
        struct mm_struct *parent = new_mm(VM_READ | VM_WRITE);
        seed(parent, TEST_VA, 7, PTE_R | PTE_W);
        struct mm_struct *child = clone_mm(parent);
        struct Page *stale = get_page(parent->pgdir, TEST_VA, NULL);
        // Deterministic interleaving: a translation saved before COW is now stale.
        assert(cow_resolve(parent, TEST_VA) == 0);
        assert(get_page(parent->pgdir, TEST_VA, NULL) != stale);
        char value = 99;
        if (!fixed) {
            // Test-only deliberately broken writer. Child still owns this page.
            *(char *)page2kva(stale) = value;
            assert(*bytes(child, TEST_VA) == 99 && *bytes(parent, TEST_VA) == 7);
        } else {
            assert(copy_to_user(parent, (void *)TEST_VA, &value, 1));
            assert(*bytes(parent, TEST_VA) == 99 && *bytes(child, TEST_VA) == 7);
        }
        drop_mm(child);
        drop_mm(parent);
    }
    cprintf("[COW kernel] stale-page isolation violation reproduced and fixed: PASS\n");
}

static void check_failed_fork(void)
{
    uintptr_t next = TEST_VA + PTSIZE;
    struct mm_struct *parent = new_mm(VM_READ | VM_WRITE);
    struct mm_struct *child = new_mm(VM_READ | VM_WRITE);
    assert(mm_map(parent, next, PGSIZE, VM_READ | VM_WRITE, NULL) == 0);
    assert(mm_map(child, next, PGSIZE, VM_READ | VM_WRITE, NULL) == 0);
    struct Page *first = seed(parent, TEST_VA, 7, PTE_R | PTE_W);
    struct Page *second = seed(parent, next, 8, PTE_R | PTE_W);
    struct Page *held = NULL, *p;
    while ((p = alloc_page()) != NULL) {
        p->page_link.next = (list_entry_t *)held;
        held = p;
    }
    // Exactly two pages suffice for the first mapping's directory + leaf table.
    for (int i = 0; i < 2; i++) {
        assert(held != NULL);
        p = held;
        held = (struct Page *)p->page_link.next;
        free_page(p);
    }
    assert(copy_range(child->pgdir, parent->pgdir, TEST_VA, next + PGSIZE, 0) == -E_NO_MEM);
    assert(page_ref(first) == 2 && page_ref(second) == 1);
    assert(*get_pte(parent->pgdir, TEST_VA, 0) & PTE_COW);
    assert(*get_pte(parent->pgdir, next, 0) & PTE_W);
    drop_mm(child); // mirrors the existing copy_mm failure cleanup
    assert(page_ref(first) == 1);
    size_t free_before = nr_free_pages();
    assert(cow_resolve(parent, TEST_VA) == 0);
    assert(nr_free_pages() == free_before);
    while (held != NULL) {
        p = held;
        held = (struct Page *)p->page_link.next;
        free_page(p);
    }
    drop_mm(parent);
    cprintf("[COW kernel] partial-fork failure cleanup: PASS\n");
}

void check_cow(void)
{
    struct mm_struct *warm = new_mm(VM_READ | VM_WRITE);
    drop_mm(warm);
    size_t before = nr_free_pages();
    check_sharing();
    check_copyout();
    check_permissions();
    check_shared_mode();
    check_oom();
    check_failed_fork();
    check_stale_page();
    assert(nr_free_pages() == before);
    cprintf("[COW kernel] page reclamation: PASS\n");
    cprintf("[COW kernel] ALL PASS\n");
}

void check_cow_kernel_fault(void)
{
    struct mm_struct *parent = new_mm(VM_READ | VM_WRITE);
    seed(parent, TEST_VA, 7, PTE_R | PTE_W);
    struct mm_struct *child = clone_mm(parent);
    bool intr;
    local_intr_save(intr);
    struct mm_struct *saved_mm = current->mm;
    uintptr_t saved_pgdir = current->pgdir;
    assert(saved_mm == NULL);
    current->mm = parent;
    current->pgdir = PADDR(parent->pgdir);
    lsatp(current->pgdir);
    flush_tlb();
    // An actual S-mode store page fault must return and retry this instruction.
    *(volatile char *)TEST_VA = 77;
    assert(*bytes(parent, TEST_VA) == 77 && *bytes(child, TEST_VA) == 7);
    current->mm = saved_mm;
    current->pgdir = saved_pgdir;
    lsatp(saved_pgdir);
    flush_tlb();
    local_intr_restore(intr);
    drop_mm(child);
    drop_mm(parent);
    cprintf("[COW kernel] S-mode store fault and retry: PASS\n");
}
