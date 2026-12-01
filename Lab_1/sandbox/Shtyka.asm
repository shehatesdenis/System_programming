format ELF
public _start

section '.data' writeable
msg1 db "Shtyka", 0xA, 0
msg1_len = $ - msg1
msg2 db "Denis", 0xA, 0
msg2_len = $ - msg2
msg3 db "Alexandrovich", 0xA, 0
msg3_len = $ - msg3
msg4 db " ", 0
msg4_len = $ - msg4


section '.text' executable

_start:
    mov eax, 4
    mov ebx, 1
    mov ecx, msg1
    mov edx, msg1_len - msg1_len + 1
    int 0x80

    mov eax, 4
    mov ebx, 1
    mov ecx, msg4
    mov edx, msg4_len
    int 0x80

    mov eax, 4
    mov ebx, 1
    mov ecx, msg1 + 1
    mov edx, msg1_len - msg1_len + 1
    int 0x80

    mov eax, 4
    mov ebx, 1
    mov ecx, msg4
    mov edx, msg4_len
    int 0x80


    mov eax, 4
    mov ebx, 1
    mov ecx, msg2
    mov edx, msg2_len
    int 0x80

    mov eax, 4
    mov ebx, 1
    mov ecx, msg3
    mov edx, msg3_len
    int 0x80

    mov eax, 1
    mov ebx, 0
    int 0x80
