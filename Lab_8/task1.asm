
format ELF64
public main
extrn inet_pton

section '.data' writable
address dw 2, 6F98h
        dd 0
        dq 0
reuse dd 1
board db '1 2 3',10,'4 5 6',10,'7 8 9',10
lines db 0,1,2,3,4,5,6,7,8,0,3,6,1,4,7,2,5,8,0,4,8,2,4,6
turn db 'X'
role db 'X'
usage db 'Usage: task1.out server | task1.out client IPv4',10
usage_len = $-usage
waiting db 'Waiting on TCP port 39023; server=X, client=O',10
waiting_len = $-waiting
prompt db 'Your move (1..9):',10
prompt_len = $-prompt
invalid db 'Invalid move; enter one free cell number.',10
invalid_len = $-invalid
failure db 'Input ended, peer disconnected, or network/protocol error.',10
failure_len = $-failure
won db 'Winner: '
winner db 'X',10
won_len = $-won
drawn db 'Draw',10
drawn_len = $-drawn

section '.bss' writable
byte_buf rb 1
move rb 1
count rb 1

section '.text' executable
main:
    push rbp
    mov rbp,rsp
    cmp edi,2
    jb bad_args
    mov rax,[rsi+8]
    cmp byte [rax],'s'
    je server_args
    cmp byte [rax],'c'
    jne bad_args
    cmp edi,3
    jne bad_args
    mov rax,[rsi+8]
    cmp dword [rax],'clie'
    jne bad_args
    cmp word [rax+4],'nt'
    jne bad_args
    cmp byte [rax+6],0
    jne bad_args
    mov rsi,[rsi+16]
    mov edi,2
    mov edx,address+4
    call inet_pton
    cmp eax,1
    jne bad_args
    mov byte [role],'O'
    jmp make_socket
server_args:
    cmp edi,2
    jne bad_args
    cmp dword [rax],'serv'
    jne bad_args
    cmp word [rax+4],'er'
    jne bad_args
    cmp byte [rax+6],0
    jne bad_args
make_socket:
    mov eax,41
    mov edi,2
    mov esi,1
    xor edx,edx
    syscall
    test rax,rax
    js error
    mov r12,rax
    cmp byte [role],'O'
    je client
    mov eax,54
    mov rdi,r12
    mov esi,1
    mov edx,2
    mov r10,reuse
    mov r8d,4
    syscall
    test rax,rax
    js error
    mov eax,49
    mov rdi,r12
    mov esi,address
    mov edx,16
    syscall
    test rax,rax
    js error
    mov eax,50
    mov rdi,r12
    mov esi,1
    syscall
    test rax,rax
    js error
    mov esi,waiting
    mov edx,waiting_len
    call print
accept_peer:
    mov eax,43
    mov rdi,r12
    xor esi,esi
    xor edx,edx
    syscall
    cmp rax,-4
    je accept_peer
    test rax,rax
    js error
    mov r13,rax
    mov eax,3
    mov rdi,r12
    syscall
    mov r12,r13
    jmp show
client:
    mov eax,42
    mov rdi,r12
    mov esi,address
    mov edx,16
    syscall
    test rax,rax
    js error
show:
    mov esi,board
    mov edx,18
    call print
next_move:
    mov al,[role]
    cmp al,[turn]
    jne peer_move
local_move:
    mov esi,prompt
    mov edx,prompt_len
    call print
    xor r14d,r14d
read_line:
    xor edi,edi
    call read_byte
    mov al,[byte_buf]
    cmp al,10
    je line_done
    cmp r14,2
    jae read_line
    inc r14
    mov [move],al
    jmp read_line
line_done:
    cmp r14,1
    jne invalid_move
    call validate
    jc invalid_move
send_move:
    mov eax,44
    mov rdi,r12
    mov esi,move
    mov edx,1
    mov r10d,4000h
    xor r8d,r8d
    xor r9d,r9d
    syscall
    cmp rax,-4
    je send_move
    cmp rax,1
    jne error
    jmp apply
invalid_move:
    mov esi,invalid
    mov edx,invalid_len
    call print
    jmp local_move
peer_move:
    mov rdi,r12
    call read_byte
    mov al,[byte_buf]
    mov [move],al
    call validate
    jc error
apply:
    movzx ebx,byte [move]
    sub ebx,'1'
    mov al,[turn]
    mov [board+rbx*2],al
    inc byte [count]
    mov esi,board
    mov edx,18
    call print
    mov esi,lines
    mov ecx,8
check_win:
    movzx ebx,byte [rsi]
    mov al,[board+rbx*2]
    movzx ebx,byte [rsi+1]
    cmp al,[board+rbx*2]
    jne another_line
    movzx ebx,byte [rsi+2]
    cmp al,[board+rbx*2]
    je win
another_line:
    add rsi,3
    loop check_win
    cmp byte [count],9
    je draw
    xor byte [turn],17h
    jmp next_move
win:
    mov [winner],al
    mov esi,won
    mov edx,won_len
    call print
    jmp success
draw:
    mov esi,drawn
    mov edx,drawn_len
    call print
success:
    xor edi,edi
    jmp finish
bad_args:
    mov esi,usage
    mov edx,usage_len
    call print
    mov edi,2
    jmp finish
error:
    mov esi,failure
    mov edx,failure_len
    call print
    mov edi,1
finish:
    mov eax,60
    syscall
validate:
    movzx ebx,byte [move]
    sub ebx,'1'
    cmp ebx,8
    ja invalid_cell
    mov al,[board+rbx*2]
    cmp al,'X'
    je invalid_cell
    cmp al,'O'
    je invalid_cell
    clc
    ret
invalid_cell:
    stc
    ret
read_byte:
    xor eax,eax
    mov esi,byte_buf
    mov edx,1
    syscall
    cmp rax,-4
    je read_byte
    cmp rax,1
    jne error
    ret
print:
    mov eax,1
    mov edi,1
    syscall
    cmp rax,-4
    je print
    test rax,rax
    jle print_error
    add rsi,rax
    sub rdx,rax
    jnz print
    ret
print_error:
    mov eax,60
    mov edi,1
    syscall
