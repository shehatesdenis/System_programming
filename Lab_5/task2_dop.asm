format ELF64
public _start

date_line db '0000-00-00 00:00:00 UTC', 10
month_days db 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31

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
    mov eax, 77
    mov rdi, r13
    xor esi, esi
    syscall
    test rax, rax
    js .close_both_failure

    add rsp, 144

.get_time:
    mov eax, 201
    xor edi, edi
    syscall
    test rax, rax
    js .close_both_failure
    xor edx, edx
    mov ecx, 86400
    div rcx
    mov rbx, rax
    mov r15, rdx
    mov ebp, 1970

.year_loop:
    cmp ebp, 10000
    je .close_both_failure
    mov r8d, 365
    mov eax, ebp
    xor edx, edx
    mov ecx, 4
    div ecx
    test edx, edx
    jnz .year_length
    mov eax, ebp
    xor edx, edx
    mov ecx, 100
    div ecx
    test edx, edx
    jnz .leap_year
    mov eax, ebp
    xor edx, edx
    mov ecx, 400
    div ecx
    test edx, edx
    jnz .year_length
.leap_year:
    inc r8d
.year_length:
    cmp rbx, r8
    jb .find_month
    sub rbx, r8
    inc ebp
    jmp .year_loop

.find_month:
    xor r9d, r9d
.month_loop:
    movzx r10d, byte [month_days + r9]
    cmp r9d, 1
    jne .month_length
    cmp r8d, 366
    jne .month_length
    inc r10d
.month_length:
    cmp rbx, r10
    jb .format_date
    sub rbx, r10
    inc r9d
    jmp .month_loop

.format_date:
    mov eax, ebp
    mov ecx, 4
    lea rdi, [date_line]
    call write_digits
    lea eax, [r9d + 1]
    mov ecx, 2
    lea rdi, [date_line + 5]
    call write_digits
    lea eax, [ebx + 1]
    mov ecx, 2
    lea rdi, [date_line + 8]
    call write_digits

    mov rax, r15
    xor edx, edx
    mov ecx, 3600
    div rcx
    mov r15, rdx
    mov ecx, 2
    lea rdi, [date_line + 11]
    call write_digits
    mov rax, r15
    xor edx, edx
    mov ecx, 60
    div rcx
    mov r15, rdx
    mov ecx, 2
    lea rdi, [date_line + 14]
    call write_digits
    mov rax, r15
    mov ecx, 2
    lea rdi, [date_line + 17]
    call write_digits

    mov eax, 1
    mov rdi, r13
    lea rsi, [date_line]
    mov edx, 24
    syscall
    cmp rax, 24
    jne .close_both_failure
    xor ebx, ebx

.read_loop:
    xor eax, eax
    mov rdi, r12
    lea rsi, [date_line]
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
    lea rsi, [date_line]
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

write_digits:
    add rdi, rcx
    mov esi, 10
.digit:
    xor edx, edx
    div esi
    add dl, '0'
    dec rdi
    mov [rdi], dl
    loop .digit
    ret
