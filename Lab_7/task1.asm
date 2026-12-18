format ELF64
public _start

LINE_SIZE = 4096

path2 db 'Lab_5/task2', 0
path5 db 'Lab_5/task5', 0
path6 db 'Lab_6/task', 0
parent_path2 db '../Lab_5/task2', 0
parent_path5 db '../Lab_5/task5', 0
parent_path6 db '../Lab_6/task', 0
beep_path db 'Lab_7/task2_beep.out', 0
batch_path db '/bin/bash', 0
batch_option db '-c', 0
batch_command db 'set -o pipefail; [ -x "$1" ] || set -- ./task2_beep.out "${@:2}"; '
              db 'if [ -z "$6" ]; then exec "$1" "$2" "$3" "$4" "$5"; fi; '
              db 'if [ "$2" -ef "$6" ]; then echo "Input and output must be different files" >&2; exit 1; fi; '
              db '"$1" "$2" "$3" "$4" "$5" 2>&1 | /usr/bin/tee -- "$6"', 0
batch_name db 'task2', 0
batch_args dq batch_path, batch_option, batch_command, batch_name, beep_path
           rq 4
           dq output_name, 0
usage db 'Commands: task2 input output k | task2 input k m symbol', 10
      db '          task5 input output k m | task5 output.txt | task | start | exit | Ctrl+C', 10
usage_len = $ - usage
prompt db '> '
queued db 'Queued. Type start to run.', 10
queued_len = $ - queued
invalid db 'Invalid command or arguments', 10
invalid_len = $ - invalid
launch_error db 'Could not start the program', 10
launch_error_len = $ - launch_error
missing_task db 'Set task2 parameters before start', 10
missing_task_len = $ - missing_task
running db 'Already running', 10
running_len = $ - running
events_root db 'Lab_7/.beep-events', 0
events_local db '.beep-events', 0
stop_event db 'C'
started db 0
interrupted db 0
interrupt_action dq on_interrupt, 0x04000000, signal_return, 0

line rb LINE_SIZE
arguments rq 6
beep_line rb LINE_SIZE
output_name rb LINE_SIZE
input_byte rb 1

_start:
    mov rax, [rsp]
    lea r15, [rsp + rax*8 + 16]
    xor ebp, ebp
    mov eax, 13
    mov edi, 2
    mov rsi, interrupt_action
    xor edx, edx
    mov r10d, 8
    syscall
    test rax, rax
    js .failure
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
    cmp byte [interrupted], 0
    jne .finish
    xor eax, eax
    xor edi, edi
    mov rsi, input_byte
    mov edx, 1
    syscall
    cmp byte [interrupted], 0
    jne .finish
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
    jmp .finish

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
    cmp dword [rsi], 'star'
    je .start_command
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
    cmp ecx, 2
    je .record
    cmp ecx, 5
    jne .bad_command
    mov r12, path5
    mov r13, parent_path5
    jmp .launch

.lab5_task2:
    cmp ecx, 5
    je .beep
    cmp ecx, 4
    jne .bad_command
    mov r12, path2
    mov r13, parent_path2
    jmp .launch

.beep:
    mov rsi, line
    mov rdi, beep_line
    lea ecx, [ebx + 1]
    rep movsb
    xor ecx, ecx
.save_arguments:
    mov rax, [arguments + 8 + rcx*8]
    add rax, beep_line - line
    mov [batch_args + 40 + rcx*8], rax
    inc ecx
    cmp ecx, 4
    jb .save_arguments
    jmp .queued

.record:
    mov rsi, [arguments + 8]
    mov rdi, output_name
    lea rcx, [line + rbx + 1]
    sub rcx, rsi
    rep movsb

.queued:
    mov edi, 1
    mov rsi, queued
    mov edx, queued_len
    call write_message
    jmp .next_command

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
    cmp byte [interrupted], 0
    jne .finish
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
    mov rsi, arguments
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
    jne .bad_command
    jmp .finish

.bad_command:
    mov edi, 2
    mov rsi, invalid
    mov edx, invalid_len
    call write_message
    jmp .next_command

.start_command:
    cmp word [rsi + 4], 't'
    jne .bad_command
    cmp ecx, 1
    jne .bad_command
    call reap_children
    test rbp, rbp
    jnz .already_running
    cmp qword [batch_args + 40], 0
    je .missing_task

    mov eax, 57
    syscall
    test rax, rax
    js .start_error
    jz .batch_child
    mov rbp, rax
    mov byte [started], 1
    mov rdi, rax
    mov rsi, rax
    mov eax, 109
    syscall
    jmp .next_command

.batch_child:
    mov eax, 109
    xor edi, edi
    xor esi, esi
    syscall
    test rax, rax
    js .child_error
    mov rdi, batch_path
    mov rsi, batch_args
    call exec_program
    jmp .child_error

.already_running:
    mov edi, 2
    mov rsi, running
    mov edx, running_len
    call write_message
    jmp .next_command

.missing_task:
    mov edi, 2
    mov rsi, missing_task
    mov edx, missing_task_len
    call write_message
    jmp .next_command

.finish:
    test rbp, rbp
    jz .stop_audio
    mov rdi, rbp
    neg rdi
    mov esi, 9
    mov eax, 62
    syscall

.wait_batch:
    mov eax, 61
    mov rdi, rbp
    xor esi, esi
    xor edx, edx
    xor r10d, r10d
    syscall
    cmp rax, -4
    je .wait_batch

.stop_audio:
    cmp byte [started], 0
    je .wait_children
    call cancel_audio

.wait_children:
    mov eax, 61
    mov rdi, -1
    xor esi, esi
    xor edx, edx
    xor r10d, r10d
    syscall
    test rax, rax
    jg .wait_children
    cmp rax, -4
    je .wait_children
    xor edi, edi
    jmp exit

.failure:
    mov edi, 1
exit:
    mov eax, 60
    syscall

exec_program:
    mov eax, 59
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
    jle .done
    cmp rax, rbp
    jne reap_children
    xor ebp, ebp
    jmp reap_children
.done:
    ret

cancel_audio:
    mov eax, 16
    xor edi, edi
    mov esi, 0x4B30
    xor edx, edx
    syscall

    mov rdi, events_root
    call open_events
    test rax, rax
    jns .send
    mov rdi, events_local
    call open_events
    test rax, rax
    js .done
.send:
    mov rdi, rax
    mov rsi, stop_event
    mov edx, 1
    call write_message
    mov eax, 3
    syscall
.done:
    ret

open_events:
    mov eax, 2
    mov esi, 0x20C01
    syscall
    ret

on_interrupt:
    mov byte [interrupted], 1
    mov eax, 3
    xor edi, edi
    syscall
    ret

signal_return:
    mov eax, 15
    syscall
