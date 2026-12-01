format ELF64
public _start

section '.data' writable
    string db 'ywSzWnIvoXjsEqgFRwuyZYQwUGXWv'
    len = $ - string
    newline db 0x0A
    tmp rb 1

section '.text' executable
_start:
    mov rcx, len - 1

loop_rev:
    push rcx
    mov al, [string + rcx]
    mov [tmp], al
    mov rsi, tmp
    mov rax, 1
    mov rdi, 1
    mov rdx, 1
    syscall
    pop rcx

    loop loop_rev

    mov rax, 1
    mov rdi, 1
    mov rsi, newline
    mov rdx, 1
    syscall

    mov rax, 60
    xor rdi, rdi
    syscall
