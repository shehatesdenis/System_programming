
format ELF64
public main
extrn strtod
extrn cos
extrn printf
extrn puts

section '.data' writable align 16
pi dq 3.14159265358979323846
lower dq 0.62831853071795864769
three dq 3.0
four dq 4.0
align 16
sign_mask dq 8000000000000000h,0
abs_mask dq 7FFFFFFFFFFFFFFFh,0
fmt db 'x=%.12f eps=%.1e n=%ld sum=%.12f exact=%.12f error=%.3e',10,0
usage db 'Usage: task2.out x eps; pi/5 <= x <= pi; 1e-8 <= eps <= 0.1',0
limit_msg db 'No accuracy reached within 100000000 terms.',0
min_eps dq 1.0e-8
max_eps dq 0.1

section '.bss' writable
endptr rq 1
x rq 1
eps rq 1
exact rq 1
sum rq 1
correction rq 1

section '.text' executable
main:
    push rbp
    mov rbp,rsp
    push r12
    push r13
    cmp edi,3
    jne invalid
    mov r12,rsi
    mov rdi,[r12+8]
    call parse
    jc invalid
    ucomisd xmm0,[lower]
    jb invalid
    ucomisd xmm0,[pi]
    ja invalid
    movsd [x],xmm0
    mov rdi,[r12+16]
    call parse
    jc invalid
    ucomisd xmm0,[min_eps]
    jb invalid
    ucomisd xmm0,[max_eps]
    ja invalid
    movsd [eps],xmm0
    movsd xmm0,[pi]
    mulsd xmm0,xmm0
    divsd xmm0,[three]
    movsd xmm1,[x]
    mulsd xmm1,xmm1
    subsd xmm1,xmm0
    divsd xmm1,[four]
    movsd [exact],xmm1
    mov qword [sum],0
    mov qword [correction],0
    xor r13d,r13d
iterate:
    inc r13
    cvtsi2sd xmm0,r13
    mulsd xmm0,[x]
    call cos
    cvtsi2sd xmm1,r13
    mulsd xmm1,xmm1
    divsd xmm0,xmm1
    test r13,1
    jz positive
    xorpd xmm0,dqword [sign_mask]
positive:
    subsd xmm0,[correction]
    movsd xmm1,[sum]
    movapd xmm2,xmm1
    addsd xmm1,xmm0
    movapd xmm3,xmm1
    subsd xmm3,xmm2
    subsd xmm3,xmm0
    movsd [correction],xmm3
    movsd [sum],xmm1
    subsd xmm1,[exact]
    andpd xmm1,dqword [abs_mask]
    ucomisd xmm1,[eps]
    jbe result
    cmp r13,100000000
    jb iterate
    mov edi,limit_msg
    call puts
    mov eax,1
    jmp done
result:
    movapd xmm4,xmm1
    movsd xmm0,[x]
    movsd xmm1,[eps]
    movsd xmm2,[sum]
    movsd xmm3,[exact]
    mov rsi,r13
    mov edi,fmt
    mov eax,5
    call printf
    xor eax,eax
    jmp done
invalid:
    mov edi,usage
    call puts
    mov eax,2
done:
    pop r13
    pop r12
    pop rbp
    ret
parse:
    cmp byte [rdi],0
    je parse_error
    mov rsi,endptr
    sub rsp,8
    call strtod
    add rsp,8
    mov rax,[endptr]
    cmp byte [rax],0
    jne parse_error
    ucomisd xmm0,xmm0
    jp parse_error
    clc
    ret
parse_error:
    stc
    ret
