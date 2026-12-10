format ELF
public init_queue
public add_to_end
public remove_from_start
public fill_random
public count_primes
public get_odds
public count_ends_with_1

public _start
public free_queue
public get_heap_end
public seed_random
public write_stdout
public exit_program

extrn main

section '.text' executable

_start:
    and esp, -16
    call main
    mov ebx, eax
    mov eax, 1
    int 80h

exit_program:
    mov ebx, [esp+4]
    mov eax, 1
    int 80h

write_stdout:
    push ebx
    mov ecx, [esp+8]
    mov edx, [esp+12]
    mov ebx, 1
    mov eax, 4
    int 80h
    pop ebx
    ret

get_heap_end:
    push ebx
    xor ebx, ebx
    mov eax, 45
    int 80h
    pop ebx
    ret

init_queue:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    push edi
    mov edi, [ebp+8]
    test edi, edi
    js .error
    cmp edi, 1073741821
    ja .error
    lea esi, [edi*4+8]
    xor ebx, ebx
    mov eax, 45
    int 80h
    mov edx, eax
    mov ebx, eax
    add ebx, esi
    jc .error
    mov esi, edx
    mov eax, 45
    int 80h
    cmp eax, ebx
    jne .error
    mov eax, esi
    mov dword [eax], 0
    mov [eax+4], edi
    jmp .done
.error:
    xor eax, eax
.done:
    pop edi
    pop esi
    pop ebx
    pop ebp
    ret

free_queue:
    push ebp
    mov ebp, esp
    push ebx
    push esi
    mov esi, [ebp+8]
    test esi, esi
    jz .error
    mov ecx, [esi+4]
    cmp ecx, 1073741821
    ja .error
    lea ecx, [ecx*4+8]
    add ecx, esi
    jc .error
    xor ebx, ebx
    mov eax, 45
    int 80h
    cmp eax, ecx
    jne .error
    mov ebx, esi
    mov eax, 45
    int 80h
    cmp eax, esi
    jne .error
    xor eax, eax
    jmp .done
.error:
    mov eax, -1
.done:
    pop esi
    pop ebx
    pop ebp
    ret

seed_random:
    mov eax, [esp+4]
    mov [random_state], eax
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
    mov edx, [ebp+8]
    test edx, edx
    jz .error
    xor ecx, ecx
    mov eax, [random_state]
.loop:
    cmp ecx, [edx+4]
    jae .filled
    imul eax, eax, 1664525
    add eax, 1013904223
    mov [random_state], eax
    shr eax, 1
    mov [edx+8+ecx*4], eax
    mov eax, [random_state]
    inc ecx
    jmp .loop
.filled:
    mov [edx], ecx
    xor eax, eax
    jmp .done
.error:
    mov eax, -1
.done:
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
    test edx, 1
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
    xor esi, esi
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
    sub esp, 4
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

section '.data' writeable
random_state dd 23

section '.note.GNU-stack'
