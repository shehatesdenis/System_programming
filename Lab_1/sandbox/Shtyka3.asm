Format ELF
public _start

msg1 db "Shtyka", 0xA, 0
msg2 db "Denis", 0xA, 0
msg3 db "Alexandrovich", 0xA, 0
space db ' '

_start:
    mov esi, msg1
    call print_str
    mov esi, msg2
    call print_str
    mov esi, msg3
    call print_str

    mov eax, 1
    mov ebx, 0
    int 0x80

print_str:
.loop:
    mov al, [esi]
    test al, al
    jz .done

    mov eax, 4
    mov ebx, 1
    mov ecx, esi
    mov edx, 1
    int 0x80

    cmp byte [esi], 0xA
    je .skip

    mov eax, 4
    mov ebx, 1
    mov ecx, space
    mov edx, 1
    int 0x80

.skip:
    inc esi
    jmp .loop
.done:
    ret
