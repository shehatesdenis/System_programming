format ELF64
public main

extrn setlocale
extrn mbtowc
extrn puts
extrn initscr
extrn endwin
extrn cbreak
extrn noecho
extrn curs_set
extrn start_color
extrn init_pair
extrn scrollok
extrn wattrset
extrn waddnwstr
extrn wrefresh
extrn wgetch

main:
    push rbp
    mov rbp, rsp
    push r12
    push r13
    push r14
    push r15
    sub rsp, 32

    cmp edi, 2
    jne .usage
    mov eax, 2                  ; open(argv[1], O_RDONLY)
    mov rdi, [rsi + 8]
    xor esi, esi
    syscall
    test rax, rax
    js .error
    mov r12d, eax

    mov eax, 8                  ; lseek(fd, 0, SEEK_END)
    mov edi, r12d
    xor esi, esi
    mov edx, 2
    syscall
    test rax, rax
    js .close_error
    jz .empty
    mov r13, rax

    mov eax, 8                  ; lseek(fd, 0, SEEK_SET)
    xor edx, edx
    syscall
    test rax, rax
    js .close_error

    mov eax, 9                  ; mmap(NULL, size, RW, PRIVATE | ANONYMOUS, -1, 0)
    xor edi, edi
    mov rsi, r13
    mov edx, 3
    mov r10d, 0x22
    mov r8, -1
    xor r9d, r9d
    syscall
    test rax, rax
    js .close_error
    mov r14, rax
    mov [rsp + 8], r13
    mov r15, r14

.read:
    xor eax, eax
    mov edi, r12d
    mov rsi, r15
    mov rdx, r13
    syscall
    cmp rax, -4
    je .read
    test rax, rax
    js .read_error
    jz .loaded
    add r15, rax
    sub r13, rax
    jnz .read

.loaded:
    call close_file
    mov r13, r15
    sub r13, r14
    mov r15, r14

    xor edi, edi                ; LC_CTYPE
    mov rsi, locale_name
    call setlocale
    call initscr
    mov r12, rax
    call cbreak
    call noecho
    xor edi, edi
    call curs_set
    call start_color
    test eax, eax
    js .color_error

    mov dword [rsp + 16], 1
.color:
    mov edi, [rsp + 16]
    mov esi, edi                ; red, green, yellow, blue, magenta
    xor edx, edx                ; black background
    call init_pair
    test eax, eax
    js .color_error
    inc dword [rsp + 16]
    cmp dword [rsp + 16], 6
    jb .color

    mov rdi, r12
    mov esi, 1
    call scrollok
    mov dword [rsp + 16], 1

.next:
    test r13, r13
    jz .finish
    mov dword [rsp + 4], 0
    mov rdi, rsp
    mov rsi, r15
    mov rdx, r13
    call mbtowc
    test eax, eax
    jg .character
    mov dword [rsp], 63         ; replace an invalid byte with '?'
    mov eax, 1

.character:
    add r15, rax
    sub r13, rax
    mov rdi, r12
    mov esi, [rsp + 16]
    shl esi, 8
    call wattrset
    mov rdi, r12
    mov rsi, rsp
    mov edx, 1
    call waddnwstr
    mov rdi, r12
    call wrefresh
    inc dword [rsp + 16]
    cmp dword [rsp + 16], 6
    jb .next
    mov dword [rsp + 16], 1
    jmp .next

.finish:
    mov rdi, r12
    call wgetch
    call endwin
    call unmap_file
    xor eax, eax
    jmp .return

.empty:
    call close_file
    xor eax, eax
    jmp .return

.color_error:
    call endwin
    call unmap_file
    mov rdi, color_msg
    jmp .message

.read_error:
    call unmap_file
.close_error:
    call close_file
.error:
    mov rdi, file_msg
    jmp .message

.usage:
    mov rdi, usage_msg
.message:
    call puts
    mov eax, 1

.return:
    add rsp, 32
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    ret

close_file:
    mov eax, 3
    mov edi, r12d
    syscall
    ret

unmap_file:
    mov eax, 11
    mov rdi, r14
    mov rsi, [rsp + 16]
    syscall
    ret

locale_name db 0
usage_msg db 'Usage: ./task1 input.txt', 0
file_msg db 'Could not read the file', 0
color_msg db 'Terminal colors are unavailable', 0
