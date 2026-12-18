format ELF64
public _start

KDMKTONE = 0x4B30
DURATION = 120
LEFT_TONE = (DURATION shl 16) + 1193180 / 440
RIGHT_TONE = (DURATION shl 16) + 1193180 / 880

target rb 1
byte_read rb 1
warned db 0
pause_time dq 0, (DURATION + 30) * 1000000
left_msg db 'k-1: 440 Hz', 10
left_len = $ - left_msg
right_msg db 'k+1: 880 Hz', 10
right_len = $ - right_msg
events_root db 'Lab_7/.beep-events', 0
events_local db '.beep-events', 0
left_event db 'L'
right_event db 'R'
warning db 'PC speaker unavailable. On Mac run: python3 Lab_7/play_beeps.py', 10
warning_len = $ - warning
error_msg db 'Usage: task2 input k m symbol (k inside file, symbol one byte or space)', 10
error_len = $ - error_msg

_start:
    cmp qword [rsp], 5
    jne failure
    mov rsi, [rsp + 24]
    call parse_number
    test rax, rax
    jle failure
    mov r13, rax
    mov rsi, [rsp + 32]
    call parse_number
    test rax, rax
    js failure
    mov r14, rax
    mov rsi, [rsp + 40]
    mov al, [rsi]
    test al, al
    jz failure
    cmp byte [rsi + 1], 0
    je .save_symbol
    cmp dword [rsi], 'spac'
    jne failure
    cmp word [rsi + 4], 'e'
    jne failure
    mov al, ' '
.save_symbol:
    mov [target], al

    mov eax, 2
    mov rdi, [rsp + 16]
    xor esi, esi
    syscall
    test rax, rax
    js failure
    mov r12, rax

    mov eax, 8
    mov rdi, r12
    xor esi, esi
    mov edx, 2
    syscall
    cmp rax, r13
    jl failure
    mov rbp, rax
    sub rbp, r13
    dec r13
    cmp r14, r13
    jbe .start
    cmp r14, rbp
    jbe .start
    mov r14, r13
    cmp r14, rbp
    cmovb r14, rbp

.start:
    mov ebx, 1
.next:
    cmp rbx, r14
    ja .done
    cmp rbx, r13
    ja .right
    mov rsi, r13
    sub rsi, rbx
    call read_at
    jne .right
    mov r15d, LEFT_TONE
    mov rsi, left_msg
    mov edx, left_len
    call beep

.right:
    cmp rbx, rbp
    ja .advance
    lea rsi, [r13 + rbx]
    call read_at
    jne .advance
    mov r15d, RIGHT_TONE
    mov rsi, right_msg
    mov edx, right_len
    call beep

.advance:
    inc rbx
    jmp .next
.done:
    xor edi, edi
    jmp exit

read_at:
    mov eax, 17
    mov rdi, r12
    mov r10, rsi
    mov rsi, byte_read
    mov edx, 1
    syscall
    cmp rax, 1
    jne failure
    mov al, [byte_read]
    cmp al, [target]
    ret

beep:
    mov eax, 1
    mov edi, 1
    syscall

    mov eax, 16
    xor edi, edi
    mov esi, KDMKTONE
    mov edx, r15d
    syscall
    test rax, rax
    jns .pause
    mov rdi, events_root
    call open_events
    test rax, rax
    jns .send_event
    mov rdi, events_local
    call open_events
    test rax, rax
    js .unavailable

.send_event:
    mov rdi, rax
    mov rsi, left_event
    cmp r15d, LEFT_TONE
    je .write_event
    mov rsi, right_event
.write_event:
    mov eax, 1
    mov edx, 1
    syscall
    mov r8, rax
    mov eax, 3
    syscall
    cmp r8, 1
    jne .unavailable

.pause:
    mov eax, 35
    mov rdi, pause_time
    xor esi, esi
    syscall
    ret

.unavailable:
    cmp byte [warned], 0
    jne .done
    mov byte [warned], 1
    mov eax, 1
    mov edi, 2
    mov rsi, warning
    mov edx, warning_len
    syscall
.done:
    ret

open_events:
    mov eax, 2
    mov esi, 0x20C01
    syscall
    ret

parse_number:
    xor eax, eax
    cmp byte [rsi], 0
    je .invalid
.next:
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
    jne .next
    ret
.invalid:
    mov rax, -1
    ret

failure:
    mov eax, 1
    mov edi, 2
    mov rsi, error_msg
    mov edx, error_len
    syscall
    mov edi, 1
exit:
    mov eax, 60
    syscall
