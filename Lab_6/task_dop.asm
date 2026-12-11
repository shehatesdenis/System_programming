format ELF64

public main
extrn initscr
extrn endwin
extrn cbreak
extrn noecho
extrn curs_set
extrn start_color
extrn init_pair
extrn getmaxy
extrn getmaxx
extrn wbkgd
extrn wmove
extrn mvwaddch
extrn wrefresh
extrn wtimeout
extrn wgetch
extrn napms

COLOR_BLACK = 0
COLOR_RED = 1
COLOR_WHITE = 7
KEY_RESIZE = 410
NORMAL_DELAY = 35
FAST_DELAY = 8

section '.data' writeable
window dq 0
row dd 0
column dd 0
color_pair dd 1
delay_ms dd NORMAL_DELAY

section '.text' executable
main:
    push rbp
    mov rbp, rsp
    push r12
    push r13
    push r14
    push r15

    call initscr
    mov [window], rax
    call cbreak
    call noecho
    mov edi, 1
    call curs_set

    call start_color
    test eax, eax
    js .color_error
    mov edi, 1
    mov esi, COLOR_WHITE
    mov edx, COLOR_RED
    call init_pair
    test eax, eax
    js .color_error
    mov edi, 2
    mov esi, COLOR_WHITE
    mov edx, COLOR_BLACK
    call init_pair
    test eax, eax
    js .color_error

.resize:
    mov rdi, [window]
    mov esi, (2 shl 8) or ' '
    call wbkgd
    call erase_window

.restart:
    xor r12d, r12d
    xor r14d, r14d
    mov rdi, [window]
    call getmaxy
    lea r13d, [eax - 1]
    mov rdi, [window]
    call getmaxx
    lea r15d, [eax - 1]
    mov [row], r12d
    mov [column], r14d

.down:
    call paint_cell
    test eax, eax
    jnz .handle_key
    inc [row]
    cmp [row], r13d
    jle .down
    dec [row]
    inc r14d
    cmp r14d, r15d
    jg .next_color
    mov [column], r14d

.right:
    call paint_cell
    test eax, eax
    jnz .handle_key
    inc [column]
    cmp [column], r15d
    jle .right
    dec [column]
    dec r13d
    cmp r13d, r12d
    jl .next_color
    mov [row], r13d

.up:
    call paint_cell
    test eax, eax
    jnz .handle_key
    dec [row]
    cmp [row], r12d
    jge .up
    inc [row]
    dec r15d
    cmp r15d, r14d
    jl .next_color
    mov [column], r15d

.left:
    call paint_cell
    test eax, eax
    jnz .handle_key
    dec [column]
    cmp [column], r14d
    jge .left
    inc [column]
    inc r12d
    cmp r12d, r13d
    jg .next_color
    mov [row], r12d
    jmp .down

.next_color:
    xor [color_pair], 3
    jmp .restart

.handle_key:
    cmp eax, KEY_RESIZE
    je .resize
    call endwin
    xor eax, eax
    jmp .return

.color_error:
    call endwin
    mov eax, 1

.return:
    pop r15
    pop r14
    pop r13
    pop r12
    pop rbp
    ret


erase_window:
    push r12
    push r13
    push r14
    push r15
    sub rsp, 8
    mov rdi, [window]
    call getmaxy
    mov r14d, eax
    mov rdi, [window]
    call getmaxx
    mov r15d, eax
    xor r12d, r12d
.row:
    cmp r12d, r14d
    jge .finish
    xor r13d, r13d
.column:
    cmp r13d, r15d
    jge .next_row
    mov rdi, [window]
    mov esi, r12d
    mov edx, r13d
    mov ecx, (2 shl 8) or ' '
    call mvwaddch
    inc r13d
    jmp .column
.next_row:
    inc r12d
    jmp .row
.finish:
    mov rdi, [window]
    xor esi, esi
    xor edx, edx
    call wmove
    add rsp, 8
    pop r15
    pop r14
    pop r13
    pop r12
    ret

paint_cell:
    sub rsp, 8
    mov rdi, [window]
    mov esi, [row]
    mov edx, [column]
    mov ecx, [color_pair]
    shl ecx, 8
    or ecx, ' '
    call mvwaddch
    mov rdi, [window]
    mov esi, [row]
    mov edx, [column]
    call wmove
    mov rdi, [window]
    call wrefresh
    mov rdi, [window]
    xor esi, esi
    call wtimeout
    mov rdi, [window]
    call wgetch
    cmp eax, 'l'
    je .return
    cmp eax, KEY_RESIZE
    je .return
    cmp eax, 'p'
    jne .continue
    xor [delay_ms], NORMAL_DELAY xor FAST_DELAY
.continue:
    mov edi, [delay_ms]
    call napms
    xor eax, eax
.return:
    add rsp, 8
    ret

section '.note.GNU-stack'
