format ELF64
public _start

_start:
    cmp qword [rsp], 2
    jne usage
    mov rsi, [rsp + 16]
    xor r12d, r12d

.parse:
    movzx eax, byte [rsi]
    test eax, eax
    jz .allocate
    sub eax, '0'
    cmp eax, 9
    ja usage
    imul r12, 10
    add r12, rax
    cmp r12, 0x7fffffff
    ja usage
    inc rsi
    jmp .parse

.allocate:
    test r12, r12
    jz usage
    mov eax, 9                  ; mmap: two stacks followed by the array
    xor edi, edi
    lea rsi, [r12*8 + 8192]
    mov edx, 3
    mov r10d, 0x22
    mov r8, -1
    xor r9d, r9d
    syscall
    test rax, rax
    js failure
    lea r13, [rax + 8192]
    mov rcx, r12
    xor ebx, ebx

.fill:
    mov [r13 + rbx*8], rcx
    inc rbx
    loop .fill

    xor ebx, ebx
    lea r14, [r13 - 4096]

.clone:
    mov eax, 56                 ; clone(CLONE_VM | SIGCHLD, child_stack, ...)
    mov edi, 0x111
    mov rsi, r14
    xor edx, edx
    xor r10d, r10d
    xor r8d, r8d
    syscall
    test rax, rax
    jz child
    js .clone_error
    add r14, 4096
    inc ebx
    cmp ebx, 2
    jb .clone
    xor r15d, r15d
    jmp .wait

.clone_error:
    mov r15d, 1

.wait:
    test ebx, ebx
    jz .done
    mov eax, 61                 ; wait4(-1, &status, 0, NULL)
    mov rdi, -1
    lea rsi, [rsp - 4]
    xor edx, edx
    xor r10d, r10d
    syscall
    cmp rax, -4
    je .wait
    test rax, rax
    js failure
    cmp dword [rsp - 4], 0
    cmovne r15d, ebx
    dec ebx
    jmp .wait

.done:
    test r15d, r15d
    jnz failure

.print:
    mov rax, [r13 + rbx*8]
    mov rsi, rsp
    dec rsi
    mov byte [rsi], ' '
    inc rbx
    cmp rbx, r12
    jne .digits
    mov byte [rsi], 10

.digits:
    mov ecx, 10
.convert:
    xor edx, edx
    div rcx
    add dl, '0'
    dec rsi
    mov [rsi], dl
    test rax, rax
    jnz .convert

    mov rdx, rsp
    sub rdx, rsi
    mov eax, 1
    mov edi, 1
    syscall
    cmp rax, rdx
    jne failure
    cmp rbx, r12
    jb .print
    xor edi, edi
    jmp exit

child:
    test ebx, ebx
    jnz .even
    mov ecx, 3

.odd:
    cmp rbx, r12
    jae .done
    mov rax, [r13 + rbx*8]
    xor edx, edx
    div rcx
    test edx, edx
    jnz .next_odd
    mov qword [r13 + rbx*8], 0
.next_odd:
    add rbx, 2
    jmp .odd

.even:
    cmp rbx, r12
    jae .done
    shl qword [r13 + rbx*8], 1
    add rbx, 2
    jmp .even

.done:
    xor edi, edi
    jmp exit

usage:
    mov rsi, usage_msg
    mov edx, usage_len
    jmp error
failure:
    mov rsi, failure_msg
    mov edx, failure_len
error:
    mov eax, 1
    mov edi, 2
    syscall
    mov edi, 1
exit:
    mov eax, 60
    syscall

usage_msg db 'Usage: ./task2 N (1..2147483647)', 10
usage_len = $ - usage_msg
failure_msg db 'Could not complete the computation', 10
failure_len = $ - failure_msg
