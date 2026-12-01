format ELF
public init_queue
public add_to_end
public remove_from_start
public fill_random
public count_primes
public get_odds
public count_ends_with_1

extrn malloc
extrn rand

; Очередь: size (dword), capacity (dword), затем capacity чисел int.
; Аргументы и результат соответствуют C i386 ABI; EBX/ESI/EDI сохраняются.
section '.text' executable

init_queue:
    push ebp
    mov ebp, esp
    mov eax, [ebp+8]
    test eax, eax
    js .error
    ; 8 + capacity*4 должно помещаться в 32-битный size_t.
    cmp eax, 1073741821
    ja .error
    lea eax, [eax*4+8]
    and esp, -16
    sub esp, 12
    push eax
    call malloc                 ; ESP выровнен на 16 байт перед call
    test eax, eax
    jz .done
    mov dword [eax], 0
    mov edx, [ebp+8]
    mov [eax+4], edx
    jmp .done
.error:
    xor eax, eax
.done:
    mov esp, ebp
    pop ebp
    ret

add_to_end:
    push ebp
    mov ebp, esp
    mov edx, [ebp+8]
    test edx, edx
    jz .error
    mov eax, [edx]
    cmp eax, [edx+4]
    jae .error
    mov ecx, [ebp+12]
    mov [edx+8+eax*4], ecx
    inc dword [edx]
    xor eax, eax
    jmp .done
.error:
    mov eax, -1
.done:
    pop ebp
    ret

remove_from_start:
    push ebp
    mov ebp, esp
    mov edx, [ebp+8]
    test edx, edx
    jz .empty
    cmp dword [edx], 0
    je .empty
    mov ecx, 1
.loop:
    ; Проверяем границу ДО чтения: singleton не читает второй элемент.
    cmp ecx, [edx]
    jae .removed
    mov eax, [edx+8+ecx*4]
    mov [edx+4+ecx*4], eax
    inc ecx
    jmp .loop
.removed:
    dec dword [edx]
    xor eax, eax
    jmp .done
.empty:
    mov eax, -1
.done:
    pop ebp
    ret

fill_random:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    mov ebx, [ebp+8]
    test ebx, ebx
    jz .error
    xor esi, esi
    and esp, -16
.loop:
    ; rand может менять EAX/ECX/EDX; индекс хранится в сохранённом ESI.
    cmp esi, [ebx+4]
    jae .filled
    call rand
    mov [ebx+8+esi*4], eax
    inc esi
    jmp .loop
.filled:
    mov [ebx], esi
    xor eax, eax
    jmp .done
.error:
    mov eax, -1
.done:
    lea esp, [ebp-8]
    pop esi
    pop ebx
    pop ebp
    ret

get_odds:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    mov ebx, [ebp+8]
    mov esi, [ebp+12]
    xor eax, eax
    test ebx, ebx
    jz .done
    test esi, esi
    jz .done
    xor ecx, ecx
.loop:
    cmp ecx, [ebx]
    jae .done
    mov edx, [ebx+8+ecx*4]
    test edx, 1                 ; Работает и для отрицательных нечётных.
    jz .next
    mov [esi+eax*4], edx
    inc eax
.next:
    inc ecx
    jmp .loop
.done:
    pop esi
    pop ebx
    pop ebp
    ret

count_ends_with_1:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    mov ebx, [ebp+8]
    xor esi, esi               ; число совпадений
    test ebx, ebx
    jz .done
    xor ecx, ecx
    mov edi, 10
.loop:
    cmp ecx, [ebx]
    jae .done
    mov eax, [ebx+8+ecx*4]
    cdq
    idiv edi
    ; Последняя цифра модуля: -1, -11 также подходят. Не берём abs(INT_MIN).
    cmp edx, 1
    je .match
    cmp edx, -1
    jne .next
.match:
    inc esi
.next:
    inc ecx
    jmp .loop
.done:
    mov eax, esi
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

count_primes:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    sub esp, 4                 ; [ebp-16] = число простых
    mov dword [ebp-16], 0
    mov ebx, [ebp+8]
    test ebx, ebx
    jz .done
    xor esi, esi
.next_value:
    cmp esi, [ebx]
    jae .done
    mov edi, [ebx+8+esi*4]
    cmp edi, 2
    jl .next
    mov ecx, 2
.trial:
    mov eax, edi
    xor edx, edx
    div ecx
    ; d > n/d эквивалентно d*d > n, но без переполнения квадрата.
    cmp ecx, eax
    ja .prime
    test edx, edx
    jz .next
    inc ecx
    jmp .trial
.prime:
    inc dword [ebp-16]
.next:
    inc esi
    jmp .next_value
.done:
    mov eax, [ebp-16]
    add esp, 4
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

; Сообщаем линкеру, что исполняемый стек не требуется.
section '.note.GNU-stack'
