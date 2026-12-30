# Minimal x86-64 self-extracting ELF. The XZ payload is embedded in .rodata.
# Linux syscalls are used for mmap, memfd_create, write, execveat and exit.
    .text
    .globl _start
    .type _start,@function
_start:
    mov %rsp,%r15                 # preserve argc/argv/envp
    movq $-1,memlimit(%rip)

    mov $9,%eax                   # mmap(NULL, OUT_SIZE, RW, PRIVATE|ANON)
    xor %edi,%edi
    mov $OUT_SIZE,%esi
    mov $3,%edx
    mov $0x22,%r10d
    mov $-1,%r8d
    xor %r9d,%r9d
    syscall
    test %rax,%rax
    js fail
    mov %rax,%r12                 # output buffer

    sub $32,%rsp
    lea memlimit(%rip),%rdi
    xor %esi,%esi                 # decoder flags
    xor %edx,%edx                 # default allocator
    lea compressed(%rip),%rcx
    lea in_pos(%rip),%r8
    mov $COMP_SIZE,%r9d
    mov %r12,(%rsp)               # argument 7: output
    lea out_pos(%rip),%rax
    mov %rax,8(%rsp)              # argument 8: output position
    movl $OUT_SIZE,16(%rsp)        # argument 9: output capacity
    call lzma_stream_buffer_decode@PLT
    add $32,%rsp
    test %eax,%eax
    jnz fail

    mov $319,%eax                 # memfd_create("p",0)
    lea memfd_name(%rip),%rdi
    xor %esi,%esi
    syscall
    test %rax,%rax
    js fail
    mov %eax,%r13d

    xor %r14d,%r14d
write_loop:
    mov $1,%eax                   # write(fd,buffer+offset,remaining)
    mov %r13d,%edi
    lea (%r12,%r14,1),%rsi
    mov $OUT_SIZE,%edx
    sub %r14,%rdx
    syscall
    test %rax,%rax
    jle fail
    add %rax,%r14
    cmp $OUT_SIZE,%r14
    jne write_loop

    mov (%r15),%r11               # original argc
    lea 8(%r15),%rdx              # original argv
    lea 8(%rdx,%r11,8),%r10       # original envp
    mov $322,%eax                 # execveat(fd,"",argv,envp,AT_EMPTY_PATH)
    mov %r13d,%edi
    lea empty_path(%rip),%rsi
    mov $0x1000,%r8d
    syscall
fail:
    mov $60,%eax                  # exit(1)
    mov $1,%edi
    syscall
    .size _start,.-_start

    .section .rodata
    .align 8
memfd_name:
    .asciz "p"
empty_path:
    .asciz ""
    .align 8
    .globl compressed
compressed:
    .incbin "build/payload.xz"
compressed_end:
    .equ COMP_SIZE,compressed_end-compressed

    .bss
    .align 8
memlimit:
    .skip 8
in_pos:
    .skip 8
out_pos:
    .skip 8
