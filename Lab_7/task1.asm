format ELF64
public _start

LINE_SIZE = 4096

path2 db 'Lab_5/task2', 0
path5 db 'Lab_5/task5', 0
path6 db 'Lab_6/task', 0
parent_path2 db '../Lab_5/task2', 0
parent_path5 db '../Lab_5/task5', 0
parent_path6 db '../Lab_6/task', 0
usage db 'Commands: task2 input output k | task5 input output k m | task | exit', 10
usage_len = $ - usage
prompt db '> '
invalid db 'Invalid command or arguments', 10
invalid_len = $ - invalid
launch_error db 'Could not start the program', 10
launch_error_len = $ - launch_error

line rb LINE_SIZE
arguments rq 6
input_byte rb 1

_start:
    mov rax, [rsp]
    lea r15, [rsp + rax*8 + 16]
    mov edi, 1
    mov rsi, usage
    mov edx, usage_len
    call write_message

.next_command:
    call reap_children
    mov edi, 1
    mov rsi, prompt
    mov edx, 2
    call write_message
    xor ebx, ebx

.read_line:
    xor eax, eax
    xor edi, edi
    mov rsi, input_byte
    mov edx, 1
    syscall
    cmp rax, -4
    je .read_line
    test rax, rax
    js .failure
    jz .end_input
    cmp byte [input_byte], 10
    je .parse
    cmp ebx, LINE_SIZE - 1
    jae .read_line
    mov al, [input_byte]
    mov [line + rbx], al
    inc ebx
    jmp .read_line

.end_input:
    test ebx, ebx
    jz .finish

.parse:
    cmp ebx, LINE_SIZE - 1
    jae .bad_command
    mov byte [line + rbx], 0
    mov rsi, line
    xor ecx, ecx

.skip_spaces:
    cmp byte [rsi], 0
    je .ready
    cmp byte [rsi], ' '
    ja .word
    inc rsi
    jmp .skip_spaces

.word:
    cmp ecx, 5
    jae .bad_command
    mov [arguments + rcx*8], rsi
    inc ecx

.scan_word:
    inc rsi
    cmp byte [rsi], 0
    je .ready
    cmp byte [rsi], ' '
    ja .scan_word
    mov byte [rsi], 0
    inc rsi
    jmp .skip_spaces

.ready:
    mov qword [arguments + rcx*8], 0
    test ecx, ecx
    jz .next_command
    mov rsi, [arguments]
    cmp dword [rsi], 'exit'
    je .exit_command
    cmp dword [rsi], 'task'
    jne .bad_command
    xor r14d, r14d
    cmp byte [rsi + 4], 0
    je .lab6
    cmp byte [rsi + 5], 0
    jne .bad_command
    cmp byte [rsi + 4], '2'
    je .lab5_task2
    cmp byte [rsi + 4], '5'
    jne .bad_command
    cmp ecx, 5
    jne .bad_command
    mov r12, path5
    mov r13, parent_path5
    jmp .launch

.lab5_task2:
    cmp ecx, 4
    jne .bad_command
    mov r12, path2
    mov r13, parent_path2
    jmp .launch

.lab6:
    cmp ecx, 1
    jne .bad_command
    mov r12, path6
    mov r13, parent_path6
    mov r14d, 1

.launch:
    mov eax, 57
    syscall
    test rax, rax
    js .start_error
    jz .child
    test r14d, r14d
    jz .next_command
    mov rdi, rax

.wait_foreground:
    mov eax, 61
    xor esi, esi
    xor edx, edx
    xor r10d, r10d
    syscall
    cmp rax, -4
    je .wait_foreground
    jmp .next_command

.child:
    mov rdi, r12
    call exec_program
    cmp rax, -2
    jne .child_error
    mov rdi, r13
    call exec_program

.child_error:
    mov edi, 2
    mov rsi, launch_error
    mov edx, launch_error_len
    call write_message
    mov edi, 127
    jmp exit

.start_error:
    mov edi, 2
    mov rsi, launch_error
    mov edx, launch_error_len
    call write_message
    jmp .next_command

.exit_command:
    cmp byte [rsi + 4], 0
    jne .bad_command
    cmp ecx, 1
    je .finish

.bad_command:
    mov edi, 2
    mov rsi, invalid
    mov edx, invalid_len
    call write_message
    jmp .next_command

.finish:
    mov eax, 61
    mov rdi, -1
    xor esi, esi
    xor edx, edx
    xor r10d, r10d
    syscall
    test rax, rax
    jg .finish
    cmp rax, -4
    je .finish
    xor edi, edi
    jmp exit

.failure:
    mov edi, 1
exit:
    mov eax, 60
    syscall

exec_program:
    mov eax, 59
    mov rsi, arguments
    mov rdx, r15
    syscall
    ret

write_message:
    mov eax, 1
    syscall
    ret

reap_children:
    mov eax, 61
    mov rdi, -1
    xor esi, esi
    mov edx, 1
    xor r10d, r10d
    syscall
    test rax, rax
    jg reap_children
    ret
