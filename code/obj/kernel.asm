
bin/kernel:     file format elf64-littleriscv


Disassembly of section .text:

ffffffffc0200000 <kern_entry>:
    .globl kern_entry
kern_entry:
    # a0: hartid
    # a1: dtb physical address
    # save hartid and dtb address
    la t0, boot_hartid
ffffffffc0200000:	0000a297          	auipc	t0,0xa
ffffffffc0200004:	00028293          	mv	t0,t0
    sd a0, 0(t0)
ffffffffc0200008:	00a2b023          	sd	a0,0(t0) # ffffffffc020a000 <boot_hartid>
    la t0, boot_dtb
ffffffffc020000c:	0000a297          	auipc	t0,0xa
ffffffffc0200010:	ffc28293          	addi	t0,t0,-4 # ffffffffc020a008 <boot_dtb>
    sd a1, 0(t0)
ffffffffc0200014:	00b2b023          	sd	a1,0(t0)
    # t0 := 三级页表的虚拟地址
    lui     t0, %hi(boot_page_table_sv39)
ffffffffc0200018:	c02092b7          	lui	t0,0xc0209
    # t1 := 0xffffffff40000000 即虚实映射偏移量
    li      t1, 0xffffffffc0000000 - 0x80000000
ffffffffc020001c:	ffd0031b          	addiw	t1,zero,-3
ffffffffc0200020:	037a                	slli	t1,t1,0x1e
    # t0 减去虚实映射偏移量 0xffffffff40000000，变为三级页表的物理地址
    sub     t0, t0, t1
ffffffffc0200022:	406282b3          	sub	t0,t0,t1
    # t0 >>= 12，变为三级页表的物理页号
    srli    t0, t0, 12
ffffffffc0200026:	00c2d293          	srli	t0,t0,0xc

    # t1 := 8 << 60，设置 satp 的 MODE 字段为 Sv39
    li      t1, 8 << 60
ffffffffc020002a:	fff0031b          	addiw	t1,zero,-1
ffffffffc020002e:	137e                	slli	t1,t1,0x3f
    # 将刚才计算出的预设三级页表物理页号附加到 satp 中
    or      t0, t0, t1
ffffffffc0200030:	0062e2b3          	or	t0,t0,t1
    # 将算出的 t0(即新的MODE|页表基址物理页号) 覆盖到 satp 中
    csrw    satp, t0
ffffffffc0200034:	18029073          	csrw	satp,t0
    # 使用 sfence.vma 指令刷新 TLB
    sfence.vma
ffffffffc0200038:	12000073          	sfence.vma
    # 从此，我们给内核搭建出了一个完美的虚拟内存空间！
    #nop # 可能映射的位置有些bug。。插入一个nop
    
    # 我们在虚拟内存空间中：随意将 sp 设置为虚拟地址！
    lui sp, %hi(bootstacktop)
ffffffffc020003c:	c0209137          	lui	sp,0xc0209

    # 我们在虚拟内存空间中：随意跳转到虚拟地址！
    # 跳转到 kern_init
    lui t0, %hi(kern_init)
ffffffffc0200040:	c02002b7          	lui	t0,0xc0200
    addi t0, t0, %lo(kern_init)
ffffffffc0200044:	04a28293          	addi	t0,t0,74 # ffffffffc020004a <kern_init>
    jr t0
ffffffffc0200048:	8282                	jr	t0

ffffffffc020004a <kern_init>:
void grade_backtrace(void);

int kern_init(void)
{
    extern char edata[], end[];
    memset(edata, 0, end - edata);
ffffffffc020004a:	000a0517          	auipc	a0,0xa0
ffffffffc020004e:	5ae50513          	addi	a0,a0,1454 # ffffffffc02a05f8 <buf>
ffffffffc0200052:	000a5617          	auipc	a2,0xa5
ffffffffc0200056:	a5660613          	addi	a2,a2,-1450 # ffffffffc02a4aa8 <end>
{
ffffffffc020005a:	1141                	addi	sp,sp,-16
    memset(edata, 0, end - edata);
ffffffffc020005c:	8e09                	sub	a2,a2,a0
ffffffffc020005e:	4581                	li	a1,0
{
ffffffffc0200060:	e406                	sd	ra,8(sp)
    memset(edata, 0, end - edata);
ffffffffc0200062:	391040ef          	jal	ra,ffffffffc0204bf2 <memset>
    dtb_init();
ffffffffc0200066:	4ee000ef          	jal	ra,ffffffffc0200554 <dtb_init>
    cons_init(); // init the console
ffffffffc020006a:	035000ef          	jal	ra,ffffffffc020089e <cons_init>

    const char *message = "(THU.CST) os is loading ...";
    cprintf("%s\n\n", message);
ffffffffc020006e:	00005597          	auipc	a1,0x5
ffffffffc0200072:	fb258593          	addi	a1,a1,-78 # ffffffffc0205020 <etext>
ffffffffc0200076:	00005517          	auipc	a0,0x5
ffffffffc020007a:	fca50513          	addi	a0,a0,-54 # ffffffffc0205040 <etext+0x20>
ffffffffc020007e:	062000ef          	jal	ra,ffffffffc02000e0 <cprintf>

    print_kerninfo();
ffffffffc0200082:	208000ef          	jal	ra,ffffffffc020028a <print_kerninfo>

    // grade_backtrace();

    pmm_init(); // init physical memory management
ffffffffc0200086:	566010ef          	jal	ra,ffffffffc02015ec <pmm_init>

    pic_init(); // init interrupt controller
ffffffffc020008a:	087000ef          	jal	ra,ffffffffc0200910 <pic_init>
    idt_init(); // init interrupt descriptor table
ffffffffc020008e:	091000ef          	jal	ra,ffffffffc020091e <idt_init>

    vmm_init();  // init virtual memory management
ffffffffc0200092:	5d0020ef          	jal	ra,ffffffffc0202662 <vmm_init>
    // 0 号搞完之后
    proc_init(); // init process table
ffffffffc0200096:	7b6040ef          	jal	ra,ffffffffc020484c <proc_init>

    clock_init();  // init clock interrupt
ffffffffc020009a:	7b0000ef          	jal	ra,ffffffffc020084a <clock_init>
    intr_enable(); // enable irq interrupt
ffffffffc020009e:	075000ef          	jal	ra,ffffffffc0200912 <intr_enable>
    // 1 号接棒
    cpu_idle(); // run idle process
ffffffffc02000a2:	1a1030ef          	jal	ra,ffffffffc0203a42 <cpu_idle>

ffffffffc02000a6 <cputch>:
 * cputch - writes a single character @c to stdout, and it will
 * increace the value of counter pointed by @cnt.
 * */
static void
cputch(int c, int *cnt)
{
ffffffffc02000a6:	1141                	addi	sp,sp,-16
ffffffffc02000a8:	e022                	sd	s0,0(sp)
ffffffffc02000aa:	e406                	sd	ra,8(sp)
ffffffffc02000ac:	842e                	mv	s0,a1
    cons_putc(c);
ffffffffc02000ae:	7f2000ef          	jal	ra,ffffffffc02008a0 <cons_putc>
    (*cnt)++;
ffffffffc02000b2:	401c                	lw	a5,0(s0)
}
ffffffffc02000b4:	60a2                	ld	ra,8(sp)
    (*cnt)++;
ffffffffc02000b6:	2785                	addiw	a5,a5,1
ffffffffc02000b8:	c01c                	sw	a5,0(s0)
}
ffffffffc02000ba:	6402                	ld	s0,0(sp)
ffffffffc02000bc:	0141                	addi	sp,sp,16
ffffffffc02000be:	8082                	ret

ffffffffc02000c0 <vcprintf>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want cprintf() instead.
 * */
int vcprintf(const char *fmt, va_list ap)
{
ffffffffc02000c0:	1101                	addi	sp,sp,-32
ffffffffc02000c2:	862a                	mv	a2,a0
ffffffffc02000c4:	86ae                	mv	a3,a1
    int cnt = 0;
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc02000c6:	00000517          	auipc	a0,0x0
ffffffffc02000ca:	fe050513          	addi	a0,a0,-32 # ffffffffc02000a6 <cputch>
ffffffffc02000ce:	006c                	addi	a1,sp,12
{
ffffffffc02000d0:	ec06                	sd	ra,24(sp)
    int cnt = 0;
ffffffffc02000d2:	c602                	sw	zero,12(sp)
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc02000d4:	3b5040ef          	jal	ra,ffffffffc0204c88 <vprintfmt>
    return cnt;
}
ffffffffc02000d8:	60e2                	ld	ra,24(sp)
ffffffffc02000da:	4532                	lw	a0,12(sp)
ffffffffc02000dc:	6105                	addi	sp,sp,32
ffffffffc02000de:	8082                	ret

ffffffffc02000e0 <cprintf>:
 *
 * The return value is the number of characters which would be
 * written to stdout.
 * */
int cprintf(const char *fmt, ...)
{
ffffffffc02000e0:	711d                	addi	sp,sp,-96
    va_list ap;
    int cnt;
    va_start(ap, fmt);
ffffffffc02000e2:	02810313          	addi	t1,sp,40 # ffffffffc0209028 <boot_page_table_sv39+0x28>
{
ffffffffc02000e6:	8e2a                	mv	t3,a0
ffffffffc02000e8:	f42e                	sd	a1,40(sp)
ffffffffc02000ea:	f832                	sd	a2,48(sp)
ffffffffc02000ec:	fc36                	sd	a3,56(sp)
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc02000ee:	00000517          	auipc	a0,0x0
ffffffffc02000f2:	fb850513          	addi	a0,a0,-72 # ffffffffc02000a6 <cputch>
ffffffffc02000f6:	004c                	addi	a1,sp,4
ffffffffc02000f8:	869a                	mv	a3,t1
ffffffffc02000fa:	8672                	mv	a2,t3
{
ffffffffc02000fc:	ec06                	sd	ra,24(sp)
ffffffffc02000fe:	e0ba                	sd	a4,64(sp)
ffffffffc0200100:	e4be                	sd	a5,72(sp)
ffffffffc0200102:	e8c2                	sd	a6,80(sp)
ffffffffc0200104:	ecc6                	sd	a7,88(sp)
    va_start(ap, fmt);
ffffffffc0200106:	e41a                	sd	t1,8(sp)
    int cnt = 0;
ffffffffc0200108:	c202                	sw	zero,4(sp)
    vprintfmt((void *)cputch, &cnt, fmt, ap);
ffffffffc020010a:	37f040ef          	jal	ra,ffffffffc0204c88 <vprintfmt>
    cnt = vcprintf(fmt, ap);
    va_end(ap);
    return cnt;
}
ffffffffc020010e:	60e2                	ld	ra,24(sp)
ffffffffc0200110:	4512                	lw	a0,4(sp)
ffffffffc0200112:	6125                	addi	sp,sp,96
ffffffffc0200114:	8082                	ret

ffffffffc0200116 <cputchar>:

/* cputchar - writes a single character to stdout */
void cputchar(int c)
{
    cons_putc(c);
ffffffffc0200116:	78a0006f          	j	ffffffffc02008a0 <cons_putc>

ffffffffc020011a <getchar>:
    return cnt;
}

/* getchar - reads a single non-zero character from stdin */
int getchar(void)
{
ffffffffc020011a:	1141                	addi	sp,sp,-16
ffffffffc020011c:	e406                	sd	ra,8(sp)
    int c;
    while ((c = cons_getc()) == 0)
ffffffffc020011e:	7b6000ef          	jal	ra,ffffffffc02008d4 <cons_getc>
ffffffffc0200122:	dd75                	beqz	a0,ffffffffc020011e <getchar+0x4>
        /* do nothing */;
    return c;
}
ffffffffc0200124:	60a2                	ld	ra,8(sp)
ffffffffc0200126:	0141                	addi	sp,sp,16
ffffffffc0200128:	8082                	ret

ffffffffc020012a <readline>:
 * The readline() function returns the text of the line read. If some errors
 * are happened, NULL is returned. The return value is a global variable,
 * thus it should be copied before it is used.
 * */
char *
readline(const char *prompt) {
ffffffffc020012a:	715d                	addi	sp,sp,-80
ffffffffc020012c:	e486                	sd	ra,72(sp)
ffffffffc020012e:	e0a6                	sd	s1,64(sp)
ffffffffc0200130:	fc4a                	sd	s2,56(sp)
ffffffffc0200132:	f84e                	sd	s3,48(sp)
ffffffffc0200134:	f452                	sd	s4,40(sp)
ffffffffc0200136:	f056                	sd	s5,32(sp)
ffffffffc0200138:	ec5a                	sd	s6,24(sp)
ffffffffc020013a:	e85e                	sd	s7,16(sp)
    if (prompt != NULL) {
ffffffffc020013c:	c901                	beqz	a0,ffffffffc020014c <readline+0x22>
ffffffffc020013e:	85aa                	mv	a1,a0
        cprintf("%s", prompt);
ffffffffc0200140:	00005517          	auipc	a0,0x5
ffffffffc0200144:	f0850513          	addi	a0,a0,-248 # ffffffffc0205048 <etext+0x28>
ffffffffc0200148:	f99ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
readline(const char *prompt) {
ffffffffc020014c:	4481                	li	s1,0
    while (1) {
        c = getchar();
        if (c < 0) {
            return NULL;
        }
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc020014e:	497d                	li	s2,31
            cputchar(c);
            buf[i ++] = c;
        }
        else if (c == '\b' && i > 0) {
ffffffffc0200150:	49a1                	li	s3,8
            cputchar(c);
            i --;
        }
        else if (c == '\n' || c == '\r') {
ffffffffc0200152:	4aa9                	li	s5,10
ffffffffc0200154:	4b35                	li	s6,13
            buf[i ++] = c;
ffffffffc0200156:	000a0b97          	auipc	s7,0xa0
ffffffffc020015a:	4a2b8b93          	addi	s7,s7,1186 # ffffffffc02a05f8 <buf>
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc020015e:	3fe00a13          	li	s4,1022
        c = getchar();
ffffffffc0200162:	fb9ff0ef          	jal	ra,ffffffffc020011a <getchar>
        if (c < 0) {
ffffffffc0200166:	00054a63          	bltz	a0,ffffffffc020017a <readline+0x50>
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc020016a:	00a95a63          	bge	s2,a0,ffffffffc020017e <readline+0x54>
ffffffffc020016e:	029a5263          	bge	s4,s1,ffffffffc0200192 <readline+0x68>
        c = getchar();
ffffffffc0200172:	fa9ff0ef          	jal	ra,ffffffffc020011a <getchar>
        if (c < 0) {
ffffffffc0200176:	fe055ae3          	bgez	a0,ffffffffc020016a <readline+0x40>
            return NULL;
ffffffffc020017a:	4501                	li	a0,0
ffffffffc020017c:	a091                	j	ffffffffc02001c0 <readline+0x96>
        else if (c == '\b' && i > 0) {
ffffffffc020017e:	03351463          	bne	a0,s3,ffffffffc02001a6 <readline+0x7c>
ffffffffc0200182:	e8a9                	bnez	s1,ffffffffc02001d4 <readline+0xaa>
        c = getchar();
ffffffffc0200184:	f97ff0ef          	jal	ra,ffffffffc020011a <getchar>
        if (c < 0) {
ffffffffc0200188:	fe0549e3          	bltz	a0,ffffffffc020017a <readline+0x50>
        else if (c >= ' ' && i < BUFSIZE - 1) {
ffffffffc020018c:	fea959e3          	bge	s2,a0,ffffffffc020017e <readline+0x54>
ffffffffc0200190:	4481                	li	s1,0
            cputchar(c);
ffffffffc0200192:	e42a                	sd	a0,8(sp)
ffffffffc0200194:	f83ff0ef          	jal	ra,ffffffffc0200116 <cputchar>
            buf[i ++] = c;
ffffffffc0200198:	6522                	ld	a0,8(sp)
ffffffffc020019a:	009b87b3          	add	a5,s7,s1
ffffffffc020019e:	2485                	addiw	s1,s1,1
ffffffffc02001a0:	00a78023          	sb	a0,0(a5)
ffffffffc02001a4:	bf7d                	j	ffffffffc0200162 <readline+0x38>
        else if (c == '\n' || c == '\r') {
ffffffffc02001a6:	01550463          	beq	a0,s5,ffffffffc02001ae <readline+0x84>
ffffffffc02001aa:	fb651ce3          	bne	a0,s6,ffffffffc0200162 <readline+0x38>
            cputchar(c);
ffffffffc02001ae:	f69ff0ef          	jal	ra,ffffffffc0200116 <cputchar>
            buf[i] = '\0';
ffffffffc02001b2:	000a0517          	auipc	a0,0xa0
ffffffffc02001b6:	44650513          	addi	a0,a0,1094 # ffffffffc02a05f8 <buf>
ffffffffc02001ba:	94aa                	add	s1,s1,a0
ffffffffc02001bc:	00048023          	sb	zero,0(s1)
            return buf;
        }
    }
}
ffffffffc02001c0:	60a6                	ld	ra,72(sp)
ffffffffc02001c2:	6486                	ld	s1,64(sp)
ffffffffc02001c4:	7962                	ld	s2,56(sp)
ffffffffc02001c6:	79c2                	ld	s3,48(sp)
ffffffffc02001c8:	7a22                	ld	s4,40(sp)
ffffffffc02001ca:	7a82                	ld	s5,32(sp)
ffffffffc02001cc:	6b62                	ld	s6,24(sp)
ffffffffc02001ce:	6bc2                	ld	s7,16(sp)
ffffffffc02001d0:	6161                	addi	sp,sp,80
ffffffffc02001d2:	8082                	ret
            cputchar(c);
ffffffffc02001d4:	4521                	li	a0,8
ffffffffc02001d6:	f41ff0ef          	jal	ra,ffffffffc0200116 <cputchar>
            i --;
ffffffffc02001da:	34fd                	addiw	s1,s1,-1
ffffffffc02001dc:	b759                	j	ffffffffc0200162 <readline+0x38>

ffffffffc02001de <__panic>:
 * __panic - __panic is called on unresolvable fatal errors. it prints
 * "panic: 'message'", and then enters the kernel monitor.
 * */
void __panic(const char *file, int line, const char *fmt, ...)
{
    if (is_panic)
ffffffffc02001de:	000a5317          	auipc	t1,0xa5
ffffffffc02001e2:	81a30313          	addi	t1,t1,-2022 # ffffffffc02a49f8 <is_panic>
ffffffffc02001e6:	00033e03          	ld	t3,0(t1)
{
ffffffffc02001ea:	715d                	addi	sp,sp,-80
ffffffffc02001ec:	ec06                	sd	ra,24(sp)
ffffffffc02001ee:	e822                	sd	s0,16(sp)
ffffffffc02001f0:	f436                	sd	a3,40(sp)
ffffffffc02001f2:	f83a                	sd	a4,48(sp)
ffffffffc02001f4:	fc3e                	sd	a5,56(sp)
ffffffffc02001f6:	e0c2                	sd	a6,64(sp)
ffffffffc02001f8:	e4c6                	sd	a7,72(sp)
    if (is_panic)
ffffffffc02001fa:	020e1a63          	bnez	t3,ffffffffc020022e <__panic+0x50>
    {
        goto panic_dead;
    }
    is_panic = 1;
ffffffffc02001fe:	4785                	li	a5,1
ffffffffc0200200:	00f33023          	sd	a5,0(t1)

    // print the 'message'
    va_list ap;
    va_start(ap, fmt);
ffffffffc0200204:	8432                	mv	s0,a2
ffffffffc0200206:	103c                	addi	a5,sp,40
    cprintf("kernel panic at %s:%d:\n    ", file, line);
ffffffffc0200208:	862e                	mv	a2,a1
ffffffffc020020a:	85aa                	mv	a1,a0
ffffffffc020020c:	00005517          	auipc	a0,0x5
ffffffffc0200210:	e4450513          	addi	a0,a0,-444 # ffffffffc0205050 <etext+0x30>
    va_start(ap, fmt);
ffffffffc0200214:	e43e                	sd	a5,8(sp)
    cprintf("kernel panic at %s:%d:\n    ", file, line);
ffffffffc0200216:	ecbff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    vcprintf(fmt, ap);
ffffffffc020021a:	65a2                	ld	a1,8(sp)
ffffffffc020021c:	8522                	mv	a0,s0
ffffffffc020021e:	ea3ff0ef          	jal	ra,ffffffffc02000c0 <vcprintf>
    cprintf("\n");
ffffffffc0200222:	00006517          	auipc	a0,0x6
ffffffffc0200226:	b4e50513          	addi	a0,a0,-1202 # ffffffffc0205d70 <commands+0xaa8>
ffffffffc020022a:	eb7ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
#endif
}

static inline void sbi_shutdown(void)
{
	SBI_CALL_0(SBI_SHUTDOWN);
ffffffffc020022e:	4501                	li	a0,0
ffffffffc0200230:	4581                	li	a1,0
ffffffffc0200232:	4601                	li	a2,0
ffffffffc0200234:	48a1                	li	a7,8
ffffffffc0200236:	00000073          	ecall
    va_end(ap);

panic_dead:
    // No debug monitor here
    sbi_shutdown();
    intr_disable();
ffffffffc020023a:	6de000ef          	jal	ra,ffffffffc0200918 <intr_disable>
    while (1)
    {
        kmonitor(NULL);
ffffffffc020023e:	4501                	li	a0,0
ffffffffc0200240:	174000ef          	jal	ra,ffffffffc02003b4 <kmonitor>
    while (1)
ffffffffc0200244:	bfed                	j	ffffffffc020023e <__panic+0x60>

ffffffffc0200246 <__warn>:
    }
}

/* __warn - like panic, but don't */
void __warn(const char *file, int line, const char *fmt, ...)
{
ffffffffc0200246:	715d                	addi	sp,sp,-80
ffffffffc0200248:	832e                	mv	t1,a1
ffffffffc020024a:	e822                	sd	s0,16(sp)
    va_list ap;
    va_start(ap, fmt);
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc020024c:	85aa                	mv	a1,a0
{
ffffffffc020024e:	8432                	mv	s0,a2
ffffffffc0200250:	fc3e                	sd	a5,56(sp)
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc0200252:	861a                	mv	a2,t1
    va_start(ap, fmt);
ffffffffc0200254:	103c                	addi	a5,sp,40
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc0200256:	00005517          	auipc	a0,0x5
ffffffffc020025a:	e1a50513          	addi	a0,a0,-486 # ffffffffc0205070 <etext+0x50>
{
ffffffffc020025e:	ec06                	sd	ra,24(sp)
ffffffffc0200260:	f436                	sd	a3,40(sp)
ffffffffc0200262:	f83a                	sd	a4,48(sp)
ffffffffc0200264:	e0c2                	sd	a6,64(sp)
ffffffffc0200266:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
ffffffffc0200268:	e43e                	sd	a5,8(sp)
    cprintf("kernel warning at %s:%d:\n    ", file, line);
ffffffffc020026a:	e77ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    vcprintf(fmt, ap);
ffffffffc020026e:	65a2                	ld	a1,8(sp)
ffffffffc0200270:	8522                	mv	a0,s0
ffffffffc0200272:	e4fff0ef          	jal	ra,ffffffffc02000c0 <vcprintf>
    cprintf("\n");
ffffffffc0200276:	00006517          	auipc	a0,0x6
ffffffffc020027a:	afa50513          	addi	a0,a0,-1286 # ffffffffc0205d70 <commands+0xaa8>
ffffffffc020027e:	e63ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    va_end(ap);
}
ffffffffc0200282:	60e2                	ld	ra,24(sp)
ffffffffc0200284:	6442                	ld	s0,16(sp)
ffffffffc0200286:	6161                	addi	sp,sp,80
ffffffffc0200288:	8082                	ret

ffffffffc020028a <print_kerninfo>:
 * print_kerninfo - print the information about kernel, including the location
 * of kernel entry, the start addresses of data and text segements, the start
 * address of free memory and how many memory that kernel has used.
 * */
void print_kerninfo(void)
{
ffffffffc020028a:	1141                	addi	sp,sp,-16
    extern char etext[], edata[], end[], kern_init[];
    cprintf("Special kernel symbols:\n");
ffffffffc020028c:	00005517          	auipc	a0,0x5
ffffffffc0200290:	e0450513          	addi	a0,a0,-508 # ffffffffc0205090 <etext+0x70>
{
ffffffffc0200294:	e406                	sd	ra,8(sp)
    cprintf("Special kernel symbols:\n");
ffffffffc0200296:	e4bff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  entry  0x%08x (virtual)\n", kern_init);
ffffffffc020029a:	00000597          	auipc	a1,0x0
ffffffffc020029e:	db058593          	addi	a1,a1,-592 # ffffffffc020004a <kern_init>
ffffffffc02002a2:	00005517          	auipc	a0,0x5
ffffffffc02002a6:	e0e50513          	addi	a0,a0,-498 # ffffffffc02050b0 <etext+0x90>
ffffffffc02002aa:	e37ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  etext  0x%08x (virtual)\n", etext);
ffffffffc02002ae:	00005597          	auipc	a1,0x5
ffffffffc02002b2:	d7258593          	addi	a1,a1,-654 # ffffffffc0205020 <etext>
ffffffffc02002b6:	00005517          	auipc	a0,0x5
ffffffffc02002ba:	e1a50513          	addi	a0,a0,-486 # ffffffffc02050d0 <etext+0xb0>
ffffffffc02002be:	e23ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  edata  0x%08x (virtual)\n", edata);
ffffffffc02002c2:	000a0597          	auipc	a1,0xa0
ffffffffc02002c6:	33658593          	addi	a1,a1,822 # ffffffffc02a05f8 <buf>
ffffffffc02002ca:	00005517          	auipc	a0,0x5
ffffffffc02002ce:	e2650513          	addi	a0,a0,-474 # ffffffffc02050f0 <etext+0xd0>
ffffffffc02002d2:	e0fff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  end    0x%08x (virtual)\n", end);
ffffffffc02002d6:	000a4597          	auipc	a1,0xa4
ffffffffc02002da:	7d258593          	addi	a1,a1,2002 # ffffffffc02a4aa8 <end>
ffffffffc02002de:	00005517          	auipc	a0,0x5
ffffffffc02002e2:	e3250513          	addi	a0,a0,-462 # ffffffffc0205110 <etext+0xf0>
ffffffffc02002e6:	dfbff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("Kernel executable memory footprint: %dKB\n",
            (end - kern_init + 1023) / 1024);
ffffffffc02002ea:	000a5597          	auipc	a1,0xa5
ffffffffc02002ee:	bbd58593          	addi	a1,a1,-1091 # ffffffffc02a4ea7 <end+0x3ff>
ffffffffc02002f2:	00000797          	auipc	a5,0x0
ffffffffc02002f6:	d5878793          	addi	a5,a5,-680 # ffffffffc020004a <kern_init>
ffffffffc02002fa:	40f587b3          	sub	a5,a1,a5
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc02002fe:	43f7d593          	srai	a1,a5,0x3f
}
ffffffffc0200302:	60a2                	ld	ra,8(sp)
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc0200304:	3ff5f593          	andi	a1,a1,1023
ffffffffc0200308:	95be                	add	a1,a1,a5
ffffffffc020030a:	85a9                	srai	a1,a1,0xa
ffffffffc020030c:	00005517          	auipc	a0,0x5
ffffffffc0200310:	e2450513          	addi	a0,a0,-476 # ffffffffc0205130 <etext+0x110>
}
ffffffffc0200314:	0141                	addi	sp,sp,16
    cprintf("Kernel executable memory footprint: %dKB\n",
ffffffffc0200316:	b3e9                	j	ffffffffc02000e0 <cprintf>

ffffffffc0200318 <print_stackframe>:
 * jumping
 * to the kernel entry, the value of ebp has been set to zero, that's the
 * boundary.
 * */
void print_stackframe(void)
{
ffffffffc0200318:	1141                	addi	sp,sp,-16
    panic("Not Implemented!");
ffffffffc020031a:	00005617          	auipc	a2,0x5
ffffffffc020031e:	e4660613          	addi	a2,a2,-442 # ffffffffc0205160 <etext+0x140>
ffffffffc0200322:	04f00593          	li	a1,79
ffffffffc0200326:	00005517          	auipc	a0,0x5
ffffffffc020032a:	e5250513          	addi	a0,a0,-430 # ffffffffc0205178 <etext+0x158>
{
ffffffffc020032e:	e406                	sd	ra,8(sp)
    panic("Not Implemented!");
ffffffffc0200330:	eafff0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0200334 <mon_help>:
    }
}

/* mon_help - print the information about mon_* functions */
int mon_help(int argc, char **argv, struct trapframe *tf)
{
ffffffffc0200334:	1141                	addi	sp,sp,-16
    int i;
    for (i = 0; i < NCOMMANDS; i++)
    {
        cprintf("%s - %s\n", commands[i].name, commands[i].desc);
ffffffffc0200336:	00005617          	auipc	a2,0x5
ffffffffc020033a:	e5a60613          	addi	a2,a2,-422 # ffffffffc0205190 <etext+0x170>
ffffffffc020033e:	00005597          	auipc	a1,0x5
ffffffffc0200342:	e7258593          	addi	a1,a1,-398 # ffffffffc02051b0 <etext+0x190>
ffffffffc0200346:	00005517          	auipc	a0,0x5
ffffffffc020034a:	e7250513          	addi	a0,a0,-398 # ffffffffc02051b8 <etext+0x198>
{
ffffffffc020034e:	e406                	sd	ra,8(sp)
        cprintf("%s - %s\n", commands[i].name, commands[i].desc);
ffffffffc0200350:	d91ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
ffffffffc0200354:	00005617          	auipc	a2,0x5
ffffffffc0200358:	e7460613          	addi	a2,a2,-396 # ffffffffc02051c8 <etext+0x1a8>
ffffffffc020035c:	00005597          	auipc	a1,0x5
ffffffffc0200360:	e9458593          	addi	a1,a1,-364 # ffffffffc02051f0 <etext+0x1d0>
ffffffffc0200364:	00005517          	auipc	a0,0x5
ffffffffc0200368:	e5450513          	addi	a0,a0,-428 # ffffffffc02051b8 <etext+0x198>
ffffffffc020036c:	d75ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
ffffffffc0200370:	00005617          	auipc	a2,0x5
ffffffffc0200374:	e9060613          	addi	a2,a2,-368 # ffffffffc0205200 <etext+0x1e0>
ffffffffc0200378:	00005597          	auipc	a1,0x5
ffffffffc020037c:	ea858593          	addi	a1,a1,-344 # ffffffffc0205220 <etext+0x200>
ffffffffc0200380:	00005517          	auipc	a0,0x5
ffffffffc0200384:	e3850513          	addi	a0,a0,-456 # ffffffffc02051b8 <etext+0x198>
ffffffffc0200388:	d59ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    }
    return 0;
}
ffffffffc020038c:	60a2                	ld	ra,8(sp)
ffffffffc020038e:	4501                	li	a0,0
ffffffffc0200390:	0141                	addi	sp,sp,16
ffffffffc0200392:	8082                	ret

ffffffffc0200394 <mon_kerninfo>:
/* *
 * mon_kerninfo - call print_kerninfo in kern/debug/kdebug.c to
 * print the memory occupancy in kernel.
 * */
int mon_kerninfo(int argc, char **argv, struct trapframe *tf)
{
ffffffffc0200394:	1141                	addi	sp,sp,-16
ffffffffc0200396:	e406                	sd	ra,8(sp)
    print_kerninfo();
ffffffffc0200398:	ef3ff0ef          	jal	ra,ffffffffc020028a <print_kerninfo>
    return 0;
}
ffffffffc020039c:	60a2                	ld	ra,8(sp)
ffffffffc020039e:	4501                	li	a0,0
ffffffffc02003a0:	0141                	addi	sp,sp,16
ffffffffc02003a2:	8082                	ret

ffffffffc02003a4 <mon_backtrace>:
/* *
 * mon_backtrace - call print_stackframe in kern/debug/kdebug.c to
 * print a backtrace of the stack.
 * */
int mon_backtrace(int argc, char **argv, struct trapframe *tf)
{
ffffffffc02003a4:	1141                	addi	sp,sp,-16
ffffffffc02003a6:	e406                	sd	ra,8(sp)
    print_stackframe();
ffffffffc02003a8:	f71ff0ef          	jal	ra,ffffffffc0200318 <print_stackframe>
    return 0;
}
ffffffffc02003ac:	60a2                	ld	ra,8(sp)
ffffffffc02003ae:	4501                	li	a0,0
ffffffffc02003b0:	0141                	addi	sp,sp,16
ffffffffc02003b2:	8082                	ret

ffffffffc02003b4 <kmonitor>:
{
ffffffffc02003b4:	7115                	addi	sp,sp,-224
ffffffffc02003b6:	e962                	sd	s8,144(sp)
ffffffffc02003b8:	8c2a                	mv	s8,a0
    cprintf("Welcome to the kernel debug monitor!!\n");
ffffffffc02003ba:	00005517          	auipc	a0,0x5
ffffffffc02003be:	e7650513          	addi	a0,a0,-394 # ffffffffc0205230 <etext+0x210>
{
ffffffffc02003c2:	ed86                	sd	ra,216(sp)
ffffffffc02003c4:	e9a2                	sd	s0,208(sp)
ffffffffc02003c6:	e5a6                	sd	s1,200(sp)
ffffffffc02003c8:	e1ca                	sd	s2,192(sp)
ffffffffc02003ca:	fd4e                	sd	s3,184(sp)
ffffffffc02003cc:	f952                	sd	s4,176(sp)
ffffffffc02003ce:	f556                	sd	s5,168(sp)
ffffffffc02003d0:	f15a                	sd	s6,160(sp)
ffffffffc02003d2:	ed5e                	sd	s7,152(sp)
ffffffffc02003d4:	e566                	sd	s9,136(sp)
ffffffffc02003d6:	e16a                	sd	s10,128(sp)
    cprintf("Welcome to the kernel debug monitor!!\n");
ffffffffc02003d8:	d09ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("Type 'help' for a list of commands.\n");
ffffffffc02003dc:	00005517          	auipc	a0,0x5
ffffffffc02003e0:	e7c50513          	addi	a0,a0,-388 # ffffffffc0205258 <etext+0x238>
ffffffffc02003e4:	cfdff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    if (tf != NULL)
ffffffffc02003e8:	000c0563          	beqz	s8,ffffffffc02003f2 <kmonitor+0x3e>
        print_trapframe(tf);
ffffffffc02003ec:	8562                	mv	a0,s8
ffffffffc02003ee:	718000ef          	jal	ra,ffffffffc0200b06 <print_trapframe>
ffffffffc02003f2:	00005c97          	auipc	s9,0x5
ffffffffc02003f6:	ed6c8c93          	addi	s9,s9,-298 # ffffffffc02052c8 <commands>
        if ((buf = readline("K> ")) != NULL)
ffffffffc02003fa:	00005997          	auipc	s3,0x5
ffffffffc02003fe:	e8698993          	addi	s3,s3,-378 # ffffffffc0205280 <etext+0x260>
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL)
ffffffffc0200402:	00005917          	auipc	s2,0x5
ffffffffc0200406:	e8690913          	addi	s2,s2,-378 # ffffffffc0205288 <etext+0x268>
        if (argc == MAXARGS - 1)
ffffffffc020040a:	4a3d                	li	s4,15
            cprintf("Too many arguments (max %d).\n", MAXARGS);
ffffffffc020040c:	00005b17          	auipc	s6,0x5
ffffffffc0200410:	e84b0b13          	addi	s6,s6,-380 # ffffffffc0205290 <etext+0x270>
ffffffffc0200414:	00005a97          	auipc	s5,0x5
ffffffffc0200418:	d9ca8a93          	addi	s5,s5,-612 # ffffffffc02051b0 <etext+0x190>
    for (i = 0; i < NCOMMANDS; i++)
ffffffffc020041c:	4b8d                	li	s7,3
        if ((buf = readline("K> ")) != NULL)
ffffffffc020041e:	854e                	mv	a0,s3
ffffffffc0200420:	d0bff0ef          	jal	ra,ffffffffc020012a <readline>
ffffffffc0200424:	842a                	mv	s0,a0
ffffffffc0200426:	dd65                	beqz	a0,ffffffffc020041e <kmonitor+0x6a>
ffffffffc0200428:	00054583          	lbu	a1,0(a0)
    int argc = 0;
ffffffffc020042c:	4481                	li	s1,0
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL)
ffffffffc020042e:	c999                	beqz	a1,ffffffffc0200444 <kmonitor+0x90>
ffffffffc0200430:	854a                	mv	a0,s2
ffffffffc0200432:	7aa040ef          	jal	ra,ffffffffc0204bdc <strchr>
ffffffffc0200436:	c925                	beqz	a0,ffffffffc02004a6 <kmonitor+0xf2>
            *buf++ = '\0';
ffffffffc0200438:	00144583          	lbu	a1,1(s0)
ffffffffc020043c:	00040023          	sb	zero,0(s0)
ffffffffc0200440:	0405                	addi	s0,s0,1
        while (*buf != '\0' && strchr(WHITESPACE, *buf) != NULL)
ffffffffc0200442:	f5fd                	bnez	a1,ffffffffc0200430 <kmonitor+0x7c>
    if (argc == 0)
ffffffffc0200444:	dce9                	beqz	s1,ffffffffc020041e <kmonitor+0x6a>
        if (strcmp(commands[i].name, argv[0]) == 0)
ffffffffc0200446:	6582                	ld	a1,0(sp)
ffffffffc0200448:	00005d17          	auipc	s10,0x5
ffffffffc020044c:	e80d0d13          	addi	s10,s10,-384 # ffffffffc02052c8 <commands>
ffffffffc0200450:	8556                	mv	a0,s5
    for (i = 0; i < NCOMMANDS; i++)
ffffffffc0200452:	4401                	li	s0,0
        if (strcmp(commands[i].name, argv[0]) == 0)
ffffffffc0200454:	0d61                	addi	s10,s10,24
ffffffffc0200456:	742040ef          	jal	ra,ffffffffc0204b98 <strcmp>
ffffffffc020045a:	c919                	beqz	a0,ffffffffc0200470 <kmonitor+0xbc>
    for (i = 0; i < NCOMMANDS; i++)
ffffffffc020045c:	2405                	addiw	s0,s0,1
ffffffffc020045e:	09740463          	beq	s0,s7,ffffffffc02004e6 <kmonitor+0x132>
ffffffffc0200462:	000d3503          	ld	a0,0(s10)
        if (strcmp(commands[i].name, argv[0]) == 0)
ffffffffc0200466:	6582                	ld	a1,0(sp)
ffffffffc0200468:	0d61                	addi	s10,s10,24
ffffffffc020046a:	72e040ef          	jal	ra,ffffffffc0204b98 <strcmp>
ffffffffc020046e:	f57d                	bnez	a0,ffffffffc020045c <kmonitor+0xa8>
            return commands[i].func(argc - 1, argv + 1, tf);
ffffffffc0200470:	00141793          	slli	a5,s0,0x1
ffffffffc0200474:	97a2                	add	a5,a5,s0
ffffffffc0200476:	078e                	slli	a5,a5,0x3
ffffffffc0200478:	97e6                	add	a5,a5,s9
ffffffffc020047a:	6b9c                	ld	a5,16(a5)
ffffffffc020047c:	8662                	mv	a2,s8
ffffffffc020047e:	002c                	addi	a1,sp,8
ffffffffc0200480:	fff4851b          	addiw	a0,s1,-1
ffffffffc0200484:	9782                	jalr	a5
            if (runcmd(buf, tf) < 0)
ffffffffc0200486:	f8055ce3          	bgez	a0,ffffffffc020041e <kmonitor+0x6a>
}
ffffffffc020048a:	60ee                	ld	ra,216(sp)
ffffffffc020048c:	644e                	ld	s0,208(sp)
ffffffffc020048e:	64ae                	ld	s1,200(sp)
ffffffffc0200490:	690e                	ld	s2,192(sp)
ffffffffc0200492:	79ea                	ld	s3,184(sp)
ffffffffc0200494:	7a4a                	ld	s4,176(sp)
ffffffffc0200496:	7aaa                	ld	s5,168(sp)
ffffffffc0200498:	7b0a                	ld	s6,160(sp)
ffffffffc020049a:	6bea                	ld	s7,152(sp)
ffffffffc020049c:	6c4a                	ld	s8,144(sp)
ffffffffc020049e:	6caa                	ld	s9,136(sp)
ffffffffc02004a0:	6d0a                	ld	s10,128(sp)
ffffffffc02004a2:	612d                	addi	sp,sp,224
ffffffffc02004a4:	8082                	ret
        if (*buf == '\0')
ffffffffc02004a6:	00044783          	lbu	a5,0(s0)
ffffffffc02004aa:	dfc9                	beqz	a5,ffffffffc0200444 <kmonitor+0x90>
        if (argc == MAXARGS - 1)
ffffffffc02004ac:	03448863          	beq	s1,s4,ffffffffc02004dc <kmonitor+0x128>
        argv[argc++] = buf;
ffffffffc02004b0:	00349793          	slli	a5,s1,0x3
ffffffffc02004b4:	0118                	addi	a4,sp,128
ffffffffc02004b6:	97ba                	add	a5,a5,a4
ffffffffc02004b8:	f887b023          	sd	s0,-128(a5)
        while (*buf != '\0' && strchr(WHITESPACE, *buf) == NULL)
ffffffffc02004bc:	00044583          	lbu	a1,0(s0)
        argv[argc++] = buf;
ffffffffc02004c0:	2485                	addiw	s1,s1,1
        while (*buf != '\0' && strchr(WHITESPACE, *buf) == NULL)
ffffffffc02004c2:	e591                	bnez	a1,ffffffffc02004ce <kmonitor+0x11a>
ffffffffc02004c4:	b749                	j	ffffffffc0200446 <kmonitor+0x92>
ffffffffc02004c6:	00144583          	lbu	a1,1(s0)
            buf++;
ffffffffc02004ca:	0405                	addi	s0,s0,1
        while (*buf != '\0' && strchr(WHITESPACE, *buf) == NULL)
ffffffffc02004cc:	ddad                	beqz	a1,ffffffffc0200446 <kmonitor+0x92>
ffffffffc02004ce:	854a                	mv	a0,s2
ffffffffc02004d0:	70c040ef          	jal	ra,ffffffffc0204bdc <strchr>
ffffffffc02004d4:	d96d                	beqz	a0,ffffffffc02004c6 <kmonitor+0x112>
ffffffffc02004d6:	00044583          	lbu	a1,0(s0)
ffffffffc02004da:	bf91                	j	ffffffffc020042e <kmonitor+0x7a>
            cprintf("Too many arguments (max %d).\n", MAXARGS);
ffffffffc02004dc:	45c1                	li	a1,16
ffffffffc02004de:	855a                	mv	a0,s6
ffffffffc02004e0:	c01ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
ffffffffc02004e4:	b7f1                	j	ffffffffc02004b0 <kmonitor+0xfc>
    cprintf("Unknown command '%s'\n", argv[0]);
ffffffffc02004e6:	6582                	ld	a1,0(sp)
ffffffffc02004e8:	00005517          	auipc	a0,0x5
ffffffffc02004ec:	dc850513          	addi	a0,a0,-568 # ffffffffc02052b0 <etext+0x290>
ffffffffc02004f0:	bf1ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    return 0;
ffffffffc02004f4:	b72d                	j	ffffffffc020041e <kmonitor+0x6a>

ffffffffc02004f6 <fdt64_to_cpu>:
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
}

static uint64_t fdt64_to_cpu(uint64_t x) {
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
           fdt32_to_cpu(x >> 32);
ffffffffc02004f6:	42055693          	srai	a3,a0,0x20
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02004fa:	0085571b          	srliw	a4,a0,0x8
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02004fe:	01855e1b          	srliw	t3,a0,0x18
ffffffffc0200502:	0186d31b          	srliw	t1,a3,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200506:	00ff07b7          	lui	a5,0xff0
ffffffffc020050a:	0185189b          	slliw	a7,a0,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020050e:	0105561b          	srliw	a2,a0,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200512:	0186981b          	slliw	a6,a3,0x18
ffffffffc0200516:	8161                	srli	a0,a0,0x18
ffffffffc0200518:	0107171b          	slliw	a4,a4,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020051c:	0106d69b          	srliw	a3,a3,0x10
ffffffffc0200520:	65c1                	lui	a1,0x10
ffffffffc0200522:	15fd                	addi	a1,a1,-1
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200524:	8f7d                	and	a4,a4,a5
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200526:	00686833          	or	a6,a6,t1
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020052a:	8fe9                	and	a5,a5,a0
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020052c:	0086969b          	slliw	a3,a3,0x8
ffffffffc0200530:	01c8e8b3          	or	a7,a7,t3
ffffffffc0200534:	0086161b          	slliw	a2,a2,0x8
ffffffffc0200538:	0107e7b3          	or	a5,a5,a6
ffffffffc020053c:	8eed                	and	a3,a3,a1
ffffffffc020053e:	01176533          	or	a0,a4,a7
ffffffffc0200542:	8fd5                	or	a5,a5,a3
ffffffffc0200544:	00b67733          	and	a4,a2,a1
ffffffffc0200548:	8d59                	or	a0,a0,a4
           fdt32_to_cpu(x >> 32);
ffffffffc020054a:	1782                	slli	a5,a5,0x20
ffffffffc020054c:	9381                	srli	a5,a5,0x20
    return ((uint64_t)fdt32_to_cpu(x & 0xffffffff) << 32) | 
ffffffffc020054e:	1502                	slli	a0,a0,0x20
}
ffffffffc0200550:	8d5d                	or	a0,a0,a5
ffffffffc0200552:	8082                	ret

ffffffffc0200554 <dtb_init>:

// 保存解析出的系统物理内存信息
static uint64_t memory_base = 0;
static uint64_t memory_size = 0;

void dtb_init(void) {
ffffffffc0200554:	7159                	addi	sp,sp,-112
    cprintf("DTB Init\n");
ffffffffc0200556:	00005517          	auipc	a0,0x5
ffffffffc020055a:	dba50513          	addi	a0,a0,-582 # ffffffffc0205310 <commands+0x48>
void dtb_init(void) {
ffffffffc020055e:	f486                	sd	ra,104(sp)
ffffffffc0200560:	f0a2                	sd	s0,96(sp)
ffffffffc0200562:	e0d2                	sd	s4,64(sp)
ffffffffc0200564:	eca6                	sd	s1,88(sp)
ffffffffc0200566:	e8ca                	sd	s2,80(sp)
ffffffffc0200568:	e4ce                	sd	s3,72(sp)
ffffffffc020056a:	fc56                	sd	s5,56(sp)
ffffffffc020056c:	f85a                	sd	s6,48(sp)
ffffffffc020056e:	f45e                	sd	s7,40(sp)
ffffffffc0200570:	f062                	sd	s8,32(sp)
ffffffffc0200572:	ec66                	sd	s9,24(sp)
ffffffffc0200574:	e86a                	sd	s10,16(sp)
ffffffffc0200576:	e46e                	sd	s11,8(sp)
    cprintf("DTB Init\n");
ffffffffc0200578:	b69ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("HartID: %ld\n", boot_hartid);
ffffffffc020057c:	0000a597          	auipc	a1,0xa
ffffffffc0200580:	a845b583          	ld	a1,-1404(a1) # ffffffffc020a000 <boot_hartid>
ffffffffc0200584:	00005517          	auipc	a0,0x5
ffffffffc0200588:	d9c50513          	addi	a0,a0,-612 # ffffffffc0205320 <commands+0x58>
ffffffffc020058c:	b55ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("DTB Address: 0x%lx\n", boot_dtb);
ffffffffc0200590:	0000a417          	auipc	s0,0xa
ffffffffc0200594:	a7840413          	addi	s0,s0,-1416 # ffffffffc020a008 <boot_dtb>
ffffffffc0200598:	600c                	ld	a1,0(s0)
ffffffffc020059a:	00005517          	auipc	a0,0x5
ffffffffc020059e:	d9650513          	addi	a0,a0,-618 # ffffffffc0205330 <commands+0x68>
ffffffffc02005a2:	b3fff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    
    if (boot_dtb == 0) {
ffffffffc02005a6:	00043a03          	ld	s4,0(s0)
        cprintf("Error: DTB address is null\n");
ffffffffc02005aa:	00005517          	auipc	a0,0x5
ffffffffc02005ae:	d9e50513          	addi	a0,a0,-610 # ffffffffc0205348 <commands+0x80>
    if (boot_dtb == 0) {
ffffffffc02005b2:	120a0363          	beqz	s4,ffffffffc02006d8 <dtb_init+0x184>
        return;
    }
    
    // 转换为虚拟地址
    uintptr_t dtb_vaddr = boot_dtb + PHYSICAL_MEMORY_OFFSET;
ffffffffc02005b6:	57f5                	li	a5,-3
ffffffffc02005b8:	07fa                	slli	a5,a5,0x1e
ffffffffc02005ba:	00fa0633          	add	a2,s4,a5
    const struct fdt_header *header = (const struct fdt_header *)dtb_vaddr;
    
    // 验证DTB
    uint32_t magic = fdt32_to_cpu(header->magic);
ffffffffc02005be:	421c                	lw	a5,0(a2)
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02005c0:	00ff0537          	lui	a0,0xff0
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02005c4:	0187d69b          	srliw	a3,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02005c8:	0087d71b          	srliw	a4,a5,0x8
ffffffffc02005cc:	0187959b          	slliw	a1,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02005d0:	8dd5                	or	a1,a1,a3
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02005d2:	0107171b          	slliw	a4,a4,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02005d6:	0107d79b          	srliw	a5,a5,0x10
ffffffffc02005da:	66c1                	lui	a3,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02005dc:	8f69                	and	a4,a4,a0
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02005de:	0087979b          	slliw	a5,a5,0x8
ffffffffc02005e2:	16fd                	addi	a3,a3,-1
ffffffffc02005e4:	8dd9                	or	a1,a1,a4
ffffffffc02005e6:	8ff5                	and	a5,a5,a3
ffffffffc02005e8:	8fcd                	or	a5,a5,a1
ffffffffc02005ea:	0007859b          	sext.w	a1,a5
    if (magic != 0xd00dfeed) {
ffffffffc02005ee:	d00e07b7          	lui	a5,0xd00e0
ffffffffc02005f2:	eed78793          	addi	a5,a5,-275 # ffffffffd00dfeed <end+0xfe3b445>
ffffffffc02005f6:	10f59063          	bne	a1,a5,ffffffffc02006f6 <dtb_init+0x1a2>
        return;
    }
    
    // 提取内存信息
    uint64_t mem_base, mem_size;
    if (extract_memory_info(dtb_vaddr, header, &mem_base, &mem_size) == 0) {
ffffffffc02005fa:	461c                	lw	a5,8(a2)
ffffffffc02005fc:	4658                	lw	a4,12(a2)
    int in_memory_node = 0;
ffffffffc02005fe:	4b81                	li	s7,0
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200600:	0087d59b          	srliw	a1,a5,0x8
ffffffffc0200604:	0087541b          	srliw	s0,a4,0x8
ffffffffc0200608:	0187181b          	slliw	a6,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020060c:	0187531b          	srliw	t1,a4,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200610:	01879a1b          	slliw	s4,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200614:	0187d89b          	srliw	a7,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200618:	0104141b          	slliw	s0,s0,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020061c:	0107571b          	srliw	a4,a4,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200620:	0105959b          	slliw	a1,a1,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200624:	0107d79b          	srliw	a5,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200628:	8c69                	and	s0,s0,a0
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc020062a:	00686833          	or	a6,a6,t1
ffffffffc020062e:	0087171b          	slliw	a4,a4,0x8
ffffffffc0200632:	011a6a33          	or	s4,s4,a7
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200636:	8d6d                	and	a0,a0,a1
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200638:	0087979b          	slliw	a5,a5,0x8
ffffffffc020063c:	01046433          	or	s0,s0,a6
ffffffffc0200640:	8f75                	and	a4,a4,a3
ffffffffc0200642:	00aa6a33          	or	s4,s4,a0
ffffffffc0200646:	8ff5                	and	a5,a5,a3
ffffffffc0200648:	8c59                	or	s0,s0,a4
ffffffffc020064a:	00fa6a33          	or	s4,s4,a5
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc020064e:	1402                	slli	s0,s0,0x20
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc0200650:	1a02                	slli	s4,s4,0x20
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc0200652:	9001                	srli	s0,s0,0x20
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc0200654:	020a5a13          	srli	s4,s4,0x20
    const char *strings_base = (const char *)(dtb_vaddr + strings_offset);
ffffffffc0200658:	9432                	add	s0,s0,a2
    const uint32_t *struct_ptr = (const uint32_t *)(dtb_vaddr + struct_offset);
ffffffffc020065a:	9a32                	add	s4,s4,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020065c:	00ff0d37          	lui	s10,0xff0
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200660:	8c36                	mv	s8,a3
        switch (token) {
ffffffffc0200662:	4c8d                	li	s9,3
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc0200664:	00005917          	auipc	s2,0x5
ffffffffc0200668:	d3490913          	addi	s2,s2,-716 # ffffffffc0205398 <commands+0xd0>
        switch (token) {
ffffffffc020066c:	4991                	li	s3,4
ffffffffc020066e:	4d85                	li	s11,1
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc0200670:	00005497          	auipc	s1,0x5
ffffffffc0200674:	d2048493          	addi	s1,s1,-736 # ffffffffc0205390 <commands+0xc8>
        uint32_t token = fdt32_to_cpu(*struct_ptr++);
ffffffffc0200678:	000a2703          	lw	a4,0(s4)
ffffffffc020067c:	004a0a93          	addi	s5,s4,4
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200680:	0087579b          	srliw	a5,a4,0x8
ffffffffc0200684:	0187161b          	slliw	a2,a4,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200688:	0187559b          	srliw	a1,a4,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020068c:	0107979b          	slliw	a5,a5,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200690:	0107571b          	srliw	a4,a4,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200694:	01a7f7b3          	and	a5,a5,s10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200698:	8e4d                	or	a2,a2,a1
ffffffffc020069a:	0087171b          	slliw	a4,a4,0x8
ffffffffc020069e:	8fd1                	or	a5,a5,a2
ffffffffc02006a0:	01877733          	and	a4,a4,s8
ffffffffc02006a4:	8fd9                	or	a5,a5,a4
ffffffffc02006a6:	2781                	sext.w	a5,a5
        switch (token) {
ffffffffc02006a8:	09978c63          	beq	a5,s9,ffffffffc0200740 <dtb_init+0x1ec>
ffffffffc02006ac:	00fcea63          	bltu	s9,a5,ffffffffc02006c0 <dtb_init+0x16c>
ffffffffc02006b0:	07b78663          	beq	a5,s11,ffffffffc020071c <dtb_init+0x1c8>
ffffffffc02006b4:	4709                	li	a4,2
ffffffffc02006b6:	00e79763          	bne	a5,a4,ffffffffc02006c4 <dtb_init+0x170>
ffffffffc02006ba:	4b81                	li	s7,0
ffffffffc02006bc:	8a56                	mv	s4,s5
ffffffffc02006be:	bf6d                	j	ffffffffc0200678 <dtb_init+0x124>
ffffffffc02006c0:	ff378ee3          	beq	a5,s3,ffffffffc02006bc <dtb_init+0x168>
        cprintf("  End:  0x%016lx\n", mem_base + mem_size - 1);
        // 保存到全局变量，供 PMM 查询
        memory_base = mem_base;
        memory_size = mem_size;
    } else {
        cprintf("Warning: Could not extract memory info from DTB\n");
ffffffffc02006c4:	00005517          	auipc	a0,0x5
ffffffffc02006c8:	d4c50513          	addi	a0,a0,-692 # ffffffffc0205410 <commands+0x148>
ffffffffc02006cc:	a15ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    }
    cprintf("DTB init completed\n");
ffffffffc02006d0:	00005517          	auipc	a0,0x5
ffffffffc02006d4:	d7850513          	addi	a0,a0,-648 # ffffffffc0205448 <commands+0x180>
}
ffffffffc02006d8:	7406                	ld	s0,96(sp)
ffffffffc02006da:	70a6                	ld	ra,104(sp)
ffffffffc02006dc:	64e6                	ld	s1,88(sp)
ffffffffc02006de:	6946                	ld	s2,80(sp)
ffffffffc02006e0:	69a6                	ld	s3,72(sp)
ffffffffc02006e2:	6a06                	ld	s4,64(sp)
ffffffffc02006e4:	7ae2                	ld	s5,56(sp)
ffffffffc02006e6:	7b42                	ld	s6,48(sp)
ffffffffc02006e8:	7ba2                	ld	s7,40(sp)
ffffffffc02006ea:	7c02                	ld	s8,32(sp)
ffffffffc02006ec:	6ce2                	ld	s9,24(sp)
ffffffffc02006ee:	6d42                	ld	s10,16(sp)
ffffffffc02006f0:	6da2                	ld	s11,8(sp)
ffffffffc02006f2:	6165                	addi	sp,sp,112
    cprintf("DTB init completed\n");
ffffffffc02006f4:	b2f5                	j	ffffffffc02000e0 <cprintf>
}
ffffffffc02006f6:	7406                	ld	s0,96(sp)
ffffffffc02006f8:	70a6                	ld	ra,104(sp)
ffffffffc02006fa:	64e6                	ld	s1,88(sp)
ffffffffc02006fc:	6946                	ld	s2,80(sp)
ffffffffc02006fe:	69a6                	ld	s3,72(sp)
ffffffffc0200700:	6a06                	ld	s4,64(sp)
ffffffffc0200702:	7ae2                	ld	s5,56(sp)
ffffffffc0200704:	7b42                	ld	s6,48(sp)
ffffffffc0200706:	7ba2                	ld	s7,40(sp)
ffffffffc0200708:	7c02                	ld	s8,32(sp)
ffffffffc020070a:	6ce2                	ld	s9,24(sp)
ffffffffc020070c:	6d42                	ld	s10,16(sp)
ffffffffc020070e:	6da2                	ld	s11,8(sp)
        cprintf("Error: Invalid DTB magic number: 0x%x\n", magic);
ffffffffc0200710:	00005517          	auipc	a0,0x5
ffffffffc0200714:	c5850513          	addi	a0,a0,-936 # ffffffffc0205368 <commands+0xa0>
}
ffffffffc0200718:	6165                	addi	sp,sp,112
        cprintf("Error: Invalid DTB magic number: 0x%x\n", magic);
ffffffffc020071a:	b2d9                	j	ffffffffc02000e0 <cprintf>
                int name_len = strlen(name);
ffffffffc020071c:	8556                	mv	a0,s5
ffffffffc020071e:	432040ef          	jal	ra,ffffffffc0204b50 <strlen>
ffffffffc0200722:	8a2a                	mv	s4,a0
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc0200724:	4619                	li	a2,6
ffffffffc0200726:	85a6                	mv	a1,s1
ffffffffc0200728:	8556                	mv	a0,s5
                int name_len = strlen(name);
ffffffffc020072a:	2a01                	sext.w	s4,s4
                if (strncmp(name, "memory", 6) == 0) {
ffffffffc020072c:	48a040ef          	jal	ra,ffffffffc0204bb6 <strncmp>
ffffffffc0200730:	e111                	bnez	a0,ffffffffc0200734 <dtb_init+0x1e0>
                    in_memory_node = 1;
ffffffffc0200732:	4b85                	li	s7,1
                struct_ptr = (const uint32_t *)(((uintptr_t)struct_ptr + name_len + 4) & ~3);
ffffffffc0200734:	0a91                	addi	s5,s5,4
ffffffffc0200736:	9ad2                	add	s5,s5,s4
ffffffffc0200738:	ffcafa93          	andi	s5,s5,-4
        switch (token) {
ffffffffc020073c:	8a56                	mv	s4,s5
ffffffffc020073e:	bf2d                	j	ffffffffc0200678 <dtb_init+0x124>
                uint32_t prop_len = fdt32_to_cpu(*struct_ptr++);
ffffffffc0200740:	004a2783          	lw	a5,4(s4)
                uint32_t prop_nameoff = fdt32_to_cpu(*struct_ptr++);
ffffffffc0200744:	00ca0a93          	addi	s5,s4,12
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200748:	0087db1b          	srliw	s6,a5,0x8
ffffffffc020074c:	0187971b          	slliw	a4,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200750:	0187d61b          	srliw	a2,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200754:	010b1b1b          	slliw	s6,s6,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200758:	0107d79b          	srliw	a5,a5,0x10
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020075c:	01ab7b33          	and	s6,s6,s10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200760:	8f51                	or	a4,a4,a2
ffffffffc0200762:	0087979b          	slliw	a5,a5,0x8
ffffffffc0200766:	00eb6b33          	or	s6,s6,a4
ffffffffc020076a:	0187f7b3          	and	a5,a5,s8
ffffffffc020076e:	00fb6b33          	or	s6,s6,a5
ffffffffc0200772:	2b01                	sext.w	s6,s6
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc0200774:	000b9b63          	bnez	s7,ffffffffc020078a <dtb_init+0x236>
                struct_ptr = (const uint32_t *)(((uintptr_t)struct_ptr + prop_len + 3) & ~3);
ffffffffc0200778:	1b02                	slli	s6,s6,0x20
ffffffffc020077a:	0a8d                	addi	s5,s5,3
ffffffffc020077c:	020b5b13          	srli	s6,s6,0x20
ffffffffc0200780:	9ada                	add	s5,s5,s6
ffffffffc0200782:	ffcafa93          	andi	s5,s5,-4
        switch (token) {
ffffffffc0200786:	8a56                	mv	s4,s5
ffffffffc0200788:	bdc5                	j	ffffffffc0200678 <dtb_init+0x124>
                uint32_t prop_nameoff = fdt32_to_cpu(*struct_ptr++);
ffffffffc020078a:	008a2783          	lw	a5,8(s4)
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc020078e:	85ca                	mv	a1,s2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc0200790:	0087d71b          	srliw	a4,a5,0x8
ffffffffc0200794:	0187951b          	slliw	a0,a5,0x18
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc0200798:	0187d61b          	srliw	a2,a5,0x18
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc020079c:	0107171b          	slliw	a4,a4,0x10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02007a0:	0107d79b          	srliw	a5,a5,0x10
ffffffffc02007a4:	8d51                	or	a0,a0,a2
    return ((x & 0xff) << 24) | (((x >> 8) & 0xff) << 16) | 
ffffffffc02007a6:	01a77733          	and	a4,a4,s10
           (((x >> 16) & 0xff) << 8) | ((x >> 24) & 0xff);
ffffffffc02007aa:	0087979b          	slliw	a5,a5,0x8
ffffffffc02007ae:	8d59                	or	a0,a0,a4
ffffffffc02007b0:	0187f7b3          	and	a5,a5,s8
ffffffffc02007b4:	8fc9                	or	a5,a5,a0
                const char *prop_name = strings_base + prop_nameoff;
ffffffffc02007b6:	02079513          	slli	a0,a5,0x20
ffffffffc02007ba:	9101                	srli	a0,a0,0x20
                if (in_memory_node && strcmp(prop_name, "reg") == 0 && prop_len >= 16) {
ffffffffc02007bc:	9522                	add	a0,a0,s0
ffffffffc02007be:	3da040ef          	jal	ra,ffffffffc0204b98 <strcmp>
ffffffffc02007c2:	f95d                	bnez	a0,ffffffffc0200778 <dtb_init+0x224>
ffffffffc02007c4:	47bd                	li	a5,15
ffffffffc02007c6:	fb67f9e3          	bgeu	a5,s6,ffffffffc0200778 <dtb_init+0x224>
                    *mem_base = fdt64_to_cpu(reg_data[0]);
ffffffffc02007ca:	00ca3503          	ld	a0,12(s4)
ffffffffc02007ce:	d29ff0ef          	jal	ra,ffffffffc02004f6 <fdt64_to_cpu>
ffffffffc02007d2:	84aa                	mv	s1,a0
                    *mem_size = fdt64_to_cpu(reg_data[1]);
ffffffffc02007d4:	014a3503          	ld	a0,20(s4)
ffffffffc02007d8:	d1fff0ef          	jal	ra,ffffffffc02004f6 <fdt64_to_cpu>
ffffffffc02007dc:	842a                	mv	s0,a0
        cprintf("Physical Memory from DTB:\n");
ffffffffc02007de:	00005517          	auipc	a0,0x5
ffffffffc02007e2:	bc250513          	addi	a0,a0,-1086 # ffffffffc02053a0 <commands+0xd8>
ffffffffc02007e6:	8fbff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
        cprintf("  Base: 0x%016lx\n", mem_base);
ffffffffc02007ea:	85a6                	mv	a1,s1
ffffffffc02007ec:	00005517          	auipc	a0,0x5
ffffffffc02007f0:	bd450513          	addi	a0,a0,-1068 # ffffffffc02053c0 <commands+0xf8>
ffffffffc02007f4:	8edff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
        cprintf("  Size: 0x%016lx (%ld MB)\n", mem_size, mem_size / (1024 * 1024));
ffffffffc02007f8:	01445613          	srli	a2,s0,0x14
ffffffffc02007fc:	85a2                	mv	a1,s0
ffffffffc02007fe:	00005517          	auipc	a0,0x5
ffffffffc0200802:	bda50513          	addi	a0,a0,-1062 # ffffffffc02053d8 <commands+0x110>
ffffffffc0200806:	8dbff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
        cprintf("  End:  0x%016lx\n", mem_base + mem_size - 1);
ffffffffc020080a:	008485b3          	add	a1,s1,s0
ffffffffc020080e:	15fd                	addi	a1,a1,-1
ffffffffc0200810:	00005517          	auipc	a0,0x5
ffffffffc0200814:	be850513          	addi	a0,a0,-1048 # ffffffffc02053f8 <commands+0x130>
ffffffffc0200818:	8c9ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("DTB init completed\n");
ffffffffc020081c:	00005517          	auipc	a0,0x5
ffffffffc0200820:	c2c50513          	addi	a0,a0,-980 # ffffffffc0205448 <commands+0x180>
        memory_base = mem_base;
ffffffffc0200824:	000a4797          	auipc	a5,0xa4
ffffffffc0200828:	1c97be23          	sd	s1,476(a5) # ffffffffc02a4a00 <memory_base>
        memory_size = mem_size;
ffffffffc020082c:	000a4797          	auipc	a5,0xa4
ffffffffc0200830:	1c87be23          	sd	s0,476(a5) # ffffffffc02a4a08 <memory_size>
    cprintf("DTB init completed\n");
ffffffffc0200834:	b555                	j	ffffffffc02006d8 <dtb_init+0x184>

ffffffffc0200836 <get_memory_base>:

uint64_t get_memory_base(void) {
    return memory_base;
}
ffffffffc0200836:	000a4517          	auipc	a0,0xa4
ffffffffc020083a:	1ca53503          	ld	a0,458(a0) # ffffffffc02a4a00 <memory_base>
ffffffffc020083e:	8082                	ret

ffffffffc0200840 <get_memory_size>:

uint64_t get_memory_size(void) {
    return memory_size;
}
ffffffffc0200840:	000a4517          	auipc	a0,0xa4
ffffffffc0200844:	1c853503          	ld	a0,456(a0) # ffffffffc02a4a08 <memory_size>
ffffffffc0200848:	8082                	ret

ffffffffc020084a <clock_init>:
 * and then enable IRQ_TIMER.
 * */
void clock_init(void) {
    // divided by 500 when using Spike(2MHz)
    // divided by 100 when using QEMU(10MHz)
    timebase = 1e7 / 100;
ffffffffc020084a:	67e1                	lui	a5,0x18
ffffffffc020084c:	6a078793          	addi	a5,a5,1696 # 186a0 <_binary_obj___user_exit_out_size+0xda68>
ffffffffc0200850:	000a4717          	auipc	a4,0xa4
ffffffffc0200854:	1cf73023          	sd	a5,448(a4) # ffffffffc02a4a10 <timebase>
    __asm__ __volatile__("rdtime %0" : "=r"(n));
ffffffffc0200858:	c0102573          	rdtime	a0
	SBI_CALL_1(SBI_SET_TIMER, stime_value);
ffffffffc020085c:	4581                	li	a1,0
    ticks = 0;

    cprintf("++ setup timer interrupts\n");
}

void clock_set_next_event(void) { sbi_set_timer(get_cycles() + timebase); }
ffffffffc020085e:	953e                	add	a0,a0,a5
ffffffffc0200860:	4601                	li	a2,0
ffffffffc0200862:	4881                	li	a7,0
ffffffffc0200864:	00000073          	ecall
    set_csr(sie, MIP_STIP);
ffffffffc0200868:	02000793          	li	a5,32
ffffffffc020086c:	1047a7f3          	csrrs	a5,sie,a5
    cprintf("++ setup timer interrupts\n");
ffffffffc0200870:	00005517          	auipc	a0,0x5
ffffffffc0200874:	bf050513          	addi	a0,a0,-1040 # ffffffffc0205460 <commands+0x198>
    ticks = 0;
ffffffffc0200878:	000a4797          	auipc	a5,0xa4
ffffffffc020087c:	1e07b023          	sd	zero,480(a5) # ffffffffc02a4a58 <ticks>
    cprintf("++ setup timer interrupts\n");
ffffffffc0200880:	861ff06f          	j	ffffffffc02000e0 <cprintf>

ffffffffc0200884 <clock_set_next_event>:
    __asm__ __volatile__("rdtime %0" : "=r"(n));
ffffffffc0200884:	c0102573          	rdtime	a0
void clock_set_next_event(void) { sbi_set_timer(get_cycles() + timebase); }
ffffffffc0200888:	000a4797          	auipc	a5,0xa4
ffffffffc020088c:	1887b783          	ld	a5,392(a5) # ffffffffc02a4a10 <timebase>
ffffffffc0200890:	953e                	add	a0,a0,a5
ffffffffc0200892:	4581                	li	a1,0
ffffffffc0200894:	4601                	li	a2,0
ffffffffc0200896:	4881                	li	a7,0
ffffffffc0200898:	00000073          	ecall
ffffffffc020089c:	8082                	ret

ffffffffc020089e <cons_init>:

/* serial_intr - try to feed input characters from serial port */
void serial_intr(void) {}

/* cons_init - initializes the console devices */
void cons_init(void) {}
ffffffffc020089e:	8082                	ret

ffffffffc02008a0 <cons_putc>:
#include <riscv.h>
#include <assert.h>

static inline bool __intr_save(void)
{
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02008a0:	100027f3          	csrr	a5,sstatus
ffffffffc02008a4:	8b89                	andi	a5,a5,2
ffffffffc02008a6:	0ff57513          	andi	a0,a0,255
ffffffffc02008aa:	e799                	bnez	a5,ffffffffc02008b8 <cons_putc+0x18>
	SBI_CALL_1(SBI_CONSOLE_PUTCHAR, ch);
ffffffffc02008ac:	4581                	li	a1,0
ffffffffc02008ae:	4601                	li	a2,0
ffffffffc02008b0:	4885                	li	a7,1
ffffffffc02008b2:	00000073          	ecall
    return 0;
}

static inline void __intr_restore(bool flag)
{
    if (flag)
ffffffffc02008b6:	8082                	ret

/* cons_putc - print a single character @c to console devices */
void cons_putc(int c) {
ffffffffc02008b8:	1101                	addi	sp,sp,-32
ffffffffc02008ba:	ec06                	sd	ra,24(sp)
ffffffffc02008bc:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc02008be:	05a000ef          	jal	ra,ffffffffc0200918 <intr_disable>
ffffffffc02008c2:	6522                	ld	a0,8(sp)
ffffffffc02008c4:	4581                	li	a1,0
ffffffffc02008c6:	4601                	li	a2,0
ffffffffc02008c8:	4885                	li	a7,1
ffffffffc02008ca:	00000073          	ecall
    local_intr_save(intr_flag);
    {
        sbi_console_putchar((unsigned char)c);
    }
    local_intr_restore(intr_flag);
}
ffffffffc02008ce:	60e2                	ld	ra,24(sp)
ffffffffc02008d0:	6105                	addi	sp,sp,32
    {
        intr_enable();
ffffffffc02008d2:	a081                	j	ffffffffc0200912 <intr_enable>

ffffffffc02008d4 <cons_getc>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02008d4:	100027f3          	csrr	a5,sstatus
ffffffffc02008d8:	8b89                	andi	a5,a5,2
ffffffffc02008da:	eb89                	bnez	a5,ffffffffc02008ec <cons_getc+0x18>
	return SBI_CALL_0(SBI_CONSOLE_GETCHAR);
ffffffffc02008dc:	4501                	li	a0,0
ffffffffc02008de:	4581                	li	a1,0
ffffffffc02008e0:	4601                	li	a2,0
ffffffffc02008e2:	4889                	li	a7,2
ffffffffc02008e4:	00000073          	ecall
ffffffffc02008e8:	2501                	sext.w	a0,a0
    {
        c = sbi_console_getchar();
    }
    local_intr_restore(intr_flag);
    return c;
}
ffffffffc02008ea:	8082                	ret
int cons_getc(void) {
ffffffffc02008ec:	1101                	addi	sp,sp,-32
ffffffffc02008ee:	ec06                	sd	ra,24(sp)
        intr_disable();
ffffffffc02008f0:	028000ef          	jal	ra,ffffffffc0200918 <intr_disable>
ffffffffc02008f4:	4501                	li	a0,0
ffffffffc02008f6:	4581                	li	a1,0
ffffffffc02008f8:	4601                	li	a2,0
ffffffffc02008fa:	4889                	li	a7,2
ffffffffc02008fc:	00000073          	ecall
ffffffffc0200900:	2501                	sext.w	a0,a0
ffffffffc0200902:	e42a                	sd	a0,8(sp)
        intr_enable();
ffffffffc0200904:	00e000ef          	jal	ra,ffffffffc0200912 <intr_enable>
}
ffffffffc0200908:	60e2                	ld	ra,24(sp)
ffffffffc020090a:	6522                	ld	a0,8(sp)
ffffffffc020090c:	6105                	addi	sp,sp,32
ffffffffc020090e:	8082                	ret

ffffffffc0200910 <pic_init>:
#include <picirq.h>

void pic_enable(unsigned int irq) {}

/* pic_init - initialize the 8259A interrupt controllers */
void pic_init(void) {}
ffffffffc0200910:	8082                	ret

ffffffffc0200912 <intr_enable>:
#include <intr.h>
#include <riscv.h>

/* intr_enable - enable irq interrupt */
void intr_enable(void) { set_csr(sstatus, SSTATUS_SIE); }
ffffffffc0200912:	100167f3          	csrrsi	a5,sstatus,2
ffffffffc0200916:	8082                	ret

ffffffffc0200918 <intr_disable>:

/* intr_disable - disable irq interrupt */
void intr_disable(void) { clear_csr(sstatus, SSTATUS_SIE); }
ffffffffc0200918:	100177f3          	csrrci	a5,sstatus,2
ffffffffc020091c:	8082                	ret

ffffffffc020091e <idt_init>:
void idt_init(void)
{
    extern void __alltraps(void);
    /* Set sscratch register to 0, indicating to exception vector that we are
     * presently executing in the kernel */
    write_csr(sscratch, 0);
ffffffffc020091e:	14005073          	csrwi	sscratch,0
    /* Set the exception vector address */
    write_csr(stvec, &__alltraps);
ffffffffc0200922:	00000797          	auipc	a5,0x0
ffffffffc0200926:	36a78793          	addi	a5,a5,874 # ffffffffc0200c8c <__alltraps>
ffffffffc020092a:	10579073          	csrw	stvec,a5
    /* Allow kernel to access user memory */
    set_csr(sstatus, SSTATUS_SUM);
ffffffffc020092e:	000407b7          	lui	a5,0x40
ffffffffc0200932:	1007a7f3          	csrrs	a5,sstatus,a5
}
ffffffffc0200936:	8082                	ret

ffffffffc0200938 <print_regs>:
    cprintf("  cause    0x%08x\n", tf->cause);
}

void print_regs(struct pushregs *gpr)
{
    cprintf("  zero     0x%08x\n", gpr->zero);
ffffffffc0200938:	610c                	ld	a1,0(a0)
{
ffffffffc020093a:	1141                	addi	sp,sp,-16
ffffffffc020093c:	e022                	sd	s0,0(sp)
ffffffffc020093e:	842a                	mv	s0,a0
    cprintf("  zero     0x%08x\n", gpr->zero);
ffffffffc0200940:	00005517          	auipc	a0,0x5
ffffffffc0200944:	b4050513          	addi	a0,a0,-1216 # ffffffffc0205480 <commands+0x1b8>
{
ffffffffc0200948:	e406                	sd	ra,8(sp)
    cprintf("  zero     0x%08x\n", gpr->zero);
ffffffffc020094a:	f96ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  ra       0x%08x\n", gpr->ra);
ffffffffc020094e:	640c                	ld	a1,8(s0)
ffffffffc0200950:	00005517          	auipc	a0,0x5
ffffffffc0200954:	b4850513          	addi	a0,a0,-1208 # ffffffffc0205498 <commands+0x1d0>
ffffffffc0200958:	f88ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  sp       0x%08x\n", gpr->sp);
ffffffffc020095c:	680c                	ld	a1,16(s0)
ffffffffc020095e:	00005517          	auipc	a0,0x5
ffffffffc0200962:	b5250513          	addi	a0,a0,-1198 # ffffffffc02054b0 <commands+0x1e8>
ffffffffc0200966:	f7aff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  gp       0x%08x\n", gpr->gp);
ffffffffc020096a:	6c0c                	ld	a1,24(s0)
ffffffffc020096c:	00005517          	auipc	a0,0x5
ffffffffc0200970:	b5c50513          	addi	a0,a0,-1188 # ffffffffc02054c8 <commands+0x200>
ffffffffc0200974:	f6cff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  tp       0x%08x\n", gpr->tp);
ffffffffc0200978:	700c                	ld	a1,32(s0)
ffffffffc020097a:	00005517          	auipc	a0,0x5
ffffffffc020097e:	b6650513          	addi	a0,a0,-1178 # ffffffffc02054e0 <commands+0x218>
ffffffffc0200982:	f5eff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  t0       0x%08x\n", gpr->t0);
ffffffffc0200986:	740c                	ld	a1,40(s0)
ffffffffc0200988:	00005517          	auipc	a0,0x5
ffffffffc020098c:	b7050513          	addi	a0,a0,-1168 # ffffffffc02054f8 <commands+0x230>
ffffffffc0200990:	f50ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  t1       0x%08x\n", gpr->t1);
ffffffffc0200994:	780c                	ld	a1,48(s0)
ffffffffc0200996:	00005517          	auipc	a0,0x5
ffffffffc020099a:	b7a50513          	addi	a0,a0,-1158 # ffffffffc0205510 <commands+0x248>
ffffffffc020099e:	f42ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  t2       0x%08x\n", gpr->t2);
ffffffffc02009a2:	7c0c                	ld	a1,56(s0)
ffffffffc02009a4:	00005517          	auipc	a0,0x5
ffffffffc02009a8:	b8450513          	addi	a0,a0,-1148 # ffffffffc0205528 <commands+0x260>
ffffffffc02009ac:	f34ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  s0       0x%08x\n", gpr->s0);
ffffffffc02009b0:	602c                	ld	a1,64(s0)
ffffffffc02009b2:	00005517          	auipc	a0,0x5
ffffffffc02009b6:	b8e50513          	addi	a0,a0,-1138 # ffffffffc0205540 <commands+0x278>
ffffffffc02009ba:	f26ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  s1       0x%08x\n", gpr->s1);
ffffffffc02009be:	642c                	ld	a1,72(s0)
ffffffffc02009c0:	00005517          	auipc	a0,0x5
ffffffffc02009c4:	b9850513          	addi	a0,a0,-1128 # ffffffffc0205558 <commands+0x290>
ffffffffc02009c8:	f18ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  a0       0x%08x\n", gpr->a0);
ffffffffc02009cc:	682c                	ld	a1,80(s0)
ffffffffc02009ce:	00005517          	auipc	a0,0x5
ffffffffc02009d2:	ba250513          	addi	a0,a0,-1118 # ffffffffc0205570 <commands+0x2a8>
ffffffffc02009d6:	f0aff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  a1       0x%08x\n", gpr->a1);
ffffffffc02009da:	6c2c                	ld	a1,88(s0)
ffffffffc02009dc:	00005517          	auipc	a0,0x5
ffffffffc02009e0:	bac50513          	addi	a0,a0,-1108 # ffffffffc0205588 <commands+0x2c0>
ffffffffc02009e4:	efcff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  a2       0x%08x\n", gpr->a2);
ffffffffc02009e8:	702c                	ld	a1,96(s0)
ffffffffc02009ea:	00005517          	auipc	a0,0x5
ffffffffc02009ee:	bb650513          	addi	a0,a0,-1098 # ffffffffc02055a0 <commands+0x2d8>
ffffffffc02009f2:	eeeff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  a3       0x%08x\n", gpr->a3);
ffffffffc02009f6:	742c                	ld	a1,104(s0)
ffffffffc02009f8:	00005517          	auipc	a0,0x5
ffffffffc02009fc:	bc050513          	addi	a0,a0,-1088 # ffffffffc02055b8 <commands+0x2f0>
ffffffffc0200a00:	ee0ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  a4       0x%08x\n", gpr->a4);
ffffffffc0200a04:	782c                	ld	a1,112(s0)
ffffffffc0200a06:	00005517          	auipc	a0,0x5
ffffffffc0200a0a:	bca50513          	addi	a0,a0,-1078 # ffffffffc02055d0 <commands+0x308>
ffffffffc0200a0e:	ed2ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  a5       0x%08x\n", gpr->a5);
ffffffffc0200a12:	7c2c                	ld	a1,120(s0)
ffffffffc0200a14:	00005517          	auipc	a0,0x5
ffffffffc0200a18:	bd450513          	addi	a0,a0,-1068 # ffffffffc02055e8 <commands+0x320>
ffffffffc0200a1c:	ec4ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  a6       0x%08x\n", gpr->a6);
ffffffffc0200a20:	604c                	ld	a1,128(s0)
ffffffffc0200a22:	00005517          	auipc	a0,0x5
ffffffffc0200a26:	bde50513          	addi	a0,a0,-1058 # ffffffffc0205600 <commands+0x338>
ffffffffc0200a2a:	eb6ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  a7       0x%08x\n", gpr->a7);
ffffffffc0200a2e:	644c                	ld	a1,136(s0)
ffffffffc0200a30:	00005517          	auipc	a0,0x5
ffffffffc0200a34:	be850513          	addi	a0,a0,-1048 # ffffffffc0205618 <commands+0x350>
ffffffffc0200a38:	ea8ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  s2       0x%08x\n", gpr->s2);
ffffffffc0200a3c:	684c                	ld	a1,144(s0)
ffffffffc0200a3e:	00005517          	auipc	a0,0x5
ffffffffc0200a42:	bf250513          	addi	a0,a0,-1038 # ffffffffc0205630 <commands+0x368>
ffffffffc0200a46:	e9aff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  s3       0x%08x\n", gpr->s3);
ffffffffc0200a4a:	6c4c                	ld	a1,152(s0)
ffffffffc0200a4c:	00005517          	auipc	a0,0x5
ffffffffc0200a50:	bfc50513          	addi	a0,a0,-1028 # ffffffffc0205648 <commands+0x380>
ffffffffc0200a54:	e8cff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  s4       0x%08x\n", gpr->s4);
ffffffffc0200a58:	704c                	ld	a1,160(s0)
ffffffffc0200a5a:	00005517          	auipc	a0,0x5
ffffffffc0200a5e:	c0650513          	addi	a0,a0,-1018 # ffffffffc0205660 <commands+0x398>
ffffffffc0200a62:	e7eff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  s5       0x%08x\n", gpr->s5);
ffffffffc0200a66:	744c                	ld	a1,168(s0)
ffffffffc0200a68:	00005517          	auipc	a0,0x5
ffffffffc0200a6c:	c1050513          	addi	a0,a0,-1008 # ffffffffc0205678 <commands+0x3b0>
ffffffffc0200a70:	e70ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  s6       0x%08x\n", gpr->s6);
ffffffffc0200a74:	784c                	ld	a1,176(s0)
ffffffffc0200a76:	00005517          	auipc	a0,0x5
ffffffffc0200a7a:	c1a50513          	addi	a0,a0,-998 # ffffffffc0205690 <commands+0x3c8>
ffffffffc0200a7e:	e62ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  s7       0x%08x\n", gpr->s7);
ffffffffc0200a82:	7c4c                	ld	a1,184(s0)
ffffffffc0200a84:	00005517          	auipc	a0,0x5
ffffffffc0200a88:	c2450513          	addi	a0,a0,-988 # ffffffffc02056a8 <commands+0x3e0>
ffffffffc0200a8c:	e54ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  s8       0x%08x\n", gpr->s8);
ffffffffc0200a90:	606c                	ld	a1,192(s0)
ffffffffc0200a92:	00005517          	auipc	a0,0x5
ffffffffc0200a96:	c2e50513          	addi	a0,a0,-978 # ffffffffc02056c0 <commands+0x3f8>
ffffffffc0200a9a:	e46ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  s9       0x%08x\n", gpr->s9);
ffffffffc0200a9e:	646c                	ld	a1,200(s0)
ffffffffc0200aa0:	00005517          	auipc	a0,0x5
ffffffffc0200aa4:	c3850513          	addi	a0,a0,-968 # ffffffffc02056d8 <commands+0x410>
ffffffffc0200aa8:	e38ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  s10      0x%08x\n", gpr->s10);
ffffffffc0200aac:	686c                	ld	a1,208(s0)
ffffffffc0200aae:	00005517          	auipc	a0,0x5
ffffffffc0200ab2:	c4250513          	addi	a0,a0,-958 # ffffffffc02056f0 <commands+0x428>
ffffffffc0200ab6:	e2aff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  s11      0x%08x\n", gpr->s11);
ffffffffc0200aba:	6c6c                	ld	a1,216(s0)
ffffffffc0200abc:	00005517          	auipc	a0,0x5
ffffffffc0200ac0:	c4c50513          	addi	a0,a0,-948 # ffffffffc0205708 <commands+0x440>
ffffffffc0200ac4:	e1cff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  t3       0x%08x\n", gpr->t3);
ffffffffc0200ac8:	706c                	ld	a1,224(s0)
ffffffffc0200aca:	00005517          	auipc	a0,0x5
ffffffffc0200ace:	c5650513          	addi	a0,a0,-938 # ffffffffc0205720 <commands+0x458>
ffffffffc0200ad2:	e0eff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  t4       0x%08x\n", gpr->t4);
ffffffffc0200ad6:	746c                	ld	a1,232(s0)
ffffffffc0200ad8:	00005517          	auipc	a0,0x5
ffffffffc0200adc:	c6050513          	addi	a0,a0,-928 # ffffffffc0205738 <commands+0x470>
ffffffffc0200ae0:	e00ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  t5       0x%08x\n", gpr->t5);
ffffffffc0200ae4:	786c                	ld	a1,240(s0)
ffffffffc0200ae6:	00005517          	auipc	a0,0x5
ffffffffc0200aea:	c6a50513          	addi	a0,a0,-918 # ffffffffc0205750 <commands+0x488>
ffffffffc0200aee:	df2ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  t6       0x%08x\n", gpr->t6);
ffffffffc0200af2:	7c6c                	ld	a1,248(s0)
}
ffffffffc0200af4:	6402                	ld	s0,0(sp)
ffffffffc0200af6:	60a2                	ld	ra,8(sp)
    cprintf("  t6       0x%08x\n", gpr->t6);
ffffffffc0200af8:	00005517          	auipc	a0,0x5
ffffffffc0200afc:	c7050513          	addi	a0,a0,-912 # ffffffffc0205768 <commands+0x4a0>
}
ffffffffc0200b00:	0141                	addi	sp,sp,16
    cprintf("  t6       0x%08x\n", gpr->t6);
ffffffffc0200b02:	ddeff06f          	j	ffffffffc02000e0 <cprintf>

ffffffffc0200b06 <print_trapframe>:
{
ffffffffc0200b06:	1141                	addi	sp,sp,-16
ffffffffc0200b08:	e022                	sd	s0,0(sp)
    cprintf("trapframe at %p\n", tf);
ffffffffc0200b0a:	85aa                	mv	a1,a0
{
ffffffffc0200b0c:	842a                	mv	s0,a0
    cprintf("trapframe at %p\n", tf);
ffffffffc0200b0e:	00005517          	auipc	a0,0x5
ffffffffc0200b12:	c7250513          	addi	a0,a0,-910 # ffffffffc0205780 <commands+0x4b8>
{
ffffffffc0200b16:	e406                	sd	ra,8(sp)
    cprintf("trapframe at %p\n", tf);
ffffffffc0200b18:	dc8ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    print_regs(&tf->gpr);
ffffffffc0200b1c:	8522                	mv	a0,s0
ffffffffc0200b1e:	e1bff0ef          	jal	ra,ffffffffc0200938 <print_regs>
    cprintf("  status   0x%08x\n", tf->status);
ffffffffc0200b22:	10043583          	ld	a1,256(s0)
ffffffffc0200b26:	00005517          	auipc	a0,0x5
ffffffffc0200b2a:	c7250513          	addi	a0,a0,-910 # ffffffffc0205798 <commands+0x4d0>
ffffffffc0200b2e:	db2ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  epc      0x%08x\n", tf->epc);
ffffffffc0200b32:	10843583          	ld	a1,264(s0)
ffffffffc0200b36:	00005517          	auipc	a0,0x5
ffffffffc0200b3a:	c7a50513          	addi	a0,a0,-902 # ffffffffc02057b0 <commands+0x4e8>
ffffffffc0200b3e:	da2ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  tval 0x%08x\n", tf->tval);
ffffffffc0200b42:	11043583          	ld	a1,272(s0)
ffffffffc0200b46:	00005517          	auipc	a0,0x5
ffffffffc0200b4a:	c8250513          	addi	a0,a0,-894 # ffffffffc02057c8 <commands+0x500>
ffffffffc0200b4e:	d92ff0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("  cause    0x%08x\n", tf->cause);
ffffffffc0200b52:	11843583          	ld	a1,280(s0)
}
ffffffffc0200b56:	6402                	ld	s0,0(sp)
ffffffffc0200b58:	60a2                	ld	ra,8(sp)
    cprintf("  cause    0x%08x\n", tf->cause);
ffffffffc0200b5a:	00005517          	auipc	a0,0x5
ffffffffc0200b5e:	c7e50513          	addi	a0,a0,-898 # ffffffffc02057d8 <commands+0x510>
}
ffffffffc0200b62:	0141                	addi	sp,sp,16
    cprintf("  cause    0x%08x\n", tf->cause);
ffffffffc0200b64:	d7cff06f          	j	ffffffffc02000e0 <cprintf>

ffffffffc0200b68 <interrupt_handler>:
extern struct mm_struct *check_mm_struct;

//lab3 2414025
void interrupt_handler(struct trapframe *tf)
{
    if (((tf->cause << 1) >> 1) == IRQ_S_TIMER) {
ffffffffc0200b68:	11853783          	ld	a5,280(a0)
ffffffffc0200b6c:	4715                	li	a4,5
ffffffffc0200b6e:	0786                	slli	a5,a5,0x1
ffffffffc0200b70:	8385                	srli	a5,a5,0x1
ffffffffc0200b72:	00e78363          	beq	a5,a4,ffffffffc0200b78 <interrupt_handler+0x10>
        clock_set_next_event();
        ticks++;
        if (current != NULL) current->need_resched = 1;
    } else {
        print_trapframe(tf);
ffffffffc0200b76:	bf41                	j	ffffffffc0200b06 <print_trapframe>
{
ffffffffc0200b78:	1141                	addi	sp,sp,-16
ffffffffc0200b7a:	e406                	sd	ra,8(sp)
        clock_set_next_event();
ffffffffc0200b7c:	d09ff0ef          	jal	ra,ffffffffc0200884 <clock_set_next_event>
        ticks++;
ffffffffc0200b80:	000a4717          	auipc	a4,0xa4
ffffffffc0200b84:	ed870713          	addi	a4,a4,-296 # ffffffffc02a4a58 <ticks>
ffffffffc0200b88:	631c                	ld	a5,0(a4)
        if (current != NULL) current->need_resched = 1;
ffffffffc0200b8a:	000a4697          	auipc	a3,0xa4
ffffffffc0200b8e:	eae6b683          	ld	a3,-338(a3) # ffffffffc02a4a38 <current>
        ticks++;
ffffffffc0200b92:	0785                	addi	a5,a5,1
ffffffffc0200b94:	e31c                	sd	a5,0(a4)
        if (current != NULL) current->need_resched = 1;
ffffffffc0200b96:	c299                	beqz	a3,ffffffffc0200b9c <interrupt_handler+0x34>
ffffffffc0200b98:	4785                	li	a5,1
ffffffffc0200b9a:	ee9c                	sd	a5,24(a3)
    }
}
ffffffffc0200b9c:	60a2                	ld	ra,8(sp)
ffffffffc0200b9e:	0141                	addi	sp,sp,16
ffffffffc0200ba0:	8082                	ret

ffffffffc0200ba2 <exception_handler>:

//lab5 function1 2414025 update exception_handler
void exception_handler(struct trapframe *tf)
{
    if (tf->cause == CAUSE_USER_ECALL && !trap_in_kernel(tf)) {
ffffffffc0200ba2:	11853703          	ld	a4,280(a0)
ffffffffc0200ba6:	47a1                	li	a5,8
ffffffffc0200ba8:	00f71e63          	bne	a4,a5,ffffffffc0200bc4 <exception_handler+0x22>
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200bac:	10053783          	ld	a5,256(a0)
ffffffffc0200bb0:	1007f793          	andi	a5,a5,256
    if (tf->cause == CAUSE_USER_ECALL && !trap_in_kernel(tf)) {
ffffffffc0200bb4:	eb81                	bnez	a5,ffffffffc0200bc4 <exception_handler+0x22>
        tf->epc += 4;
ffffffffc0200bb6:	10853783          	ld	a5,264(a0)
ffffffffc0200bba:	0791                	addi	a5,a5,4
ffffffffc0200bbc:	10f53423          	sd	a5,264(a0)
        syscall();
ffffffffc0200bc0:	7410306f          	j	ffffffffc0204b00 <syscall>
{
ffffffffc0200bc4:	1101                	addi	sp,sp,-32
        return;
    }
    print_trapframe(tf);
ffffffffc0200bc6:	e42a                	sd	a0,8(sp)
{
ffffffffc0200bc8:	ec06                	sd	ra,24(sp)
    print_trapframe(tf);
ffffffffc0200bca:	f3dff0ef          	jal	ra,ffffffffc0200b06 <print_trapframe>
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200bce:	6522                	ld	a0,8(sp)
ffffffffc0200bd0:	10053783          	ld	a5,256(a0)
ffffffffc0200bd4:	1007f793          	andi	a5,a5,256
    // 非 ecall 是有其他异常，直接杀掉（除零啥的）
    if (!trap_in_kernel(tf) && current != NULL) do_exit(-E_KILLED);
ffffffffc0200bd8:	eb89                	bnez	a5,ffffffffc0200bea <exception_handler+0x48>
ffffffffc0200bda:	000a4797          	auipc	a5,0xa4
ffffffffc0200bde:	e5e7b783          	ld	a5,-418(a5) # ffffffffc02a4a38 <current>
ffffffffc0200be2:	c781                	beqz	a5,ffffffffc0200bea <exception_handler+0x48>
ffffffffc0200be4:	555d                	li	a0,-9
ffffffffc0200be6:	091030ef          	jal	ra,ffffffffc0204476 <do_exit>
    panic("unhandled supervisor exception");
ffffffffc0200bea:	00005617          	auipc	a2,0x5
ffffffffc0200bee:	c0660613          	addi	a2,a2,-1018 # ffffffffc02057f0 <commands+0x528>
ffffffffc0200bf2:	07900593          	li	a1,121
ffffffffc0200bf6:	00005517          	auipc	a0,0x5
ffffffffc0200bfa:	c1a50513          	addi	a0,a0,-998 # ffffffffc0205810 <commands+0x548>
ffffffffc0200bfe:	de0ff0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0200c02 <trap>:
 * trap - handles or dispatches an exception/interrupt. if and when trap() returns,
 * the code in kern/trap/trapentry.S restores the old CPU state saved in the
 * trapframe and then uses the iret instruction to return from the exception.
 * */
void trap(struct trapframe *tf)
{
ffffffffc0200c02:	1101                	addi	sp,sp,-32
ffffffffc0200c04:	e822                	sd	s0,16(sp)
    // dispatch based on what type of trap occurred
    //    cputs("some trap");
    if (current == NULL)
ffffffffc0200c06:	000a4417          	auipc	s0,0xa4
ffffffffc0200c0a:	e3240413          	addi	s0,s0,-462 # ffffffffc02a4a38 <current>
ffffffffc0200c0e:	6018                	ld	a4,0(s0)
{
ffffffffc0200c10:	ec06                	sd	ra,24(sp)
ffffffffc0200c12:	e426                	sd	s1,8(sp)
ffffffffc0200c14:	e04a                	sd	s2,0(sp)
ffffffffc0200c16:	11853683          	ld	a3,280(a0)
    if (current == NULL)
ffffffffc0200c1a:	cf1d                	beqz	a4,ffffffffc0200c58 <trap+0x56>
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200c1c:	10053483          	ld	s1,256(a0)
    {
        trap_dispatch(tf);
    }
    else
    {
        struct trapframe *otf = current->tf;
ffffffffc0200c20:	0a073903          	ld	s2,160(a4)
        current->tf = tf;
ffffffffc0200c24:	f348                	sd	a0,160(a4)
    return (tf->status & SSTATUS_SPP) != 0;
ffffffffc0200c26:	1004f493          	andi	s1,s1,256
    if ((intptr_t)tf->cause < 0)
ffffffffc0200c2a:	0206c463          	bltz	a3,ffffffffc0200c52 <trap+0x50>
        exception_handler(tf);
ffffffffc0200c2e:	f75ff0ef          	jal	ra,ffffffffc0200ba2 <exception_handler>
        // return (tf->status & SSTATUS_SPP) != 0; 这次出事是从用户程序撞进来的
        bool in_kernel = trap_in_kernel(tf);

        trap_dispatch(tf);

        current->tf = otf;
ffffffffc0200c32:	601c                	ld	a5,0(s0)
ffffffffc0200c34:	0b27b023          	sd	s2,160(a5)
        if (!in_kernel)
ffffffffc0200c38:	e499                	bnez	s1,ffffffffc0200c46 <trap+0x44>
        {
            if (current->flags & PF_EXITING)
ffffffffc0200c3a:	0b07a703          	lw	a4,176(a5)
ffffffffc0200c3e:	8b05                	andi	a4,a4,1
ffffffffc0200c40:	e329                	bnez	a4,ffffffffc0200c82 <trap+0x80>
                //do_kill(pid)不会暴力当场kill，而是只往目标的proc->flags上贴一张“死刑字条”PF_EXITING
                //等被判死刑的这个进程下次从内核准备回用户态时，在门口被这行拦住
                do_exit(-E_KILLED);
            }
            // 让出cpu，来自时钟中断&用户 yield
            if (current->need_resched)
ffffffffc0200c42:	6f9c                	ld	a5,24(a5)
ffffffffc0200c44:	eb85                	bnez	a5,ffffffffc0200c74 <trap+0x72>
            {
                schedule();
            }
        }
    }
}
ffffffffc0200c46:	60e2                	ld	ra,24(sp)
ffffffffc0200c48:	6442                	ld	s0,16(sp)
ffffffffc0200c4a:	64a2                	ld	s1,8(sp)
ffffffffc0200c4c:	6902                	ld	s2,0(sp)
ffffffffc0200c4e:	6105                	addi	sp,sp,32
ffffffffc0200c50:	8082                	ret
        interrupt_handler(tf);
ffffffffc0200c52:	f17ff0ef          	jal	ra,ffffffffc0200b68 <interrupt_handler>
ffffffffc0200c56:	bff1                	j	ffffffffc0200c32 <trap+0x30>
    if ((intptr_t)tf->cause < 0)
ffffffffc0200c58:	0006c863          	bltz	a3,ffffffffc0200c68 <trap+0x66>
}
ffffffffc0200c5c:	6442                	ld	s0,16(sp)
ffffffffc0200c5e:	60e2                	ld	ra,24(sp)
ffffffffc0200c60:	64a2                	ld	s1,8(sp)
ffffffffc0200c62:	6902                	ld	s2,0(sp)
ffffffffc0200c64:	6105                	addi	sp,sp,32
        exception_handler(tf);
ffffffffc0200c66:	bf35                	j	ffffffffc0200ba2 <exception_handler>
}
ffffffffc0200c68:	6442                	ld	s0,16(sp)
ffffffffc0200c6a:	60e2                	ld	ra,24(sp)
ffffffffc0200c6c:	64a2                	ld	s1,8(sp)
ffffffffc0200c6e:	6902                	ld	s2,0(sp)
ffffffffc0200c70:	6105                	addi	sp,sp,32
        interrupt_handler(tf);
ffffffffc0200c72:	bddd                	j	ffffffffc0200b68 <interrupt_handler>
}
ffffffffc0200c74:	6442                	ld	s0,16(sp)
ffffffffc0200c76:	60e2                	ld	ra,24(sp)
ffffffffc0200c78:	64a2                	ld	s1,8(sp)
ffffffffc0200c7a:	6902                	ld	s2,0(sp)
ffffffffc0200c7c:	6105                	addi	sp,sp,32
                schedule();
ffffffffc0200c7e:	58b0306f          	j	ffffffffc0204a08 <schedule>
                do_exit(-E_KILLED);
ffffffffc0200c82:	555d                	li	a0,-9
ffffffffc0200c84:	7f2030ef          	jal	ra,ffffffffc0204476 <do_exit>
ffffffffc0200c88:	601c                	ld	a5,0(s0)
ffffffffc0200c8a:	bf65                	j	ffffffffc0200c42 <trap+0x40>

ffffffffc0200c8c <__alltraps>:
    LOAD x2, 2*REGBYTES(sp) #如果是用户态产生的中断，此时sp恢复为用户栈指针
    .endm

    .globl __alltraps
__alltraps:
    SAVE_ALL
ffffffffc0200c8c:	14011173          	csrrw	sp,sscratch,sp
ffffffffc0200c90:	00011463          	bnez	sp,ffffffffc0200c98 <__alltraps+0xc>
ffffffffc0200c94:	14002173          	csrr	sp,sscratch
ffffffffc0200c98:	712d                	addi	sp,sp,-288
ffffffffc0200c9a:	e002                	sd	zero,0(sp)
ffffffffc0200c9c:	e406                	sd	ra,8(sp)
ffffffffc0200c9e:	ec0e                	sd	gp,24(sp)
ffffffffc0200ca0:	f012                	sd	tp,32(sp)
ffffffffc0200ca2:	f416                	sd	t0,40(sp)
ffffffffc0200ca4:	f81a                	sd	t1,48(sp)
ffffffffc0200ca6:	fc1e                	sd	t2,56(sp)
ffffffffc0200ca8:	e0a2                	sd	s0,64(sp)
ffffffffc0200caa:	e4a6                	sd	s1,72(sp)
ffffffffc0200cac:	e8aa                	sd	a0,80(sp)
ffffffffc0200cae:	ecae                	sd	a1,88(sp)
ffffffffc0200cb0:	f0b2                	sd	a2,96(sp)
ffffffffc0200cb2:	f4b6                	sd	a3,104(sp)
ffffffffc0200cb4:	f8ba                	sd	a4,112(sp)
ffffffffc0200cb6:	fcbe                	sd	a5,120(sp)
ffffffffc0200cb8:	e142                	sd	a6,128(sp)
ffffffffc0200cba:	e546                	sd	a7,136(sp)
ffffffffc0200cbc:	e94a                	sd	s2,144(sp)
ffffffffc0200cbe:	ed4e                	sd	s3,152(sp)
ffffffffc0200cc0:	f152                	sd	s4,160(sp)
ffffffffc0200cc2:	f556                	sd	s5,168(sp)
ffffffffc0200cc4:	f95a                	sd	s6,176(sp)
ffffffffc0200cc6:	fd5e                	sd	s7,184(sp)
ffffffffc0200cc8:	e1e2                	sd	s8,192(sp)
ffffffffc0200cca:	e5e6                	sd	s9,200(sp)
ffffffffc0200ccc:	e9ea                	sd	s10,208(sp)
ffffffffc0200cce:	edee                	sd	s11,216(sp)
ffffffffc0200cd0:	f1f2                	sd	t3,224(sp)
ffffffffc0200cd2:	f5f6                	sd	t4,232(sp)
ffffffffc0200cd4:	f9fa                	sd	t5,240(sp)
ffffffffc0200cd6:	fdfe                	sd	t6,248(sp)
ffffffffc0200cd8:	14001473          	csrrw	s0,sscratch,zero
ffffffffc0200cdc:	100024f3          	csrr	s1,sstatus
ffffffffc0200ce0:	14102973          	csrr	s2,sepc
ffffffffc0200ce4:	143029f3          	csrr	s3,stval
ffffffffc0200ce8:	14202a73          	csrr	s4,scause
ffffffffc0200cec:	e822                	sd	s0,16(sp)
ffffffffc0200cee:	e226                	sd	s1,256(sp)
ffffffffc0200cf0:	e64a                	sd	s2,264(sp)
ffffffffc0200cf2:	ea4e                	sd	s3,272(sp)
ffffffffc0200cf4:	ee52                	sd	s4,280(sp)

    #lab3 2414025
    mv a0, sp
ffffffffc0200cf6:	850a                	mv	a0,sp
    jal trap
ffffffffc0200cf8:	f0bff0ef          	jal	ra,ffffffffc0200c02 <trap>

ffffffffc0200cfc <__trapret>:
    # sp should be the same as before "jal trap"

    .globl __trapret
__trapret:
    RESTORE_ALL
ffffffffc0200cfc:	6492                	ld	s1,256(sp)
ffffffffc0200cfe:	6932                	ld	s2,264(sp)
ffffffffc0200d00:	1004f413          	andi	s0,s1,256
ffffffffc0200d04:	e401                	bnez	s0,ffffffffc0200d0c <__trapret+0x10>
ffffffffc0200d06:	1200                	addi	s0,sp,288
ffffffffc0200d08:	14041073          	csrw	sscratch,s0
ffffffffc0200d0c:	10049073          	csrw	sstatus,s1
ffffffffc0200d10:	14191073          	csrw	sepc,s2
ffffffffc0200d14:	60a2                	ld	ra,8(sp)
ffffffffc0200d16:	61e2                	ld	gp,24(sp)
ffffffffc0200d18:	7202                	ld	tp,32(sp)
ffffffffc0200d1a:	72a2                	ld	t0,40(sp)
ffffffffc0200d1c:	7342                	ld	t1,48(sp)
ffffffffc0200d1e:	73e2                	ld	t2,56(sp)
ffffffffc0200d20:	6406                	ld	s0,64(sp)
ffffffffc0200d22:	64a6                	ld	s1,72(sp)
ffffffffc0200d24:	6546                	ld	a0,80(sp)
ffffffffc0200d26:	65e6                	ld	a1,88(sp)
ffffffffc0200d28:	7606                	ld	a2,96(sp)
ffffffffc0200d2a:	76a6                	ld	a3,104(sp)
ffffffffc0200d2c:	7746                	ld	a4,112(sp)
ffffffffc0200d2e:	77e6                	ld	a5,120(sp)
ffffffffc0200d30:	680a                	ld	a6,128(sp)
ffffffffc0200d32:	68aa                	ld	a7,136(sp)
ffffffffc0200d34:	694a                	ld	s2,144(sp)
ffffffffc0200d36:	69ea                	ld	s3,152(sp)
ffffffffc0200d38:	7a0a                	ld	s4,160(sp)
ffffffffc0200d3a:	7aaa                	ld	s5,168(sp)
ffffffffc0200d3c:	7b4a                	ld	s6,176(sp)
ffffffffc0200d3e:	7bea                	ld	s7,184(sp)
ffffffffc0200d40:	6c0e                	ld	s8,192(sp)
ffffffffc0200d42:	6cae                	ld	s9,200(sp)
ffffffffc0200d44:	6d4e                	ld	s10,208(sp)
ffffffffc0200d46:	6dee                	ld	s11,216(sp)
ffffffffc0200d48:	7e0e                	ld	t3,224(sp)
ffffffffc0200d4a:	7eae                	ld	t4,232(sp)
ffffffffc0200d4c:	7f4e                	ld	t5,240(sp)
ffffffffc0200d4e:	7fee                	ld	t6,248(sp)
ffffffffc0200d50:	6142                	ld	sp,16(sp)
    # return from supervisor call
    sret
ffffffffc0200d52:	10200073          	sret

ffffffffc0200d56 <forkrets>:
 
    .globl forkrets
forkrets:
    # set stack to this new process's trapframe
    move sp, a0
ffffffffc0200d56:	812a                	mv	sp,a0
    j __trapret
ffffffffc0200d58:	b755                	j	ffffffffc0200cfc <__trapret>

ffffffffc0200d5a <pa2page.part.0>:
{
    return page2ppn(page) << PGSHIFT;
}

static inline struct Page *
pa2page(uintptr_t pa)
ffffffffc0200d5a:	1141                	addi	sp,sp,-16
{
    if (PPN(pa) >= npage)
    {
        panic("pa2page called with invalid pa");
ffffffffc0200d5c:	00005617          	auipc	a2,0x5
ffffffffc0200d60:	acc60613          	addi	a2,a2,-1332 # ffffffffc0205828 <commands+0x560>
ffffffffc0200d64:	06900593          	li	a1,105
ffffffffc0200d68:	00005517          	auipc	a0,0x5
ffffffffc0200d6c:	ae050513          	addi	a0,a0,-1312 # ffffffffc0205848 <commands+0x580>
pa2page(uintptr_t pa)
ffffffffc0200d70:	e406                	sd	ra,8(sp)
        panic("pa2page called with invalid pa");
ffffffffc0200d72:	c6cff0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0200d76 <alloc_pages>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0200d76:	100027f3          	csrr	a5,sstatus
ffffffffc0200d7a:	8b89                	andi	a5,a5,2
ffffffffc0200d7c:	eb81                	bnez	a5,ffffffffc0200d8c <alloc_pages+0x16>
{
    struct Page *page = NULL;
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        page = pmm_manager->alloc_pages(n);
ffffffffc0200d7e:	000a4797          	auipc	a5,0xa4
ffffffffc0200d82:	ce27b783          	ld	a5,-798(a5) # ffffffffc02a4a60 <pmm_manager>
ffffffffc0200d86:	0187b303          	ld	t1,24(a5)
ffffffffc0200d8a:	8302                	jr	t1
{
ffffffffc0200d8c:	1141                	addi	sp,sp,-16
ffffffffc0200d8e:	e406                	sd	ra,8(sp)
ffffffffc0200d90:	e022                	sd	s0,0(sp)
ffffffffc0200d92:	842a                	mv	s0,a0
        intr_disable();
ffffffffc0200d94:	b85ff0ef          	jal	ra,ffffffffc0200918 <intr_disable>
        page = pmm_manager->alloc_pages(n);
ffffffffc0200d98:	000a4797          	auipc	a5,0xa4
ffffffffc0200d9c:	cc87b783          	ld	a5,-824(a5) # ffffffffc02a4a60 <pmm_manager>
ffffffffc0200da0:	6f9c                	ld	a5,24(a5)
ffffffffc0200da2:	8522                	mv	a0,s0
ffffffffc0200da4:	9782                	jalr	a5
ffffffffc0200da6:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0200da8:	b6bff0ef          	jal	ra,ffffffffc0200912 <intr_enable>
    }
    local_intr_restore(intr_flag);
    return page;
}
ffffffffc0200dac:	60a2                	ld	ra,8(sp)
ffffffffc0200dae:	8522                	mv	a0,s0
ffffffffc0200db0:	6402                	ld	s0,0(sp)
ffffffffc0200db2:	0141                	addi	sp,sp,16
ffffffffc0200db4:	8082                	ret

ffffffffc0200db6 <free_pages>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0200db6:	100027f3          	csrr	a5,sstatus
ffffffffc0200dba:	8b89                	andi	a5,a5,2
ffffffffc0200dbc:	eb81                	bnez	a5,ffffffffc0200dcc <free_pages+0x16>
void free_pages(struct Page *base, size_t n)
{
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        pmm_manager->free_pages(base, n);
ffffffffc0200dbe:	000a4797          	auipc	a5,0xa4
ffffffffc0200dc2:	ca27b783          	ld	a5,-862(a5) # ffffffffc02a4a60 <pmm_manager>
ffffffffc0200dc6:	0207b303          	ld	t1,32(a5)
ffffffffc0200dca:	8302                	jr	t1
{
ffffffffc0200dcc:	1101                	addi	sp,sp,-32
ffffffffc0200dce:	ec06                	sd	ra,24(sp)
ffffffffc0200dd0:	e822                	sd	s0,16(sp)
ffffffffc0200dd2:	e426                	sd	s1,8(sp)
ffffffffc0200dd4:	842a                	mv	s0,a0
ffffffffc0200dd6:	84ae                	mv	s1,a1
        intr_disable();
ffffffffc0200dd8:	b41ff0ef          	jal	ra,ffffffffc0200918 <intr_disable>
        pmm_manager->free_pages(base, n);
ffffffffc0200ddc:	000a4797          	auipc	a5,0xa4
ffffffffc0200de0:	c847b783          	ld	a5,-892(a5) # ffffffffc02a4a60 <pmm_manager>
ffffffffc0200de4:	739c                	ld	a5,32(a5)
ffffffffc0200de6:	85a6                	mv	a1,s1
ffffffffc0200de8:	8522                	mv	a0,s0
ffffffffc0200dea:	9782                	jalr	a5
    }
    local_intr_restore(intr_flag);
}
ffffffffc0200dec:	6442                	ld	s0,16(sp)
ffffffffc0200dee:	60e2                	ld	ra,24(sp)
ffffffffc0200df0:	64a2                	ld	s1,8(sp)
ffffffffc0200df2:	6105                	addi	sp,sp,32
        intr_enable();
ffffffffc0200df4:	be39                	j	ffffffffc0200912 <intr_enable>

ffffffffc0200df6 <nr_free_pages>:
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0200df6:	100027f3          	csrr	a5,sstatus
ffffffffc0200dfa:	8b89                	andi	a5,a5,2
ffffffffc0200dfc:	eb81                	bnez	a5,ffffffffc0200e0c <nr_free_pages+0x16>
{
    size_t ret;
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        ret = pmm_manager->nr_free_pages();
ffffffffc0200dfe:	000a4797          	auipc	a5,0xa4
ffffffffc0200e02:	c627b783          	ld	a5,-926(a5) # ffffffffc02a4a60 <pmm_manager>
ffffffffc0200e06:	0287b303          	ld	t1,40(a5)
ffffffffc0200e0a:	8302                	jr	t1
{
ffffffffc0200e0c:	1141                	addi	sp,sp,-16
ffffffffc0200e0e:	e406                	sd	ra,8(sp)
ffffffffc0200e10:	e022                	sd	s0,0(sp)
        intr_disable();
ffffffffc0200e12:	b07ff0ef          	jal	ra,ffffffffc0200918 <intr_disable>
        ret = pmm_manager->nr_free_pages();
ffffffffc0200e16:	000a4797          	auipc	a5,0xa4
ffffffffc0200e1a:	c4a7b783          	ld	a5,-950(a5) # ffffffffc02a4a60 <pmm_manager>
ffffffffc0200e1e:	779c                	ld	a5,40(a5)
ffffffffc0200e20:	9782                	jalr	a5
ffffffffc0200e22:	842a                	mv	s0,a0
        intr_enable();
ffffffffc0200e24:	aefff0ef          	jal	ra,ffffffffc0200912 <intr_enable>
    }
    local_intr_restore(intr_flag);
    return ret;
}
ffffffffc0200e28:	60a2                	ld	ra,8(sp)
ffffffffc0200e2a:	8522                	mv	a0,s0
ffffffffc0200e2c:	6402                	ld	s0,0(sp)
ffffffffc0200e2e:	0141                	addi	sp,sp,16
ffffffffc0200e30:	8082                	ret

ffffffffc0200e32 <get_pte>:
//  la:     the linear address need to map
//  create: a logical value to decide if alloc a page for PT
// return vaule: the kernel virtual address of this pte
pte_t *get_pte(pde_t *pgdir, uintptr_t la, bool create)
{
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc0200e32:	01e5d793          	srli	a5,a1,0x1e
ffffffffc0200e36:	1ff7f793          	andi	a5,a5,511
{
ffffffffc0200e3a:	7139                	addi	sp,sp,-64
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc0200e3c:	078e                	slli	a5,a5,0x3
{
ffffffffc0200e3e:	f426                	sd	s1,40(sp)
    pde_t *pdep1 = &pgdir[PDX1(la)];
ffffffffc0200e40:	00f504b3          	add	s1,a0,a5
    if (!(*pdep1 & PTE_V))
ffffffffc0200e44:	6094                	ld	a3,0(s1)
{
ffffffffc0200e46:	f04a                	sd	s2,32(sp)
ffffffffc0200e48:	ec4e                	sd	s3,24(sp)
ffffffffc0200e4a:	e852                	sd	s4,16(sp)
ffffffffc0200e4c:	fc06                	sd	ra,56(sp)
ffffffffc0200e4e:	f822                	sd	s0,48(sp)
ffffffffc0200e50:	e456                	sd	s5,8(sp)
ffffffffc0200e52:	e05a                	sd	s6,0(sp)
    if (!(*pdep1 & PTE_V))
ffffffffc0200e54:	0016f793          	andi	a5,a3,1
{
ffffffffc0200e58:	892e                	mv	s2,a1
ffffffffc0200e5a:	89b2                	mv	s3,a2
ffffffffc0200e5c:	000a4a17          	auipc	s4,0xa4
ffffffffc0200e60:	bc4a0a13          	addi	s4,s4,-1084 # ffffffffc02a4a20 <npage>
    if (!(*pdep1 & PTE_V))
ffffffffc0200e64:	e7b5                	bnez	a5,ffffffffc0200ed0 <get_pte+0x9e>
    {
        struct Page *page;
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0200e66:	12060b63          	beqz	a2,ffffffffc0200f9c <get_pte+0x16a>
ffffffffc0200e6a:	4505                	li	a0,1
ffffffffc0200e6c:	f0bff0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0200e70:	842a                	mv	s0,a0
ffffffffc0200e72:	12050563          	beqz	a0,ffffffffc0200f9c <get_pte+0x16a>
    return page - pages + nbase;
ffffffffc0200e76:	000a4b17          	auipc	s6,0xa4
ffffffffc0200e7a:	c02b0b13          	addi	s6,s6,-1022 # ffffffffc02a4a78 <pages>
ffffffffc0200e7e:	000b3503          	ld	a0,0(s6)
ffffffffc0200e82:	00080ab7          	lui	s5,0x80
        {
            return NULL;
        }
        set_page_ref(page, 1);
        uintptr_t pa = page2pa(page);
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0200e86:	000a4a17          	auipc	s4,0xa4
ffffffffc0200e8a:	b9aa0a13          	addi	s4,s4,-1126 # ffffffffc02a4a20 <npage>
ffffffffc0200e8e:	40a40533          	sub	a0,s0,a0
ffffffffc0200e92:	8519                	srai	a0,a0,0x6
ffffffffc0200e94:	9556                	add	a0,a0,s5
ffffffffc0200e96:	000a3703          	ld	a4,0(s4)
ffffffffc0200e9a:	00c51793          	slli	a5,a0,0xc
}

static inline void
set_page_ref(struct Page *page, int val)
{
    page->ref = val;
ffffffffc0200e9e:	4685                	li	a3,1
ffffffffc0200ea0:	c014                	sw	a3,0(s0)
ffffffffc0200ea2:	83b1                	srli	a5,a5,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc0200ea4:	0532                	slli	a0,a0,0xc
ffffffffc0200ea6:	14e7f263          	bgeu	a5,a4,ffffffffc0200fea <get_pte+0x1b8>
ffffffffc0200eaa:	000a4797          	auipc	a5,0xa4
ffffffffc0200eae:	bbe7b783          	ld	a5,-1090(a5) # ffffffffc02a4a68 <va_pa_offset>
ffffffffc0200eb2:	6605                	lui	a2,0x1
ffffffffc0200eb4:	4581                	li	a1,0
ffffffffc0200eb6:	953e                	add	a0,a0,a5
ffffffffc0200eb8:	53b030ef          	jal	ra,ffffffffc0204bf2 <memset>
    return page - pages + nbase;
ffffffffc0200ebc:	000b3683          	ld	a3,0(s6)
ffffffffc0200ec0:	40d406b3          	sub	a3,s0,a3
ffffffffc0200ec4:	8699                	srai	a3,a3,0x6
ffffffffc0200ec6:	96d6                	add	a3,a3,s5
}

// construct PTE from a page and permission bits
static inline pte_t pte_create(uintptr_t ppn, int type)
{
    return (ppn << PTE_PPN_SHIFT) | PTE_V | type;
ffffffffc0200ec8:	06aa                	slli	a3,a3,0xa
ffffffffc0200eca:	0116e693          	ori	a3,a3,17
        *pdep1 = pte_create(page2ppn(page), PTE_U | PTE_V);
ffffffffc0200ece:	e094                	sd	a3,0(s1)
    }

    pde_t *pdep0 = &((pde_t *)KADDR(PDE_ADDR(*pdep1)))[PDX0(la)];
ffffffffc0200ed0:	77fd                	lui	a5,0xfffff
ffffffffc0200ed2:	068a                	slli	a3,a3,0x2
ffffffffc0200ed4:	000a3703          	ld	a4,0(s4)
ffffffffc0200ed8:	8efd                	and	a3,a3,a5
ffffffffc0200eda:	00c6d793          	srli	a5,a3,0xc
ffffffffc0200ede:	0ce7f163          	bgeu	a5,a4,ffffffffc0200fa0 <get_pte+0x16e>
ffffffffc0200ee2:	000a4a97          	auipc	s5,0xa4
ffffffffc0200ee6:	b86a8a93          	addi	s5,s5,-1146 # ffffffffc02a4a68 <va_pa_offset>
ffffffffc0200eea:	000ab403          	ld	s0,0(s5)
ffffffffc0200eee:	01595793          	srli	a5,s2,0x15
ffffffffc0200ef2:	1ff7f793          	andi	a5,a5,511
ffffffffc0200ef6:	96a2                	add	a3,a3,s0
ffffffffc0200ef8:	00379413          	slli	s0,a5,0x3
ffffffffc0200efc:	9436                	add	s0,s0,a3
    if (!(*pdep0 & PTE_V))
ffffffffc0200efe:	6014                	ld	a3,0(s0)
ffffffffc0200f00:	0016f793          	andi	a5,a3,1
ffffffffc0200f04:	e3ad                	bnez	a5,ffffffffc0200f66 <get_pte+0x134>
    {
        struct Page *page;
        if (!create || (page = alloc_page()) == NULL)
ffffffffc0200f06:	08098b63          	beqz	s3,ffffffffc0200f9c <get_pte+0x16a>
ffffffffc0200f0a:	4505                	li	a0,1
ffffffffc0200f0c:	e6bff0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0200f10:	84aa                	mv	s1,a0
ffffffffc0200f12:	c549                	beqz	a0,ffffffffc0200f9c <get_pte+0x16a>
    return page - pages + nbase;
ffffffffc0200f14:	000a4b17          	auipc	s6,0xa4
ffffffffc0200f18:	b64b0b13          	addi	s6,s6,-1180 # ffffffffc02a4a78 <pages>
ffffffffc0200f1c:	000b3503          	ld	a0,0(s6)
ffffffffc0200f20:	000809b7          	lui	s3,0x80
        {
            return NULL;
        }
        set_page_ref(page, 1);
        uintptr_t pa = page2pa(page);
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0200f24:	000a3703          	ld	a4,0(s4)
ffffffffc0200f28:	40a48533          	sub	a0,s1,a0
ffffffffc0200f2c:	8519                	srai	a0,a0,0x6
ffffffffc0200f2e:	954e                	add	a0,a0,s3
ffffffffc0200f30:	00c51793          	slli	a5,a0,0xc
    page->ref = val;
ffffffffc0200f34:	4685                	li	a3,1
ffffffffc0200f36:	c094                	sw	a3,0(s1)
ffffffffc0200f38:	83b1                	srli	a5,a5,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc0200f3a:	0532                	slli	a0,a0,0xc
ffffffffc0200f3c:	08e7fa63          	bgeu	a5,a4,ffffffffc0200fd0 <get_pte+0x19e>
ffffffffc0200f40:	000ab783          	ld	a5,0(s5)
ffffffffc0200f44:	6605                	lui	a2,0x1
ffffffffc0200f46:	4581                	li	a1,0
ffffffffc0200f48:	953e                	add	a0,a0,a5
ffffffffc0200f4a:	4a9030ef          	jal	ra,ffffffffc0204bf2 <memset>
    return page - pages + nbase;
ffffffffc0200f4e:	000b3683          	ld	a3,0(s6)
ffffffffc0200f52:	40d486b3          	sub	a3,s1,a3
ffffffffc0200f56:	8699                	srai	a3,a3,0x6
ffffffffc0200f58:	96ce                	add	a3,a3,s3
    return (ppn << PTE_PPN_SHIFT) | PTE_V | type;
ffffffffc0200f5a:	06aa                	slli	a3,a3,0xa
ffffffffc0200f5c:	0116e693          	ori	a3,a3,17
        *pdep0 = pte_create(page2ppn(page), PTE_U | PTE_V);
ffffffffc0200f60:	e014                	sd	a3,0(s0)
ffffffffc0200f62:	000a3703          	ld	a4,0(s4)
    }
    return &((pte_t *)KADDR(PDE_ADDR(*pdep0)))[PTX(la)];
ffffffffc0200f66:	068a                	slli	a3,a3,0x2
ffffffffc0200f68:	757d                	lui	a0,0xfffff
ffffffffc0200f6a:	8ee9                	and	a3,a3,a0
ffffffffc0200f6c:	00c6d793          	srli	a5,a3,0xc
ffffffffc0200f70:	04e7f463          	bgeu	a5,a4,ffffffffc0200fb8 <get_pte+0x186>
ffffffffc0200f74:	000ab503          	ld	a0,0(s5)
ffffffffc0200f78:	00c95913          	srli	s2,s2,0xc
ffffffffc0200f7c:	1ff97913          	andi	s2,s2,511
ffffffffc0200f80:	96aa                	add	a3,a3,a0
ffffffffc0200f82:	00391513          	slli	a0,s2,0x3
ffffffffc0200f86:	9536                	add	a0,a0,a3
}
ffffffffc0200f88:	70e2                	ld	ra,56(sp)
ffffffffc0200f8a:	7442                	ld	s0,48(sp)
ffffffffc0200f8c:	74a2                	ld	s1,40(sp)
ffffffffc0200f8e:	7902                	ld	s2,32(sp)
ffffffffc0200f90:	69e2                	ld	s3,24(sp)
ffffffffc0200f92:	6a42                	ld	s4,16(sp)
ffffffffc0200f94:	6aa2                	ld	s5,8(sp)
ffffffffc0200f96:	6b02                	ld	s6,0(sp)
ffffffffc0200f98:	6121                	addi	sp,sp,64
ffffffffc0200f9a:	8082                	ret
            return NULL;
ffffffffc0200f9c:	4501                	li	a0,0
ffffffffc0200f9e:	b7ed                	j	ffffffffc0200f88 <get_pte+0x156>
    pde_t *pdep0 = &((pde_t *)KADDR(PDE_ADDR(*pdep1)))[PDX0(la)];
ffffffffc0200fa0:	00005617          	auipc	a2,0x5
ffffffffc0200fa4:	8b860613          	addi	a2,a2,-1864 # ffffffffc0205858 <commands+0x590>
ffffffffc0200fa8:	0fc00593          	li	a1,252
ffffffffc0200fac:	00005517          	auipc	a0,0x5
ffffffffc0200fb0:	8d450513          	addi	a0,a0,-1836 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0200fb4:	a2aff0ef          	jal	ra,ffffffffc02001de <__panic>
    return &((pte_t *)KADDR(PDE_ADDR(*pdep0)))[PTX(la)];
ffffffffc0200fb8:	00005617          	auipc	a2,0x5
ffffffffc0200fbc:	8a060613          	addi	a2,a2,-1888 # ffffffffc0205858 <commands+0x590>
ffffffffc0200fc0:	10900593          	li	a1,265
ffffffffc0200fc4:	00005517          	auipc	a0,0x5
ffffffffc0200fc8:	8bc50513          	addi	a0,a0,-1860 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0200fcc:	a12ff0ef          	jal	ra,ffffffffc02001de <__panic>
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0200fd0:	86aa                	mv	a3,a0
ffffffffc0200fd2:	00005617          	auipc	a2,0x5
ffffffffc0200fd6:	88660613          	addi	a2,a2,-1914 # ffffffffc0205858 <commands+0x590>
ffffffffc0200fda:	10600593          	li	a1,262
ffffffffc0200fde:	00005517          	auipc	a0,0x5
ffffffffc0200fe2:	8a250513          	addi	a0,a0,-1886 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0200fe6:	9f8ff0ef          	jal	ra,ffffffffc02001de <__panic>
        memset(KADDR(pa), 0, PGSIZE);
ffffffffc0200fea:	86aa                	mv	a3,a0
ffffffffc0200fec:	00005617          	auipc	a2,0x5
ffffffffc0200ff0:	86c60613          	addi	a2,a2,-1940 # ffffffffc0205858 <commands+0x590>
ffffffffc0200ff4:	0f800593          	li	a1,248
ffffffffc0200ff8:	00005517          	auipc	a0,0x5
ffffffffc0200ffc:	88850513          	addi	a0,a0,-1912 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201000:	9deff0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0201004 <get_page>:

// get_page - get related Page struct for linear address la using PDT pgdir
struct Page *get_page(pde_t *pgdir, uintptr_t la, pte_t **ptep_store)
{
ffffffffc0201004:	1141                	addi	sp,sp,-16
ffffffffc0201006:	e022                	sd	s0,0(sp)
ffffffffc0201008:	8432                	mv	s0,a2
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc020100a:	4601                	li	a2,0
{
ffffffffc020100c:	e406                	sd	ra,8(sp)
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc020100e:	e25ff0ef          	jal	ra,ffffffffc0200e32 <get_pte>
    if (ptep_store != NULL)
ffffffffc0201012:	c011                	beqz	s0,ffffffffc0201016 <get_page+0x12>
    {
        *ptep_store = ptep;
ffffffffc0201014:	e008                	sd	a0,0(s0)
    }
    if (ptep != NULL && *ptep & PTE_V)
ffffffffc0201016:	c511                	beqz	a0,ffffffffc0201022 <get_page+0x1e>
ffffffffc0201018:	611c                	ld	a5,0(a0)
    {
        return pte2page(*ptep);
    }
    return NULL;
ffffffffc020101a:	4501                	li	a0,0
    if (ptep != NULL && *ptep & PTE_V)
ffffffffc020101c:	0017f713          	andi	a4,a5,1
ffffffffc0201020:	e709                	bnez	a4,ffffffffc020102a <get_page+0x26>
}
ffffffffc0201022:	60a2                	ld	ra,8(sp)
ffffffffc0201024:	6402                	ld	s0,0(sp)
ffffffffc0201026:	0141                	addi	sp,sp,16
ffffffffc0201028:	8082                	ret
    return pa2page(PTE_ADDR(pte));
ffffffffc020102a:	078a                	slli	a5,a5,0x2
ffffffffc020102c:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc020102e:	000a4717          	auipc	a4,0xa4
ffffffffc0201032:	9f273703          	ld	a4,-1550(a4) # ffffffffc02a4a20 <npage>
ffffffffc0201036:	00e7ff63          	bgeu	a5,a4,ffffffffc0201054 <get_page+0x50>
ffffffffc020103a:	60a2                	ld	ra,8(sp)
ffffffffc020103c:	6402                	ld	s0,0(sp)
    return &pages[PPN(pa) - nbase];
ffffffffc020103e:	fff80537          	lui	a0,0xfff80
ffffffffc0201042:	97aa                	add	a5,a5,a0
ffffffffc0201044:	079a                	slli	a5,a5,0x6
ffffffffc0201046:	000a4517          	auipc	a0,0xa4
ffffffffc020104a:	a3253503          	ld	a0,-1486(a0) # ffffffffc02a4a78 <pages>
ffffffffc020104e:	953e                	add	a0,a0,a5
ffffffffc0201050:	0141                	addi	sp,sp,16
ffffffffc0201052:	8082                	ret
ffffffffc0201054:	d07ff0ef          	jal	ra,ffffffffc0200d5a <pa2page.part.0>

ffffffffc0201058 <unmap_range>:
        tlb_invalidate(pgdir, la);
    }
}

void unmap_range(pde_t *pgdir, uintptr_t start, uintptr_t end)
{
ffffffffc0201058:	711d                	addi	sp,sp,-96
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc020105a:	00c5e7b3          	or	a5,a1,a2
{
ffffffffc020105e:	ec86                	sd	ra,88(sp)
ffffffffc0201060:	e8a2                	sd	s0,80(sp)
ffffffffc0201062:	e4a6                	sd	s1,72(sp)
ffffffffc0201064:	e0ca                	sd	s2,64(sp)
ffffffffc0201066:	fc4e                	sd	s3,56(sp)
ffffffffc0201068:	f852                	sd	s4,48(sp)
ffffffffc020106a:	f456                	sd	s5,40(sp)
ffffffffc020106c:	f05a                	sd	s6,32(sp)
ffffffffc020106e:	ec5e                	sd	s7,24(sp)
ffffffffc0201070:	e862                	sd	s8,16(sp)
ffffffffc0201072:	e466                	sd	s9,8(sp)
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0201074:	17d2                	slli	a5,a5,0x34
ffffffffc0201076:	ebf1                	bnez	a5,ffffffffc020114a <unmap_range+0xf2>
    assert(USER_ACCESS(start, end));
ffffffffc0201078:	002007b7          	lui	a5,0x200
ffffffffc020107c:	842e                	mv	s0,a1
ffffffffc020107e:	0af5e663          	bltu	a1,a5,ffffffffc020112a <unmap_range+0xd2>
ffffffffc0201082:	8932                	mv	s2,a2
ffffffffc0201084:	0ac5f363          	bgeu	a1,a2,ffffffffc020112a <unmap_range+0xd2>
ffffffffc0201088:	4785                	li	a5,1
ffffffffc020108a:	07fe                	slli	a5,a5,0x1f
ffffffffc020108c:	08c7ef63          	bltu	a5,a2,ffffffffc020112a <unmap_range+0xd2>
ffffffffc0201090:	89aa                	mv	s3,a0
        }
        if (*ptep != 0)
        {
            page_remove_pte(pgdir, start, ptep);
        }
        start += PGSIZE;
ffffffffc0201092:	6a05                	lui	s4,0x1
    if (PPN(pa) >= npage)
ffffffffc0201094:	000a4c97          	auipc	s9,0xa4
ffffffffc0201098:	98cc8c93          	addi	s9,s9,-1652 # ffffffffc02a4a20 <npage>
    return &pages[PPN(pa) - nbase];
ffffffffc020109c:	000a4c17          	auipc	s8,0xa4
ffffffffc02010a0:	9dcc0c13          	addi	s8,s8,-1572 # ffffffffc02a4a78 <pages>
ffffffffc02010a4:	fff80bb7          	lui	s7,0xfff80
            start = ROUNDDOWN(start + PTSIZE, PTSIZE);
ffffffffc02010a8:	00200b37          	lui	s6,0x200
ffffffffc02010ac:	ffe00ab7          	lui	s5,0xffe00
        pte_t *ptep = get_pte(pgdir, start, 0);
ffffffffc02010b0:	4601                	li	a2,0
ffffffffc02010b2:	85a2                	mv	a1,s0
ffffffffc02010b4:	854e                	mv	a0,s3
ffffffffc02010b6:	d7dff0ef          	jal	ra,ffffffffc0200e32 <get_pte>
ffffffffc02010ba:	84aa                	mv	s1,a0
        if (ptep == NULL)
ffffffffc02010bc:	cd21                	beqz	a0,ffffffffc0201114 <unmap_range+0xbc>
        if (*ptep != 0)
ffffffffc02010be:	611c                	ld	a5,0(a0)
ffffffffc02010c0:	e38d                	bnez	a5,ffffffffc02010e2 <unmap_range+0x8a>
        start += PGSIZE;
ffffffffc02010c2:	9452                	add	s0,s0,s4
    } while (start != 0 && start < end);
ffffffffc02010c4:	ff2466e3          	bltu	s0,s2,ffffffffc02010b0 <unmap_range+0x58>
}
ffffffffc02010c8:	60e6                	ld	ra,88(sp)
ffffffffc02010ca:	6446                	ld	s0,80(sp)
ffffffffc02010cc:	64a6                	ld	s1,72(sp)
ffffffffc02010ce:	6906                	ld	s2,64(sp)
ffffffffc02010d0:	79e2                	ld	s3,56(sp)
ffffffffc02010d2:	7a42                	ld	s4,48(sp)
ffffffffc02010d4:	7aa2                	ld	s5,40(sp)
ffffffffc02010d6:	7b02                	ld	s6,32(sp)
ffffffffc02010d8:	6be2                	ld	s7,24(sp)
ffffffffc02010da:	6c42                	ld	s8,16(sp)
ffffffffc02010dc:	6ca2                	ld	s9,8(sp)
ffffffffc02010de:	6125                	addi	sp,sp,96
ffffffffc02010e0:	8082                	ret
    if (*ptep & PTE_V)
ffffffffc02010e2:	0017f713          	andi	a4,a5,1
ffffffffc02010e6:	df71                	beqz	a4,ffffffffc02010c2 <unmap_range+0x6a>
    if (PPN(pa) >= npage)
ffffffffc02010e8:	000cb703          	ld	a4,0(s9)
    return pa2page(PTE_ADDR(pte));
ffffffffc02010ec:	078a                	slli	a5,a5,0x2
ffffffffc02010ee:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc02010f0:	06e7fd63          	bgeu	a5,a4,ffffffffc020116a <unmap_range+0x112>
    return &pages[PPN(pa) - nbase];
ffffffffc02010f4:	000c3503          	ld	a0,0(s8)
ffffffffc02010f8:	97de                	add	a5,a5,s7
ffffffffc02010fa:	079a                	slli	a5,a5,0x6
ffffffffc02010fc:	953e                	add	a0,a0,a5
    page->ref -= 1;
ffffffffc02010fe:	411c                	lw	a5,0(a0)
ffffffffc0201100:	fff7871b          	addiw	a4,a5,-1
ffffffffc0201104:	c118                	sw	a4,0(a0)
        if (page_ref(page) == 0)
ffffffffc0201106:	cf11                	beqz	a4,ffffffffc0201122 <unmap_range+0xca>
        *ptep = 0;
ffffffffc0201108:	0004b023          	sd	zero,0(s1)

// invalidate a TLB entry, but only if the page tables being
// edited are the ones currently in use by the processor.
void tlb_invalidate(pde_t *pgdir, uintptr_t la)
{
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc020110c:	12040073          	sfence.vma	s0
        start += PGSIZE;
ffffffffc0201110:	9452                	add	s0,s0,s4
    } while (start != 0 && start < end);
ffffffffc0201112:	bf4d                	j	ffffffffc02010c4 <unmap_range+0x6c>
            start = ROUNDDOWN(start + PTSIZE, PTSIZE);
ffffffffc0201114:	945a                	add	s0,s0,s6
ffffffffc0201116:	01547433          	and	s0,s0,s5
    } while (start != 0 && start < end);
ffffffffc020111a:	d45d                	beqz	s0,ffffffffc02010c8 <unmap_range+0x70>
ffffffffc020111c:	f9246ae3          	bltu	s0,s2,ffffffffc02010b0 <unmap_range+0x58>
ffffffffc0201120:	b765                	j	ffffffffc02010c8 <unmap_range+0x70>
            free_page(page);
ffffffffc0201122:	4585                	li	a1,1
ffffffffc0201124:	c93ff0ef          	jal	ra,ffffffffc0200db6 <free_pages>
ffffffffc0201128:	b7c5                	j	ffffffffc0201108 <unmap_range+0xb0>
    assert(USER_ACCESS(start, end));
ffffffffc020112a:	00004697          	auipc	a3,0x4
ffffffffc020112e:	7ae68693          	addi	a3,a3,1966 # ffffffffc02058d8 <commands+0x610>
ffffffffc0201132:	00004617          	auipc	a2,0x4
ffffffffc0201136:	78e60613          	addi	a2,a2,1934 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020113a:	13000593          	li	a1,304
ffffffffc020113e:	00004517          	auipc	a0,0x4
ffffffffc0201142:	74250513          	addi	a0,a0,1858 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201146:	898ff0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc020114a:	00004697          	auipc	a3,0x4
ffffffffc020114e:	74668693          	addi	a3,a3,1862 # ffffffffc0205890 <commands+0x5c8>
ffffffffc0201152:	00004617          	auipc	a2,0x4
ffffffffc0201156:	76e60613          	addi	a2,a2,1902 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020115a:	12f00593          	li	a1,303
ffffffffc020115e:	00004517          	auipc	a0,0x4
ffffffffc0201162:	72250513          	addi	a0,a0,1826 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201166:	878ff0ef          	jal	ra,ffffffffc02001de <__panic>
ffffffffc020116a:	bf1ff0ef          	jal	ra,ffffffffc0200d5a <pa2page.part.0>

ffffffffc020116e <exit_range>:
{
ffffffffc020116e:	7119                	addi	sp,sp,-128
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0201170:	00c5e7b3          	or	a5,a1,a2
{
ffffffffc0201174:	fc86                	sd	ra,120(sp)
ffffffffc0201176:	f8a2                	sd	s0,112(sp)
ffffffffc0201178:	f4a6                	sd	s1,104(sp)
ffffffffc020117a:	f0ca                	sd	s2,96(sp)
ffffffffc020117c:	ecce                	sd	s3,88(sp)
ffffffffc020117e:	e8d2                	sd	s4,80(sp)
ffffffffc0201180:	e4d6                	sd	s5,72(sp)
ffffffffc0201182:	e0da                	sd	s6,64(sp)
ffffffffc0201184:	fc5e                	sd	s7,56(sp)
ffffffffc0201186:	f862                	sd	s8,48(sp)
ffffffffc0201188:	f466                	sd	s9,40(sp)
ffffffffc020118a:	f06a                	sd	s10,32(sp)
ffffffffc020118c:	ec6e                	sd	s11,24(sp)
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc020118e:	17d2                	slli	a5,a5,0x34
ffffffffc0201190:	1c079163          	bnez	a5,ffffffffc0201352 <exit_range+0x1e4>
    assert(USER_ACCESS(start, end));
ffffffffc0201194:	002007b7          	lui	a5,0x200
ffffffffc0201198:	20f5e563          	bltu	a1,a5,ffffffffc02013a2 <exit_range+0x234>
ffffffffc020119c:	8b32                	mv	s6,a2
ffffffffc020119e:	20c5f263          	bgeu	a1,a2,ffffffffc02013a2 <exit_range+0x234>
ffffffffc02011a2:	4785                	li	a5,1
ffffffffc02011a4:	07fe                	slli	a5,a5,0x1f
ffffffffc02011a6:	1ec7ee63          	bltu	a5,a2,ffffffffc02013a2 <exit_range+0x234>
    d1start = ROUNDDOWN(start, PDSIZE);
ffffffffc02011aa:	c00009b7          	lui	s3,0xc0000
ffffffffc02011ae:	400007b7          	lui	a5,0x40000
ffffffffc02011b2:	0135f9b3          	and	s3,a1,s3
ffffffffc02011b6:	99be                	add	s3,s3,a5
        pde1 = pgdir[PDX1(d1start)];
ffffffffc02011b8:	c0000e37          	lui	t3,0xc0000
ffffffffc02011bc:	01c98933          	add	s2,s3,t3
ffffffffc02011c0:	01e95913          	srli	s2,s2,0x1e
ffffffffc02011c4:	1ff97913          	andi	s2,s2,511
ffffffffc02011c8:	832a                	mv	t1,a0
ffffffffc02011ca:	090e                	slli	s2,s2,0x3
ffffffffc02011cc:	991a                	add	s2,s2,t1
ffffffffc02011ce:	00093b83          	ld	s7,0(s2)
    d0start = ROUNDDOWN(start, PTSIZE);
ffffffffc02011d2:	ffe004b7          	lui	s1,0xffe00
    return KADDR(page2pa(page));
ffffffffc02011d6:	5dfd                	li	s11,-1
        if (pde1 & PTE_V)
ffffffffc02011d8:	001bf793          	andi	a5,s7,1
    d0start = ROUNDDOWN(start, PTSIZE);
ffffffffc02011dc:	8ced                	and	s1,s1,a1
    if (PPN(pa) >= npage)
ffffffffc02011de:	000a4d17          	auipc	s10,0xa4
ffffffffc02011e2:	842d0d13          	addi	s10,s10,-1982 # ffffffffc02a4a20 <npage>
    return KADDR(page2pa(page));
ffffffffc02011e6:	00cddd93          	srli	s11,s11,0xc
ffffffffc02011ea:	000a4717          	auipc	a4,0xa4
ffffffffc02011ee:	87e70713          	addi	a4,a4,-1922 # ffffffffc02a4a68 <va_pa_offset>
    return &pages[PPN(pa) - nbase];
ffffffffc02011f2:	000a4e97          	auipc	t4,0xa4
ffffffffc02011f6:	886e8e93          	addi	t4,t4,-1914 # ffffffffc02a4a78 <pages>
        if (pde1 & PTE_V)
ffffffffc02011fa:	e79d                	bnez	a5,ffffffffc0201228 <exit_range+0xba>
    } while (d1start != 0 && d1start < end);
ffffffffc02011fc:	12098963          	beqz	s3,ffffffffc020132e <exit_range+0x1c0>
ffffffffc0201200:	400007b7          	lui	a5,0x40000
ffffffffc0201204:	84ce                	mv	s1,s3
ffffffffc0201206:	97ce                	add	a5,a5,s3
ffffffffc0201208:	1369f363          	bgeu	s3,s6,ffffffffc020132e <exit_range+0x1c0>
ffffffffc020120c:	89be                	mv	s3,a5
        pde1 = pgdir[PDX1(d1start)];
ffffffffc020120e:	01c98933          	add	s2,s3,t3
ffffffffc0201212:	01e95913          	srli	s2,s2,0x1e
ffffffffc0201216:	1ff97913          	andi	s2,s2,511
ffffffffc020121a:	090e                	slli	s2,s2,0x3
ffffffffc020121c:	991a                	add	s2,s2,t1
ffffffffc020121e:	00093b83          	ld	s7,0(s2)
        if (pde1 & PTE_V)
ffffffffc0201222:	001bf793          	andi	a5,s7,1
ffffffffc0201226:	dbf9                	beqz	a5,ffffffffc02011fc <exit_range+0x8e>
    if (PPN(pa) >= npage)
ffffffffc0201228:	000d3783          	ld	a5,0(s10)
    return pa2page(PDE_ADDR(pde));
ffffffffc020122c:	0b8a                	slli	s7,s7,0x2
ffffffffc020122e:	00cbdb93          	srli	s7,s7,0xc
    if (PPN(pa) >= npage)
ffffffffc0201232:	14fbfc63          	bgeu	s7,a5,ffffffffc020138a <exit_range+0x21c>
    return &pages[PPN(pa) - nbase];
ffffffffc0201236:	fff80ab7          	lui	s5,0xfff80
ffffffffc020123a:	9ade                	add	s5,s5,s7
    return page - pages + nbase;
ffffffffc020123c:	000806b7          	lui	a3,0x80
ffffffffc0201240:	96d6                	add	a3,a3,s5
    return &pages[PPN(pa) - nbase];
ffffffffc0201242:	006a9593          	slli	a1,s5,0x6
    return KADDR(page2pa(page));
ffffffffc0201246:	01b6f633          	and	a2,a3,s11
    return &pages[PPN(pa) - nbase];
ffffffffc020124a:	e42e                	sd	a1,8(sp)
    return page2ppn(page) << PGSHIFT;
ffffffffc020124c:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc020124e:	12f67263          	bgeu	a2,a5,ffffffffc0201372 <exit_range+0x204>
ffffffffc0201252:	00073a03          	ld	s4,0(a4)
            free_pd0 = 1;
ffffffffc0201256:	4c85                	li	s9,1
    return &pages[PPN(pa) - nbase];
ffffffffc0201258:	fff808b7          	lui	a7,0xfff80
    return KADDR(page2pa(page));
ffffffffc020125c:	9a36                	add	s4,s4,a3
    return page - pages + nbase;
ffffffffc020125e:	00080837          	lui	a6,0x80
ffffffffc0201262:	6a85                	lui	s5,0x1
                d0start += PTSIZE;
ffffffffc0201264:	00200c37          	lui	s8,0x200
ffffffffc0201268:	a801                	j	ffffffffc0201278 <exit_range+0x10a>
                    free_pd0 = 0;
ffffffffc020126a:	4c81                	li	s9,0
                d0start += PTSIZE;
ffffffffc020126c:	94e2                	add	s1,s1,s8
            } while (d0start != 0 && d0start < d1start + PDSIZE && d0start < end);
ffffffffc020126e:	c0d9                	beqz	s1,ffffffffc02012f4 <exit_range+0x186>
ffffffffc0201270:	0934f263          	bgeu	s1,s3,ffffffffc02012f4 <exit_range+0x186>
ffffffffc0201274:	0d64fc63          	bgeu	s1,s6,ffffffffc020134c <exit_range+0x1de>
                pde0 = pd0[PDX0(d0start)];
ffffffffc0201278:	0154d413          	srli	s0,s1,0x15
ffffffffc020127c:	1ff47413          	andi	s0,s0,511
ffffffffc0201280:	040e                	slli	s0,s0,0x3
ffffffffc0201282:	9452                	add	s0,s0,s4
ffffffffc0201284:	601c                	ld	a5,0(s0)
                if (pde0 & PTE_V)
ffffffffc0201286:	0017f693          	andi	a3,a5,1
ffffffffc020128a:	d2e5                	beqz	a3,ffffffffc020126a <exit_range+0xfc>
    if (PPN(pa) >= npage)
ffffffffc020128c:	000d3583          	ld	a1,0(s10)
    return pa2page(PDE_ADDR(pde));
ffffffffc0201290:	00279513          	slli	a0,a5,0x2
ffffffffc0201294:	8131                	srli	a0,a0,0xc
    if (PPN(pa) >= npage)
ffffffffc0201296:	0eb57a63          	bgeu	a0,a1,ffffffffc020138a <exit_range+0x21c>
    return &pages[PPN(pa) - nbase];
ffffffffc020129a:	9546                	add	a0,a0,a7
    return page - pages + nbase;
ffffffffc020129c:	010506b3          	add	a3,a0,a6
    return KADDR(page2pa(page));
ffffffffc02012a0:	01b6f7b3          	and	a5,a3,s11
    return &pages[PPN(pa) - nbase];
ffffffffc02012a4:	051a                	slli	a0,a0,0x6
    return page2ppn(page) << PGSHIFT;
ffffffffc02012a6:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02012a8:	0cb7f563          	bgeu	a5,a1,ffffffffc0201372 <exit_range+0x204>
ffffffffc02012ac:	631c                	ld	a5,0(a4)
ffffffffc02012ae:	96be                	add	a3,a3,a5
                    for (int i = 0; i < NPTEENTRY; i++)
ffffffffc02012b0:	015685b3          	add	a1,a3,s5
                        if (pt[i] & PTE_V)
ffffffffc02012b4:	629c                	ld	a5,0(a3)
ffffffffc02012b6:	8b85                	andi	a5,a5,1
ffffffffc02012b8:	fbd5                	bnez	a5,ffffffffc020126c <exit_range+0xfe>
                    for (int i = 0; i < NPTEENTRY; i++)
ffffffffc02012ba:	06a1                	addi	a3,a3,8
ffffffffc02012bc:	fed59ce3          	bne	a1,a3,ffffffffc02012b4 <exit_range+0x146>
    return &pages[PPN(pa) - nbase];
ffffffffc02012c0:	000eb783          	ld	a5,0(t4)
                        free_page(pde2page(pde0));
ffffffffc02012c4:	4585                	li	a1,1
ffffffffc02012c6:	e01a                	sd	t1,0(sp)
ffffffffc02012c8:	953e                	add	a0,a0,a5
ffffffffc02012ca:	aedff0ef          	jal	ra,ffffffffc0200db6 <free_pages>
                d0start += PTSIZE;
ffffffffc02012ce:	94e2                	add	s1,s1,s8
                        pd0[PDX0(d0start)] = 0;
ffffffffc02012d0:	00043023          	sd	zero,0(s0)
ffffffffc02012d4:	6302                	ld	t1,0(sp)
ffffffffc02012d6:	000a3e97          	auipc	t4,0xa3
ffffffffc02012da:	7a2e8e93          	addi	t4,t4,1954 # ffffffffc02a4a78 <pages>
ffffffffc02012de:	c0000e37          	lui	t3,0xc0000
ffffffffc02012e2:	fff808b7          	lui	a7,0xfff80
ffffffffc02012e6:	00080837          	lui	a6,0x80
ffffffffc02012ea:	000a3717          	auipc	a4,0xa3
ffffffffc02012ee:	77e70713          	addi	a4,a4,1918 # ffffffffc02a4a68 <va_pa_offset>
            } while (d0start != 0 && d0start < d1start + PDSIZE && d0start < end);
ffffffffc02012f2:	fcbd                	bnez	s1,ffffffffc0201270 <exit_range+0x102>
            if (free_pd0)
ffffffffc02012f4:	f00c84e3          	beqz	s9,ffffffffc02011fc <exit_range+0x8e>
    if (PPN(pa) >= npage)
ffffffffc02012f8:	000d3783          	ld	a5,0(s10)
ffffffffc02012fc:	e01a                	sd	t1,0(sp)
ffffffffc02012fe:	08fbf663          	bgeu	s7,a5,ffffffffc020138a <exit_range+0x21c>
    return &pages[PPN(pa) - nbase];
ffffffffc0201302:	000eb503          	ld	a0,0(t4)
                free_page(pde2page(pde1));
ffffffffc0201306:	67a2                	ld	a5,8(sp)
ffffffffc0201308:	4585                	li	a1,1
ffffffffc020130a:	953e                	add	a0,a0,a5
ffffffffc020130c:	aabff0ef          	jal	ra,ffffffffc0200db6 <free_pages>
                pgdir[PDX1(d1start)] = 0;
ffffffffc0201310:	00093023          	sd	zero,0(s2)
ffffffffc0201314:	6302                	ld	t1,0(sp)
ffffffffc0201316:	000a3717          	auipc	a4,0xa3
ffffffffc020131a:	75270713          	addi	a4,a4,1874 # ffffffffc02a4a68 <va_pa_offset>
ffffffffc020131e:	c0000e37          	lui	t3,0xc0000
ffffffffc0201322:	000a3e97          	auipc	t4,0xa3
ffffffffc0201326:	756e8e93          	addi	t4,t4,1878 # ffffffffc02a4a78 <pages>
    } while (d1start != 0 && d1start < end);
ffffffffc020132a:	ec099be3          	bnez	s3,ffffffffc0201200 <exit_range+0x92>
}
ffffffffc020132e:	70e6                	ld	ra,120(sp)
ffffffffc0201330:	7446                	ld	s0,112(sp)
ffffffffc0201332:	74a6                	ld	s1,104(sp)
ffffffffc0201334:	7906                	ld	s2,96(sp)
ffffffffc0201336:	69e6                	ld	s3,88(sp)
ffffffffc0201338:	6a46                	ld	s4,80(sp)
ffffffffc020133a:	6aa6                	ld	s5,72(sp)
ffffffffc020133c:	6b06                	ld	s6,64(sp)
ffffffffc020133e:	7be2                	ld	s7,56(sp)
ffffffffc0201340:	7c42                	ld	s8,48(sp)
ffffffffc0201342:	7ca2                	ld	s9,40(sp)
ffffffffc0201344:	7d02                	ld	s10,32(sp)
ffffffffc0201346:	6de2                	ld	s11,24(sp)
ffffffffc0201348:	6109                	addi	sp,sp,128
ffffffffc020134a:	8082                	ret
            if (free_pd0)
ffffffffc020134c:	ea0c8ae3          	beqz	s9,ffffffffc0201200 <exit_range+0x92>
ffffffffc0201350:	b765                	j	ffffffffc02012f8 <exit_range+0x18a>
    assert(start % PGSIZE == 0 && end % PGSIZE == 0);
ffffffffc0201352:	00004697          	auipc	a3,0x4
ffffffffc0201356:	53e68693          	addi	a3,a3,1342 # ffffffffc0205890 <commands+0x5c8>
ffffffffc020135a:	00004617          	auipc	a2,0x4
ffffffffc020135e:	56660613          	addi	a2,a2,1382 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201362:	14400593          	li	a1,324
ffffffffc0201366:	00004517          	auipc	a0,0x4
ffffffffc020136a:	51a50513          	addi	a0,a0,1306 # ffffffffc0205880 <commands+0x5b8>
ffffffffc020136e:	e71fe0ef          	jal	ra,ffffffffc02001de <__panic>
    return KADDR(page2pa(page));
ffffffffc0201372:	00004617          	auipc	a2,0x4
ffffffffc0201376:	4e660613          	addi	a2,a2,1254 # ffffffffc0205858 <commands+0x590>
ffffffffc020137a:	07100593          	li	a1,113
ffffffffc020137e:	00004517          	auipc	a0,0x4
ffffffffc0201382:	4ca50513          	addi	a0,a0,1226 # ffffffffc0205848 <commands+0x580>
ffffffffc0201386:	e59fe0ef          	jal	ra,ffffffffc02001de <__panic>
        panic("pa2page called with invalid pa");
ffffffffc020138a:	00004617          	auipc	a2,0x4
ffffffffc020138e:	49e60613          	addi	a2,a2,1182 # ffffffffc0205828 <commands+0x560>
ffffffffc0201392:	06900593          	li	a1,105
ffffffffc0201396:	00004517          	auipc	a0,0x4
ffffffffc020139a:	4b250513          	addi	a0,a0,1202 # ffffffffc0205848 <commands+0x580>
ffffffffc020139e:	e41fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(USER_ACCESS(start, end));
ffffffffc02013a2:	00004697          	auipc	a3,0x4
ffffffffc02013a6:	53668693          	addi	a3,a3,1334 # ffffffffc02058d8 <commands+0x610>
ffffffffc02013aa:	00004617          	auipc	a2,0x4
ffffffffc02013ae:	51660613          	addi	a2,a2,1302 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02013b2:	14500593          	li	a1,325
ffffffffc02013b6:	00004517          	auipc	a0,0x4
ffffffffc02013ba:	4ca50513          	addi	a0,a0,1226 # ffffffffc0205880 <commands+0x5b8>
ffffffffc02013be:	e21fe0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc02013c2 <page_insert>:
{
ffffffffc02013c2:	1101                	addi	sp,sp,-32
ffffffffc02013c4:	e04a                	sd	s2,0(sp)
ffffffffc02013c6:	8932                	mv	s2,a2
ffffffffc02013c8:	e426                	sd	s1,8(sp)
    pte_t *ptep = get_pte(pgdir, la, 1);
ffffffffc02013ca:	4605                	li	a2,1
{
ffffffffc02013cc:	84ae                	mv	s1,a1
    pte_t *ptep = get_pte(pgdir, la, 1);
ffffffffc02013ce:	85ca                	mv	a1,s2
{
ffffffffc02013d0:	e822                	sd	s0,16(sp)
ffffffffc02013d2:	ec06                	sd	ra,24(sp)
ffffffffc02013d4:	8436                	mv	s0,a3
    pte_t *ptep = get_pte(pgdir, la, 1);
ffffffffc02013d6:	a5dff0ef          	jal	ra,ffffffffc0200e32 <get_pte>
    if (ptep == NULL)
ffffffffc02013da:	c959                	beqz	a0,ffffffffc0201470 <page_insert+0xae>
    if (*ptep & PTE_V)
ffffffffc02013dc:	611c                	ld	a5,0(a0)
ffffffffc02013de:	85aa                	mv	a1,a0
ffffffffc02013e0:	0017f713          	andi	a4,a5,1
ffffffffc02013e4:	eb29                	bnez	a4,ffffffffc0201436 <page_insert+0x74>
ffffffffc02013e6:	000a3797          	auipc	a5,0xa3
ffffffffc02013ea:	6927b783          	ld	a5,1682(a5) # ffffffffc02a4a78 <pages>
    struct Page *old_page = NULL;
ffffffffc02013ee:	4501                	li	a0,0
    if (old_page != page)
ffffffffc02013f0:	00950563          	beq	a0,s1,ffffffffc02013fa <page_insert+0x38>
    page->ref += 1;
ffffffffc02013f4:	4098                	lw	a4,0(s1)
ffffffffc02013f6:	2705                	addiw	a4,a4,1
ffffffffc02013f8:	c098                	sw	a4,0(s1)
    return page - pages + nbase;
ffffffffc02013fa:	40f487b3          	sub	a5,s1,a5
ffffffffc02013fe:	000806b7          	lui	a3,0x80
ffffffffc0201402:	8799                	srai	a5,a5,0x6
ffffffffc0201404:	97b6                	add	a5,a5,a3
    return (ppn << PTE_PPN_SHIFT) | PTE_V | type;
ffffffffc0201406:	07aa                	slli	a5,a5,0xa
ffffffffc0201408:	0087e6b3          	or	a3,a5,s0
ffffffffc020140c:	0016e693          	ori	a3,a3,1
    *ptep = pte_create(page2ppn(page), perm);
ffffffffc0201410:	e194                	sd	a3,0(a1)
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc0201412:	12090073          	sfence.vma	s2
    if (old_page != NULL && old_page != page && page_ref_dec(old_page) == 0)
ffffffffc0201416:	c901                	beqz	a0,ffffffffc0201426 <page_insert+0x64>
ffffffffc0201418:	00950763          	beq	a0,s1,ffffffffc0201426 <page_insert+0x64>
    page->ref -= 1;
ffffffffc020141c:	411c                	lw	a5,0(a0)
ffffffffc020141e:	fff7841b          	addiw	s0,a5,-1
ffffffffc0201422:	c100                	sw	s0,0(a0)
ffffffffc0201424:	cc05                	beqz	s0,ffffffffc020145c <page_insert+0x9a>
    return 0;
ffffffffc0201426:	4401                	li	s0,0
}
ffffffffc0201428:	60e2                	ld	ra,24(sp)
ffffffffc020142a:	8522                	mv	a0,s0
ffffffffc020142c:	6442                	ld	s0,16(sp)
ffffffffc020142e:	64a2                	ld	s1,8(sp)
ffffffffc0201430:	6902                	ld	s2,0(sp)
ffffffffc0201432:	6105                	addi	sp,sp,32
ffffffffc0201434:	8082                	ret
    return pa2page(PTE_ADDR(pte));
ffffffffc0201436:	078a                	slli	a5,a5,0x2
ffffffffc0201438:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc020143a:	000a3717          	auipc	a4,0xa3
ffffffffc020143e:	5e673703          	ld	a4,1510(a4) # ffffffffc02a4a20 <npage>
ffffffffc0201442:	02e7f963          	bgeu	a5,a4,ffffffffc0201474 <page_insert+0xb2>
    return &pages[PPN(pa) - nbase];
ffffffffc0201446:	fff80737          	lui	a4,0xfff80
ffffffffc020144a:	973e                	add	a4,a4,a5
ffffffffc020144c:	071a                	slli	a4,a4,0x6
ffffffffc020144e:	000a3797          	auipc	a5,0xa3
ffffffffc0201452:	62a7b783          	ld	a5,1578(a5) # ffffffffc02a4a78 <pages>
ffffffffc0201456:	00e78533          	add	a0,a5,a4
ffffffffc020145a:	bf59                	j	ffffffffc02013f0 <page_insert+0x2e>
        free_page(old_page);
ffffffffc020145c:	4585                	li	a1,1
ffffffffc020145e:	959ff0ef          	jal	ra,ffffffffc0200db6 <free_pages>
}
ffffffffc0201462:	60e2                	ld	ra,24(sp)
ffffffffc0201464:	8522                	mv	a0,s0
ffffffffc0201466:	6442                	ld	s0,16(sp)
ffffffffc0201468:	64a2                	ld	s1,8(sp)
ffffffffc020146a:	6902                	ld	s2,0(sp)
ffffffffc020146c:	6105                	addi	sp,sp,32
ffffffffc020146e:	8082                	ret
        return -E_NO_MEM;
ffffffffc0201470:	5471                	li	s0,-4
ffffffffc0201472:	bf5d                	j	ffffffffc0201428 <page_insert+0x66>
ffffffffc0201474:	8e7ff0ef          	jal	ra,ffffffffc0200d5a <pa2page.part.0>

ffffffffc0201478 <copy_range>:
int copy_range(pde_t *to, pde_t *from, uintptr_t start, uintptr_t end, bool share) {
ffffffffc0201478:	7119                	addi	sp,sp,-128
ffffffffc020147a:	fc86                	sd	ra,120(sp)
ffffffffc020147c:	f8a2                	sd	s0,112(sp)
ffffffffc020147e:	f4a6                	sd	s1,104(sp)
ffffffffc0201480:	f0ca                	sd	s2,96(sp)
ffffffffc0201482:	ecce                	sd	s3,88(sp)
ffffffffc0201484:	e8d2                	sd	s4,80(sp)
ffffffffc0201486:	e4d6                	sd	s5,72(sp)
ffffffffc0201488:	e0da                	sd	s6,64(sp)
ffffffffc020148a:	fc5e                	sd	s7,56(sp)
ffffffffc020148c:	f862                	sd	s8,48(sp)
ffffffffc020148e:	f466                	sd	s9,40(sp)
ffffffffc0201490:	f06a                	sd	s10,32(sp)
ffffffffc0201492:	ec6e                	sd	s11,24(sp)
    for (uintptr_t va = start; va < end; va += PGSIZE) {
ffffffffc0201494:	0ad67263          	bgeu	a2,a3,ffffffffc0201538 <copy_range+0xc0>
    return KADDR(page2pa(page));
ffffffffc0201498:	5b7d                	li	s6,-1
ffffffffc020149a:	84b2                	mv	s1,a2
ffffffffc020149c:	8936                	mv	s2,a3
ffffffffc020149e:	8aaa                	mv	s5,a0
ffffffffc02014a0:	89ae                	mv	s3,a1
ffffffffc02014a2:	8a3a                	mv	s4,a4
    return page - pages + nbase;
ffffffffc02014a4:	000a3d17          	auipc	s10,0xa3
ffffffffc02014a8:	5d4d0d13          	addi	s10,s10,1492 # ffffffffc02a4a78 <pages>
ffffffffc02014ac:	00080bb7          	lui	s7,0x80
    return KADDR(page2pa(page));
ffffffffc02014b0:	000a3c97          	auipc	s9,0xa3
ffffffffc02014b4:	570c8c93          	addi	s9,s9,1392 # ffffffffc02a4a20 <npage>
ffffffffc02014b8:	00cb5b13          	srli	s6,s6,0xc
ffffffffc02014bc:	000a3c17          	auipc	s8,0xa3
ffffffffc02014c0:	5acc0c13          	addi	s8,s8,1452 # ffffffffc02a4a68 <va_pa_offset>
        struct Page *src = get_page(from, va, &pte);
ffffffffc02014c4:	0030                	addi	a2,sp,8
ffffffffc02014c6:	85a6                	mv	a1,s1
ffffffffc02014c8:	854e                	mv	a0,s3
ffffffffc02014ca:	b3bff0ef          	jal	ra,ffffffffc0201004 <get_page>
ffffffffc02014ce:	842a                	mv	s0,a0
        if (src == NULL) continue;
ffffffffc02014d0:	c125                	beqz	a0,ffffffffc0201530 <copy_range+0xb8>
        if (!share) {
ffffffffc02014d2:	040a1563          	bnez	s4,ffffffffc020151c <copy_range+0xa4>
            dst = alloc_page();
ffffffffc02014d6:	4505                	li	a0,1
ffffffffc02014d8:	89fff0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc02014dc:	8daa                	mv	s11,a0
            if (dst == NULL) return -E_NO_MEM;
ffffffffc02014de:	c549                	beqz	a0,ffffffffc0201568 <copy_range+0xf0>
    return page - pages + nbase;
ffffffffc02014e0:	000d3783          	ld	a5,0(s10)
    return KADDR(page2pa(page));
ffffffffc02014e4:	000cb703          	ld	a4,0(s9)
    return page - pages + nbase;
ffffffffc02014e8:	40f506b3          	sub	a3,a0,a5
ffffffffc02014ec:	8699                	srai	a3,a3,0x6
ffffffffc02014ee:	96de                	add	a3,a3,s7
    return KADDR(page2pa(page));
ffffffffc02014f0:	0166f633          	and	a2,a3,s6
    return page2ppn(page) << PGSHIFT;
ffffffffc02014f4:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02014f6:	06e67c63          	bgeu	a2,a4,ffffffffc020156e <copy_range+0xf6>
    return page - pages + nbase;
ffffffffc02014fa:	8c1d                	sub	s0,s0,a5
    return KADDR(page2pa(page));
ffffffffc02014fc:	000c3583          	ld	a1,0(s8)
    return page - pages + nbase;
ffffffffc0201500:	8419                	srai	s0,s0,0x6
ffffffffc0201502:	945e                	add	s0,s0,s7
    return KADDR(page2pa(page));
ffffffffc0201504:	016477b3          	and	a5,s0,s6
ffffffffc0201508:	00b68533          	add	a0,a3,a1
    return page2ppn(page) << PGSHIFT;
ffffffffc020150c:	0432                	slli	s0,s0,0xc
    return KADDR(page2pa(page));
ffffffffc020150e:	04e7ff63          	bgeu	a5,a4,ffffffffc020156c <copy_range+0xf4>
            memcpy(page2kva(dst), page2kva(src), PGSIZE);
ffffffffc0201512:	95a2                	add	a1,a1,s0
ffffffffc0201514:	6605                	lui	a2,0x1
ffffffffc0201516:	6ee030ef          	jal	ra,ffffffffc0204c04 <memcpy>
ffffffffc020151a:	846e                	mv	s0,s11
        int ret = page_insert(to, dst, va, *pte & (PTE_U | PTE_R | PTE_W | PTE_X));
ffffffffc020151c:	67a2                	ld	a5,8(sp)
ffffffffc020151e:	8626                	mv	a2,s1
ffffffffc0201520:	85a2                	mv	a1,s0
ffffffffc0201522:	6394                	ld	a3,0(a5)
ffffffffc0201524:	8556                	mv	a0,s5
ffffffffc0201526:	8af9                	andi	a3,a3,30
ffffffffc0201528:	e9bff0ef          	jal	ra,ffffffffc02013c2 <page_insert>
ffffffffc020152c:	8daa                	mv	s11,a0
        if (ret != 0) {
ffffffffc020152e:	e515                	bnez	a0,ffffffffc020155a <copy_range+0xe2>
    for (uintptr_t va = start; va < end; va += PGSIZE) {
ffffffffc0201530:	6785                	lui	a5,0x1
ffffffffc0201532:	94be                	add	s1,s1,a5
ffffffffc0201534:	f924e8e3          	bltu	s1,s2,ffffffffc02014c4 <copy_range+0x4c>
    return 0;
ffffffffc0201538:	4d81                	li	s11,0
}
ffffffffc020153a:	70e6                	ld	ra,120(sp)
ffffffffc020153c:	7446                	ld	s0,112(sp)
ffffffffc020153e:	74a6                	ld	s1,104(sp)
ffffffffc0201540:	7906                	ld	s2,96(sp)
ffffffffc0201542:	69e6                	ld	s3,88(sp)
ffffffffc0201544:	6a46                	ld	s4,80(sp)
ffffffffc0201546:	6aa6                	ld	s5,72(sp)
ffffffffc0201548:	6b06                	ld	s6,64(sp)
ffffffffc020154a:	7be2                	ld	s7,56(sp)
ffffffffc020154c:	7c42                	ld	s8,48(sp)
ffffffffc020154e:	7ca2                	ld	s9,40(sp)
ffffffffc0201550:	7d02                	ld	s10,32(sp)
ffffffffc0201552:	856e                	mv	a0,s11
ffffffffc0201554:	6de2                	ld	s11,24(sp)
ffffffffc0201556:	6109                	addi	sp,sp,128
ffffffffc0201558:	8082                	ret
            if (!share) free_page(dst);
ffffffffc020155a:	fe0a10e3          	bnez	s4,ffffffffc020153a <copy_range+0xc2>
ffffffffc020155e:	4585                	li	a1,1
ffffffffc0201560:	8522                	mv	a0,s0
ffffffffc0201562:	855ff0ef          	jal	ra,ffffffffc0200db6 <free_pages>
ffffffffc0201566:	bfd1                	j	ffffffffc020153a <copy_range+0xc2>
            if (dst == NULL) return -E_NO_MEM;
ffffffffc0201568:	5df1                	li	s11,-4
ffffffffc020156a:	bfc1                	j	ffffffffc020153a <copy_range+0xc2>
ffffffffc020156c:	86a2                	mv	a3,s0
ffffffffc020156e:	00004617          	auipc	a2,0x4
ffffffffc0201572:	2ea60613          	addi	a2,a2,746 # ffffffffc0205858 <commands+0x590>
ffffffffc0201576:	07100593          	li	a1,113
ffffffffc020157a:	00004517          	auipc	a0,0x4
ffffffffc020157e:	2ce50513          	addi	a0,a0,718 # ffffffffc0205848 <commands+0x580>
ffffffffc0201582:	c5dfe0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0201586 <page_remove>:
{
ffffffffc0201586:	1141                	addi	sp,sp,-16
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc0201588:	4601                	li	a2,0
{
ffffffffc020158a:	e022                	sd	s0,0(sp)
ffffffffc020158c:	e406                	sd	ra,8(sp)
ffffffffc020158e:	842e                	mv	s0,a1
    pte_t *ptep = get_pte(pgdir, la, 0);
ffffffffc0201590:	8a3ff0ef          	jal	ra,ffffffffc0200e32 <get_pte>
    if (ptep == NULL || !(*ptep & PTE_V))
ffffffffc0201594:	c509                	beqz	a0,ffffffffc020159e <page_remove+0x18>
ffffffffc0201596:	611c                	ld	a5,0(a0)
ffffffffc0201598:	0017f713          	andi	a4,a5,1
ffffffffc020159c:	e709                	bnez	a4,ffffffffc02015a6 <page_remove+0x20>
}
ffffffffc020159e:	60a2                	ld	ra,8(sp)
ffffffffc02015a0:	6402                	ld	s0,0(sp)
ffffffffc02015a2:	0141                	addi	sp,sp,16
ffffffffc02015a4:	8082                	ret
    return pa2page(PTE_ADDR(pte));
ffffffffc02015a6:	078a                	slli	a5,a5,0x2
ffffffffc02015a8:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc02015aa:	000a3717          	auipc	a4,0xa3
ffffffffc02015ae:	47673703          	ld	a4,1142(a4) # ffffffffc02a4a20 <npage>
ffffffffc02015b2:	02e7fb63          	bgeu	a5,a4,ffffffffc02015e8 <page_remove+0x62>
    return &pages[PPN(pa) - nbase];
ffffffffc02015b6:	fff80737          	lui	a4,0xfff80
ffffffffc02015ba:	97ba                	add	a5,a5,a4
ffffffffc02015bc:	079a                	slli	a5,a5,0x6
ffffffffc02015be:	000a3717          	auipc	a4,0xa3
ffffffffc02015c2:	4ba73703          	ld	a4,1210(a4) # ffffffffc02a4a78 <pages>
ffffffffc02015c6:	97ba                	add	a5,a5,a4
    *ptep = 0;
ffffffffc02015c8:	00053023          	sd	zero,0(a0)
    asm volatile("sfence.vma %0" : : "r"(la));
ffffffffc02015cc:	12040073          	sfence.vma	s0
    page->ref -= 1;
ffffffffc02015d0:	4398                	lw	a4,0(a5)
ffffffffc02015d2:	fff7069b          	addiw	a3,a4,-1
ffffffffc02015d6:	c394                	sw	a3,0(a5)
    if (page_ref_dec(page) == 0)
ffffffffc02015d8:	f2f9                	bnez	a3,ffffffffc020159e <page_remove+0x18>
}
ffffffffc02015da:	6402                	ld	s0,0(sp)
ffffffffc02015dc:	60a2                	ld	ra,8(sp)
        free_page(page);
ffffffffc02015de:	4585                	li	a1,1
ffffffffc02015e0:	853e                	mv	a0,a5
}
ffffffffc02015e2:	0141                	addi	sp,sp,16
        free_page(page);
ffffffffc02015e4:	fd2ff06f          	j	ffffffffc0200db6 <free_pages>
ffffffffc02015e8:	f72ff0ef          	jal	ra,ffffffffc0200d5a <pa2page.part.0>

ffffffffc02015ec <pmm_init>:
    pmm_manager = &default_pmm_manager;
ffffffffc02015ec:	00005797          	auipc	a5,0x5
ffffffffc02015f0:	ff478793          	addi	a5,a5,-12 # ffffffffc02065e0 <default_pmm_manager>
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc02015f4:	638c                	ld	a1,0(a5)
{
ffffffffc02015f6:	715d                	addi	sp,sp,-80
ffffffffc02015f8:	e486                	sd	ra,72(sp)
ffffffffc02015fa:	ec56                	sd	s5,24(sp)
ffffffffc02015fc:	e85a                	sd	s6,16(sp)
ffffffffc02015fe:	e0a2                	sd	s0,64(sp)
ffffffffc0201600:	fc26                	sd	s1,56(sp)
ffffffffc0201602:	f84a                	sd	s2,48(sp)
ffffffffc0201604:	f44e                	sd	s3,40(sp)
ffffffffc0201606:	f052                	sd	s4,32(sp)
ffffffffc0201608:	e45e                	sd	s7,8(sp)
ffffffffc020160a:	e062                	sd	s8,0(sp)
    pmm_manager = &default_pmm_manager;
ffffffffc020160c:	000a3a97          	auipc	s5,0xa3
ffffffffc0201610:	454a8a93          	addi	s5,s5,1108 # ffffffffc02a4a60 <pmm_manager>
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc0201614:	00004517          	auipc	a0,0x4
ffffffffc0201618:	2dc50513          	addi	a0,a0,732 # ffffffffc02058f0 <commands+0x628>
    pmm_manager = &default_pmm_manager;
ffffffffc020161c:	00fab023          	sd	a5,0(s5)
    cprintf("memory management: %s\n", pmm_manager->name);
ffffffffc0201620:	ac1fe0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    pmm_manager->init();
ffffffffc0201624:	000ab783          	ld	a5,0(s5)
ffffffffc0201628:	679c                	ld	a5,8(a5)
ffffffffc020162a:	9782                	jalr	a5
    uint64_t mem_base = get_memory_base();
ffffffffc020162c:	a0aff0ef          	jal	ra,ffffffffc0200836 <get_memory_base>
ffffffffc0201630:	8b2a                	mv	s6,a0
    uint64_t mem_size = get_memory_size();
ffffffffc0201632:	a0eff0ef          	jal	ra,ffffffffc0200840 <get_memory_size>
    if (mem_base == 0 || mem_size == 0) {
ffffffffc0201636:	580b0363          	beqz	s6,ffffffffc0201bbc <pmm_init+0x5d0>
ffffffffc020163a:	58050163          	beqz	a0,ffffffffc0201bbc <pmm_init+0x5d0>
    va_pa_offset = PHYSICAL_MEMORY_OFFSET;
ffffffffc020163e:	57f5                	li	a5,-3
ffffffffc0201640:	07fa                	slli	a5,a5,0x1e
ffffffffc0201642:	000a3997          	auipc	s3,0xa3
ffffffffc0201646:	42698993          	addi	s3,s3,1062 # ffffffffc02a4a68 <va_pa_offset>
ffffffffc020164a:	00f9b023          	sd	a5,0(s3)
    uint64_t mem_end = mem_base + mem_size;
ffffffffc020164e:	47c5                	li	a5,17
ffffffffc0201650:	00ab0a33          	add	s4,s6,a0
    if (mem_end > PHYSICAL_MEMORY_END) {
ffffffffc0201654:	07ee                	slli	a5,a5,0x1b
ffffffffc0201656:	4b47ef63          	bltu	a5,s4,ffffffffc0201b14 <pmm_init+0x528>
    if (PPN(mem_end) <= nbase) {
ffffffffc020165a:	00ca5793          	srli	a5,s4,0xc
ffffffffc020165e:	00080437          	lui	s0,0x80
ffffffffc0201662:	6ef47763          	bgeu	s0,a5,ffffffffc0201d50 <pmm_init+0x764>
    pages = (struct Page *)ROUNDUP((uintptr_t)end, PGSIZE);
ffffffffc0201666:	76fd                	lui	a3,0xfffff
    npage = PPN(mem_end);
ffffffffc0201668:	000a3497          	auipc	s1,0xa3
ffffffffc020166c:	3b848493          	addi	s1,s1,952 # ffffffffc02a4a20 <npage>
    pages = (struct Page *)ROUNDUP((uintptr_t)end, PGSIZE);
ffffffffc0201670:	000a4717          	auipc	a4,0xa4
ffffffffc0201674:	43770713          	addi	a4,a4,1079 # ffffffffc02a5aa7 <end+0xfff>
ffffffffc0201678:	8f75                	and	a4,a4,a3
ffffffffc020167a:	00679613          	slli	a2,a5,0x6
ffffffffc020167e:	000a3917          	auipc	s2,0xa3
ffffffffc0201682:	3fa90913          	addi	s2,s2,1018 # ffffffffc02a4a78 <pages>
    npage = PPN(mem_end);
ffffffffc0201686:	e09c                	sd	a5,0(s1)
    size_t nr_pages = npage - nbase;
ffffffffc0201688:	40878433          	sub	s0,a5,s0
ffffffffc020168c:	fe0007b7          	lui	a5,0xfe000
    pages = (struct Page *)ROUNDUP((uintptr_t)end, PGSIZE);
ffffffffc0201690:	00e93023          	sd	a4,0(s2)
    for (size_t i = 0; i < nr_pages; i++) {
ffffffffc0201694:	963e                	add	a2,a2,a5
    size_t nr_pages = npage - nbase;
ffffffffc0201696:	4681                	li	a3,0
 *
 * Note that @nr may be almost arbitrarily large; this function is not
 * restricted to acting on a single-word quantity.
 * */
static inline void set_bit(int nr, volatile void *addr) {
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc0201698:	4585                	li	a1,1
ffffffffc020169a:	a019                	j	ffffffffc02016a0 <pmm_init+0xb4>
ffffffffc020169c:	00093703          	ld	a4,0(s2)
        pages[i].ref = 0;
ffffffffc02016a0:	00d707b3          	add	a5,a4,a3
ffffffffc02016a4:	0007a023          	sw	zero,0(a5) # fffffffffe000000 <end+0x3dd5b558>
        pages[i].flags = 0;
ffffffffc02016a8:	0007b423          	sd	zero,8(a5)
        pages[i].property = 0;
ffffffffc02016ac:	0007a823          	sw	zero,16(a5)
ffffffffc02016b0:	07a1                	addi	a5,a5,8
ffffffffc02016b2:	40b7b02f          	amoor.d	zero,a1,(a5)
    for (size_t i = 0; i < nr_pages; i++) {
ffffffffc02016b6:	04068693          	addi	a3,a3,64 # fffffffffffff040 <end+0x3fd5a598>
ffffffffc02016ba:	fed611e3          	bne	a2,a3,ffffffffc020169c <pmm_init+0xb0>
    cprintf("Physical memory: [0x%016lx, 0x%016lx), npage = 0x%lx\n",
ffffffffc02016be:	6094                	ld	a3,0(s1)
ffffffffc02016c0:	8652                	mv	a2,s4
ffffffffc02016c2:	85da                	mv	a1,s6
ffffffffc02016c4:	00004517          	auipc	a0,0x4
ffffffffc02016c8:	2b450513          	addi	a0,a0,692 # ffffffffc0205978 <commands+0x6b0>
ffffffffc02016cc:	a15fe0ef          	jal	ra,ffffffffc02000e0 <cprintf>
        PADDR(ROUNDUP((uintptr_t)(pages + nr_pages), PGSIZE));
ffffffffc02016d0:	00093503          	ld	a0,0(s2)
ffffffffc02016d4:	00641593          	slli	a1,s0,0x6
ffffffffc02016d8:	6685                	lui	a3,0x1
ffffffffc02016da:	95aa                	add	a1,a1,a0
ffffffffc02016dc:	16fd                	addi	a3,a3,-1
ffffffffc02016de:	95b6                	add	a1,a1,a3
ffffffffc02016e0:	767d                	lui	a2,0xfffff
ffffffffc02016e2:	8df1                	and	a1,a1,a2
ffffffffc02016e4:	c02007b7          	lui	a5,0xc0200
ffffffffc02016e8:	64f5e763          	bltu	a1,a5,ffffffffc0201d36 <pmm_init+0x74a>
ffffffffc02016ec:	0009b683          	ld	a3,0(s3)
    uintptr_t free_end_pa = ROUNDDOWN(mem_end, PGSIZE);
ffffffffc02016f0:	00ca7a33          	and	s4,s4,a2
        PADDR(ROUNDUP((uintptr_t)(pages + nr_pages), PGSIZE));
ffffffffc02016f4:	40d587b3          	sub	a5,a1,a3
    if (free_start_pa >= free_end_pa) {
ffffffffc02016f8:	4347f063          	bgeu	a5,s4,ffffffffc0201b18 <pmm_init+0x52c>
    if (PPN(pa) >= npage)
ffffffffc02016fc:	6098                	ld	a4,0(s1)
ffffffffc02016fe:	83b1                	srli	a5,a5,0xc
ffffffffc0201700:	48e7f063          	bgeu	a5,a4,ffffffffc0201b80 <pmm_init+0x594>
    pmm_manager->init_memmap(base, n);
ffffffffc0201704:	000ab703          	ld	a4,0(s5)
    init_memmap(pa2page(free_start_pa), (free_end_pa - free_start_pa) / PGSIZE);
ffffffffc0201708:	9a36                	add	s4,s4,a3
    return &pages[PPN(pa) - nbase];
ffffffffc020170a:	fff806b7          	lui	a3,0xfff80
ffffffffc020170e:	97b6                	add	a5,a5,a3
    pmm_manager->init_memmap(base, n);
ffffffffc0201710:	6b18                	ld	a4,16(a4)
    init_memmap(pa2page(free_start_pa), (free_end_pa - free_start_pa) / PGSIZE);
ffffffffc0201712:	40ba05b3          	sub	a1,s4,a1
ffffffffc0201716:	079a                	slli	a5,a5,0x6
    pmm_manager->init_memmap(base, n);
ffffffffc0201718:	81b1                	srli	a1,a1,0xc
ffffffffc020171a:	953e                	add	a0,a0,a5
ffffffffc020171c:	9702                	jalr	a4
    return page;
}

static void check_alloc_page(void)
{
    pmm_manager->check();
ffffffffc020171e:	000ab783          	ld	a5,0(s5)
    boot_pgdir_va = (pte_t *)boot_page_table_sv39;
ffffffffc0201722:	000a3417          	auipc	s0,0xa3
ffffffffc0201726:	2f640413          	addi	s0,s0,758 # ffffffffc02a4a18 <boot_pgdir_va>
    pmm_manager->check();
ffffffffc020172a:	7b9c                	ld	a5,48(a5)
ffffffffc020172c:	9782                	jalr	a5
    cprintf("check_alloc_page() succeeded!\n");
ffffffffc020172e:	00004517          	auipc	a0,0x4
ffffffffc0201732:	2da50513          	addi	a0,a0,730 # ffffffffc0205a08 <commands+0x740>
ffffffffc0201736:	9abfe0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    boot_pgdir_va = (pte_t *)boot_page_table_sv39;
ffffffffc020173a:	00008697          	auipc	a3,0x8
ffffffffc020173e:	8c668693          	addi	a3,a3,-1850 # ffffffffc0209000 <boot_page_table_sv39>
ffffffffc0201742:	e014                	sd	a3,0(s0)
    boot_pgdir_pa = PADDR(boot_pgdir_va);
ffffffffc0201744:	c02007b7          	lui	a5,0xc0200
ffffffffc0201748:	5cf6eb63          	bltu	a3,a5,ffffffffc0201d1e <pmm_init+0x732>
ffffffffc020174c:	0009b783          	ld	a5,0(s3)
ffffffffc0201750:	8e9d                	sub	a3,a3,a5
ffffffffc0201752:	000a3797          	auipc	a5,0xa3
ffffffffc0201756:	30d7bf23          	sd	a3,798(a5) # ffffffffc02a4a70 <boot_pgdir_pa>
    // assert(npage <= KMEMSIZE / PGSIZE);
    // The memory starts at 2GB in RISC-V
    // so npage is always larger than KMEMSIZE / PGSIZE
    size_t nr_free_store;

    nr_free_store = nr_free_pages();
ffffffffc020175a:	e9cff0ef          	jal	ra,ffffffffc0200df6 <nr_free_pages>

    assert(npage <= KERNTOP / PGSIZE);
ffffffffc020175e:	6098                	ld	a4,0(s1)
ffffffffc0201760:	c80007b7          	lui	a5,0xc8000
ffffffffc0201764:	83b1                	srli	a5,a5,0xc
    nr_free_store = nr_free_pages();
ffffffffc0201766:	8a2a                	mv	s4,a0
    assert(npage <= KERNTOP / PGSIZE);
ffffffffc0201768:	58e7eb63          	bltu	a5,a4,ffffffffc0201cfe <pmm_init+0x712>
    assert(boot_pgdir_va != NULL && (uint32_t)PGOFF(boot_pgdir_va) == 0);
ffffffffc020176c:	6008                	ld	a0,0(s0)
ffffffffc020176e:	42050763          	beqz	a0,ffffffffc0201b9c <pmm_init+0x5b0>
ffffffffc0201772:	03451793          	slli	a5,a0,0x34
ffffffffc0201776:	42079363          	bnez	a5,ffffffffc0201b9c <pmm_init+0x5b0>
    assert(get_page(boot_pgdir_va, 0x0, NULL) == NULL);
ffffffffc020177a:	4601                	li	a2,0
ffffffffc020177c:	4581                	li	a1,0
ffffffffc020177e:	887ff0ef          	jal	ra,ffffffffc0201004 <get_page>
ffffffffc0201782:	76051463          	bnez	a0,ffffffffc0201eea <pmm_init+0x8fe>

    struct Page *p1, *p2;
    p1 = alloc_page();
ffffffffc0201786:	4505                	li	a0,1
ffffffffc0201788:	deeff0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc020178c:	8aaa                	mv	s5,a0
    assert(page_insert(boot_pgdir_va, p1, 0x0, 0) == 0);
ffffffffc020178e:	6008                	ld	a0,0(s0)
ffffffffc0201790:	4681                	li	a3,0
ffffffffc0201792:	4601                	li	a2,0
ffffffffc0201794:	85d6                	mv	a1,s5
ffffffffc0201796:	c2dff0ef          	jal	ra,ffffffffc02013c2 <page_insert>
ffffffffc020179a:	48051b63          	bnez	a0,ffffffffc0201c30 <pmm_init+0x644>

    pte_t *ptep;
    assert((ptep = get_pte(boot_pgdir_va, 0x0, 0)) != NULL);
ffffffffc020179e:	6008                	ld	a0,0(s0)
ffffffffc02017a0:	4601                	li	a2,0
ffffffffc02017a2:	4581                	li	a1,0
ffffffffc02017a4:	e8eff0ef          	jal	ra,ffffffffc0200e32 <get_pte>
ffffffffc02017a8:	46050463          	beqz	a0,ffffffffc0201c10 <pmm_init+0x624>
    assert(pte2page(*ptep) == p1);
ffffffffc02017ac:	611c                	ld	a5,0(a0)
    if (!(pte & PTE_V))
ffffffffc02017ae:	0017f713          	andi	a4,a5,1
ffffffffc02017b2:	3c070963          	beqz	a4,ffffffffc0201b84 <pmm_init+0x598>
    if (PPN(pa) >= npage)
ffffffffc02017b6:	6090                	ld	a2,0(s1)
    return pa2page(PTE_ADDR(pte));
ffffffffc02017b8:	078a                	slli	a5,a5,0x2
ffffffffc02017ba:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc02017bc:	3cc7f263          	bgeu	a5,a2,ffffffffc0201b80 <pmm_init+0x594>
    return &pages[PPN(pa) - nbase];
ffffffffc02017c0:	00093703          	ld	a4,0(s2)
ffffffffc02017c4:	fff806b7          	lui	a3,0xfff80
ffffffffc02017c8:	97b6                	add	a5,a5,a3
ffffffffc02017ca:	079a                	slli	a5,a5,0x6
ffffffffc02017cc:	97ba                	add	a5,a5,a4
ffffffffc02017ce:	7efa9e63          	bne	s5,a5,ffffffffc0201fca <pmm_init+0x9de>
    assert(page_ref(p1) == 1);
ffffffffc02017d2:	000aab83          	lw	s7,0(s5)
ffffffffc02017d6:	4785                	li	a5,1
ffffffffc02017d8:	4cfb9663          	bne	s7,a5,ffffffffc0201ca4 <pmm_init+0x6b8>

    ptep = (pte_t *)KADDR(PDE_ADDR(boot_pgdir_va[0]));
ffffffffc02017dc:	6008                	ld	a0,0(s0)
ffffffffc02017de:	76fd                	lui	a3,0xfffff
ffffffffc02017e0:	611c                	ld	a5,0(a0)
ffffffffc02017e2:	078a                	slli	a5,a5,0x2
ffffffffc02017e4:	8ff5                	and	a5,a5,a3
ffffffffc02017e6:	00c7d713          	srli	a4,a5,0xc
ffffffffc02017ea:	4ac77063          	bgeu	a4,a2,ffffffffc0201c8a <pmm_init+0x69e>
ffffffffc02017ee:	0009bc03          	ld	s8,0(s3)
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc02017f2:	97e2                	add	a5,a5,s8
ffffffffc02017f4:	0007bb03          	ld	s6,0(a5) # ffffffffc8000000 <end+0x7d5b558>
ffffffffc02017f8:	0b0a                	slli	s6,s6,0x2
ffffffffc02017fa:	00db7b33          	and	s6,s6,a3
ffffffffc02017fe:	00cb5793          	srli	a5,s6,0xc
ffffffffc0201802:	46c7f763          	bgeu	a5,a2,ffffffffc0201c70 <pmm_init+0x684>
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc0201806:	4601                	li	a2,0
ffffffffc0201808:	6585                	lui	a1,0x1
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc020180a:	9b62                	add	s6,s6,s8
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc020180c:	e26ff0ef          	jal	ra,ffffffffc0200e32 <get_pte>
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc0201810:	0b21                	addi	s6,s6,8
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc0201812:	43651f63          	bne	a0,s6,ffffffffc0201c50 <pmm_init+0x664>

    p2 = alloc_page();
ffffffffc0201816:	4505                	li	a0,1
ffffffffc0201818:	d5eff0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc020181c:	8b2a                	mv	s6,a0
    assert(page_insert(boot_pgdir_va, p2, PGSIZE, PTE_U | PTE_W) == 0);
ffffffffc020181e:	6008                	ld	a0,0(s0)
ffffffffc0201820:	46d1                	li	a3,20
ffffffffc0201822:	6605                	lui	a2,0x1
ffffffffc0201824:	85da                	mv	a1,s6
ffffffffc0201826:	b9dff0ef          	jal	ra,ffffffffc02013c2 <page_insert>
ffffffffc020182a:	66051063          	bnez	a0,ffffffffc0201e8a <pmm_init+0x89e>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc020182e:	6008                	ld	a0,0(s0)
ffffffffc0201830:	4601                	li	a2,0
ffffffffc0201832:	6585                	lui	a1,0x1
ffffffffc0201834:	dfeff0ef          	jal	ra,ffffffffc0200e32 <get_pte>
ffffffffc0201838:	62050963          	beqz	a0,ffffffffc0201e6a <pmm_init+0x87e>
    assert(*ptep & PTE_U);
ffffffffc020183c:	611c                	ld	a5,0(a0)
ffffffffc020183e:	0107f713          	andi	a4,a5,16
ffffffffc0201842:	60070463          	beqz	a4,ffffffffc0201e4a <pmm_init+0x85e>
    assert(*ptep & PTE_W);
ffffffffc0201846:	8b91                	andi	a5,a5,4
ffffffffc0201848:	5e078163          	beqz	a5,ffffffffc0201e2a <pmm_init+0x83e>
    assert(boot_pgdir_va[0] & PTE_U);
ffffffffc020184c:	6008                	ld	a0,0(s0)
ffffffffc020184e:	611c                	ld	a5,0(a0)
ffffffffc0201850:	8bc1                	andi	a5,a5,16
ffffffffc0201852:	5a078c63          	beqz	a5,ffffffffc0201e0a <pmm_init+0x81e>
    assert(page_ref(p2) == 1);
ffffffffc0201856:	000b2783          	lw	a5,0(s6) # 200000 <_binary_obj___user_exit_out_size+0x1f53c8>
ffffffffc020185a:	59779863          	bne	a5,s7,ffffffffc0201dea <pmm_init+0x7fe>

    assert(page_insert(boot_pgdir_va, p1, PGSIZE, 0) == 0);
ffffffffc020185e:	4681                	li	a3,0
ffffffffc0201860:	6605                	lui	a2,0x1
ffffffffc0201862:	85d6                	mv	a1,s5
ffffffffc0201864:	b5fff0ef          	jal	ra,ffffffffc02013c2 <page_insert>
ffffffffc0201868:	56051163          	bnez	a0,ffffffffc0201dca <pmm_init+0x7de>
    assert(page_ref(p1) == 2);
ffffffffc020186c:	000aa703          	lw	a4,0(s5)
ffffffffc0201870:	4789                	li	a5,2
ffffffffc0201872:	52f71c63          	bne	a4,a5,ffffffffc0201daa <pmm_init+0x7be>
    assert(page_ref(p2) == 0);
ffffffffc0201876:	000b2783          	lw	a5,0(s6)
ffffffffc020187a:	000798e3          	bnez	a5,ffffffffc020208a <pmm_init+0xa9e>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc020187e:	6008                	ld	a0,0(s0)
ffffffffc0201880:	4601                	li	a2,0
ffffffffc0201882:	6585                	lui	a1,0x1
ffffffffc0201884:	daeff0ef          	jal	ra,ffffffffc0200e32 <get_pte>
ffffffffc0201888:	7e050163          	beqz	a0,ffffffffc020206a <pmm_init+0xa7e>
    assert(pte2page(*ptep) == p1);
ffffffffc020188c:	6118                	ld	a4,0(a0)
    if (!(pte & PTE_V))
ffffffffc020188e:	00177793          	andi	a5,a4,1
ffffffffc0201892:	2e078963          	beqz	a5,ffffffffc0201b84 <pmm_init+0x598>
    if (PPN(pa) >= npage)
ffffffffc0201896:	6094                	ld	a3,0(s1)
    return pa2page(PTE_ADDR(pte));
ffffffffc0201898:	00271793          	slli	a5,a4,0x2
ffffffffc020189c:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc020189e:	2ed7f163          	bgeu	a5,a3,ffffffffc0201b80 <pmm_init+0x594>
    return &pages[PPN(pa) - nbase];
ffffffffc02018a2:	00093683          	ld	a3,0(s2)
ffffffffc02018a6:	fff80637          	lui	a2,0xfff80
ffffffffc02018aa:	97b2                	add	a5,a5,a2
ffffffffc02018ac:	079a                	slli	a5,a5,0x6
ffffffffc02018ae:	97b6                	add	a5,a5,a3
ffffffffc02018b0:	78fa9d63          	bne	s5,a5,ffffffffc020204a <pmm_init+0xa5e>
    assert((*ptep & PTE_U) == 0);
ffffffffc02018b4:	8b41                	andi	a4,a4,16
ffffffffc02018b6:	76071a63          	bnez	a4,ffffffffc020202a <pmm_init+0xa3e>

    page_remove(boot_pgdir_va, 0x0);
ffffffffc02018ba:	6008                	ld	a0,0(s0)
ffffffffc02018bc:	4581                	li	a1,0
ffffffffc02018be:	cc9ff0ef          	jal	ra,ffffffffc0201586 <page_remove>
    assert(page_ref(p1) == 1);
ffffffffc02018c2:	000aa703          	lw	a4,0(s5)
ffffffffc02018c6:	4785                	li	a5,1
ffffffffc02018c8:	74f71163          	bne	a4,a5,ffffffffc020200a <pmm_init+0xa1e>
    assert(page_ref(p2) == 0);
ffffffffc02018cc:	000b2783          	lw	a5,0(s6)
ffffffffc02018d0:	70079d63          	bnez	a5,ffffffffc0201fea <pmm_init+0x9fe>

    page_remove(boot_pgdir_va, PGSIZE);
ffffffffc02018d4:	6008                	ld	a0,0(s0)
ffffffffc02018d6:	6585                	lui	a1,0x1
ffffffffc02018d8:	cafff0ef          	jal	ra,ffffffffc0201586 <page_remove>
    assert(page_ref(p1) == 0);
ffffffffc02018dc:	000aa783          	lw	a5,0(s5)
ffffffffc02018e0:	5e079563          	bnez	a5,ffffffffc0201eca <pmm_init+0x8de>
    assert(page_ref(p2) == 0);
ffffffffc02018e4:	000b2783          	lw	a5,0(s6)
ffffffffc02018e8:	5c079163          	bnez	a5,ffffffffc0201eaa <pmm_init+0x8be>

    assert(page_ref(pde2page(boot_pgdir_va[0])) == 1);
ffffffffc02018ec:	00043b03          	ld	s6,0(s0)
    if (PPN(pa) >= npage)
ffffffffc02018f0:	6098                	ld	a4,0(s1)
    return pa2page(PDE_ADDR(pde));
ffffffffc02018f2:	000b3783          	ld	a5,0(s6)
ffffffffc02018f6:	078a                	slli	a5,a5,0x2
ffffffffc02018f8:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc02018fa:	28e7f363          	bgeu	a5,a4,ffffffffc0201b80 <pmm_init+0x594>
    return &pages[PPN(pa) - nbase];
ffffffffc02018fe:	fff806b7          	lui	a3,0xfff80
ffffffffc0201902:	00093503          	ld	a0,0(s2)
ffffffffc0201906:	97b6                	add	a5,a5,a3
ffffffffc0201908:	079a                	slli	a5,a5,0x6
ffffffffc020190a:	00f506b3          	add	a3,a0,a5
ffffffffc020190e:	4290                	lw	a2,0(a3)
ffffffffc0201910:	4685                	li	a3,1
ffffffffc0201912:	3cd61663          	bne	a2,a3,ffffffffc0201cde <pmm_init+0x6f2>
    return page - pages + nbase;
ffffffffc0201916:	8799                	srai	a5,a5,0x6
ffffffffc0201918:	00080ab7          	lui	s5,0x80
ffffffffc020191c:	97d6                	add	a5,a5,s5
    return KADDR(page2pa(page));
ffffffffc020191e:	00c79693          	slli	a3,a5,0xc
ffffffffc0201922:	82b1                	srli	a3,a3,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc0201924:	07b2                	slli	a5,a5,0xc
    return KADDR(page2pa(page));
ffffffffc0201926:	38e6ff63          	bgeu	a3,a4,ffffffffc0201cc4 <pmm_init+0x6d8>

    pde_t *pd1 = boot_pgdir_va, *pd0 = page2kva(pde2page(boot_pgdir_va[0]));
    free_page(pde2page(pd0[0]));
ffffffffc020192a:	0009b683          	ld	a3,0(s3)
ffffffffc020192e:	97b6                	add	a5,a5,a3
    return pa2page(PDE_ADDR(pde));
ffffffffc0201930:	639c                	ld	a5,0(a5)
ffffffffc0201932:	078a                	slli	a5,a5,0x2
ffffffffc0201934:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0201936:	24e7f563          	bgeu	a5,a4,ffffffffc0201b80 <pmm_init+0x594>
    return &pages[PPN(pa) - nbase];
ffffffffc020193a:	415787b3          	sub	a5,a5,s5
ffffffffc020193e:	079a                	slli	a5,a5,0x6
ffffffffc0201940:	953e                	add	a0,a0,a5
ffffffffc0201942:	4585                	li	a1,1
ffffffffc0201944:	c72ff0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    return pa2page(PDE_ADDR(pde));
ffffffffc0201948:	000b3783          	ld	a5,0(s6)
    if (PPN(pa) >= npage)
ffffffffc020194c:	6098                	ld	a4,0(s1)
    return pa2page(PDE_ADDR(pde));
ffffffffc020194e:	078a                	slli	a5,a5,0x2
ffffffffc0201950:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0201952:	22e7f763          	bgeu	a5,a4,ffffffffc0201b80 <pmm_init+0x594>
    return &pages[PPN(pa) - nbase];
ffffffffc0201956:	00093503          	ld	a0,0(s2)
ffffffffc020195a:	415787b3          	sub	a5,a5,s5
ffffffffc020195e:	079a                	slli	a5,a5,0x6
    free_page(pde2page(pd1[0]));
ffffffffc0201960:	953e                	add	a0,a0,a5
ffffffffc0201962:	4585                	li	a1,1
ffffffffc0201964:	c52ff0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    boot_pgdir_va[0] = 0;
ffffffffc0201968:	601c                	ld	a5,0(s0)
ffffffffc020196a:	0007b023          	sd	zero,0(a5)
    asm volatile("sfence.vma");
ffffffffc020196e:	12000073          	sfence.vma
    flush_tlb();

    assert(nr_free_store == nr_free_pages());
ffffffffc0201972:	c84ff0ef          	jal	ra,ffffffffc0200df6 <nr_free_pages>
ffffffffc0201976:	62aa1a63          	bne	s4,a0,ffffffffc0201faa <pmm_init+0x9be>

    cprintf("check_pgdir() succeeded!\n");
ffffffffc020197a:	00004517          	auipc	a0,0x4
ffffffffc020197e:	3de50513          	addi	a0,a0,990 # ffffffffc0205d58 <commands+0xa90>
ffffffffc0201982:	f5efe0ef          	jal	ra,ffffffffc02000e0 <cprintf>
{
    size_t nr_free_store;
    pte_t *ptep;
    int i;

    nr_free_store = nr_free_pages();
ffffffffc0201986:	c70ff0ef          	jal	ra,ffffffffc0200df6 <nr_free_pages>

    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc020198a:	609c                	ld	a5,0(s1)
ffffffffc020198c:	c0200ab7          	lui	s5,0xc0200
    nr_free_store = nr_free_pages();
ffffffffc0201990:	8a2a                	mv	s4,a0
    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc0201992:	00c79713          	slli	a4,a5,0xc
    {
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
        assert(PTE_ADDR(*ptep) == i);
ffffffffc0201996:	7bfd                	lui	s7,0xfffff
ffffffffc0201998:	6b05                	lui	s6,0x1
    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc020199a:	02eafb63          	bgeu	s5,a4,ffffffffc02019d0 <pmm_init+0x3e4>
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
ffffffffc020199e:	00cad713          	srli	a4,s5,0xc
ffffffffc02019a2:	6008                	ld	a0,0(s0)
ffffffffc02019a4:	1cf77163          	bgeu	a4,a5,ffffffffc0201b66 <pmm_init+0x57a>
ffffffffc02019a8:	0009b583          	ld	a1,0(s3)
ffffffffc02019ac:	4601                	li	a2,0
ffffffffc02019ae:	95d6                	add	a1,a1,s5
ffffffffc02019b0:	c82ff0ef          	jal	ra,ffffffffc0200e32 <get_pte>
ffffffffc02019b4:	18050963          	beqz	a0,ffffffffc0201b46 <pmm_init+0x55a>
        assert(PTE_ADDR(*ptep) == i);
ffffffffc02019b8:	611c                	ld	a5,0(a0)
ffffffffc02019ba:	078a                	slli	a5,a5,0x2
ffffffffc02019bc:	0177f7b3          	and	a5,a5,s7
ffffffffc02019c0:	17579363          	bne	a5,s5,ffffffffc0201b26 <pmm_init+0x53a>
    for (i = ROUNDDOWN(KERNBASE, PGSIZE); i < npage * PGSIZE; i += PGSIZE)
ffffffffc02019c4:	609c                	ld	a5,0(s1)
ffffffffc02019c6:	9ada                	add	s5,s5,s6
ffffffffc02019c8:	00c79713          	slli	a4,a5,0xc
ffffffffc02019cc:	fceae9e3          	bltu	s5,a4,ffffffffc020199e <pmm_init+0x3b2>
    }

    assert(boot_pgdir_va[0] == 0);
ffffffffc02019d0:	601c                	ld	a5,0(s0)
ffffffffc02019d2:	639c                	ld	a5,0(a5)
ffffffffc02019d4:	3a079b63          	bnez	a5,ffffffffc0201d8a <pmm_init+0x79e>

    struct Page *p;
    p = alloc_page();
ffffffffc02019d8:	4505                	li	a0,1
ffffffffc02019da:	b9cff0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc02019de:	8aaa                	mv	s5,a0
    assert(page_insert(boot_pgdir_va, p, 0x100, PTE_W | PTE_R) == 0);
ffffffffc02019e0:	6008                	ld	a0,0(s0)
ffffffffc02019e2:	4699                	li	a3,6
ffffffffc02019e4:	10000613          	li	a2,256
ffffffffc02019e8:	85d6                	mv	a1,s5
ffffffffc02019ea:	9d9ff0ef          	jal	ra,ffffffffc02013c2 <page_insert>
ffffffffc02019ee:	36051e63          	bnez	a0,ffffffffc0201d6a <pmm_init+0x77e>
    assert(page_ref(p) == 1);
ffffffffc02019f2:	000aa703          	lw	a4,0(s5) # ffffffffc0200000 <kern_entry>
ffffffffc02019f6:	4785                	li	a5,1
ffffffffc02019f8:	58f71963          	bne	a4,a5,ffffffffc0201f8a <pmm_init+0x99e>
    assert(page_insert(boot_pgdir_va, p, 0x100 + PGSIZE, PTE_W | PTE_R) == 0);
ffffffffc02019fc:	6008                	ld	a0,0(s0)
ffffffffc02019fe:	6b05                	lui	s6,0x1
ffffffffc0201a00:	4699                	li	a3,6
ffffffffc0201a02:	100b0613          	addi	a2,s6,256 # 1100 <_binary_obj___user_faultread_out_size-0x85b8>
ffffffffc0201a06:	85d6                	mv	a1,s5
ffffffffc0201a08:	9bbff0ef          	jal	ra,ffffffffc02013c2 <page_insert>
ffffffffc0201a0c:	54051f63          	bnez	a0,ffffffffc0201f6a <pmm_init+0x97e>
    assert(page_ref(p) == 2);
ffffffffc0201a10:	000aa703          	lw	a4,0(s5)
ffffffffc0201a14:	4789                	li	a5,2
ffffffffc0201a16:	52f71a63          	bne	a4,a5,ffffffffc0201f4a <pmm_init+0x95e>

    const char *str = "ucore: Hello world!!";
    strcpy((void *)0x100, str);
ffffffffc0201a1a:	00004597          	auipc	a1,0x4
ffffffffc0201a1e:	48658593          	addi	a1,a1,1158 # ffffffffc0205ea0 <commands+0xbd8>
ffffffffc0201a22:	10000513          	li	a0,256
ffffffffc0201a26:	160030ef          	jal	ra,ffffffffc0204b86 <strcpy>
    assert(strcmp((void *)0x100, (void *)(0x100 + PGSIZE)) == 0);
ffffffffc0201a2a:	100b0593          	addi	a1,s6,256
ffffffffc0201a2e:	10000513          	li	a0,256
ffffffffc0201a32:	166030ef          	jal	ra,ffffffffc0204b98 <strcmp>
ffffffffc0201a36:	4e051a63          	bnez	a0,ffffffffc0201f2a <pmm_init+0x93e>
    return page - pages + nbase;
ffffffffc0201a3a:	00093683          	ld	a3,0(s2)
ffffffffc0201a3e:	00080737          	lui	a4,0x80
    return KADDR(page2pa(page));
ffffffffc0201a42:	5b7d                	li	s6,-1
    return page - pages + nbase;
ffffffffc0201a44:	40da86b3          	sub	a3,s5,a3
ffffffffc0201a48:	8699                	srai	a3,a3,0x6
    return KADDR(page2pa(page));
ffffffffc0201a4a:	609c                	ld	a5,0(s1)
    return page - pages + nbase;
ffffffffc0201a4c:	96ba                	add	a3,a3,a4
    return KADDR(page2pa(page));
ffffffffc0201a4e:	00cb5b13          	srli	s6,s6,0xc
ffffffffc0201a52:	0166f733          	and	a4,a3,s6
    return page2ppn(page) << PGSHIFT;
ffffffffc0201a56:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0201a58:	18f77063          	bgeu	a4,a5,ffffffffc0201bd8 <pmm_init+0x5ec>

    *(char *)(page2kva(p) + 0x100) = '\0';
ffffffffc0201a5c:	0009b783          	ld	a5,0(s3)
    assert(strlen((const char *)0x100) == 0);
ffffffffc0201a60:	10000513          	li	a0,256
    *(char *)(page2kva(p) + 0x100) = '\0';
ffffffffc0201a64:	96be                	add	a3,a3,a5
ffffffffc0201a66:	10068023          	sb	zero,256(a3) # fffffffffff80100 <end+0x3fcdb658>
    assert(strlen((const char *)0x100) == 0);
ffffffffc0201a6a:	0e6030ef          	jal	ra,ffffffffc0204b50 <strlen>
ffffffffc0201a6e:	18051163          	bnez	a0,ffffffffc0201bf0 <pmm_init+0x604>

    pde_t *pd1 = boot_pgdir_va, *pd0 = page2kva(pde2page(boot_pgdir_va[0]));
ffffffffc0201a72:	00043b83          	ld	s7,0(s0)
    if (PPN(pa) >= npage)
ffffffffc0201a76:	609c                	ld	a5,0(s1)
    return pa2page(PDE_ADDR(pde));
ffffffffc0201a78:	000bb683          	ld	a3,0(s7) # fffffffffffff000 <end+0x3fd5a558>
ffffffffc0201a7c:	068a                	slli	a3,a3,0x2
ffffffffc0201a7e:	82b1                	srli	a3,a3,0xc
    if (PPN(pa) >= npage)
ffffffffc0201a80:	10f6f063          	bgeu	a3,a5,ffffffffc0201b80 <pmm_init+0x594>
    return KADDR(page2pa(page));
ffffffffc0201a84:	0166fb33          	and	s6,a3,s6
    return page2ppn(page) << PGSHIFT;
ffffffffc0201a88:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0201a8a:	14fb7763          	bgeu	s6,a5,ffffffffc0201bd8 <pmm_init+0x5ec>
ffffffffc0201a8e:	0009b983          	ld	s3,0(s3)
    free_page(p);
ffffffffc0201a92:	4585                	li	a1,1
ffffffffc0201a94:	8556                	mv	a0,s5
ffffffffc0201a96:	99b6                	add	s3,s3,a3
ffffffffc0201a98:	b1eff0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    return pa2page(PDE_ADDR(pde));
ffffffffc0201a9c:	0009b783          	ld	a5,0(s3)
    if (PPN(pa) >= npage)
ffffffffc0201aa0:	6098                	ld	a4,0(s1)
    return pa2page(PDE_ADDR(pde));
ffffffffc0201aa2:	078a                	slli	a5,a5,0x2
ffffffffc0201aa4:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0201aa6:	0ce7fd63          	bgeu	a5,a4,ffffffffc0201b80 <pmm_init+0x594>
    return &pages[PPN(pa) - nbase];
ffffffffc0201aaa:	00093503          	ld	a0,0(s2)
ffffffffc0201aae:	fff809b7          	lui	s3,0xfff80
ffffffffc0201ab2:	97ce                	add	a5,a5,s3
ffffffffc0201ab4:	079a                	slli	a5,a5,0x6
    free_page(pde2page(pd0[0]));
ffffffffc0201ab6:	953e                	add	a0,a0,a5
ffffffffc0201ab8:	4585                	li	a1,1
ffffffffc0201aba:	afcff0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    return pa2page(PDE_ADDR(pde));
ffffffffc0201abe:	000bb783          	ld	a5,0(s7)
    if (PPN(pa) >= npage)
ffffffffc0201ac2:	6098                	ld	a4,0(s1)
    return pa2page(PDE_ADDR(pde));
ffffffffc0201ac4:	078a                	slli	a5,a5,0x2
ffffffffc0201ac6:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc0201ac8:	0ae7fc63          	bgeu	a5,a4,ffffffffc0201b80 <pmm_init+0x594>
    return &pages[PPN(pa) - nbase];
ffffffffc0201acc:	00093503          	ld	a0,0(s2)
ffffffffc0201ad0:	97ce                	add	a5,a5,s3
ffffffffc0201ad2:	079a                	slli	a5,a5,0x6
    free_page(pde2page(pd1[0]));
ffffffffc0201ad4:	953e                	add	a0,a0,a5
ffffffffc0201ad6:	4585                	li	a1,1
ffffffffc0201ad8:	adeff0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    boot_pgdir_va[0] = 0;
ffffffffc0201adc:	601c                	ld	a5,0(s0)
ffffffffc0201ade:	0007b023          	sd	zero,0(a5)
    asm volatile("sfence.vma");
ffffffffc0201ae2:	12000073          	sfence.vma
    flush_tlb();

    assert(nr_free_store == nr_free_pages());
ffffffffc0201ae6:	b10ff0ef          	jal	ra,ffffffffc0200df6 <nr_free_pages>
ffffffffc0201aea:	42aa1063          	bne	s4,a0,ffffffffc0201f0a <pmm_init+0x91e>

    cprintf("check_boot_pgdir() succeeded!\n");
ffffffffc0201aee:	00004517          	auipc	a0,0x4
ffffffffc0201af2:	42a50513          	addi	a0,a0,1066 # ffffffffc0205f18 <commands+0xc50>
ffffffffc0201af6:	deafe0ef          	jal	ra,ffffffffc02000e0 <cprintf>
}
ffffffffc0201afa:	6406                	ld	s0,64(sp)
ffffffffc0201afc:	60a6                	ld	ra,72(sp)
ffffffffc0201afe:	74e2                	ld	s1,56(sp)
ffffffffc0201b00:	7942                	ld	s2,48(sp)
ffffffffc0201b02:	79a2                	ld	s3,40(sp)
ffffffffc0201b04:	7a02                	ld	s4,32(sp)
ffffffffc0201b06:	6ae2                	ld	s5,24(sp)
ffffffffc0201b08:	6b42                	ld	s6,16(sp)
ffffffffc0201b0a:	6ba2                	ld	s7,8(sp)
ffffffffc0201b0c:	6c02                	ld	s8,0(sp)
ffffffffc0201b0e:	6161                	addi	sp,sp,80
    kmalloc_init();
ffffffffc0201b10:	1180106f          	j	ffffffffc0202c28 <kmalloc_init>
ffffffffc0201b14:	8a3e                	mv	s4,a5
ffffffffc0201b16:	b691                	j	ffffffffc020165a <pmm_init+0x6e>
        cprintf("page_init: no complete free page available\n");
ffffffffc0201b18:	00004517          	auipc	a0,0x4
ffffffffc0201b1c:	ec050513          	addi	a0,a0,-320 # ffffffffc02059d8 <commands+0x710>
ffffffffc0201b20:	dc0fe0ef          	jal	ra,ffffffffc02000e0 <cprintf>
        return;
ffffffffc0201b24:	beed                	j	ffffffffc020171e <pmm_init+0x132>
        assert(PTE_ADDR(*ptep) == i);
ffffffffc0201b26:	00004697          	auipc	a3,0x4
ffffffffc0201b2a:	29268693          	addi	a3,a3,658 # ffffffffc0205db8 <commands+0xaf0>
ffffffffc0201b2e:	00004617          	auipc	a2,0x4
ffffffffc0201b32:	d9260613          	addi	a2,a2,-622 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201b36:	24800593          	li	a1,584
ffffffffc0201b3a:	00004517          	auipc	a0,0x4
ffffffffc0201b3e:	d4650513          	addi	a0,a0,-698 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201b42:	e9cfe0ef          	jal	ra,ffffffffc02001de <__panic>
        assert((ptep = get_pte(boot_pgdir_va, (uintptr_t)KADDR(i), 0)) != NULL);
ffffffffc0201b46:	00004697          	auipc	a3,0x4
ffffffffc0201b4a:	23268693          	addi	a3,a3,562 # ffffffffc0205d78 <commands+0xab0>
ffffffffc0201b4e:	00004617          	auipc	a2,0x4
ffffffffc0201b52:	d7260613          	addi	a2,a2,-654 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201b56:	24700593          	li	a1,583
ffffffffc0201b5a:	00004517          	auipc	a0,0x4
ffffffffc0201b5e:	d2650513          	addi	a0,a0,-730 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201b62:	e7cfe0ef          	jal	ra,ffffffffc02001de <__panic>
ffffffffc0201b66:	86d6                	mv	a3,s5
ffffffffc0201b68:	00004617          	auipc	a2,0x4
ffffffffc0201b6c:	cf060613          	addi	a2,a2,-784 # ffffffffc0205858 <commands+0x590>
ffffffffc0201b70:	24700593          	li	a1,583
ffffffffc0201b74:	00004517          	auipc	a0,0x4
ffffffffc0201b78:	d0c50513          	addi	a0,a0,-756 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201b7c:	e62fe0ef          	jal	ra,ffffffffc02001de <__panic>
ffffffffc0201b80:	9daff0ef          	jal	ra,ffffffffc0200d5a <pa2page.part.0>
        panic("pte2page called with invalid pte");
ffffffffc0201b84:	00004617          	auipc	a2,0x4
ffffffffc0201b88:	f9460613          	addi	a2,a2,-108 # ffffffffc0205b18 <commands+0x850>
ffffffffc0201b8c:	07f00593          	li	a1,127
ffffffffc0201b90:	00004517          	auipc	a0,0x4
ffffffffc0201b94:	cb850513          	addi	a0,a0,-840 # ffffffffc0205848 <commands+0x580>
ffffffffc0201b98:	e46fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(boot_pgdir_va != NULL && (uint32_t)PGOFF(boot_pgdir_va) == 0);
ffffffffc0201b9c:	00004697          	auipc	a3,0x4
ffffffffc0201ba0:	eac68693          	addi	a3,a3,-340 # ffffffffc0205a48 <commands+0x780>
ffffffffc0201ba4:	00004617          	auipc	a2,0x4
ffffffffc0201ba8:	d1c60613          	addi	a2,a2,-740 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201bac:	20900593          	li	a1,521
ffffffffc0201bb0:	00004517          	auipc	a0,0x4
ffffffffc0201bb4:	cd050513          	addi	a0,a0,-816 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201bb8:	e26fe0ef          	jal	ra,ffffffffc02001de <__panic>
        panic("page_init: invalid memory info from DTB (base=0x%lx, size=0x%lx)",
ffffffffc0201bbc:	872a                	mv	a4,a0
ffffffffc0201bbe:	86da                	mv	a3,s6
ffffffffc0201bc0:	00004617          	auipc	a2,0x4
ffffffffc0201bc4:	d4860613          	addi	a2,a2,-696 # ffffffffc0205908 <commands+0x640>
ffffffffc0201bc8:	06800593          	li	a1,104
ffffffffc0201bcc:	00004517          	auipc	a0,0x4
ffffffffc0201bd0:	cb450513          	addi	a0,a0,-844 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201bd4:	e0afe0ef          	jal	ra,ffffffffc02001de <__panic>
    return KADDR(page2pa(page));
ffffffffc0201bd8:	00004617          	auipc	a2,0x4
ffffffffc0201bdc:	c8060613          	addi	a2,a2,-896 # ffffffffc0205858 <commands+0x590>
ffffffffc0201be0:	07100593          	li	a1,113
ffffffffc0201be4:	00004517          	auipc	a0,0x4
ffffffffc0201be8:	c6450513          	addi	a0,a0,-924 # ffffffffc0205848 <commands+0x580>
ffffffffc0201bec:	df2fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(strlen((const char *)0x100) == 0);
ffffffffc0201bf0:	00004697          	auipc	a3,0x4
ffffffffc0201bf4:	30068693          	addi	a3,a3,768 # ffffffffc0205ef0 <commands+0xc28>
ffffffffc0201bf8:	00004617          	auipc	a2,0x4
ffffffffc0201bfc:	cc860613          	addi	a2,a2,-824 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201c00:	25900593          	li	a1,601
ffffffffc0201c04:	00004517          	auipc	a0,0x4
ffffffffc0201c08:	c7c50513          	addi	a0,a0,-900 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201c0c:	dd2fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert((ptep = get_pte(boot_pgdir_va, 0x0, 0)) != NULL);
ffffffffc0201c10:	00004697          	auipc	a3,0x4
ffffffffc0201c14:	ed868693          	addi	a3,a3,-296 # ffffffffc0205ae8 <commands+0x820>
ffffffffc0201c18:	00004617          	auipc	a2,0x4
ffffffffc0201c1c:	ca860613          	addi	a2,a2,-856 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201c20:	21100593          	li	a1,529
ffffffffc0201c24:	00004517          	auipc	a0,0x4
ffffffffc0201c28:	c5c50513          	addi	a0,a0,-932 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201c2c:	db2fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_insert(boot_pgdir_va, p1, 0x0, 0) == 0);
ffffffffc0201c30:	00004697          	auipc	a3,0x4
ffffffffc0201c34:	e8868693          	addi	a3,a3,-376 # ffffffffc0205ab8 <commands+0x7f0>
ffffffffc0201c38:	00004617          	auipc	a2,0x4
ffffffffc0201c3c:	c8860613          	addi	a2,a2,-888 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201c40:	20e00593          	li	a1,526
ffffffffc0201c44:	00004517          	auipc	a0,0x4
ffffffffc0201c48:	c3c50513          	addi	a0,a0,-964 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201c4c:	d92fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(get_pte(boot_pgdir_va, PGSIZE, 0) == ptep);
ffffffffc0201c50:	00004697          	auipc	a3,0x4
ffffffffc0201c54:	f2068693          	addi	a3,a3,-224 # ffffffffc0205b70 <commands+0x8a8>
ffffffffc0201c58:	00004617          	auipc	a2,0x4
ffffffffc0201c5c:	c6860613          	addi	a2,a2,-920 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201c60:	21700593          	li	a1,535
ffffffffc0201c64:	00004517          	auipc	a0,0x4
ffffffffc0201c68:	c1c50513          	addi	a0,a0,-996 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201c6c:	d72fe0ef          	jal	ra,ffffffffc02001de <__panic>
    ptep = (pte_t *)KADDR(PDE_ADDR(ptep[0])) + 1;
ffffffffc0201c70:	86da                	mv	a3,s6
ffffffffc0201c72:	00004617          	auipc	a2,0x4
ffffffffc0201c76:	be660613          	addi	a2,a2,-1050 # ffffffffc0205858 <commands+0x590>
ffffffffc0201c7a:	21600593          	li	a1,534
ffffffffc0201c7e:	00004517          	auipc	a0,0x4
ffffffffc0201c82:	c0250513          	addi	a0,a0,-1022 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201c86:	d58fe0ef          	jal	ra,ffffffffc02001de <__panic>
    ptep = (pte_t *)KADDR(PDE_ADDR(boot_pgdir_va[0]));
ffffffffc0201c8a:	86be                	mv	a3,a5
ffffffffc0201c8c:	00004617          	auipc	a2,0x4
ffffffffc0201c90:	bcc60613          	addi	a2,a2,-1076 # ffffffffc0205858 <commands+0x590>
ffffffffc0201c94:	21500593          	li	a1,533
ffffffffc0201c98:	00004517          	auipc	a0,0x4
ffffffffc0201c9c:	be850513          	addi	a0,a0,-1048 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201ca0:	d3efe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_ref(p1) == 1);
ffffffffc0201ca4:	00004697          	auipc	a3,0x4
ffffffffc0201ca8:	eb468693          	addi	a3,a3,-332 # ffffffffc0205b58 <commands+0x890>
ffffffffc0201cac:	00004617          	auipc	a2,0x4
ffffffffc0201cb0:	c1460613          	addi	a2,a2,-1004 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201cb4:	21300593          	li	a1,531
ffffffffc0201cb8:	00004517          	auipc	a0,0x4
ffffffffc0201cbc:	bc850513          	addi	a0,a0,-1080 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201cc0:	d1efe0ef          	jal	ra,ffffffffc02001de <__panic>
ffffffffc0201cc4:	86be                	mv	a3,a5
ffffffffc0201cc6:	00004617          	auipc	a2,0x4
ffffffffc0201cca:	b9260613          	addi	a2,a2,-1134 # ffffffffc0205858 <commands+0x590>
ffffffffc0201cce:	07100593          	li	a1,113
ffffffffc0201cd2:	00004517          	auipc	a0,0x4
ffffffffc0201cd6:	b7650513          	addi	a0,a0,-1162 # ffffffffc0205848 <commands+0x580>
ffffffffc0201cda:	d04fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_ref(pde2page(boot_pgdir_va[0])) == 1);
ffffffffc0201cde:	00004697          	auipc	a3,0x4
ffffffffc0201ce2:	02268693          	addi	a3,a3,34 # ffffffffc0205d00 <commands+0xa38>
ffffffffc0201ce6:	00004617          	auipc	a2,0x4
ffffffffc0201cea:	bda60613          	addi	a2,a2,-1062 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201cee:	23000593          	li	a1,560
ffffffffc0201cf2:	00004517          	auipc	a0,0x4
ffffffffc0201cf6:	b8e50513          	addi	a0,a0,-1138 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201cfa:	ce4fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(npage <= KERNTOP / PGSIZE);
ffffffffc0201cfe:	00004697          	auipc	a3,0x4
ffffffffc0201d02:	d2a68693          	addi	a3,a3,-726 # ffffffffc0205a28 <commands+0x760>
ffffffffc0201d06:	00004617          	auipc	a2,0x4
ffffffffc0201d0a:	bba60613          	addi	a2,a2,-1094 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201d0e:	20800593          	li	a1,520
ffffffffc0201d12:	00004517          	auipc	a0,0x4
ffffffffc0201d16:	b6e50513          	addi	a0,a0,-1170 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201d1a:	cc4fe0ef          	jal	ra,ffffffffc02001de <__panic>
    boot_pgdir_pa = PADDR(boot_pgdir_va);
ffffffffc0201d1e:	00004617          	auipc	a2,0x4
ffffffffc0201d22:	c9260613          	addi	a2,a2,-878 # ffffffffc02059b0 <commands+0x6e8>
ffffffffc0201d26:	0d800593          	li	a1,216
ffffffffc0201d2a:	00004517          	auipc	a0,0x4
ffffffffc0201d2e:	b5650513          	addi	a0,a0,-1194 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201d32:	cacfe0ef          	jal	ra,ffffffffc02001de <__panic>
        PADDR(ROUNDUP((uintptr_t)(pages + nr_pages), PGSIZE));
ffffffffc0201d36:	86ae                	mv	a3,a1
ffffffffc0201d38:	00004617          	auipc	a2,0x4
ffffffffc0201d3c:	c7860613          	addi	a2,a2,-904 # ffffffffc02059b0 <commands+0x6e8>
ffffffffc0201d40:	08d00593          	li	a1,141
ffffffffc0201d44:	00004517          	auipc	a0,0x4
ffffffffc0201d48:	b3c50513          	addi	a0,a0,-1220 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201d4c:	c92fe0ef          	jal	ra,ffffffffc02001de <__panic>
        panic("page_init: invalid memory end 0x%lx", mem_end);
ffffffffc0201d50:	86d2                	mv	a3,s4
ffffffffc0201d52:	00004617          	auipc	a2,0x4
ffffffffc0201d56:	bfe60613          	addi	a2,a2,-1026 # ffffffffc0205950 <commands+0x688>
ffffffffc0201d5a:	07500593          	li	a1,117
ffffffffc0201d5e:	00004517          	auipc	a0,0x4
ffffffffc0201d62:	b2250513          	addi	a0,a0,-1246 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201d66:	c78fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_insert(boot_pgdir_va, p, 0x100, PTE_W | PTE_R) == 0);
ffffffffc0201d6a:	00004697          	auipc	a3,0x4
ffffffffc0201d6e:	07e68693          	addi	a3,a3,126 # ffffffffc0205de8 <commands+0xb20>
ffffffffc0201d72:	00004617          	auipc	a2,0x4
ffffffffc0201d76:	b4e60613          	addi	a2,a2,-1202 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201d7a:	24f00593          	li	a1,591
ffffffffc0201d7e:	00004517          	auipc	a0,0x4
ffffffffc0201d82:	b0250513          	addi	a0,a0,-1278 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201d86:	c58fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(boot_pgdir_va[0] == 0);
ffffffffc0201d8a:	00004697          	auipc	a3,0x4
ffffffffc0201d8e:	04668693          	addi	a3,a3,70 # ffffffffc0205dd0 <commands+0xb08>
ffffffffc0201d92:	00004617          	auipc	a2,0x4
ffffffffc0201d96:	b2e60613          	addi	a2,a2,-1234 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201d9a:	24b00593          	li	a1,587
ffffffffc0201d9e:	00004517          	auipc	a0,0x4
ffffffffc0201da2:	ae250513          	addi	a0,a0,-1310 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201da6:	c38fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_ref(p1) == 2);
ffffffffc0201daa:	00004697          	auipc	a3,0x4
ffffffffc0201dae:	ef668693          	addi	a3,a3,-266 # ffffffffc0205ca0 <commands+0x9d8>
ffffffffc0201db2:	00004617          	auipc	a2,0x4
ffffffffc0201db6:	b0e60613          	addi	a2,a2,-1266 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201dba:	22200593          	li	a1,546
ffffffffc0201dbe:	00004517          	auipc	a0,0x4
ffffffffc0201dc2:	ac250513          	addi	a0,a0,-1342 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201dc6:	c18fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_insert(boot_pgdir_va, p1, PGSIZE, 0) == 0);
ffffffffc0201dca:	00004697          	auipc	a3,0x4
ffffffffc0201dce:	ea668693          	addi	a3,a3,-346 # ffffffffc0205c70 <commands+0x9a8>
ffffffffc0201dd2:	00004617          	auipc	a2,0x4
ffffffffc0201dd6:	aee60613          	addi	a2,a2,-1298 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201dda:	22100593          	li	a1,545
ffffffffc0201dde:	00004517          	auipc	a0,0x4
ffffffffc0201de2:	aa250513          	addi	a0,a0,-1374 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201de6:	bf8fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_ref(p2) == 1);
ffffffffc0201dea:	00004697          	auipc	a3,0x4
ffffffffc0201dee:	e6e68693          	addi	a3,a3,-402 # ffffffffc0205c58 <commands+0x990>
ffffffffc0201df2:	00004617          	auipc	a2,0x4
ffffffffc0201df6:	ace60613          	addi	a2,a2,-1330 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201dfa:	21f00593          	li	a1,543
ffffffffc0201dfe:	00004517          	auipc	a0,0x4
ffffffffc0201e02:	a8250513          	addi	a0,a0,-1406 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201e06:	bd8fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(boot_pgdir_va[0] & PTE_U);
ffffffffc0201e0a:	00004697          	auipc	a3,0x4
ffffffffc0201e0e:	e2e68693          	addi	a3,a3,-466 # ffffffffc0205c38 <commands+0x970>
ffffffffc0201e12:	00004617          	auipc	a2,0x4
ffffffffc0201e16:	aae60613          	addi	a2,a2,-1362 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201e1a:	21e00593          	li	a1,542
ffffffffc0201e1e:	00004517          	auipc	a0,0x4
ffffffffc0201e22:	a6250513          	addi	a0,a0,-1438 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201e26:	bb8fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(*ptep & PTE_W);
ffffffffc0201e2a:	00004697          	auipc	a3,0x4
ffffffffc0201e2e:	dfe68693          	addi	a3,a3,-514 # ffffffffc0205c28 <commands+0x960>
ffffffffc0201e32:	00004617          	auipc	a2,0x4
ffffffffc0201e36:	a8e60613          	addi	a2,a2,-1394 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201e3a:	21d00593          	li	a1,541
ffffffffc0201e3e:	00004517          	auipc	a0,0x4
ffffffffc0201e42:	a4250513          	addi	a0,a0,-1470 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201e46:	b98fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(*ptep & PTE_U);
ffffffffc0201e4a:	00004697          	auipc	a3,0x4
ffffffffc0201e4e:	dce68693          	addi	a3,a3,-562 # ffffffffc0205c18 <commands+0x950>
ffffffffc0201e52:	00004617          	auipc	a2,0x4
ffffffffc0201e56:	a6e60613          	addi	a2,a2,-1426 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201e5a:	21c00593          	li	a1,540
ffffffffc0201e5e:	00004517          	auipc	a0,0x4
ffffffffc0201e62:	a2250513          	addi	a0,a0,-1502 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201e66:	b78fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc0201e6a:	00004697          	auipc	a3,0x4
ffffffffc0201e6e:	d7668693          	addi	a3,a3,-650 # ffffffffc0205be0 <commands+0x918>
ffffffffc0201e72:	00004617          	auipc	a2,0x4
ffffffffc0201e76:	a4e60613          	addi	a2,a2,-1458 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201e7a:	21b00593          	li	a1,539
ffffffffc0201e7e:	00004517          	auipc	a0,0x4
ffffffffc0201e82:	a0250513          	addi	a0,a0,-1534 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201e86:	b58fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_insert(boot_pgdir_va, p2, PGSIZE, PTE_U | PTE_W) == 0);
ffffffffc0201e8a:	00004697          	auipc	a3,0x4
ffffffffc0201e8e:	d1668693          	addi	a3,a3,-746 # ffffffffc0205ba0 <commands+0x8d8>
ffffffffc0201e92:	00004617          	auipc	a2,0x4
ffffffffc0201e96:	a2e60613          	addi	a2,a2,-1490 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201e9a:	21a00593          	li	a1,538
ffffffffc0201e9e:	00004517          	auipc	a0,0x4
ffffffffc0201ea2:	9e250513          	addi	a0,a0,-1566 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201ea6:	b38fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_ref(p2) == 0);
ffffffffc0201eaa:	00004697          	auipc	a3,0x4
ffffffffc0201eae:	e0e68693          	addi	a3,a3,-498 # ffffffffc0205cb8 <commands+0x9f0>
ffffffffc0201eb2:	00004617          	auipc	a2,0x4
ffffffffc0201eb6:	a0e60613          	addi	a2,a2,-1522 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201eba:	22e00593          	li	a1,558
ffffffffc0201ebe:	00004517          	auipc	a0,0x4
ffffffffc0201ec2:	9c250513          	addi	a0,a0,-1598 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201ec6:	b18fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_ref(p1) == 0);
ffffffffc0201eca:	00004697          	auipc	a3,0x4
ffffffffc0201ece:	e1e68693          	addi	a3,a3,-482 # ffffffffc0205ce8 <commands+0xa20>
ffffffffc0201ed2:	00004617          	auipc	a2,0x4
ffffffffc0201ed6:	9ee60613          	addi	a2,a2,-1554 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201eda:	22d00593          	li	a1,557
ffffffffc0201ede:	00004517          	auipc	a0,0x4
ffffffffc0201ee2:	9a250513          	addi	a0,a0,-1630 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201ee6:	af8fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(get_page(boot_pgdir_va, 0x0, NULL) == NULL);
ffffffffc0201eea:	00004697          	auipc	a3,0x4
ffffffffc0201eee:	b9e68693          	addi	a3,a3,-1122 # ffffffffc0205a88 <commands+0x7c0>
ffffffffc0201ef2:	00004617          	auipc	a2,0x4
ffffffffc0201ef6:	9ce60613          	addi	a2,a2,-1586 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201efa:	20a00593          	li	a1,522
ffffffffc0201efe:	00004517          	auipc	a0,0x4
ffffffffc0201f02:	98250513          	addi	a0,a0,-1662 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201f06:	ad8fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(nr_free_store == nr_free_pages());
ffffffffc0201f0a:	00004697          	auipc	a3,0x4
ffffffffc0201f0e:	e2668693          	addi	a3,a3,-474 # ffffffffc0205d30 <commands+0xa68>
ffffffffc0201f12:	00004617          	auipc	a2,0x4
ffffffffc0201f16:	9ae60613          	addi	a2,a2,-1618 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201f1a:	26200593          	li	a1,610
ffffffffc0201f1e:	00004517          	auipc	a0,0x4
ffffffffc0201f22:	96250513          	addi	a0,a0,-1694 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201f26:	ab8fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(strcmp((void *)0x100, (void *)(0x100 + PGSIZE)) == 0);
ffffffffc0201f2a:	00004697          	auipc	a3,0x4
ffffffffc0201f2e:	f8e68693          	addi	a3,a3,-114 # ffffffffc0205eb8 <commands+0xbf0>
ffffffffc0201f32:	00004617          	auipc	a2,0x4
ffffffffc0201f36:	98e60613          	addi	a2,a2,-1650 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201f3a:	25600593          	li	a1,598
ffffffffc0201f3e:	00004517          	auipc	a0,0x4
ffffffffc0201f42:	94250513          	addi	a0,a0,-1726 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201f46:	a98fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_ref(p) == 2);
ffffffffc0201f4a:	00004697          	auipc	a3,0x4
ffffffffc0201f4e:	f3e68693          	addi	a3,a3,-194 # ffffffffc0205e88 <commands+0xbc0>
ffffffffc0201f52:	00004617          	auipc	a2,0x4
ffffffffc0201f56:	96e60613          	addi	a2,a2,-1682 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201f5a:	25200593          	li	a1,594
ffffffffc0201f5e:	00004517          	auipc	a0,0x4
ffffffffc0201f62:	92250513          	addi	a0,a0,-1758 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201f66:	a78fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_insert(boot_pgdir_va, p, 0x100 + PGSIZE, PTE_W | PTE_R) == 0);
ffffffffc0201f6a:	00004697          	auipc	a3,0x4
ffffffffc0201f6e:	ed668693          	addi	a3,a3,-298 # ffffffffc0205e40 <commands+0xb78>
ffffffffc0201f72:	00004617          	auipc	a2,0x4
ffffffffc0201f76:	94e60613          	addi	a2,a2,-1714 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201f7a:	25100593          	li	a1,593
ffffffffc0201f7e:	00004517          	auipc	a0,0x4
ffffffffc0201f82:	90250513          	addi	a0,a0,-1790 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201f86:	a58fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_ref(p) == 1);
ffffffffc0201f8a:	00004697          	auipc	a3,0x4
ffffffffc0201f8e:	e9e68693          	addi	a3,a3,-354 # ffffffffc0205e28 <commands+0xb60>
ffffffffc0201f92:	00004617          	auipc	a2,0x4
ffffffffc0201f96:	92e60613          	addi	a2,a2,-1746 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201f9a:	25000593          	li	a1,592
ffffffffc0201f9e:	00004517          	auipc	a0,0x4
ffffffffc0201fa2:	8e250513          	addi	a0,a0,-1822 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201fa6:	a38fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(nr_free_store == nr_free_pages());
ffffffffc0201faa:	00004697          	auipc	a3,0x4
ffffffffc0201fae:	d8668693          	addi	a3,a3,-634 # ffffffffc0205d30 <commands+0xa68>
ffffffffc0201fb2:	00004617          	auipc	a2,0x4
ffffffffc0201fb6:	90e60613          	addi	a2,a2,-1778 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201fba:	23800593          	li	a1,568
ffffffffc0201fbe:	00004517          	auipc	a0,0x4
ffffffffc0201fc2:	8c250513          	addi	a0,a0,-1854 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201fc6:	a18fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(pte2page(*ptep) == p1);
ffffffffc0201fca:	00004697          	auipc	a3,0x4
ffffffffc0201fce:	b7668693          	addi	a3,a3,-1162 # ffffffffc0205b40 <commands+0x878>
ffffffffc0201fd2:	00004617          	auipc	a2,0x4
ffffffffc0201fd6:	8ee60613          	addi	a2,a2,-1810 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201fda:	21200593          	li	a1,530
ffffffffc0201fde:	00004517          	auipc	a0,0x4
ffffffffc0201fe2:	8a250513          	addi	a0,a0,-1886 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0201fe6:	9f8fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_ref(p2) == 0);
ffffffffc0201fea:	00004697          	auipc	a3,0x4
ffffffffc0201fee:	cce68693          	addi	a3,a3,-818 # ffffffffc0205cb8 <commands+0x9f0>
ffffffffc0201ff2:	00004617          	auipc	a2,0x4
ffffffffc0201ff6:	8ce60613          	addi	a2,a2,-1842 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0201ffa:	22a00593          	li	a1,554
ffffffffc0201ffe:	00004517          	auipc	a0,0x4
ffffffffc0202002:	88250513          	addi	a0,a0,-1918 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0202006:	9d8fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_ref(p1) == 1);
ffffffffc020200a:	00004697          	auipc	a3,0x4
ffffffffc020200e:	b4e68693          	addi	a3,a3,-1202 # ffffffffc0205b58 <commands+0x890>
ffffffffc0202012:	00004617          	auipc	a2,0x4
ffffffffc0202016:	8ae60613          	addi	a2,a2,-1874 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020201a:	22900593          	li	a1,553
ffffffffc020201e:	00004517          	auipc	a0,0x4
ffffffffc0202022:	86250513          	addi	a0,a0,-1950 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0202026:	9b8fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert((*ptep & PTE_U) == 0);
ffffffffc020202a:	00004697          	auipc	a3,0x4
ffffffffc020202e:	ca668693          	addi	a3,a3,-858 # ffffffffc0205cd0 <commands+0xa08>
ffffffffc0202032:	00004617          	auipc	a2,0x4
ffffffffc0202036:	88e60613          	addi	a2,a2,-1906 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020203a:	22600593          	li	a1,550
ffffffffc020203e:	00004517          	auipc	a0,0x4
ffffffffc0202042:	84250513          	addi	a0,a0,-1982 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0202046:	998fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(pte2page(*ptep) == p1);
ffffffffc020204a:	00004697          	auipc	a3,0x4
ffffffffc020204e:	af668693          	addi	a3,a3,-1290 # ffffffffc0205b40 <commands+0x878>
ffffffffc0202052:	00004617          	auipc	a2,0x4
ffffffffc0202056:	86e60613          	addi	a2,a2,-1938 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020205a:	22500593          	li	a1,549
ffffffffc020205e:	00004517          	auipc	a0,0x4
ffffffffc0202062:	82250513          	addi	a0,a0,-2014 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0202066:	978fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert((ptep = get_pte(boot_pgdir_va, PGSIZE, 0)) != NULL);
ffffffffc020206a:	00004697          	auipc	a3,0x4
ffffffffc020206e:	b7668693          	addi	a3,a3,-1162 # ffffffffc0205be0 <commands+0x918>
ffffffffc0202072:	00004617          	auipc	a2,0x4
ffffffffc0202076:	84e60613          	addi	a2,a2,-1970 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020207a:	22400593          	li	a1,548
ffffffffc020207e:	00004517          	auipc	a0,0x4
ffffffffc0202082:	80250513          	addi	a0,a0,-2046 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0202086:	958fe0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_ref(p2) == 0);
ffffffffc020208a:	00004697          	auipc	a3,0x4
ffffffffc020208e:	c2e68693          	addi	a3,a3,-978 # ffffffffc0205cb8 <commands+0x9f0>
ffffffffc0202092:	00004617          	auipc	a2,0x4
ffffffffc0202096:	82e60613          	addi	a2,a2,-2002 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020209a:	22300593          	li	a1,547
ffffffffc020209e:	00003517          	auipc	a0,0x3
ffffffffc02020a2:	7e250513          	addi	a0,a0,2018 # ffffffffc0205880 <commands+0x5b8>
ffffffffc02020a6:	938fe0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc02020aa <pgdir_alloc_page>:
{
ffffffffc02020aa:	7179                	addi	sp,sp,-48
ffffffffc02020ac:	e84a                	sd	s2,16(sp)
ffffffffc02020ae:	892a                	mv	s2,a0
    struct Page *page = alloc_page();
ffffffffc02020b0:	4505                	li	a0,1
{
ffffffffc02020b2:	f022                	sd	s0,32(sp)
ffffffffc02020b4:	ec26                	sd	s1,24(sp)
ffffffffc02020b6:	e44e                	sd	s3,8(sp)
ffffffffc02020b8:	f406                	sd	ra,40(sp)
ffffffffc02020ba:	84ae                	mv	s1,a1
ffffffffc02020bc:	89b2                	mv	s3,a2
    struct Page *page = alloc_page();
ffffffffc02020be:	cb9fe0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc02020c2:	842a                	mv	s0,a0
    if (page != NULL)
ffffffffc02020c4:	cd09                	beqz	a0,ffffffffc02020de <pgdir_alloc_page+0x34>
        if (page_insert(pgdir, page, la, perm) != 0)
ffffffffc02020c6:	85aa                	mv	a1,a0
ffffffffc02020c8:	86ce                	mv	a3,s3
ffffffffc02020ca:	8626                	mv	a2,s1
ffffffffc02020cc:	854a                	mv	a0,s2
ffffffffc02020ce:	af4ff0ef          	jal	ra,ffffffffc02013c2 <page_insert>
ffffffffc02020d2:	ed11                	bnez	a0,ffffffffc02020ee <pgdir_alloc_page+0x44>
        assert(page_ref(page) == 1);
ffffffffc02020d4:	4018                	lw	a4,0(s0)
        page->pra_vaddr = la;
ffffffffc02020d6:	fc04                	sd	s1,56(s0)
        assert(page_ref(page) == 1);
ffffffffc02020d8:	4785                	li	a5,1
ffffffffc02020da:	02f71063          	bne	a4,a5,ffffffffc02020fa <pgdir_alloc_page+0x50>
}
ffffffffc02020de:	70a2                	ld	ra,40(sp)
ffffffffc02020e0:	8522                	mv	a0,s0
ffffffffc02020e2:	7402                	ld	s0,32(sp)
ffffffffc02020e4:	64e2                	ld	s1,24(sp)
ffffffffc02020e6:	6942                	ld	s2,16(sp)
ffffffffc02020e8:	69a2                	ld	s3,8(sp)
ffffffffc02020ea:	6145                	addi	sp,sp,48
ffffffffc02020ec:	8082                	ret
            free_page(page);
ffffffffc02020ee:	8522                	mv	a0,s0
ffffffffc02020f0:	4585                	li	a1,1
ffffffffc02020f2:	cc5fe0ef          	jal	ra,ffffffffc0200db6 <free_pages>
            return NULL;
ffffffffc02020f6:	4401                	li	s0,0
ffffffffc02020f8:	b7dd                	j	ffffffffc02020de <pgdir_alloc_page+0x34>
        assert(page_ref(page) == 1);
ffffffffc02020fa:	00004697          	auipc	a3,0x4
ffffffffc02020fe:	e3e68693          	addi	a3,a3,-450 # ffffffffc0205f38 <commands+0xc70>
ffffffffc0202102:	00003617          	auipc	a2,0x3
ffffffffc0202106:	7be60613          	addi	a2,a2,1982 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020210a:	1ef00593          	li	a1,495
ffffffffc020210e:	00003517          	auipc	a0,0x3
ffffffffc0202112:	77250513          	addi	a0,a0,1906 # ffffffffc0205880 <commands+0x5b8>
ffffffffc0202116:	8c8fe0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc020211a <print_pgdir>:
    return 0;
}

void print_pgdir(void)
{
    pde_t *root = current->mm->pgdir;
ffffffffc020211a:	000a3797          	auipc	a5,0xa3
ffffffffc020211e:	91e7b783          	ld	a5,-1762(a5) # ffffffffc02a4a38 <current>
ffffffffc0202122:	779c                	ld	a5,40(a5)
{
ffffffffc0202124:	7175                	addi	sp,sp,-144
    for (size_t i = 0; i <= PDX1(USERTOP - 1); i++) {
ffffffffc0202126:	e802                	sd	zero,16(sp)
    pde_t *root = current->mm->pgdir;
ffffffffc0202128:	6f9c                	ld	a5,24(a5)
{
ffffffffc020212a:	fca6                	sd	s1,120(sp)
ffffffffc020212c:	f0d2                	sd	s4,96(sp)
    pde_t *root = current->mm->pgdir;
ffffffffc020212e:	ec3e                	sd	a5,24(sp)
        if (!(root[i] & PTE_V)) continue;
ffffffffc0202130:	67c2                	ld	a5,16(sp)
ffffffffc0202132:	6762                	ld	a4,24(sp)
{
ffffffffc0202134:	e8da                	sd	s6,80(sp)
        if (!(root[i] & PTE_V)) continue;
ffffffffc0202136:	078e                	slli	a5,a5,0x3
ffffffffc0202138:	97ba                	add	a5,a5,a4
ffffffffc020213a:	639c                	ld	a5,0(a5)
ffffffffc020213c:	5a7d                	li	s4,-1
{
ffffffffc020213e:	e506                	sd	ra,136(sp)
ffffffffc0202140:	e122                	sd	s0,128(sp)
ffffffffc0202142:	f8ca                	sd	s2,112(sp)
ffffffffc0202144:	f4ce                	sd	s3,104(sp)
ffffffffc0202146:	ecd6                	sd	s5,88(sp)
ffffffffc0202148:	e4de                	sd	s7,72(sp)
ffffffffc020214a:	e0e2                	sd	s8,64(sp)
ffffffffc020214c:	fc66                	sd	s9,56(sp)
ffffffffc020214e:	f86a                	sd	s10,48(sp)
ffffffffc0202150:	f46e                	sd	s11,40(sp)
        if (!(root[i] & PTE_V)) continue;
ffffffffc0202152:	0017f713          	andi	a4,a5,1
    if (PPN(pa) >= npage)
ffffffffc0202156:	000a3b17          	auipc	s6,0xa3
ffffffffc020215a:	8cab0b13          	addi	s6,s6,-1846 # ffffffffc02a4a20 <npage>
    return KADDR(page2pa(page));
ffffffffc020215e:	00ca5a13          	srli	s4,s4,0xc
        while (start < right && (table[start] & PTE_USER) == perm)
ffffffffc0202162:	20000493          	li	s1,512
        if (!(root[i] & PTE_V)) continue;
ffffffffc0202166:	ef11                	bnez	a4,ffffffffc0202182 <print_pgdir+0x68>
    for (size_t i = 0; i <= PDX1(USERTOP - 1); i++) {
ffffffffc0202168:	67c2                	ld	a5,16(sp)
ffffffffc020216a:	14079663          	bnez	a5,ffffffffc02022b6 <print_pgdir+0x19c>
ffffffffc020216e:	4785                	li	a5,1
ffffffffc0202170:	e83e                	sd	a5,16(sp)
        if (!(root[i] & PTE_V)) continue;
ffffffffc0202172:	67c2                	ld	a5,16(sp)
ffffffffc0202174:	6762                	ld	a4,24(sp)
ffffffffc0202176:	078e                	slli	a5,a5,0x3
ffffffffc0202178:	97ba                	add	a5,a5,a4
ffffffffc020217a:	639c                	ld	a5,0(a5)
ffffffffc020217c:	0017f713          	andi	a4,a5,1
ffffffffc0202180:	d765                	beqz	a4,ffffffffc0202168 <print_pgdir+0x4e>
    if (PPN(pa) >= npage)
ffffffffc0202182:	000b3703          	ld	a4,0(s6)
    return pa2page(PDE_ADDR(pde));
ffffffffc0202186:	078a                	slli	a5,a5,0x2
ffffffffc0202188:	83b1                	srli	a5,a5,0xc
    if (PPN(pa) >= npage)
ffffffffc020218a:	14e7f563          	bgeu	a5,a4,ffffffffc02022d4 <print_pgdir+0x1ba>
    return KADDR(page2pa(page));
ffffffffc020218e:	0147f633          	and	a2,a5,s4
    return page2ppn(page) << PGSHIFT;
ffffffffc0202192:	00c79693          	slli	a3,a5,0xc
    return KADDR(page2pa(page));
ffffffffc0202196:	14e67263          	bgeu	a2,a4,ffffffffc02022da <print_pgdir+0x1c0>
ffffffffc020219a:	000a3b97          	auipc	s7,0xa3
ffffffffc020219e:	8ceb8b93          	addi	s7,s7,-1842 # ffffffffc02a4a68 <va_pa_offset>
ffffffffc02021a2:	000bb803          	ld	a6,0(s7)
ffffffffc02021a6:	67c2                	ld	a5,16(sp)
ffffffffc02021a8:	6985                	lui	s3,0x1
ffffffffc02021aa:	01068d33          	add	s10,a3,a6
        pde_t *dir = page2kva(pde2page(root[i]));
        for (size_t j = 0; j < NPTEENTRY; j++) {
ffffffffc02021ae:	07fa                	slli	a5,a5,0x1e
ffffffffc02021b0:	41a00ab3          	neg	s5,s10
ffffffffc02021b4:	e03e                	sd	a5,0(sp)
ffffffffc02021b6:	012a9793          	slli	a5,s5,0x12
ffffffffc02021ba:	99ea                	add	s3,s3,s10
ffffffffc02021bc:	e43e                	sd	a5,8(sp)
    str[0] = (perm & PTE_U) ? 'u' : '-';
ffffffffc02021be:	000a3d97          	auipc	s11,0xa3
ffffffffc02021c2:	86ad8d93          	addi	s11,s11,-1942 # ffffffffc02a4a28 <str.1927>
ffffffffc02021c6:	a021                	j	ffffffffc02021ce <print_pgdir+0xb4>
        for (size_t j = 0; j < NPTEENTRY; j++) {
ffffffffc02021c8:	0d21                	addi	s10,s10,8
ffffffffc02021ca:	f9a98fe3          	beq	s3,s10,ffffffffc0202168 <print_pgdir+0x4e>
            if (!(dir[j] & PTE_V)) continue;
ffffffffc02021ce:	000d3783          	ld	a5,0(s10)
ffffffffc02021d2:	0017f713          	andi	a4,a5,1
ffffffffc02021d6:	db6d                	beqz	a4,ffffffffc02021c8 <print_pgdir+0xae>
    if (PPN(pa) >= npage)
ffffffffc02021d8:	000b3703          	ld	a4,0(s6)
    return pa2page(PDE_ADDR(pde));
ffffffffc02021dc:	00279413          	slli	s0,a5,0x2
ffffffffc02021e0:	8031                	srli	s0,s0,0xc
    if (PPN(pa) >= npage)
ffffffffc02021e2:	10e47863          	bgeu	s0,a4,ffffffffc02022f2 <print_pgdir+0x1d8>
    return page - pages + nbase;
ffffffffc02021e6:	fff807b7          	lui	a5,0xfff80
ffffffffc02021ea:	943e                	add	s0,s0,a5
ffffffffc02021ec:	000807b7          	lui	a5,0x80
ffffffffc02021f0:	943e                	add	s0,s0,a5
    return KADDR(page2pa(page));
ffffffffc02021f2:	014477b3          	and	a5,s0,s4
    return page2ppn(page) << PGSHIFT;
ffffffffc02021f6:	0432                	slli	s0,s0,0xc
    return KADDR(page2pa(page));
ffffffffc02021f8:	0ee7f063          	bgeu	a5,a4,ffffffffc02022d8 <print_pgdir+0x1be>
ffffffffc02021fc:	000bb783          	ld	a5,0(s7)
            pte_t *pt = page2kva(pde2page(dir[j]));
            size_t lo, hi = 0;
            int perm;
            while ((perm = get_pgtable_items(0, NPTEENTRY, hi, pt, &lo, &hi))) {
                uintptr_t base = PGADDR(i, j, 0, 0);
ffffffffc0202200:	6722                	ld	a4,8(sp)
ffffffffc0202202:	012d1893          	slli	a7,s10,0x12
ffffffffc0202206:	943e                	add	s0,s0,a5
ffffffffc0202208:	6782                	ld	a5,0(sp)
ffffffffc020220a:	98ba                	add	a7,a7,a4
            size_t lo, hi = 0;
ffffffffc020220c:	4c81                	li	s9,0
                uintptr_t base = PGADDR(i, j, 0, 0);
ffffffffc020220e:	00f8eab3          	or	s5,a7,a5
    while (start < right && !(table[start] & PTE_V))
ffffffffc0202212:	1ff00c13          	li	s8,511
    str[1] = 'r';
ffffffffc0202216:	07200913          	li	s2,114
    while (start < right && !(table[start] & PTE_V))
ffffffffc020221a:	003c9713          	slli	a4,s9,0x3
ffffffffc020221e:	9722                	add	a4,a4,s0
ffffffffc0202220:	a021                	j	ffffffffc0202228 <print_pgdir+0x10e>
ffffffffc0202222:	0721                	addi	a4,a4,8
ffffffffc0202224:	fb9c62e3          	bltu	s8,s9,ffffffffc02021c8 <print_pgdir+0xae>
ffffffffc0202228:	6310                	ld	a2,0(a4)
ffffffffc020222a:	85e6                	mv	a1,s9
ffffffffc020222c:	0c85                	addi	s9,s9,1
ffffffffc020222e:	00167513          	andi	a0,a2,1
ffffffffc0202232:	d965                	beqz	a0,ffffffffc0202222 <print_pgdir+0x108>
        int perm = (table[start++] & PTE_USER);
ffffffffc0202234:	00060e1b          	sext.w	t3,a2
ffffffffc0202238:	8a7d                	andi	a2,a2,31
        while (start < right && (table[start] & PTE_USER) == perm)
ffffffffc020223a:	019c6e63          	bltu	s8,s9,ffffffffc0202256 <print_pgdir+0x13c>
ffffffffc020223e:	003c9513          	slli	a0,s9,0x3
ffffffffc0202242:	9522                	add	a0,a0,s0
ffffffffc0202244:	a029                	j	ffffffffc020224e <print_pgdir+0x134>
            start++;
ffffffffc0202246:	0c85                	addi	s9,s9,1
        while (start < right && (table[start] & PTE_USER) == perm)
ffffffffc0202248:	0521                	addi	a0,a0,8
ffffffffc020224a:	009c8663          	beq	s9,s1,ffffffffc0202256 <print_pgdir+0x13c>
ffffffffc020224e:	6118                	ld	a4,0(a0)
ffffffffc0202250:	8b7d                	andi	a4,a4,31
ffffffffc0202252:	fec70ae3          	beq	a4,a2,ffffffffc0202246 <print_pgdir+0x12c>
            while ((perm = get_pgtable_items(0, NPTEENTRY, hi, pt, &lo, &hi))) {
ffffffffc0202256:	da2d                	beqz	a2,ffffffffc02021c8 <print_pgdir+0xae>
                cprintf("  [%p, %p) %s%c\n", base + lo * PGSIZE, base + hi * PGSIZE,
ffffffffc0202258:	05b2                	slli	a1,a1,0xc
ffffffffc020225a:	00cc9613          	slli	a2,s9,0xc
    str[0] = (perm & PTE_U) ? 'u' : '-';
ffffffffc020225e:	010e7713          	andi	a4,t3,16
                cprintf("  [%p, %p) %s%c\n", base + lo * PGSIZE, base + hi * PGSIZE,
ffffffffc0202262:	95d6                	add	a1,a1,s5
ffffffffc0202264:	9656                	add	a2,a2,s5
    str[0] = (perm & PTE_U) ? 'u' : '-';
ffffffffc0202266:	07500513          	li	a0,117
ffffffffc020226a:	e319                	bnez	a4,ffffffffc0202270 <print_pgdir+0x156>
ffffffffc020226c:	02d00513          	li	a0,45
ffffffffc0202270:	00ad8023          	sb	a0,0(s11)
    str[1] = 'r';
ffffffffc0202274:	012d80a3          	sb	s2,1(s11)
    str[2] = (perm & PTE_W) ? 'w' : '-';
ffffffffc0202278:	004e7713          	andi	a4,t3,4
ffffffffc020227c:	07700513          	li	a0,119
ffffffffc0202280:	e319                	bnez	a4,ffffffffc0202286 <print_pgdir+0x16c>
ffffffffc0202282:	02d00513          	li	a0,45
ffffffffc0202286:	00ad8123          	sb	a0,2(s11)
    str[3] = '\0';
ffffffffc020228a:	000a2797          	auipc	a5,0xa2
ffffffffc020228e:	7a0780a3          	sb	zero,1953(a5) # ffffffffc02a4a2b <str.1927+0x3>
                        perm2str(perm), (perm & PTE_X) ? 'x' : '-');
ffffffffc0202292:	008e7e13          	andi	t3,t3,8
                cprintf("  [%p, %p) %s%c\n", base + lo * PGSIZE, base + hi * PGSIZE,
ffffffffc0202296:	07800713          	li	a4,120
ffffffffc020229a:	000e1463          	bnez	t3,ffffffffc02022a2 <print_pgdir+0x188>
ffffffffc020229e:	02d00713          	li	a4,45
ffffffffc02022a2:	86ee                	mv	a3,s11
ffffffffc02022a4:	00004517          	auipc	a0,0x4
ffffffffc02022a8:	cac50513          	addi	a0,a0,-852 # ffffffffc0205f50 <commands+0xc88>
ffffffffc02022ac:	e35fd0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    if (start >= right)
ffffffffc02022b0:	f79c75e3          	bgeu	s8,s9,ffffffffc020221a <print_pgdir+0x100>
ffffffffc02022b4:	bf11                	j	ffffffffc02021c8 <print_pgdir+0xae>
            }
        }
    }
}
ffffffffc02022b6:	60aa                	ld	ra,136(sp)
ffffffffc02022b8:	640a                	ld	s0,128(sp)
ffffffffc02022ba:	74e6                	ld	s1,120(sp)
ffffffffc02022bc:	7946                	ld	s2,112(sp)
ffffffffc02022be:	79a6                	ld	s3,104(sp)
ffffffffc02022c0:	7a06                	ld	s4,96(sp)
ffffffffc02022c2:	6ae6                	ld	s5,88(sp)
ffffffffc02022c4:	6b46                	ld	s6,80(sp)
ffffffffc02022c6:	6ba6                	ld	s7,72(sp)
ffffffffc02022c8:	6c06                	ld	s8,64(sp)
ffffffffc02022ca:	7ce2                	ld	s9,56(sp)
ffffffffc02022cc:	7d42                	ld	s10,48(sp)
ffffffffc02022ce:	7da2                	ld	s11,40(sp)
ffffffffc02022d0:	6149                	addi	sp,sp,144
ffffffffc02022d2:	8082                	ret
ffffffffc02022d4:	a87fe0ef          	jal	ra,ffffffffc0200d5a <pa2page.part.0>
ffffffffc02022d8:	86a2                	mv	a3,s0
ffffffffc02022da:	00003617          	auipc	a2,0x3
ffffffffc02022de:	57e60613          	addi	a2,a2,1406 # ffffffffc0205858 <commands+0x590>
ffffffffc02022e2:	07100593          	li	a1,113
ffffffffc02022e6:	00003517          	auipc	a0,0x3
ffffffffc02022ea:	56250513          	addi	a0,a0,1378 # ffffffffc0205848 <commands+0x580>
ffffffffc02022ee:	ef1fd0ef          	jal	ra,ffffffffc02001de <__panic>
        panic("pa2page called with invalid pa");
ffffffffc02022f2:	00003617          	auipc	a2,0x3
ffffffffc02022f6:	53660613          	addi	a2,a2,1334 # ffffffffc0205828 <commands+0x560>
ffffffffc02022fa:	06900593          	li	a1,105
ffffffffc02022fe:	00003517          	auipc	a0,0x3
ffffffffc0202302:	54a50513          	addi	a0,a0,1354 # ffffffffc0205848 <commands+0x580>
ffffffffc0202306:	ed9fd0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc020230a <check_vma_overlap.isra.0.part.0>:
    return vma;
}

// check_vma_overlap - check if vma1 overlaps vma2 ?
static inline void
check_vma_overlap(struct vma_struct *prev, struct vma_struct *next)
ffffffffc020230a:	1141                	addi	sp,sp,-16
{
    assert(prev->vm_start < prev->vm_end);
    assert(prev->vm_end <= next->vm_start);
    assert(next->vm_start < next->vm_end);
ffffffffc020230c:	00004697          	auipc	a3,0x4
ffffffffc0202310:	c5c68693          	addi	a3,a3,-932 # ffffffffc0205f68 <commands+0xca0>
ffffffffc0202314:	00003617          	auipc	a2,0x3
ffffffffc0202318:	5ac60613          	addi	a2,a2,1452 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020231c:	07400593          	li	a1,116
ffffffffc0202320:	00004517          	auipc	a0,0x4
ffffffffc0202324:	c6850513          	addi	a0,a0,-920 # ffffffffc0205f88 <commands+0xcc0>
check_vma_overlap(struct vma_struct *prev, struct vma_struct *next)
ffffffffc0202328:	e406                	sd	ra,8(sp)
    assert(next->vm_start < next->vm_end);
ffffffffc020232a:	eb5fd0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc020232e <mm_create>:
{
ffffffffc020232e:	1141                	addi	sp,sp,-16
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc0202330:	04000513          	li	a0,64
{
ffffffffc0202334:	e406                	sd	ra,8(sp)
    struct mm_struct *mm = kmalloc(sizeof(struct mm_struct));
ffffffffc0202336:	113000ef          	jal	ra,ffffffffc0202c48 <kmalloc>
    if (mm != NULL)
ffffffffc020233a:	cd19                	beqz	a0,ffffffffc0202358 <mm_create+0x2a>
 * list_init - initialize a new entry
 * @elm:        new entry to be initialized
 * */
static inline void
list_init(list_entry_t *elm) {
    elm->prev = elm->next = elm;
ffffffffc020233c:	e508                	sd	a0,8(a0)
ffffffffc020233e:	e108                	sd	a0,0(a0)
        mm->mmap_cache = NULL;
ffffffffc0202340:	00053823          	sd	zero,16(a0)
        mm->pgdir = NULL;
ffffffffc0202344:	00053c23          	sd	zero,24(a0)
        mm->map_count = 0;
ffffffffc0202348:	02052023          	sw	zero,32(a0)
        mm->sm_priv = NULL;
ffffffffc020234c:	02053423          	sd	zero,40(a0)
}

static inline void
set_mm_count(struct mm_struct *mm, int val)
{
    mm->mm_count = val;
ffffffffc0202350:	02052823          	sw	zero,48(a0)
typedef volatile bool lock_t;

static inline void
lock_init(lock_t *lock)
{
    *lock = 0;
ffffffffc0202354:	02053c23          	sd	zero,56(a0)
}
ffffffffc0202358:	60a2                	ld	ra,8(sp)
ffffffffc020235a:	0141                	addi	sp,sp,16
ffffffffc020235c:	8082                	ret

ffffffffc020235e <find_vma>:
{
ffffffffc020235e:	86aa                	mv	a3,a0
    if (mm != NULL)
ffffffffc0202360:	c505                	beqz	a0,ffffffffc0202388 <find_vma+0x2a>
        vma = mm->mmap_cache;
ffffffffc0202362:	6908                	ld	a0,16(a0)
        if (!(vma != NULL && vma->vm_start <= addr && vma->vm_end > addr))
ffffffffc0202364:	c501                	beqz	a0,ffffffffc020236c <find_vma+0xe>
ffffffffc0202366:	651c                	ld	a5,8(a0)
ffffffffc0202368:	02f5f263          	bgeu	a1,a5,ffffffffc020238c <find_vma+0x2e>
 * list_next - get the next entry
 * @listelm:    the list head
 **/
static inline list_entry_t *
list_next(list_entry_t *listelm) {
    return listelm->next;
ffffffffc020236c:	669c                	ld	a5,8(a3)
            while ((le = list_next(le)) != list)
ffffffffc020236e:	00f68d63          	beq	a3,a5,ffffffffc0202388 <find_vma+0x2a>
                if (vma->vm_start <= addr && addr < vma->vm_end)
ffffffffc0202372:	fe87b703          	ld	a4,-24(a5)
ffffffffc0202376:	00e5e663          	bltu	a1,a4,ffffffffc0202382 <find_vma+0x24>
ffffffffc020237a:	ff07b703          	ld	a4,-16(a5)
ffffffffc020237e:	00e5ec63          	bltu	a1,a4,ffffffffc0202396 <find_vma+0x38>
ffffffffc0202382:	679c                	ld	a5,8(a5)
            while ((le = list_next(le)) != list)
ffffffffc0202384:	fef697e3          	bne	a3,a5,ffffffffc0202372 <find_vma+0x14>
    struct vma_struct *vma = NULL;
ffffffffc0202388:	4501                	li	a0,0
}
ffffffffc020238a:	8082                	ret
        if (!(vma != NULL && vma->vm_start <= addr && vma->vm_end > addr))
ffffffffc020238c:	691c                	ld	a5,16(a0)
ffffffffc020238e:	fcf5ffe3          	bgeu	a1,a5,ffffffffc020236c <find_vma+0xe>
            mm->mmap_cache = vma;
ffffffffc0202392:	ea88                	sd	a0,16(a3)
ffffffffc0202394:	8082                	ret
                vma = le2vma(le, list_link);
ffffffffc0202396:	fe078513          	addi	a0,a5,-32
            mm->mmap_cache = vma;
ffffffffc020239a:	ea88                	sd	a0,16(a3)
ffffffffc020239c:	8082                	ret

ffffffffc020239e <insert_vma_struct>:
}

// insert_vma_struct -insert vma in mm's list link
void insert_vma_struct(struct mm_struct *mm, struct vma_struct *vma)
{
    assert(vma->vm_start < vma->vm_end);
ffffffffc020239e:	6590                	ld	a2,8(a1)
ffffffffc02023a0:	0105b803          	ld	a6,16(a1)
{
ffffffffc02023a4:	1141                	addi	sp,sp,-16
ffffffffc02023a6:	e406                	sd	ra,8(sp)
ffffffffc02023a8:	87aa                	mv	a5,a0
    assert(vma->vm_start < vma->vm_end);
ffffffffc02023aa:	01066763          	bltu	a2,a6,ffffffffc02023b8 <insert_vma_struct+0x1a>
ffffffffc02023ae:	a085                	j	ffffffffc020240e <insert_vma_struct+0x70>

    list_entry_t *le = list;
    while ((le = list_next(le)) != list)
    {
        struct vma_struct *mmap_prev = le2vma(le, list_link);
        if (mmap_prev->vm_start > vma->vm_start)
ffffffffc02023b0:	fe87b703          	ld	a4,-24(a5)
ffffffffc02023b4:	04e66863          	bltu	a2,a4,ffffffffc0202404 <insert_vma_struct+0x66>
ffffffffc02023b8:	86be                	mv	a3,a5
ffffffffc02023ba:	679c                	ld	a5,8(a5)
    while ((le = list_next(le)) != list)
ffffffffc02023bc:	fef51ae3          	bne	a0,a5,ffffffffc02023b0 <insert_vma_struct+0x12>
    }

    le_next = list_next(le_prev);

    /* check overlap */
    if (le_prev != list)
ffffffffc02023c0:	02a68463          	beq	a3,a0,ffffffffc02023e8 <insert_vma_struct+0x4a>
    {
        check_vma_overlap(le2vma(le_prev, list_link), vma);
ffffffffc02023c4:	ff06b703          	ld	a4,-16(a3)
    assert(prev->vm_start < prev->vm_end);
ffffffffc02023c8:	fe86b883          	ld	a7,-24(a3)
ffffffffc02023cc:	08e8f163          	bgeu	a7,a4,ffffffffc020244e <insert_vma_struct+0xb0>
    assert(prev->vm_end <= next->vm_start);
ffffffffc02023d0:	04e66f63          	bltu	a2,a4,ffffffffc020242e <insert_vma_struct+0x90>
    }
    if (le_next != list)
ffffffffc02023d4:	00f50a63          	beq	a0,a5,ffffffffc02023e8 <insert_vma_struct+0x4a>
ffffffffc02023d8:	fe87b703          	ld	a4,-24(a5)
    assert(prev->vm_end <= next->vm_start);
ffffffffc02023dc:	05076963          	bltu	a4,a6,ffffffffc020242e <insert_vma_struct+0x90>
    assert(next->vm_start < next->vm_end);
ffffffffc02023e0:	ff07b603          	ld	a2,-16(a5)
ffffffffc02023e4:	02c77363          	bgeu	a4,a2,ffffffffc020240a <insert_vma_struct+0x6c>
    }

    vma->vm_mm = mm;
    list_add_after(le_prev, &(vma->list_link));

    mm->map_count++;
ffffffffc02023e8:	5118                	lw	a4,32(a0)
    vma->vm_mm = mm;
ffffffffc02023ea:	e188                	sd	a0,0(a1)
    list_add_after(le_prev, &(vma->list_link));
ffffffffc02023ec:	02058613          	addi	a2,a1,32
 * This is only for internal list manipulation where we know
 * the prev/next entries already!
 * */
static inline void
__list_add(list_entry_t *elm, list_entry_t *prev, list_entry_t *next) {
    prev->next = next->prev = elm;
ffffffffc02023f0:	e390                	sd	a2,0(a5)
ffffffffc02023f2:	e690                	sd	a2,8(a3)
}
ffffffffc02023f4:	60a2                	ld	ra,8(sp)
    elm->next = next;
ffffffffc02023f6:	f59c                	sd	a5,40(a1)
    elm->prev = prev;
ffffffffc02023f8:	f194                	sd	a3,32(a1)
    mm->map_count++;
ffffffffc02023fa:	0017079b          	addiw	a5,a4,1
ffffffffc02023fe:	d11c                	sw	a5,32(a0)
}
ffffffffc0202400:	0141                	addi	sp,sp,16
ffffffffc0202402:	8082                	ret
    if (le_prev != list)
ffffffffc0202404:	fca690e3          	bne	a3,a0,ffffffffc02023c4 <insert_vma_struct+0x26>
ffffffffc0202408:	bfd1                	j	ffffffffc02023dc <insert_vma_struct+0x3e>
ffffffffc020240a:	f01ff0ef          	jal	ra,ffffffffc020230a <check_vma_overlap.isra.0.part.0>
    assert(vma->vm_start < vma->vm_end);
ffffffffc020240e:	00004697          	auipc	a3,0x4
ffffffffc0202412:	b8a68693          	addi	a3,a3,-1142 # ffffffffc0205f98 <commands+0xcd0>
ffffffffc0202416:	00003617          	auipc	a2,0x3
ffffffffc020241a:	4aa60613          	addi	a2,a2,1194 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020241e:	07a00593          	li	a1,122
ffffffffc0202422:	00004517          	auipc	a0,0x4
ffffffffc0202426:	b6650513          	addi	a0,a0,-1178 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc020242a:	db5fd0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(prev->vm_end <= next->vm_start);
ffffffffc020242e:	00004697          	auipc	a3,0x4
ffffffffc0202432:	baa68693          	addi	a3,a3,-1110 # ffffffffc0205fd8 <commands+0xd10>
ffffffffc0202436:	00003617          	auipc	a2,0x3
ffffffffc020243a:	48a60613          	addi	a2,a2,1162 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020243e:	07300593          	li	a1,115
ffffffffc0202442:	00004517          	auipc	a0,0x4
ffffffffc0202446:	b4650513          	addi	a0,a0,-1210 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc020244a:	d95fd0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(prev->vm_start < prev->vm_end);
ffffffffc020244e:	00004697          	auipc	a3,0x4
ffffffffc0202452:	b6a68693          	addi	a3,a3,-1174 # ffffffffc0205fb8 <commands+0xcf0>
ffffffffc0202456:	00003617          	auipc	a2,0x3
ffffffffc020245a:	46a60613          	addi	a2,a2,1130 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020245e:	07200593          	li	a1,114
ffffffffc0202462:	00004517          	auipc	a0,0x4
ffffffffc0202466:	b2650513          	addi	a0,a0,-1242 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc020246a:	d75fd0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc020246e <mm_destroy>:

// mm_destroy - free mm and mm internal fields
void mm_destroy(struct mm_struct *mm)
{
    assert(mm_count(mm) == 0);
ffffffffc020246e:	591c                	lw	a5,48(a0)
{
ffffffffc0202470:	1141                	addi	sp,sp,-16
ffffffffc0202472:	e406                	sd	ra,8(sp)
ffffffffc0202474:	e022                	sd	s0,0(sp)
    assert(mm_count(mm) == 0);
ffffffffc0202476:	e78d                	bnez	a5,ffffffffc02024a0 <mm_destroy+0x32>
ffffffffc0202478:	842a                	mv	s0,a0
    return listelm->next;
ffffffffc020247a:	6508                	ld	a0,8(a0)

    list_entry_t *list = &(mm->mmap_list), *le;
    while ((le = list_next(list)) != list)
ffffffffc020247c:	00a40c63          	beq	s0,a0,ffffffffc0202494 <mm_destroy+0x26>
    __list_del(listelm->prev, listelm->next);
ffffffffc0202480:	6118                	ld	a4,0(a0)
ffffffffc0202482:	651c                	ld	a5,8(a0)
    {
        list_del(le);
        kfree(le2vma(le, list_link)); // kfree vma
ffffffffc0202484:	1501                	addi	a0,a0,-32
 * This is only for internal list manipulation where we know
 * the prev/next entries already!
 * */
static inline void
__list_del(list_entry_t *prev, list_entry_t *next) {
    prev->next = next;
ffffffffc0202486:	e71c                	sd	a5,8(a4)
    next->prev = prev;
ffffffffc0202488:	e398                	sd	a4,0(a5)
ffffffffc020248a:	06f000ef          	jal	ra,ffffffffc0202cf8 <kfree>
    return listelm->next;
ffffffffc020248e:	6408                	ld	a0,8(s0)
    while ((le = list_next(list)) != list)
ffffffffc0202490:	fea418e3          	bne	s0,a0,ffffffffc0202480 <mm_destroy+0x12>
    }
    kfree(mm); // kfree mm
ffffffffc0202494:	8522                	mv	a0,s0
    mm = NULL;
}
ffffffffc0202496:	6402                	ld	s0,0(sp)
ffffffffc0202498:	60a2                	ld	ra,8(sp)
ffffffffc020249a:	0141                	addi	sp,sp,16
    kfree(mm); // kfree mm
ffffffffc020249c:	05d0006f          	j	ffffffffc0202cf8 <kfree>
    assert(mm_count(mm) == 0);
ffffffffc02024a0:	00004697          	auipc	a3,0x4
ffffffffc02024a4:	b5868693          	addi	a3,a3,-1192 # ffffffffc0205ff8 <commands+0xd30>
ffffffffc02024a8:	00003617          	auipc	a2,0x3
ffffffffc02024ac:	41860613          	addi	a2,a2,1048 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02024b0:	09e00593          	li	a1,158
ffffffffc02024b4:	00004517          	auipc	a0,0x4
ffffffffc02024b8:	ad450513          	addi	a0,a0,-1324 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc02024bc:	d23fd0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc02024c0 <mm_map>:

int mm_map(struct mm_struct *mm, uintptr_t addr, size_t len, uint32_t vm_flags,
           struct vma_struct **vma_store)
{
ffffffffc02024c0:	7139                	addi	sp,sp,-64
ffffffffc02024c2:	f822                	sd	s0,48(sp)
    uintptr_t start = ROUNDDOWN(addr, PGSIZE), end = ROUNDUP(addr + len, PGSIZE);
ffffffffc02024c4:	6405                	lui	s0,0x1
ffffffffc02024c6:	147d                	addi	s0,s0,-1
ffffffffc02024c8:	77fd                	lui	a5,0xfffff
ffffffffc02024ca:	9622                	add	a2,a2,s0
ffffffffc02024cc:	962e                	add	a2,a2,a1
{
ffffffffc02024ce:	f426                	sd	s1,40(sp)
ffffffffc02024d0:	fc06                	sd	ra,56(sp)
    uintptr_t start = ROUNDDOWN(addr, PGSIZE), end = ROUNDUP(addr + len, PGSIZE);
ffffffffc02024d2:	00f5f4b3          	and	s1,a1,a5
{
ffffffffc02024d6:	f04a                	sd	s2,32(sp)
ffffffffc02024d8:	ec4e                	sd	s3,24(sp)
ffffffffc02024da:	e852                	sd	s4,16(sp)
ffffffffc02024dc:	e456                	sd	s5,8(sp)
    if (!USER_ACCESS(start, end))
ffffffffc02024de:	002005b7          	lui	a1,0x200
ffffffffc02024e2:	00f67433          	and	s0,a2,a5
ffffffffc02024e6:	06b4e363          	bltu	s1,a1,ffffffffc020254c <mm_map+0x8c>
ffffffffc02024ea:	0684f163          	bgeu	s1,s0,ffffffffc020254c <mm_map+0x8c>
ffffffffc02024ee:	4785                	li	a5,1
ffffffffc02024f0:	07fe                	slli	a5,a5,0x1f
ffffffffc02024f2:	0487ed63          	bltu	a5,s0,ffffffffc020254c <mm_map+0x8c>
ffffffffc02024f6:	89aa                	mv	s3,a0
    {
        return -E_INVAL;
    }

    assert(mm != NULL);
ffffffffc02024f8:	cd21                	beqz	a0,ffffffffc0202550 <mm_map+0x90>

    int ret = -E_INVAL;

    struct vma_struct *vma;
    if ((vma = find_vma(mm, start)) != NULL && end > vma->vm_start)
ffffffffc02024fa:	85a6                	mv	a1,s1
ffffffffc02024fc:	8ab6                	mv	s5,a3
ffffffffc02024fe:	8a3a                	mv	s4,a4
ffffffffc0202500:	e5fff0ef          	jal	ra,ffffffffc020235e <find_vma>
ffffffffc0202504:	c501                	beqz	a0,ffffffffc020250c <mm_map+0x4c>
ffffffffc0202506:	651c                	ld	a5,8(a0)
ffffffffc0202508:	0487e263          	bltu	a5,s0,ffffffffc020254c <mm_map+0x8c>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc020250c:	03000513          	li	a0,48
ffffffffc0202510:	738000ef          	jal	ra,ffffffffc0202c48 <kmalloc>
ffffffffc0202514:	892a                	mv	s2,a0
    {
        goto out;
    }
    ret = -E_NO_MEM;
ffffffffc0202516:	5571                	li	a0,-4
    if (vma != NULL)
ffffffffc0202518:	02090163          	beqz	s2,ffffffffc020253a <mm_map+0x7a>

    if ((vma = vma_create(start, end, vm_flags)) == NULL)
    {
        goto out;
    }
    insert_vma_struct(mm, vma);
ffffffffc020251c:	854e                	mv	a0,s3
        vma->vm_start = vm_start;
ffffffffc020251e:	00993423          	sd	s1,8(s2)
        vma->vm_end = vm_end;
ffffffffc0202522:	00893823          	sd	s0,16(s2)
        vma->vm_flags = vm_flags;
ffffffffc0202526:	01592c23          	sw	s5,24(s2)
    insert_vma_struct(mm, vma);
ffffffffc020252a:	85ca                	mv	a1,s2
ffffffffc020252c:	e73ff0ef          	jal	ra,ffffffffc020239e <insert_vma_struct>
    if (vma_store != NULL)
    {
        *vma_store = vma;
    }
    ret = 0;
ffffffffc0202530:	4501                	li	a0,0
    if (vma_store != NULL)
ffffffffc0202532:	000a0463          	beqz	s4,ffffffffc020253a <mm_map+0x7a>
        *vma_store = vma;
ffffffffc0202536:	012a3023          	sd	s2,0(s4) # 1000 <_binary_obj___user_faultread_out_size-0x86b8>

out:
    return ret;
}
ffffffffc020253a:	70e2                	ld	ra,56(sp)
ffffffffc020253c:	7442                	ld	s0,48(sp)
ffffffffc020253e:	74a2                	ld	s1,40(sp)
ffffffffc0202540:	7902                	ld	s2,32(sp)
ffffffffc0202542:	69e2                	ld	s3,24(sp)
ffffffffc0202544:	6a42                	ld	s4,16(sp)
ffffffffc0202546:	6aa2                	ld	s5,8(sp)
ffffffffc0202548:	6121                	addi	sp,sp,64
ffffffffc020254a:	8082                	ret
        return -E_INVAL;
ffffffffc020254c:	5575                	li	a0,-3
ffffffffc020254e:	b7f5                	j	ffffffffc020253a <mm_map+0x7a>
    assert(mm != NULL);
ffffffffc0202550:	00004697          	auipc	a3,0x4
ffffffffc0202554:	ac068693          	addi	a3,a3,-1344 # ffffffffc0206010 <commands+0xd48>
ffffffffc0202558:	00003617          	auipc	a2,0x3
ffffffffc020255c:	36860613          	addi	a2,a2,872 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0202560:	0b300593          	li	a1,179
ffffffffc0202564:	00004517          	auipc	a0,0x4
ffffffffc0202568:	a2450513          	addi	a0,a0,-1500 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc020256c:	c73fd0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0202570 <dup_mmap>:

//lab5 function3 2413633
int dup_mmap(struct mm_struct *to, struct mm_struct *from)
{
ffffffffc0202570:	7139                	addi	sp,sp,-64
ffffffffc0202572:	f822                	sd	s0,48(sp)
    return listelm->prev;
ffffffffc0202574:	6180                	ld	s0,0(a1)
ffffffffc0202576:	fc06                	sd	ra,56(sp)
ffffffffc0202578:	f426                	sd	s1,40(sp)
ffffffffc020257a:	f04a                	sd	s2,32(sp)
ffffffffc020257c:	ec4e                	sd	s3,24(sp)
ffffffffc020257e:	e852                	sd	s4,16(sp)
ffffffffc0202580:	e456                	sd	s5,8(sp)
    // 1. 获取父进程 (from) 的 VMA 链表头
    list_entry_t *head = &from->mmap_list;

    // 2. 遍历父进程 mmap_list 链表中的每一个 VMA 节点
    for (list_entry_t *p = list_prev(head); p != head; p = list_prev(p)) {
ffffffffc0202582:	06858363          	beq	a1,s0,ffffffffc02025e8 <dup_mmap+0x78>
ffffffffc0202586:	84ae                	mv	s1,a1
ffffffffc0202588:	892a                	mv	s2,a0
ffffffffc020258a:	a03d                	j	ffffffffc02025b8 <dup_mmap+0x48>
        vma->vm_start = vm_start;
ffffffffc020258c:	0157b423          	sd	s5,8(a5) # fffffffffffff008 <end+0x3fd5a560>
        vma->vm_end = vm_end;
ffffffffc0202590:	0147b823          	sd	s4,16(a5)
        vma->vm_flags = vm_flags;
ffffffffc0202594:	0137ac23          	sw	s3,24(a5)
        // 3. 为子进程 (to) 创建一个完全相同的 VMA
        struct vma_struct *copy = vma_create(vma->vm_start, vma->vm_end, vma->vm_flags);
        if (copy == NULL) return -E_NO_MEM;

        // 4. 将新创建的 VMA 节点插入到子进程 (to) 的 mmap_list 链表中
        insert_vma_struct(to, copy);
ffffffffc0202598:	e07ff0ef          	jal	ra,ffffffffc020239e <insert_vma_struct>

        // 5. 复制 VMA 范围内映射的物理页；share = 0 → 深拷贝
        int ret = copy_range(to->pgdir, from->pgdir, vma->vm_start, vma->vm_end, 0);
ffffffffc020259c:	ff043683          	ld	a3,-16(s0) # ff0 <_binary_obj___user_faultread_out_size-0x86c8>
ffffffffc02025a0:	fe843603          	ld	a2,-24(s0)
ffffffffc02025a4:	6c8c                	ld	a1,24(s1)
ffffffffc02025a6:	01893503          	ld	a0,24(s2)
ffffffffc02025aa:	4701                	li	a4,0
ffffffffc02025ac:	ecdfe0ef          	jal	ra,ffffffffc0201478 <copy_range>
        if (ret != 0) return ret;
ffffffffc02025b0:	e11d                	bnez	a0,ffffffffc02025d6 <dup_mmap+0x66>
ffffffffc02025b2:	6000                	ld	s0,0(s0)
    for (list_entry_t *p = list_prev(head); p != head; p = list_prev(p)) {
ffffffffc02025b4:	02848a63          	beq	s1,s0,ffffffffc02025e8 <dup_mmap+0x78>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc02025b8:	03000513          	li	a0,48
        struct vma_struct *copy = vma_create(vma->vm_start, vma->vm_end, vma->vm_flags);
ffffffffc02025bc:	fe843a83          	ld	s5,-24(s0)
ffffffffc02025c0:	ff043a03          	ld	s4,-16(s0)
ffffffffc02025c4:	ff842983          	lw	s3,-8(s0)
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc02025c8:	680000ef          	jal	ra,ffffffffc0202c48 <kmalloc>
ffffffffc02025cc:	87aa                	mv	a5,a0
        insert_vma_struct(to, copy);
ffffffffc02025ce:	85be                	mv	a1,a5
ffffffffc02025d0:	854a                	mv	a0,s2
    if (vma != NULL)
ffffffffc02025d2:	ffcd                	bnez	a5,ffffffffc020258c <dup_mmap+0x1c>
        if (copy == NULL) return -E_NO_MEM;
ffffffffc02025d4:	5571                	li	a0,-4
    }
    return 0;
}
ffffffffc02025d6:	70e2                	ld	ra,56(sp)
ffffffffc02025d8:	7442                	ld	s0,48(sp)
ffffffffc02025da:	74a2                	ld	s1,40(sp)
ffffffffc02025dc:	7902                	ld	s2,32(sp)
ffffffffc02025de:	69e2                	ld	s3,24(sp)
ffffffffc02025e0:	6a42                	ld	s4,16(sp)
ffffffffc02025e2:	6aa2                	ld	s5,8(sp)
ffffffffc02025e4:	6121                	addi	sp,sp,64
ffffffffc02025e6:	8082                	ret
    return 0;
ffffffffc02025e8:	4501                	li	a0,0
ffffffffc02025ea:	b7f5                	j	ffffffffc02025d6 <dup_mmap+0x66>

ffffffffc02025ec <exit_mmap>:



void exit_mmap(struct mm_struct *mm)
{
ffffffffc02025ec:	1101                	addi	sp,sp,-32
ffffffffc02025ee:	ec06                	sd	ra,24(sp)
ffffffffc02025f0:	e822                	sd	s0,16(sp)
ffffffffc02025f2:	e426                	sd	s1,8(sp)
ffffffffc02025f4:	e04a                	sd	s2,0(sp)
    assert(mm != NULL && mm_count(mm) == 0);
ffffffffc02025f6:	c531                	beqz	a0,ffffffffc0202642 <exit_mmap+0x56>
ffffffffc02025f8:	591c                	lw	a5,48(a0)
ffffffffc02025fa:	84aa                	mv	s1,a0
ffffffffc02025fc:	e3b9                	bnez	a5,ffffffffc0202642 <exit_mmap+0x56>
    return listelm->next;
ffffffffc02025fe:	6500                	ld	s0,8(a0)
    pde_t *pgdir = mm->pgdir;
ffffffffc0202600:	01853903          	ld	s2,24(a0)
    list_entry_t *list = &(mm->mmap_list), *le = list;
    while ((le = list_next(le)) != list)
ffffffffc0202604:	02850663          	beq	a0,s0,ffffffffc0202630 <exit_mmap+0x44>
    {
        struct vma_struct *vma = le2vma(le, list_link);
        unmap_range(pgdir, vma->vm_start, vma->vm_end);
ffffffffc0202608:	ff043603          	ld	a2,-16(s0)
ffffffffc020260c:	fe843583          	ld	a1,-24(s0)
ffffffffc0202610:	854a                	mv	a0,s2
ffffffffc0202612:	a47fe0ef          	jal	ra,ffffffffc0201058 <unmap_range>
ffffffffc0202616:	6400                	ld	s0,8(s0)
    while ((le = list_next(le)) != list)
ffffffffc0202618:	fe8498e3          	bne	s1,s0,ffffffffc0202608 <exit_mmap+0x1c>
ffffffffc020261c:	6400                	ld	s0,8(s0)
    }
    while ((le = list_next(le)) != list)
ffffffffc020261e:	00848c63          	beq	s1,s0,ffffffffc0202636 <exit_mmap+0x4a>
    {
        struct vma_struct *vma = le2vma(le, list_link);
        exit_range(pgdir, vma->vm_start, vma->vm_end);
ffffffffc0202622:	ff043603          	ld	a2,-16(s0)
ffffffffc0202626:	fe843583          	ld	a1,-24(s0)
ffffffffc020262a:	854a                	mv	a0,s2
ffffffffc020262c:	b43fe0ef          	jal	ra,ffffffffc020116e <exit_range>
ffffffffc0202630:	6400                	ld	s0,8(s0)
    while ((le = list_next(le)) != list)
ffffffffc0202632:	fe8498e3          	bne	s1,s0,ffffffffc0202622 <exit_mmap+0x36>
    }
}
ffffffffc0202636:	60e2                	ld	ra,24(sp)
ffffffffc0202638:	6442                	ld	s0,16(sp)
ffffffffc020263a:	64a2                	ld	s1,8(sp)
ffffffffc020263c:	6902                	ld	s2,0(sp)
ffffffffc020263e:	6105                	addi	sp,sp,32
ffffffffc0202640:	8082                	ret
    assert(mm != NULL && mm_count(mm) == 0);
ffffffffc0202642:	00004697          	auipc	a3,0x4
ffffffffc0202646:	9de68693          	addi	a3,a3,-1570 # ffffffffc0206020 <commands+0xd58>
ffffffffc020264a:	00003617          	auipc	a2,0x3
ffffffffc020264e:	27660613          	addi	a2,a2,630 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0202652:	0ea00593          	li	a1,234
ffffffffc0202656:	00004517          	auipc	a0,0x4
ffffffffc020265a:	93250513          	addi	a0,a0,-1742 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc020265e:	b81fd0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0202662 <vmm_init>:
}

// vmm_init - initialize virtual memory management
//          - now just call check_vmm to check correctness of vmm
void vmm_init(void)
{
ffffffffc0202662:	7139                	addi	sp,sp,-64
ffffffffc0202664:	f822                	sd	s0,48(sp)
ffffffffc0202666:	f426                	sd	s1,40(sp)
ffffffffc0202668:	fc06                	sd	ra,56(sp)
ffffffffc020266a:	f04a                	sd	s2,32(sp)
ffffffffc020266c:	ec4e                	sd	s3,24(sp)
ffffffffc020266e:	e852                	sd	s4,16(sp)
ffffffffc0202670:	e456                	sd	s5,8(sp)
static void
check_vma_struct(void)
{
    // size_t nr_free_pages_store = nr_free_pages();

    struct mm_struct *mm = mm_create();
ffffffffc0202672:	cbdff0ef          	jal	ra,ffffffffc020232e <mm_create>
    assert(mm != NULL);
ffffffffc0202676:	842a                	mv	s0,a0
ffffffffc0202678:	03200493          	li	s1,50
ffffffffc020267c:	e919                	bnez	a0,ffffffffc0202692 <vmm_init+0x30>
ffffffffc020267e:	a4d9                	j	ffffffffc0202944 <vmm_init+0x2e2>
        vma->vm_start = vm_start;
ffffffffc0202680:	e504                	sd	s1,8(a0)
        vma->vm_end = vm_end;
ffffffffc0202682:	e91c                	sd	a5,16(a0)
        vma->vm_flags = vm_flags;
ffffffffc0202684:	00052c23          	sw	zero,24(a0)
    int i;
    for (i = step1; i >= 1; i--)
    {
        struct vma_struct *vma = vma_create(i * 5, i * 5 + 2, 0);
        assert(vma != NULL);
        insert_vma_struct(mm, vma);
ffffffffc0202688:	14ed                	addi	s1,s1,-5
ffffffffc020268a:	8522                	mv	a0,s0
ffffffffc020268c:	d13ff0ef          	jal	ra,ffffffffc020239e <insert_vma_struct>
    for (i = step1; i >= 1; i--)
ffffffffc0202690:	c88d                	beqz	s1,ffffffffc02026c2 <vmm_init+0x60>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc0202692:	03000513          	li	a0,48
ffffffffc0202696:	5b2000ef          	jal	ra,ffffffffc0202c48 <kmalloc>
ffffffffc020269a:	85aa                	mv	a1,a0
ffffffffc020269c:	00248793          	addi	a5,s1,2
    if (vma != NULL)
ffffffffc02026a0:	f165                	bnez	a0,ffffffffc0202680 <vmm_init+0x1e>
        assert(vma != NULL);
ffffffffc02026a2:	00004697          	auipc	a3,0x4
ffffffffc02026a6:	b1668693          	addi	a3,a3,-1258 # ffffffffc02061b8 <commands+0xef0>
ffffffffc02026aa:	00003617          	auipc	a2,0x3
ffffffffc02026ae:	21660613          	addi	a2,a2,534 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02026b2:	12e00593          	li	a1,302
ffffffffc02026b6:	00004517          	auipc	a0,0x4
ffffffffc02026ba:	8d250513          	addi	a0,a0,-1838 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc02026be:	b21fd0ef          	jal	ra,ffffffffc02001de <__panic>
ffffffffc02026c2:	03700493          	li	s1,55
    }

    for (i = step1 + 1; i <= step2; i++)
ffffffffc02026c6:	1f900913          	li	s2,505
ffffffffc02026ca:	a819                	j	ffffffffc02026e0 <vmm_init+0x7e>
        vma->vm_start = vm_start;
ffffffffc02026cc:	e504                	sd	s1,8(a0)
        vma->vm_end = vm_end;
ffffffffc02026ce:	e91c                	sd	a5,16(a0)
        vma->vm_flags = vm_flags;
ffffffffc02026d0:	00052c23          	sw	zero,24(a0)
    {
        struct vma_struct *vma = vma_create(i * 5, i * 5 + 2, 0);
        assert(vma != NULL);
        insert_vma_struct(mm, vma);
ffffffffc02026d4:	0495                	addi	s1,s1,5
ffffffffc02026d6:	8522                	mv	a0,s0
ffffffffc02026d8:	cc7ff0ef          	jal	ra,ffffffffc020239e <insert_vma_struct>
    for (i = step1 + 1; i <= step2; i++)
ffffffffc02026dc:	03248a63          	beq	s1,s2,ffffffffc0202710 <vmm_init+0xae>
    struct vma_struct *vma = kmalloc(sizeof(struct vma_struct));
ffffffffc02026e0:	03000513          	li	a0,48
ffffffffc02026e4:	564000ef          	jal	ra,ffffffffc0202c48 <kmalloc>
ffffffffc02026e8:	85aa                	mv	a1,a0
ffffffffc02026ea:	00248793          	addi	a5,s1,2
    if (vma != NULL)
ffffffffc02026ee:	fd79                	bnez	a0,ffffffffc02026cc <vmm_init+0x6a>
        assert(vma != NULL);
ffffffffc02026f0:	00004697          	auipc	a3,0x4
ffffffffc02026f4:	ac868693          	addi	a3,a3,-1336 # ffffffffc02061b8 <commands+0xef0>
ffffffffc02026f8:	00003617          	auipc	a2,0x3
ffffffffc02026fc:	1c860613          	addi	a2,a2,456 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0202700:	13500593          	li	a1,309
ffffffffc0202704:	00004517          	auipc	a0,0x4
ffffffffc0202708:	88450513          	addi	a0,a0,-1916 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc020270c:	ad3fd0ef          	jal	ra,ffffffffc02001de <__panic>
ffffffffc0202710:	6418                	ld	a4,8(s0)
ffffffffc0202712:	479d                	li	a5,7
    }

    list_entry_t *le = list_next(&(mm->mmap_list));

    for (i = 1; i <= step2; i++)
ffffffffc0202714:	1fb00593          	li	a1,507
    {
        assert(le != &(mm->mmap_list));
ffffffffc0202718:	16e40663          	beq	s0,a4,ffffffffc0202884 <vmm_init+0x222>
        struct vma_struct *mmap = le2vma(le, list_link);
        assert(mmap->vm_start == i * 5 && mmap->vm_end == i * 5 + 2);
ffffffffc020271c:	fe873603          	ld	a2,-24(a4) # 7ffe8 <_binary_obj___user_exit_out_size+0x753b0>
ffffffffc0202720:	ffe78693          	addi	a3,a5,-2
ffffffffc0202724:	10d61063          	bne	a2,a3,ffffffffc0202824 <vmm_init+0x1c2>
ffffffffc0202728:	ff073683          	ld	a3,-16(a4)
ffffffffc020272c:	0ef69c63          	bne	a3,a5,ffffffffc0202824 <vmm_init+0x1c2>
ffffffffc0202730:	0795                	addi	a5,a5,5
ffffffffc0202732:	6718                	ld	a4,8(a4)
    for (i = 1; i <= step2; i++)
ffffffffc0202734:	feb792e3          	bne	a5,a1,ffffffffc0202718 <vmm_init+0xb6>
ffffffffc0202738:	4a1d                	li	s4,7
ffffffffc020273a:	4495                	li	s1,5
        le = list_next(le);
    }

    for (i = 5; i <= 5 * step2; i += 5)
ffffffffc020273c:	1f900a93          	li	s5,505
    {
        struct vma_struct *vma1 = find_vma(mm, i);
ffffffffc0202740:	85a6                	mv	a1,s1
ffffffffc0202742:	8522                	mv	a0,s0
ffffffffc0202744:	c1bff0ef          	jal	ra,ffffffffc020235e <find_vma>
ffffffffc0202748:	89aa                	mv	s3,a0
        assert(vma1 != NULL);
ffffffffc020274a:	18050d63          	beqz	a0,ffffffffc02028e4 <vmm_init+0x282>
        struct vma_struct *vma2 = find_vma(mm, i + 1);
ffffffffc020274e:	00148593          	addi	a1,s1,1
ffffffffc0202752:	8522                	mv	a0,s0
ffffffffc0202754:	c0bff0ef          	jal	ra,ffffffffc020235e <find_vma>
ffffffffc0202758:	892a                	mv	s2,a0
        assert(vma2 != NULL);
ffffffffc020275a:	1c050563          	beqz	a0,ffffffffc0202924 <vmm_init+0x2c2>
        struct vma_struct *vma3 = find_vma(mm, i + 2);
ffffffffc020275e:	85d2                	mv	a1,s4
ffffffffc0202760:	8522                	mv	a0,s0
ffffffffc0202762:	bfdff0ef          	jal	ra,ffffffffc020235e <find_vma>
        assert(vma3 == NULL);
ffffffffc0202766:	14051f63          	bnez	a0,ffffffffc02028c4 <vmm_init+0x262>
        struct vma_struct *vma4 = find_vma(mm, i + 3);
ffffffffc020276a:	00348593          	addi	a1,s1,3
ffffffffc020276e:	8522                	mv	a0,s0
ffffffffc0202770:	befff0ef          	jal	ra,ffffffffc020235e <find_vma>
        assert(vma4 == NULL);
ffffffffc0202774:	12051863          	bnez	a0,ffffffffc02028a4 <vmm_init+0x242>
        struct vma_struct *vma5 = find_vma(mm, i + 4);
ffffffffc0202778:	00448593          	addi	a1,s1,4
ffffffffc020277c:	8522                	mv	a0,s0
ffffffffc020277e:	be1ff0ef          	jal	ra,ffffffffc020235e <find_vma>
        assert(vma5 == NULL);
ffffffffc0202782:	18051163          	bnez	a0,ffffffffc0202904 <vmm_init+0x2a2>

        assert(vma1->vm_start == i && vma1->vm_end == i + 2);
ffffffffc0202786:	0089b783          	ld	a5,8(s3) # 1008 <_binary_obj___user_faultread_out_size-0x86b0>
ffffffffc020278a:	0af49d63          	bne	s1,a5,ffffffffc0202844 <vmm_init+0x1e2>
ffffffffc020278e:	0109b783          	ld	a5,16(s3)
ffffffffc0202792:	0b479963          	bne	a5,s4,ffffffffc0202844 <vmm_init+0x1e2>
        assert(vma2->vm_start == i && vma2->vm_end == i + 2);
ffffffffc0202796:	00893783          	ld	a5,8(s2)
ffffffffc020279a:	0cf49563          	bne	s1,a5,ffffffffc0202864 <vmm_init+0x202>
ffffffffc020279e:	01093783          	ld	a5,16(s2)
ffffffffc02027a2:	0d479163          	bne	a5,s4,ffffffffc0202864 <vmm_init+0x202>
    for (i = 5; i <= 5 * step2; i += 5)
ffffffffc02027a6:	0495                	addi	s1,s1,5
ffffffffc02027a8:	0a15                	addi	s4,s4,5
ffffffffc02027aa:	f9549be3          	bne	s1,s5,ffffffffc0202740 <vmm_init+0xde>
ffffffffc02027ae:	4491                	li	s1,4
    }

    for (i = 4; i >= 0; i--)
ffffffffc02027b0:	597d                	li	s2,-1
    {
        struct vma_struct *vma_below_5 = find_vma(mm, i);
ffffffffc02027b2:	85a6                	mv	a1,s1
ffffffffc02027b4:	8522                	mv	a0,s0
ffffffffc02027b6:	ba9ff0ef          	jal	ra,ffffffffc020235e <find_vma>
ffffffffc02027ba:	0004859b          	sext.w	a1,s1
        if (vma_below_5 != NULL)
ffffffffc02027be:	c90d                	beqz	a0,ffffffffc02027f0 <vmm_init+0x18e>
        {
            cprintf("vma_below_5: i %x, start %x, end %x\n", i, vma_below_5->vm_start, vma_below_5->vm_end);
ffffffffc02027c0:	6914                	ld	a3,16(a0)
ffffffffc02027c2:	6510                	ld	a2,8(a0)
ffffffffc02027c4:	00004517          	auipc	a0,0x4
ffffffffc02027c8:	97c50513          	addi	a0,a0,-1668 # ffffffffc0206140 <commands+0xe78>
ffffffffc02027cc:	915fd0ef          	jal	ra,ffffffffc02000e0 <cprintf>
        }
        assert(vma_below_5 == NULL);
ffffffffc02027d0:	00004697          	auipc	a3,0x4
ffffffffc02027d4:	99868693          	addi	a3,a3,-1640 # ffffffffc0206168 <commands+0xea0>
ffffffffc02027d8:	00003617          	auipc	a2,0x3
ffffffffc02027dc:	0e860613          	addi	a2,a2,232 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02027e0:	15b00593          	li	a1,347
ffffffffc02027e4:	00003517          	auipc	a0,0x3
ffffffffc02027e8:	7a450513          	addi	a0,a0,1956 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc02027ec:	9f3fd0ef          	jal	ra,ffffffffc02001de <__panic>
    for (i = 4; i >= 0; i--)
ffffffffc02027f0:	14fd                	addi	s1,s1,-1
ffffffffc02027f2:	fd2490e3          	bne	s1,s2,ffffffffc02027b2 <vmm_init+0x150>
    }

    mm_destroy(mm);
ffffffffc02027f6:	8522                	mv	a0,s0
ffffffffc02027f8:	c77ff0ef          	jal	ra,ffffffffc020246e <mm_destroy>

    cprintf("check_vma_struct() succeeded!\n");
ffffffffc02027fc:	00004517          	auipc	a0,0x4
ffffffffc0202800:	98450513          	addi	a0,a0,-1660 # ffffffffc0206180 <commands+0xeb8>
ffffffffc0202804:	8ddfd0ef          	jal	ra,ffffffffc02000e0 <cprintf>
}
ffffffffc0202808:	7442                	ld	s0,48(sp)
ffffffffc020280a:	70e2                	ld	ra,56(sp)
ffffffffc020280c:	74a2                	ld	s1,40(sp)
ffffffffc020280e:	7902                	ld	s2,32(sp)
ffffffffc0202810:	69e2                	ld	s3,24(sp)
ffffffffc0202812:	6a42                	ld	s4,16(sp)
ffffffffc0202814:	6aa2                	ld	s5,8(sp)
    cprintf("check_vmm() succeeded.\n");
ffffffffc0202816:	00004517          	auipc	a0,0x4
ffffffffc020281a:	98a50513          	addi	a0,a0,-1654 # ffffffffc02061a0 <commands+0xed8>
}
ffffffffc020281e:	6121                	addi	sp,sp,64
    cprintf("check_vmm() succeeded.\n");
ffffffffc0202820:	8c1fd06f          	j	ffffffffc02000e0 <cprintf>
        assert(mmap->vm_start == i * 5 && mmap->vm_end == i * 5 + 2);
ffffffffc0202824:	00004697          	auipc	a3,0x4
ffffffffc0202828:	83468693          	addi	a3,a3,-1996 # ffffffffc0206058 <commands+0xd90>
ffffffffc020282c:	00003617          	auipc	a2,0x3
ffffffffc0202830:	09460613          	addi	a2,a2,148 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0202834:	13f00593          	li	a1,319
ffffffffc0202838:	00003517          	auipc	a0,0x3
ffffffffc020283c:	75050513          	addi	a0,a0,1872 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc0202840:	99ffd0ef          	jal	ra,ffffffffc02001de <__panic>
        assert(vma1->vm_start == i && vma1->vm_end == i + 2);
ffffffffc0202844:	00004697          	auipc	a3,0x4
ffffffffc0202848:	89c68693          	addi	a3,a3,-1892 # ffffffffc02060e0 <commands+0xe18>
ffffffffc020284c:	00003617          	auipc	a2,0x3
ffffffffc0202850:	07460613          	addi	a2,a2,116 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0202854:	15000593          	li	a1,336
ffffffffc0202858:	00003517          	auipc	a0,0x3
ffffffffc020285c:	73050513          	addi	a0,a0,1840 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc0202860:	97ffd0ef          	jal	ra,ffffffffc02001de <__panic>
        assert(vma2->vm_start == i && vma2->vm_end == i + 2);
ffffffffc0202864:	00004697          	auipc	a3,0x4
ffffffffc0202868:	8ac68693          	addi	a3,a3,-1876 # ffffffffc0206110 <commands+0xe48>
ffffffffc020286c:	00003617          	auipc	a2,0x3
ffffffffc0202870:	05460613          	addi	a2,a2,84 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0202874:	15100593          	li	a1,337
ffffffffc0202878:	00003517          	auipc	a0,0x3
ffffffffc020287c:	71050513          	addi	a0,a0,1808 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc0202880:	95ffd0ef          	jal	ra,ffffffffc02001de <__panic>
        assert(le != &(mm->mmap_list));
ffffffffc0202884:	00003697          	auipc	a3,0x3
ffffffffc0202888:	7bc68693          	addi	a3,a3,1980 # ffffffffc0206040 <commands+0xd78>
ffffffffc020288c:	00003617          	auipc	a2,0x3
ffffffffc0202890:	03460613          	addi	a2,a2,52 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0202894:	13d00593          	li	a1,317
ffffffffc0202898:	00003517          	auipc	a0,0x3
ffffffffc020289c:	6f050513          	addi	a0,a0,1776 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc02028a0:	93ffd0ef          	jal	ra,ffffffffc02001de <__panic>
        assert(vma4 == NULL);
ffffffffc02028a4:	00004697          	auipc	a3,0x4
ffffffffc02028a8:	81c68693          	addi	a3,a3,-2020 # ffffffffc02060c0 <commands+0xdf8>
ffffffffc02028ac:	00003617          	auipc	a2,0x3
ffffffffc02028b0:	01460613          	addi	a2,a2,20 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02028b4:	14c00593          	li	a1,332
ffffffffc02028b8:	00003517          	auipc	a0,0x3
ffffffffc02028bc:	6d050513          	addi	a0,a0,1744 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc02028c0:	91ffd0ef          	jal	ra,ffffffffc02001de <__panic>
        assert(vma3 == NULL);
ffffffffc02028c4:	00003697          	auipc	a3,0x3
ffffffffc02028c8:	7ec68693          	addi	a3,a3,2028 # ffffffffc02060b0 <commands+0xde8>
ffffffffc02028cc:	00003617          	auipc	a2,0x3
ffffffffc02028d0:	ff460613          	addi	a2,a2,-12 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02028d4:	14a00593          	li	a1,330
ffffffffc02028d8:	00003517          	auipc	a0,0x3
ffffffffc02028dc:	6b050513          	addi	a0,a0,1712 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc02028e0:	8fffd0ef          	jal	ra,ffffffffc02001de <__panic>
        assert(vma1 != NULL);
ffffffffc02028e4:	00003697          	auipc	a3,0x3
ffffffffc02028e8:	7ac68693          	addi	a3,a3,1964 # ffffffffc0206090 <commands+0xdc8>
ffffffffc02028ec:	00003617          	auipc	a2,0x3
ffffffffc02028f0:	fd460613          	addi	a2,a2,-44 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02028f4:	14600593          	li	a1,326
ffffffffc02028f8:	00003517          	auipc	a0,0x3
ffffffffc02028fc:	69050513          	addi	a0,a0,1680 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc0202900:	8dffd0ef          	jal	ra,ffffffffc02001de <__panic>
        assert(vma5 == NULL);
ffffffffc0202904:	00003697          	auipc	a3,0x3
ffffffffc0202908:	7cc68693          	addi	a3,a3,1996 # ffffffffc02060d0 <commands+0xe08>
ffffffffc020290c:	00003617          	auipc	a2,0x3
ffffffffc0202910:	fb460613          	addi	a2,a2,-76 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0202914:	14e00593          	li	a1,334
ffffffffc0202918:	00003517          	auipc	a0,0x3
ffffffffc020291c:	67050513          	addi	a0,a0,1648 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc0202920:	8bffd0ef          	jal	ra,ffffffffc02001de <__panic>
        assert(vma2 != NULL);
ffffffffc0202924:	00003697          	auipc	a3,0x3
ffffffffc0202928:	77c68693          	addi	a3,a3,1916 # ffffffffc02060a0 <commands+0xdd8>
ffffffffc020292c:	00003617          	auipc	a2,0x3
ffffffffc0202930:	f9460613          	addi	a2,a2,-108 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0202934:	14800593          	li	a1,328
ffffffffc0202938:	00003517          	auipc	a0,0x3
ffffffffc020293c:	65050513          	addi	a0,a0,1616 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc0202940:	89ffd0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(mm != NULL);
ffffffffc0202944:	00003697          	auipc	a3,0x3
ffffffffc0202948:	6cc68693          	addi	a3,a3,1740 # ffffffffc0206010 <commands+0xd48>
ffffffffc020294c:	00003617          	auipc	a2,0x3
ffffffffc0202950:	f7460613          	addi	a2,a2,-140 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0202954:	12600593          	li	a1,294
ffffffffc0202958:	00003517          	auipc	a0,0x3
ffffffffc020295c:	63050513          	addi	a0,a0,1584 # ffffffffc0205f88 <commands+0xcc0>
ffffffffc0202960:	87ffd0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0202964 <user_mem_check>:
}
bool user_mem_check(struct mm_struct *mm, uintptr_t addr, size_t len, bool write)
{
ffffffffc0202964:	7179                	addi	sp,sp,-48
ffffffffc0202966:	f022                	sd	s0,32(sp)
ffffffffc0202968:	f406                	sd	ra,40(sp)
ffffffffc020296a:	ec26                	sd	s1,24(sp)
ffffffffc020296c:	e84a                	sd	s2,16(sp)
ffffffffc020296e:	e44e                	sd	s3,8(sp)
ffffffffc0202970:	e052                	sd	s4,0(sp)
ffffffffc0202972:	842e                	mv	s0,a1
    if (mm != NULL)
ffffffffc0202974:	c135                	beqz	a0,ffffffffc02029d8 <user_mem_check+0x74>
    {
        if (!USER_ACCESS(addr, addr + len))
ffffffffc0202976:	002007b7          	lui	a5,0x200
ffffffffc020297a:	04f5e663          	bltu	a1,a5,ffffffffc02029c6 <user_mem_check+0x62>
ffffffffc020297e:	00c584b3          	add	s1,a1,a2
ffffffffc0202982:	0495f263          	bgeu	a1,s1,ffffffffc02029c6 <user_mem_check+0x62>
ffffffffc0202986:	4785                	li	a5,1
ffffffffc0202988:	07fe                	slli	a5,a5,0x1f
ffffffffc020298a:	0297ee63          	bltu	a5,s1,ffffffffc02029c6 <user_mem_check+0x62>
ffffffffc020298e:	892a                	mv	s2,a0
ffffffffc0202990:	89b6                	mv	s3,a3
            {
                return 0;
            }
            if (write && (vma->vm_flags & VM_STACK))
            {
                if (start < vma->vm_start + PGSIZE)
ffffffffc0202992:	6a05                	lui	s4,0x1
ffffffffc0202994:	a821                	j	ffffffffc02029ac <user_mem_check+0x48>
            if (!(vma->vm_flags & ((write) ? VM_WRITE : VM_READ)))
ffffffffc0202996:	0027f693          	andi	a3,a5,2
                if (start < vma->vm_start + PGSIZE)
ffffffffc020299a:	9752                	add	a4,a4,s4
            if (write && (vma->vm_flags & VM_STACK))
ffffffffc020299c:	8ba1                	andi	a5,a5,8
            if (!(vma->vm_flags & ((write) ? VM_WRITE : VM_READ)))
ffffffffc020299e:	c685                	beqz	a3,ffffffffc02029c6 <user_mem_check+0x62>
            if (write && (vma->vm_flags & VM_STACK))
ffffffffc02029a0:	c399                	beqz	a5,ffffffffc02029a6 <user_mem_check+0x42>
                if (start < vma->vm_start + PGSIZE)
ffffffffc02029a2:	02e46263          	bltu	s0,a4,ffffffffc02029c6 <user_mem_check+0x62>
                { // check stack start & size
                    return 0;
                }
            }
            start = vma->vm_end;
ffffffffc02029a6:	6900                	ld	s0,16(a0)
        while (start < end)
ffffffffc02029a8:	04947663          	bgeu	s0,s1,ffffffffc02029f4 <user_mem_check+0x90>
            if ((vma = find_vma(mm, start)) == NULL || start < vma->vm_start)
ffffffffc02029ac:	85a2                	mv	a1,s0
ffffffffc02029ae:	854a                	mv	a0,s2
ffffffffc02029b0:	9afff0ef          	jal	ra,ffffffffc020235e <find_vma>
ffffffffc02029b4:	c909                	beqz	a0,ffffffffc02029c6 <user_mem_check+0x62>
ffffffffc02029b6:	6518                	ld	a4,8(a0)
ffffffffc02029b8:	00e46763          	bltu	s0,a4,ffffffffc02029c6 <user_mem_check+0x62>
            if (!(vma->vm_flags & ((write) ? VM_WRITE : VM_READ)))
ffffffffc02029bc:	4d1c                	lw	a5,24(a0)
ffffffffc02029be:	fc099ce3          	bnez	s3,ffffffffc0202996 <user_mem_check+0x32>
ffffffffc02029c2:	8b85                	andi	a5,a5,1
ffffffffc02029c4:	f3ed                	bnez	a5,ffffffffc02029a6 <user_mem_check+0x42>
            return 0;
ffffffffc02029c6:	4501                	li	a0,0
        }
        return 1;
    }
    return KERN_ACCESS(addr, addr + len);
ffffffffc02029c8:	70a2                	ld	ra,40(sp)
ffffffffc02029ca:	7402                	ld	s0,32(sp)
ffffffffc02029cc:	64e2                	ld	s1,24(sp)
ffffffffc02029ce:	6942                	ld	s2,16(sp)
ffffffffc02029d0:	69a2                	ld	s3,8(sp)
ffffffffc02029d2:	6a02                	ld	s4,0(sp)
ffffffffc02029d4:	6145                	addi	sp,sp,48
ffffffffc02029d6:	8082                	ret
    return KERN_ACCESS(addr, addr + len);
ffffffffc02029d8:	c02007b7          	lui	a5,0xc0200
ffffffffc02029dc:	4501                	li	a0,0
ffffffffc02029de:	fef5e5e3          	bltu	a1,a5,ffffffffc02029c8 <user_mem_check+0x64>
ffffffffc02029e2:	962e                	add	a2,a2,a1
ffffffffc02029e4:	fec5f2e3          	bgeu	a1,a2,ffffffffc02029c8 <user_mem_check+0x64>
ffffffffc02029e8:	c8000537          	lui	a0,0xc8000
ffffffffc02029ec:	0505                	addi	a0,a0,1
ffffffffc02029ee:	00a63533          	sltu	a0,a2,a0
ffffffffc02029f2:	bfd9                	j	ffffffffc02029c8 <user_mem_check+0x64>
        return 1;
ffffffffc02029f4:	4505                	li	a0,1
ffffffffc02029f6:	bfc9                	j	ffffffffc02029c8 <user_mem_check+0x64>

ffffffffc02029f8 <copy_from_user>:
{
ffffffffc02029f8:	1101                	addi	sp,sp,-32
ffffffffc02029fa:	e822                	sd	s0,16(sp)
ffffffffc02029fc:	e426                	sd	s1,8(sp)
ffffffffc02029fe:	8432                	mv	s0,a2
ffffffffc0202a00:	84b6                	mv	s1,a3
ffffffffc0202a02:	e04a                	sd	s2,0(sp)
    if (!user_mem_check(mm, (uintptr_t)src, len, writable))
ffffffffc0202a04:	86ba                	mv	a3,a4
{
ffffffffc0202a06:	892e                	mv	s2,a1
    if (!user_mem_check(mm, (uintptr_t)src, len, writable))
ffffffffc0202a08:	8626                	mv	a2,s1
ffffffffc0202a0a:	85a2                	mv	a1,s0
{
ffffffffc0202a0c:	ec06                	sd	ra,24(sp)
    if (!user_mem_check(mm, (uintptr_t)src, len, writable))
ffffffffc0202a0e:	f57ff0ef          	jal	ra,ffffffffc0202964 <user_mem_check>
ffffffffc0202a12:	c519                	beqz	a0,ffffffffc0202a20 <copy_from_user+0x28>
    memcpy(dst, src, len);
ffffffffc0202a14:	8626                	mv	a2,s1
ffffffffc0202a16:	85a2                	mv	a1,s0
ffffffffc0202a18:	854a                	mv	a0,s2
ffffffffc0202a1a:	1ea020ef          	jal	ra,ffffffffc0204c04 <memcpy>
    return 1;
ffffffffc0202a1e:	4505                	li	a0,1
}
ffffffffc0202a20:	60e2                	ld	ra,24(sp)
ffffffffc0202a22:	6442                	ld	s0,16(sp)
ffffffffc0202a24:	64a2                	ld	s1,8(sp)
ffffffffc0202a26:	6902                	ld	s2,0(sp)
ffffffffc0202a28:	6105                	addi	sp,sp,32
ffffffffc0202a2a:	8082                	ret

ffffffffc0202a2c <slob_free>:
static void slob_free(void *block, int size)
{
	slob_t *cur, *b = (slob_t *)block;
	unsigned long flags;

	if (!block)
ffffffffc0202a2c:	c145                	beqz	a0,ffffffffc0202acc <slob_free+0xa0>
{
ffffffffc0202a2e:	1141                	addi	sp,sp,-16
ffffffffc0202a30:	e022                	sd	s0,0(sp)
ffffffffc0202a32:	e406                	sd	ra,8(sp)
ffffffffc0202a34:	842a                	mv	s0,a0
		return;

	if (size)
ffffffffc0202a36:	edb1                	bnez	a1,ffffffffc0202a92 <slob_free+0x66>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202a38:	100027f3          	csrr	a5,sstatus
ffffffffc0202a3c:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0202a3e:	4501                	li	a0,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202a40:	e3ad                	bnez	a5,ffffffffc0202aa2 <slob_free+0x76>
		b->units = SLOB_UNITS(size);

	/* Find reinsertion point */
	spin_lock_irqsave(&slob_lock, flags);
	for (cur = slobfree; !(b > cur && b < cur->next); cur = cur->next)
ffffffffc0202a42:	0009e617          	auipc	a2,0x9e
ffffffffc0202a46:	ba660613          	addi	a2,a2,-1114 # ffffffffc02a05e8 <slobfree>
ffffffffc0202a4a:	621c                	ld	a5,0(a2)
		if (cur >= cur->next && (b > cur || b < cur->next))
ffffffffc0202a4c:	6798                	ld	a4,8(a5)
	for (cur = slobfree; !(b > cur && b < cur->next); cur = cur->next)
ffffffffc0202a4e:	0087fa63          	bgeu	a5,s0,ffffffffc0202a62 <slob_free+0x36>
ffffffffc0202a52:	00e46c63          	bltu	s0,a4,ffffffffc0202a6a <slob_free+0x3e>
		if (cur >= cur->next && (b > cur || b < cur->next))
ffffffffc0202a56:	00e7fa63          	bgeu	a5,a4,ffffffffc0202a6a <slob_free+0x3e>
    return 0;
ffffffffc0202a5a:	87ba                	mv	a5,a4
ffffffffc0202a5c:	6798                	ld	a4,8(a5)
	for (cur = slobfree; !(b > cur && b < cur->next); cur = cur->next)
ffffffffc0202a5e:	fe87eae3          	bltu	a5,s0,ffffffffc0202a52 <slob_free+0x26>
		if (cur >= cur->next && (b > cur || b < cur->next))
ffffffffc0202a62:	fee7ece3          	bltu	a5,a4,ffffffffc0202a5a <slob_free+0x2e>
ffffffffc0202a66:	fee47ae3          	bgeu	s0,a4,ffffffffc0202a5a <slob_free+0x2e>
			break;

	if (b + b->units == cur->next)
ffffffffc0202a6a:	400c                	lw	a1,0(s0)
ffffffffc0202a6c:	00459693          	slli	a3,a1,0x4
ffffffffc0202a70:	96a2                	add	a3,a3,s0
ffffffffc0202a72:	04d70763          	beq	a4,a3,ffffffffc0202ac0 <slob_free+0x94>
	{
		b->units += cur->next->units;
		b->next = cur->next->next;
	}
	else
		b->next = cur->next;
ffffffffc0202a76:	e418                	sd	a4,8(s0)

	if (cur + cur->units == b)
ffffffffc0202a78:	4394                	lw	a3,0(a5)
ffffffffc0202a7a:	00469713          	slli	a4,a3,0x4
ffffffffc0202a7e:	973e                	add	a4,a4,a5
ffffffffc0202a80:	02e40a63          	beq	s0,a4,ffffffffc0202ab4 <slob_free+0x88>
	{
		cur->units += b->units;
		cur->next = b->next;
	}
	else
		cur->next = b;
ffffffffc0202a84:	e780                	sd	s0,8(a5)

	slobfree = cur;
ffffffffc0202a86:	e21c                	sd	a5,0(a2)
    if (flag)
ffffffffc0202a88:	e10d                	bnez	a0,ffffffffc0202aaa <slob_free+0x7e>

	spin_unlock_irqrestore(&slob_lock, flags);
}
ffffffffc0202a8a:	60a2                	ld	ra,8(sp)
ffffffffc0202a8c:	6402                	ld	s0,0(sp)
ffffffffc0202a8e:	0141                	addi	sp,sp,16
ffffffffc0202a90:	8082                	ret
		b->units = SLOB_UNITS(size);
ffffffffc0202a92:	05bd                	addi	a1,a1,15
ffffffffc0202a94:	8191                	srli	a1,a1,0x4
ffffffffc0202a96:	c10c                	sw	a1,0(a0)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202a98:	100027f3          	csrr	a5,sstatus
ffffffffc0202a9c:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0202a9e:	4501                	li	a0,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202aa0:	d3cd                	beqz	a5,ffffffffc0202a42 <slob_free+0x16>
        intr_disable();
ffffffffc0202aa2:	e77fd0ef          	jal	ra,ffffffffc0200918 <intr_disable>
        return 1;
ffffffffc0202aa6:	4505                	li	a0,1
ffffffffc0202aa8:	bf69                	j	ffffffffc0202a42 <slob_free+0x16>
}
ffffffffc0202aaa:	6402                	ld	s0,0(sp)
ffffffffc0202aac:	60a2                	ld	ra,8(sp)
ffffffffc0202aae:	0141                	addi	sp,sp,16
        intr_enable();
ffffffffc0202ab0:	e63fd06f          	j	ffffffffc0200912 <intr_enable>
		cur->units += b->units;
ffffffffc0202ab4:	4018                	lw	a4,0(s0)
		cur->next = b->next;
ffffffffc0202ab6:	640c                	ld	a1,8(s0)
		cur->units += b->units;
ffffffffc0202ab8:	9eb9                	addw	a3,a3,a4
ffffffffc0202aba:	c394                	sw	a3,0(a5)
		cur->next = b->next;
ffffffffc0202abc:	e78c                	sd	a1,8(a5)
ffffffffc0202abe:	b7e1                	j	ffffffffc0202a86 <slob_free+0x5a>
		b->units += cur->next->units;
ffffffffc0202ac0:	4314                	lw	a3,0(a4)
		b->next = cur->next->next;
ffffffffc0202ac2:	6718                	ld	a4,8(a4)
		b->units += cur->next->units;
ffffffffc0202ac4:	9db5                	addw	a1,a1,a3
ffffffffc0202ac6:	c00c                	sw	a1,0(s0)
		b->next = cur->next->next;
ffffffffc0202ac8:	e418                	sd	a4,8(s0)
ffffffffc0202aca:	b77d                	j	ffffffffc0202a78 <slob_free+0x4c>
ffffffffc0202acc:	8082                	ret

ffffffffc0202ace <__slob_get_free_pages.isra.0>:
	struct Page *page = alloc_pages(1 << order);
ffffffffc0202ace:	4785                	li	a5,1
static void *__slob_get_free_pages(gfp_t gfp, int order)
ffffffffc0202ad0:	1141                	addi	sp,sp,-16
	struct Page *page = alloc_pages(1 << order);
ffffffffc0202ad2:	00a7953b          	sllw	a0,a5,a0
static void *__slob_get_free_pages(gfp_t gfp, int order)
ffffffffc0202ad6:	e406                	sd	ra,8(sp)
	struct Page *page = alloc_pages(1 << order);
ffffffffc0202ad8:	a9efe0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
	if (!page)
ffffffffc0202adc:	c91d                	beqz	a0,ffffffffc0202b12 <__slob_get_free_pages.isra.0+0x44>
    return page - pages + nbase;
ffffffffc0202ade:	000a2697          	auipc	a3,0xa2
ffffffffc0202ae2:	f9a6b683          	ld	a3,-102(a3) # ffffffffc02a4a78 <pages>
ffffffffc0202ae6:	8d15                	sub	a0,a0,a3
ffffffffc0202ae8:	8519                	srai	a0,a0,0x6
ffffffffc0202aea:	00004697          	auipc	a3,0x4
ffffffffc0202aee:	2266b683          	ld	a3,550(a3) # ffffffffc0206d10 <nbase>
ffffffffc0202af2:	9536                	add	a0,a0,a3
    return KADDR(page2pa(page));
ffffffffc0202af4:	00c51793          	slli	a5,a0,0xc
ffffffffc0202af8:	83b1                	srli	a5,a5,0xc
ffffffffc0202afa:	000a2717          	auipc	a4,0xa2
ffffffffc0202afe:	f2673703          	ld	a4,-218(a4) # ffffffffc02a4a20 <npage>
    return page2ppn(page) << PGSHIFT;
ffffffffc0202b02:	0532                	slli	a0,a0,0xc
    return KADDR(page2pa(page));
ffffffffc0202b04:	00e7fa63          	bgeu	a5,a4,ffffffffc0202b18 <__slob_get_free_pages.isra.0+0x4a>
ffffffffc0202b08:	000a2697          	auipc	a3,0xa2
ffffffffc0202b0c:	f606b683          	ld	a3,-160(a3) # ffffffffc02a4a68 <va_pa_offset>
ffffffffc0202b10:	9536                	add	a0,a0,a3
}
ffffffffc0202b12:	60a2                	ld	ra,8(sp)
ffffffffc0202b14:	0141                	addi	sp,sp,16
ffffffffc0202b16:	8082                	ret
ffffffffc0202b18:	86aa                	mv	a3,a0
ffffffffc0202b1a:	00003617          	auipc	a2,0x3
ffffffffc0202b1e:	d3e60613          	addi	a2,a2,-706 # ffffffffc0205858 <commands+0x590>
ffffffffc0202b22:	07100593          	li	a1,113
ffffffffc0202b26:	00003517          	auipc	a0,0x3
ffffffffc0202b2a:	d2250513          	addi	a0,a0,-734 # ffffffffc0205848 <commands+0x580>
ffffffffc0202b2e:	eb0fd0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0202b32 <slob_alloc.isra.0.constprop.0>:
static void *slob_alloc(size_t size, gfp_t gfp, int align)
ffffffffc0202b32:	1101                	addi	sp,sp,-32
ffffffffc0202b34:	ec06                	sd	ra,24(sp)
ffffffffc0202b36:	e822                	sd	s0,16(sp)
ffffffffc0202b38:	e426                	sd	s1,8(sp)
ffffffffc0202b3a:	e04a                	sd	s2,0(sp)
	assert((size + SLOB_UNIT) < PAGE_SIZE);
ffffffffc0202b3c:	01050713          	addi	a4,a0,16
ffffffffc0202b40:	6785                	lui	a5,0x1
ffffffffc0202b42:	0cf77363          	bgeu	a4,a5,ffffffffc0202c08 <slob_alloc.isra.0.constprop.0+0xd6>
	int delta = 0, units = SLOB_UNITS(size);
ffffffffc0202b46:	00f50493          	addi	s1,a0,15
ffffffffc0202b4a:	8091                	srli	s1,s1,0x4
ffffffffc0202b4c:	2481                	sext.w	s1,s1
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202b4e:	10002673          	csrr	a2,sstatus
ffffffffc0202b52:	8a09                	andi	a2,a2,2
ffffffffc0202b54:	e25d                	bnez	a2,ffffffffc0202bfa <slob_alloc.isra.0.constprop.0+0xc8>
	prev = slobfree;
ffffffffc0202b56:	0009e917          	auipc	s2,0x9e
ffffffffc0202b5a:	a9290913          	addi	s2,s2,-1390 # ffffffffc02a05e8 <slobfree>
ffffffffc0202b5e:	00093683          	ld	a3,0(s2)
	for (cur = prev->next;; prev = cur, cur = cur->next)
ffffffffc0202b62:	669c                	ld	a5,8(a3)
		if (cur->units >= units + delta)
ffffffffc0202b64:	4398                	lw	a4,0(a5)
ffffffffc0202b66:	08975e63          	bge	a4,s1,ffffffffc0202c02 <slob_alloc.isra.0.constprop.0+0xd0>
		if (cur == slobfree)
ffffffffc0202b6a:	00d78b63          	beq	a5,a3,ffffffffc0202b80 <slob_alloc.isra.0.constprop.0+0x4e>
	for (cur = prev->next;; prev = cur, cur = cur->next)
ffffffffc0202b6e:	6780                	ld	s0,8(a5)
		if (cur->units >= units + delta)
ffffffffc0202b70:	4018                	lw	a4,0(s0)
ffffffffc0202b72:	02975a63          	bge	a4,s1,ffffffffc0202ba6 <slob_alloc.isra.0.constprop.0+0x74>
ffffffffc0202b76:	00093683          	ld	a3,0(s2)
ffffffffc0202b7a:	87a2                	mv	a5,s0
		if (cur == slobfree)
ffffffffc0202b7c:	fed799e3          	bne	a5,a3,ffffffffc0202b6e <slob_alloc.isra.0.constprop.0+0x3c>
    if (flag)
ffffffffc0202b80:	ee31                	bnez	a2,ffffffffc0202bdc <slob_alloc.isra.0.constprop.0+0xaa>
			cur = (slob_t *)__slob_get_free_page(gfp);
ffffffffc0202b82:	4501                	li	a0,0
ffffffffc0202b84:	f4bff0ef          	jal	ra,ffffffffc0202ace <__slob_get_free_pages.isra.0>
ffffffffc0202b88:	842a                	mv	s0,a0
			if (!cur)
ffffffffc0202b8a:	cd05                	beqz	a0,ffffffffc0202bc2 <slob_alloc.isra.0.constprop.0+0x90>
			slob_free(cur, PAGE_SIZE);
ffffffffc0202b8c:	6585                	lui	a1,0x1
ffffffffc0202b8e:	e9fff0ef          	jal	ra,ffffffffc0202a2c <slob_free>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202b92:	10002673          	csrr	a2,sstatus
ffffffffc0202b96:	8a09                	andi	a2,a2,2
ffffffffc0202b98:	ee05                	bnez	a2,ffffffffc0202bd0 <slob_alloc.isra.0.constprop.0+0x9e>
			cur = slobfree;
ffffffffc0202b9a:	00093783          	ld	a5,0(s2)
	for (cur = prev->next;; prev = cur, cur = cur->next)
ffffffffc0202b9e:	6780                	ld	s0,8(a5)
		if (cur->units >= units + delta)
ffffffffc0202ba0:	4018                	lw	a4,0(s0)
ffffffffc0202ba2:	fc974ae3          	blt	a4,s1,ffffffffc0202b76 <slob_alloc.isra.0.constprop.0+0x44>
			if (cur->units == units)	/* exact fit? */
ffffffffc0202ba6:	04e48763          	beq	s1,a4,ffffffffc0202bf4 <slob_alloc.isra.0.constprop.0+0xc2>
				prev->next = cur + units;
ffffffffc0202baa:	00449693          	slli	a3,s1,0x4
ffffffffc0202bae:	96a2                	add	a3,a3,s0
ffffffffc0202bb0:	e794                	sd	a3,8(a5)
				prev->next->next = cur->next;
ffffffffc0202bb2:	640c                	ld	a1,8(s0)
				prev->next->units = cur->units - units;
ffffffffc0202bb4:	9f05                	subw	a4,a4,s1
ffffffffc0202bb6:	c298                	sw	a4,0(a3)
				prev->next->next = cur->next;
ffffffffc0202bb8:	e68c                	sd	a1,8(a3)
				cur->units = units;
ffffffffc0202bba:	c004                	sw	s1,0(s0)
			slobfree = prev;
ffffffffc0202bbc:	00f93023          	sd	a5,0(s2)
    if (flag)
ffffffffc0202bc0:	e20d                	bnez	a2,ffffffffc0202be2 <slob_alloc.isra.0.constprop.0+0xb0>
}
ffffffffc0202bc2:	60e2                	ld	ra,24(sp)
ffffffffc0202bc4:	8522                	mv	a0,s0
ffffffffc0202bc6:	6442                	ld	s0,16(sp)
ffffffffc0202bc8:	64a2                	ld	s1,8(sp)
ffffffffc0202bca:	6902                	ld	s2,0(sp)
ffffffffc0202bcc:	6105                	addi	sp,sp,32
ffffffffc0202bce:	8082                	ret
        intr_disable();
ffffffffc0202bd0:	d49fd0ef          	jal	ra,ffffffffc0200918 <intr_disable>
			cur = slobfree;
ffffffffc0202bd4:	00093783          	ld	a5,0(s2)
        return 1;
ffffffffc0202bd8:	4605                	li	a2,1
ffffffffc0202bda:	b7d1                	j	ffffffffc0202b9e <slob_alloc.isra.0.constprop.0+0x6c>
        intr_enable();
ffffffffc0202bdc:	d37fd0ef          	jal	ra,ffffffffc0200912 <intr_enable>
ffffffffc0202be0:	b74d                	j	ffffffffc0202b82 <slob_alloc.isra.0.constprop.0+0x50>
ffffffffc0202be2:	d31fd0ef          	jal	ra,ffffffffc0200912 <intr_enable>
}
ffffffffc0202be6:	60e2                	ld	ra,24(sp)
ffffffffc0202be8:	8522                	mv	a0,s0
ffffffffc0202bea:	6442                	ld	s0,16(sp)
ffffffffc0202bec:	64a2                	ld	s1,8(sp)
ffffffffc0202bee:	6902                	ld	s2,0(sp)
ffffffffc0202bf0:	6105                	addi	sp,sp,32
ffffffffc0202bf2:	8082                	ret
				prev->next = cur->next; /* unlink */
ffffffffc0202bf4:	6418                	ld	a4,8(s0)
ffffffffc0202bf6:	e798                	sd	a4,8(a5)
ffffffffc0202bf8:	b7d1                	j	ffffffffc0202bbc <slob_alloc.isra.0.constprop.0+0x8a>
        intr_disable();
ffffffffc0202bfa:	d1ffd0ef          	jal	ra,ffffffffc0200918 <intr_disable>
        return 1;
ffffffffc0202bfe:	4605                	li	a2,1
ffffffffc0202c00:	bf99                	j	ffffffffc0202b56 <slob_alloc.isra.0.constprop.0+0x24>
		if (cur->units >= units + delta)
ffffffffc0202c02:	843e                	mv	s0,a5
ffffffffc0202c04:	87b6                	mv	a5,a3
ffffffffc0202c06:	b745                	j	ffffffffc0202ba6 <slob_alloc.isra.0.constprop.0+0x74>
	assert((size + SLOB_UNIT) < PAGE_SIZE);
ffffffffc0202c08:	00003697          	auipc	a3,0x3
ffffffffc0202c0c:	5c068693          	addi	a3,a3,1472 # ffffffffc02061c8 <commands+0xf00>
ffffffffc0202c10:	00003617          	auipc	a2,0x3
ffffffffc0202c14:	cb060613          	addi	a2,a2,-848 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0202c18:	06300593          	li	a1,99
ffffffffc0202c1c:	00003517          	auipc	a0,0x3
ffffffffc0202c20:	5cc50513          	addi	a0,a0,1484 # ffffffffc02061e8 <commands+0xf20>
ffffffffc0202c24:	dbafd0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0202c28 <kmalloc_init>:
	cprintf("use SLOB allocator\n");
}

inline void
kmalloc_init(void)
{
ffffffffc0202c28:	1141                	addi	sp,sp,-16
	cprintf("use SLOB allocator\n");
ffffffffc0202c2a:	00003517          	auipc	a0,0x3
ffffffffc0202c2e:	5d650513          	addi	a0,a0,1494 # ffffffffc0206200 <commands+0xf38>
{
ffffffffc0202c32:	e406                	sd	ra,8(sp)
	cprintf("use SLOB allocator\n");
ffffffffc0202c34:	cacfd0ef          	jal	ra,ffffffffc02000e0 <cprintf>
	slob_init();
	cprintf("kmalloc_init() succeeded!\n");
}
ffffffffc0202c38:	60a2                	ld	ra,8(sp)
	cprintf("kmalloc_init() succeeded!\n");
ffffffffc0202c3a:	00003517          	auipc	a0,0x3
ffffffffc0202c3e:	5de50513          	addi	a0,a0,1502 # ffffffffc0206218 <commands+0xf50>
}
ffffffffc0202c42:	0141                	addi	sp,sp,16
	cprintf("kmalloc_init() succeeded!\n");
ffffffffc0202c44:	c9cfd06f          	j	ffffffffc02000e0 <cprintf>

ffffffffc0202c48 <kmalloc>:
	return 0;
}

void *
kmalloc(size_t size)
{
ffffffffc0202c48:	1101                	addi	sp,sp,-32
ffffffffc0202c4a:	e04a                	sd	s2,0(sp)
	if (size < PAGE_SIZE - SLOB_UNIT)
ffffffffc0202c4c:	6905                	lui	s2,0x1
{
ffffffffc0202c4e:	e822                	sd	s0,16(sp)
ffffffffc0202c50:	ec06                	sd	ra,24(sp)
ffffffffc0202c52:	e426                	sd	s1,8(sp)
	if (size < PAGE_SIZE - SLOB_UNIT)
ffffffffc0202c54:	fef90793          	addi	a5,s2,-17 # fef <_binary_obj___user_faultread_out_size-0x86c9>
{
ffffffffc0202c58:	842a                	mv	s0,a0
	if (size < PAGE_SIZE - SLOB_UNIT)
ffffffffc0202c5a:	04a7f963          	bgeu	a5,a0,ffffffffc0202cac <kmalloc+0x64>
	bb = slob_alloc(sizeof(bigblock_t), gfp, 0);
ffffffffc0202c5e:	4561                	li	a0,24
ffffffffc0202c60:	ed3ff0ef          	jal	ra,ffffffffc0202b32 <slob_alloc.isra.0.constprop.0>
ffffffffc0202c64:	84aa                	mv	s1,a0
	if (!bb)
ffffffffc0202c66:	c929                	beqz	a0,ffffffffc0202cb8 <kmalloc+0x70>
	bb->order = find_order(size);
ffffffffc0202c68:	0004079b          	sext.w	a5,s0
	int order = 0;
ffffffffc0202c6c:	4501                	li	a0,0
	for (; size > 4096; size >>= 1)
ffffffffc0202c6e:	00f95763          	bge	s2,a5,ffffffffc0202c7c <kmalloc+0x34>
ffffffffc0202c72:	6705                	lui	a4,0x1
ffffffffc0202c74:	8785                	srai	a5,a5,0x1
		order++;
ffffffffc0202c76:	2505                	addiw	a0,a0,1
	for (; size > 4096; size >>= 1)
ffffffffc0202c78:	fef74ee3          	blt	a4,a5,ffffffffc0202c74 <kmalloc+0x2c>
	bb->order = find_order(size);
ffffffffc0202c7c:	c088                	sw	a0,0(s1)
	bb->pages = (void *)__slob_get_free_pages(gfp, bb->order);
ffffffffc0202c7e:	e51ff0ef          	jal	ra,ffffffffc0202ace <__slob_get_free_pages.isra.0>
ffffffffc0202c82:	e488                	sd	a0,8(s1)
ffffffffc0202c84:	842a                	mv	s0,a0
	if (bb->pages)
ffffffffc0202c86:	c525                	beqz	a0,ffffffffc0202cee <kmalloc+0xa6>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202c88:	100027f3          	csrr	a5,sstatus
ffffffffc0202c8c:	8b89                	andi	a5,a5,2
ffffffffc0202c8e:	ef8d                	bnez	a5,ffffffffc0202cc8 <kmalloc+0x80>
		bb->next = bigblocks;
ffffffffc0202c90:	000a2797          	auipc	a5,0xa2
ffffffffc0202c94:	da078793          	addi	a5,a5,-608 # ffffffffc02a4a30 <bigblocks>
ffffffffc0202c98:	6398                	ld	a4,0(a5)
		bigblocks = bb;
ffffffffc0202c9a:	e384                	sd	s1,0(a5)
		bb->next = bigblocks;
ffffffffc0202c9c:	e898                	sd	a4,16(s1)
	return __kmalloc(size, 0);
}
ffffffffc0202c9e:	60e2                	ld	ra,24(sp)
ffffffffc0202ca0:	8522                	mv	a0,s0
ffffffffc0202ca2:	6442                	ld	s0,16(sp)
ffffffffc0202ca4:	64a2                	ld	s1,8(sp)
ffffffffc0202ca6:	6902                	ld	s2,0(sp)
ffffffffc0202ca8:	6105                	addi	sp,sp,32
ffffffffc0202caa:	8082                	ret
		m = slob_alloc(size + SLOB_UNIT, gfp, 0);
ffffffffc0202cac:	0541                	addi	a0,a0,16
ffffffffc0202cae:	e85ff0ef          	jal	ra,ffffffffc0202b32 <slob_alloc.isra.0.constprop.0>
		return m ? (void *)(m + 1) : 0;
ffffffffc0202cb2:	01050413          	addi	s0,a0,16
ffffffffc0202cb6:	f565                	bnez	a0,ffffffffc0202c9e <kmalloc+0x56>
ffffffffc0202cb8:	4401                	li	s0,0
}
ffffffffc0202cba:	60e2                	ld	ra,24(sp)
ffffffffc0202cbc:	8522                	mv	a0,s0
ffffffffc0202cbe:	6442                	ld	s0,16(sp)
ffffffffc0202cc0:	64a2                	ld	s1,8(sp)
ffffffffc0202cc2:	6902                	ld	s2,0(sp)
ffffffffc0202cc4:	6105                	addi	sp,sp,32
ffffffffc0202cc6:	8082                	ret
        intr_disable();
ffffffffc0202cc8:	c51fd0ef          	jal	ra,ffffffffc0200918 <intr_disable>
		bb->next = bigblocks;
ffffffffc0202ccc:	000a2797          	auipc	a5,0xa2
ffffffffc0202cd0:	d6478793          	addi	a5,a5,-668 # ffffffffc02a4a30 <bigblocks>
ffffffffc0202cd4:	6398                	ld	a4,0(a5)
		bigblocks = bb;
ffffffffc0202cd6:	e384                	sd	s1,0(a5)
		bb->next = bigblocks;
ffffffffc0202cd8:	e898                	sd	a4,16(s1)
        intr_enable();
ffffffffc0202cda:	c39fd0ef          	jal	ra,ffffffffc0200912 <intr_enable>
ffffffffc0202cde:	6480                	ld	s0,8(s1)
}
ffffffffc0202ce0:	60e2                	ld	ra,24(sp)
ffffffffc0202ce2:	64a2                	ld	s1,8(sp)
ffffffffc0202ce4:	8522                	mv	a0,s0
ffffffffc0202ce6:	6442                	ld	s0,16(sp)
ffffffffc0202ce8:	6902                	ld	s2,0(sp)
ffffffffc0202cea:	6105                	addi	sp,sp,32
ffffffffc0202cec:	8082                	ret
	slob_free(bb, sizeof(bigblock_t));
ffffffffc0202cee:	45e1                	li	a1,24
ffffffffc0202cf0:	8526                	mv	a0,s1
ffffffffc0202cf2:	d3bff0ef          	jal	ra,ffffffffc0202a2c <slob_free>
	return __kmalloc(size, 0);
ffffffffc0202cf6:	b765                	j	ffffffffc0202c9e <kmalloc+0x56>

ffffffffc0202cf8 <kfree>:
void kfree(void *block)
{
	bigblock_t *bb, **last = &bigblocks;
	unsigned long flags;

	if (!block)
ffffffffc0202cf8:	c179                	beqz	a0,ffffffffc0202dbe <kfree+0xc6>
{
ffffffffc0202cfa:	1101                	addi	sp,sp,-32
ffffffffc0202cfc:	e822                	sd	s0,16(sp)
ffffffffc0202cfe:	ec06                	sd	ra,24(sp)
ffffffffc0202d00:	e426                	sd	s1,8(sp)
		return;

	if (!((unsigned long)block & (PAGE_SIZE - 1)))
ffffffffc0202d02:	03451793          	slli	a5,a0,0x34
ffffffffc0202d06:	842a                	mv	s0,a0
ffffffffc0202d08:	e7d1                	bnez	a5,ffffffffc0202d94 <kfree+0x9c>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0202d0a:	100027f3          	csrr	a5,sstatus
ffffffffc0202d0e:	8b89                	andi	a5,a5,2
ffffffffc0202d10:	ebd9                	bnez	a5,ffffffffc0202da6 <kfree+0xae>
	{
		/* might be on the big block list */
		spin_lock_irqsave(&block_lock, flags);
		for (bb = bigblocks; bb; last = &bb->next, bb = bb->next)
ffffffffc0202d12:	000a2797          	auipc	a5,0xa2
ffffffffc0202d16:	d1e7b783          	ld	a5,-738(a5) # ffffffffc02a4a30 <bigblocks>
    return 0;
ffffffffc0202d1a:	4601                	li	a2,0
ffffffffc0202d1c:	cfa5                	beqz	a5,ffffffffc0202d94 <kfree+0x9c>
	bigblock_t *bb, **last = &bigblocks;
ffffffffc0202d1e:	000a2697          	auipc	a3,0xa2
ffffffffc0202d22:	d1268693          	addi	a3,a3,-750 # ffffffffc02a4a30 <bigblocks>
ffffffffc0202d26:	a021                	j	ffffffffc0202d2e <kfree+0x36>
		for (bb = bigblocks; bb; last = &bb->next, bb = bb->next)
ffffffffc0202d28:	01048693          	addi	a3,s1,16
ffffffffc0202d2c:	c3ad                	beqz	a5,ffffffffc0202d8e <kfree+0x96>
		{
			if (bb->pages == block)
ffffffffc0202d2e:	6798                	ld	a4,8(a5)
ffffffffc0202d30:	84be                	mv	s1,a5
ffffffffc0202d32:	6b9c                	ld	a5,16(a5)
ffffffffc0202d34:	fe871ae3          	bne	a4,s0,ffffffffc0202d28 <kfree+0x30>
			{
				*last = bb->next;
ffffffffc0202d38:	e29c                	sd	a5,0(a3)
    if (flag)
ffffffffc0202d3a:	ee3d                	bnez	a2,ffffffffc0202db8 <kfree+0xc0>
    return pa2page(PADDR(kva));
ffffffffc0202d3c:	c02007b7          	lui	a5,0xc0200
				spin_unlock_irqrestore(&block_lock, flags);
				__slob_free_pages((unsigned long)block, bb->order);
ffffffffc0202d40:	4098                	lw	a4,0(s1)
ffffffffc0202d42:	08f46b63          	bltu	s0,a5,ffffffffc0202dd8 <kfree+0xe0>
ffffffffc0202d46:	000a2697          	auipc	a3,0xa2
ffffffffc0202d4a:	d226b683          	ld	a3,-734(a3) # ffffffffc02a4a68 <va_pa_offset>
ffffffffc0202d4e:	8c15                	sub	s0,s0,a3
    if (PPN(pa) >= npage)
ffffffffc0202d50:	8031                	srli	s0,s0,0xc
ffffffffc0202d52:	000a2797          	auipc	a5,0xa2
ffffffffc0202d56:	cce7b783          	ld	a5,-818(a5) # ffffffffc02a4a20 <npage>
ffffffffc0202d5a:	06f47363          	bgeu	s0,a5,ffffffffc0202dc0 <kfree+0xc8>
    return &pages[PPN(pa) - nbase];
ffffffffc0202d5e:	00004517          	auipc	a0,0x4
ffffffffc0202d62:	fb253503          	ld	a0,-78(a0) # ffffffffc0206d10 <nbase>
ffffffffc0202d66:	8c09                	sub	s0,s0,a0
ffffffffc0202d68:	041a                	slli	s0,s0,0x6
	free_pages(kva2page(kva), 1 << order);
ffffffffc0202d6a:	000a2517          	auipc	a0,0xa2
ffffffffc0202d6e:	d0e53503          	ld	a0,-754(a0) # ffffffffc02a4a78 <pages>
ffffffffc0202d72:	4585                	li	a1,1
ffffffffc0202d74:	9522                	add	a0,a0,s0
ffffffffc0202d76:	00e595bb          	sllw	a1,a1,a4
ffffffffc0202d7a:	83cfe0ef          	jal	ra,ffffffffc0200db6 <free_pages>
		spin_unlock_irqrestore(&block_lock, flags);
	}

	slob_free((slob_t *)block - 1, 0);
	return;
}
ffffffffc0202d7e:	6442                	ld	s0,16(sp)
ffffffffc0202d80:	60e2                	ld	ra,24(sp)
				slob_free(bb, sizeof(bigblock_t));
ffffffffc0202d82:	8526                	mv	a0,s1
}
ffffffffc0202d84:	64a2                	ld	s1,8(sp)
				slob_free(bb, sizeof(bigblock_t));
ffffffffc0202d86:	45e1                	li	a1,24
}
ffffffffc0202d88:	6105                	addi	sp,sp,32
	slob_free((slob_t *)block - 1, 0);
ffffffffc0202d8a:	ca3ff06f          	j	ffffffffc0202a2c <slob_free>
ffffffffc0202d8e:	c219                	beqz	a2,ffffffffc0202d94 <kfree+0x9c>
        intr_enable();
ffffffffc0202d90:	b83fd0ef          	jal	ra,ffffffffc0200912 <intr_enable>
ffffffffc0202d94:	ff040513          	addi	a0,s0,-16
}
ffffffffc0202d98:	6442                	ld	s0,16(sp)
ffffffffc0202d9a:	60e2                	ld	ra,24(sp)
ffffffffc0202d9c:	64a2                	ld	s1,8(sp)
	slob_free((slob_t *)block - 1, 0);
ffffffffc0202d9e:	4581                	li	a1,0
}
ffffffffc0202da0:	6105                	addi	sp,sp,32
	slob_free((slob_t *)block - 1, 0);
ffffffffc0202da2:	c8bff06f          	j	ffffffffc0202a2c <slob_free>
        intr_disable();
ffffffffc0202da6:	b73fd0ef          	jal	ra,ffffffffc0200918 <intr_disable>
		for (bb = bigblocks; bb; last = &bb->next, bb = bb->next)
ffffffffc0202daa:	000a2797          	auipc	a5,0xa2
ffffffffc0202dae:	c867b783          	ld	a5,-890(a5) # ffffffffc02a4a30 <bigblocks>
        return 1;
ffffffffc0202db2:	4605                	li	a2,1
ffffffffc0202db4:	f7ad                	bnez	a5,ffffffffc0202d1e <kfree+0x26>
ffffffffc0202db6:	bfe9                	j	ffffffffc0202d90 <kfree+0x98>
        intr_enable();
ffffffffc0202db8:	b5bfd0ef          	jal	ra,ffffffffc0200912 <intr_enable>
ffffffffc0202dbc:	b741                	j	ffffffffc0202d3c <kfree+0x44>
ffffffffc0202dbe:	8082                	ret
        panic("pa2page called with invalid pa");
ffffffffc0202dc0:	00003617          	auipc	a2,0x3
ffffffffc0202dc4:	a6860613          	addi	a2,a2,-1432 # ffffffffc0205828 <commands+0x560>
ffffffffc0202dc8:	06900593          	li	a1,105
ffffffffc0202dcc:	00003517          	auipc	a0,0x3
ffffffffc0202dd0:	a7c50513          	addi	a0,a0,-1412 # ffffffffc0205848 <commands+0x580>
ffffffffc0202dd4:	c0afd0ef          	jal	ra,ffffffffc02001de <__panic>
    return pa2page(PADDR(kva));
ffffffffc0202dd8:	86a2                	mv	a3,s0
ffffffffc0202dda:	00003617          	auipc	a2,0x3
ffffffffc0202dde:	bd660613          	addi	a2,a2,-1066 # ffffffffc02059b0 <commands+0x6e8>
ffffffffc0202de2:	07700593          	li	a1,119
ffffffffc0202de6:	00003517          	auipc	a0,0x3
ffffffffc0202dea:	a6250513          	addi	a0,a0,-1438 # ffffffffc0205848 <commands+0x580>
ffffffffc0202dee:	bf0fd0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0202df2 <best_fit_init>:
    elm->prev = elm->next = elm;
ffffffffc0202df2:	000a2797          	auipc	a5,0xa2
ffffffffc0202df6:	c8e78793          	addi	a5,a5,-882 # ffffffffc02a4a80 <free_area>
ffffffffc0202dfa:	e79c                	sd	a5,8(a5)
ffffffffc0202dfc:	e39c                	sd	a5,0(a5)
#define nr_free (free_area.nr_free)

static void
best_fit_init(void) {
    list_init(&free_list);
    nr_free = 0;
ffffffffc0202dfe:	0007a823          	sw	zero,16(a5)
}
ffffffffc0202e02:	8082                	ret

ffffffffc0202e04 <best_fit_nr_free_pages>:
}

static size_t
best_fit_nr_free_pages(void) {
    return nr_free;
}
ffffffffc0202e04:	000a2517          	auipc	a0,0xa2
ffffffffc0202e08:	c8c56503          	lwu	a0,-884(a0) # ffffffffc02a4a90 <free_area+0x10>
ffffffffc0202e0c:	8082                	ret

ffffffffc0202e0e <default_check>:

// below code is used to check the first fit allocation algorithm (your EXERCISE 1)
// NOTICE: You SHOULD NOT CHANGE basic_check, default_check functions!
static void
default_check(void)
{
ffffffffc0202e0e:	715d                	addi	sp,sp,-80
ffffffffc0202e10:	e0a2                	sd	s0,64(sp)
    return listelm->next;
ffffffffc0202e12:	000a2417          	auipc	s0,0xa2
ffffffffc0202e16:	c6e40413          	addi	s0,s0,-914 # ffffffffc02a4a80 <free_area>
ffffffffc0202e1a:	641c                	ld	a5,8(s0)
ffffffffc0202e1c:	e486                	sd	ra,72(sp)
ffffffffc0202e1e:	fc26                	sd	s1,56(sp)
ffffffffc0202e20:	f84a                	sd	s2,48(sp)
ffffffffc0202e22:	f44e                	sd	s3,40(sp)
ffffffffc0202e24:	f052                	sd	s4,32(sp)
ffffffffc0202e26:	ec56                	sd	s5,24(sp)
ffffffffc0202e28:	e85a                	sd	s6,16(sp)
ffffffffc0202e2a:	e45e                	sd	s7,8(sp)
ffffffffc0202e2c:	e062                	sd	s8,0(sp)
    int count = 0, total = 0;
    list_entry_t *le = &free_list;
    while ((le = list_next(le)) != &free_list)
ffffffffc0202e2e:	2a878d63          	beq	a5,s0,ffffffffc02030e8 <default_check+0x2da>
    int count = 0, total = 0;
ffffffffc0202e32:	4481                	li	s1,0
ffffffffc0202e34:	4901                	li	s2,0
 * test_bit - Determine whether a bit is set
 * @nr:     the bit to test
 * @addr:   the address to count from
 * */
static inline bool test_bit(int nr, volatile void *addr) {
    return (((*(volatile unsigned long *)addr) >> nr) & 1);
ffffffffc0202e36:	ff07b703          	ld	a4,-16(a5)
    {
        struct Page *p = le2page(le, page_link);
        assert(PageProperty(p));
ffffffffc0202e3a:	8b09                	andi	a4,a4,2
ffffffffc0202e3c:	2a070a63          	beqz	a4,ffffffffc02030f0 <default_check+0x2e2>
        count++, total += p->property;
ffffffffc0202e40:	ff87a703          	lw	a4,-8(a5)
ffffffffc0202e44:	679c                	ld	a5,8(a5)
ffffffffc0202e46:	2905                	addiw	s2,s2,1
ffffffffc0202e48:	9cb9                	addw	s1,s1,a4
    while ((le = list_next(le)) != &free_list)
ffffffffc0202e4a:	fe8796e3          	bne	a5,s0,ffffffffc0202e36 <default_check+0x28>
ffffffffc0202e4e:	89a6                	mv	s3,s1
    }
    assert(total == nr_free_pages());
ffffffffc0202e50:	fa7fd0ef          	jal	ra,ffffffffc0200df6 <nr_free_pages>
ffffffffc0202e54:	6f351e63          	bne	a0,s3,ffffffffc0203550 <default_check+0x742>
    assert((p0 = alloc_page()) != NULL);
ffffffffc0202e58:	4505                	li	a0,1
ffffffffc0202e5a:	f1dfd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0202e5e:	8aaa                	mv	s5,a0
ffffffffc0202e60:	42050863          	beqz	a0,ffffffffc0203290 <default_check+0x482>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0202e64:	4505                	li	a0,1
ffffffffc0202e66:	f11fd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0202e6a:	89aa                	mv	s3,a0
ffffffffc0202e6c:	70050263          	beqz	a0,ffffffffc0203570 <default_check+0x762>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0202e70:	4505                	li	a0,1
ffffffffc0202e72:	f05fd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0202e76:	8a2a                	mv	s4,a0
ffffffffc0202e78:	48050c63          	beqz	a0,ffffffffc0203310 <default_check+0x502>
    assert(p0 != p1 && p0 != p2 && p1 != p2);
ffffffffc0202e7c:	293a8a63          	beq	s5,s3,ffffffffc0203110 <default_check+0x302>
ffffffffc0202e80:	28aa8863          	beq	s5,a0,ffffffffc0203110 <default_check+0x302>
ffffffffc0202e84:	28a98663          	beq	s3,a0,ffffffffc0203110 <default_check+0x302>
    assert(page_ref(p0) == 0 && page_ref(p1) == 0 && page_ref(p2) == 0);
ffffffffc0202e88:	000aa783          	lw	a5,0(s5)
ffffffffc0202e8c:	2a079263          	bnez	a5,ffffffffc0203130 <default_check+0x322>
ffffffffc0202e90:	0009a783          	lw	a5,0(s3)
ffffffffc0202e94:	28079e63          	bnez	a5,ffffffffc0203130 <default_check+0x322>
ffffffffc0202e98:	411c                	lw	a5,0(a0)
ffffffffc0202e9a:	28079b63          	bnez	a5,ffffffffc0203130 <default_check+0x322>
    return page - pages + nbase;
ffffffffc0202e9e:	000a2797          	auipc	a5,0xa2
ffffffffc0202ea2:	bda7b783          	ld	a5,-1062(a5) # ffffffffc02a4a78 <pages>
ffffffffc0202ea6:	40fa8733          	sub	a4,s5,a5
ffffffffc0202eaa:	00004617          	auipc	a2,0x4
ffffffffc0202eae:	e6663603          	ld	a2,-410(a2) # ffffffffc0206d10 <nbase>
ffffffffc0202eb2:	8719                	srai	a4,a4,0x6
ffffffffc0202eb4:	9732                	add	a4,a4,a2
    assert(page2pa(p0) < npage * PGSIZE);
ffffffffc0202eb6:	000a2697          	auipc	a3,0xa2
ffffffffc0202eba:	b6a6b683          	ld	a3,-1174(a3) # ffffffffc02a4a20 <npage>
ffffffffc0202ebe:	06b2                	slli	a3,a3,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc0202ec0:	0732                	slli	a4,a4,0xc
ffffffffc0202ec2:	28d77763          	bgeu	a4,a3,ffffffffc0203150 <default_check+0x342>
    return page - pages + nbase;
ffffffffc0202ec6:	40f98733          	sub	a4,s3,a5
ffffffffc0202eca:	8719                	srai	a4,a4,0x6
ffffffffc0202ecc:	9732                	add	a4,a4,a2
    return page2ppn(page) << PGSHIFT;
ffffffffc0202ece:	0732                	slli	a4,a4,0xc
    assert(page2pa(p1) < npage * PGSIZE);
ffffffffc0202ed0:	4cd77063          	bgeu	a4,a3,ffffffffc0203390 <default_check+0x582>
    return page - pages + nbase;
ffffffffc0202ed4:	40f507b3          	sub	a5,a0,a5
ffffffffc0202ed8:	8799                	srai	a5,a5,0x6
ffffffffc0202eda:	97b2                	add	a5,a5,a2
    return page2ppn(page) << PGSHIFT;
ffffffffc0202edc:	07b2                	slli	a5,a5,0xc
    assert(page2pa(p2) < npage * PGSIZE);
ffffffffc0202ede:	30d7f963          	bgeu	a5,a3,ffffffffc02031f0 <default_check+0x3e2>
    assert(alloc_page() == NULL);
ffffffffc0202ee2:	4505                	li	a0,1
    list_entry_t free_list_store = free_list;
ffffffffc0202ee4:	00043c03          	ld	s8,0(s0)
ffffffffc0202ee8:	00843b83          	ld	s7,8(s0)
    unsigned int nr_free_store = nr_free;
ffffffffc0202eec:	01042b03          	lw	s6,16(s0)
    elm->prev = elm->next = elm;
ffffffffc0202ef0:	e400                	sd	s0,8(s0)
ffffffffc0202ef2:	e000                	sd	s0,0(s0)
    nr_free = 0;
ffffffffc0202ef4:	000a2797          	auipc	a5,0xa2
ffffffffc0202ef8:	b807ae23          	sw	zero,-1124(a5) # ffffffffc02a4a90 <free_area+0x10>
    assert(alloc_page() == NULL);
ffffffffc0202efc:	e7bfd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0202f00:	2c051863          	bnez	a0,ffffffffc02031d0 <default_check+0x3c2>
    free_page(p0);
ffffffffc0202f04:	4585                	li	a1,1
ffffffffc0202f06:	8556                	mv	a0,s5
ffffffffc0202f08:	eaffd0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    free_page(p1);
ffffffffc0202f0c:	4585                	li	a1,1
ffffffffc0202f0e:	854e                	mv	a0,s3
ffffffffc0202f10:	ea7fd0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    free_page(p2);
ffffffffc0202f14:	4585                	li	a1,1
ffffffffc0202f16:	8552                	mv	a0,s4
ffffffffc0202f18:	e9ffd0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    assert(nr_free == 3);
ffffffffc0202f1c:	4818                	lw	a4,16(s0)
ffffffffc0202f1e:	478d                	li	a5,3
ffffffffc0202f20:	28f71863          	bne	a4,a5,ffffffffc02031b0 <default_check+0x3a2>
    assert((p0 = alloc_page()) != NULL);
ffffffffc0202f24:	4505                	li	a0,1
ffffffffc0202f26:	e51fd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0202f2a:	89aa                	mv	s3,a0
ffffffffc0202f2c:	26050263          	beqz	a0,ffffffffc0203190 <default_check+0x382>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0202f30:	4505                	li	a0,1
ffffffffc0202f32:	e45fd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0202f36:	8aaa                	mv	s5,a0
ffffffffc0202f38:	3a050c63          	beqz	a0,ffffffffc02032f0 <default_check+0x4e2>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0202f3c:	4505                	li	a0,1
ffffffffc0202f3e:	e39fd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0202f42:	8a2a                	mv	s4,a0
ffffffffc0202f44:	38050663          	beqz	a0,ffffffffc02032d0 <default_check+0x4c2>
    assert(alloc_page() == NULL);
ffffffffc0202f48:	4505                	li	a0,1
ffffffffc0202f4a:	e2dfd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0202f4e:	36051163          	bnez	a0,ffffffffc02032b0 <default_check+0x4a2>
    free_page(p0);
ffffffffc0202f52:	4585                	li	a1,1
ffffffffc0202f54:	854e                	mv	a0,s3
ffffffffc0202f56:	e61fd0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    assert(!list_empty(&free_list));
ffffffffc0202f5a:	641c                	ld	a5,8(s0)
ffffffffc0202f5c:	20878a63          	beq	a5,s0,ffffffffc0203170 <default_check+0x362>
    assert((p = alloc_page()) == p0);
ffffffffc0202f60:	4505                	li	a0,1
ffffffffc0202f62:	e15fd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0202f66:	30a99563          	bne	s3,a0,ffffffffc0203270 <default_check+0x462>
    assert(alloc_page() == NULL);
ffffffffc0202f6a:	4505                	li	a0,1
ffffffffc0202f6c:	e0bfd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0202f70:	2e051063          	bnez	a0,ffffffffc0203250 <default_check+0x442>
    assert(nr_free == 0);
ffffffffc0202f74:	481c                	lw	a5,16(s0)
ffffffffc0202f76:	2a079d63          	bnez	a5,ffffffffc0203230 <default_check+0x422>
    free_page(p);
ffffffffc0202f7a:	854e                	mv	a0,s3
ffffffffc0202f7c:	4585                	li	a1,1
    free_list = free_list_store;
ffffffffc0202f7e:	01843023          	sd	s8,0(s0)
ffffffffc0202f82:	01743423          	sd	s7,8(s0)
    nr_free = nr_free_store;
ffffffffc0202f86:	01642823          	sw	s6,16(s0)
    free_page(p);
ffffffffc0202f8a:	e2dfd0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    free_page(p1);
ffffffffc0202f8e:	4585                	li	a1,1
ffffffffc0202f90:	8556                	mv	a0,s5
ffffffffc0202f92:	e25fd0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    free_page(p2);
ffffffffc0202f96:	4585                	li	a1,1
ffffffffc0202f98:	8552                	mv	a0,s4
ffffffffc0202f9a:	e1dfd0ef          	jal	ra,ffffffffc0200db6 <free_pages>

    basic_check();

    struct Page *p0 = alloc_pages(5), *p1, *p2;
ffffffffc0202f9e:	4515                	li	a0,5
ffffffffc0202fa0:	dd7fd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0202fa4:	89aa                	mv	s3,a0
    assert(p0 != NULL);
ffffffffc0202fa6:	26050563          	beqz	a0,ffffffffc0203210 <default_check+0x402>
ffffffffc0202faa:	651c                	ld	a5,8(a0)
ffffffffc0202fac:	8385                	srli	a5,a5,0x1
ffffffffc0202fae:	8b85                	andi	a5,a5,1
    assert(!PageProperty(p0));
ffffffffc0202fb0:	54079063          	bnez	a5,ffffffffc02034f0 <default_check+0x6e2>

    list_entry_t free_list_store = free_list;
    list_init(&free_list);
    assert(list_empty(&free_list));
    assert(alloc_page() == NULL);
ffffffffc0202fb4:	4505                	li	a0,1
    list_entry_t free_list_store = free_list;
ffffffffc0202fb6:	00043b03          	ld	s6,0(s0)
ffffffffc0202fba:	00843a83          	ld	s5,8(s0)
ffffffffc0202fbe:	e000                	sd	s0,0(s0)
ffffffffc0202fc0:	e400                	sd	s0,8(s0)
    assert(alloc_page() == NULL);
ffffffffc0202fc2:	db5fd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0202fc6:	50051563          	bnez	a0,ffffffffc02034d0 <default_check+0x6c2>

    unsigned int nr_free_store = nr_free;
    nr_free = 0;

    free_pages(p0 + 2, 3);
ffffffffc0202fca:	08098a13          	addi	s4,s3,128
ffffffffc0202fce:	8552                	mv	a0,s4
ffffffffc0202fd0:	458d                	li	a1,3
    unsigned int nr_free_store = nr_free;
ffffffffc0202fd2:	01042b83          	lw	s7,16(s0)
    nr_free = 0;
ffffffffc0202fd6:	000a2797          	auipc	a5,0xa2
ffffffffc0202fda:	aa07ad23          	sw	zero,-1350(a5) # ffffffffc02a4a90 <free_area+0x10>
    free_pages(p0 + 2, 3);
ffffffffc0202fde:	dd9fd0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    assert(alloc_pages(4) == NULL);
ffffffffc0202fe2:	4511                	li	a0,4
ffffffffc0202fe4:	d93fd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0202fe8:	4c051463          	bnez	a0,ffffffffc02034b0 <default_check+0x6a2>
ffffffffc0202fec:	0889b783          	ld	a5,136(s3)
ffffffffc0202ff0:	8385                	srli	a5,a5,0x1
ffffffffc0202ff2:	8b85                	andi	a5,a5,1
    assert(PageProperty(p0 + 2) && p0[2].property == 3);
ffffffffc0202ff4:	48078e63          	beqz	a5,ffffffffc0203490 <default_check+0x682>
ffffffffc0202ff8:	0909a703          	lw	a4,144(s3)
ffffffffc0202ffc:	478d                	li	a5,3
ffffffffc0202ffe:	48f71963          	bne	a4,a5,ffffffffc0203490 <default_check+0x682>
    assert((p1 = alloc_pages(3)) != NULL);
ffffffffc0203002:	450d                	li	a0,3
ffffffffc0203004:	d73fd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0203008:	8c2a                	mv	s8,a0
ffffffffc020300a:	46050363          	beqz	a0,ffffffffc0203470 <default_check+0x662>
    assert(alloc_page() == NULL);
ffffffffc020300e:	4505                	li	a0,1
ffffffffc0203010:	d67fd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0203014:	42051e63          	bnez	a0,ffffffffc0203450 <default_check+0x642>
    assert(p0 + 2 == p1);
ffffffffc0203018:	418a1c63          	bne	s4,s8,ffffffffc0203430 <default_check+0x622>

    p2 = p0 + 1;
    free_page(p0);
ffffffffc020301c:	4585                	li	a1,1
ffffffffc020301e:	854e                	mv	a0,s3
ffffffffc0203020:	d97fd0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    free_pages(p1, 3);
ffffffffc0203024:	458d                	li	a1,3
ffffffffc0203026:	8552                	mv	a0,s4
ffffffffc0203028:	d8ffd0ef          	jal	ra,ffffffffc0200db6 <free_pages>
ffffffffc020302c:	0089b783          	ld	a5,8(s3)
    p2 = p0 + 1;
ffffffffc0203030:	04098c13          	addi	s8,s3,64
ffffffffc0203034:	8385                	srli	a5,a5,0x1
ffffffffc0203036:	8b85                	andi	a5,a5,1
    assert(PageProperty(p0) && p0->property == 1);
ffffffffc0203038:	3c078c63          	beqz	a5,ffffffffc0203410 <default_check+0x602>
ffffffffc020303c:	0109a703          	lw	a4,16(s3)
ffffffffc0203040:	4785                	li	a5,1
ffffffffc0203042:	3cf71763          	bne	a4,a5,ffffffffc0203410 <default_check+0x602>
ffffffffc0203046:	008a3783          	ld	a5,8(s4) # 1008 <_binary_obj___user_faultread_out_size-0x86b0>
ffffffffc020304a:	8385                	srli	a5,a5,0x1
ffffffffc020304c:	8b85                	andi	a5,a5,1
    assert(PageProperty(p1) && p1->property == 3);
ffffffffc020304e:	3a078163          	beqz	a5,ffffffffc02033f0 <default_check+0x5e2>
ffffffffc0203052:	010a2703          	lw	a4,16(s4)
ffffffffc0203056:	478d                	li	a5,3
ffffffffc0203058:	38f71c63          	bne	a4,a5,ffffffffc02033f0 <default_check+0x5e2>

    assert((p0 = alloc_page()) == p2 - 1);
ffffffffc020305c:	4505                	li	a0,1
ffffffffc020305e:	d19fd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0203062:	36a99763          	bne	s3,a0,ffffffffc02033d0 <default_check+0x5c2>
    free_page(p0);
ffffffffc0203066:	4585                	li	a1,1
ffffffffc0203068:	d4ffd0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    assert((p0 = alloc_pages(2)) == p2 + 1);
ffffffffc020306c:	4509                	li	a0,2
ffffffffc020306e:	d09fd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0203072:	32aa1f63          	bne	s4,a0,ffffffffc02033b0 <default_check+0x5a2>

    free_pages(p0, 2);
ffffffffc0203076:	4589                	li	a1,2
ffffffffc0203078:	d3ffd0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    free_page(p2);
ffffffffc020307c:	4585                	li	a1,1
ffffffffc020307e:	8562                	mv	a0,s8
ffffffffc0203080:	d37fd0ef          	jal	ra,ffffffffc0200db6 <free_pages>

    assert((p0 = alloc_pages(5)) != NULL);
ffffffffc0203084:	4515                	li	a0,5
ffffffffc0203086:	cf1fd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc020308a:	89aa                	mv	s3,a0
ffffffffc020308c:	48050263          	beqz	a0,ffffffffc0203510 <default_check+0x702>
    assert(alloc_page() == NULL);
ffffffffc0203090:	4505                	li	a0,1
ffffffffc0203092:	ce5fd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc0203096:	2c051d63          	bnez	a0,ffffffffc0203370 <default_check+0x562>

    assert(nr_free == 0);
ffffffffc020309a:	481c                	lw	a5,16(s0)
ffffffffc020309c:	2a079a63          	bnez	a5,ffffffffc0203350 <default_check+0x542>
    nr_free = nr_free_store;

    free_list = free_list_store;
    free_pages(p0, 5);
ffffffffc02030a0:	4595                	li	a1,5
ffffffffc02030a2:	854e                	mv	a0,s3
    nr_free = nr_free_store;
ffffffffc02030a4:	01742823          	sw	s7,16(s0)
    free_list = free_list_store;
ffffffffc02030a8:	01643023          	sd	s6,0(s0)
ffffffffc02030ac:	01543423          	sd	s5,8(s0)
    free_pages(p0, 5);
ffffffffc02030b0:	d07fd0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    return listelm->next;
ffffffffc02030b4:	641c                	ld	a5,8(s0)

    le = &free_list;
    while ((le = list_next(le)) != &free_list)
ffffffffc02030b6:	00878963          	beq	a5,s0,ffffffffc02030c8 <default_check+0x2ba>
    {
        struct Page *p = le2page(le, page_link);
        count--, total -= p->property;
ffffffffc02030ba:	ff87a703          	lw	a4,-8(a5)
ffffffffc02030be:	679c                	ld	a5,8(a5)
ffffffffc02030c0:	397d                	addiw	s2,s2,-1
ffffffffc02030c2:	9c99                	subw	s1,s1,a4
    while ((le = list_next(le)) != &free_list)
ffffffffc02030c4:	fe879be3          	bne	a5,s0,ffffffffc02030ba <default_check+0x2ac>
    }
    assert(count == 0);
ffffffffc02030c8:	26091463          	bnez	s2,ffffffffc0203330 <default_check+0x522>
    assert(total == 0);
ffffffffc02030cc:	46049263          	bnez	s1,ffffffffc0203530 <default_check+0x722>
}
ffffffffc02030d0:	60a6                	ld	ra,72(sp)
ffffffffc02030d2:	6406                	ld	s0,64(sp)
ffffffffc02030d4:	74e2                	ld	s1,56(sp)
ffffffffc02030d6:	7942                	ld	s2,48(sp)
ffffffffc02030d8:	79a2                	ld	s3,40(sp)
ffffffffc02030da:	7a02                	ld	s4,32(sp)
ffffffffc02030dc:	6ae2                	ld	s5,24(sp)
ffffffffc02030de:	6b42                	ld	s6,16(sp)
ffffffffc02030e0:	6ba2                	ld	s7,8(sp)
ffffffffc02030e2:	6c02                	ld	s8,0(sp)
ffffffffc02030e4:	6161                	addi	sp,sp,80
ffffffffc02030e6:	8082                	ret
    while ((le = list_next(le)) != &free_list)
ffffffffc02030e8:	4981                	li	s3,0
    int count = 0, total = 0;
ffffffffc02030ea:	4481                	li	s1,0
ffffffffc02030ec:	4901                	li	s2,0
ffffffffc02030ee:	b38d                	j	ffffffffc0202e50 <default_check+0x42>
        assert(PageProperty(p));
ffffffffc02030f0:	00003697          	auipc	a3,0x3
ffffffffc02030f4:	14868693          	addi	a3,a3,328 # ffffffffc0206238 <commands+0xf70>
ffffffffc02030f8:	00002617          	auipc	a2,0x2
ffffffffc02030fc:	7c860613          	addi	a2,a2,1992 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203100:	0cc00593          	li	a1,204
ffffffffc0203104:	00003517          	auipc	a0,0x3
ffffffffc0203108:	14450513          	addi	a0,a0,324 # ffffffffc0206248 <commands+0xf80>
ffffffffc020310c:	8d2fd0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(p0 != p1 && p0 != p2 && p1 != p2);
ffffffffc0203110:	00003697          	auipc	a3,0x3
ffffffffc0203114:	1d068693          	addi	a3,a3,464 # ffffffffc02062e0 <commands+0x1018>
ffffffffc0203118:	00002617          	auipc	a2,0x2
ffffffffc020311c:	7a860613          	addi	a2,a2,1960 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203120:	09700593          	li	a1,151
ffffffffc0203124:	00003517          	auipc	a0,0x3
ffffffffc0203128:	12450513          	addi	a0,a0,292 # ffffffffc0206248 <commands+0xf80>
ffffffffc020312c:	8b2fd0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page_ref(p0) == 0 && page_ref(p1) == 0 && page_ref(p2) == 0);
ffffffffc0203130:	00003697          	auipc	a3,0x3
ffffffffc0203134:	1d868693          	addi	a3,a3,472 # ffffffffc0206308 <commands+0x1040>
ffffffffc0203138:	00002617          	auipc	a2,0x2
ffffffffc020313c:	78860613          	addi	a2,a2,1928 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203140:	09800593          	li	a1,152
ffffffffc0203144:	00003517          	auipc	a0,0x3
ffffffffc0203148:	10450513          	addi	a0,a0,260 # ffffffffc0206248 <commands+0xf80>
ffffffffc020314c:	892fd0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page2pa(p0) < npage * PGSIZE);
ffffffffc0203150:	00003697          	auipc	a3,0x3
ffffffffc0203154:	1f868693          	addi	a3,a3,504 # ffffffffc0206348 <commands+0x1080>
ffffffffc0203158:	00002617          	auipc	a2,0x2
ffffffffc020315c:	76860613          	addi	a2,a2,1896 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203160:	09a00593          	li	a1,154
ffffffffc0203164:	00003517          	auipc	a0,0x3
ffffffffc0203168:	0e450513          	addi	a0,a0,228 # ffffffffc0206248 <commands+0xf80>
ffffffffc020316c:	872fd0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(!list_empty(&free_list));
ffffffffc0203170:	00003697          	auipc	a3,0x3
ffffffffc0203174:	26068693          	addi	a3,a3,608 # ffffffffc02063d0 <commands+0x1108>
ffffffffc0203178:	00002617          	auipc	a2,0x2
ffffffffc020317c:	74860613          	addi	a2,a2,1864 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203180:	0b300593          	li	a1,179
ffffffffc0203184:	00003517          	auipc	a0,0x3
ffffffffc0203188:	0c450513          	addi	a0,a0,196 # ffffffffc0206248 <commands+0xf80>
ffffffffc020318c:	852fd0ef          	jal	ra,ffffffffc02001de <__panic>
    assert((p0 = alloc_page()) != NULL);
ffffffffc0203190:	00003697          	auipc	a3,0x3
ffffffffc0203194:	0f068693          	addi	a3,a3,240 # ffffffffc0206280 <commands+0xfb8>
ffffffffc0203198:	00002617          	auipc	a2,0x2
ffffffffc020319c:	72860613          	addi	a2,a2,1832 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02031a0:	0ac00593          	li	a1,172
ffffffffc02031a4:	00003517          	auipc	a0,0x3
ffffffffc02031a8:	0a450513          	addi	a0,a0,164 # ffffffffc0206248 <commands+0xf80>
ffffffffc02031ac:	832fd0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(nr_free == 3);
ffffffffc02031b0:	00003697          	auipc	a3,0x3
ffffffffc02031b4:	21068693          	addi	a3,a3,528 # ffffffffc02063c0 <commands+0x10f8>
ffffffffc02031b8:	00002617          	auipc	a2,0x2
ffffffffc02031bc:	70860613          	addi	a2,a2,1800 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02031c0:	0aa00593          	li	a1,170
ffffffffc02031c4:	00003517          	auipc	a0,0x3
ffffffffc02031c8:	08450513          	addi	a0,a0,132 # ffffffffc0206248 <commands+0xf80>
ffffffffc02031cc:	812fd0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(alloc_page() == NULL);
ffffffffc02031d0:	00003697          	auipc	a3,0x3
ffffffffc02031d4:	1d868693          	addi	a3,a3,472 # ffffffffc02063a8 <commands+0x10e0>
ffffffffc02031d8:	00002617          	auipc	a2,0x2
ffffffffc02031dc:	6e860613          	addi	a2,a2,1768 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02031e0:	0a500593          	li	a1,165
ffffffffc02031e4:	00003517          	auipc	a0,0x3
ffffffffc02031e8:	06450513          	addi	a0,a0,100 # ffffffffc0206248 <commands+0xf80>
ffffffffc02031ec:	ff3fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page2pa(p2) < npage * PGSIZE);
ffffffffc02031f0:	00003697          	auipc	a3,0x3
ffffffffc02031f4:	19868693          	addi	a3,a3,408 # ffffffffc0206388 <commands+0x10c0>
ffffffffc02031f8:	00002617          	auipc	a2,0x2
ffffffffc02031fc:	6c860613          	addi	a2,a2,1736 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203200:	09c00593          	li	a1,156
ffffffffc0203204:	00003517          	auipc	a0,0x3
ffffffffc0203208:	04450513          	addi	a0,a0,68 # ffffffffc0206248 <commands+0xf80>
ffffffffc020320c:	fd3fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(p0 != NULL);
ffffffffc0203210:	00003697          	auipc	a3,0x3
ffffffffc0203214:	20868693          	addi	a3,a3,520 # ffffffffc0206418 <commands+0x1150>
ffffffffc0203218:	00002617          	auipc	a2,0x2
ffffffffc020321c:	6a860613          	addi	a2,a2,1704 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203220:	0d400593          	li	a1,212
ffffffffc0203224:	00003517          	auipc	a0,0x3
ffffffffc0203228:	02450513          	addi	a0,a0,36 # ffffffffc0206248 <commands+0xf80>
ffffffffc020322c:	fb3fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(nr_free == 0);
ffffffffc0203230:	00003697          	auipc	a3,0x3
ffffffffc0203234:	1d868693          	addi	a3,a3,472 # ffffffffc0206408 <commands+0x1140>
ffffffffc0203238:	00002617          	auipc	a2,0x2
ffffffffc020323c:	68860613          	addi	a2,a2,1672 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203240:	0b900593          	li	a1,185
ffffffffc0203244:	00003517          	auipc	a0,0x3
ffffffffc0203248:	00450513          	addi	a0,a0,4 # ffffffffc0206248 <commands+0xf80>
ffffffffc020324c:	f93fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(alloc_page() == NULL);
ffffffffc0203250:	00003697          	auipc	a3,0x3
ffffffffc0203254:	15868693          	addi	a3,a3,344 # ffffffffc02063a8 <commands+0x10e0>
ffffffffc0203258:	00002617          	auipc	a2,0x2
ffffffffc020325c:	66860613          	addi	a2,a2,1640 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203260:	0b700593          	li	a1,183
ffffffffc0203264:	00003517          	auipc	a0,0x3
ffffffffc0203268:	fe450513          	addi	a0,a0,-28 # ffffffffc0206248 <commands+0xf80>
ffffffffc020326c:	f73fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert((p = alloc_page()) == p0);
ffffffffc0203270:	00003697          	auipc	a3,0x3
ffffffffc0203274:	17868693          	addi	a3,a3,376 # ffffffffc02063e8 <commands+0x1120>
ffffffffc0203278:	00002617          	auipc	a2,0x2
ffffffffc020327c:	64860613          	addi	a2,a2,1608 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203280:	0b600593          	li	a1,182
ffffffffc0203284:	00003517          	auipc	a0,0x3
ffffffffc0203288:	fc450513          	addi	a0,a0,-60 # ffffffffc0206248 <commands+0xf80>
ffffffffc020328c:	f53fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert((p0 = alloc_page()) != NULL);
ffffffffc0203290:	00003697          	auipc	a3,0x3
ffffffffc0203294:	ff068693          	addi	a3,a3,-16 # ffffffffc0206280 <commands+0xfb8>
ffffffffc0203298:	00002617          	auipc	a2,0x2
ffffffffc020329c:	62860613          	addi	a2,a2,1576 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02032a0:	09300593          	li	a1,147
ffffffffc02032a4:	00003517          	auipc	a0,0x3
ffffffffc02032a8:	fa450513          	addi	a0,a0,-92 # ffffffffc0206248 <commands+0xf80>
ffffffffc02032ac:	f33fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(alloc_page() == NULL);
ffffffffc02032b0:	00003697          	auipc	a3,0x3
ffffffffc02032b4:	0f868693          	addi	a3,a3,248 # ffffffffc02063a8 <commands+0x10e0>
ffffffffc02032b8:	00002617          	auipc	a2,0x2
ffffffffc02032bc:	60860613          	addi	a2,a2,1544 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02032c0:	0b000593          	li	a1,176
ffffffffc02032c4:	00003517          	auipc	a0,0x3
ffffffffc02032c8:	f8450513          	addi	a0,a0,-124 # ffffffffc0206248 <commands+0xf80>
ffffffffc02032cc:	f13fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert((p2 = alloc_page()) != NULL);
ffffffffc02032d0:	00003697          	auipc	a3,0x3
ffffffffc02032d4:	ff068693          	addi	a3,a3,-16 # ffffffffc02062c0 <commands+0xff8>
ffffffffc02032d8:	00002617          	auipc	a2,0x2
ffffffffc02032dc:	5e860613          	addi	a2,a2,1512 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02032e0:	0ae00593          	li	a1,174
ffffffffc02032e4:	00003517          	auipc	a0,0x3
ffffffffc02032e8:	f6450513          	addi	a0,a0,-156 # ffffffffc0206248 <commands+0xf80>
ffffffffc02032ec:	ef3fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert((p1 = alloc_page()) != NULL);
ffffffffc02032f0:	00003697          	auipc	a3,0x3
ffffffffc02032f4:	fb068693          	addi	a3,a3,-80 # ffffffffc02062a0 <commands+0xfd8>
ffffffffc02032f8:	00002617          	auipc	a2,0x2
ffffffffc02032fc:	5c860613          	addi	a2,a2,1480 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203300:	0ad00593          	li	a1,173
ffffffffc0203304:	00003517          	auipc	a0,0x3
ffffffffc0203308:	f4450513          	addi	a0,a0,-188 # ffffffffc0206248 <commands+0xf80>
ffffffffc020330c:	ed3fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert((p2 = alloc_page()) != NULL);
ffffffffc0203310:	00003697          	auipc	a3,0x3
ffffffffc0203314:	fb068693          	addi	a3,a3,-80 # ffffffffc02062c0 <commands+0xff8>
ffffffffc0203318:	00002617          	auipc	a2,0x2
ffffffffc020331c:	5a860613          	addi	a2,a2,1448 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203320:	09500593          	li	a1,149
ffffffffc0203324:	00003517          	auipc	a0,0x3
ffffffffc0203328:	f2450513          	addi	a0,a0,-220 # ffffffffc0206248 <commands+0xf80>
ffffffffc020332c:	eb3fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(count == 0);
ffffffffc0203330:	00003697          	auipc	a3,0x3
ffffffffc0203334:	23868693          	addi	a3,a3,568 # ffffffffc0206568 <commands+0x12a0>
ffffffffc0203338:	00002617          	auipc	a2,0x2
ffffffffc020333c:	58860613          	addi	a2,a2,1416 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203340:	10200593          	li	a1,258
ffffffffc0203344:	00003517          	auipc	a0,0x3
ffffffffc0203348:	f0450513          	addi	a0,a0,-252 # ffffffffc0206248 <commands+0xf80>
ffffffffc020334c:	e93fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(nr_free == 0);
ffffffffc0203350:	00003697          	auipc	a3,0x3
ffffffffc0203354:	0b868693          	addi	a3,a3,184 # ffffffffc0206408 <commands+0x1140>
ffffffffc0203358:	00002617          	auipc	a2,0x2
ffffffffc020335c:	56860613          	addi	a2,a2,1384 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203360:	0f600593          	li	a1,246
ffffffffc0203364:	00003517          	auipc	a0,0x3
ffffffffc0203368:	ee450513          	addi	a0,a0,-284 # ffffffffc0206248 <commands+0xf80>
ffffffffc020336c:	e73fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(alloc_page() == NULL);
ffffffffc0203370:	00003697          	auipc	a3,0x3
ffffffffc0203374:	03868693          	addi	a3,a3,56 # ffffffffc02063a8 <commands+0x10e0>
ffffffffc0203378:	00002617          	auipc	a2,0x2
ffffffffc020337c:	54860613          	addi	a2,a2,1352 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203380:	0f400593          	li	a1,244
ffffffffc0203384:	00003517          	auipc	a0,0x3
ffffffffc0203388:	ec450513          	addi	a0,a0,-316 # ffffffffc0206248 <commands+0xf80>
ffffffffc020338c:	e53fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(page2pa(p1) < npage * PGSIZE);
ffffffffc0203390:	00003697          	auipc	a3,0x3
ffffffffc0203394:	fd868693          	addi	a3,a3,-40 # ffffffffc0206368 <commands+0x10a0>
ffffffffc0203398:	00002617          	auipc	a2,0x2
ffffffffc020339c:	52860613          	addi	a2,a2,1320 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02033a0:	09b00593          	li	a1,155
ffffffffc02033a4:	00003517          	auipc	a0,0x3
ffffffffc02033a8:	ea450513          	addi	a0,a0,-348 # ffffffffc0206248 <commands+0xf80>
ffffffffc02033ac:	e33fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert((p0 = alloc_pages(2)) == p2 + 1);
ffffffffc02033b0:	00003697          	auipc	a3,0x3
ffffffffc02033b4:	17868693          	addi	a3,a3,376 # ffffffffc0206528 <commands+0x1260>
ffffffffc02033b8:	00002617          	auipc	a2,0x2
ffffffffc02033bc:	50860613          	addi	a2,a2,1288 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02033c0:	0ee00593          	li	a1,238
ffffffffc02033c4:	00003517          	auipc	a0,0x3
ffffffffc02033c8:	e8450513          	addi	a0,a0,-380 # ffffffffc0206248 <commands+0xf80>
ffffffffc02033cc:	e13fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert((p0 = alloc_page()) == p2 - 1);
ffffffffc02033d0:	00003697          	auipc	a3,0x3
ffffffffc02033d4:	13868693          	addi	a3,a3,312 # ffffffffc0206508 <commands+0x1240>
ffffffffc02033d8:	00002617          	auipc	a2,0x2
ffffffffc02033dc:	4e860613          	addi	a2,a2,1256 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02033e0:	0ec00593          	li	a1,236
ffffffffc02033e4:	00003517          	auipc	a0,0x3
ffffffffc02033e8:	e6450513          	addi	a0,a0,-412 # ffffffffc0206248 <commands+0xf80>
ffffffffc02033ec:	df3fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(PageProperty(p1) && p1->property == 3);
ffffffffc02033f0:	00003697          	auipc	a3,0x3
ffffffffc02033f4:	0f068693          	addi	a3,a3,240 # ffffffffc02064e0 <commands+0x1218>
ffffffffc02033f8:	00002617          	auipc	a2,0x2
ffffffffc02033fc:	4c860613          	addi	a2,a2,1224 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203400:	0ea00593          	li	a1,234
ffffffffc0203404:	00003517          	auipc	a0,0x3
ffffffffc0203408:	e4450513          	addi	a0,a0,-444 # ffffffffc0206248 <commands+0xf80>
ffffffffc020340c:	dd3fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(PageProperty(p0) && p0->property == 1);
ffffffffc0203410:	00003697          	auipc	a3,0x3
ffffffffc0203414:	0a868693          	addi	a3,a3,168 # ffffffffc02064b8 <commands+0x11f0>
ffffffffc0203418:	00002617          	auipc	a2,0x2
ffffffffc020341c:	4a860613          	addi	a2,a2,1192 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203420:	0e900593          	li	a1,233
ffffffffc0203424:	00003517          	auipc	a0,0x3
ffffffffc0203428:	e2450513          	addi	a0,a0,-476 # ffffffffc0206248 <commands+0xf80>
ffffffffc020342c:	db3fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(p0 + 2 == p1);
ffffffffc0203430:	00003697          	auipc	a3,0x3
ffffffffc0203434:	07868693          	addi	a3,a3,120 # ffffffffc02064a8 <commands+0x11e0>
ffffffffc0203438:	00002617          	auipc	a2,0x2
ffffffffc020343c:	48860613          	addi	a2,a2,1160 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203440:	0e400593          	li	a1,228
ffffffffc0203444:	00003517          	auipc	a0,0x3
ffffffffc0203448:	e0450513          	addi	a0,a0,-508 # ffffffffc0206248 <commands+0xf80>
ffffffffc020344c:	d93fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(alloc_page() == NULL);
ffffffffc0203450:	00003697          	auipc	a3,0x3
ffffffffc0203454:	f5868693          	addi	a3,a3,-168 # ffffffffc02063a8 <commands+0x10e0>
ffffffffc0203458:	00002617          	auipc	a2,0x2
ffffffffc020345c:	46860613          	addi	a2,a2,1128 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203460:	0e300593          	li	a1,227
ffffffffc0203464:	00003517          	auipc	a0,0x3
ffffffffc0203468:	de450513          	addi	a0,a0,-540 # ffffffffc0206248 <commands+0xf80>
ffffffffc020346c:	d73fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert((p1 = alloc_pages(3)) != NULL);
ffffffffc0203470:	00003697          	auipc	a3,0x3
ffffffffc0203474:	01868693          	addi	a3,a3,24 # ffffffffc0206488 <commands+0x11c0>
ffffffffc0203478:	00002617          	auipc	a2,0x2
ffffffffc020347c:	44860613          	addi	a2,a2,1096 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203480:	0e200593          	li	a1,226
ffffffffc0203484:	00003517          	auipc	a0,0x3
ffffffffc0203488:	dc450513          	addi	a0,a0,-572 # ffffffffc0206248 <commands+0xf80>
ffffffffc020348c:	d53fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(PageProperty(p0 + 2) && p0[2].property == 3);
ffffffffc0203490:	00003697          	auipc	a3,0x3
ffffffffc0203494:	fc868693          	addi	a3,a3,-56 # ffffffffc0206458 <commands+0x1190>
ffffffffc0203498:	00002617          	auipc	a2,0x2
ffffffffc020349c:	42860613          	addi	a2,a2,1064 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02034a0:	0e100593          	li	a1,225
ffffffffc02034a4:	00003517          	auipc	a0,0x3
ffffffffc02034a8:	da450513          	addi	a0,a0,-604 # ffffffffc0206248 <commands+0xf80>
ffffffffc02034ac:	d33fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(alloc_pages(4) == NULL);
ffffffffc02034b0:	00003697          	auipc	a3,0x3
ffffffffc02034b4:	f9068693          	addi	a3,a3,-112 # ffffffffc0206440 <commands+0x1178>
ffffffffc02034b8:	00002617          	auipc	a2,0x2
ffffffffc02034bc:	40860613          	addi	a2,a2,1032 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02034c0:	0e000593          	li	a1,224
ffffffffc02034c4:	00003517          	auipc	a0,0x3
ffffffffc02034c8:	d8450513          	addi	a0,a0,-636 # ffffffffc0206248 <commands+0xf80>
ffffffffc02034cc:	d13fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(alloc_page() == NULL);
ffffffffc02034d0:	00003697          	auipc	a3,0x3
ffffffffc02034d4:	ed868693          	addi	a3,a3,-296 # ffffffffc02063a8 <commands+0x10e0>
ffffffffc02034d8:	00002617          	auipc	a2,0x2
ffffffffc02034dc:	3e860613          	addi	a2,a2,1000 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02034e0:	0da00593          	li	a1,218
ffffffffc02034e4:	00003517          	auipc	a0,0x3
ffffffffc02034e8:	d6450513          	addi	a0,a0,-668 # ffffffffc0206248 <commands+0xf80>
ffffffffc02034ec:	cf3fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(!PageProperty(p0));
ffffffffc02034f0:	00003697          	auipc	a3,0x3
ffffffffc02034f4:	f3868693          	addi	a3,a3,-200 # ffffffffc0206428 <commands+0x1160>
ffffffffc02034f8:	00002617          	auipc	a2,0x2
ffffffffc02034fc:	3c860613          	addi	a2,a2,968 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203500:	0d500593          	li	a1,213
ffffffffc0203504:	00003517          	auipc	a0,0x3
ffffffffc0203508:	d4450513          	addi	a0,a0,-700 # ffffffffc0206248 <commands+0xf80>
ffffffffc020350c:	cd3fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert((p0 = alloc_pages(5)) != NULL);
ffffffffc0203510:	00003697          	auipc	a3,0x3
ffffffffc0203514:	03868693          	addi	a3,a3,56 # ffffffffc0206548 <commands+0x1280>
ffffffffc0203518:	00002617          	auipc	a2,0x2
ffffffffc020351c:	3a860613          	addi	a2,a2,936 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203520:	0f300593          	li	a1,243
ffffffffc0203524:	00003517          	auipc	a0,0x3
ffffffffc0203528:	d2450513          	addi	a0,a0,-732 # ffffffffc0206248 <commands+0xf80>
ffffffffc020352c:	cb3fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(total == 0);
ffffffffc0203530:	00003697          	auipc	a3,0x3
ffffffffc0203534:	04868693          	addi	a3,a3,72 # ffffffffc0206578 <commands+0x12b0>
ffffffffc0203538:	00002617          	auipc	a2,0x2
ffffffffc020353c:	38860613          	addi	a2,a2,904 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203540:	10300593          	li	a1,259
ffffffffc0203544:	00003517          	auipc	a0,0x3
ffffffffc0203548:	d0450513          	addi	a0,a0,-764 # ffffffffc0206248 <commands+0xf80>
ffffffffc020354c:	c93fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(total == nr_free_pages());
ffffffffc0203550:	00003697          	auipc	a3,0x3
ffffffffc0203554:	d1068693          	addi	a3,a3,-752 # ffffffffc0206260 <commands+0xf98>
ffffffffc0203558:	00002617          	auipc	a2,0x2
ffffffffc020355c:	36860613          	addi	a2,a2,872 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203560:	0cf00593          	li	a1,207
ffffffffc0203564:	00003517          	auipc	a0,0x3
ffffffffc0203568:	ce450513          	addi	a0,a0,-796 # ffffffffc0206248 <commands+0xf80>
ffffffffc020356c:	c73fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert((p1 = alloc_page()) != NULL);
ffffffffc0203570:	00003697          	auipc	a3,0x3
ffffffffc0203574:	d3068693          	addi	a3,a3,-720 # ffffffffc02062a0 <commands+0xfd8>
ffffffffc0203578:	00002617          	auipc	a2,0x2
ffffffffc020357c:	34860613          	addi	a2,a2,840 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203580:	09400593          	li	a1,148
ffffffffc0203584:	00003517          	auipc	a0,0x3
ffffffffc0203588:	cc450513          	addi	a0,a0,-828 # ffffffffc0206248 <commands+0xf80>
ffffffffc020358c:	c53fc0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0203590 <best_fit_free_pages>:
best_fit_free_pages(struct Page *base, size_t n) {
ffffffffc0203590:	1141                	addi	sp,sp,-16
ffffffffc0203592:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc0203594:	12058d63          	beqz	a1,ffffffffc02036ce <best_fit_free_pages+0x13e>
    for (; p != base + n; p ++) {
ffffffffc0203598:	00659693          	slli	a3,a1,0x6
ffffffffc020359c:	96aa                	add	a3,a3,a0
ffffffffc020359e:	87aa                	mv	a5,a0
ffffffffc02035a0:	02d50163          	beq	a0,a3,ffffffffc02035c2 <best_fit_free_pages+0x32>
ffffffffc02035a4:	6798                	ld	a4,8(a5)
ffffffffc02035a6:	8b05                	andi	a4,a4,1
        assert(!PageReserved(p) && !PageProperty(p));
ffffffffc02035a8:	10071363          	bnez	a4,ffffffffc02036ae <best_fit_free_pages+0x11e>
ffffffffc02035ac:	6798                	ld	a4,8(a5)
ffffffffc02035ae:	8b09                	andi	a4,a4,2
ffffffffc02035b0:	ef7d                	bnez	a4,ffffffffc02036ae <best_fit_free_pages+0x11e>
        p->flags = 0;
ffffffffc02035b2:	0007b423          	sd	zero,8(a5)
    page->ref = val;
ffffffffc02035b6:	0007a023          	sw	zero,0(a5)
    for (; p != base + n; p ++) {
ffffffffc02035ba:	04078793          	addi	a5,a5,64
ffffffffc02035be:	fed793e3          	bne	a5,a3,ffffffffc02035a4 <best_fit_free_pages+0x14>
    base->property = n;
ffffffffc02035c2:	2581                	sext.w	a1,a1
ffffffffc02035c4:	c90c                	sw	a1,16(a0)
    SetPageProperty(base);
ffffffffc02035c6:	00850813          	addi	a6,a0,8
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc02035ca:	4789                	li	a5,2
ffffffffc02035cc:	40f8302f          	amoor.d	zero,a5,(a6)
    nr_free += n;
ffffffffc02035d0:	000a1617          	auipc	a2,0xa1
ffffffffc02035d4:	4b060613          	addi	a2,a2,1200 # ffffffffc02a4a80 <free_area>
ffffffffc02035d8:	4a18                	lw	a4,16(a2)
    return list->next == list;
ffffffffc02035da:	661c                	ld	a5,8(a2)
ffffffffc02035dc:	9db9                	addw	a1,a1,a4
ffffffffc02035de:	ca0c                	sw	a1,16(a2)
    if (list_empty(&free_list)) {
ffffffffc02035e0:	00c79763          	bne	a5,a2,ffffffffc02035ee <best_fit_free_pages+0x5e>
ffffffffc02035e4:	a8a1                	j	ffffffffc020363c <best_fit_free_pages+0xac>
    return listelm->next;
ffffffffc02035e6:	6794                	ld	a3,8(a5)
            } else if (list_next(le) == &free_list) {
ffffffffc02035e8:	06c68363          	beq	a3,a2,ffffffffc020364e <best_fit_free_pages+0xbe>
ffffffffc02035ec:	87b6                	mv	a5,a3
            struct Page* page = le2page(le, page_link);
ffffffffc02035ee:	fe878713          	addi	a4,a5,-24
ffffffffc02035f2:	86ba                	mv	a3,a4
            if (base < page) {
ffffffffc02035f4:	fee579e3          	bgeu	a0,a4,ffffffffc02035e6 <best_fit_free_pages+0x56>
    __list_add(elm, listelm->prev, listelm);
ffffffffc02035f8:	638c                	ld	a1,0(a5)
                list_add_before(le, &(base->page_link));
ffffffffc02035fa:	01850713          	addi	a4,a0,24
    prev->next = next->prev = elm;
ffffffffc02035fe:	e398                	sd	a4,0(a5)
ffffffffc0203600:	e598                	sd	a4,8(a1)
    elm->next = next;
ffffffffc0203602:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc0203604:	ed0c                	sd	a1,24(a0)
    if (le != &free_list) {
ffffffffc0203606:	02c58163          	beq	a1,a2,ffffffffc0203628 <best_fit_free_pages+0x98>
        if (p + p->property == base) {
ffffffffc020360a:	ff85a683          	lw	a3,-8(a1) # ff8 <_binary_obj___user_faultread_out_size-0x86c0>
ffffffffc020360e:	fe858713          	addi	a4,a1,-24
ffffffffc0203612:	02069793          	slli	a5,a3,0x20
ffffffffc0203616:	83e9                	srli	a5,a5,0x1a
ffffffffc0203618:	97ba                	add	a5,a5,a4
ffffffffc020361a:	04f50963          	beq	a0,a5,ffffffffc020366c <best_fit_free_pages+0xdc>
ffffffffc020361e:	711c                	ld	a5,32(a0)
    if (le != &free_list) {
ffffffffc0203620:	fe878693          	addi	a3,a5,-24
ffffffffc0203624:	00c78963          	beq	a5,a2,ffffffffc0203636 <best_fit_free_pages+0xa6>
        if (base + base->property == p) {
ffffffffc0203628:	4910                	lw	a2,16(a0)
ffffffffc020362a:	02061713          	slli	a4,a2,0x20
ffffffffc020362e:	8369                	srli	a4,a4,0x1a
ffffffffc0203630:	972a                	add	a4,a4,a0
ffffffffc0203632:	04e68e63          	beq	a3,a4,ffffffffc020368e <best_fit_free_pages+0xfe>
}
ffffffffc0203636:	60a2                	ld	ra,8(sp)
ffffffffc0203638:	0141                	addi	sp,sp,16
ffffffffc020363a:	8082                	ret
ffffffffc020363c:	60a2                	ld	ra,8(sp)
        list_add(&free_list, &(base->page_link));
ffffffffc020363e:	01850713          	addi	a4,a0,24
    prev->next = next->prev = elm;
ffffffffc0203642:	e398                	sd	a4,0(a5)
ffffffffc0203644:	e798                	sd	a4,8(a5)
    elm->next = next;
ffffffffc0203646:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc0203648:	ed1c                	sd	a5,24(a0)
}
ffffffffc020364a:	0141                	addi	sp,sp,16
ffffffffc020364c:	8082                	ret
                list_add(le, &(base->page_link));
ffffffffc020364e:	01850693          	addi	a3,a0,24
ffffffffc0203652:	85be                	mv	a1,a5
    prev->next = next->prev = elm;
ffffffffc0203654:	e794                	sd	a3,8(a5)
ffffffffc0203656:	e214                	sd	a3,0(a2)
        if (p + p->property == base) {
ffffffffc0203658:	ff85a683          	lw	a3,-8(a1)
    elm->prev = prev;
ffffffffc020365c:	ed1c                	sd	a5,24(a0)
    elm->next = next;
ffffffffc020365e:	f110                	sd	a2,32(a0)
ffffffffc0203660:	02069793          	slli	a5,a3,0x20
ffffffffc0203664:	83e9                	srli	a5,a5,0x1a
ffffffffc0203666:	97ba                	add	a5,a5,a4
ffffffffc0203668:	faf51be3          	bne	a0,a5,ffffffffc020361e <best_fit_free_pages+0x8e>
            p->property += base->property;
ffffffffc020366c:	491c                	lw	a5,16(a0)
ffffffffc020366e:	9ebd                	addw	a3,a3,a5
ffffffffc0203670:	fed5ac23          	sw	a3,-8(a1)
    __op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc0203674:	57f5                	li	a5,-3
ffffffffc0203676:	60f8302f          	amoand.d	zero,a5,(a6)
    __list_del(listelm->prev, listelm->next);
ffffffffc020367a:	01853803          	ld	a6,24(a0)
ffffffffc020367e:	7114                	ld	a3,32(a0)
            base = p;
ffffffffc0203680:	853a                	mv	a0,a4
    prev->next = next;
ffffffffc0203682:	00d83423          	sd	a3,8(a6) # 80008 <_binary_obj___user_exit_out_size+0x753d0>
    next->prev = prev;
ffffffffc0203686:	659c                	ld	a5,8(a1)
ffffffffc0203688:	0106b023          	sd	a6,0(a3)
ffffffffc020368c:	bf51                	j	ffffffffc0203620 <best_fit_free_pages+0x90>
            base->property += p->property;
ffffffffc020368e:	ff87a703          	lw	a4,-8(a5)
ffffffffc0203692:	ff078693          	addi	a3,a5,-16
ffffffffc0203696:	9e39                	addw	a2,a2,a4
ffffffffc0203698:	c910                	sw	a2,16(a0)
ffffffffc020369a:	5775                	li	a4,-3
ffffffffc020369c:	60e6b02f          	amoand.d	zero,a4,(a3)
    __list_del(listelm->prev, listelm->next);
ffffffffc02036a0:	6398                	ld	a4,0(a5)
ffffffffc02036a2:	679c                	ld	a5,8(a5)
}
ffffffffc02036a4:	60a2                	ld	ra,8(sp)
    prev->next = next;
ffffffffc02036a6:	e71c                	sd	a5,8(a4)
    next->prev = prev;
ffffffffc02036a8:	e398                	sd	a4,0(a5)
ffffffffc02036aa:	0141                	addi	sp,sp,16
ffffffffc02036ac:	8082                	ret
        assert(!PageReserved(p) && !PageProperty(p));
ffffffffc02036ae:	00003697          	auipc	a3,0x3
ffffffffc02036b2:	ee268693          	addi	a3,a3,-286 # ffffffffc0206590 <commands+0x12c8>
ffffffffc02036b6:	00002617          	auipc	a2,0x2
ffffffffc02036ba:	20a60613          	addi	a2,a2,522 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02036be:	05700593          	li	a1,87
ffffffffc02036c2:	00003517          	auipc	a0,0x3
ffffffffc02036c6:	b8650513          	addi	a0,a0,-1146 # ffffffffc0206248 <commands+0xf80>
ffffffffc02036ca:	b15fc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(n > 0);
ffffffffc02036ce:	00003697          	auipc	a3,0x3
ffffffffc02036d2:	eba68693          	addi	a3,a3,-326 # ffffffffc0206588 <commands+0x12c0>
ffffffffc02036d6:	00002617          	auipc	a2,0x2
ffffffffc02036da:	1ea60613          	addi	a2,a2,490 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02036de:	05400593          	li	a1,84
ffffffffc02036e2:	00003517          	auipc	a0,0x3
ffffffffc02036e6:	b6650513          	addi	a0,a0,-1178 # ffffffffc0206248 <commands+0xf80>
ffffffffc02036ea:	af5fc0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc02036ee <best_fit_alloc_pages>:
    assert(n > 0);
ffffffffc02036ee:	cd59                	beqz	a0,ffffffffc020378c <best_fit_alloc_pages+0x9e>
    if (n > nr_free) {
ffffffffc02036f0:	000a1597          	auipc	a1,0xa1
ffffffffc02036f4:	39058593          	addi	a1,a1,912 # ffffffffc02a4a80 <free_area>
ffffffffc02036f8:	0105a883          	lw	a7,16(a1)
ffffffffc02036fc:	86aa                	mv	a3,a0
ffffffffc02036fe:	02089793          	slli	a5,a7,0x20
ffffffffc0203702:	9381                	srli	a5,a5,0x20
ffffffffc0203704:	08a7e263          	bltu	a5,a0,ffffffffc0203788 <best_fit_alloc_pages+0x9a>
    return listelm->next;
ffffffffc0203708:	659c                	ld	a5,8(a1)
    struct Page *page = NULL;
ffffffffc020370a:	4501                	li	a0,0
    while ((le = list_next(le)) != &free_list) {
ffffffffc020370c:	06b78d63          	beq	a5,a1,ffffffffc0203786 <best_fit_alloc_pages+0x98>
        if (p->property >= n) {
ffffffffc0203710:	ff87a703          	lw	a4,-8(a5)
        struct Page *p = le2page(le, page_link);
ffffffffc0203714:	fe878813          	addi	a6,a5,-24
        if (p->property >= n) {
ffffffffc0203718:	02071613          	slli	a2,a4,0x20
ffffffffc020371c:	9201                	srli	a2,a2,0x20
ffffffffc020371e:	00d66763          	bltu	a2,a3,ffffffffc020372c <best_fit_alloc_pages+0x3e>
            if (page == NULL || p->property < page->property) {
ffffffffc0203722:	c501                	beqz	a0,ffffffffc020372a <best_fit_alloc_pages+0x3c>
ffffffffc0203724:	4910                	lw	a2,16(a0)
ffffffffc0203726:	00c77363          	bgeu	a4,a2,ffffffffc020372c <best_fit_alloc_pages+0x3e>
                page = p;
ffffffffc020372a:	8542                	mv	a0,a6
ffffffffc020372c:	679c                	ld	a5,8(a5)
    while ((le = list_next(le)) != &free_list) {
ffffffffc020372e:	feb791e3          	bne	a5,a1,ffffffffc0203710 <best_fit_alloc_pages+0x22>
    if (page != NULL) {
ffffffffc0203732:	c931                	beqz	a0,ffffffffc0203786 <best_fit_alloc_pages+0x98>
    __list_del(listelm->prev, listelm->next);
ffffffffc0203734:	7110                	ld	a2,32(a0)
    return listelm->prev;
ffffffffc0203736:	6d1c                	ld	a5,24(a0)
        if (page->property > n) {
ffffffffc0203738:	4918                	lw	a4,16(a0)
ffffffffc020373a:	0006881b          	sext.w	a6,a3
    prev->next = next;
ffffffffc020373e:	e790                	sd	a2,8(a5)
    next->prev = prev;
ffffffffc0203740:	e21c                	sd	a5,0(a2)
ffffffffc0203742:	02071613          	slli	a2,a4,0x20
ffffffffc0203746:	9201                	srli	a2,a2,0x20
ffffffffc0203748:	02c6f563          	bgeu	a3,a2,ffffffffc0203772 <best_fit_alloc_pages+0x84>
            struct Page *p = page + n;
ffffffffc020374c:	069a                	slli	a3,a3,0x6
ffffffffc020374e:	96aa                	add	a3,a3,a0
            p->property = page->property - n;
ffffffffc0203750:	4107073b          	subw	a4,a4,a6
ffffffffc0203754:	ca98                	sw	a4,16(a3)
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc0203756:	00868613          	addi	a2,a3,8
ffffffffc020375a:	4709                	li	a4,2
ffffffffc020375c:	40e6302f          	amoor.d	zero,a4,(a2)
    __list_add(elm, listelm, listelm->next);
ffffffffc0203760:	6798                	ld	a4,8(a5)
            list_add(prev, &(p->page_link));
ffffffffc0203762:	01868613          	addi	a2,a3,24
    prev->next = next->prev = elm;
ffffffffc0203766:	0105a883          	lw	a7,16(a1)
ffffffffc020376a:	e310                	sd	a2,0(a4)
ffffffffc020376c:	e790                	sd	a2,8(a5)
    elm->next = next;
ffffffffc020376e:	f298                	sd	a4,32(a3)
    elm->prev = prev;
ffffffffc0203770:	ee9c                	sd	a5,24(a3)
        nr_free -= n;
ffffffffc0203772:	410888bb          	subw	a7,a7,a6
ffffffffc0203776:	0115a823          	sw	a7,16(a1)
    __op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc020377a:	57f5                	li	a5,-3
ffffffffc020377c:	00850713          	addi	a4,a0,8
ffffffffc0203780:	60f7302f          	amoand.d	zero,a5,(a4)
}
ffffffffc0203784:	8082                	ret
}
ffffffffc0203786:	8082                	ret
        return NULL;
ffffffffc0203788:	4501                	li	a0,0
ffffffffc020378a:	8082                	ret
best_fit_alloc_pages(size_t n) {
ffffffffc020378c:	1141                	addi	sp,sp,-16
    assert(n > 0);
ffffffffc020378e:	00003697          	auipc	a3,0x3
ffffffffc0203792:	dfa68693          	addi	a3,a3,-518 # ffffffffc0206588 <commands+0x12c0>
ffffffffc0203796:	00002617          	auipc	a2,0x2
ffffffffc020379a:	12a60613          	addi	a2,a2,298 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020379e:	03200593          	li	a1,50
ffffffffc02037a2:	00003517          	auipc	a0,0x3
ffffffffc02037a6:	aa650513          	addi	a0,a0,-1370 # ffffffffc0206248 <commands+0xf80>
best_fit_alloc_pages(size_t n) {
ffffffffc02037aa:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc02037ac:	a33fc0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc02037b0 <best_fit_init_memmap>:
best_fit_init_memmap(struct Page *base, size_t n) {
ffffffffc02037b0:	1141                	addi	sp,sp,-16
ffffffffc02037b2:	e406                	sd	ra,8(sp)
    assert(n > 0);
ffffffffc02037b4:	c9cd                	beqz	a1,ffffffffc0203866 <best_fit_init_memmap+0xb6>
    for (; p != base + n; p ++) {
ffffffffc02037b6:	00659693          	slli	a3,a1,0x6
ffffffffc02037ba:	96aa                	add	a3,a3,a0
ffffffffc02037bc:	87aa                	mv	a5,a0
ffffffffc02037be:	00d50f63          	beq	a0,a3,ffffffffc02037dc <best_fit_init_memmap+0x2c>
    return (((*(volatile unsigned long *)addr) >> nr) & 1);
ffffffffc02037c2:	6798                	ld	a4,8(a5)
ffffffffc02037c4:	8b05                	andi	a4,a4,1
        assert(PageReserved(p));
ffffffffc02037c6:	c349                	beqz	a4,ffffffffc0203848 <best_fit_init_memmap+0x98>
        p->flags = p->property = 0;
ffffffffc02037c8:	0007a823          	sw	zero,16(a5)
ffffffffc02037cc:	0007b423          	sd	zero,8(a5)
ffffffffc02037d0:	0007a023          	sw	zero,0(a5)
    for (; p != base + n; p ++) {
ffffffffc02037d4:	04078793          	addi	a5,a5,64
ffffffffc02037d8:	fed795e3          	bne	a5,a3,ffffffffc02037c2 <best_fit_init_memmap+0x12>
    base->property = n;
ffffffffc02037dc:	2581                	sext.w	a1,a1
ffffffffc02037de:	c90c                	sw	a1,16(a0)
    __op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc02037e0:	4789                	li	a5,2
ffffffffc02037e2:	00850713          	addi	a4,a0,8
ffffffffc02037e6:	40f7302f          	amoor.d	zero,a5,(a4)
    nr_free += n;
ffffffffc02037ea:	000a1697          	auipc	a3,0xa1
ffffffffc02037ee:	29668693          	addi	a3,a3,662 # ffffffffc02a4a80 <free_area>
ffffffffc02037f2:	4a98                	lw	a4,16(a3)
    return list->next == list;
ffffffffc02037f4:	669c                	ld	a5,8(a3)
ffffffffc02037f6:	9db9                	addw	a1,a1,a4
ffffffffc02037f8:	ca8c                	sw	a1,16(a3)
    if (list_empty(&free_list)) {
ffffffffc02037fa:	00d79763          	bne	a5,a3,ffffffffc0203808 <best_fit_init_memmap+0x58>
ffffffffc02037fe:	a01d                	j	ffffffffc0203824 <best_fit_init_memmap+0x74>
    return listelm->next;
ffffffffc0203800:	6798                	ld	a4,8(a5)
            } else if (list_next(le) == &free_list) {
ffffffffc0203802:	02d70a63          	beq	a4,a3,ffffffffc0203836 <best_fit_init_memmap+0x86>
ffffffffc0203806:	87ba                	mv	a5,a4
            struct Page* page = le2page(le, page_link);
ffffffffc0203808:	fe878713          	addi	a4,a5,-24
            if (base < page) {
ffffffffc020380c:	fee57ae3          	bgeu	a0,a4,ffffffffc0203800 <best_fit_init_memmap+0x50>
    __list_add(elm, listelm->prev, listelm);
ffffffffc0203810:	6398                	ld	a4,0(a5)
                list_add_before(le, &(base->page_link));
ffffffffc0203812:	01850693          	addi	a3,a0,24
    prev->next = next->prev = elm;
ffffffffc0203816:	e394                	sd	a3,0(a5)
}
ffffffffc0203818:	60a2                	ld	ra,8(sp)
ffffffffc020381a:	e714                	sd	a3,8(a4)
    elm->next = next;
ffffffffc020381c:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc020381e:	ed18                	sd	a4,24(a0)
ffffffffc0203820:	0141                	addi	sp,sp,16
ffffffffc0203822:	8082                	ret
ffffffffc0203824:	60a2                	ld	ra,8(sp)
        list_add(&free_list, &(base->page_link));
ffffffffc0203826:	01850713          	addi	a4,a0,24
    prev->next = next->prev = elm;
ffffffffc020382a:	e398                	sd	a4,0(a5)
ffffffffc020382c:	e798                	sd	a4,8(a5)
    elm->next = next;
ffffffffc020382e:	f11c                	sd	a5,32(a0)
    elm->prev = prev;
ffffffffc0203830:	ed1c                	sd	a5,24(a0)
}
ffffffffc0203832:	0141                	addi	sp,sp,16
ffffffffc0203834:	8082                	ret
ffffffffc0203836:	60a2                	ld	ra,8(sp)
                list_add(le, &(base->page_link));
ffffffffc0203838:	01850713          	addi	a4,a0,24
    prev->next = next->prev = elm;
ffffffffc020383c:	e798                	sd	a4,8(a5)
ffffffffc020383e:	e298                	sd	a4,0(a3)
    elm->next = next;
ffffffffc0203840:	f114                	sd	a3,32(a0)
    elm->prev = prev;
ffffffffc0203842:	ed1c                	sd	a5,24(a0)
}
ffffffffc0203844:	0141                	addi	sp,sp,16
ffffffffc0203846:	8082                	ret
        assert(PageReserved(p));
ffffffffc0203848:	00003697          	auipc	a3,0x3
ffffffffc020384c:	d7068693          	addi	a3,a3,-656 # ffffffffc02065b8 <commands+0x12f0>
ffffffffc0203850:	00002617          	auipc	a2,0x2
ffffffffc0203854:	07060613          	addi	a2,a2,112 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203858:	45dd                	li	a1,23
ffffffffc020385a:	00003517          	auipc	a0,0x3
ffffffffc020385e:	9ee50513          	addi	a0,a0,-1554 # ffffffffc0206248 <commands+0xf80>
ffffffffc0203862:	97dfc0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(n > 0);
ffffffffc0203866:	00003697          	auipc	a3,0x3
ffffffffc020386a:	d2268693          	addi	a3,a3,-734 # ffffffffc0206588 <commands+0x12c0>
ffffffffc020386e:	00002617          	auipc	a2,0x2
ffffffffc0203872:	05260613          	addi	a2,a2,82 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0203876:	45d1                	li	a1,20
ffffffffc0203878:	00003517          	auipc	a0,0x3
ffffffffc020387c:	9d050513          	addi	a0,a0,-1584 # ffffffffc0206248 <commands+0xf80>
ffffffffc0203880:	95ffc0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0203884 <kernel_thread_entry>:
.text
.globl kernel_thread_entry
kernel_thread_entry:        # void kernel_thread(void)
	move a0, s1
ffffffffc0203884:	8526                	mv	a0,s1
	jalr s0
ffffffffc0203886:	9402                	jalr	s0

	jal do_exit
ffffffffc0203888:	3ef000ef          	jal	ra,ffffffffc0204476 <do_exit>

ffffffffc020388c <switch_to>:
    # void switch_to(struct context *from, struct context *to)
    # a0 = from (old process's context), a1 = to (new process's context)

    # save the 14 callee-saved registers of the old process:
    # ra, sp, s0-s11 (struct context layout: ra, sp, s0, ..., s11)
    sd ra, 0*8(a0)
ffffffffc020388c:	00153023          	sd	ra,0(a0)
    sd sp, 1*8(a0)
ffffffffc0203890:	00253423          	sd	sp,8(a0)
    sd s0, 2*8(a0)
ffffffffc0203894:	e900                	sd	s0,16(a0)
    sd s1, 3*8(a0)
ffffffffc0203896:	ed04                	sd	s1,24(a0)
    sd s2, 4*8(a0)
ffffffffc0203898:	03253023          	sd	s2,32(a0)
    sd s3, 5*8(a0)
ffffffffc020389c:	03353423          	sd	s3,40(a0)
    sd s4, 6*8(a0)
ffffffffc02038a0:	03453823          	sd	s4,48(a0)
    sd s5, 7*8(a0)
ffffffffc02038a4:	03553c23          	sd	s5,56(a0)
    sd s6, 8*8(a0)
ffffffffc02038a8:	05653023          	sd	s6,64(a0)
    sd s7, 9*8(a0)
ffffffffc02038ac:	05753423          	sd	s7,72(a0)
    sd s8, 10*8(a0)
ffffffffc02038b0:	05853823          	sd	s8,80(a0)
    sd s9, 11*8(a0)
ffffffffc02038b4:	05953c23          	sd	s9,88(a0)
    sd s10, 12*8(a0)
ffffffffc02038b8:	07a53023          	sd	s10,96(a0)
    sd s11, 13*8(a0)
ffffffffc02038bc:	07b53423          	sd	s11,104(a0)

    # restore the 14 callee-saved registers of the new process
    ld ra, 0*8(a1)
ffffffffc02038c0:	0005b083          	ld	ra,0(a1)
    ld sp, 1*8(a1)
ffffffffc02038c4:	0085b103          	ld	sp,8(a1)
    ld s0, 2*8(a1)
ffffffffc02038c8:	6980                	ld	s0,16(a1)
    ld s1, 3*8(a1)
ffffffffc02038ca:	6d84                	ld	s1,24(a1)
    ld s2, 4*8(a1)
ffffffffc02038cc:	0205b903          	ld	s2,32(a1)
    ld s3, 5*8(a1)
ffffffffc02038d0:	0285b983          	ld	s3,40(a1)
    ld s4, 6*8(a1)
ffffffffc02038d4:	0305ba03          	ld	s4,48(a1)
    ld s5, 7*8(a1)
ffffffffc02038d8:	0385ba83          	ld	s5,56(a1)
    ld s6, 8*8(a1)
ffffffffc02038dc:	0405bb03          	ld	s6,64(a1)
    ld s7, 9*8(a1)
ffffffffc02038e0:	0485bb83          	ld	s7,72(a1)
    ld s8, 10*8(a1)
ffffffffc02038e4:	0505bc03          	ld	s8,80(a1)
    ld s9, 11*8(a1)
ffffffffc02038e8:	0585bc83          	ld	s9,88(a1)
    ld s10, 12*8(a1)
ffffffffc02038ec:	0605bd03          	ld	s10,96(a1)
    ld s11, 13*8(a1)
ffffffffc02038f0:	0685bd83          	ld	s11,104(a1)

    # return to the new process's context.ra (forkret for a new thread)
    ret
ffffffffc02038f4:	8082                	ret

ffffffffc02038f6 <alloc_proc>:
    }
}

//lab5 function2 2411557 update alloc_proc
static struct proc_struct *alloc_proc(void)
{
ffffffffc02038f6:	1141                	addi	sp,sp,-16
    struct proc_struct *proc = kmalloc(sizeof(*proc));
ffffffffc02038f8:	10800513          	li	a0,264
{
ffffffffc02038fc:	e022                	sd	s0,0(sp)
ffffffffc02038fe:	e406                	sd	ra,8(sp)
    struct proc_struct *proc = kmalloc(sizeof(*proc));
ffffffffc0203900:	b48ff0ef          	jal	ra,ffffffffc0202c48 <kmalloc>
ffffffffc0203904:	842a                	mv	s0,a0
    if (proc != NULL) {
ffffffffc0203906:	cd11                	beqz	a0,ffffffffc0203922 <alloc_proc+0x2c>
        memset(proc, 0, sizeof(*proc));
ffffffffc0203908:	10800613          	li	a2,264
ffffffffc020390c:	4581                	li	a1,0
ffffffffc020390e:	2e4010ef          	jal	ra,ffffffffc0204bf2 <memset>
        proc->pid = -1;
        proc->state = PROC_UNINIT;
ffffffffc0203912:	57fd                	li	a5,-1
ffffffffc0203914:	1782                	slli	a5,a5,0x20
ffffffffc0203916:	e01c                	sd	a5,0(s0)
        proc->pgdir = boot_pgdir_pa;
ffffffffc0203918:	000a1797          	auipc	a5,0xa1
ffffffffc020391c:	1587b783          	ld	a5,344(a5) # ffffffffc02a4a70 <boot_pgdir_pa>
ffffffffc0203920:	f45c                	sd	a5,168(s0)
    }
    return proc;
}
ffffffffc0203922:	60a2                	ld	ra,8(sp)
ffffffffc0203924:	8522                	mv	a0,s0
ffffffffc0203926:	6402                	ld	s0,0(sp)
ffffffffc0203928:	0141                	addi	sp,sp,16
ffffffffc020392a:	8082                	ret

ffffffffc020392c <forkret>:
// NOTE: the addr of forkret is setted in copy_thread function
//       after switch_to, the current proc will execute here.
static void
forkret(void)
{
    forkrets(current->tf);
ffffffffc020392c:	000a1797          	auipc	a5,0xa1
ffffffffc0203930:	10c7b783          	ld	a5,268(a5) # ffffffffc02a4a38 <current>
ffffffffc0203934:	73c8                	ld	a0,160(a5)
ffffffffc0203936:	c20fd06f          	j	ffffffffc0200d56 <forkrets>

ffffffffc020393a <destroy_mm>:
}

//lab5 function3 2413633 update copy_mm
//dup_mmap拷贝中途失败逆序恢复
static void destroy_mm(struct mm_struct *mm)
{
ffffffffc020393a:	1141                	addi	sp,sp,-16
ffffffffc020393c:	e022                	sd	s0,0(sp)
ffffffffc020393e:	e406                	sd	ra,8(sp)
ffffffffc0203940:	842a                	mv	s0,a0
    //解除该 `mm` 下所有已建立的虚拟页到物理页的映射
    exit_mmap(mm);
ffffffffc0203942:	cabfe0ef          	jal	ra,ffffffffc02025ec <exit_mmap>
    return pa2page(PADDR(kva));
ffffffffc0203946:	6c14                	ld	a3,24(s0)
ffffffffc0203948:	c02007b7          	lui	a5,0xc0200
ffffffffc020394c:	04f6e263          	bltu	a3,a5,ffffffffc0203990 <destroy_mm+0x56>
ffffffffc0203950:	000a1517          	auipc	a0,0xa1
ffffffffc0203954:	11853503          	ld	a0,280(a0) # ffffffffc02a4a68 <va_pa_offset>
ffffffffc0203958:	8e89                	sub	a3,a3,a0
    if (PPN(pa) >= npage)
ffffffffc020395a:	82b1                	srli	a3,a3,0xc
ffffffffc020395c:	000a1797          	auipc	a5,0xa1
ffffffffc0203960:	0c47b783          	ld	a5,196(a5) # ffffffffc02a4a20 <npage>
ffffffffc0203964:	04f6f263          	bgeu	a3,a5,ffffffffc02039a8 <destroy_mm+0x6e>
    return &pages[PPN(pa) - nbase];
ffffffffc0203968:	00003517          	auipc	a0,0x3
ffffffffc020396c:	3a853503          	ld	a0,936(a0) # ffffffffc0206d10 <nbase>
ffffffffc0203970:	8e89                	sub	a3,a3,a0
ffffffffc0203972:	069a                	slli	a3,a3,0x6
    free_page(kva2page(mm->pgdir));
ffffffffc0203974:	000a1517          	auipc	a0,0xa1
ffffffffc0203978:	10453503          	ld	a0,260(a0) # ffffffffc02a4a78 <pages>
ffffffffc020397c:	9536                	add	a0,a0,a3
ffffffffc020397e:	4585                	li	a1,1
ffffffffc0203980:	c36fd0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    //释放 `setup_pgdir` 时分配的根页表页
    put_pgdir(mm);
    //释放所有 `vma_struct` 节点以及 `mm_struct` 结构体本身
    mm_destroy(mm);
ffffffffc0203984:	8522                	mv	a0,s0
}
ffffffffc0203986:	6402                	ld	s0,0(sp)
ffffffffc0203988:	60a2                	ld	ra,8(sp)
ffffffffc020398a:	0141                	addi	sp,sp,16
    mm_destroy(mm);
ffffffffc020398c:	ae3fe06f          	j	ffffffffc020246e <mm_destroy>
    return pa2page(PADDR(kva));
ffffffffc0203990:	00002617          	auipc	a2,0x2
ffffffffc0203994:	02060613          	addi	a2,a2,32 # ffffffffc02059b0 <commands+0x6e8>
ffffffffc0203998:	07700593          	li	a1,119
ffffffffc020399c:	00002517          	auipc	a0,0x2
ffffffffc02039a0:	eac50513          	addi	a0,a0,-340 # ffffffffc0205848 <commands+0x580>
ffffffffc02039a4:	83bfc0ef          	jal	ra,ffffffffc02001de <__panic>
        panic("pa2page called with invalid pa");
ffffffffc02039a8:	00002617          	auipc	a2,0x2
ffffffffc02039ac:	e8060613          	addi	a2,a2,-384 # ffffffffc0205828 <commands+0x560>
ffffffffc02039b0:	06900593          	li	a1,105
ffffffffc02039b4:	00002517          	auipc	a0,0x2
ffffffffc02039b8:	e9450513          	addi	a0,a0,-364 # ffffffffc0205848 <commands+0x580>
ffffffffc02039bc:	823fc0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc02039c0 <setup_pgdir>:
{
ffffffffc02039c0:	1101                	addi	sp,sp,-32
ffffffffc02039c2:	e426                	sd	s1,8(sp)
ffffffffc02039c4:	84aa                	mv	s1,a0
    if ((page = alloc_page()) == NULL)
ffffffffc02039c6:	4505                	li	a0,1
{
ffffffffc02039c8:	ec06                	sd	ra,24(sp)
ffffffffc02039ca:	e822                	sd	s0,16(sp)
    if ((page = alloc_page()) == NULL)
ffffffffc02039cc:	baafd0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
ffffffffc02039d0:	c939                	beqz	a0,ffffffffc0203a26 <setup_pgdir+0x66>
    return page - pages + nbase;
ffffffffc02039d2:	000a1697          	auipc	a3,0xa1
ffffffffc02039d6:	0a66b683          	ld	a3,166(a3) # ffffffffc02a4a78 <pages>
ffffffffc02039da:	40d506b3          	sub	a3,a0,a3
ffffffffc02039de:	8699                	srai	a3,a3,0x6
ffffffffc02039e0:	00003417          	auipc	s0,0x3
ffffffffc02039e4:	33043403          	ld	s0,816(s0) # ffffffffc0206d10 <nbase>
ffffffffc02039e8:	96a2                	add	a3,a3,s0
    return KADDR(page2pa(page));
ffffffffc02039ea:	00c69793          	slli	a5,a3,0xc
ffffffffc02039ee:	83b1                	srli	a5,a5,0xc
ffffffffc02039f0:	000a1717          	auipc	a4,0xa1
ffffffffc02039f4:	03073703          	ld	a4,48(a4) # ffffffffc02a4a20 <npage>
    return page2ppn(page) << PGSHIFT;
ffffffffc02039f8:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc02039fa:	02e7f863          	bgeu	a5,a4,ffffffffc0203a2a <setup_pgdir+0x6a>
ffffffffc02039fe:	000a1417          	auipc	s0,0xa1
ffffffffc0203a02:	06a43403          	ld	s0,106(s0) # ffffffffc02a4a68 <va_pa_offset>
ffffffffc0203a06:	9436                	add	s0,s0,a3
    memcpy(pgdir, boot_pgdir_va, PGSIZE);
ffffffffc0203a08:	6605                	lui	a2,0x1
ffffffffc0203a0a:	000a1597          	auipc	a1,0xa1
ffffffffc0203a0e:	00e5b583          	ld	a1,14(a1) # ffffffffc02a4a18 <boot_pgdir_va>
ffffffffc0203a12:	8522                	mv	a0,s0
ffffffffc0203a14:	1f0010ef          	jal	ra,ffffffffc0204c04 <memcpy>
    return 0;
ffffffffc0203a18:	4501                	li	a0,0
    mm->pgdir = pgdir;
ffffffffc0203a1a:	ec80                	sd	s0,24(s1)
}
ffffffffc0203a1c:	60e2                	ld	ra,24(sp)
ffffffffc0203a1e:	6442                	ld	s0,16(sp)
ffffffffc0203a20:	64a2                	ld	s1,8(sp)
ffffffffc0203a22:	6105                	addi	sp,sp,32
ffffffffc0203a24:	8082                	ret
        return -E_NO_MEM;
ffffffffc0203a26:	5571                	li	a0,-4
ffffffffc0203a28:	bfd5                	j	ffffffffc0203a1c <setup_pgdir+0x5c>
ffffffffc0203a2a:	00002617          	auipc	a2,0x2
ffffffffc0203a2e:	e2e60613          	addi	a2,a2,-466 # ffffffffc0205858 <commands+0x590>
ffffffffc0203a32:	07100593          	li	a1,113
ffffffffc0203a36:	00002517          	auipc	a0,0x2
ffffffffc0203a3a:	e1250513          	addi	a0,a0,-494 # ffffffffc0205848 <commands+0x580>
ffffffffc0203a3e:	fa0fc0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0203a42 <cpu_idle>:
{
ffffffffc0203a42:	1141                	addi	sp,sp,-16
ffffffffc0203a44:	e022                	sd	s0,0(sp)
ffffffffc0203a46:	e406                	sd	ra,8(sp)
ffffffffc0203a48:	000a1417          	auipc	s0,0xa1
ffffffffc0203a4c:	ff040413          	addi	s0,s0,-16 # ffffffffc02a4a38 <current>
        if (current->need_resched)
ffffffffc0203a50:	6018                	ld	a4,0(s0)
ffffffffc0203a52:	6f1c                	ld	a5,24(a4)
ffffffffc0203a54:	dffd                	beqz	a5,ffffffffc0203a52 <cpu_idle+0x10>
            schedule();
ffffffffc0203a56:	7b3000ef          	jal	ra,ffffffffc0204a08 <schedule>
ffffffffc0203a5a:	bfdd                	j	ffffffffc0203a50 <cpu_idle+0xe>

ffffffffc0203a5c <proc_run>:
{
ffffffffc0203a5c:	7179                	addi	sp,sp,-48
ffffffffc0203a5e:	ec4a                	sd	s2,24(sp)
    if (proc != current)
ffffffffc0203a60:	000a1917          	auipc	s2,0xa1
ffffffffc0203a64:	fd890913          	addi	s2,s2,-40 # ffffffffc02a4a38 <current>
{
ffffffffc0203a68:	f026                	sd	s1,32(sp)
    if (proc != current)
ffffffffc0203a6a:	00093483          	ld	s1,0(s2)
{
ffffffffc0203a6e:	f406                	sd	ra,40(sp)
ffffffffc0203a70:	e84e                	sd	s3,16(sp)
    if (proc != current)
ffffffffc0203a72:	02a48a63          	beq	s1,a0,ffffffffc0203aa6 <proc_run+0x4a>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0203a76:	100027f3          	csrr	a5,sstatus
ffffffffc0203a7a:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0203a7c:	4981                	li	s3,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0203a7e:	e3a9                	bnez	a5,ffffffffc0203ac0 <proc_run+0x64>
#define barrier() __asm__ __volatile__("fence" ::: "memory")

static inline void
lsatp(unsigned long pgdir)
{
  write_csr(satp, 0x8000000000000000 | (pgdir >> RISCV_PGSHIFT));
ffffffffc0203a80:	755c                	ld	a5,168(a0)
ffffffffc0203a82:	577d                	li	a4,-1
ffffffffc0203a84:	177e                	slli	a4,a4,0x3f
ffffffffc0203a86:	83b1                	srli	a5,a5,0xc
            current = proc;
ffffffffc0203a88:	00a93023          	sd	a0,0(s2)
ffffffffc0203a8c:	8fd9                	or	a5,a5,a4
ffffffffc0203a8e:	18079073          	csrw	satp,a5
    asm volatile("sfence.vma");
ffffffffc0203a92:	12000073          	sfence.vma
            switch_to(&(prev->context), &(next->context));
ffffffffc0203a96:	03050593          	addi	a1,a0,48
ffffffffc0203a9a:	03048513          	addi	a0,s1,48
ffffffffc0203a9e:	defff0ef          	jal	ra,ffffffffc020388c <switch_to>
    if (flag)
ffffffffc0203aa2:	00099863          	bnez	s3,ffffffffc0203ab2 <proc_run+0x56>
}
ffffffffc0203aa6:	70a2                	ld	ra,40(sp)
ffffffffc0203aa8:	7482                	ld	s1,32(sp)
ffffffffc0203aaa:	6962                	ld	s2,24(sp)
ffffffffc0203aac:	69c2                	ld	s3,16(sp)
ffffffffc0203aae:	6145                	addi	sp,sp,48
ffffffffc0203ab0:	8082                	ret
ffffffffc0203ab2:	70a2                	ld	ra,40(sp)
ffffffffc0203ab4:	7482                	ld	s1,32(sp)
ffffffffc0203ab6:	6962                	ld	s2,24(sp)
ffffffffc0203ab8:	69c2                	ld	s3,16(sp)
ffffffffc0203aba:	6145                	addi	sp,sp,48
        intr_enable();
ffffffffc0203abc:	e57fc06f          	j	ffffffffc0200912 <intr_enable>
ffffffffc0203ac0:	e42a                	sd	a0,8(sp)
        intr_disable();
ffffffffc0203ac2:	e57fc0ef          	jal	ra,ffffffffc0200918 <intr_disable>
        return 1;
ffffffffc0203ac6:	6522                	ld	a0,8(sp)
ffffffffc0203ac8:	4985                	li	s3,1
ffffffffc0203aca:	bf5d                	j	ffffffffc0203a80 <proc_run+0x24>

ffffffffc0203acc <set_proc_name>:
{
ffffffffc0203acc:	1101                	addi	sp,sp,-32
ffffffffc0203ace:	e822                	sd	s0,16(sp)
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0203ad0:	0b450413          	addi	s0,a0,180
{
ffffffffc0203ad4:	e426                	sd	s1,8(sp)
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0203ad6:	4641                	li	a2,16
{
ffffffffc0203ad8:	84ae                	mv	s1,a1
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0203ada:	8522                	mv	a0,s0
ffffffffc0203adc:	4581                	li	a1,0
{
ffffffffc0203ade:	ec06                	sd	ra,24(sp)
    memset(proc->name, 0, sizeof(proc->name));
ffffffffc0203ae0:	112010ef          	jal	ra,ffffffffc0204bf2 <memset>
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc0203ae4:	8522                	mv	a0,s0
}
ffffffffc0203ae6:	6442                	ld	s0,16(sp)
ffffffffc0203ae8:	60e2                	ld	ra,24(sp)
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc0203aea:	85a6                	mv	a1,s1
}
ffffffffc0203aec:	64a2                	ld	s1,8(sp)
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc0203aee:	463d                	li	a2,15
}
ffffffffc0203af0:	6105                	addi	sp,sp,32
    return memcpy(proc->name, name, PROC_NAME_LEN);
ffffffffc0203af2:	1120106f          	j	ffffffffc0204c04 <memcpy>

ffffffffc0203af6 <find_proc>:
    if (0 < pid && pid < MAX_PID)
ffffffffc0203af6:	6789                	lui	a5,0x2
ffffffffc0203af8:	fff5071b          	addiw	a4,a0,-1
ffffffffc0203afc:	17f9                	addi	a5,a5,-2
ffffffffc0203afe:	04e7e063          	bltu	a5,a4,ffffffffc0203b3e <find_proc+0x48>
{
ffffffffc0203b02:	1141                	addi	sp,sp,-16
ffffffffc0203b04:	e022                	sd	s0,0(sp)
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc0203b06:	45a9                	li	a1,10
ffffffffc0203b08:	842a                	mv	s0,a0
ffffffffc0203b0a:	2501                	sext.w	a0,a0
{
ffffffffc0203b0c:	e406                	sd	ra,8(sp)
        list_entry_t *list = hash_list + pid_hashfn(pid), *le = list;
ffffffffc0203b0e:	4fc010ef          	jal	ra,ffffffffc020500a <hash32>
ffffffffc0203b12:	02051693          	slli	a3,a0,0x20
ffffffffc0203b16:	0009d797          	auipc	a5,0x9d
ffffffffc0203b1a:	ee278793          	addi	a5,a5,-286 # ffffffffc02a09f8 <hash_list>
ffffffffc0203b1e:	82f1                	srli	a3,a3,0x1c
ffffffffc0203b20:	96be                	add	a3,a3,a5
ffffffffc0203b22:	87b6                	mv	a5,a3
        while ((le = list_next(le)) != list)
ffffffffc0203b24:	a029                	j	ffffffffc0203b2e <find_proc+0x38>
            if (proc->pid == pid)
ffffffffc0203b26:	f2c7a703          	lw	a4,-212(a5)
ffffffffc0203b2a:	00870c63          	beq	a4,s0,ffffffffc0203b42 <find_proc+0x4c>
    return listelm->next;
ffffffffc0203b2e:	679c                	ld	a5,8(a5)
        while ((le = list_next(le)) != list)
ffffffffc0203b30:	fef69be3          	bne	a3,a5,ffffffffc0203b26 <find_proc+0x30>
}
ffffffffc0203b34:	60a2                	ld	ra,8(sp)
ffffffffc0203b36:	6402                	ld	s0,0(sp)
    return NULL;
ffffffffc0203b38:	4501                	li	a0,0
}
ffffffffc0203b3a:	0141                	addi	sp,sp,16
ffffffffc0203b3c:	8082                	ret
    return NULL;
ffffffffc0203b3e:	4501                	li	a0,0
}
ffffffffc0203b40:	8082                	ret
ffffffffc0203b42:	60a2                	ld	ra,8(sp)
ffffffffc0203b44:	6402                	ld	s0,0(sp)
            struct proc_struct *proc = le2proc(le, hash_link);
ffffffffc0203b46:	f2878513          	addi	a0,a5,-216
}
ffffffffc0203b4a:	0141                	addi	sp,sp,16
ffffffffc0203b4c:	8082                	ret

ffffffffc0203b4e <do_execve>:
    destroy_mm(mm);
    return ret;
}

int do_execve(const char *name, size_t len, unsigned char *binary, size_t size)
{
ffffffffc0203b4e:	716d                	addi	sp,sp,-272
ffffffffc0203b50:	e222                	sd	s0,256(sp)
ffffffffc0203b52:	f5ce                	sd	s3,232(sp)
ffffffffc0203b54:	e606                	sd	ra,264(sp)
ffffffffc0203b56:	fda6                	sd	s1,248(sp)
ffffffffc0203b58:	f9ca                	sd	s2,240(sp)
ffffffffc0203b5a:	f1d2                	sd	s4,224(sp)
ffffffffc0203b5c:	edd6                	sd	s5,216(sp)
ffffffffc0203b5e:	e9da                	sd	s6,208(sp)
ffffffffc0203b60:	e5de                	sd	s7,200(sp)
ffffffffc0203b62:	e1e2                	sd	s8,192(sp)
ffffffffc0203b64:	fd66                	sd	s9,184(sp)
ffffffffc0203b66:	f96a                	sd	s10,176(sp)
ffffffffc0203b68:	f56e                	sd	s11,168(sp)
    char saved[PROC_NAME_LEN + 1] = {0};
ffffffffc0203b6a:	ec02                	sd	zero,24(sp)
ffffffffc0203b6c:	f002                	sd	zero,32(sp)
    if (len > PROC_NAME_LEN) len = PROC_NAME_LEN;
ffffffffc0203b6e:	473d                	li	a4,15
{
ffffffffc0203b70:	87aa                	mv	a5,a0
ffffffffc0203b72:	89b2                	mv	s3,a2
ffffffffc0203b74:	8436                	mv	s0,a3
    if (len > PROC_NAME_LEN) len = PROC_NAME_LEN;
ffffffffc0203b76:	24b76d63          	bltu	a4,a1,ffffffffc0203dd0 <do_execve+0x282>
    if (!len || !copy_from_user(current->mm, saved, name, len, 0) ||
ffffffffc0203b7a:	2e058563          	beqz	a1,ffffffffc0203e64 <do_execve+0x316>
ffffffffc0203b7e:	000a1b17          	auipc	s6,0xa1
ffffffffc0203b82:	ebab0b13          	addi	s6,s6,-326 # ffffffffc02a4a38 <current>
ffffffffc0203b86:	000b3683          	ld	a3,0(s6)
ffffffffc0203b8a:	4701                	li	a4,0
ffffffffc0203b8c:	863e                	mv	a2,a5
ffffffffc0203b8e:	7688                	ld	a0,40(a3)
ffffffffc0203b90:	86ae                	mv	a3,a1
ffffffffc0203b92:	082c                	addi	a1,sp,24
ffffffffc0203b94:	e65fe0ef          	jal	ra,ffffffffc02029f8 <copy_from_user>
ffffffffc0203b98:	2c050663          	beqz	a0,ffffffffc0203e64 <do_execve+0x316>
        !user_mem_check(current->mm, (uintptr_t)binary, size, 0)) return -E_INVAL;
ffffffffc0203b9c:	000b3783          	ld	a5,0(s6)
ffffffffc0203ba0:	4681                	li	a3,0
ffffffffc0203ba2:	8622                	mv	a2,s0
ffffffffc0203ba4:	7788                	ld	a0,40(a5)
ffffffffc0203ba6:	85ce                	mv	a1,s3
ffffffffc0203ba8:	dbdfe0ef          	jal	ra,ffffffffc0202964 <user_mem_check>
    if (!len || !copy_from_user(current->mm, saved, name, len, 0) ||
ffffffffc0203bac:	2a050c63          	beqz	a0,ffffffffc0203e64 <do_execve+0x316>
    if (size < sizeof(elf)) return -E_INVAL_ELF;
ffffffffc0203bb0:	03f00793          	li	a5,63
ffffffffc0203bb4:	1c87f363          	bgeu	a5,s0,ffffffffc0203d7a <do_execve+0x22c>
    memcpy(&elf, binary, sizeof(elf));
ffffffffc0203bb8:	04000613          	li	a2,64
ffffffffc0203bbc:	85ce                	mv	a1,s3
ffffffffc0203bbe:	1088                	addi	a0,sp,96
ffffffffc0203bc0:	044010ef          	jal	ra,ffffffffc0204c04 <memcpy>
    if (elf.e_magic != ELF_MAGIC || elf.e_elf[0] != 2 || elf.e_elf[1] != 1 ||
ffffffffc0203bc4:	7786                	ld	a5,96(sp)
ffffffffc0203bc6:	00003717          	auipc	a4,0x3
ffffffffc0203bca:	15273703          	ld	a4,338(a4) # ffffffffc0206d18 <nbase+0x8>
ffffffffc0203bce:	07c2                	slli	a5,a5,0x10
ffffffffc0203bd0:	83c1                	srli	a5,a5,0x10
ffffffffc0203bd2:	1ae79463          	bne	a5,a4,ffffffffc0203d7a <do_execve+0x22c>
ffffffffc0203bd6:	07215703          	lhu	a4,114(sp)
ffffffffc0203bda:	0f300793          	li	a5,243
ffffffffc0203bde:	18f71e63          	bne	a4,a5,ffffffffc0203d7a <do_execve+0x22c>
        elf.e_machine != 243 || elf.e_phentsize != sizeof(struct proghdr) ||
ffffffffc0203be2:	09615703          	lhu	a4,150(sp)
ffffffffc0203be6:	03800793          	li	a5,56
ffffffffc0203bea:	18f71863          	bne	a4,a5,ffffffffc0203d7a <do_execve+0x22c>
        elf.e_phoff > size || elf.e_phnum > (size - elf.e_phoff) / sizeof(struct proghdr))
ffffffffc0203bee:	678a                	ld	a5,128(sp)
        elf.e_machine != 243 || elf.e_phentsize != sizeof(struct proghdr) ||
ffffffffc0203bf0:	18f46563          	bltu	s0,a5,ffffffffc0203d7a <do_execve+0x22c>
        elf.e_phoff > size || elf.e_phnum > (size - elf.e_phoff) / sizeof(struct proghdr))
ffffffffc0203bf4:	40f407b3          	sub	a5,s0,a5
ffffffffc0203bf8:	02e7d7b3          	divu	a5,a5,a4
ffffffffc0203bfc:	09815703          	lhu	a4,152(sp)
ffffffffc0203c00:	16e7ed63          	bltu	a5,a4,ffffffffc0203d7a <do_execve+0x22c>
    struct mm_struct *mm = mm_create();
ffffffffc0203c04:	f2afe0ef          	jal	ra,ffffffffc020232e <mm_create>
ffffffffc0203c08:	84aa                	mv	s1,a0
    if (mm == NULL) return -E_NO_MEM;
ffffffffc0203c0a:	2e050063          	beqz	a0,ffffffffc0203eea <do_execve+0x39c>
    if (setup_pgdir(mm) != 0) {
ffffffffc0203c0e:	db3ff0ef          	jal	ra,ffffffffc02039c0 <setup_pgdir>
ffffffffc0203c12:	2c051963          	bnez	a0,ffffffffc0203ee4 <do_execve+0x396>
    for (size_t i = 0; i < elf.e_phnum; i++) {
ffffffffc0203c16:	09815783          	lhu	a5,152(sp)
ffffffffc0203c1a:	4a81                	li	s5,0
ffffffffc0203c1c:	4a01                	li	s4,0
ffffffffc0203c1e:	14078063          	beqz	a5,ffffffffc0203d5e <do_execve+0x210>
    return KADDR(page2pa(page));
ffffffffc0203c22:	57fd                	li	a5,-1
ffffffffc0203c24:	83b1                	srli	a5,a5,0xc
    return page - pages + nbase;
ffffffffc0203c26:	000a1d97          	auipc	s11,0xa1
ffffffffc0203c2a:	e52d8d93          	addi	s11,s11,-430 # ffffffffc02a4a78 <pages>
ffffffffc0203c2e:	00003d17          	auipc	s10,0x3
ffffffffc0203c32:	0e2d0d13          	addi	s10,s10,226 # ffffffffc0206d10 <nbase>
    return KADDR(page2pa(page));
ffffffffc0203c36:	e43e                	sd	a5,8(sp)
ffffffffc0203c38:	a801                	j	ffffffffc0203c48 <do_execve+0xfa>
ffffffffc0203c3a:	09815783          	lhu	a5,152(sp)
ffffffffc0203c3e:	0a05                	addi	s4,s4,1
ffffffffc0203c40:	038a8a93          	addi	s5,s5,56
ffffffffc0203c44:	10fa7d63          	bgeu	s4,a5,ffffffffc0203d5e <do_execve+0x210>
        memcpy(&ph, binary + elf.e_phoff + i * sizeof(ph), sizeof(ph));
ffffffffc0203c48:	658a                	ld	a1,128(sp)
ffffffffc0203c4a:	03800613          	li	a2,56
ffffffffc0203c4e:	1028                	addi	a0,sp,40
ffffffffc0203c50:	95d6                	add	a1,a1,s5
ffffffffc0203c52:	95ce                	add	a1,a1,s3
ffffffffc0203c54:	7b1000ef          	jal	ra,ffffffffc0204c04 <memcpy>
        if (ph.p_type == ELF_PT_LOAD && (ret = load_segment(mm, binary, size, &ph)) != 0) goto fail;
ffffffffc0203c58:	56a2                	lw	a3,40(sp)
ffffffffc0203c5a:	4785                	li	a5,1
ffffffffc0203c5c:	fcf69fe3          	bne	a3,a5,ffffffffc0203c3a <do_execve+0xec>
    if (ph->p_filesz > ph->p_memsz || ph->p_offset > size ||
ffffffffc0203c60:	6726                	ld	a4,72(sp)
ffffffffc0203c62:	6646                	ld	a2,80(sp)
ffffffffc0203c64:	0ee66863          	bltu	a2,a4,ffffffffc0203d54 <do_execve+0x206>
ffffffffc0203c68:	77c2                	ld	a5,48(sp)
ffffffffc0203c6a:	0ef46563          	bltu	s0,a5,ffffffffc0203d54 <do_execve+0x206>
        ph->p_filesz > size - ph->p_offset) return -E_INVAL_ELF;
ffffffffc0203c6e:	40f407b3          	sub	a5,s0,a5
    if (ph->p_filesz > ph->p_memsz || ph->p_offset > size ||
ffffffffc0203c72:	0ee7e163          	bltu	a5,a4,ffffffffc0203d54 <do_execve+0x206>
    if (ph->p_memsz == 0) return 0;
ffffffffc0203c76:	d271                	beqz	a2,ffffffffc0203c3a <do_execve+0xec>
    if (ph->p_va < USERBASE || ph->p_va >= USERTOP ||
ffffffffc0203c78:	75e2                	ld	a1,56(sp)
ffffffffc0203c7a:	ffe007b7          	lui	a5,0xffe00
ffffffffc0203c7e:	7fe00737          	lui	a4,0x7fe00
ffffffffc0203c82:	97ae                	add	a5,a5,a1
ffffffffc0203c84:	0ce7f863          	bgeu	a5,a4,ffffffffc0203d54 <do_execve+0x206>
        ph->p_memsz > USERTOP - ph->p_va) return -E_INVAL_ELF;
ffffffffc0203c88:	01f69793          	slli	a5,a3,0x1f
ffffffffc0203c8c:	8f8d                	sub	a5,a5,a1
    if (ph->p_va < USERBASE || ph->p_va >= USERTOP ||
ffffffffc0203c8e:	0cc7e363          	bltu	a5,a2,ffffffffc0203d54 <do_execve+0x206>
    if (ph->p_flags & ELF_PF_R) { flags |= VM_READ; perm |= PTE_R; }
ffffffffc0203c92:	57b2                	lw	a5,44(sp)
ffffffffc0203c94:	0027f713          	andi	a4,a5,2
ffffffffc0203c98:	0047f513          	andi	a0,a5,4
ffffffffc0203c9c:	2701                	sext.w	a4,a4
ffffffffc0203c9e:	8b85                	andi	a5,a5,1
ffffffffc0203ca0:	c945                	beqz	a0,ffffffffc0203d50 <do_execve+0x202>
    if (ph->p_flags & ELF_PF_W) { flags |= VM_READ | VM_WRITE; perm |= PTE_R | PTE_W; }
ffffffffc0203ca2:	10070063          	beqz	a4,ffffffffc0203da2 <do_execve+0x254>
    if (ph->p_flags & ELF_PF_X) { flags |= VM_EXEC; perm |= PTE_X; }
ffffffffc0203ca6:	0e079b63          	bnez	a5,ffffffffc0203d9c <do_execve+0x24e>
    if (ph->p_flags & ELF_PF_W) { flags |= VM_READ | VM_WRITE; perm |= PTE_R | PTE_W; }
ffffffffc0203caa:	4bd9                	li	s7,22
ffffffffc0203cac:	468d                	li	a3,3
    int ret = mm_map(mm, ph->p_va, ph->p_memsz, flags, NULL);
ffffffffc0203cae:	4701                	li	a4,0
ffffffffc0203cb0:	8526                	mv	a0,s1
ffffffffc0203cb2:	80ffe0ef          	jal	ra,ffffffffc02024c0 <mm_map>
ffffffffc0203cb6:	8c2a                	mv	s8,a0
    if (ret != 0) return ret;
ffffffffc0203cb8:	ed59                	bnez	a0,ffffffffc0203d56 <do_execve+0x208>
    uintptr_t file_end = ph->p_va + ph->p_filesz;
ffffffffc0203cba:	7962                	ld	s2,56(sp)
    for (uintptr_t va = ROUNDDOWN(ph->p_va, PGSIZE); va < ph->p_va + ph->p_memsz; va += PGSIZE) {
ffffffffc0203cbc:	6746                	ld	a4,80(sp)
    uintptr_t file_end = ph->p_va + ph->p_filesz;
ffffffffc0203cbe:	66a6                	ld	a3,72(sp)
    for (uintptr_t va = ROUNDDOWN(ph->p_va, PGSIZE); va < ph->p_va + ph->p_memsz; va += PGSIZE) {
ffffffffc0203cc0:	77fd                	lui	a5,0xfffff
ffffffffc0203cc2:	00f97cb3          	and	s9,s2,a5
ffffffffc0203cc6:	974a                	add	a4,a4,s2
    uintptr_t file_end = ph->p_va + ph->p_filesz;
ffffffffc0203cc8:	9936                	add	s2,s2,a3
    for (uintptr_t va = ROUNDDOWN(ph->p_va, PGSIZE); va < ph->p_va + ph->p_memsz; va += PGSIZE) {
ffffffffc0203cca:	f6ecf8e3          	bgeu	s9,a4,ffffffffc0203c3a <do_execve+0xec>
        struct Page *page = pgdir_alloc_page(mm->pgdir, va, perm);
ffffffffc0203cce:	6c88                	ld	a0,24(s1)
ffffffffc0203cd0:	865e                	mv	a2,s7
ffffffffc0203cd2:	85e6                	mv	a1,s9
ffffffffc0203cd4:	000a1c17          	auipc	s8,0xa1
ffffffffc0203cd8:	d94c0c13          	addi	s8,s8,-620 # ffffffffc02a4a68 <va_pa_offset>
ffffffffc0203cdc:	bcefe0ef          	jal	ra,ffffffffc02020aa <pgdir_alloc_page>
        if (page == NULL) return -E_NO_MEM;
ffffffffc0203ce0:	c535                	beqz	a0,ffffffffc0203d4c <do_execve+0x1fe>
    return page - pages + nbase;
ffffffffc0203ce2:	000db683          	ld	a3,0(s11)
ffffffffc0203ce6:	000d3603          	ld	a2,0(s10)
    return KADDR(page2pa(page));
ffffffffc0203cea:	000a1797          	auipc	a5,0xa1
ffffffffc0203cee:	d3678793          	addi	a5,a5,-714 # ffffffffc02a4a20 <npage>
ffffffffc0203cf2:	6398                	ld	a4,0(a5)
    return page - pages + nbase;
ffffffffc0203cf4:	40d506b3          	sub	a3,a0,a3
    return KADDR(page2pa(page));
ffffffffc0203cf8:	67a2                	ld	a5,8(sp)
    return page - pages + nbase;
ffffffffc0203cfa:	8699                	srai	a3,a3,0x6
ffffffffc0203cfc:	96b2                	add	a3,a3,a2
    return KADDR(page2pa(page));
ffffffffc0203cfe:	00f6f633          	and	a2,a3,a5
    return page2ppn(page) << PGSHIFT;
ffffffffc0203d02:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0203d04:	1ee67863          	bgeu	a2,a4,ffffffffc0203ef4 <do_execve+0x3a6>
ffffffffc0203d08:	000c3703          	ld	a4,0(s8)
        memset(dst, 0, PGSIZE);
ffffffffc0203d0c:	6605                	lui	a2,0x1
ffffffffc0203d0e:	4581                	li	a1,0
ffffffffc0203d10:	96ba                	add	a3,a3,a4
ffffffffc0203d12:	8536                	mv	a0,a3
ffffffffc0203d14:	e036                	sd	a3,0(sp)
ffffffffc0203d16:	6dd000ef          	jal	ra,ffffffffc0204bf2 <memset>
        uintptr_t begin = va < ph->p_va ? ph->p_va : va;
ffffffffc0203d1a:	7762                	ld	a4,56(sp)
ffffffffc0203d1c:	6682                	ld	a3,0(sp)
ffffffffc0203d1e:	88ba                	mv	a7,a4
ffffffffc0203d20:	01977363          	bgeu	a4,s9,ffffffffc0203d26 <do_execve+0x1d8>
ffffffffc0203d24:	88e6                	mv	a7,s9
        uintptr_t end = va + PGSIZE < file_end ? va + PGSIZE : file_end;
ffffffffc0203d26:	6805                	lui	a6,0x1
ffffffffc0203d28:	9866                	add	a6,a6,s9
ffffffffc0203d2a:	864a                	mv	a2,s2
ffffffffc0203d2c:	01287363          	bgeu	a6,s2,ffffffffc0203d32 <do_execve+0x1e4>
ffffffffc0203d30:	8642                	mv	a2,a6
        if (begin < end) memcpy(dst + (begin - va), binary + ph->p_offset + (begin - ph->p_va), end - begin);
ffffffffc0203d32:	06c8ee63          	bltu	a7,a2,ffffffffc0203dae <do_execve+0x260>
    for (uintptr_t va = ROUNDDOWN(ph->p_va, PGSIZE); va < ph->p_va + ph->p_memsz; va += PGSIZE) {
ffffffffc0203d36:	65c6                	ld	a1,80(sp)
ffffffffc0203d38:	972e                	add	a4,a4,a1
ffffffffc0203d3a:	f0e870e3          	bgeu	a6,a4,ffffffffc0203c3a <do_execve+0xec>
        struct Page *page = pgdir_alloc_page(mm->pgdir, va, perm);
ffffffffc0203d3e:	6c88                	ld	a0,24(s1)
ffffffffc0203d40:	8cc2                	mv	s9,a6
ffffffffc0203d42:	865e                	mv	a2,s7
ffffffffc0203d44:	85e6                	mv	a1,s9
ffffffffc0203d46:	b64fe0ef          	jal	ra,ffffffffc02020aa <pgdir_alloc_page>
        if (page == NULL) return -E_NO_MEM;
ffffffffc0203d4a:	fd41                	bnez	a0,ffffffffc0203ce2 <do_execve+0x194>
            ret = -E_NO_MEM;
ffffffffc0203d4c:	5c71                	li	s8,-4
ffffffffc0203d4e:	a021                	j	ffffffffc0203d56 <do_execve+0x208>
    if (ph->p_flags & ELF_PF_W) { flags |= VM_READ | VM_WRITE; perm |= PTE_R | PTE_W; }
ffffffffc0203d50:	fb39                	bnez	a4,ffffffffc0203ca6 <do_execve+0x158>
    if (ph->p_flags & ELF_PF_X) { flags |= VM_EXEC; perm |= PTE_X; }
ffffffffc0203d52:	e3c9                	bnez	a5,ffffffffc0203dd4 <do_execve+0x286>
        ph->p_filesz > size - ph->p_offset) return -E_INVAL_ELF;
ffffffffc0203d54:	5c61                	li	s8,-8
    destroy_mm(mm);
ffffffffc0203d56:	8526                	mv	a0,s1
ffffffffc0203d58:	be3ff0ef          	jal	ra,ffffffffc020393a <destroy_mm>
    int ret = load_icode(binary, size);
    if (ret == 0) set_proc_name(current, saved);
ffffffffc0203d5c:	a005                	j	ffffffffc0203d7c <do_execve+0x22e>
    struct vma_struct *entry = find_vma(mm, elf.e_entry);
ffffffffc0203d5e:	75e6                	ld	a1,120(sp)
ffffffffc0203d60:	8526                	mv	a0,s1
ffffffffc0203d62:	dfcfe0ef          	jal	ra,ffffffffc020235e <find_vma>
    if (entry == NULL || !(entry->vm_flags & VM_EXEC) || (elf.e_entry & 1)) {
ffffffffc0203d66:	c519                	beqz	a0,ffffffffc0203d74 <do_execve+0x226>
ffffffffc0203d68:	4d1c                	lw	a5,24(a0)
ffffffffc0203d6a:	8b91                	andi	a5,a5,4
ffffffffc0203d6c:	c781                	beqz	a5,ffffffffc0203d74 <do_execve+0x226>
ffffffffc0203d6e:	77e6                	ld	a5,120(sp)
ffffffffc0203d70:	8b85                	andi	a5,a5,1
ffffffffc0203d72:	c7a5                	beqz	a5,ffffffffc0203dda <do_execve+0x28c>
    destroy_mm(mm);
ffffffffc0203d74:	8526                	mv	a0,s1
ffffffffc0203d76:	bc5ff0ef          	jal	ra,ffffffffc020393a <destroy_mm>
        ret = -E_INVAL_ELF;
ffffffffc0203d7a:	5c61                	li	s8,-8
    return ret;
}
ffffffffc0203d7c:	60b2                	ld	ra,264(sp)
ffffffffc0203d7e:	6412                	ld	s0,256(sp)
ffffffffc0203d80:	74ee                	ld	s1,248(sp)
ffffffffc0203d82:	794e                	ld	s2,240(sp)
ffffffffc0203d84:	79ae                	ld	s3,232(sp)
ffffffffc0203d86:	7a0e                	ld	s4,224(sp)
ffffffffc0203d88:	6aee                	ld	s5,216(sp)
ffffffffc0203d8a:	6b4e                	ld	s6,208(sp)
ffffffffc0203d8c:	6bae                	ld	s7,200(sp)
ffffffffc0203d8e:	7cea                	ld	s9,184(sp)
ffffffffc0203d90:	7d4a                	ld	s10,176(sp)
ffffffffc0203d92:	7daa                	ld	s11,168(sp)
ffffffffc0203d94:	8562                	mv	a0,s8
ffffffffc0203d96:	6c0e                	ld	s8,192(sp)
ffffffffc0203d98:	6151                	addi	sp,sp,272
ffffffffc0203d9a:	8082                	ret
    if (ph->p_flags & ELF_PF_X) { flags |= VM_EXEC; perm |= PTE_X; }
ffffffffc0203d9c:	4bf9                	li	s7,30
ffffffffc0203d9e:	469d                	li	a3,7
ffffffffc0203da0:	b739                	j	ffffffffc0203cae <do_execve+0x160>
    if (ph->p_flags & ELF_PF_R) { flags |= VM_READ; perm |= PTE_R; }
ffffffffc0203da2:	4bc9                	li	s7,18
    if (ph->p_flags & ELF_PF_X) { flags |= VM_EXEC; perm |= PTE_X; }
ffffffffc0203da4:	f00785e3          	beqz	a5,ffffffffc0203cae <do_execve+0x160>
ffffffffc0203da8:	4be9                	li	s7,26
ffffffffc0203daa:	4695                	li	a3,5
ffffffffc0203dac:	b709                	j	ffffffffc0203cae <do_execve+0x160>
        if (begin < end) memcpy(dst + (begin - va), binary + ph->p_offset + (begin - ph->p_va), end - begin);
ffffffffc0203dae:	75c2                	ld	a1,48(sp)
ffffffffc0203db0:	41988533          	sub	a0,a7,s9
ffffffffc0203db4:	41160633          	sub	a2,a2,a7
ffffffffc0203db8:	40e58733          	sub	a4,a1,a4
ffffffffc0203dbc:	011705b3          	add	a1,a4,a7
ffffffffc0203dc0:	95ce                	add	a1,a1,s3
ffffffffc0203dc2:	9536                	add	a0,a0,a3
ffffffffc0203dc4:	e042                	sd	a6,0(sp)
ffffffffc0203dc6:	63f000ef          	jal	ra,ffffffffc0204c04 <memcpy>
ffffffffc0203dca:	7762                	ld	a4,56(sp)
ffffffffc0203dcc:	6802                	ld	a6,0(sp)
ffffffffc0203dce:	b7a5                	j	ffffffffc0203d36 <do_execve+0x1e8>
    if (len > PROC_NAME_LEN) len = PROC_NAME_LEN;
ffffffffc0203dd0:	45bd                	li	a1,15
ffffffffc0203dd2:	b375                	j	ffffffffc0203b7e <do_execve+0x30>
    if (ph->p_flags & ELF_PF_X) { flags |= VM_EXEC; perm |= PTE_X; }
ffffffffc0203dd4:	4be1                	li	s7,24
ffffffffc0203dd6:	4691                	li	a3,4
    if (flags == 0) return -E_INVAL_ELF;
ffffffffc0203dd8:	bdd9                	j	ffffffffc0203cae <do_execve+0x160>
    ret = mm_map(mm, bottom, USTACKSIZE, VM_STACK | VM_READ | VM_WRITE, NULL);
ffffffffc0203dda:	4701                	li	a4,0
ffffffffc0203ddc:	46ad                	li	a3,11
ffffffffc0203dde:	00100637          	lui	a2,0x100
ffffffffc0203de2:	7ff005b7          	lui	a1,0x7ff00
ffffffffc0203de6:	8526                	mv	a0,s1
ffffffffc0203de8:	ed8fe0ef          	jal	ra,ffffffffc02024c0 <mm_map>
ffffffffc0203dec:	8c2a                	mv	s8,a0
    if (ret != 0) goto fail;
ffffffffc0203dee:	f525                	bnez	a0,ffffffffc0203d56 <do_execve+0x208>
ffffffffc0203df0:	5d7d                	li	s10,-1
    for (uintptr_t va = bottom + PGSIZE; va < USTACKTOP; va += PGSIZE) {
ffffffffc0203df2:	4405                	li	s0,1
ffffffffc0203df4:	7ff01cb7          	lui	s9,0x7ff01
    return page - pages + nbase;
ffffffffc0203df8:	000a1b97          	auipc	s7,0xa1
ffffffffc0203dfc:	c80b8b93          	addi	s7,s7,-896 # ffffffffc02a4a78 <pages>
ffffffffc0203e00:	00003a97          	auipc	s5,0x3
ffffffffc0203e04:	f10a8a93          	addi	s5,s5,-240 # ffffffffc0206d10 <nbase>
    return KADDR(page2pa(page));
ffffffffc0203e08:	00cd5a13          	srli	s4,s10,0xc
ffffffffc0203e0c:	000a1997          	auipc	s3,0xa1
ffffffffc0203e10:	c1498993          	addi	s3,s3,-1004 # ffffffffc02a4a20 <npage>
ffffffffc0203e14:	000a1917          	auipc	s2,0xa1
ffffffffc0203e18:	c5490913          	addi	s2,s2,-940 # ffffffffc02a4a68 <va_pa_offset>
ffffffffc0203e1c:	047e                	slli	s0,s0,0x1f
ffffffffc0203e1e:	a81d                	j	ffffffffc0203e54 <do_execve+0x306>
    return page - pages + nbase;
ffffffffc0203e20:	000bb683          	ld	a3,0(s7)
ffffffffc0203e24:	000ab603          	ld	a2,0(s5)
    return KADDR(page2pa(page));
ffffffffc0203e28:	0009b703          	ld	a4,0(s3)
    return page - pages + nbase;
ffffffffc0203e2c:	40d506b3          	sub	a3,a0,a3
ffffffffc0203e30:	8699                	srai	a3,a3,0x6
ffffffffc0203e32:	96b2                	add	a3,a3,a2
    return KADDR(page2pa(page));
ffffffffc0203e34:	0146f633          	and	a2,a3,s4
    return page2ppn(page) << PGSHIFT;
ffffffffc0203e38:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0203e3a:	0ae67d63          	bgeu	a2,a4,ffffffffc0203ef4 <do_execve+0x3a6>
ffffffffc0203e3e:	00093503          	ld	a0,0(s2)
        memset(page2kva(page), 0, PGSIZE);
ffffffffc0203e42:	6605                	lui	a2,0x1
ffffffffc0203e44:	4581                	li	a1,0
ffffffffc0203e46:	9536                	add	a0,a0,a3
ffffffffc0203e48:	5ab000ef          	jal	ra,ffffffffc0204bf2 <memset>
    for (uintptr_t va = bottom + PGSIZE; va < USTACKTOP; va += PGSIZE) {
ffffffffc0203e4c:	6705                	lui	a4,0x1
ffffffffc0203e4e:	9cba                	add	s9,s9,a4
ffffffffc0203e50:	008c8c63          	beq	s9,s0,ffffffffc0203e68 <do_execve+0x31a>
        struct Page *page = pgdir_alloc_page(mm->pgdir, va, PTE_U | PTE_R | PTE_W);
ffffffffc0203e54:	6c88                	ld	a0,24(s1)
ffffffffc0203e56:	4659                	li	a2,22
ffffffffc0203e58:	85e6                	mv	a1,s9
ffffffffc0203e5a:	a50fe0ef          	jal	ra,ffffffffc02020aa <pgdir_alloc_page>
        if (page == NULL) {
ffffffffc0203e5e:	f169                	bnez	a0,ffffffffc0203e20 <do_execve+0x2d2>
            ret = -E_NO_MEM;
ffffffffc0203e60:	5c71                	li	s8,-4
ffffffffc0203e62:	bdd5                	j	ffffffffc0203d56 <do_execve+0x208>
        !user_mem_check(current->mm, (uintptr_t)binary, size, 0)) return -E_INVAL;
ffffffffc0203e64:	5c75                	li	s8,-3
ffffffffc0203e66:	bf19                	j	ffffffffc0203d7c <do_execve+0x22e>
}

static inline int
mm_count_inc(struct mm_struct *mm)
{
    mm->mm_count += 1;
ffffffffc0203e68:	5898                	lw	a4,48(s1)
    struct mm_struct *old = current->mm;
ffffffffc0203e6a:	000b3603          	ld	a2,0(s6)
    current->pgdir = mm ? PADDR(mm->pgdir) : boot_pgdir_pa;
ffffffffc0203e6e:	6c94                	ld	a3,24(s1)
ffffffffc0203e70:	2705                	addiw	a4,a4,1
    struct mm_struct *old = current->mm;
ffffffffc0203e72:	7608                	ld	a0,40(a2)
ffffffffc0203e74:	d898                	sw	a4,48(s1)
    current->mm = mm;
ffffffffc0203e76:	f604                	sd	s1,40(a2)
    current->pgdir = mm ? PADDR(mm->pgdir) : boot_pgdir_pa;
ffffffffc0203e78:	c0200737          	lui	a4,0xc0200
ffffffffc0203e7c:	08e6e863          	bltu	a3,a4,ffffffffc0203f0c <do_execve+0x3be>
ffffffffc0203e80:	00093703          	ld	a4,0(s2)
ffffffffc0203e84:	03fd1793          	slli	a5,s10,0x3f
ffffffffc0203e88:	8e99                	sub	a3,a3,a4
ffffffffc0203e8a:	00c6d713          	srli	a4,a3,0xc
ffffffffc0203e8e:	f654                	sd	a3,168(a2)
ffffffffc0203e90:	8fd9                	or	a5,a5,a4
ffffffffc0203e92:	18079073          	csrw	satp,a5
    asm volatile("sfence.vma");
ffffffffc0203e96:	12000073          	sfence.vma
    if (old != NULL && mm_count_dec(old) == 0) destroy_mm(old);
ffffffffc0203e9a:	c511                	beqz	a0,ffffffffc0203ea6 <do_execve+0x358>
}

static inline int
mm_count_dec(struct mm_struct *mm)
{
    mm->mm_count -= 1;
ffffffffc0203e9c:	5918                	lw	a4,48(a0)
ffffffffc0203e9e:	fff7069b          	addiw	a3,a4,-1
ffffffffc0203ea2:	d914                	sw	a3,48(a0)
ffffffffc0203ea4:	c6a9                	beqz	a3,ffffffffc0203eee <do_execve+0x3a0>
    struct trapframe *tf = current->tf;
ffffffffc0203ea6:	000b3703          	ld	a4,0(s6)
    memset(tf, 0, sizeof(*tf));
ffffffffc0203eaa:	12000613          	li	a2,288
ffffffffc0203eae:	4581                	li	a1,0
    struct trapframe *tf = current->tf;
ffffffffc0203eb0:	7340                	ld	s0,160(a4)
    memset(tf, 0, sizeof(*tf));
ffffffffc0203eb2:	8522                	mv	a0,s0
ffffffffc0203eb4:	53f000ef          	jal	ra,ffffffffc0204bf2 <memset>
    tf->epc = elf.e_entry;
ffffffffc0203eb8:	7766                	ld	a4,120(sp)
ffffffffc0203eba:	10e43423          	sd	a4,264(s0)
    tf->gpr.sp = USTACKTOP;
ffffffffc0203ebe:	4705                	li	a4,1
ffffffffc0203ec0:	077e                	slli	a4,a4,0x1f
ffffffffc0203ec2:	e818                	sd	a4,16(s0)
    tf->status = (read_csr(sstatus) | SSTATUS_SPIE) & ~(SSTATUS_SPP | SSTATUS_SIE);
ffffffffc0203ec4:	10002773          	csrr	a4,sstatus
ffffffffc0203ec8:	edd77713          	andi	a4,a4,-291
ffffffffc0203ecc:	02076713          	ori	a4,a4,32
ffffffffc0203ed0:	10e43023          	sd	a4,256(s0)
    asm volatile("fence.i" ::: "memory");
ffffffffc0203ed4:	0000100f          	fence.i
    if (ret == 0) set_proc_name(current, saved);
ffffffffc0203ed8:	000b3503          	ld	a0,0(s6)
ffffffffc0203edc:	082c                	addi	a1,sp,24
ffffffffc0203ede:	befff0ef          	jal	ra,ffffffffc0203acc <set_proc_name>
ffffffffc0203ee2:	bd69                	j	ffffffffc0203d7c <do_execve+0x22e>
        mm_destroy(mm);
ffffffffc0203ee4:	8526                	mv	a0,s1
ffffffffc0203ee6:	d88fe0ef          	jal	ra,ffffffffc020246e <mm_destroy>
        return -E_NO_MEM;
ffffffffc0203eea:	5c71                	li	s8,-4
ffffffffc0203eec:	bd41                	j	ffffffffc0203d7c <do_execve+0x22e>
    if (old != NULL && mm_count_dec(old) == 0) destroy_mm(old);
ffffffffc0203eee:	a4dff0ef          	jal	ra,ffffffffc020393a <destroy_mm>
ffffffffc0203ef2:	bf55                	j	ffffffffc0203ea6 <do_execve+0x358>
    return KADDR(page2pa(page));
ffffffffc0203ef4:	00002617          	auipc	a2,0x2
ffffffffc0203ef8:	96460613          	addi	a2,a2,-1692 # ffffffffc0205858 <commands+0x590>
ffffffffc0203efc:	07100593          	li	a1,113
ffffffffc0203f00:	00002517          	auipc	a0,0x2
ffffffffc0203f04:	94850513          	addi	a0,a0,-1720 # ffffffffc0205848 <commands+0x580>
ffffffffc0203f08:	ad6fc0ef          	jal	ra,ffffffffc02001de <__panic>
    current->pgdir = mm ? PADDR(mm->pgdir) : boot_pgdir_pa;
ffffffffc0203f0c:	00002617          	auipc	a2,0x2
ffffffffc0203f10:	aa460613          	addi	a2,a2,-1372 # ffffffffc02059b0 <commands+0x6e8>
ffffffffc0203f14:	17f00593          	li	a1,383
ffffffffc0203f18:	00002517          	auipc	a0,0x2
ffffffffc0203f1c:	70050513          	addi	a0,a0,1792 # ffffffffc0206618 <default_pmm_manager+0x38>
ffffffffc0203f20:	abefc0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0203f24 <user_main>:
#define KERNEL_EXECVE2(x, xstart, xsize) __KERNEL_EXECVE2(x, xstart, xsize)


//lab5 function2 2411557
static int user_main(void *arg)
{
ffffffffc0203f24:	1101                	addi	sp,sp,-32
ffffffffc0203f26:	e426                	sd	s1,8(sp)
#ifdef TEST
    return KERNEL_EXECVE2(TEST, TESTSTART, TESTSIZE);
#else
    return KERNEL_EXECVE(exit);
ffffffffc0203f28:	000a1497          	auipc	s1,0xa1
ffffffffc0203f2c:	b1048493          	addi	s1,s1,-1264 # ffffffffc02a4a38 <current>
ffffffffc0203f30:	609c                	ld	a5,0(s1)
ffffffffc0203f32:	00002617          	auipc	a2,0x2
ffffffffc0203f36:	6fe60613          	addi	a2,a2,1790 # ffffffffc0206630 <default_pmm_manager+0x50>
ffffffffc0203f3a:	00002517          	auipc	a0,0x2
ffffffffc0203f3e:	6fe50513          	addi	a0,a0,1790 # ffffffffc0206638 <default_pmm_manager+0x58>
ffffffffc0203f42:	43cc                	lw	a1,4(a5)
{
ffffffffc0203f44:	ec06                	sd	ra,24(sp)
ffffffffc0203f46:	e822                	sd	s0,16(sp)
    return KERNEL_EXECVE(exit);
ffffffffc0203f48:	998fc0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0203f4c:	100027f3          	csrr	a5,sstatus
ffffffffc0203f50:	8b89                	andi	a5,a5,2
ffffffffc0203f52:	eba1                	bnez	a5,ffffffffc0203fa2 <user_main+0x7e>
    int ret = do_execve(name, strlen(name), binary, size);
ffffffffc0203f54:	00002517          	auipc	a0,0x2
ffffffffc0203f58:	6dc50513          	addi	a0,a0,1756 # ffffffffc0206630 <default_pmm_manager+0x50>
ffffffffc0203f5c:	3f5000ef          	jal	ra,ffffffffc0204b50 <strlen>
ffffffffc0203f60:	85aa                	mv	a1,a0
ffffffffc0203f62:	3fe07697          	auipc	a3,0x3fe07
ffffffffc0203f66:	cd668693          	addi	a3,a3,-810 # ac38 <_binary_obj___user_exit_out_size>
ffffffffc0203f6a:	00038617          	auipc	a2,0x38
ffffffffc0203f6e:	d7660613          	addi	a2,a2,-650 # ffffffffc023bce0 <_binary_obj___user_exit_out_start>
ffffffffc0203f72:	00002517          	auipc	a0,0x2
ffffffffc0203f76:	6be50513          	addi	a0,a0,1726 # ffffffffc0206630 <default_pmm_manager+0x50>
ffffffffc0203f7a:	bd5ff0ef          	jal	ra,ffffffffc0203b4e <do_execve>
ffffffffc0203f7e:	842a                	mv	s0,a0
    if (ret == 0) forkrets(current->tf);
ffffffffc0203f80:	c519                	beqz	a0,ffffffffc0203f8e <user_main+0x6a>
#endif
}
ffffffffc0203f82:	60e2                	ld	ra,24(sp)
ffffffffc0203f84:	8522                	mv	a0,s0
ffffffffc0203f86:	6442                	ld	s0,16(sp)
ffffffffc0203f88:	64a2                	ld	s1,8(sp)
ffffffffc0203f8a:	6105                	addi	sp,sp,32
ffffffffc0203f8c:	8082                	ret
    if (ret == 0) forkrets(current->tf);
ffffffffc0203f8e:	609c                	ld	a5,0(s1)
ffffffffc0203f90:	73c8                	ld	a0,160(a5)
ffffffffc0203f92:	dc5fc0ef          	jal	ra,ffffffffc0200d56 <forkrets>
}
ffffffffc0203f96:	60e2                	ld	ra,24(sp)
ffffffffc0203f98:	8522                	mv	a0,s0
ffffffffc0203f9a:	6442                	ld	s0,16(sp)
ffffffffc0203f9c:	64a2                	ld	s1,8(sp)
ffffffffc0203f9e:	6105                	addi	sp,sp,32
ffffffffc0203fa0:	8082                	ret
        intr_disable();
ffffffffc0203fa2:	977fc0ef          	jal	ra,ffffffffc0200918 <intr_disable>
    int ret = do_execve(name, strlen(name), binary, size);
ffffffffc0203fa6:	00002517          	auipc	a0,0x2
ffffffffc0203faa:	68a50513          	addi	a0,a0,1674 # ffffffffc0206630 <default_pmm_manager+0x50>
ffffffffc0203fae:	3a3000ef          	jal	ra,ffffffffc0204b50 <strlen>
ffffffffc0203fb2:	85aa                	mv	a1,a0
ffffffffc0203fb4:	3fe07697          	auipc	a3,0x3fe07
ffffffffc0203fb8:	c8468693          	addi	a3,a3,-892 # ac38 <_binary_obj___user_exit_out_size>
ffffffffc0203fbc:	00038617          	auipc	a2,0x38
ffffffffc0203fc0:	d2460613          	addi	a2,a2,-732 # ffffffffc023bce0 <_binary_obj___user_exit_out_start>
ffffffffc0203fc4:	00002517          	auipc	a0,0x2
ffffffffc0203fc8:	66c50513          	addi	a0,a0,1644 # ffffffffc0206630 <default_pmm_manager+0x50>
ffffffffc0203fcc:	b83ff0ef          	jal	ra,ffffffffc0203b4e <do_execve>
ffffffffc0203fd0:	842a                	mv	s0,a0
    if (ret == 0) forkrets(current->tf);
ffffffffc0203fd2:	c909                	beqz	a0,ffffffffc0203fe4 <user_main+0xc0>
        intr_enable();
ffffffffc0203fd4:	93ffc0ef          	jal	ra,ffffffffc0200912 <intr_enable>
}
ffffffffc0203fd8:	60e2                	ld	ra,24(sp)
ffffffffc0203fda:	8522                	mv	a0,s0
ffffffffc0203fdc:	6442                	ld	s0,16(sp)
ffffffffc0203fde:	64a2                	ld	s1,8(sp)
ffffffffc0203fe0:	6105                	addi	sp,sp,32
ffffffffc0203fe2:	8082                	ret
    if (ret == 0) forkrets(current->tf);
ffffffffc0203fe4:	609c                	ld	a5,0(s1)
ffffffffc0203fe6:	73c8                	ld	a0,160(a5)
ffffffffc0203fe8:	d6ffc0ef          	jal	ra,ffffffffc0200d56 <forkrets>
    if (flag)
ffffffffc0203fec:	b7e5                	j	ffffffffc0203fd4 <user_main+0xb0>

ffffffffc0203fee <do_fork>:
{
ffffffffc0203fee:	7159                	addi	sp,sp,-112
ffffffffc0203ff0:	e0d2                	sd	s4,64(sp)
    if (nr_process >= MAX_PROCESS)
ffffffffc0203ff2:	000a1a17          	auipc	s4,0xa1
ffffffffc0203ff6:	a5ea0a13          	addi	s4,s4,-1442 # ffffffffc02a4a50 <nr_process>
ffffffffc0203ffa:	000a2703          	lw	a4,0(s4)
{
ffffffffc0203ffe:	f486                	sd	ra,104(sp)
ffffffffc0204000:	f0a2                	sd	s0,96(sp)
ffffffffc0204002:	eca6                	sd	s1,88(sp)
ffffffffc0204004:	e8ca                	sd	s2,80(sp)
ffffffffc0204006:	e4ce                	sd	s3,72(sp)
ffffffffc0204008:	fc56                	sd	s5,56(sp)
ffffffffc020400a:	f85a                	sd	s6,48(sp)
ffffffffc020400c:	f45e                	sd	s7,40(sp)
ffffffffc020400e:	f062                	sd	s8,32(sp)
ffffffffc0204010:	ec66                	sd	s9,24(sp)
ffffffffc0204012:	e86a                	sd	s10,16(sp)
ffffffffc0204014:	e46e                	sd	s11,8(sp)
    if (nr_process >= MAX_PROCESS)
ffffffffc0204016:	6785                	lui	a5,0x1
ffffffffc0204018:	2cf75963          	bge	a4,a5,ffffffffc02042ea <do_fork+0x2fc>
ffffffffc020401c:	89aa                	mv	s3,a0
ffffffffc020401e:	892e                	mv	s2,a1
ffffffffc0204020:	84b2                	mv	s1,a2
    if ((proc = alloc_proc()) == NULL)
ffffffffc0204022:	8d5ff0ef          	jal	ra,ffffffffc02038f6 <alloc_proc>
ffffffffc0204026:	842a                	mv	s0,a0
ffffffffc0204028:	2a050563          	beqz	a0,ffffffffc02042d2 <do_fork+0x2e4>
    proc->parent = current;
ffffffffc020402c:	000a1c17          	auipc	s8,0xa1
ffffffffc0204030:	a0cc0c13          	addi	s8,s8,-1524 # ffffffffc02a4a38 <current>
ffffffffc0204034:	000c3783          	ld	a5,0(s8)
    struct Page *page = alloc_pages(KSTACKPAGE);
ffffffffc0204038:	4509                	li	a0,2
    proc->parent = current;
ffffffffc020403a:	f01c                	sd	a5,32(s0)
    struct Page *page = alloc_pages(KSTACKPAGE);
ffffffffc020403c:	d3bfc0ef          	jal	ra,ffffffffc0200d76 <alloc_pages>
    if (page != NULL)
ffffffffc0204040:	28050663          	beqz	a0,ffffffffc02042cc <do_fork+0x2de>
    return page - pages + nbase;
ffffffffc0204044:	000a1a97          	auipc	s5,0xa1
ffffffffc0204048:	a34a8a93          	addi	s5,s5,-1484 # ffffffffc02a4a78 <pages>
ffffffffc020404c:	000ab683          	ld	a3,0(s5)
ffffffffc0204050:	00003b17          	auipc	s6,0x3
ffffffffc0204054:	cc0b0b13          	addi	s6,s6,-832 # ffffffffc0206d10 <nbase>
ffffffffc0204058:	000b3783          	ld	a5,0(s6)
ffffffffc020405c:	40d506b3          	sub	a3,a0,a3
ffffffffc0204060:	8699                	srai	a3,a3,0x6
    return KADDR(page2pa(page));
ffffffffc0204062:	000a1b97          	auipc	s7,0xa1
ffffffffc0204066:	9beb8b93          	addi	s7,s7,-1602 # ffffffffc02a4a20 <npage>
    return page - pages + nbase;
ffffffffc020406a:	96be                	add	a3,a3,a5
    return KADDR(page2pa(page));
ffffffffc020406c:	000bb703          	ld	a4,0(s7)
ffffffffc0204070:	00c69793          	slli	a5,a3,0xc
ffffffffc0204074:	83b1                	srli	a5,a5,0xc
    return page2ppn(page) << PGSHIFT;
ffffffffc0204076:	06b2                	slli	a3,a3,0xc
    return KADDR(page2pa(page));
ffffffffc0204078:	28e7f163          	bgeu	a5,a4,ffffffffc02042fa <do_fork+0x30c>
    struct mm_struct *parent = current->mm, *mm = parent;
ffffffffc020407c:	000c3703          	ld	a4,0(s8)
ffffffffc0204080:	000a1c97          	auipc	s9,0xa1
ffffffffc0204084:	9e8c8c93          	addi	s9,s9,-1560 # ffffffffc02a4a68 <va_pa_offset>
ffffffffc0204088:	000cb783          	ld	a5,0(s9)
ffffffffc020408c:	02873c03          	ld	s8,40(a4) # ffffffffc0200028 <kern_entry+0x28>
ffffffffc0204090:	96be                	add	a3,a3,a5
        proc->kstack = (uintptr_t)page2kva(page);
ffffffffc0204092:	e814                	sd	a3,16(s0)
    if (parent == NULL) return 0;
ffffffffc0204094:	020c0863          	beqz	s8,ffffffffc02040c4 <do_fork+0xd6>
    if (!(clone_flags & CLONE_VM)) {
ffffffffc0204098:	1009f993          	andi	s3,s3,256
ffffffffc020409c:	1a098c63          	beqz	s3,ffffffffc0204254 <do_fork+0x266>
    mm->mm_count += 1;
ffffffffc02040a0:	030c2703          	lw	a4,48(s8)
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc02040a4:	018c3783          	ld	a5,24(s8)
ffffffffc02040a8:	c02006b7          	lui	a3,0xc0200
ffffffffc02040ac:	2705                	addiw	a4,a4,1
ffffffffc02040ae:	02ec2823          	sw	a4,48(s8)
    proc->mm = mm;
ffffffffc02040b2:	03843423          	sd	s8,40(s0)
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc02040b6:	24d7ee63          	bltu	a5,a3,ffffffffc0204312 <do_fork+0x324>
ffffffffc02040ba:	000cb703          	ld	a4,0(s9)
ffffffffc02040be:	6814                	ld	a3,16(s0)
ffffffffc02040c0:	8f99                	sub	a5,a5,a4
ffffffffc02040c2:	f45c                	sd	a5,168(s0)
    proc->tf = (struct trapframe *)(proc->kstack + KSTACKSIZE - sizeof(struct trapframe));
ffffffffc02040c4:	6789                	lui	a5,0x2
ffffffffc02040c6:	ee078793          	addi	a5,a5,-288 # 1ee0 <_binary_obj___user_faultread_out_size-0x77d8>
ffffffffc02040ca:	96be                	add	a3,a3,a5
ffffffffc02040cc:	f054                	sd	a3,160(s0)
    *(proc->tf) = *tf;
ffffffffc02040ce:	87b6                	mv	a5,a3
ffffffffc02040d0:	12048813          	addi	a6,s1,288
ffffffffc02040d4:	6088                	ld	a0,0(s1)
ffffffffc02040d6:	648c                	ld	a1,8(s1)
ffffffffc02040d8:	6890                	ld	a2,16(s1)
ffffffffc02040da:	6c98                	ld	a4,24(s1)
ffffffffc02040dc:	e388                	sd	a0,0(a5)
ffffffffc02040de:	e78c                	sd	a1,8(a5)
ffffffffc02040e0:	eb90                	sd	a2,16(a5)
ffffffffc02040e2:	ef98                	sd	a4,24(a5)
ffffffffc02040e4:	02048493          	addi	s1,s1,32
ffffffffc02040e8:	02078793          	addi	a5,a5,32
ffffffffc02040ec:	ff0494e3          	bne	s1,a6,ffffffffc02040d4 <do_fork+0xe6>
    proc->tf->gpr.a0 = 0;
ffffffffc02040f0:	0406b823          	sd	zero,80(a3) # ffffffffc0200050 <kern_init+0x6>
    proc->tf->gpr.sp = (esp == 0) ? (uintptr_t)proc->tf : esp;
ffffffffc02040f4:	12090a63          	beqz	s2,ffffffffc0204228 <do_fork+0x23a>
ffffffffc02040f8:	0126b823          	sd	s2,16(a3)
    proc->context.ra = (uintptr_t)forkret;
ffffffffc02040fc:	00000797          	auipc	a5,0x0
ffffffffc0204100:	83078793          	addi	a5,a5,-2000 # ffffffffc020392c <forkret>
ffffffffc0204104:	f81c                	sd	a5,48(s0)
    proc->context.sp = (uintptr_t)(proc->tf);
ffffffffc0204106:	fc14                	sd	a3,56(s0)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204108:	100027f3          	csrr	a5,sstatus
ffffffffc020410c:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc020410e:	4901                	li	s2,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204110:	12079b63          	bnez	a5,ffffffffc0204246 <do_fork+0x258>
    if (++last_pid >= MAX_PID)
ffffffffc0204114:	0009c597          	auipc	a1,0x9c
ffffffffc0204118:	4dc58593          	addi	a1,a1,1244 # ffffffffc02a05f0 <last_pid.1715>
ffffffffc020411c:	419c                	lw	a5,0(a1)
ffffffffc020411e:	6709                	lui	a4,0x2
ffffffffc0204120:	0017851b          	addiw	a0,a5,1
ffffffffc0204124:	c188                	sw	a0,0(a1)
ffffffffc0204126:	08e55b63          	bge	a0,a4,ffffffffc02041bc <do_fork+0x1ce>
    if (last_pid >= next_safe)
ffffffffc020412a:	0009c897          	auipc	a7,0x9c
ffffffffc020412e:	4ca88893          	addi	a7,a7,1226 # ffffffffc02a05f4 <next_safe.1714>
ffffffffc0204132:	0008a783          	lw	a5,0(a7)
ffffffffc0204136:	000a1497          	auipc	s1,0xa1
ffffffffc020413a:	96248493          	addi	s1,s1,-1694 # ffffffffc02a4a98 <proc_list>
ffffffffc020413e:	08f55663          	bge	a0,a5,ffffffffc02041ca <do_fork+0x1dc>
        proc->pid = get_pid();
ffffffffc0204142:	c048                	sw	a0,4(s0)
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
ffffffffc0204144:	45a9                	li	a1,10
ffffffffc0204146:	2501                	sext.w	a0,a0
ffffffffc0204148:	6c3000ef          	jal	ra,ffffffffc020500a <hash32>
ffffffffc020414c:	1502                	slli	a0,a0,0x20
ffffffffc020414e:	0009d797          	auipc	a5,0x9d
ffffffffc0204152:	8aa78793          	addi	a5,a5,-1878 # ffffffffc02a09f8 <hash_list>
ffffffffc0204156:	8171                	srli	a0,a0,0x1c
ffffffffc0204158:	953e                	add	a0,a0,a5
    __list_add(elm, listelm, listelm->next);
ffffffffc020415a:	650c                	ld	a1,8(a0)
    if ((proc->optr = proc->parent->cptr) != NULL)
ffffffffc020415c:	7014                	ld	a3,32(s0)
    list_add(hash_list + pid_hashfn(proc->pid), &(proc->hash_link));
ffffffffc020415e:	0d840793          	addi	a5,s0,216
    prev->next = next->prev = elm;
ffffffffc0204162:	e19c                	sd	a5,0(a1)
    __list_add(elm, listelm, listelm->next);
ffffffffc0204164:	6490                	ld	a2,8(s1)
    prev->next = next->prev = elm;
ffffffffc0204166:	e51c                	sd	a5,8(a0)
    if ((proc->optr = proc->parent->cptr) != NULL)
ffffffffc0204168:	7af8                	ld	a4,240(a3)
    list_add(&proc_list, &(proc->list_link));
ffffffffc020416a:	0c840793          	addi	a5,s0,200
    elm->next = next;
ffffffffc020416e:	f06c                	sd	a1,224(s0)
    elm->prev = prev;
ffffffffc0204170:	ec68                	sd	a0,216(s0)
    prev->next = next->prev = elm;
ffffffffc0204172:	e21c                	sd	a5,0(a2)
ffffffffc0204174:	e49c                	sd	a5,8(s1)
    elm->next = next;
ffffffffc0204176:	e870                	sd	a2,208(s0)
    elm->prev = prev;
ffffffffc0204178:	e464                	sd	s1,200(s0)
    proc->yptr = NULL;
ffffffffc020417a:	0e043c23          	sd	zero,248(s0)
    if ((proc->optr = proc->parent->cptr) != NULL)
ffffffffc020417e:	10e43023          	sd	a4,256(s0)
ffffffffc0204182:	c311                	beqz	a4,ffffffffc0204186 <do_fork+0x198>
        proc->optr->yptr = proc;
ffffffffc0204184:	ff60                	sd	s0,248(a4)
    nr_process++;
ffffffffc0204186:	000a2783          	lw	a5,0(s4)
    proc->parent->cptr = proc;
ffffffffc020418a:	fae0                	sd	s0,240(a3)
    nr_process++;
ffffffffc020418c:	2785                	addiw	a5,a5,1
ffffffffc020418e:	00fa2023          	sw	a5,0(s4)
    if (flag)
ffffffffc0204192:	0a091e63          	bnez	s2,ffffffffc020424e <do_fork+0x260>
    wakeup_proc(proc);
ffffffffc0204196:	8522                	mv	a0,s0
ffffffffc0204198:	7f0000ef          	jal	ra,ffffffffc0204988 <wakeup_proc>
    ret = proc->pid;
ffffffffc020419c:	4048                	lw	a0,4(s0)
}
ffffffffc020419e:	70a6                	ld	ra,104(sp)
ffffffffc02041a0:	7406                	ld	s0,96(sp)
ffffffffc02041a2:	64e6                	ld	s1,88(sp)
ffffffffc02041a4:	6946                	ld	s2,80(sp)
ffffffffc02041a6:	69a6                	ld	s3,72(sp)
ffffffffc02041a8:	6a06                	ld	s4,64(sp)
ffffffffc02041aa:	7ae2                	ld	s5,56(sp)
ffffffffc02041ac:	7b42                	ld	s6,48(sp)
ffffffffc02041ae:	7ba2                	ld	s7,40(sp)
ffffffffc02041b0:	7c02                	ld	s8,32(sp)
ffffffffc02041b2:	6ce2                	ld	s9,24(sp)
ffffffffc02041b4:	6d42                	ld	s10,16(sp)
ffffffffc02041b6:	6da2                	ld	s11,8(sp)
ffffffffc02041b8:	6165                	addi	sp,sp,112
ffffffffc02041ba:	8082                	ret
        last_pid = 1;
ffffffffc02041bc:	4785                	li	a5,1
ffffffffc02041be:	c19c                	sw	a5,0(a1)
        goto inside;
ffffffffc02041c0:	4505                	li	a0,1
ffffffffc02041c2:	0009c897          	auipc	a7,0x9c
ffffffffc02041c6:	43288893          	addi	a7,a7,1074 # ffffffffc02a05f4 <next_safe.1714>
    return listelm->next;
ffffffffc02041ca:	000a1497          	auipc	s1,0xa1
ffffffffc02041ce:	8ce48493          	addi	s1,s1,-1842 # ffffffffc02a4a98 <proc_list>
ffffffffc02041d2:	0084b303          	ld	t1,8(s1)
        next_safe = MAX_PID;
ffffffffc02041d6:	6789                	lui	a5,0x2
ffffffffc02041d8:	00f8a023          	sw	a5,0(a7)
ffffffffc02041dc:	4801                	li	a6,0
ffffffffc02041de:	87aa                	mv	a5,a0
        while ((le = list_next(le)) != list)
ffffffffc02041e0:	6e89                	lui	t4,0x2
ffffffffc02041e2:	0e930f63          	beq	t1,s1,ffffffffc02042e0 <do_fork+0x2f2>
ffffffffc02041e6:	8e42                	mv	t3,a6
ffffffffc02041e8:	869a                	mv	a3,t1
ffffffffc02041ea:	6609                	lui	a2,0x2
ffffffffc02041ec:	a811                	j	ffffffffc0204200 <do_fork+0x212>
            else if (proc->pid > last_pid && next_safe > proc->pid)
ffffffffc02041ee:	00e7d663          	bge	a5,a4,ffffffffc02041fa <do_fork+0x20c>
ffffffffc02041f2:	00c75463          	bge	a4,a2,ffffffffc02041fa <do_fork+0x20c>
ffffffffc02041f6:	863a                	mv	a2,a4
ffffffffc02041f8:	4e05                	li	t3,1
ffffffffc02041fa:	6694                	ld	a3,8(a3)
        while ((le = list_next(le)) != list)
ffffffffc02041fc:	00968d63          	beq	a3,s1,ffffffffc0204216 <do_fork+0x228>
            if (proc->pid == last_pid)
ffffffffc0204200:	f3c6a703          	lw	a4,-196(a3)
ffffffffc0204204:	fee795e3          	bne	a5,a4,ffffffffc02041ee <do_fork+0x200>
                if (++last_pid >= next_safe)
ffffffffc0204208:	2785                	addiw	a5,a5,1
ffffffffc020420a:	0cc7d663          	bge	a5,a2,ffffffffc02042d6 <do_fork+0x2e8>
ffffffffc020420e:	6694                	ld	a3,8(a3)
ffffffffc0204210:	4805                	li	a6,1
        while ((le = list_next(le)) != list)
ffffffffc0204212:	fe9697e3          	bne	a3,s1,ffffffffc0204200 <do_fork+0x212>
ffffffffc0204216:	00080463          	beqz	a6,ffffffffc020421e <do_fork+0x230>
ffffffffc020421a:	c19c                	sw	a5,0(a1)
ffffffffc020421c:	853e                	mv	a0,a5
ffffffffc020421e:	f20e02e3          	beqz	t3,ffffffffc0204142 <do_fork+0x154>
ffffffffc0204222:	00c8a023          	sw	a2,0(a7)
ffffffffc0204226:	bf31                	j	ffffffffc0204142 <do_fork+0x154>
    proc->tf->gpr.sp = (esp == 0) ? (uintptr_t)proc->tf : esp;
ffffffffc0204228:	8936                	mv	s2,a3
ffffffffc020422a:	0126b823          	sd	s2,16(a3)
    proc->context.ra = (uintptr_t)forkret;
ffffffffc020422e:	fffff797          	auipc	a5,0xfffff
ffffffffc0204232:	6fe78793          	addi	a5,a5,1790 # ffffffffc020392c <forkret>
ffffffffc0204236:	f81c                	sd	a5,48(s0)
    proc->context.sp = (uintptr_t)(proc->tf);
ffffffffc0204238:	fc14                	sd	a3,56(s0)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020423a:	100027f3          	csrr	a5,sstatus
ffffffffc020423e:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc0204240:	4901                	li	s2,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204242:	ec0789e3          	beqz	a5,ffffffffc0204114 <do_fork+0x126>
        intr_disable();
ffffffffc0204246:	ed2fc0ef          	jal	ra,ffffffffc0200918 <intr_disable>
        return 1;
ffffffffc020424a:	4905                	li	s2,1
ffffffffc020424c:	b5e1                	j	ffffffffc0204114 <do_fork+0x126>
        intr_enable();
ffffffffc020424e:	ec4fc0ef          	jal	ra,ffffffffc0200912 <intr_enable>
ffffffffc0204252:	b791                	j	ffffffffc0204196 <do_fork+0x1a8>
        mm = mm_create();
ffffffffc0204254:	8dafe0ef          	jal	ra,ffffffffc020232e <mm_create>
ffffffffc0204258:	8daa                	mv	s11,a0
        if (mm == NULL) return -E_NO_MEM;
ffffffffc020425a:	c129                	beqz	a0,ffffffffc020429c <do_fork+0x2ae>
        if (setup_pgdir(mm) != 0) {
ffffffffc020425c:	f64ff0ef          	jal	ra,ffffffffc02039c0 <setup_pgdir>
ffffffffc0204260:	e949                	bnez	a0,ffffffffc02042f2 <do_fork+0x304>
static inline void
lock_mm(struct mm_struct *mm)
{
    if (mm != NULL)
    {
        lock(&(mm->mm_lock));
ffffffffc0204262:	038c0993          	addi	s3,s8,56
 * test_and_set_bit - Atomically set a bit and return its old value
 * @nr:     the bit to set
 * @addr:   the address to count from
 * */
static inline bool test_and_set_bit(int nr, volatile void *addr) {
    return __test_and_op_bit(or, __NOP, nr, ((volatile unsigned long *)addr));
ffffffffc0204266:	4785                	li	a5,1
ffffffffc0204268:	40f9b7af          	amoor.d	a5,a5,(s3)
}

static inline void
lock(lock_t *lock)
{
    while (!try_lock(lock))
ffffffffc020426c:	8b85                	andi	a5,a5,1
ffffffffc020426e:	4d05                	li	s10,1
ffffffffc0204270:	c799                	beqz	a5,ffffffffc020427e <do_fork+0x290>
    {
        schedule();
ffffffffc0204272:	796000ef          	jal	ra,ffffffffc0204a08 <schedule>
ffffffffc0204276:	41a9b7af          	amoor.d	a5,s10,(s3)
    while (!try_lock(lock))
ffffffffc020427a:	8b85                	andi	a5,a5,1
ffffffffc020427c:	fbfd                	bnez	a5,ffffffffc0204272 <do_fork+0x284>
        int ret = dup_mmap(mm, parent);
ffffffffc020427e:	85e2                	mv	a1,s8
ffffffffc0204280:	856e                	mv	a0,s11
ffffffffc0204282:	aeefe0ef          	jal	ra,ffffffffc0202570 <dup_mmap>
 * test_and_clear_bit - Atomically clear a bit and return its old value
 * @nr:     the bit to clear
 * @addr:   the address to count from
 * */
static inline bool test_and_clear_bit(int nr, volatile void *addr) {
    return __test_and_op_bit(and, __NOT, nr, ((volatile unsigned long *)addr));
ffffffffc0204286:	57f9                	li	a5,-2
ffffffffc0204288:	60f9b7af          	amoand.d	a5,a5,(s3)
ffffffffc020428c:	8b85                	andi	a5,a5,1
}

static inline void
unlock(lock_t *lock)
{
    if (!test_and_clear_bit(0, lock))
ffffffffc020428e:	cfd9                	beqz	a5,ffffffffc020432c <do_fork+0x33e>
        if (ret != 0) {
ffffffffc0204290:	8c6e                	mv	s8,s11
ffffffffc0204292:	e00507e3          	beqz	a0,ffffffffc02040a0 <do_fork+0xb2>
            destroy_mm(mm);
ffffffffc0204296:	856e                	mv	a0,s11
ffffffffc0204298:	ea2ff0ef          	jal	ra,ffffffffc020393a <destroy_mm>
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
ffffffffc020429c:	6814                	ld	a3,16(s0)
    return pa2page(PADDR(kva));
ffffffffc020429e:	c02007b7          	lui	a5,0xc0200
ffffffffc02042a2:	0af6ed63          	bltu	a3,a5,ffffffffc020435c <do_fork+0x36e>
ffffffffc02042a6:	000cb783          	ld	a5,0(s9)
    if (PPN(pa) >= npage)
ffffffffc02042aa:	000bb703          	ld	a4,0(s7)
    return pa2page(PADDR(kva));
ffffffffc02042ae:	40f687b3          	sub	a5,a3,a5
    if (PPN(pa) >= npage)
ffffffffc02042b2:	83b1                	srli	a5,a5,0xc
ffffffffc02042b4:	08e7f863          	bgeu	a5,a4,ffffffffc0204344 <do_fork+0x356>
    return &pages[PPN(pa) - nbase];
ffffffffc02042b8:	000b3703          	ld	a4,0(s6)
ffffffffc02042bc:	000ab503          	ld	a0,0(s5)
ffffffffc02042c0:	4589                	li	a1,2
ffffffffc02042c2:	8f99                	sub	a5,a5,a4
ffffffffc02042c4:	079a                	slli	a5,a5,0x6
ffffffffc02042c6:	953e                	add	a0,a0,a5
ffffffffc02042c8:	aeffc0ef          	jal	ra,ffffffffc0200db6 <free_pages>
    kfree(proc);
ffffffffc02042cc:	8522                	mv	a0,s0
ffffffffc02042ce:	a2bfe0ef          	jal	ra,ffffffffc0202cf8 <kfree>
    ret = -E_NO_MEM;
ffffffffc02042d2:	5571                	li	a0,-4
    return ret;
ffffffffc02042d4:	b5e9                	j	ffffffffc020419e <do_fork+0x1b0>
                    if (last_pid >= MAX_PID)
ffffffffc02042d6:	01d7c363          	blt	a5,t4,ffffffffc02042dc <do_fork+0x2ee>
                        last_pid = 1;
ffffffffc02042da:	4785                	li	a5,1
                    goto repeat;
ffffffffc02042dc:	4805                	li	a6,1
ffffffffc02042de:	b711                	j	ffffffffc02041e2 <do_fork+0x1f4>
ffffffffc02042e0:	00080763          	beqz	a6,ffffffffc02042ee <do_fork+0x300>
ffffffffc02042e4:	c19c                	sw	a5,0(a1)
ffffffffc02042e6:	853e                	mv	a0,a5
ffffffffc02042e8:	bda9                	j	ffffffffc0204142 <do_fork+0x154>
    int ret = -E_NO_FREE_PROC;
ffffffffc02042ea:	556d                	li	a0,-5
ffffffffc02042ec:	bd4d                	j	ffffffffc020419e <do_fork+0x1b0>
ffffffffc02042ee:	4188                	lw	a0,0(a1)
ffffffffc02042f0:	bd89                	j	ffffffffc0204142 <do_fork+0x154>
            mm_destroy(mm);
ffffffffc02042f2:	856e                	mv	a0,s11
ffffffffc02042f4:	97afe0ef          	jal	ra,ffffffffc020246e <mm_destroy>
            return -E_NO_MEM;
ffffffffc02042f8:	b755                	j	ffffffffc020429c <do_fork+0x2ae>
    return KADDR(page2pa(page));
ffffffffc02042fa:	00001617          	auipc	a2,0x1
ffffffffc02042fe:	55e60613          	addi	a2,a2,1374 # ffffffffc0205858 <commands+0x590>
ffffffffc0204302:	07100593          	li	a1,113
ffffffffc0204306:	00001517          	auipc	a0,0x1
ffffffffc020430a:	54250513          	addi	a0,a0,1346 # ffffffffc0205848 <commands+0x580>
ffffffffc020430e:	ed1fb0ef          	jal	ra,ffffffffc02001de <__panic>
    proc->pgdir = PADDR(mm->pgdir);
ffffffffc0204312:	86be                	mv	a3,a5
ffffffffc0204314:	00001617          	auipc	a2,0x1
ffffffffc0204318:	69c60613          	addi	a2,a2,1692 # ffffffffc02059b0 <commands+0x6e8>
ffffffffc020431c:	17400593          	li	a1,372
ffffffffc0204320:	00002517          	auipc	a0,0x2
ffffffffc0204324:	2f850513          	addi	a0,a0,760 # ffffffffc0206618 <default_pmm_manager+0x38>
ffffffffc0204328:	eb7fb0ef          	jal	ra,ffffffffc02001de <__panic>
    {
        panic("Unlock failed.\n");
ffffffffc020432c:	00002617          	auipc	a2,0x2
ffffffffc0204330:	33460613          	addi	a2,a2,820 # ffffffffc0206660 <default_pmm_manager+0x80>
ffffffffc0204334:	03f00593          	li	a1,63
ffffffffc0204338:	00002517          	auipc	a0,0x2
ffffffffc020433c:	33850513          	addi	a0,a0,824 # ffffffffc0206670 <default_pmm_manager+0x90>
ffffffffc0204340:	e9ffb0ef          	jal	ra,ffffffffc02001de <__panic>
        panic("pa2page called with invalid pa");
ffffffffc0204344:	00001617          	auipc	a2,0x1
ffffffffc0204348:	4e460613          	addi	a2,a2,1252 # ffffffffc0205828 <commands+0x560>
ffffffffc020434c:	06900593          	li	a1,105
ffffffffc0204350:	00001517          	auipc	a0,0x1
ffffffffc0204354:	4f850513          	addi	a0,a0,1272 # ffffffffc0205848 <commands+0x580>
ffffffffc0204358:	e87fb0ef          	jal	ra,ffffffffc02001de <__panic>
    return pa2page(PADDR(kva));
ffffffffc020435c:	00001617          	auipc	a2,0x1
ffffffffc0204360:	65460613          	addi	a2,a2,1620 # ffffffffc02059b0 <commands+0x6e8>
ffffffffc0204364:	07700593          	li	a1,119
ffffffffc0204368:	00001517          	auipc	a0,0x1
ffffffffc020436c:	4e050513          	addi	a0,a0,1248 # ffffffffc0205848 <commands+0x580>
ffffffffc0204370:	e6ffb0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0204374 <kernel_thread>:
{
ffffffffc0204374:	7129                	addi	sp,sp,-320
ffffffffc0204376:	fa22                	sd	s0,304(sp)
ffffffffc0204378:	f626                	sd	s1,296(sp)
ffffffffc020437a:	f24a                	sd	s2,288(sp)
ffffffffc020437c:	84ae                	mv	s1,a1
ffffffffc020437e:	892a                	mv	s2,a0
ffffffffc0204380:	8432                	mv	s0,a2
    memset(&tf, 0, sizeof(struct trapframe));
ffffffffc0204382:	4581                	li	a1,0
ffffffffc0204384:	12000613          	li	a2,288
ffffffffc0204388:	850a                	mv	a0,sp
{
ffffffffc020438a:	fe06                	sd	ra,312(sp)
    memset(&tf, 0, sizeof(struct trapframe));
ffffffffc020438c:	067000ef          	jal	ra,ffffffffc0204bf2 <memset>
    tf.epc = (uintptr_t)kernel_thread_entry;
ffffffffc0204390:	fffff797          	auipc	a5,0xfffff
ffffffffc0204394:	4f478793          	addi	a5,a5,1268 # ffffffffc0203884 <kernel_thread_entry>
    tf.gpr.s0 = (uintptr_t)fn;
ffffffffc0204398:	e0ca                	sd	s2,64(sp)
    tf.gpr.s1 = (uintptr_t)arg;
ffffffffc020439a:	e4a6                	sd	s1,72(sp)
    tf.epc = (uintptr_t)kernel_thread_entry;
ffffffffc020439c:	e63e                	sd	a5,264(sp)
    tf.status = (read_csr(sstatus) | SSTATUS_SPP | SSTATUS_SPIE) & ~SSTATUS_SIE;
ffffffffc020439e:	100027f3          	csrr	a5,sstatus
ffffffffc02043a2:	edd7f793          	andi	a5,a5,-291
ffffffffc02043a6:	1207e793          	ori	a5,a5,288
    return do_fork(clone_flags | CLONE_VM, 0, &tf);
ffffffffc02043aa:	860a                	mv	a2,sp
ffffffffc02043ac:	10046513          	ori	a0,s0,256
ffffffffc02043b0:	4581                	li	a1,0
    tf.status = (read_csr(sstatus) | SSTATUS_SPP | SSTATUS_SPIE) & ~SSTATUS_SIE;
ffffffffc02043b2:	e23e                	sd	a5,256(sp)
    return do_fork(clone_flags | CLONE_VM, 0, &tf);
ffffffffc02043b4:	c3bff0ef          	jal	ra,ffffffffc0203fee <do_fork>
}
ffffffffc02043b8:	70f2                	ld	ra,312(sp)
ffffffffc02043ba:	7452                	ld	s0,304(sp)
ffffffffc02043bc:	74b2                	ld	s1,296(sp)
ffffffffc02043be:	7912                	ld	s2,288(sp)
ffffffffc02043c0:	6131                	addi	sp,sp,320
ffffffffc02043c2:	8082                	ret

ffffffffc02043c4 <do_yield>:
    current->need_resched = 1;
ffffffffc02043c4:	000a0797          	auipc	a5,0xa0
ffffffffc02043c8:	6747b783          	ld	a5,1652(a5) # ffffffffc02a4a38 <current>
ffffffffc02043cc:	4705                	li	a4,1
ffffffffc02043ce:	ef98                	sd	a4,24(a5)
}
ffffffffc02043d0:	4501                	li	a0,0
ffffffffc02043d2:	8082                	ret

ffffffffc02043d4 <do_kill>:
{
ffffffffc02043d4:	1101                	addi	sp,sp,-32
ffffffffc02043d6:	ec06                	sd	ra,24(sp)
ffffffffc02043d8:	e822                	sd	s0,16(sp)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02043da:	100027f3          	csrr	a5,sstatus
ffffffffc02043de:	8b89                	andi	a5,a5,2
ffffffffc02043e0:	e3b1                	bnez	a5,ffffffffc0204424 <do_kill+0x50>
    struct proc_struct *proc = find_proc(pid);
ffffffffc02043e2:	f14ff0ef          	jal	ra,ffffffffc0203af6 <find_proc>
    if (proc != NULL && proc != initproc) {
ffffffffc02043e6:	c551                	beqz	a0,ffffffffc0204472 <do_kill+0x9e>
ffffffffc02043e8:	000a0797          	auipc	a5,0xa0
ffffffffc02043ec:	6607b783          	ld	a5,1632(a5) # ffffffffc02a4a48 <initproc>
ffffffffc02043f0:	08a78163          	beq	a5,a0,ffffffffc0204472 <do_kill+0x9e>
        if (proc->state != PROC_ZOMBIE && !(proc->flags & PF_EXITING)) {
ffffffffc02043f4:	4118                	lw	a4,0(a0)
ffffffffc02043f6:	478d                	li	a5,3
ffffffffc02043f8:	06f70b63          	beq	a4,a5,ffffffffc020446e <do_kill+0x9a>
ffffffffc02043fc:	0b052783          	lw	a5,176(a0)
    return 0;
ffffffffc0204400:	4401                	li	s0,0
ffffffffc0204402:	0017f713          	andi	a4,a5,1
ffffffffc0204406:	e725                	bnez	a4,ffffffffc020446e <do_kill+0x9a>
            if (proc->wait_state & WT_INTERRUPTED) wakeup_proc(proc);
ffffffffc0204408:	0ec52703          	lw	a4,236(a0)
            proc->flags |= PF_EXITING;
ffffffffc020440c:	0017e793          	ori	a5,a5,1
ffffffffc0204410:	0af52823          	sw	a5,176(a0)
            if (proc->wait_state & WT_INTERRUPTED) wakeup_proc(proc);
ffffffffc0204414:	02074e63          	bltz	a4,ffffffffc0204450 <do_kill+0x7c>
    if (flag)
ffffffffc0204418:	4501                	li	a0,0
ffffffffc020441a:	e01d                	bnez	s0,ffffffffc0204440 <do_kill+0x6c>
}
ffffffffc020441c:	60e2                	ld	ra,24(sp)
ffffffffc020441e:	6442                	ld	s0,16(sp)
ffffffffc0204420:	6105                	addi	sp,sp,32
ffffffffc0204422:	8082                	ret
ffffffffc0204424:	842a                	mv	s0,a0
        intr_disable();
ffffffffc0204426:	cf2fc0ef          	jal	ra,ffffffffc0200918 <intr_disable>
    struct proc_struct *proc = find_proc(pid);
ffffffffc020442a:	8522                	mv	a0,s0
ffffffffc020442c:	ecaff0ef          	jal	ra,ffffffffc0203af6 <find_proc>
    if (proc != NULL && proc != initproc) {
ffffffffc0204430:	c519                	beqz	a0,ffffffffc020443e <do_kill+0x6a>
ffffffffc0204432:	000a0797          	auipc	a5,0xa0
ffffffffc0204436:	6167b783          	ld	a5,1558(a5) # ffffffffc02a4a48 <initproc>
ffffffffc020443a:	00a79e63          	bne	a5,a0,ffffffffc0204456 <do_kill+0x82>
    int ret = -E_INVAL;
ffffffffc020443e:	5575                	li	a0,-3
ffffffffc0204440:	e42a                	sd	a0,8(sp)
        intr_enable();
ffffffffc0204442:	cd0fc0ef          	jal	ra,ffffffffc0200912 <intr_enable>
}
ffffffffc0204446:	60e2                	ld	ra,24(sp)
ffffffffc0204448:	6442                	ld	s0,16(sp)
ffffffffc020444a:	6522                	ld	a0,8(sp)
ffffffffc020444c:	6105                	addi	sp,sp,32
ffffffffc020444e:	8082                	ret
            if (proc->wait_state & WT_INTERRUPTED) wakeup_proc(proc);
ffffffffc0204450:	538000ef          	jal	ra,ffffffffc0204988 <wakeup_proc>
ffffffffc0204454:	b7d1                	j	ffffffffc0204418 <do_kill+0x44>
        if (proc->state != PROC_ZOMBIE && !(proc->flags & PF_EXITING)) {
ffffffffc0204456:	4118                	lw	a4,0(a0)
ffffffffc0204458:	478d                	li	a5,3
ffffffffc020445a:	00f70863          	beq	a4,a5,ffffffffc020446a <do_kill+0x96>
ffffffffc020445e:	0b052783          	lw	a5,176(a0)
        return 1;
ffffffffc0204462:	4405                	li	s0,1
ffffffffc0204464:	0017f713          	andi	a4,a5,1
ffffffffc0204468:	d345                	beqz	a4,ffffffffc0204408 <do_kill+0x34>
        ret = -E_KILLED;
ffffffffc020446a:	555d                	li	a0,-9
ffffffffc020446c:	bfd1                	j	ffffffffc0204440 <do_kill+0x6c>
ffffffffc020446e:	555d                	li	a0,-9
    return ret;
ffffffffc0204470:	b775                	j	ffffffffc020441c <do_kill+0x48>
    int ret = -E_INVAL;
ffffffffc0204472:	5575                	li	a0,-3
ffffffffc0204474:	b765                	j	ffffffffc020441c <do_kill+0x48>

ffffffffc0204476 <do_exit>:
{
ffffffffc0204476:	7179                	addi	sp,sp,-48
ffffffffc0204478:	f022                	sd	s0,32(sp)
    assert(current != idleproc && current != initproc);
ffffffffc020447a:	000a0417          	auipc	s0,0xa0
ffffffffc020447e:	5be40413          	addi	s0,s0,1470 # ffffffffc02a4a38 <current>
ffffffffc0204482:	601c                	ld	a5,0(s0)
{
ffffffffc0204484:	f406                	sd	ra,40(sp)
ffffffffc0204486:	ec26                	sd	s1,24(sp)
ffffffffc0204488:	e84a                	sd	s2,16(sp)
ffffffffc020448a:	e44e                	sd	s3,8(sp)
    assert(current != idleproc && current != initproc);
ffffffffc020448c:	000a0717          	auipc	a4,0xa0
ffffffffc0204490:	5b473703          	ld	a4,1460(a4) # ffffffffc02a4a40 <idleproc>
ffffffffc0204494:	0ce78563          	beq	a5,a4,ffffffffc020455e <do_exit+0xe8>
ffffffffc0204498:	000a0497          	auipc	s1,0xa0
ffffffffc020449c:	5b048493          	addi	s1,s1,1456 # ffffffffc02a4a48 <initproc>
ffffffffc02044a0:	6098                	ld	a4,0(s1)
ffffffffc02044a2:	0ae78e63          	beq	a5,a4,ffffffffc020455e <do_exit+0xe8>
ffffffffc02044a6:	892a                	mv	s2,a0
    struct mm_struct *mm = current->mm;
ffffffffc02044a8:	7788                	ld	a0,40(a5)
    if (mm != NULL) {
ffffffffc02044aa:	c515                	beqz	a0,ffffffffc02044d6 <do_exit+0x60>
    current->pgdir = mm ? PADDR(mm->pgdir) : boot_pgdir_pa;
ffffffffc02044ac:	000a0697          	auipc	a3,0xa0
ffffffffc02044b0:	5c46b683          	ld	a3,1476(a3) # ffffffffc02a4a70 <boot_pgdir_pa>
    current->mm = mm;
ffffffffc02044b4:	0207b423          	sd	zero,40(a5)
    current->pgdir = mm ? PADDR(mm->pgdir) : boot_pgdir_pa;
ffffffffc02044b8:	f7d4                	sd	a3,168(a5)
ffffffffc02044ba:	57fd                	li	a5,-1
ffffffffc02044bc:	00c6d713          	srli	a4,a3,0xc
ffffffffc02044c0:	17fe                	slli	a5,a5,0x3f
ffffffffc02044c2:	8fd9                	or	a5,a5,a4
ffffffffc02044c4:	18079073          	csrw	satp,a5
    asm volatile("sfence.vma");
ffffffffc02044c8:	12000073          	sfence.vma
    mm->mm_count -= 1;
ffffffffc02044cc:	591c                	lw	a5,48(a0)
ffffffffc02044ce:	fff7871b          	addiw	a4,a5,-1
ffffffffc02044d2:	d918                	sw	a4,48(a0)
        if (mm_count_dec(mm) == 0) destroy_mm(mm);
ffffffffc02044d4:	c74d                	beqz	a4,ffffffffc020457e <do_exit+0x108>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02044d6:	100027f3          	csrr	a5,sstatus
ffffffffc02044da:	8b89                	andi	a5,a5,2
ffffffffc02044dc:	e7c5                	bnez	a5,ffffffffc0204584 <do_exit+0x10e>
    current->exit_code = error_code;
ffffffffc02044de:	601c                	ld	a5,0(s0)
    current->state = PROC_ZOMBIE;
ffffffffc02044e0:	470d                	li	a4,3
    if (current->parent->wait_state == WT_CHILD) wakeup_proc(current->parent);
ffffffffc02044e2:	7388                	ld	a0,32(a5)
    current->state = PROC_ZOMBIE;
ffffffffc02044e4:	c398                	sw	a4,0(a5)
    current->exit_code = error_code;
ffffffffc02044e6:	0f27a423          	sw	s2,232(a5)
    if (current->parent->wait_state == WT_CHILD) wakeup_proc(current->parent);
ffffffffc02044ea:	0ec52703          	lw	a4,236(a0)
ffffffffc02044ee:	800007b7          	lui	a5,0x80000
ffffffffc02044f2:	0785                	addi	a5,a5,1
ffffffffc02044f4:	08f70b63          	beq	a4,a5,ffffffffc020458a <do_exit+0x114>
    while (current->cptr != NULL) {
ffffffffc02044f8:	6014                	ld	a3,0(s0)
ffffffffc02044fa:	7afc                	ld	a5,240(a3)
ffffffffc02044fc:	c3b9                	beqz	a5,ffffffffc0204542 <do_exit+0xcc>
        if (child->state == PROC_ZOMBIE && initproc->wait_state == WT_CHILD) wakeup_proc(initproc);
ffffffffc02044fe:	800009b7          	lui	s3,0x80000
ffffffffc0204502:	490d                	li	s2,3
ffffffffc0204504:	0985                	addi	s3,s3,1
ffffffffc0204506:	a021                	j	ffffffffc020450e <do_exit+0x98>
    while (current->cptr != NULL) {
ffffffffc0204508:	6014                	ld	a3,0(s0)
ffffffffc020450a:	7afc                	ld	a5,240(a3)
ffffffffc020450c:	cb9d                	beqz	a5,ffffffffc0204542 <do_exit+0xcc>
        current->cptr = child->optr;
ffffffffc020450e:	1007b703          	ld	a4,256(a5) # ffffffff80000100 <_binary_obj___user_exit_out_size+0xffffffff7fff54c8>
ffffffffc0204512:	faf8                	sd	a4,240(a3)
        if (current->cptr) current->cptr->yptr = NULL;
ffffffffc0204514:	c319                	beqz	a4,ffffffffc020451a <do_exit+0xa4>
ffffffffc0204516:	0e073c23          	sd	zero,248(a4)
        child->parent = initproc;
ffffffffc020451a:	6088                	ld	a0,0(s1)
        child->optr = initproc->cptr;
ffffffffc020451c:	7978                	ld	a4,240(a0)
        child->parent = initproc;
ffffffffc020451e:	f388                	sd	a0,32(a5)
        child->yptr = NULL;
ffffffffc0204520:	0e07bc23          	sd	zero,248(a5)
        child->optr = initproc->cptr;
ffffffffc0204524:	10e7b023          	sd	a4,256(a5)
        if (child->optr) child->optr->yptr = child;
ffffffffc0204528:	c311                	beqz	a4,ffffffffc020452c <do_exit+0xb6>
ffffffffc020452a:	ff7c                	sd	a5,248(a4)
        if (child->state == PROC_ZOMBIE && initproc->wait_state == WT_CHILD) wakeup_proc(initproc);
ffffffffc020452c:	4398                	lw	a4,0(a5)
        initproc->cptr = child;
ffffffffc020452e:	f97c                	sd	a5,240(a0)
        if (child->state == PROC_ZOMBIE && initproc->wait_state == WT_CHILD) wakeup_proc(initproc);
ffffffffc0204530:	fd271ce3          	bne	a4,s2,ffffffffc0204508 <do_exit+0x92>
ffffffffc0204534:	0ec52783          	lw	a5,236(a0)
ffffffffc0204538:	fd3798e3          	bne	a5,s3,ffffffffc0204508 <do_exit+0x92>
ffffffffc020453c:	44c000ef          	jal	ra,ffffffffc0204988 <wakeup_proc>
ffffffffc0204540:	b7e1                	j	ffffffffc0204508 <do_exit+0x92>
    schedule();
ffffffffc0204542:	4c6000ef          	jal	ra,ffffffffc0204a08 <schedule>
    panic("zombie process resumed");
ffffffffc0204546:	00002617          	auipc	a2,0x2
ffffffffc020454a:	17260613          	addi	a2,a2,370 # ffffffffc02066b8 <default_pmm_manager+0xd8>
ffffffffc020454e:	27900593          	li	a1,633
ffffffffc0204552:	00002517          	auipc	a0,0x2
ffffffffc0204556:	0c650513          	addi	a0,a0,198 # ffffffffc0206618 <default_pmm_manager+0x38>
ffffffffc020455a:	c85fb0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(current != idleproc && current != initproc);
ffffffffc020455e:	00002697          	auipc	a3,0x2
ffffffffc0204562:	12a68693          	addi	a3,a3,298 # ffffffffc0206688 <default_pmm_manager+0xa8>
ffffffffc0204566:	00001617          	auipc	a2,0x1
ffffffffc020456a:	35a60613          	addi	a2,a2,858 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020456e:	25e00593          	li	a1,606
ffffffffc0204572:	00002517          	auipc	a0,0x2
ffffffffc0204576:	0a650513          	addi	a0,a0,166 # ffffffffc0206618 <default_pmm_manager+0x38>
ffffffffc020457a:	c65fb0ef          	jal	ra,ffffffffc02001de <__panic>
        if (mm_count_dec(mm) == 0) destroy_mm(mm);
ffffffffc020457e:	bbcff0ef          	jal	ra,ffffffffc020393a <destroy_mm>
ffffffffc0204582:	bf91                	j	ffffffffc02044d6 <do_exit+0x60>
        intr_disable();
ffffffffc0204584:	b94fc0ef          	jal	ra,ffffffffc0200918 <intr_disable>
        return 1;
ffffffffc0204588:	bf99                	j	ffffffffc02044de <do_exit+0x68>
    if (current->parent->wait_state == WT_CHILD) wakeup_proc(current->parent);
ffffffffc020458a:	3fe000ef          	jal	ra,ffffffffc0204988 <wakeup_proc>
ffffffffc020458e:	b7ad                	j	ffffffffc02044f8 <do_exit+0x82>

ffffffffc0204590 <do_wait>:
    if (pid < 0) return -E_BAD_PROC;
ffffffffc0204590:	18054763          	bltz	a0,ffffffffc020471e <do_wait+0x18e>
{
ffffffffc0204594:	711d                	addi	sp,sp,-96
ffffffffc0204596:	e4a6                	sd	s1,72(sp)
ffffffffc0204598:	e0ca                	sd	s2,64(sp)
ffffffffc020459a:	f05a                	sd	s6,32(sp)
ffffffffc020459c:	ec86                	sd	ra,88(sp)
ffffffffc020459e:	e8a2                	sd	s0,80(sp)
ffffffffc02045a0:	fc4e                	sd	s3,56(sp)
ffffffffc02045a2:	f852                	sd	s4,48(sp)
ffffffffc02045a4:	f456                	sd	s5,40(sp)
ffffffffc02045a6:	ec5e                	sd	s7,24(sp)
ffffffffc02045a8:	84aa                	mv	s1,a0
ffffffffc02045aa:	892e                	mv	s2,a1
    if (code_store && !user_mem_check(current->mm, (uintptr_t)code_store, sizeof(*code_store), 1))
ffffffffc02045ac:	000a0b17          	auipc	s6,0xa0
ffffffffc02045b0:	48cb0b13          	addi	s6,s6,1164 # ffffffffc02a4a38 <current>
ffffffffc02045b4:	c991                	beqz	a1,ffffffffc02045c8 <do_wait+0x38>
ffffffffc02045b6:	000b3783          	ld	a5,0(s6)
ffffffffc02045ba:	4685                	li	a3,1
ffffffffc02045bc:	4611                	li	a2,4
ffffffffc02045be:	7788                	ld	a0,40(a5)
ffffffffc02045c0:	ba4fe0ef          	jal	ra,ffffffffc0202964 <user_mem_check>
ffffffffc02045c4:	10050963          	beqz	a0,ffffffffc02046d6 <do_wait+0x146>
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02045c8:	100027f3          	csrr	a5,sstatus
ffffffffc02045cc:	8b89                	andi	a5,a5,2
ffffffffc02045ce:	10079063          	bnez	a5,ffffffffc02046ce <do_wait+0x13e>
    return 0;
ffffffffc02045d2:	4981                	li	s3,0
        current->wait_state = WT_CHILD;
ffffffffc02045d4:	800007b7          	lui	a5,0x80000
            if (p->state != PROC_ZOMBIE) continue;
ffffffffc02045d8:	4a8d                	li	s5,3
        current->state = PROC_SLEEPING;
ffffffffc02045da:	4b85                	li	s7,1
        current->wait_state = WT_CHILD;
ffffffffc02045dc:	00178a1b          	addiw	s4,a5,1
        for (struct proc_struct *p = current->cptr; p != NULL; p = p->optr) {
ffffffffc02045e0:	000b3703          	ld	a4,0(s6)
ffffffffc02045e4:	7b60                	ld	s0,240(a4)
ffffffffc02045e6:	0e040a63          	beqz	s0,ffffffffc02046da <do_wait+0x14a>
        bool has_child = 0;
ffffffffc02045ea:	4681                	li	a3,0
            if (pid != 0 && p->pid != pid) continue;
ffffffffc02045ec:	c485                	beqz	s1,ffffffffc0204614 <do_wait+0x84>
ffffffffc02045ee:	405c                	lw	a5,4(s0)
ffffffffc02045f0:	02978263          	beq	a5,s1,ffffffffc0204614 <do_wait+0x84>
        for (struct proc_struct *p = current->cptr; p != NULL; p = p->optr) {
ffffffffc02045f4:	10043403          	ld	s0,256(s0)
ffffffffc02045f8:	f875                	bnez	s0,ffffffffc02045ec <do_wait+0x5c>
        if (!has_child) {
ffffffffc02045fa:	c2e5                	beqz	a3,ffffffffc02046da <do_wait+0x14a>
        if (current->flags & PF_EXITING) do_exit(-E_KILLED);
ffffffffc02045fc:	0b072783          	lw	a5,176(a4)
ffffffffc0204600:	8b85                	andi	a5,a5,1
ffffffffc0204602:	10079b63          	bnez	a5,ffffffffc0204718 <do_wait+0x188>
        current->state = PROC_SLEEPING;
ffffffffc0204606:	01772023          	sw	s7,0(a4)
        current->wait_state = WT_CHILD;
ffffffffc020460a:	0f472623          	sw	s4,236(a4)
        schedule();
ffffffffc020460e:	3fa000ef          	jal	ra,ffffffffc0204a08 <schedule>
    for (;;) {
ffffffffc0204612:	b7f9                	j	ffffffffc02045e0 <do_wait+0x50>
            if (p->state != PROC_ZOMBIE) continue;
ffffffffc0204614:	401c                	lw	a5,0(s0)
ffffffffc0204616:	0b579263          	bne	a5,s5,ffffffffc02046ba <do_wait+0x12a>
            if (code_store) memcpy(code_store, &p->exit_code, sizeof(*code_store));
ffffffffc020461a:	00090863          	beqz	s2,ffffffffc020462a <do_wait+0x9a>
ffffffffc020461e:	4611                	li	a2,4
ffffffffc0204620:	0e840593          	addi	a1,s0,232
ffffffffc0204624:	854a                	mv	a0,s2
ffffffffc0204626:	5de000ef          	jal	ra,ffffffffc0204c04 <memcpy>
    __list_del(listelm->prev, listelm->next);
ffffffffc020462a:	6c70                	ld	a2,216(s0)
ffffffffc020462c:	7074                	ld	a3,224(s0)
    if (proc->optr != NULL)
ffffffffc020462e:	10043703          	ld	a4,256(s0)
ffffffffc0204632:	7c7c                	ld	a5,248(s0)
    prev->next = next;
ffffffffc0204634:	e614                	sd	a3,8(a2)
    next->prev = prev;
ffffffffc0204636:	e290                	sd	a2,0(a3)
    __list_del(listelm->prev, listelm->next);
ffffffffc0204638:	6470                	ld	a2,200(s0)
ffffffffc020463a:	6874                	ld	a3,208(s0)
    prev->next = next;
ffffffffc020463c:	e614                	sd	a3,8(a2)
    next->prev = prev;
ffffffffc020463e:	e290                	sd	a2,0(a3)
ffffffffc0204640:	c319                	beqz	a4,ffffffffc0204646 <do_wait+0xb6>
        proc->optr->yptr = proc->yptr;
ffffffffc0204642:	ff7c                	sd	a5,248(a4)
ffffffffc0204644:	7c7c                	ld	a5,248(s0)
    if (proc->yptr != NULL)
ffffffffc0204646:	c3c9                	beqz	a5,ffffffffc02046c8 <do_wait+0x138>
        proc->yptr->optr = proc->optr;
ffffffffc0204648:	10e7b023          	sd	a4,256(a5) # ffffffff80000100 <_binary_obj___user_exit_out_size+0xffffffff7fff54c8>
    nr_process--;
ffffffffc020464c:	000a0717          	auipc	a4,0xa0
ffffffffc0204650:	40470713          	addi	a4,a4,1028 # ffffffffc02a4a50 <nr_process>
ffffffffc0204654:	431c                	lw	a5,0(a4)
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
ffffffffc0204656:	6814                	ld	a3,16(s0)
    return pa2page(PADDR(kva));
ffffffffc0204658:	c0200637          	lui	a2,0xc0200
    nr_process--;
ffffffffc020465c:	37fd                	addiw	a5,a5,-1
ffffffffc020465e:	c31c                	sw	a5,0(a4)
ffffffffc0204660:	0ac6e063          	bltu	a3,a2,ffffffffc0204700 <do_wait+0x170>
ffffffffc0204664:	000a0517          	auipc	a0,0xa0
ffffffffc0204668:	40453503          	ld	a0,1028(a0) # ffffffffc02a4a68 <va_pa_offset>
ffffffffc020466c:	8e89                	sub	a3,a3,a0
    if (PPN(pa) >= npage)
ffffffffc020466e:	82b1                	srli	a3,a3,0xc
ffffffffc0204670:	000a0797          	auipc	a5,0xa0
ffffffffc0204674:	3b07b783          	ld	a5,944(a5) # ffffffffc02a4a20 <npage>
ffffffffc0204678:	06f6f863          	bgeu	a3,a5,ffffffffc02046e8 <do_wait+0x158>
    return &pages[PPN(pa) - nbase];
ffffffffc020467c:	00002517          	auipc	a0,0x2
ffffffffc0204680:	69453503          	ld	a0,1684(a0) # ffffffffc0206d10 <nbase>
ffffffffc0204684:	8e89                	sub	a3,a3,a0
ffffffffc0204686:	069a                	slli	a3,a3,0x6
    free_pages(kva2page((void *)(proc->kstack)), KSTACKPAGE);
ffffffffc0204688:	000a0517          	auipc	a0,0xa0
ffffffffc020468c:	3f053503          	ld	a0,1008(a0) # ffffffffc02a4a78 <pages>
ffffffffc0204690:	9536                	add	a0,a0,a3
ffffffffc0204692:	4589                	li	a1,2
ffffffffc0204694:	f22fc0ef          	jal	ra,ffffffffc0200db6 <free_pages>
            kfree(p);
ffffffffc0204698:	8522                	mv	a0,s0
ffffffffc020469a:	e5efe0ef          	jal	ra,ffffffffc0202cf8 <kfree>
            return 0;
ffffffffc020469e:	4501                	li	a0,0
    if (flag)
ffffffffc02046a0:	00099f63          	bnez	s3,ffffffffc02046be <do_wait+0x12e>
}
ffffffffc02046a4:	60e6                	ld	ra,88(sp)
ffffffffc02046a6:	6446                	ld	s0,80(sp)
ffffffffc02046a8:	64a6                	ld	s1,72(sp)
ffffffffc02046aa:	6906                	ld	s2,64(sp)
ffffffffc02046ac:	79e2                	ld	s3,56(sp)
ffffffffc02046ae:	7a42                	ld	s4,48(sp)
ffffffffc02046b0:	7aa2                	ld	s5,40(sp)
ffffffffc02046b2:	7b02                	ld	s6,32(sp)
ffffffffc02046b4:	6be2                	ld	s7,24(sp)
ffffffffc02046b6:	6125                	addi	sp,sp,96
ffffffffc02046b8:	8082                	ret
            has_child = 1;
ffffffffc02046ba:	4685                	li	a3,1
ffffffffc02046bc:	bf25                	j	ffffffffc02045f4 <do_wait+0x64>
ffffffffc02046be:	e42a                	sd	a0,8(sp)
        intr_enable();
ffffffffc02046c0:	a52fc0ef          	jal	ra,ffffffffc0200912 <intr_enable>
ffffffffc02046c4:	6522                	ld	a0,8(sp)
ffffffffc02046c6:	bff9                	j	ffffffffc02046a4 <do_wait+0x114>
        proc->parent->cptr = proc->optr;
ffffffffc02046c8:	701c                	ld	a5,32(s0)
ffffffffc02046ca:	fbf8                	sd	a4,240(a5)
ffffffffc02046cc:	b741                	j	ffffffffc020464c <do_wait+0xbc>
        intr_disable();
ffffffffc02046ce:	a4afc0ef          	jal	ra,ffffffffc0200918 <intr_disable>
        return 1;
ffffffffc02046d2:	4985                	li	s3,1
ffffffffc02046d4:	b701                	j	ffffffffc02045d4 <do_wait+0x44>
        return -E_INVAL;
ffffffffc02046d6:	5575                	li	a0,-3
ffffffffc02046d8:	b7f1                	j	ffffffffc02046a4 <do_wait+0x114>
    if (pid < 0) return -E_BAD_PROC;
ffffffffc02046da:	5579                	li	a0,-2
    if (flag)
ffffffffc02046dc:	fc0984e3          	beqz	s3,ffffffffc02046a4 <do_wait+0x114>
        intr_enable();
ffffffffc02046e0:	a32fc0ef          	jal	ra,ffffffffc0200912 <intr_enable>
            return -E_BAD_PROC;
ffffffffc02046e4:	5579                	li	a0,-2
ffffffffc02046e6:	bf7d                	j	ffffffffc02046a4 <do_wait+0x114>
        panic("pa2page called with invalid pa");
ffffffffc02046e8:	00001617          	auipc	a2,0x1
ffffffffc02046ec:	14060613          	addi	a2,a2,320 # ffffffffc0205828 <commands+0x560>
ffffffffc02046f0:	06900593          	li	a1,105
ffffffffc02046f4:	00001517          	auipc	a0,0x1
ffffffffc02046f8:	15450513          	addi	a0,a0,340 # ffffffffc0205848 <commands+0x580>
ffffffffc02046fc:	ae3fb0ef          	jal	ra,ffffffffc02001de <__panic>
    return pa2page(PADDR(kva));
ffffffffc0204700:	00001617          	auipc	a2,0x1
ffffffffc0204704:	2b060613          	addi	a2,a2,688 # ffffffffc02059b0 <commands+0x6e8>
ffffffffc0204708:	07700593          	li	a1,119
ffffffffc020470c:	00001517          	auipc	a0,0x1
ffffffffc0204710:	13c50513          	addi	a0,a0,316 # ffffffffc0205848 <commands+0x580>
ffffffffc0204714:	acbfb0ef          	jal	ra,ffffffffc02001de <__panic>
        if (current->flags & PF_EXITING) do_exit(-E_KILLED);
ffffffffc0204718:	555d                	li	a0,-9
ffffffffc020471a:	d5dff0ef          	jal	ra,ffffffffc0204476 <do_exit>
    if (pid < 0) return -E_BAD_PROC;
ffffffffc020471e:	5579                	li	a0,-2
}
ffffffffc0204720:	8082                	ret

ffffffffc0204722 <init_main>:

static int init_main(void *arg)
{
ffffffffc0204722:	1141                	addi	sp,sp,-16
    int pid = kernel_thread(user_main, NULL, 0);
ffffffffc0204724:	4601                	li	a2,0
ffffffffc0204726:	4581                	li	a1,0
ffffffffc0204728:	fffff517          	auipc	a0,0xfffff
ffffffffc020472c:	7fc50513          	addi	a0,a0,2044 # ffffffffc0203f24 <user_main>
{
ffffffffc0204730:	e406                	sd	ra,8(sp)
    int pid = kernel_thread(user_main, NULL, 0);
ffffffffc0204732:	c43ff0ef          	jal	ra,ffffffffc0204374 <kernel_thread>
    assert(pid > 0);
ffffffffc0204736:	04a05463          	blez	a0,ffffffffc020477e <init_main+0x5c>
    while (do_wait(0, NULL) == 0) {}
ffffffffc020473a:	4581                	li	a1,0
ffffffffc020473c:	4501                	li	a0,0
ffffffffc020473e:	e53ff0ef          	jal	ra,ffffffffc0204590 <do_wait>
ffffffffc0204742:	dd65                	beqz	a0,ffffffffc020473a <init_main+0x18>
    assert(nr_process == 2 && current->cptr == NULL);
ffffffffc0204744:	000a0717          	auipc	a4,0xa0
ffffffffc0204748:	30c72703          	lw	a4,780(a4) # ffffffffc02a4a50 <nr_process>
ffffffffc020474c:	4789                	li	a5,2
ffffffffc020474e:	00f71863          	bne	a4,a5,ffffffffc020475e <init_main+0x3c>
ffffffffc0204752:	000a0797          	auipc	a5,0xa0
ffffffffc0204756:	2e67b783          	ld	a5,742(a5) # ffffffffc02a4a38 <current>
ffffffffc020475a:	7bfc                	ld	a5,240(a5)
ffffffffc020475c:	c3a9                	beqz	a5,ffffffffc020479e <init_main+0x7c>
ffffffffc020475e:	00002697          	auipc	a3,0x2
ffffffffc0204762:	f7a68693          	addi	a3,a3,-134 # ffffffffc02066d8 <default_pmm_manager+0xf8>
ffffffffc0204766:	00001617          	auipc	a2,0x1
ffffffffc020476a:	15a60613          	addi	a2,a2,346 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020476e:	2cb00593          	li	a1,715
ffffffffc0204772:	00002517          	auipc	a0,0x2
ffffffffc0204776:	ea650513          	addi	a0,a0,-346 # ffffffffc0206618 <default_pmm_manager+0x38>
ffffffffc020477a:	a65fb0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(pid > 0);
ffffffffc020477e:	00002697          	auipc	a3,0x2
ffffffffc0204782:	f5268693          	addi	a3,a3,-174 # ffffffffc02066d0 <default_pmm_manager+0xf0>
ffffffffc0204786:	00001617          	auipc	a2,0x1
ffffffffc020478a:	13a60613          	addi	a2,a2,314 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020478e:	2c900593          	li	a1,713
ffffffffc0204792:	00002517          	auipc	a0,0x2
ffffffffc0204796:	e8650513          	addi	a0,a0,-378 # ffffffffc0206618 <default_pmm_manager+0x38>
ffffffffc020479a:	a45fb0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(initproc->cptr == NULL && initproc->yptr == NULL && initproc->optr == NULL);
ffffffffc020479e:	000a0797          	auipc	a5,0xa0
ffffffffc02047a2:	2aa7b783          	ld	a5,682(a5) # ffffffffc02a4a48 <initproc>
ffffffffc02047a6:	7bf8                	ld	a4,240(a5)
ffffffffc02047a8:	c30d                	beqz	a4,ffffffffc02047ca <init_main+0xa8>
ffffffffc02047aa:	00002697          	auipc	a3,0x2
ffffffffc02047ae:	f5e68693          	addi	a3,a3,-162 # ffffffffc0206708 <default_pmm_manager+0x128>
ffffffffc02047b2:	00001617          	auipc	a2,0x1
ffffffffc02047b6:	10e60613          	addi	a2,a2,270 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02047ba:	2cc00593          	li	a1,716
ffffffffc02047be:	00002517          	auipc	a0,0x2
ffffffffc02047c2:	e5a50513          	addi	a0,a0,-422 # ffffffffc0206618 <default_pmm_manager+0x38>
ffffffffc02047c6:	a19fb0ef          	jal	ra,ffffffffc02001de <__panic>
ffffffffc02047ca:	7ff8                	ld	a4,248(a5)
ffffffffc02047cc:	ff79                	bnez	a4,ffffffffc02047aa <init_main+0x88>
ffffffffc02047ce:	1007b703          	ld	a4,256(a5)
ffffffffc02047d2:	ff61                	bnez	a4,ffffffffc02047aa <init_main+0x88>
    return listelm->next;
ffffffffc02047d4:	000a0717          	auipc	a4,0xa0
ffffffffc02047d8:	2c470713          	addi	a4,a4,708 # ffffffffc02a4a98 <proc_list>
    assert(list_next(&proc_list) == &(initproc->list_link));
ffffffffc02047dc:	6714                	ld	a3,8(a4)
ffffffffc02047de:	0c878793          	addi	a5,a5,200
ffffffffc02047e2:	02d78263          	beq	a5,a3,ffffffffc0204806 <init_main+0xe4>
ffffffffc02047e6:	00002697          	auipc	a3,0x2
ffffffffc02047ea:	f7268693          	addi	a3,a3,-142 # ffffffffc0206758 <default_pmm_manager+0x178>
ffffffffc02047ee:	00001617          	auipc	a2,0x1
ffffffffc02047f2:	0d260613          	addi	a2,a2,210 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02047f6:	2cd00593          	li	a1,717
ffffffffc02047fa:	00002517          	auipc	a0,0x2
ffffffffc02047fe:	e1e50513          	addi	a0,a0,-482 # ffffffffc0206618 <default_pmm_manager+0x38>
ffffffffc0204802:	9ddfb0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(list_prev(&proc_list) == &(initproc->list_link));
ffffffffc0204806:	6318                	ld	a4,0(a4)
ffffffffc0204808:	02e78263          	beq	a5,a4,ffffffffc020482c <init_main+0x10a>
ffffffffc020480c:	00002697          	auipc	a3,0x2
ffffffffc0204810:	f7c68693          	addi	a3,a3,-132 # ffffffffc0206788 <default_pmm_manager+0x1a8>
ffffffffc0204814:	00001617          	auipc	a2,0x1
ffffffffc0204818:	0ac60613          	addi	a2,a2,172 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc020481c:	2ce00593          	li	a1,718
ffffffffc0204820:	00002517          	auipc	a0,0x2
ffffffffc0204824:	df850513          	addi	a0,a0,-520 # ffffffffc0206618 <default_pmm_manager+0x38>
ffffffffc0204828:	9b7fb0ef          	jal	ra,ffffffffc02001de <__panic>
    cprintf("all user-mode processes have quit.\n");
ffffffffc020482c:	00002517          	auipc	a0,0x2
ffffffffc0204830:	f8c50513          	addi	a0,a0,-116 # ffffffffc02067b8 <default_pmm_manager+0x1d8>
ffffffffc0204834:	8adfb0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    cprintf("init check memory pass.\n");
ffffffffc0204838:	00002517          	auipc	a0,0x2
ffffffffc020483c:	fa850513          	addi	a0,a0,-88 # ffffffffc02067e0 <default_pmm_manager+0x200>
ffffffffc0204840:	8a1fb0ef          	jal	ra,ffffffffc02000e0 <cprintf>
    for (;;) kmonitor(NULL);
ffffffffc0204844:	4501                	li	a0,0
ffffffffc0204846:	b6ffb0ef          	jal	ra,ffffffffc02003b4 <kmonitor>
ffffffffc020484a:	bfed                	j	ffffffffc0204844 <init_main+0x122>

ffffffffc020484c <proc_init>:
}


void proc_init(void)
{
ffffffffc020484c:	1101                	addi	sp,sp,-32
    elm->prev = elm->next = elm;
ffffffffc020484e:	000a0797          	auipc	a5,0xa0
ffffffffc0204852:	24a78793          	addi	a5,a5,586 # ffffffffc02a4a98 <proc_list>
ffffffffc0204856:	ec06                	sd	ra,24(sp)
ffffffffc0204858:	e822                	sd	s0,16(sp)
ffffffffc020485a:	e426                	sd	s1,8(sp)
ffffffffc020485c:	e04a                	sd	s2,0(sp)
ffffffffc020485e:	e79c                	sd	a5,8(a5)
ffffffffc0204860:	e39c                	sd	a5,0(a5)
    int i;

    list_init(&proc_list);
    // clear
    for (i = 0; i < HASH_LIST_SIZE; i++)
ffffffffc0204862:	000a0717          	auipc	a4,0xa0
ffffffffc0204866:	19670713          	addi	a4,a4,406 # ffffffffc02a49f8 <is_panic>
ffffffffc020486a:	0009c797          	auipc	a5,0x9c
ffffffffc020486e:	18e78793          	addi	a5,a5,398 # ffffffffc02a09f8 <hash_list>
ffffffffc0204872:	e79c                	sd	a5,8(a5)
ffffffffc0204874:	e39c                	sd	a5,0(a5)
ffffffffc0204876:	07c1                	addi	a5,a5,16
ffffffffc0204878:	fef71de3          	bne	a4,a5,ffffffffc0204872 <proc_init+0x26>
    {
        list_init(hash_list + i);
    }

    if ((idleproc = alloc_proc()) == NULL)
ffffffffc020487c:	87aff0ef          	jal	ra,ffffffffc02038f6 <alloc_proc>
ffffffffc0204880:	000a0417          	auipc	s0,0xa0
ffffffffc0204884:	1c040413          	addi	s0,s0,448 # ffffffffc02a4a40 <idleproc>
ffffffffc0204888:	e008                	sd	a0,0(s0)
ffffffffc020488a:	c559                	beqz	a0,ffffffffc0204918 <proc_init+0xcc>
    {
        panic("cannot alloc idleproc.\n");
    }

    idleproc->pid = 0;
    idleproc->state = PROC_RUNNABLE;
ffffffffc020488c:	4709                	li	a4,2
ffffffffc020488e:	e118                	sd	a4,0(a0)
    idleproc->kstack = (uintptr_t)bootstack;
    idleproc->need_resched = 1;
ffffffffc0204890:	4485                	li	s1,1
    idleproc->kstack = (uintptr_t)bootstack;
ffffffffc0204892:	00002717          	auipc	a4,0x2
ffffffffc0204896:	76e70713          	addi	a4,a4,1902 # ffffffffc0207000 <bootstack>
    set_proc_name(idleproc, "idle");
ffffffffc020489a:	00002597          	auipc	a1,0x2
ffffffffc020489e:	f7e58593          	addi	a1,a1,-130 # ffffffffc0206818 <default_pmm_manager+0x238>
    idleproc->kstack = (uintptr_t)bootstack;
ffffffffc02048a2:	e918                	sd	a4,16(a0)
    idleproc->need_resched = 1;
ffffffffc02048a4:	ed04                	sd	s1,24(a0)
    set_proc_name(idleproc, "idle");
ffffffffc02048a6:	a26ff0ef          	jal	ra,ffffffffc0203acc <set_proc_name>
    nr_process++;
ffffffffc02048aa:	000a0717          	auipc	a4,0xa0
ffffffffc02048ae:	1a670713          	addi	a4,a4,422 # ffffffffc02a4a50 <nr_process>
ffffffffc02048b2:	431c                	lw	a5,0(a4)

    current = idleproc;
ffffffffc02048b4:	6014                	ld	a3,0(s0)
    // 创建 1 号 initproc
    int pid = kernel_thread(init_main, "Hello world!!", 0);
ffffffffc02048b6:	4601                	li	a2,0
    nr_process++;
ffffffffc02048b8:	2785                	addiw	a5,a5,1
    int pid = kernel_thread(init_main, "Hello world!!", 0);
ffffffffc02048ba:	00002597          	auipc	a1,0x2
ffffffffc02048be:	f6658593          	addi	a1,a1,-154 # ffffffffc0206820 <default_pmm_manager+0x240>
ffffffffc02048c2:	00000517          	auipc	a0,0x0
ffffffffc02048c6:	e6050513          	addi	a0,a0,-416 # ffffffffc0204722 <init_main>
    nr_process++;
ffffffffc02048ca:	c31c                	sw	a5,0(a4)
    current = idleproc;
ffffffffc02048cc:	000a0797          	auipc	a5,0xa0
ffffffffc02048d0:	16d7b623          	sd	a3,364(a5) # ffffffffc02a4a38 <current>
    int pid = kernel_thread(init_main, "Hello world!!", 0);
ffffffffc02048d4:	aa1ff0ef          	jal	ra,ffffffffc0204374 <kernel_thread>
    if (pid <= 0)
ffffffffc02048d8:	08a05c63          	blez	a0,ffffffffc0204970 <proc_init+0x124>
    {
        panic("create init_main failed.\n");
    }

    initproc = find_proc(pid);
ffffffffc02048dc:	a1aff0ef          	jal	ra,ffffffffc0203af6 <find_proc>
ffffffffc02048e0:	000a0917          	auipc	s2,0xa0
ffffffffc02048e4:	16890913          	addi	s2,s2,360 # ffffffffc02a4a48 <initproc>
    set_proc_name(initproc, "init");
ffffffffc02048e8:	00002597          	auipc	a1,0x2
ffffffffc02048ec:	f6858593          	addi	a1,a1,-152 # ffffffffc0206850 <default_pmm_manager+0x270>
    initproc = find_proc(pid);
ffffffffc02048f0:	00a93023          	sd	a0,0(s2)
    set_proc_name(initproc, "init");
ffffffffc02048f4:	9d8ff0ef          	jal	ra,ffffffffc0203acc <set_proc_name>

    assert(idleproc != NULL && idleproc->pid == 0);
ffffffffc02048f8:	601c                	ld	a5,0(s0)
ffffffffc02048fa:	cbb9                	beqz	a5,ffffffffc0204950 <proc_init+0x104>
ffffffffc02048fc:	43dc                	lw	a5,4(a5)
ffffffffc02048fe:	eba9                	bnez	a5,ffffffffc0204950 <proc_init+0x104>
    assert(initproc != NULL && initproc->pid == 1);
ffffffffc0204900:	00093783          	ld	a5,0(s2)
ffffffffc0204904:	c795                	beqz	a5,ffffffffc0204930 <proc_init+0xe4>
ffffffffc0204906:	43dc                	lw	a5,4(a5)
ffffffffc0204908:	02979463          	bne	a5,s1,ffffffffc0204930 <proc_init+0xe4>
}
ffffffffc020490c:	60e2                	ld	ra,24(sp)
ffffffffc020490e:	6442                	ld	s0,16(sp)
ffffffffc0204910:	64a2                	ld	s1,8(sp)
ffffffffc0204912:	6902                	ld	s2,0(sp)
ffffffffc0204914:	6105                	addi	sp,sp,32
ffffffffc0204916:	8082                	ret
        panic("cannot alloc idleproc.\n");
ffffffffc0204918:	00002617          	auipc	a2,0x2
ffffffffc020491c:	ee860613          	addi	a2,a2,-280 # ffffffffc0206800 <default_pmm_manager+0x220>
ffffffffc0204920:	2e200593          	li	a1,738
ffffffffc0204924:	00002517          	auipc	a0,0x2
ffffffffc0204928:	cf450513          	addi	a0,a0,-780 # ffffffffc0206618 <default_pmm_manager+0x38>
ffffffffc020492c:	8b3fb0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(initproc != NULL && initproc->pid == 1);
ffffffffc0204930:	00002697          	auipc	a3,0x2
ffffffffc0204934:	f5068693          	addi	a3,a3,-176 # ffffffffc0206880 <default_pmm_manager+0x2a0>
ffffffffc0204938:	00001617          	auipc	a2,0x1
ffffffffc020493c:	f8860613          	addi	a2,a2,-120 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0204940:	2f800593          	li	a1,760
ffffffffc0204944:	00002517          	auipc	a0,0x2
ffffffffc0204948:	cd450513          	addi	a0,a0,-812 # ffffffffc0206618 <default_pmm_manager+0x38>
ffffffffc020494c:	893fb0ef          	jal	ra,ffffffffc02001de <__panic>
    assert(idleproc != NULL && idleproc->pid == 0);
ffffffffc0204950:	00002697          	auipc	a3,0x2
ffffffffc0204954:	f0868693          	addi	a3,a3,-248 # ffffffffc0206858 <default_pmm_manager+0x278>
ffffffffc0204958:	00001617          	auipc	a2,0x1
ffffffffc020495c:	f6860613          	addi	a2,a2,-152 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc0204960:	2f700593          	li	a1,759
ffffffffc0204964:	00002517          	auipc	a0,0x2
ffffffffc0204968:	cb450513          	addi	a0,a0,-844 # ffffffffc0206618 <default_pmm_manager+0x38>
ffffffffc020496c:	873fb0ef          	jal	ra,ffffffffc02001de <__panic>
        panic("create init_main failed.\n");
ffffffffc0204970:	00002617          	auipc	a2,0x2
ffffffffc0204974:	ec060613          	addi	a2,a2,-320 # ffffffffc0206830 <default_pmm_manager+0x250>
ffffffffc0204978:	2f100593          	li	a1,753
ffffffffc020497c:	00002517          	auipc	a0,0x2
ffffffffc0204980:	c9c50513          	addi	a0,a0,-868 # ffffffffc0206618 <default_pmm_manager+0x38>
ffffffffc0204984:	85bfb0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0204988 <wakeup_proc>:
#include <sched.h>
#include <assert.h>

void wakeup_proc(struct proc_struct *proc)
{
    assert(proc->state != PROC_ZOMBIE);
ffffffffc0204988:	4118                	lw	a4,0(a0)
{
ffffffffc020498a:	1101                	addi	sp,sp,-32
ffffffffc020498c:	ec06                	sd	ra,24(sp)
ffffffffc020498e:	e822                	sd	s0,16(sp)
ffffffffc0204990:	e426                	sd	s1,8(sp)
    assert(proc->state != PROC_ZOMBIE);
ffffffffc0204992:	478d                	li	a5,3
ffffffffc0204994:	04f70b63          	beq	a4,a5,ffffffffc02049ea <wakeup_proc+0x62>
ffffffffc0204998:	842a                	mv	s0,a0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc020499a:	100027f3          	csrr	a5,sstatus
ffffffffc020499e:	8b89                	andi	a5,a5,2
    return 0;
ffffffffc02049a0:	4481                	li	s1,0
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc02049a2:	ef9d                	bnez	a5,ffffffffc02049e0 <wakeup_proc+0x58>
    bool intr_flag;
    local_intr_save(intr_flag);
    {
        if (proc->state != PROC_RUNNABLE)
ffffffffc02049a4:	4789                	li	a5,2
ffffffffc02049a6:	02f70163          	beq	a4,a5,ffffffffc02049c8 <wakeup_proc+0x40>
        {
            proc->state = PROC_RUNNABLE;
ffffffffc02049aa:	c01c                	sw	a5,0(s0)
            proc->wait_state = 0;
ffffffffc02049ac:	0e042623          	sw	zero,236(s0)
    if (flag)
ffffffffc02049b0:	e491                	bnez	s1,ffffffffc02049bc <wakeup_proc+0x34>
        {
            warn("wakeup runnable process.\n");
        }
    }
    local_intr_restore(intr_flag);
}
ffffffffc02049b2:	60e2                	ld	ra,24(sp)
ffffffffc02049b4:	6442                	ld	s0,16(sp)
ffffffffc02049b6:	64a2                	ld	s1,8(sp)
ffffffffc02049b8:	6105                	addi	sp,sp,32
ffffffffc02049ba:	8082                	ret
ffffffffc02049bc:	6442                	ld	s0,16(sp)
ffffffffc02049be:	60e2                	ld	ra,24(sp)
ffffffffc02049c0:	64a2                	ld	s1,8(sp)
ffffffffc02049c2:	6105                	addi	sp,sp,32
        intr_enable();
ffffffffc02049c4:	f4ffb06f          	j	ffffffffc0200912 <intr_enable>
            warn("wakeup runnable process.\n");
ffffffffc02049c8:	00002617          	auipc	a2,0x2
ffffffffc02049cc:	f1860613          	addi	a2,a2,-232 # ffffffffc02068e0 <default_pmm_manager+0x300>
ffffffffc02049d0:	45d1                	li	a1,20
ffffffffc02049d2:	00002517          	auipc	a0,0x2
ffffffffc02049d6:	ef650513          	addi	a0,a0,-266 # ffffffffc02068c8 <default_pmm_manager+0x2e8>
ffffffffc02049da:	86dfb0ef          	jal	ra,ffffffffc0200246 <__warn>
ffffffffc02049de:	bfc9                	j	ffffffffc02049b0 <wakeup_proc+0x28>
        intr_disable();
ffffffffc02049e0:	f39fb0ef          	jal	ra,ffffffffc0200918 <intr_disable>
        return 1;
ffffffffc02049e4:	4018                	lw	a4,0(s0)
ffffffffc02049e6:	4485                	li	s1,1
ffffffffc02049e8:	bf75                	j	ffffffffc02049a4 <wakeup_proc+0x1c>
    assert(proc->state != PROC_ZOMBIE);
ffffffffc02049ea:	00002697          	auipc	a3,0x2
ffffffffc02049ee:	ebe68693          	addi	a3,a3,-322 # ffffffffc02068a8 <default_pmm_manager+0x2c8>
ffffffffc02049f2:	00001617          	auipc	a2,0x1
ffffffffc02049f6:	ece60613          	addi	a2,a2,-306 # ffffffffc02058c0 <commands+0x5f8>
ffffffffc02049fa:	45a5                	li	a1,9
ffffffffc02049fc:	00002517          	auipc	a0,0x2
ffffffffc0204a00:	ecc50513          	addi	a0,a0,-308 # ffffffffc02068c8 <default_pmm_manager+0x2e8>
ffffffffc0204a04:	fdafb0ef          	jal	ra,ffffffffc02001de <__panic>

ffffffffc0204a08 <schedule>:

//lab4 2414025
void schedule(void)
{
ffffffffc0204a08:	1141                	addi	sp,sp,-16
ffffffffc0204a0a:	e406                	sd	ra,8(sp)
ffffffffc0204a0c:	e022                	sd	s0,0(sp)
    if (read_csr(sstatus) & SSTATUS_SIE)
ffffffffc0204a0e:	100027f3          	csrr	a5,sstatus
ffffffffc0204a12:	8b89                	andi	a5,a5,2
ffffffffc0204a14:	4401                	li	s0,0
ffffffffc0204a16:	efbd                	bnez	a5,ffffffffc0204a94 <schedule+0x8c>
    list_entry_t *le, *last;
    struct proc_struct *next = NULL;

    local_intr_save(intr_flag);
    {
        current->need_resched = 0;
ffffffffc0204a18:	000a0897          	auipc	a7,0xa0
ffffffffc0204a1c:	0208b883          	ld	a7,32(a7) # ffffffffc02a4a38 <current>
ffffffffc0204a20:	0008bc23          	sd	zero,24(a7)
        // start scanning after current; if current is idleproc, scan the whole list
        last = (current == idleproc) ? &proc_list : &(current->list_link);
ffffffffc0204a24:	000a0517          	auipc	a0,0xa0
ffffffffc0204a28:	01c53503          	ld	a0,28(a0) # ffffffffc02a4a40 <idleproc>
ffffffffc0204a2c:	04a88e63          	beq	a7,a0,ffffffffc0204a88 <schedule+0x80>
ffffffffc0204a30:	0c888693          	addi	a3,a7,200
ffffffffc0204a34:	000a0617          	auipc	a2,0xa0
ffffffffc0204a38:	06460613          	addi	a2,a2,100 # ffffffffc02a4a98 <proc_list>
        le = last;
ffffffffc0204a3c:	87b6                	mv	a5,a3
    struct proc_struct *next = NULL;
ffffffffc0204a3e:	4581                	li	a1,0
        do
        {
            if ((le = list_next(le)) != &proc_list)
            {
                next = le2proc(le, list_link);
                if (next->state == PROC_RUNNABLE)
ffffffffc0204a40:	4809                	li	a6,2
    return listelm->next;
ffffffffc0204a42:	679c                	ld	a5,8(a5)
            if ((le = list_next(le)) != &proc_list)
ffffffffc0204a44:	00c78863          	beq	a5,a2,ffffffffc0204a54 <schedule+0x4c>
                if (next->state == PROC_RUNNABLE)
ffffffffc0204a48:	f387a703          	lw	a4,-200(a5)
                next = le2proc(le, list_link);
ffffffffc0204a4c:	f3878593          	addi	a1,a5,-200
                if (next->state == PROC_RUNNABLE)
ffffffffc0204a50:	03070163          	beq	a4,a6,ffffffffc0204a72 <schedule+0x6a>
                {
                    break;
                }
            }
        } while (le != last);
ffffffffc0204a54:	fef697e3          	bne	a3,a5,ffffffffc0204a42 <schedule+0x3a>

        // no runnable process: fall back to idleproc
        if (next == NULL || next->state != PROC_RUNNABLE)
ffffffffc0204a58:	ed89                	bnez	a1,ffffffffc0204a72 <schedule+0x6a>
        {
            next = idleproc;
        }

        next->runs++;
ffffffffc0204a5a:	451c                	lw	a5,8(a0)
ffffffffc0204a5c:	2785                	addiw	a5,a5,1
ffffffffc0204a5e:	c51c                	sw	a5,8(a0)
        if (next != current)
ffffffffc0204a60:	00a88463          	beq	a7,a0,ffffffffc0204a68 <schedule+0x60>
        {
            proc_run(next);
ffffffffc0204a64:	ff9fe0ef          	jal	ra,ffffffffc0203a5c <proc_run>
    if (flag)
ffffffffc0204a68:	e819                	bnez	s0,ffffffffc0204a7e <schedule+0x76>
        }
    }
    local_intr_restore(intr_flag);
}
ffffffffc0204a6a:	60a2                	ld	ra,8(sp)
ffffffffc0204a6c:	6402                	ld	s0,0(sp)
ffffffffc0204a6e:	0141                	addi	sp,sp,16
ffffffffc0204a70:	8082                	ret
        if (next == NULL || next->state != PROC_RUNNABLE)
ffffffffc0204a72:	4198                	lw	a4,0(a1)
ffffffffc0204a74:	4789                	li	a5,2
ffffffffc0204a76:	fef712e3          	bne	a4,a5,ffffffffc0204a5a <schedule+0x52>
ffffffffc0204a7a:	852e                	mv	a0,a1
ffffffffc0204a7c:	bff9                	j	ffffffffc0204a5a <schedule+0x52>
}
ffffffffc0204a7e:	6402                	ld	s0,0(sp)
ffffffffc0204a80:	60a2                	ld	ra,8(sp)
ffffffffc0204a82:	0141                	addi	sp,sp,16
        intr_enable();
ffffffffc0204a84:	e8ffb06f          	j	ffffffffc0200912 <intr_enable>
        last = (current == idleproc) ? &proc_list : &(current->list_link);
ffffffffc0204a88:	000a0617          	auipc	a2,0xa0
ffffffffc0204a8c:	01060613          	addi	a2,a2,16 # ffffffffc02a4a98 <proc_list>
ffffffffc0204a90:	86b2                	mv	a3,a2
ffffffffc0204a92:	b76d                	j	ffffffffc0204a3c <schedule+0x34>
        intr_disable();
ffffffffc0204a94:	e85fb0ef          	jal	ra,ffffffffc0200918 <intr_disable>
        return 1;
ffffffffc0204a98:	4405                	li	s0,1
ffffffffc0204a9a:	bfbd                	j	ffffffffc0204a18 <schedule+0x10>

ffffffffc0204a9c <sys_getpid>:
{
    return do_execve((const char *)arg[0], arg[1], (unsigned char *)arg[2], arg[3]);
}
static int sys_yield(uint64_t arg[]) { return do_yield(); }
static int sys_kill(uint64_t arg[]) { return do_kill(arg[0]); }
static int sys_getpid(uint64_t arg[]) { return current->pid; }
ffffffffc0204a9c:	000a0797          	auipc	a5,0xa0
ffffffffc0204aa0:	f9c7b783          	ld	a5,-100(a5) # ffffffffc02a4a38 <current>
ffffffffc0204aa4:	43c8                	lw	a0,4(a5)
ffffffffc0204aa6:	8082                	ret

ffffffffc0204aa8 <sys_pgdir>:
static int sys_putc(uint64_t arg[]) { cputchar(arg[0]); return 0; }
static int sys_pgdir(uint64_t arg[]) { print_pgdir(); return 0; }
ffffffffc0204aa8:	1141                	addi	sp,sp,-16
ffffffffc0204aaa:	e406                	sd	ra,8(sp)
ffffffffc0204aac:	e6efd0ef          	jal	ra,ffffffffc020211a <print_pgdir>
ffffffffc0204ab0:	60a2                	ld	ra,8(sp)
ffffffffc0204ab2:	4501                	li	a0,0
ffffffffc0204ab4:	0141                	addi	sp,sp,16
ffffffffc0204ab6:	8082                	ret

ffffffffc0204ab8 <sys_putc>:
static int sys_putc(uint64_t arg[]) { cputchar(arg[0]); return 0; }
ffffffffc0204ab8:	4108                	lw	a0,0(a0)
ffffffffc0204aba:	1141                	addi	sp,sp,-16
ffffffffc0204abc:	e406                	sd	ra,8(sp)
ffffffffc0204abe:	e58fb0ef          	jal	ra,ffffffffc0200116 <cputchar>
ffffffffc0204ac2:	60a2                	ld	ra,8(sp)
ffffffffc0204ac4:	4501                	li	a0,0
ffffffffc0204ac6:	0141                	addi	sp,sp,16
ffffffffc0204ac8:	8082                	ret

ffffffffc0204aca <sys_kill>:
static int sys_kill(uint64_t arg[]) { return do_kill(arg[0]); }
ffffffffc0204aca:	4108                	lw	a0,0(a0)
ffffffffc0204acc:	909ff06f          	j	ffffffffc02043d4 <do_kill>

ffffffffc0204ad0 <sys_yield>:
static int sys_yield(uint64_t arg[]) { return do_yield(); }
ffffffffc0204ad0:	8f5ff06f          	j	ffffffffc02043c4 <do_yield>

ffffffffc0204ad4 <sys_exec>:
    return do_execve((const char *)arg[0], arg[1], (unsigned char *)arg[2], arg[3]);
ffffffffc0204ad4:	6d14                	ld	a3,24(a0)
ffffffffc0204ad6:	6910                	ld	a2,16(a0)
ffffffffc0204ad8:	650c                	ld	a1,8(a0)
ffffffffc0204ada:	6108                	ld	a0,0(a0)
ffffffffc0204adc:	872ff06f          	j	ffffffffc0203b4e <do_execve>

ffffffffc0204ae0 <sys_wait>:
static int sys_wait(uint64_t arg[]) { return do_wait(arg[0], (int *)arg[1]); }
ffffffffc0204ae0:	650c                	ld	a1,8(a0)
ffffffffc0204ae2:	4108                	lw	a0,0(a0)
ffffffffc0204ae4:	aadff06f          	j	ffffffffc0204590 <do_wait>

ffffffffc0204ae8 <sys_fork>:
static int sys_fork(uint64_t arg[]) { return do_fork(0, current->tf->gpr.sp, current->tf); }
ffffffffc0204ae8:	000a0797          	auipc	a5,0xa0
ffffffffc0204aec:	f507b783          	ld	a5,-176(a5) # ffffffffc02a4a38 <current>
ffffffffc0204af0:	73d0                	ld	a2,160(a5)
ffffffffc0204af2:	4501                	li	a0,0
ffffffffc0204af4:	6a0c                	ld	a1,16(a2)
ffffffffc0204af6:	cf8ff06f          	j	ffffffffc0203fee <do_fork>

ffffffffc0204afa <sys_exit>:
static int sys_exit(uint64_t arg[]) { return do_exit(arg[0]); }
ffffffffc0204afa:	4108                	lw	a0,0(a0)
ffffffffc0204afc:	97bff06f          	j	ffffffffc0204476 <do_exit>

ffffffffc0204b00 <syscall>:

void syscall(void)
{
ffffffffc0204b00:	7139                	addi	sp,sp,-64
    // 全部的 32 个寄存器拿到
    struct pushregs *r = &current->tf->gpr;
ffffffffc0204b02:	000a0797          	auipc	a5,0xa0
ffffffffc0204b06:	f367b783          	ld	a5,-202(a5) # ffffffffc02a4a38 <current>
{
ffffffffc0204b0a:	f822                	sd	s0,48(sp)
    struct pushregs *r = &current->tf->gpr;
ffffffffc0204b0c:	73c0                	ld	s0,160(a5)
{
ffffffffc0204b0e:	fc06                	sd	ra,56(sp)
    // 拿到调用号
    uint64_t num = r->a0;
    uint64_t args[] = {r->a1, r->a2, r->a3, r->a4, r->a5};
    r->a0 = (num < NUM_SYSCALLS && syscalls[num]) ? syscalls[num](args) : -E_INVAL;
ffffffffc0204b10:	477d                	li	a4,31
    uint64_t args[] = {r->a1, r->a2, r->a3, r->a4, r->a5};
ffffffffc0204b12:	05843883          	ld	a7,88(s0)
ffffffffc0204b16:	06043803          	ld	a6,96(s0)
ffffffffc0204b1a:	742c                	ld	a1,104(s0)
ffffffffc0204b1c:	7830                	ld	a2,112(s0)
ffffffffc0204b1e:	7c34                	ld	a3,120(s0)
    uint64_t num = r->a0;
ffffffffc0204b20:	683c                	ld	a5,80(s0)
    uint64_t args[] = {r->a1, r->a2, r->a3, r->a4, r->a5};
ffffffffc0204b22:	e446                	sd	a7,8(sp)
ffffffffc0204b24:	e842                	sd	a6,16(sp)
ffffffffc0204b26:	ec2e                	sd	a1,24(sp)
ffffffffc0204b28:	f032                	sd	a2,32(sp)
ffffffffc0204b2a:	f436                	sd	a3,40(sp)
    r->a0 = (num < NUM_SYSCALLS && syscalls[num]) ? syscalls[num](args) : -E_INVAL;
ffffffffc0204b2c:	5575                	li	a0,-3
ffffffffc0204b2e:	00f76c63          	bltu	a4,a5,ffffffffc0204b46 <syscall+0x46>
ffffffffc0204b32:	078e                	slli	a5,a5,0x3
ffffffffc0204b34:	00002717          	auipc	a4,0x2
ffffffffc0204b38:	dcc70713          	addi	a4,a4,-564 # ffffffffc0206900 <syscalls>
ffffffffc0204b3c:	97ba                	add	a5,a5,a4
ffffffffc0204b3e:	639c                	ld	a5,0(a5)
ffffffffc0204b40:	c399                	beqz	a5,ffffffffc0204b46 <syscall+0x46>
ffffffffc0204b42:	0028                	addi	a0,sp,8
ffffffffc0204b44:	9782                	jalr	a5
}
ffffffffc0204b46:	70e2                	ld	ra,56(sp)
    r->a0 = (num < NUM_SYSCALLS && syscalls[num]) ? syscalls[num](args) : -E_INVAL;
ffffffffc0204b48:	e828                	sd	a0,80(s0)
}
ffffffffc0204b4a:	7442                	ld	s0,48(sp)
ffffffffc0204b4c:	6121                	addi	sp,sp,64
ffffffffc0204b4e:	8082                	ret

ffffffffc0204b50 <strlen>:
 * The strlen() function returns the length of string @s.
 * */
size_t
strlen(const char *s) {
    size_t cnt = 0;
    while (*s ++ != '\0') {
ffffffffc0204b50:	00054783          	lbu	a5,0(a0)
strlen(const char *s) {
ffffffffc0204b54:	872a                	mv	a4,a0
    size_t cnt = 0;
ffffffffc0204b56:	4501                	li	a0,0
    while (*s ++ != '\0') {
ffffffffc0204b58:	cb81                	beqz	a5,ffffffffc0204b68 <strlen+0x18>
        cnt ++;
ffffffffc0204b5a:	0505                	addi	a0,a0,1
    while (*s ++ != '\0') {
ffffffffc0204b5c:	00a707b3          	add	a5,a4,a0
ffffffffc0204b60:	0007c783          	lbu	a5,0(a5)
ffffffffc0204b64:	fbfd                	bnez	a5,ffffffffc0204b5a <strlen+0xa>
ffffffffc0204b66:	8082                	ret
    }
    return cnt;
}
ffffffffc0204b68:	8082                	ret

ffffffffc0204b6a <strnlen>:
 * The return value is strlen(s), if that is less than @len, or
 * @len if there is no '\0' character among the first @len characters
 * pointed by @s.
 * */
size_t
strnlen(const char *s, size_t len) {
ffffffffc0204b6a:	872a                	mv	a4,a0
    size_t cnt = 0;
ffffffffc0204b6c:	4501                	li	a0,0
    while (cnt < len && *s ++ != '\0') {
ffffffffc0204b6e:	e589                	bnez	a1,ffffffffc0204b78 <strnlen+0xe>
ffffffffc0204b70:	a811                	j	ffffffffc0204b84 <strnlen+0x1a>
        cnt ++;
ffffffffc0204b72:	0505                	addi	a0,a0,1
    while (cnt < len && *s ++ != '\0') {
ffffffffc0204b74:	00a58763          	beq	a1,a0,ffffffffc0204b82 <strnlen+0x18>
ffffffffc0204b78:	00a707b3          	add	a5,a4,a0
ffffffffc0204b7c:	0007c783          	lbu	a5,0(a5)
ffffffffc0204b80:	fbed                	bnez	a5,ffffffffc0204b72 <strnlen+0x8>
    }
    return cnt;
}
ffffffffc0204b82:	8082                	ret
ffffffffc0204b84:	8082                	ret

ffffffffc0204b86 <strcpy>:
char *
strcpy(char *dst, const char *src) {
#ifdef __HAVE_ARCH_STRCPY
    return __strcpy(dst, src);
#else
    char *p = dst;
ffffffffc0204b86:	87aa                	mv	a5,a0
    while ((*p ++ = *src ++) != '\0')
ffffffffc0204b88:	0005c703          	lbu	a4,0(a1)
ffffffffc0204b8c:	0785                	addi	a5,a5,1
ffffffffc0204b8e:	0585                	addi	a1,a1,1
ffffffffc0204b90:	fee78fa3          	sb	a4,-1(a5)
ffffffffc0204b94:	fb75                	bnez	a4,ffffffffc0204b88 <strcpy+0x2>
        /* nothing */;
    return dst;
#endif /* __HAVE_ARCH_STRCPY */
}
ffffffffc0204b96:	8082                	ret

ffffffffc0204b98 <strcmp>:
int
strcmp(const char *s1, const char *s2) {
#ifdef __HAVE_ARCH_STRCMP
    return __strcmp(s1, s2);
#else
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc0204b98:	00054783          	lbu	a5,0(a0)
ffffffffc0204b9c:	0005c703          	lbu	a4,0(a1)
ffffffffc0204ba0:	cb89                	beqz	a5,ffffffffc0204bb2 <strcmp+0x1a>
        s1 ++, s2 ++;
ffffffffc0204ba2:	0505                	addi	a0,a0,1
ffffffffc0204ba4:	0585                	addi	a1,a1,1
    while (*s1 != '\0' && *s1 == *s2) {
ffffffffc0204ba6:	fee789e3          	beq	a5,a4,ffffffffc0204b98 <strcmp>
ffffffffc0204baa:	0007851b          	sext.w	a0,a5
    }
    return (int)((unsigned char)*s1 - (unsigned char)*s2);
#endif /* __HAVE_ARCH_STRCMP */
}
ffffffffc0204bae:	9d19                	subw	a0,a0,a4
ffffffffc0204bb0:	8082                	ret
ffffffffc0204bb2:	4501                	li	a0,0
ffffffffc0204bb4:	bfed                	j	ffffffffc0204bae <strcmp+0x16>

ffffffffc0204bb6 <strncmp>:
 * the characters differ, until a terminating null-character is reached, or
 * until @n characters match in both strings, whichever happens first.
 * */
int
strncmp(const char *s1, const char *s2, size_t n) {
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc0204bb6:	c20d                	beqz	a2,ffffffffc0204bd8 <strncmp+0x22>
ffffffffc0204bb8:	962e                	add	a2,a2,a1
ffffffffc0204bba:	a031                	j	ffffffffc0204bc6 <strncmp+0x10>
        n --, s1 ++, s2 ++;
ffffffffc0204bbc:	0505                	addi	a0,a0,1
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc0204bbe:	00e79a63          	bne	a5,a4,ffffffffc0204bd2 <strncmp+0x1c>
ffffffffc0204bc2:	00b60b63          	beq	a2,a1,ffffffffc0204bd8 <strncmp+0x22>
ffffffffc0204bc6:	00054783          	lbu	a5,0(a0)
        n --, s1 ++, s2 ++;
ffffffffc0204bca:	0585                	addi	a1,a1,1
ffffffffc0204bcc:	fff5c703          	lbu	a4,-1(a1)
    while (n > 0 && *s1 != '\0' && *s1 == *s2) {
ffffffffc0204bd0:	f7f5                	bnez	a5,ffffffffc0204bbc <strncmp+0x6>
    }
    return (n == 0) ? 0 : (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0204bd2:	40e7853b          	subw	a0,a5,a4
}
ffffffffc0204bd6:	8082                	ret
    return (n == 0) ? 0 : (int)((unsigned char)*s1 - (unsigned char)*s2);
ffffffffc0204bd8:	4501                	li	a0,0
ffffffffc0204bda:	8082                	ret

ffffffffc0204bdc <strchr>:
 * The strchr() function returns a pointer to the first occurrence of
 * character in @s. If the value is not found, the function returns 'NULL'.
 * */
char *
strchr(const char *s, char c) {
    while (*s != '\0') {
ffffffffc0204bdc:	00054783          	lbu	a5,0(a0)
ffffffffc0204be0:	c799                	beqz	a5,ffffffffc0204bee <strchr+0x12>
        if (*s == c) {
ffffffffc0204be2:	00f58763          	beq	a1,a5,ffffffffc0204bf0 <strchr+0x14>
    while (*s != '\0') {
ffffffffc0204be6:	00154783          	lbu	a5,1(a0)
            return (char *)s;
        }
        s ++;
ffffffffc0204bea:	0505                	addi	a0,a0,1
    while (*s != '\0') {
ffffffffc0204bec:	fbfd                	bnez	a5,ffffffffc0204be2 <strchr+0x6>
    }
    return NULL;
ffffffffc0204bee:	4501                	li	a0,0
}
ffffffffc0204bf0:	8082                	ret

ffffffffc0204bf2 <memset>:
memset(void *s, char c, size_t n) {
#ifdef __HAVE_ARCH_MEMSET
    return __memset(s, c, n);
#else
    char *p = s;
    while (n -- > 0) {
ffffffffc0204bf2:	ca01                	beqz	a2,ffffffffc0204c02 <memset+0x10>
ffffffffc0204bf4:	962a                	add	a2,a2,a0
    char *p = s;
ffffffffc0204bf6:	87aa                	mv	a5,a0
        *p ++ = c;
ffffffffc0204bf8:	0785                	addi	a5,a5,1
ffffffffc0204bfa:	feb78fa3          	sb	a1,-1(a5)
    while (n -- > 0) {
ffffffffc0204bfe:	fec79de3          	bne	a5,a2,ffffffffc0204bf8 <memset+0x6>
    }
    return s;
#endif /* __HAVE_ARCH_MEMSET */
}
ffffffffc0204c02:	8082                	ret

ffffffffc0204c04 <memcpy>:
#ifdef __HAVE_ARCH_MEMCPY
    return __memcpy(dst, src, n);
#else
    const char *s = src;
    char *d = dst;
    while (n -- > 0) {
ffffffffc0204c04:	ca19                	beqz	a2,ffffffffc0204c1a <memcpy+0x16>
ffffffffc0204c06:	962e                	add	a2,a2,a1
    char *d = dst;
ffffffffc0204c08:	87aa                	mv	a5,a0
        *d ++ = *s ++;
ffffffffc0204c0a:	0005c703          	lbu	a4,0(a1)
ffffffffc0204c0e:	0585                	addi	a1,a1,1
ffffffffc0204c10:	0785                	addi	a5,a5,1
ffffffffc0204c12:	fee78fa3          	sb	a4,-1(a5)
    while (n -- > 0) {
ffffffffc0204c16:	fec59ae3          	bne	a1,a2,ffffffffc0204c0a <memcpy+0x6>
    }
    return dst;
#endif /* __HAVE_ARCH_MEMCPY */
}
ffffffffc0204c1a:	8082                	ret

ffffffffc0204c1c <printnum>:
 * */
static void
printnum(void (*putch)(int, void*), void *putdat,
        unsigned long long num, unsigned base, int width, int padc) {
    unsigned long long result = num;
    unsigned mod = do_div(result, base);
ffffffffc0204c1c:	02069813          	slli	a6,a3,0x20
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0204c20:	7179                	addi	sp,sp,-48
    unsigned mod = do_div(result, base);
ffffffffc0204c22:	02085813          	srli	a6,a6,0x20
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0204c26:	e052                	sd	s4,0(sp)
    unsigned mod = do_div(result, base);
ffffffffc0204c28:	03067a33          	remu	s4,a2,a6
        unsigned long long num, unsigned base, int width, int padc) {
ffffffffc0204c2c:	f022                	sd	s0,32(sp)
ffffffffc0204c2e:	ec26                	sd	s1,24(sp)
ffffffffc0204c30:	e84a                	sd	s2,16(sp)
ffffffffc0204c32:	f406                	sd	ra,40(sp)
ffffffffc0204c34:	e44e                	sd	s3,8(sp)
ffffffffc0204c36:	84aa                	mv	s1,a0
ffffffffc0204c38:	892e                	mv	s2,a1
ffffffffc0204c3a:	fff7041b          	addiw	s0,a4,-1
    unsigned mod = do_div(result, base);
ffffffffc0204c3e:	2a01                	sext.w	s4,s4

    // first recursively print all preceding (more significant) digits
    if (num >= base) {
ffffffffc0204c40:	03067e63          	bgeu	a2,a6,ffffffffc0204c7c <printnum+0x60>
ffffffffc0204c44:	89be                	mv	s3,a5
        printnum(putch, putdat, result, base, width - 1, padc);
    } else {
        // print any needed pad characters before first digit
        while (-- width > 0)
ffffffffc0204c46:	00805763          	blez	s0,ffffffffc0204c54 <printnum+0x38>
ffffffffc0204c4a:	347d                	addiw	s0,s0,-1
            putch(padc, putdat);
ffffffffc0204c4c:	85ca                	mv	a1,s2
ffffffffc0204c4e:	854e                	mv	a0,s3
ffffffffc0204c50:	9482                	jalr	s1
        while (-- width > 0)
ffffffffc0204c52:	fc65                	bnez	s0,ffffffffc0204c4a <printnum+0x2e>
    }
    // then print this (the least significant) digit
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0204c54:	1a02                	slli	s4,s4,0x20
ffffffffc0204c56:	020a5a13          	srli	s4,s4,0x20
ffffffffc0204c5a:	00002797          	auipc	a5,0x2
ffffffffc0204c5e:	da678793          	addi	a5,a5,-602 # ffffffffc0206a00 <syscalls+0x100>
    // Crashes if num >= base. No idea what going on here
    // Here is a quick fix
    // update: Stack grows downward and destory the SBI
    // sbi_console_putchar("0123456789abcdef"[mod]);
    // (*(int *)putdat)++;
}
ffffffffc0204c62:	7402                	ld	s0,32(sp)
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0204c64:	9a3e                	add	s4,s4,a5
ffffffffc0204c66:	000a4503          	lbu	a0,0(s4)
}
ffffffffc0204c6a:	70a2                	ld	ra,40(sp)
ffffffffc0204c6c:	69a2                	ld	s3,8(sp)
ffffffffc0204c6e:	6a02                	ld	s4,0(sp)
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0204c70:	85ca                	mv	a1,s2
ffffffffc0204c72:	8326                	mv	t1,s1
}
ffffffffc0204c74:	6942                	ld	s2,16(sp)
ffffffffc0204c76:	64e2                	ld	s1,24(sp)
ffffffffc0204c78:	6145                	addi	sp,sp,48
    putch("0123456789abcdef"[mod], putdat);
ffffffffc0204c7a:	8302                	jr	t1
        printnum(putch, putdat, result, base, width - 1, padc);
ffffffffc0204c7c:	03065633          	divu	a2,a2,a6
ffffffffc0204c80:	8722                	mv	a4,s0
ffffffffc0204c82:	f9bff0ef          	jal	ra,ffffffffc0204c1c <printnum>
ffffffffc0204c86:	b7f9                	j	ffffffffc0204c54 <printnum+0x38>

ffffffffc0204c88 <vprintfmt>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want printfmt() instead.
 * */
void
vprintfmt(void (*putch)(int, void*), void *putdat, const char *fmt, va_list ap) {
ffffffffc0204c88:	7119                	addi	sp,sp,-128
ffffffffc0204c8a:	f4a6                	sd	s1,104(sp)
ffffffffc0204c8c:	f0ca                	sd	s2,96(sp)
ffffffffc0204c8e:	ecce                	sd	s3,88(sp)
ffffffffc0204c90:	e8d2                	sd	s4,80(sp)
ffffffffc0204c92:	e4d6                	sd	s5,72(sp)
ffffffffc0204c94:	e0da                	sd	s6,64(sp)
ffffffffc0204c96:	fc5e                	sd	s7,56(sp)
ffffffffc0204c98:	f06a                	sd	s10,32(sp)
ffffffffc0204c9a:	fc86                	sd	ra,120(sp)
ffffffffc0204c9c:	f8a2                	sd	s0,112(sp)
ffffffffc0204c9e:	f862                	sd	s8,48(sp)
ffffffffc0204ca0:	f466                	sd	s9,40(sp)
ffffffffc0204ca2:	ec6e                	sd	s11,24(sp)
ffffffffc0204ca4:	892a                	mv	s2,a0
ffffffffc0204ca6:	84ae                	mv	s1,a1
ffffffffc0204ca8:	8d32                	mv	s10,a2
ffffffffc0204caa:	8a36                	mv	s4,a3
    register int ch, err;
    unsigned long long num;
    int base, width, precision, lflag, altflag;

    while (1) {
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0204cac:	02500993          	li	s3,37
            putch(ch, putdat);
        }

        // Process a %-escape sequence
        char padc = ' ';
        width = precision = -1;
ffffffffc0204cb0:	5b7d                	li	s6,-1
ffffffffc0204cb2:	00002a97          	auipc	s5,0x2
ffffffffc0204cb6:	d7aa8a93          	addi	s5,s5,-646 # ffffffffc0206a2c <syscalls+0x12c>
        case 'e':
            err = va_arg(ap, int);
            if (err < 0) {
                err = -err;
            }
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0204cba:	00002b97          	auipc	s7,0x2
ffffffffc0204cbe:	f8eb8b93          	addi	s7,s7,-114 # ffffffffc0206c48 <error_string>
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0204cc2:	000d4503          	lbu	a0,0(s10)
ffffffffc0204cc6:	001d0413          	addi	s0,s10,1
ffffffffc0204cca:	01350a63          	beq	a0,s3,ffffffffc0204cde <vprintfmt+0x56>
            if (ch == '\0') {
ffffffffc0204cce:	c121                	beqz	a0,ffffffffc0204d0e <vprintfmt+0x86>
            putch(ch, putdat);
ffffffffc0204cd0:	85a6                	mv	a1,s1
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0204cd2:	0405                	addi	s0,s0,1
            putch(ch, putdat);
ffffffffc0204cd4:	9902                	jalr	s2
        while ((ch = *(unsigned char *)fmt ++) != '%') {
ffffffffc0204cd6:	fff44503          	lbu	a0,-1(s0)
ffffffffc0204cda:	ff351ae3          	bne	a0,s3,ffffffffc0204cce <vprintfmt+0x46>
ffffffffc0204cde:	00044603          	lbu	a2,0(s0)
        char padc = ' ';
ffffffffc0204ce2:	02000793          	li	a5,32
        lflag = altflag = 0;
ffffffffc0204ce6:	4c81                	li	s9,0
ffffffffc0204ce8:	4881                	li	a7,0
        width = precision = -1;
ffffffffc0204cea:	5c7d                	li	s8,-1
ffffffffc0204cec:	5dfd                	li	s11,-1
ffffffffc0204cee:	05500513          	li	a0,85
                if (ch < '0' || ch > '9') {
ffffffffc0204cf2:	4825                	li	a6,9
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0204cf4:	fdd6059b          	addiw	a1,a2,-35
ffffffffc0204cf8:	0ff5f593          	andi	a1,a1,255
ffffffffc0204cfc:	00140d13          	addi	s10,s0,1
ffffffffc0204d00:	04b56263          	bltu	a0,a1,ffffffffc0204d44 <vprintfmt+0xbc>
ffffffffc0204d04:	058a                	slli	a1,a1,0x2
ffffffffc0204d06:	95d6                	add	a1,a1,s5
ffffffffc0204d08:	4194                	lw	a3,0(a1)
ffffffffc0204d0a:	96d6                	add	a3,a3,s5
ffffffffc0204d0c:	8682                	jr	a3
            for (fmt --; fmt[-1] != '%'; fmt --)
                /* do nothing */;
            break;
        }
    }
}
ffffffffc0204d0e:	70e6                	ld	ra,120(sp)
ffffffffc0204d10:	7446                	ld	s0,112(sp)
ffffffffc0204d12:	74a6                	ld	s1,104(sp)
ffffffffc0204d14:	7906                	ld	s2,96(sp)
ffffffffc0204d16:	69e6                	ld	s3,88(sp)
ffffffffc0204d18:	6a46                	ld	s4,80(sp)
ffffffffc0204d1a:	6aa6                	ld	s5,72(sp)
ffffffffc0204d1c:	6b06                	ld	s6,64(sp)
ffffffffc0204d1e:	7be2                	ld	s7,56(sp)
ffffffffc0204d20:	7c42                	ld	s8,48(sp)
ffffffffc0204d22:	7ca2                	ld	s9,40(sp)
ffffffffc0204d24:	7d02                	ld	s10,32(sp)
ffffffffc0204d26:	6de2                	ld	s11,24(sp)
ffffffffc0204d28:	6109                	addi	sp,sp,128
ffffffffc0204d2a:	8082                	ret
            padc = '0';
ffffffffc0204d2c:	87b2                	mv	a5,a2
            goto reswitch;
ffffffffc0204d2e:	00144603          	lbu	a2,1(s0)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0204d32:	846a                	mv	s0,s10
ffffffffc0204d34:	00140d13          	addi	s10,s0,1
ffffffffc0204d38:	fdd6059b          	addiw	a1,a2,-35
ffffffffc0204d3c:	0ff5f593          	andi	a1,a1,255
ffffffffc0204d40:	fcb572e3          	bgeu	a0,a1,ffffffffc0204d04 <vprintfmt+0x7c>
            putch('%', putdat);
ffffffffc0204d44:	85a6                	mv	a1,s1
ffffffffc0204d46:	02500513          	li	a0,37
ffffffffc0204d4a:	9902                	jalr	s2
            for (fmt --; fmt[-1] != '%'; fmt --)
ffffffffc0204d4c:	fff44783          	lbu	a5,-1(s0)
ffffffffc0204d50:	8d22                	mv	s10,s0
ffffffffc0204d52:	f73788e3          	beq	a5,s3,ffffffffc0204cc2 <vprintfmt+0x3a>
ffffffffc0204d56:	ffed4783          	lbu	a5,-2(s10)
ffffffffc0204d5a:	1d7d                	addi	s10,s10,-1
ffffffffc0204d5c:	ff379de3          	bne	a5,s3,ffffffffc0204d56 <vprintfmt+0xce>
ffffffffc0204d60:	b78d                	j	ffffffffc0204cc2 <vprintfmt+0x3a>
                precision = precision * 10 + ch - '0';
ffffffffc0204d62:	fd060c1b          	addiw	s8,a2,-48
                ch = *fmt;
ffffffffc0204d66:	00144603          	lbu	a2,1(s0)
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0204d6a:	846a                	mv	s0,s10
                if (ch < '0' || ch > '9') {
ffffffffc0204d6c:	fd06069b          	addiw	a3,a2,-48
                ch = *fmt;
ffffffffc0204d70:	0006059b          	sext.w	a1,a2
                if (ch < '0' || ch > '9') {
ffffffffc0204d74:	02d86463          	bltu	a6,a3,ffffffffc0204d9c <vprintfmt+0x114>
                ch = *fmt;
ffffffffc0204d78:	00144603          	lbu	a2,1(s0)
                precision = precision * 10 + ch - '0';
ffffffffc0204d7c:	002c169b          	slliw	a3,s8,0x2
ffffffffc0204d80:	0186873b          	addw	a4,a3,s8
ffffffffc0204d84:	0017171b          	slliw	a4,a4,0x1
ffffffffc0204d88:	9f2d                	addw	a4,a4,a1
                if (ch < '0' || ch > '9') {
ffffffffc0204d8a:	fd06069b          	addiw	a3,a2,-48
            for (precision = 0; ; ++ fmt) {
ffffffffc0204d8e:	0405                	addi	s0,s0,1
                precision = precision * 10 + ch - '0';
ffffffffc0204d90:	fd070c1b          	addiw	s8,a4,-48
                ch = *fmt;
ffffffffc0204d94:	0006059b          	sext.w	a1,a2
                if (ch < '0' || ch > '9') {
ffffffffc0204d98:	fed870e3          	bgeu	a6,a3,ffffffffc0204d78 <vprintfmt+0xf0>
            if (width < 0)
ffffffffc0204d9c:	f40ddce3          	bgez	s11,ffffffffc0204cf4 <vprintfmt+0x6c>
                width = precision, precision = -1;
ffffffffc0204da0:	8de2                	mv	s11,s8
ffffffffc0204da2:	5c7d                	li	s8,-1
ffffffffc0204da4:	bf81                	j	ffffffffc0204cf4 <vprintfmt+0x6c>
            if (width < 0)
ffffffffc0204da6:	fffdc693          	not	a3,s11
ffffffffc0204daa:	96fd                	srai	a3,a3,0x3f
ffffffffc0204dac:	00ddfdb3          	and	s11,s11,a3
ffffffffc0204db0:	00144603          	lbu	a2,1(s0)
ffffffffc0204db4:	2d81                	sext.w	s11,s11
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0204db6:	846a                	mv	s0,s10
            goto reswitch;
ffffffffc0204db8:	bf35                	j	ffffffffc0204cf4 <vprintfmt+0x6c>
            precision = va_arg(ap, int);
ffffffffc0204dba:	000a2c03          	lw	s8,0(s4)
            goto process_precision;
ffffffffc0204dbe:	00144603          	lbu	a2,1(s0)
            precision = va_arg(ap, int);
ffffffffc0204dc2:	0a21                	addi	s4,s4,8
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0204dc4:	846a                	mv	s0,s10
            goto process_precision;
ffffffffc0204dc6:	bfd9                	j	ffffffffc0204d9c <vprintfmt+0x114>
    if (lflag >= 2) {
ffffffffc0204dc8:	4705                	li	a4,1
ffffffffc0204dca:	008a0593          	addi	a1,s4,8
ffffffffc0204dce:	01174463          	blt	a4,a7,ffffffffc0204dd6 <vprintfmt+0x14e>
    else if (lflag) {
ffffffffc0204dd2:	1a088e63          	beqz	a7,ffffffffc0204f8e <vprintfmt+0x306>
        return va_arg(*ap, unsigned long);
ffffffffc0204dd6:	000a3603          	ld	a2,0(s4)
ffffffffc0204dda:	46c1                	li	a3,16
ffffffffc0204ddc:	8a2e                	mv	s4,a1
            printnum(putch, putdat, num, base, width, padc);
ffffffffc0204dde:	2781                	sext.w	a5,a5
ffffffffc0204de0:	876e                	mv	a4,s11
ffffffffc0204de2:	85a6                	mv	a1,s1
ffffffffc0204de4:	854a                	mv	a0,s2
ffffffffc0204de6:	e37ff0ef          	jal	ra,ffffffffc0204c1c <printnum>
            break;
ffffffffc0204dea:	bde1                	j	ffffffffc0204cc2 <vprintfmt+0x3a>
            putch(va_arg(ap, int), putdat);
ffffffffc0204dec:	000a2503          	lw	a0,0(s4)
ffffffffc0204df0:	85a6                	mv	a1,s1
ffffffffc0204df2:	0a21                	addi	s4,s4,8
ffffffffc0204df4:	9902                	jalr	s2
            break;
ffffffffc0204df6:	b5f1                	j	ffffffffc0204cc2 <vprintfmt+0x3a>
    if (lflag >= 2) {
ffffffffc0204df8:	4705                	li	a4,1
ffffffffc0204dfa:	008a0593          	addi	a1,s4,8
ffffffffc0204dfe:	01174463          	blt	a4,a7,ffffffffc0204e06 <vprintfmt+0x17e>
    else if (lflag) {
ffffffffc0204e02:	18088163          	beqz	a7,ffffffffc0204f84 <vprintfmt+0x2fc>
        return va_arg(*ap, unsigned long);
ffffffffc0204e06:	000a3603          	ld	a2,0(s4)
ffffffffc0204e0a:	46a9                	li	a3,10
ffffffffc0204e0c:	8a2e                	mv	s4,a1
ffffffffc0204e0e:	bfc1                	j	ffffffffc0204dde <vprintfmt+0x156>
            goto reswitch;
ffffffffc0204e10:	00144603          	lbu	a2,1(s0)
            altflag = 1;
ffffffffc0204e14:	4c85                	li	s9,1
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0204e16:	846a                	mv	s0,s10
            goto reswitch;
ffffffffc0204e18:	bdf1                	j	ffffffffc0204cf4 <vprintfmt+0x6c>
            putch(ch, putdat);
ffffffffc0204e1a:	85a6                	mv	a1,s1
ffffffffc0204e1c:	02500513          	li	a0,37
ffffffffc0204e20:	9902                	jalr	s2
            break;
ffffffffc0204e22:	b545                	j	ffffffffc0204cc2 <vprintfmt+0x3a>
            lflag ++;
ffffffffc0204e24:	00144603          	lbu	a2,1(s0)
ffffffffc0204e28:	2885                	addiw	a7,a7,1
        switch (ch = *(unsigned char *)fmt ++) {
ffffffffc0204e2a:	846a                	mv	s0,s10
            goto reswitch;
ffffffffc0204e2c:	b5e1                	j	ffffffffc0204cf4 <vprintfmt+0x6c>
    if (lflag >= 2) {
ffffffffc0204e2e:	4705                	li	a4,1
ffffffffc0204e30:	008a0593          	addi	a1,s4,8
ffffffffc0204e34:	01174463          	blt	a4,a7,ffffffffc0204e3c <vprintfmt+0x1b4>
    else if (lflag) {
ffffffffc0204e38:	14088163          	beqz	a7,ffffffffc0204f7a <vprintfmt+0x2f2>
        return va_arg(*ap, unsigned long);
ffffffffc0204e3c:	000a3603          	ld	a2,0(s4)
ffffffffc0204e40:	46a1                	li	a3,8
ffffffffc0204e42:	8a2e                	mv	s4,a1
ffffffffc0204e44:	bf69                	j	ffffffffc0204dde <vprintfmt+0x156>
            putch('0', putdat);
ffffffffc0204e46:	03000513          	li	a0,48
ffffffffc0204e4a:	85a6                	mv	a1,s1
ffffffffc0204e4c:	e03e                	sd	a5,0(sp)
ffffffffc0204e4e:	9902                	jalr	s2
            putch('x', putdat);
ffffffffc0204e50:	85a6                	mv	a1,s1
ffffffffc0204e52:	07800513          	li	a0,120
ffffffffc0204e56:	9902                	jalr	s2
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
ffffffffc0204e58:	0a21                	addi	s4,s4,8
            goto number;
ffffffffc0204e5a:	6782                	ld	a5,0(sp)
ffffffffc0204e5c:	46c1                	li	a3,16
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
ffffffffc0204e5e:	ff8a3603          	ld	a2,-8(s4)
            goto number;
ffffffffc0204e62:	bfb5                	j	ffffffffc0204dde <vprintfmt+0x156>
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc0204e64:	000a3403          	ld	s0,0(s4)
ffffffffc0204e68:	008a0713          	addi	a4,s4,8
ffffffffc0204e6c:	e03a                	sd	a4,0(sp)
ffffffffc0204e6e:	14040263          	beqz	s0,ffffffffc0204fb2 <vprintfmt+0x32a>
            if (width > 0 && padc != '-') {
ffffffffc0204e72:	0fb05763          	blez	s11,ffffffffc0204f60 <vprintfmt+0x2d8>
ffffffffc0204e76:	02d00693          	li	a3,45
ffffffffc0204e7a:	0cd79163          	bne	a5,a3,ffffffffc0204f3c <vprintfmt+0x2b4>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0204e7e:	00044783          	lbu	a5,0(s0)
ffffffffc0204e82:	0007851b          	sext.w	a0,a5
ffffffffc0204e86:	cf85                	beqz	a5,ffffffffc0204ebe <vprintfmt+0x236>
ffffffffc0204e88:	00140a13          	addi	s4,s0,1
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0204e8c:	05e00413          	li	s0,94
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0204e90:	000c4563          	bltz	s8,ffffffffc0204e9a <vprintfmt+0x212>
ffffffffc0204e94:	3c7d                	addiw	s8,s8,-1
ffffffffc0204e96:	036c0263          	beq	s8,s6,ffffffffc0204eba <vprintfmt+0x232>
                    putch('?', putdat);
ffffffffc0204e9a:	85a6                	mv	a1,s1
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0204e9c:	0e0c8e63          	beqz	s9,ffffffffc0204f98 <vprintfmt+0x310>
ffffffffc0204ea0:	3781                	addiw	a5,a5,-32
ffffffffc0204ea2:	0ef47b63          	bgeu	s0,a5,ffffffffc0204f98 <vprintfmt+0x310>
                    putch('?', putdat);
ffffffffc0204ea6:	03f00513          	li	a0,63
ffffffffc0204eaa:	9902                	jalr	s2
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0204eac:	000a4783          	lbu	a5,0(s4)
ffffffffc0204eb0:	3dfd                	addiw	s11,s11,-1
ffffffffc0204eb2:	0a05                	addi	s4,s4,1
ffffffffc0204eb4:	0007851b          	sext.w	a0,a5
ffffffffc0204eb8:	ffe1                	bnez	a5,ffffffffc0204e90 <vprintfmt+0x208>
            for (; width > 0; width --) {
ffffffffc0204eba:	01b05963          	blez	s11,ffffffffc0204ecc <vprintfmt+0x244>
ffffffffc0204ebe:	3dfd                	addiw	s11,s11,-1
                putch(' ', putdat);
ffffffffc0204ec0:	85a6                	mv	a1,s1
ffffffffc0204ec2:	02000513          	li	a0,32
ffffffffc0204ec6:	9902                	jalr	s2
            for (; width > 0; width --) {
ffffffffc0204ec8:	fe0d9be3          	bnez	s11,ffffffffc0204ebe <vprintfmt+0x236>
            if ((p = va_arg(ap, char *)) == NULL) {
ffffffffc0204ecc:	6a02                	ld	s4,0(sp)
ffffffffc0204ece:	bbd5                	j	ffffffffc0204cc2 <vprintfmt+0x3a>
    if (lflag >= 2) {
ffffffffc0204ed0:	4705                	li	a4,1
ffffffffc0204ed2:	008a0c93          	addi	s9,s4,8
ffffffffc0204ed6:	01174463          	blt	a4,a7,ffffffffc0204ede <vprintfmt+0x256>
    else if (lflag) {
ffffffffc0204eda:	08088d63          	beqz	a7,ffffffffc0204f74 <vprintfmt+0x2ec>
        return va_arg(*ap, long);
ffffffffc0204ede:	000a3403          	ld	s0,0(s4)
            if ((long long)num < 0) {
ffffffffc0204ee2:	0a044d63          	bltz	s0,ffffffffc0204f9c <vprintfmt+0x314>
            num = getint(&ap, lflag);
ffffffffc0204ee6:	8622                	mv	a2,s0
ffffffffc0204ee8:	8a66                	mv	s4,s9
ffffffffc0204eea:	46a9                	li	a3,10
ffffffffc0204eec:	bdcd                	j	ffffffffc0204dde <vprintfmt+0x156>
            err = va_arg(ap, int);
ffffffffc0204eee:	000a2783          	lw	a5,0(s4)
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0204ef2:	4761                	li	a4,24
            err = va_arg(ap, int);
ffffffffc0204ef4:	0a21                	addi	s4,s4,8
            if (err < 0) {
ffffffffc0204ef6:	41f7d69b          	sraiw	a3,a5,0x1f
ffffffffc0204efa:	8fb5                	xor	a5,a5,a3
ffffffffc0204efc:	40d786bb          	subw	a3,a5,a3
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
ffffffffc0204f00:	02d74163          	blt	a4,a3,ffffffffc0204f22 <vprintfmt+0x29a>
ffffffffc0204f04:	00369793          	slli	a5,a3,0x3
ffffffffc0204f08:	97de                	add	a5,a5,s7
ffffffffc0204f0a:	639c                	ld	a5,0(a5)
ffffffffc0204f0c:	cb99                	beqz	a5,ffffffffc0204f22 <vprintfmt+0x29a>
                printfmt(putch, putdat, "%s", p);
ffffffffc0204f0e:	86be                	mv	a3,a5
ffffffffc0204f10:	00000617          	auipc	a2,0x0
ffffffffc0204f14:	13860613          	addi	a2,a2,312 # ffffffffc0205048 <etext+0x28>
ffffffffc0204f18:	85a6                	mv	a1,s1
ffffffffc0204f1a:	854a                	mv	a0,s2
ffffffffc0204f1c:	0ce000ef          	jal	ra,ffffffffc0204fea <printfmt>
ffffffffc0204f20:	b34d                	j	ffffffffc0204cc2 <vprintfmt+0x3a>
                printfmt(putch, putdat, "error %d", err);
ffffffffc0204f22:	00002617          	auipc	a2,0x2
ffffffffc0204f26:	afe60613          	addi	a2,a2,-1282 # ffffffffc0206a20 <syscalls+0x120>
ffffffffc0204f2a:	85a6                	mv	a1,s1
ffffffffc0204f2c:	854a                	mv	a0,s2
ffffffffc0204f2e:	0bc000ef          	jal	ra,ffffffffc0204fea <printfmt>
ffffffffc0204f32:	bb41                	j	ffffffffc0204cc2 <vprintfmt+0x3a>
                p = "(null)";
ffffffffc0204f34:	00002417          	auipc	s0,0x2
ffffffffc0204f38:	ae440413          	addi	s0,s0,-1308 # ffffffffc0206a18 <syscalls+0x118>
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0204f3c:	85e2                	mv	a1,s8
ffffffffc0204f3e:	8522                	mv	a0,s0
ffffffffc0204f40:	e43e                	sd	a5,8(sp)
ffffffffc0204f42:	c29ff0ef          	jal	ra,ffffffffc0204b6a <strnlen>
ffffffffc0204f46:	40ad8dbb          	subw	s11,s11,a0
ffffffffc0204f4a:	01b05b63          	blez	s11,ffffffffc0204f60 <vprintfmt+0x2d8>
ffffffffc0204f4e:	67a2                	ld	a5,8(sp)
ffffffffc0204f50:	00078a1b          	sext.w	s4,a5
ffffffffc0204f54:	3dfd                	addiw	s11,s11,-1
                    putch(padc, putdat);
ffffffffc0204f56:	85a6                	mv	a1,s1
ffffffffc0204f58:	8552                	mv	a0,s4
ffffffffc0204f5a:	9902                	jalr	s2
                for (width -= strnlen(p, precision); width > 0; width --) {
ffffffffc0204f5c:	fe0d9ce3          	bnez	s11,ffffffffc0204f54 <vprintfmt+0x2cc>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0204f60:	00044783          	lbu	a5,0(s0)
ffffffffc0204f64:	00140a13          	addi	s4,s0,1
ffffffffc0204f68:	0007851b          	sext.w	a0,a5
ffffffffc0204f6c:	d3a5                	beqz	a5,ffffffffc0204ecc <vprintfmt+0x244>
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0204f6e:	05e00413          	li	s0,94
ffffffffc0204f72:	bf39                	j	ffffffffc0204e90 <vprintfmt+0x208>
        return va_arg(*ap, int);
ffffffffc0204f74:	000a2403          	lw	s0,0(s4)
ffffffffc0204f78:	b7ad                	j	ffffffffc0204ee2 <vprintfmt+0x25a>
        return va_arg(*ap, unsigned int);
ffffffffc0204f7a:	000a6603          	lwu	a2,0(s4)
ffffffffc0204f7e:	46a1                	li	a3,8
ffffffffc0204f80:	8a2e                	mv	s4,a1
ffffffffc0204f82:	bdb1                	j	ffffffffc0204dde <vprintfmt+0x156>
ffffffffc0204f84:	000a6603          	lwu	a2,0(s4)
ffffffffc0204f88:	46a9                	li	a3,10
ffffffffc0204f8a:	8a2e                	mv	s4,a1
ffffffffc0204f8c:	bd89                	j	ffffffffc0204dde <vprintfmt+0x156>
ffffffffc0204f8e:	000a6603          	lwu	a2,0(s4)
ffffffffc0204f92:	46c1                	li	a3,16
ffffffffc0204f94:	8a2e                	mv	s4,a1
ffffffffc0204f96:	b5a1                	j	ffffffffc0204dde <vprintfmt+0x156>
                    putch(ch, putdat);
ffffffffc0204f98:	9902                	jalr	s2
ffffffffc0204f9a:	bf09                	j	ffffffffc0204eac <vprintfmt+0x224>
                putch('-', putdat);
ffffffffc0204f9c:	85a6                	mv	a1,s1
ffffffffc0204f9e:	02d00513          	li	a0,45
ffffffffc0204fa2:	e03e                	sd	a5,0(sp)
ffffffffc0204fa4:	9902                	jalr	s2
                num = -(long long)num;
ffffffffc0204fa6:	6782                	ld	a5,0(sp)
ffffffffc0204fa8:	8a66                	mv	s4,s9
ffffffffc0204faa:	40800633          	neg	a2,s0
ffffffffc0204fae:	46a9                	li	a3,10
ffffffffc0204fb0:	b53d                	j	ffffffffc0204dde <vprintfmt+0x156>
            if (width > 0 && padc != '-') {
ffffffffc0204fb2:	03b05163          	blez	s11,ffffffffc0204fd4 <vprintfmt+0x34c>
ffffffffc0204fb6:	02d00693          	li	a3,45
ffffffffc0204fba:	f6d79de3          	bne	a5,a3,ffffffffc0204f34 <vprintfmt+0x2ac>
                p = "(null)";
ffffffffc0204fbe:	00002417          	auipc	s0,0x2
ffffffffc0204fc2:	a5a40413          	addi	s0,s0,-1446 # ffffffffc0206a18 <syscalls+0x118>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
ffffffffc0204fc6:	02800793          	li	a5,40
ffffffffc0204fca:	02800513          	li	a0,40
ffffffffc0204fce:	00140a13          	addi	s4,s0,1
ffffffffc0204fd2:	bd6d                	j	ffffffffc0204e8c <vprintfmt+0x204>
ffffffffc0204fd4:	00002a17          	auipc	s4,0x2
ffffffffc0204fd8:	a45a0a13          	addi	s4,s4,-1467 # ffffffffc0206a19 <syscalls+0x119>
ffffffffc0204fdc:	02800513          	li	a0,40
ffffffffc0204fe0:	02800793          	li	a5,40
                if (altflag && (ch < ' ' || ch > '~')) {
ffffffffc0204fe4:	05e00413          	li	s0,94
ffffffffc0204fe8:	b565                	j	ffffffffc0204e90 <vprintfmt+0x208>

ffffffffc0204fea <printfmt>:
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc0204fea:	715d                	addi	sp,sp,-80
    va_start(ap, fmt);
ffffffffc0204fec:	02810313          	addi	t1,sp,40
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc0204ff0:	f436                	sd	a3,40(sp)
    vprintfmt(putch, putdat, fmt, ap);
ffffffffc0204ff2:	869a                	mv	a3,t1
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
ffffffffc0204ff4:	ec06                	sd	ra,24(sp)
ffffffffc0204ff6:	f83a                	sd	a4,48(sp)
ffffffffc0204ff8:	fc3e                	sd	a5,56(sp)
ffffffffc0204ffa:	e0c2                	sd	a6,64(sp)
ffffffffc0204ffc:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
ffffffffc0204ffe:	e41a                	sd	t1,8(sp)
    vprintfmt(putch, putdat, fmt, ap);
ffffffffc0205000:	c89ff0ef          	jal	ra,ffffffffc0204c88 <vprintfmt>
}
ffffffffc0205004:	60e2                	ld	ra,24(sp)
ffffffffc0205006:	6161                	addi	sp,sp,80
ffffffffc0205008:	8082                	ret

ffffffffc020500a <hash32>:
 *
 * High bits are more random, so we use them.
 * */
uint32_t
hash32(uint32_t val, unsigned int bits) {
    uint32_t hash = val * GOLDEN_RATIO_PRIME_32;
ffffffffc020500a:	9e3707b7          	lui	a5,0x9e370
ffffffffc020500e:	2785                	addiw	a5,a5,1
ffffffffc0205010:	02a7853b          	mulw	a0,a5,a0
    return (hash >> (32 - bits));
ffffffffc0205014:	02000793          	li	a5,32
ffffffffc0205018:	9f8d                	subw	a5,a5,a1
}
ffffffffc020501a:	00f5553b          	srlw	a0,a0,a5
ffffffffc020501e:	8082                	ret
