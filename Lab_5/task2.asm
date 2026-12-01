format ELF64
public _start

section '.bss' writable
    buffer rb 1

section '.text' executable
_start:
    cmp qword [rsp], 4
    jne .failure

    mov rsi, [rsp + 32]
    call parse_nonnegative
    test rax, rax
    jle .failure
    mov r14, rax

    mov eax, 2
    mov rdi, [rsp + 16]
    xor esi, esi
    syscall
    test rax, rax
    js .failure
    mov r12, rax

    mov eax, 2
    mov rdi, [rsp + 24]
    mov esi, 65
    mov edx, 420
    syscall
    test rax, rax
    js .close_input_failure
    mov r13, rax

    sub rsp, 144
    mov eax, 5
    mov rdi, r12
    mov rsi, rsp
    syscall
    test rax, rax
    js .close_both_failure
    mov r8, [rsp]
    mov r9, [rsp + 8]
    mov eax, 5
    mov rdi, r13
    mov rsi, rsp
    syscall
    test rax, rax
    js .close_both_failure
    cmp r8, [rsp]
    jne .truncate
    cmp r9, [rsp + 8]
    je .close_both_failure
.truncate:
    add rsp, 144
    mov eax, 77
    mov rdi, r13
    xor esi, esi
    syscall
    test rax, rax
    js .close_both_failure

    xor ebx, ebx

.read_loop:
    xor eax, eax
    mov rdi, r12
    lea rsi, [buffer]
    mov edx, 1
    syscall
    test rax, rax
    js .close_both_failure
    jz .success

    inc rbx
    cmp rbx, r14
    jne .read_loop

    mov eax, 1
    mov rdi, r13
    lea rsi, [buffer]
    mov edx, 1
    syscall
    cmp rax, 1
    jne .close_both_failure
    xor ebx, ebx
    jmp .read_loop

.success:
    xor ebx, ebx
    mov eax, 3
    mov rdi, r12
    syscall
    test rax, rax
    jns .close_output
    mov ebx, 1
.close_output:
    mov eax, 3
    mov rdi, r13
    syscall
    test rax, rax
    jns .closed
    mov ebx, 1
.closed:
    mov edi, ebx
    jmp .exit

.close_both_failure:
    mov eax, 3
    mov rdi, r13
    syscall
.close_input_failure:
    mov eax, 3
    mov rdi, r12
    syscall
.failure:
    mov edi, 1
.exit:
    mov eax, 60
    syscall

parse_nonnegative:
    xor eax, eax
    cmp byte [rsi], 0
    je .invalid

.digits:
    movzx edx, byte [rsi]
    sub edx, '0'
    cmp edx, 9
    ja .invalid
    imul rax, 10
    jo .invalid
    add rax, rdx
    jo .invalid
    inc rsi
    cmp byte [rsi], 0
    jne .digits
    ret

.invalid:
    mov rax, -1
    ret
