
obj/__user_testbss.out:     file format elf64-littleriscv


Disassembly of section .text:

0000000000800020 <__panic>:
#include <stdio.h>
#include <ulib.h>
#include <error.h>

void
__panic(const char *file, int line, const char *fmt, ...) {
  800020:	715d                	addi	sp,sp,-80
  800022:	8e2e                	mv	t3,a1
  800024:	e822                	sd	s0,16(sp)
    // print the 'message'
    va_list ap;
    va_start(ap, fmt);
    cprintf("user panic at %s:%d:\n    ", file, line);
  800026:	85aa                	mv	a1,a0
__panic(const char *file, int line, const char *fmt, ...) {
  800028:	8432                	mv	s0,a2
  80002a:	fc3e                	sd	a5,56(sp)
    cprintf("user panic at %s:%d:\n    ", file, line);
  80002c:	8672                	mv	a2,t3
    va_start(ap, fmt);
  80002e:	103c                	addi	a5,sp,40
    cprintf("user panic at %s:%d:\n    ", file, line);
  800030:	00000517          	auipc	a0,0x0
  800034:	5c850513          	addi	a0,a0,1480 # 8005f8 <main+0xae>
__panic(const char *file, int line, const char *fmt, ...) {
  800038:	ec06                	sd	ra,24(sp)
  80003a:	f436                	sd	a3,40(sp)
  80003c:	f83a                	sd	a4,48(sp)
  80003e:	e0c2                	sd	a6,64(sp)
  800040:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
  800042:	e43e                	sd	a5,8(sp)
    cprintf("user panic at %s:%d:\n    ", file, line);
  800044:	0ba000ef          	jal	ra,8000fe <cprintf>
    vcprintf(fmt, ap);
  800048:	65a2                	ld	a1,8(sp)
  80004a:	8522                	mv	a0,s0
  80004c:	092000ef          	jal	ra,8000de <vcprintf>
    cprintf("\n");
  800050:	00000517          	auipc	a0,0x0
  800054:	5c850513          	addi	a0,a0,1480 # 800618 <main+0xce>
  800058:	0a6000ef          	jal	ra,8000fe <cprintf>
    va_end(ap);
    exit(-E_PANIC);
  80005c:	5559                	li	a0,-10
  80005e:	04a000ef          	jal	ra,8000a8 <exit>

0000000000800062 <syscall>:
#include <syscall.h>

#define MAX_ARGS            5

static inline int
syscall(int64_t num, ...) {
  800062:	7175                	addi	sp,sp,-144
  800064:	f8ba                	sd	a4,112(sp)
    va_list ap;
    va_start(ap, num);
    uint64_t a[MAX_ARGS];
    int i, ret;
    for (i = 0; i < MAX_ARGS; i ++) {
        a[i] = va_arg(ap, uint64_t);
  800066:	e0ba                	sd	a4,64(sp)
  800068:	0118                	addi	a4,sp,128
syscall(int64_t num, ...) {
  80006a:	e42a                	sd	a0,8(sp)
  80006c:	ecae                	sd	a1,88(sp)
  80006e:	f0b2                	sd	a2,96(sp)
  800070:	f4b6                	sd	a3,104(sp)
  800072:	fcbe                	sd	a5,120(sp)
  800074:	e142                	sd	a6,128(sp)
  800076:	e546                	sd	a7,136(sp)
        a[i] = va_arg(ap, uint64_t);
  800078:	f42e                	sd	a1,40(sp)
  80007a:	f832                	sd	a2,48(sp)
  80007c:	fc36                	sd	a3,56(sp)
  80007e:	f03a                	sd	a4,32(sp)
  800080:	e4be                	sd	a5,72(sp)
    }
    va_end(ap);

    asm volatile (
  800082:	6522                	ld	a0,8(sp)
  800084:	75a2                	ld	a1,40(sp)
  800086:	7642                	ld	a2,48(sp)
  800088:	76e2                	ld	a3,56(sp)
  80008a:	6706                	ld	a4,64(sp)
  80008c:	67a6                	ld	a5,72(sp)
  80008e:	00000073          	ecall
  800092:	00a13e23          	sd	a0,28(sp)
        "sd a0, %0"
        : "=m" (ret)
        : "m"(num), "m"(a[0]), "m"(a[1]), "m"(a[2]), "m"(a[3]), "m"(a[4])
        :"memory");
    return ret;
}
  800096:	4572                	lw	a0,28(sp)
  800098:	6149                	addi	sp,sp,144
  80009a:	8082                	ret

000000000080009c <sys_exit>:

int
sys_exit(int64_t error_code) {
  80009c:	85aa                	mv	a1,a0
    return syscall(SYS_exit, error_code);
  80009e:	4505                	li	a0,1
  8000a0:	b7c9                	j	800062 <syscall>

00000000008000a2 <sys_putc>:
sys_getpid(void) {
    return syscall(SYS_getpid);
}

int
sys_putc(int64_t c) {
  8000a2:	85aa                	mv	a1,a0
    return syscall(SYS_putc, c);
  8000a4:	4579                	li	a0,30
  8000a6:	bf75                	j	800062 <syscall>

00000000008000a8 <exit>:
#include <syscall.h>
#include <stdio.h>
#include <ulib.h>

void
exit(int error_code) {
  8000a8:	1141                	addi	sp,sp,-16
  8000aa:	e406                	sd	ra,8(sp)
    sys_exit(error_code);
  8000ac:	ff1ff0ef          	jal	ra,80009c <sys_exit>
    cprintf("BUG: exit failed.\n");
  8000b0:	00000517          	auipc	a0,0x0
  8000b4:	57050513          	addi	a0,a0,1392 # 800620 <main+0xd6>
  8000b8:	046000ef          	jal	ra,8000fe <cprintf>
    while (1);
  8000bc:	a001                	j	8000bc <exit+0x14>

00000000008000be <_start>:
.text
.globl _start
_start:
    # call user-program function
    call umain
  8000be:	076000ef          	jal	ra,800134 <umain>
1:  j 1b
  8000c2:	a001                	j	8000c2 <_start+0x4>

00000000008000c4 <cputch>:
/* *
 * cputch - writes a single character @c to stdout, and it will
 * increace the value of counter pointed by @cnt.
 * */
static void
cputch(int c, int *cnt) {
  8000c4:	1141                	addi	sp,sp,-16
  8000c6:	e022                	sd	s0,0(sp)
  8000c8:	e406                	sd	ra,8(sp)
  8000ca:	842e                	mv	s0,a1
    sys_putc(c);
  8000cc:	fd7ff0ef          	jal	ra,8000a2 <sys_putc>
    (*cnt) ++;
  8000d0:	401c                	lw	a5,0(s0)
}
  8000d2:	60a2                	ld	ra,8(sp)
    (*cnt) ++;
  8000d4:	2785                	addiw	a5,a5,1
  8000d6:	c01c                	sw	a5,0(s0)
}
  8000d8:	6402                	ld	s0,0(sp)
  8000da:	0141                	addi	sp,sp,16
  8000dc:	8082                	ret

00000000008000de <vcprintf>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want cprintf() instead.
 * */
int
vcprintf(const char *fmt, va_list ap) {
  8000de:	1101                	addi	sp,sp,-32
  8000e0:	862a                	mv	a2,a0
  8000e2:	86ae                	mv	a3,a1
    int cnt = 0;
    vprintfmt((void*)cputch, &cnt, fmt, ap);
  8000e4:	00000517          	auipc	a0,0x0
  8000e8:	fe050513          	addi	a0,a0,-32 # 8000c4 <cputch>
  8000ec:	006c                	addi	a1,sp,12
vcprintf(const char *fmt, va_list ap) {
  8000ee:	ec06                	sd	ra,24(sp)
    int cnt = 0;
  8000f0:	c602                	sw	zero,12(sp)
    vprintfmt((void*)cputch, &cnt, fmt, ap);
  8000f2:	0d6000ef          	jal	ra,8001c8 <vprintfmt>
    return cnt;
}
  8000f6:	60e2                	ld	ra,24(sp)
  8000f8:	4532                	lw	a0,12(sp)
  8000fa:	6105                	addi	sp,sp,32
  8000fc:	8082                	ret

00000000008000fe <cprintf>:
 *
 * The return value is the number of characters which would be
 * written to stdout.
 * */
int
cprintf(const char *fmt, ...) {
  8000fe:	711d                	addi	sp,sp,-96
    va_list ap;

    va_start(ap, fmt);
  800100:	02810313          	addi	t1,sp,40
cprintf(const char *fmt, ...) {
  800104:	8e2a                	mv	t3,a0
  800106:	f42e                	sd	a1,40(sp)
  800108:	f832                	sd	a2,48(sp)
  80010a:	fc36                	sd	a3,56(sp)
    vprintfmt((void*)cputch, &cnt, fmt, ap);
  80010c:	00000517          	auipc	a0,0x0
  800110:	fb850513          	addi	a0,a0,-72 # 8000c4 <cputch>
  800114:	004c                	addi	a1,sp,4
  800116:	869a                	mv	a3,t1
  800118:	8672                	mv	a2,t3
cprintf(const char *fmt, ...) {
  80011a:	ec06                	sd	ra,24(sp)
  80011c:	e0ba                	sd	a4,64(sp)
  80011e:	e4be                	sd	a5,72(sp)
  800120:	e8c2                	sd	a6,80(sp)
  800122:	ecc6                	sd	a7,88(sp)
    va_start(ap, fmt);
  800124:	e41a                	sd	t1,8(sp)
    int cnt = 0;
  800126:	c202                	sw	zero,4(sp)
    vprintfmt((void*)cputch, &cnt, fmt, ap);
  800128:	0a0000ef          	jal	ra,8001c8 <vprintfmt>
    int cnt = vcprintf(fmt, ap);
    va_end(ap);

    return cnt;
}
  80012c:	60e2                	ld	ra,24(sp)
  80012e:	4512                	lw	a0,4(sp)
  800130:	6125                	addi	sp,sp,96
  800132:	8082                	ret

0000000000800134 <umain>:
#include <ulib.h>

int main(void);

void
umain(void) {
  800134:	1141                	addi	sp,sp,-16
  800136:	e406                	sd	ra,8(sp)
    int ret = main();
  800138:	412000ef          	jal	ra,80054a <main>
    exit(ret);
  80013c:	f6dff0ef          	jal	ra,8000a8 <exit>

0000000000800140 <strnlen>:
 * The return value is strlen(s), if that is less than @len, or
 * @len if there is no '\0' character among the first @len characters
 * pointed by @s.
 * */
size_t
strnlen(const char *s, size_t len) {
  800140:	872a                	mv	a4,a0
    size_t cnt = 0;
  800142:	4501                	li	a0,0
    while (cnt < len && *s ++ != '\0') {
  800144:	e589                	bnez	a1,80014e <strnlen+0xe>
  800146:	a811                	j	80015a <strnlen+0x1a>
        cnt ++;
  800148:	0505                	addi	a0,a0,1
    while (cnt < len && *s ++ != '\0') {
  80014a:	00a58763          	beq	a1,a0,800158 <strnlen+0x18>
  80014e:	00a707b3          	add	a5,a4,a0
  800152:	0007c783          	lbu	a5,0(a5)
  800156:	fbed                	bnez	a5,800148 <strnlen+0x8>
    }
    return cnt;
}
  800158:	8082                	ret
  80015a:	8082                	ret

000000000080015c <printnum>:
 * */
static void
printnum(void (*putch)(int, void*), void *putdat,
        unsigned long long num, unsigned base, int width, int padc) {
    unsigned long long result = num;
    unsigned mod = do_div(result, base);
  80015c:	02069813          	slli	a6,a3,0x20
        unsigned long long num, unsigned base, int width, int padc) {
  800160:	7179                	addi	sp,sp,-48
    unsigned mod = do_div(result, base);
  800162:	02085813          	srli	a6,a6,0x20
        unsigned long long num, unsigned base, int width, int padc) {
  800166:	e052                	sd	s4,0(sp)
    unsigned mod = do_div(result, base);
  800168:	03067a33          	remu	s4,a2,a6
        unsigned long long num, unsigned base, int width, int padc) {
  80016c:	f022                	sd	s0,32(sp)
  80016e:	ec26                	sd	s1,24(sp)
  800170:	e84a                	sd	s2,16(sp)
  800172:	f406                	sd	ra,40(sp)
  800174:	e44e                	sd	s3,8(sp)
  800176:	84aa                	mv	s1,a0
  800178:	892e                	mv	s2,a1
  80017a:	fff7041b          	addiw	s0,a4,-1
    unsigned mod = do_div(result, base);
  80017e:	2a01                	sext.w	s4,s4

    // first recursively print all preceding (more significant) digits
    if (num >= base) {
  800180:	03067e63          	bgeu	a2,a6,8001bc <printnum+0x60>
  800184:	89be                	mv	s3,a5
        printnum(putch, putdat, result, base, width - 1, padc);
    } else {
        // print any needed pad characters before first digit
        while (-- width > 0)
  800186:	00805763          	blez	s0,800194 <printnum+0x38>
  80018a:	347d                	addiw	s0,s0,-1
            putch(padc, putdat);
  80018c:	85ca                	mv	a1,s2
  80018e:	854e                	mv	a0,s3
  800190:	9482                	jalr	s1
        while (-- width > 0)
  800192:	fc65                	bnez	s0,80018a <printnum+0x2e>
    }
    // then print this (the least significant) digit
    putch("0123456789abcdef"[mod], putdat);
  800194:	1a02                	slli	s4,s4,0x20
  800196:	020a5a13          	srli	s4,s4,0x20
  80019a:	00000797          	auipc	a5,0x0
  80019e:	49e78793          	addi	a5,a5,1182 # 800638 <main+0xee>
    // Crashes if num >= base. No idea what going on here
    // Here is a quick fix
    // update: Stack grows downward and destory the SBI
    // sbi_console_putchar("0123456789abcdef"[mod]);
    // (*(int *)putdat)++;
}
  8001a2:	7402                	ld	s0,32(sp)
    putch("0123456789abcdef"[mod], putdat);
  8001a4:	9a3e                	add	s4,s4,a5
  8001a6:	000a4503          	lbu	a0,0(s4)
}
  8001aa:	70a2                	ld	ra,40(sp)
  8001ac:	69a2                	ld	s3,8(sp)
  8001ae:	6a02                	ld	s4,0(sp)
    putch("0123456789abcdef"[mod], putdat);
  8001b0:	85ca                	mv	a1,s2
  8001b2:	8326                	mv	t1,s1
}
  8001b4:	6942                	ld	s2,16(sp)
  8001b6:	64e2                	ld	s1,24(sp)
  8001b8:	6145                	addi	sp,sp,48
    putch("0123456789abcdef"[mod], putdat);
  8001ba:	8302                	jr	t1
        printnum(putch, putdat, result, base, width - 1, padc);
  8001bc:	03065633          	divu	a2,a2,a6
  8001c0:	8722                	mv	a4,s0
  8001c2:	f9bff0ef          	jal	ra,80015c <printnum>
  8001c6:	b7f9                	j	800194 <printnum+0x38>

00000000008001c8 <vprintfmt>:
 *
 * Call this function if you are already dealing with a va_list.
 * Or you probably want printfmt() instead.
 * */
void
vprintfmt(void (*putch)(int, void*), void *putdat, const char *fmt, va_list ap) {
  8001c8:	7119                	addi	sp,sp,-128
  8001ca:	f4a6                	sd	s1,104(sp)
  8001cc:	f0ca                	sd	s2,96(sp)
  8001ce:	ecce                	sd	s3,88(sp)
  8001d0:	e8d2                	sd	s4,80(sp)
  8001d2:	e4d6                	sd	s5,72(sp)
  8001d4:	e0da                	sd	s6,64(sp)
  8001d6:	fc5e                	sd	s7,56(sp)
  8001d8:	f06a                	sd	s10,32(sp)
  8001da:	fc86                	sd	ra,120(sp)
  8001dc:	f8a2                	sd	s0,112(sp)
  8001de:	f862                	sd	s8,48(sp)
  8001e0:	f466                	sd	s9,40(sp)
  8001e2:	ec6e                	sd	s11,24(sp)
  8001e4:	892a                	mv	s2,a0
  8001e6:	84ae                	mv	s1,a1
  8001e8:	8d32                	mv	s10,a2
  8001ea:	8a36                	mv	s4,a3
    register int ch, err;
    unsigned long long num;
    int base, width, precision, lflag, altflag;

    while (1) {
        while ((ch = *(unsigned char *)fmt ++) != '%') {
  8001ec:	02500993          	li	s3,37
            putch(ch, putdat);
        }

        // Process a %-escape sequence
        char padc = ' ';
        width = precision = -1;
  8001f0:	5b7d                	li	s6,-1
  8001f2:	00000a97          	auipc	s5,0x0
  8001f6:	47aa8a93          	addi	s5,s5,1146 # 80066c <main+0x122>
        case 'e':
            err = va_arg(ap, int);
            if (err < 0) {
                err = -err;
            }
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
  8001fa:	00000b97          	auipc	s7,0x0
  8001fe:	68eb8b93          	addi	s7,s7,1678 # 800888 <error_string>
        while ((ch = *(unsigned char *)fmt ++) != '%') {
  800202:	000d4503          	lbu	a0,0(s10)
  800206:	001d0413          	addi	s0,s10,1
  80020a:	01350a63          	beq	a0,s3,80021e <vprintfmt+0x56>
            if (ch == '\0') {
  80020e:	c121                	beqz	a0,80024e <vprintfmt+0x86>
            putch(ch, putdat);
  800210:	85a6                	mv	a1,s1
        while ((ch = *(unsigned char *)fmt ++) != '%') {
  800212:	0405                	addi	s0,s0,1
            putch(ch, putdat);
  800214:	9902                	jalr	s2
        while ((ch = *(unsigned char *)fmt ++) != '%') {
  800216:	fff44503          	lbu	a0,-1(s0)
  80021a:	ff351ae3          	bne	a0,s3,80020e <vprintfmt+0x46>
  80021e:	00044603          	lbu	a2,0(s0)
        char padc = ' ';
  800222:	02000793          	li	a5,32
        lflag = altflag = 0;
  800226:	4c81                	li	s9,0
  800228:	4881                	li	a7,0
        width = precision = -1;
  80022a:	5c7d                	li	s8,-1
  80022c:	5dfd                	li	s11,-1
  80022e:	05500513          	li	a0,85
                if (ch < '0' || ch > '9') {
  800232:	4825                	li	a6,9
        switch (ch = *(unsigned char *)fmt ++) {
  800234:	fdd6059b          	addiw	a1,a2,-35
  800238:	0ff5f593          	andi	a1,a1,255
  80023c:	00140d13          	addi	s10,s0,1
  800240:	04b56263          	bltu	a0,a1,800284 <vprintfmt+0xbc>
  800244:	058a                	slli	a1,a1,0x2
  800246:	95d6                	add	a1,a1,s5
  800248:	4194                	lw	a3,0(a1)
  80024a:	96d6                	add	a3,a3,s5
  80024c:	8682                	jr	a3
            for (fmt --; fmt[-1] != '%'; fmt --)
                /* do nothing */;
            break;
        }
    }
}
  80024e:	70e6                	ld	ra,120(sp)
  800250:	7446                	ld	s0,112(sp)
  800252:	74a6                	ld	s1,104(sp)
  800254:	7906                	ld	s2,96(sp)
  800256:	69e6                	ld	s3,88(sp)
  800258:	6a46                	ld	s4,80(sp)
  80025a:	6aa6                	ld	s5,72(sp)
  80025c:	6b06                	ld	s6,64(sp)
  80025e:	7be2                	ld	s7,56(sp)
  800260:	7c42                	ld	s8,48(sp)
  800262:	7ca2                	ld	s9,40(sp)
  800264:	7d02                	ld	s10,32(sp)
  800266:	6de2                	ld	s11,24(sp)
  800268:	6109                	addi	sp,sp,128
  80026a:	8082                	ret
            padc = '0';
  80026c:	87b2                	mv	a5,a2
            goto reswitch;
  80026e:	00144603          	lbu	a2,1(s0)
        switch (ch = *(unsigned char *)fmt ++) {
  800272:	846a                	mv	s0,s10
  800274:	00140d13          	addi	s10,s0,1
  800278:	fdd6059b          	addiw	a1,a2,-35
  80027c:	0ff5f593          	andi	a1,a1,255
  800280:	fcb572e3          	bgeu	a0,a1,800244 <vprintfmt+0x7c>
            putch('%', putdat);
  800284:	85a6                	mv	a1,s1
  800286:	02500513          	li	a0,37
  80028a:	9902                	jalr	s2
            for (fmt --; fmt[-1] != '%'; fmt --)
  80028c:	fff44783          	lbu	a5,-1(s0)
  800290:	8d22                	mv	s10,s0
  800292:	f73788e3          	beq	a5,s3,800202 <vprintfmt+0x3a>
  800296:	ffed4783          	lbu	a5,-2(s10)
  80029a:	1d7d                	addi	s10,s10,-1
  80029c:	ff379de3          	bne	a5,s3,800296 <vprintfmt+0xce>
  8002a0:	b78d                	j	800202 <vprintfmt+0x3a>
                precision = precision * 10 + ch - '0';
  8002a2:	fd060c1b          	addiw	s8,a2,-48
                ch = *fmt;
  8002a6:	00144603          	lbu	a2,1(s0)
        switch (ch = *(unsigned char *)fmt ++) {
  8002aa:	846a                	mv	s0,s10
                if (ch < '0' || ch > '9') {
  8002ac:	fd06069b          	addiw	a3,a2,-48
                ch = *fmt;
  8002b0:	0006059b          	sext.w	a1,a2
                if (ch < '0' || ch > '9') {
  8002b4:	02d86463          	bltu	a6,a3,8002dc <vprintfmt+0x114>
                ch = *fmt;
  8002b8:	00144603          	lbu	a2,1(s0)
                precision = precision * 10 + ch - '0';
  8002bc:	002c169b          	slliw	a3,s8,0x2
  8002c0:	0186873b          	addw	a4,a3,s8
  8002c4:	0017171b          	slliw	a4,a4,0x1
  8002c8:	9f2d                	addw	a4,a4,a1
                if (ch < '0' || ch > '9') {
  8002ca:	fd06069b          	addiw	a3,a2,-48
            for (precision = 0; ; ++ fmt) {
  8002ce:	0405                	addi	s0,s0,1
                precision = precision * 10 + ch - '0';
  8002d0:	fd070c1b          	addiw	s8,a4,-48
                ch = *fmt;
  8002d4:	0006059b          	sext.w	a1,a2
                if (ch < '0' || ch > '9') {
  8002d8:	fed870e3          	bgeu	a6,a3,8002b8 <vprintfmt+0xf0>
            if (width < 0)
  8002dc:	f40ddce3          	bgez	s11,800234 <vprintfmt+0x6c>
                width = precision, precision = -1;
  8002e0:	8de2                	mv	s11,s8
  8002e2:	5c7d                	li	s8,-1
  8002e4:	bf81                	j	800234 <vprintfmt+0x6c>
            if (width < 0)
  8002e6:	fffdc693          	not	a3,s11
  8002ea:	96fd                	srai	a3,a3,0x3f
  8002ec:	00ddfdb3          	and	s11,s11,a3
  8002f0:	00144603          	lbu	a2,1(s0)
  8002f4:	2d81                	sext.w	s11,s11
        switch (ch = *(unsigned char *)fmt ++) {
  8002f6:	846a                	mv	s0,s10
            goto reswitch;
  8002f8:	bf35                	j	800234 <vprintfmt+0x6c>
            precision = va_arg(ap, int);
  8002fa:	000a2c03          	lw	s8,0(s4)
            goto process_precision;
  8002fe:	00144603          	lbu	a2,1(s0)
            precision = va_arg(ap, int);
  800302:	0a21                	addi	s4,s4,8
        switch (ch = *(unsigned char *)fmt ++) {
  800304:	846a                	mv	s0,s10
            goto process_precision;
  800306:	bfd9                	j	8002dc <vprintfmt+0x114>
    if (lflag >= 2) {
  800308:	4705                	li	a4,1
  80030a:	008a0593          	addi	a1,s4,8
  80030e:	01174463          	blt	a4,a7,800316 <vprintfmt+0x14e>
    else if (lflag) {
  800312:	1a088e63          	beqz	a7,8004ce <vprintfmt+0x306>
        return va_arg(*ap, unsigned long);
  800316:	000a3603          	ld	a2,0(s4)
  80031a:	46c1                	li	a3,16
  80031c:	8a2e                	mv	s4,a1
            printnum(putch, putdat, num, base, width, padc);
  80031e:	2781                	sext.w	a5,a5
  800320:	876e                	mv	a4,s11
  800322:	85a6                	mv	a1,s1
  800324:	854a                	mv	a0,s2
  800326:	e37ff0ef          	jal	ra,80015c <printnum>
            break;
  80032a:	bde1                	j	800202 <vprintfmt+0x3a>
            putch(va_arg(ap, int), putdat);
  80032c:	000a2503          	lw	a0,0(s4)
  800330:	85a6                	mv	a1,s1
  800332:	0a21                	addi	s4,s4,8
  800334:	9902                	jalr	s2
            break;
  800336:	b5f1                	j	800202 <vprintfmt+0x3a>
    if (lflag >= 2) {
  800338:	4705                	li	a4,1
  80033a:	008a0593          	addi	a1,s4,8
  80033e:	01174463          	blt	a4,a7,800346 <vprintfmt+0x17e>
    else if (lflag) {
  800342:	18088163          	beqz	a7,8004c4 <vprintfmt+0x2fc>
        return va_arg(*ap, unsigned long);
  800346:	000a3603          	ld	a2,0(s4)
  80034a:	46a9                	li	a3,10
  80034c:	8a2e                	mv	s4,a1
  80034e:	bfc1                	j	80031e <vprintfmt+0x156>
            goto reswitch;
  800350:	00144603          	lbu	a2,1(s0)
            altflag = 1;
  800354:	4c85                	li	s9,1
        switch (ch = *(unsigned char *)fmt ++) {
  800356:	846a                	mv	s0,s10
            goto reswitch;
  800358:	bdf1                	j	800234 <vprintfmt+0x6c>
            putch(ch, putdat);
  80035a:	85a6                	mv	a1,s1
  80035c:	02500513          	li	a0,37
  800360:	9902                	jalr	s2
            break;
  800362:	b545                	j	800202 <vprintfmt+0x3a>
            lflag ++;
  800364:	00144603          	lbu	a2,1(s0)
  800368:	2885                	addiw	a7,a7,1
        switch (ch = *(unsigned char *)fmt ++) {
  80036a:	846a                	mv	s0,s10
            goto reswitch;
  80036c:	b5e1                	j	800234 <vprintfmt+0x6c>
    if (lflag >= 2) {
  80036e:	4705                	li	a4,1
  800370:	008a0593          	addi	a1,s4,8
  800374:	01174463          	blt	a4,a7,80037c <vprintfmt+0x1b4>
    else if (lflag) {
  800378:	14088163          	beqz	a7,8004ba <vprintfmt+0x2f2>
        return va_arg(*ap, unsigned long);
  80037c:	000a3603          	ld	a2,0(s4)
  800380:	46a1                	li	a3,8
  800382:	8a2e                	mv	s4,a1
  800384:	bf69                	j	80031e <vprintfmt+0x156>
            putch('0', putdat);
  800386:	03000513          	li	a0,48
  80038a:	85a6                	mv	a1,s1
  80038c:	e03e                	sd	a5,0(sp)
  80038e:	9902                	jalr	s2
            putch('x', putdat);
  800390:	85a6                	mv	a1,s1
  800392:	07800513          	li	a0,120
  800396:	9902                	jalr	s2
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
  800398:	0a21                	addi	s4,s4,8
            goto number;
  80039a:	6782                	ld	a5,0(sp)
  80039c:	46c1                	li	a3,16
            num = (unsigned long long)(uintptr_t)va_arg(ap, void *);
  80039e:	ff8a3603          	ld	a2,-8(s4)
            goto number;
  8003a2:	bfb5                	j	80031e <vprintfmt+0x156>
            if ((p = va_arg(ap, char *)) == NULL) {
  8003a4:	000a3403          	ld	s0,0(s4)
  8003a8:	008a0713          	addi	a4,s4,8
  8003ac:	e03a                	sd	a4,0(sp)
  8003ae:	14040263          	beqz	s0,8004f2 <vprintfmt+0x32a>
            if (width > 0 && padc != '-') {
  8003b2:	0fb05763          	blez	s11,8004a0 <vprintfmt+0x2d8>
  8003b6:	02d00693          	li	a3,45
  8003ba:	0cd79163          	bne	a5,a3,80047c <vprintfmt+0x2b4>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  8003be:	00044783          	lbu	a5,0(s0)
  8003c2:	0007851b          	sext.w	a0,a5
  8003c6:	cf85                	beqz	a5,8003fe <vprintfmt+0x236>
  8003c8:	00140a13          	addi	s4,s0,1
                if (altflag && (ch < ' ' || ch > '~')) {
  8003cc:	05e00413          	li	s0,94
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  8003d0:	000c4563          	bltz	s8,8003da <vprintfmt+0x212>
  8003d4:	3c7d                	addiw	s8,s8,-1
  8003d6:	036c0263          	beq	s8,s6,8003fa <vprintfmt+0x232>
                    putch('?', putdat);
  8003da:	85a6                	mv	a1,s1
                if (altflag && (ch < ' ' || ch > '~')) {
  8003dc:	0e0c8e63          	beqz	s9,8004d8 <vprintfmt+0x310>
  8003e0:	3781                	addiw	a5,a5,-32
  8003e2:	0ef47b63          	bgeu	s0,a5,8004d8 <vprintfmt+0x310>
                    putch('?', putdat);
  8003e6:	03f00513          	li	a0,63
  8003ea:	9902                	jalr	s2
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  8003ec:	000a4783          	lbu	a5,0(s4)
  8003f0:	3dfd                	addiw	s11,s11,-1
  8003f2:	0a05                	addi	s4,s4,1
  8003f4:	0007851b          	sext.w	a0,a5
  8003f8:	ffe1                	bnez	a5,8003d0 <vprintfmt+0x208>
            for (; width > 0; width --) {
  8003fa:	01b05963          	blez	s11,80040c <vprintfmt+0x244>
  8003fe:	3dfd                	addiw	s11,s11,-1
                putch(' ', putdat);
  800400:	85a6                	mv	a1,s1
  800402:	02000513          	li	a0,32
  800406:	9902                	jalr	s2
            for (; width > 0; width --) {
  800408:	fe0d9be3          	bnez	s11,8003fe <vprintfmt+0x236>
            if ((p = va_arg(ap, char *)) == NULL) {
  80040c:	6a02                	ld	s4,0(sp)
  80040e:	bbd5                	j	800202 <vprintfmt+0x3a>
    if (lflag >= 2) {
  800410:	4705                	li	a4,1
  800412:	008a0c93          	addi	s9,s4,8
  800416:	01174463          	blt	a4,a7,80041e <vprintfmt+0x256>
    else if (lflag) {
  80041a:	08088d63          	beqz	a7,8004b4 <vprintfmt+0x2ec>
        return va_arg(*ap, long);
  80041e:	000a3403          	ld	s0,0(s4)
            if ((long long)num < 0) {
  800422:	0a044d63          	bltz	s0,8004dc <vprintfmt+0x314>
            num = getint(&ap, lflag);
  800426:	8622                	mv	a2,s0
  800428:	8a66                	mv	s4,s9
  80042a:	46a9                	li	a3,10
  80042c:	bdcd                	j	80031e <vprintfmt+0x156>
            err = va_arg(ap, int);
  80042e:	000a2783          	lw	a5,0(s4)
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
  800432:	4761                	li	a4,24
            err = va_arg(ap, int);
  800434:	0a21                	addi	s4,s4,8
            if (err < 0) {
  800436:	41f7d69b          	sraiw	a3,a5,0x1f
  80043a:	8fb5                	xor	a5,a5,a3
  80043c:	40d786bb          	subw	a3,a5,a3
            if (err > MAXERROR || (p = error_string[err]) == NULL) {
  800440:	02d74163          	blt	a4,a3,800462 <vprintfmt+0x29a>
  800444:	00369793          	slli	a5,a3,0x3
  800448:	97de                	add	a5,a5,s7
  80044a:	639c                	ld	a5,0(a5)
  80044c:	cb99                	beqz	a5,800462 <vprintfmt+0x29a>
                printfmt(putch, putdat, "%s", p);
  80044e:	86be                	mv	a3,a5
  800450:	00000617          	auipc	a2,0x0
  800454:	21860613          	addi	a2,a2,536 # 800668 <main+0x11e>
  800458:	85a6                	mv	a1,s1
  80045a:	854a                	mv	a0,s2
  80045c:	0ce000ef          	jal	ra,80052a <printfmt>
  800460:	b34d                	j	800202 <vprintfmt+0x3a>
                printfmt(putch, putdat, "error %d", err);
  800462:	00000617          	auipc	a2,0x0
  800466:	1f660613          	addi	a2,a2,502 # 800658 <main+0x10e>
  80046a:	85a6                	mv	a1,s1
  80046c:	854a                	mv	a0,s2
  80046e:	0bc000ef          	jal	ra,80052a <printfmt>
  800472:	bb41                	j	800202 <vprintfmt+0x3a>
                p = "(null)";
  800474:	00000417          	auipc	s0,0x0
  800478:	1dc40413          	addi	s0,s0,476 # 800650 <main+0x106>
                for (width -= strnlen(p, precision); width > 0; width --) {
  80047c:	85e2                	mv	a1,s8
  80047e:	8522                	mv	a0,s0
  800480:	e43e                	sd	a5,8(sp)
  800482:	cbfff0ef          	jal	ra,800140 <strnlen>
  800486:	40ad8dbb          	subw	s11,s11,a0
  80048a:	01b05b63          	blez	s11,8004a0 <vprintfmt+0x2d8>
  80048e:	67a2                	ld	a5,8(sp)
  800490:	00078a1b          	sext.w	s4,a5
  800494:	3dfd                	addiw	s11,s11,-1
                    putch(padc, putdat);
  800496:	85a6                	mv	a1,s1
  800498:	8552                	mv	a0,s4
  80049a:	9902                	jalr	s2
                for (width -= strnlen(p, precision); width > 0; width --) {
  80049c:	fe0d9ce3          	bnez	s11,800494 <vprintfmt+0x2cc>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  8004a0:	00044783          	lbu	a5,0(s0)
  8004a4:	00140a13          	addi	s4,s0,1
  8004a8:	0007851b          	sext.w	a0,a5
  8004ac:	d3a5                	beqz	a5,80040c <vprintfmt+0x244>
                if (altflag && (ch < ' ' || ch > '~')) {
  8004ae:	05e00413          	li	s0,94
  8004b2:	bf39                	j	8003d0 <vprintfmt+0x208>
        return va_arg(*ap, int);
  8004b4:	000a2403          	lw	s0,0(s4)
  8004b8:	b7ad                	j	800422 <vprintfmt+0x25a>
        return va_arg(*ap, unsigned int);
  8004ba:	000a6603          	lwu	a2,0(s4)
  8004be:	46a1                	li	a3,8
  8004c0:	8a2e                	mv	s4,a1
  8004c2:	bdb1                	j	80031e <vprintfmt+0x156>
  8004c4:	000a6603          	lwu	a2,0(s4)
  8004c8:	46a9                	li	a3,10
  8004ca:	8a2e                	mv	s4,a1
  8004cc:	bd89                	j	80031e <vprintfmt+0x156>
  8004ce:	000a6603          	lwu	a2,0(s4)
  8004d2:	46c1                	li	a3,16
  8004d4:	8a2e                	mv	s4,a1
  8004d6:	b5a1                	j	80031e <vprintfmt+0x156>
                    putch(ch, putdat);
  8004d8:	9902                	jalr	s2
  8004da:	bf09                	j	8003ec <vprintfmt+0x224>
                putch('-', putdat);
  8004dc:	85a6                	mv	a1,s1
  8004de:	02d00513          	li	a0,45
  8004e2:	e03e                	sd	a5,0(sp)
  8004e4:	9902                	jalr	s2
                num = -(long long)num;
  8004e6:	6782                	ld	a5,0(sp)
  8004e8:	8a66                	mv	s4,s9
  8004ea:	40800633          	neg	a2,s0
  8004ee:	46a9                	li	a3,10
  8004f0:	b53d                	j	80031e <vprintfmt+0x156>
            if (width > 0 && padc != '-') {
  8004f2:	03b05163          	blez	s11,800514 <vprintfmt+0x34c>
  8004f6:	02d00693          	li	a3,45
  8004fa:	f6d79de3          	bne	a5,a3,800474 <vprintfmt+0x2ac>
                p = "(null)";
  8004fe:	00000417          	auipc	s0,0x0
  800502:	15240413          	addi	s0,s0,338 # 800650 <main+0x106>
            for (; (ch = *p ++) != '\0' && (precision < 0 || -- precision >= 0); width --) {
  800506:	02800793          	li	a5,40
  80050a:	02800513          	li	a0,40
  80050e:	00140a13          	addi	s4,s0,1
  800512:	bd6d                	j	8003cc <vprintfmt+0x204>
  800514:	00000a17          	auipc	s4,0x0
  800518:	13da0a13          	addi	s4,s4,317 # 800651 <main+0x107>
  80051c:	02800513          	li	a0,40
  800520:	02800793          	li	a5,40
                if (altflag && (ch < ' ' || ch > '~')) {
  800524:	05e00413          	li	s0,94
  800528:	b565                	j	8003d0 <vprintfmt+0x208>

000000000080052a <printfmt>:
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
  80052a:	715d                	addi	sp,sp,-80
    va_start(ap, fmt);
  80052c:	02810313          	addi	t1,sp,40
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
  800530:	f436                	sd	a3,40(sp)
    vprintfmt(putch, putdat, fmt, ap);
  800532:	869a                	mv	a3,t1
printfmt(void (*putch)(int, void*), void *putdat, const char *fmt, ...) {
  800534:	ec06                	sd	ra,24(sp)
  800536:	f83a                	sd	a4,48(sp)
  800538:	fc3e                	sd	a5,56(sp)
  80053a:	e0c2                	sd	a6,64(sp)
  80053c:	e4c6                	sd	a7,72(sp)
    va_start(ap, fmt);
  80053e:	e41a                	sd	t1,8(sp)
    vprintfmt(putch, putdat, fmt, ap);
  800540:	c89ff0ef          	jal	ra,8001c8 <vprintfmt>
}
  800544:	60e2                	ld	ra,24(sp)
  800546:	6161                	addi	sp,sp,80
  800548:	8082                	ret

000000000080054a <main>:
#define ARRAYSIZE (1024*1024)

uint32_t bigarray[ARRAYSIZE];

int
main(void) {
  80054a:	1141                	addi	sp,sp,-16
    cprintf("Making sure bss works right...\n");
  80054c:	00000517          	auipc	a0,0x0
  800550:	40450513          	addi	a0,a0,1028 # 800950 <error_string+0xc8>
main(void) {
  800554:	e406                	sd	ra,8(sp)
    cprintf("Making sure bss works right...\n");
  800556:	ba9ff0ef          	jal	ra,8000fe <cprintf>
    int i;
    for (i = 0; i < ARRAYSIZE; i ++) {
  80055a:	00001597          	auipc	a1,0x1
  80055e:	aa658593          	addi	a1,a1,-1370 # 801000 <bigarray>
    cprintf("Making sure bss works right...\n");
  800562:	87ae                	mv	a5,a1
    for (i = 0; i < ARRAYSIZE; i ++) {
  800564:	4681                	li	a3,0
  800566:	00100637          	lui	a2,0x100
  80056a:	a029                	j	800574 <main+0x2a>
  80056c:	2685                	addiw	a3,a3,1
  80056e:	0791                	addi	a5,a5,4
  800570:	00c68f63          	beq	a3,a2,80058e <main+0x44>
        if (bigarray[i] != 0) {
  800574:	4398                	lw	a4,0(a5)
  800576:	db7d                	beqz	a4,80056c <main+0x22>
            panic("bigarray[%d] isn't cleared!\n", i);
  800578:	00000617          	auipc	a2,0x0
  80057c:	3f860613          	addi	a2,a2,1016 # 800970 <error_string+0xe8>
  800580:	45b9                	li	a1,14
  800582:	00000517          	auipc	a0,0x0
  800586:	40e50513          	addi	a0,a0,1038 # 800990 <error_string+0x108>
  80058a:	a97ff0ef          	jal	ra,800020 <__panic>
  80058e:	00001717          	auipc	a4,0x1
  800592:	a7270713          	addi	a4,a4,-1422 # 801000 <bigarray>
        }
    }
    for (i = 0; i < ARRAYSIZE; i ++) {
  800596:	4781                	li	a5,0
  800598:	001006b7          	lui	a3,0x100
        bigarray[i] = i;
  80059c:	c31c                	sw	a5,0(a4)
    for (i = 0; i < ARRAYSIZE; i ++) {
  80059e:	2785                	addiw	a5,a5,1
  8005a0:	0711                	addi	a4,a4,4
  8005a2:	fed79de3          	bne	a5,a3,80059c <main+0x52>
    }
    for (i = 0; i < ARRAYSIZE; i ++) {
  8005a6:	4681                	li	a3,0
  8005a8:	00100737          	lui	a4,0x100
  8005ac:	a029                	j	8005b6 <main+0x6c>
  8005ae:	2685                	addiw	a3,a3,1
  8005b0:	0591                	addi	a1,a1,4
  8005b2:	02e68063          	beq	a3,a4,8005d2 <main+0x88>
        if (bigarray[i] != i) {
  8005b6:	419c                	lw	a5,0(a1)
  8005b8:	fed78be3          	beq	a5,a3,8005ae <main+0x64>
            panic("bigarray[%d] didn't hold its value!\n", i);
  8005bc:	00000617          	auipc	a2,0x0
  8005c0:	3e460613          	addi	a2,a2,996 # 8009a0 <error_string+0x118>
  8005c4:	45d9                	li	a1,22
  8005c6:	00000517          	auipc	a0,0x0
  8005ca:	3ca50513          	addi	a0,a0,970 # 800990 <error_string+0x108>
  8005ce:	a53ff0ef          	jal	ra,800020 <__panic>
        }
    }

    cprintf("Yes, good.  Now doing a wild write off the end...\n");
  8005d2:	00000517          	auipc	a0,0x0
  8005d6:	3f650513          	addi	a0,a0,1014 # 8009c8 <error_string+0x140>
  8005da:	b25ff0ef          	jal	ra,8000fe <cprintf>
    cprintf("testbss may pass.\n");
  8005de:	00000517          	auipc	a0,0x0
  8005e2:	42250513          	addi	a0,a0,1058 # 800a00 <error_string+0x178>
  8005e6:	b19ff0ef          	jal	ra,8000fe <cprintf>

    bigarray[ARRAYSIZE + 1024] = 0;
    // asm volatile ("int $0x14");
    exit(0);
  8005ea:	4501                	li	a0,0
    bigarray[ARRAYSIZE + 1024] = 0;
  8005ec:	00402797          	auipc	a5,0x402
  8005f0:	a007aa23          	sw	zero,-1516(a5) # c02000 <bigarray+0x401000>
    exit(0);
  8005f4:	ab5ff0ef          	jal	ra,8000a8 <exit>
