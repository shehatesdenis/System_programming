format ELF64
public _start

section '.data' writable
    N = 45
    M = 5
    K = 9

    buf rb N
    nl db 10

section '.text' executable
_start:
    lea rdi,[buf]
    mov al,'!'
    mov rcx,N

.fill:
    mov [rdi],al
    inc rdi
    loop .fill

    lea r12,[buf]
    mov r13,K

.row:
    mov r14,M

.col:
    mov eax,1
    mov edi,1
    mov rsi,r12
    mov edx,1
    syscall

    inc r12
    dec r14
    jnz .col

    mov eax,1
    mov edi,1
    lea rsi,[nl]
    mov edx,1
    syscall

    dec r13
    jnz .row

    mov eax,60
    xor edi,edi
    syscall
