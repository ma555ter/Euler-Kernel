%macro CALL_PLT 1
  %ifidn __OUTPUT_FORMAT__, elf64
    call %1 wrt ..plt
  %else
    call %1
  %endif
%endmacro

%include "cell_168.inc"

extern klein_step_168

section .text
    global fano_mul_octonion
    global fano_klein_interact

%ifidn __OUTPUT_FORMAT__, macho64
    global _fano_mul_octonion
    global _fano_klein_interact
    _fano_mul_octonion:
        jmp fano_mul_octonion
    _fano_klein_interact:
        jmp fano_klein_interact
%endif

; Макрос для вычисления (a[i]*b[j] - a[j]*b[i]) с накоплением в eax
%macro FANO_CROSS 2
    mov  ecx, [rsi + cell_168_t.e%1]
    imul ecx, [rdx + cell_168_t.e%2]
    add  eax, ecx
    mov  ecx, [rsi + cell_168_t.e%2]
    imul ecx, [rdx + cell_168_t.e%1]
    sub  eax, ecx
%endmacro

; Макрос для расчёта энергии тройки Фано: c[i]^2 + c[j]^2 + c[k]^2 -> [rdi + fano_lines + slot*8]
%macro FANO_ENERGY 4
    movsxd rax, dword [rdi + cell_168_t.e%2]
    imul   rax, rax
    movsxd rcx, dword [rdi + cell_168_t.e%3]
    imul   rcx, rcx
    add    rax, rcx
    movsxd rcx, dword [rdi + cell_168_t.e%4]
    imul   rcx, rcx
    add    rax, rcx
    mov    [rdi + cell_168_t.fano_lines + %1*8], rax
%endmacro

; ----------------------------------------------------------------------------
; void fano_mul_octonion(cell_168_t *dst, const cell_168_t *a, const cell_168_t *b)
; Ориентированные линии Фано:
;   L1=(1,2,7), L2=(3,4,7), L3=(5,6,7),
;   L4=(1,4,5), L5=(1,3,6), L6=(2,6,4), L7=(2,3,5)
; ----------------------------------------------------------------------------
fano_mul_octonion:
    sub  rsp, 32

    ; --- c0 = a0*b0 - sum_{k=1..7}(a_k * b_k) ---
    mov  eax, [rsi + cell_168_t.e0]
    imul eax, [rdx + cell_168_t.e0]
%assign k 1
%rep 7
    mov  ecx, [rsi + cell_168_t.e%+k]
    imul ecx, [rdx + cell_168_t.e%+k]
    sub  eax, ecx
%assign k k+1
%endrep
    mov  [rsp + 0], eax

    ; --- c1: L1(2,7,1), L4(4,5,1), L5(3,6,1) ---
    mov  eax, [rsi + cell_168_t.e0]
    imul eax, [rdx + cell_168_t.e1]
    mov  ecx, [rsi + cell_168_t.e1]
    imul ecx, [rdx + cell_168_t.e0]
    add  eax, ecx
    FANO_CROSS 2, 7
    FANO_CROSS 4, 5
    FANO_CROSS 3, 6
    mov  [rsp + 4], eax

    ; --- c2: L1(7,1,2), L6(6,4,2), L7(3,5,2) ---
    mov  eax, [rsi + cell_168_t.e0]
    imul eax, [rdx + cell_168_t.e2]
    mov  ecx, [rsi + cell_168_t.e2]
    imul ecx, [rdx + cell_168_t.e0]
    add  eax, ecx
    FANO_CROSS 7, 1
    FANO_CROSS 6, 4
    FANO_CROSS 3, 5
    mov  [rsp + 8], eax

    ; --- c3: L2(4,7,3), L5(6,1,3), L7(5,2,3) ---
    mov  eax, [rsi + cell_168_t.e0]
    imul eax, [rdx + cell_168_t.e3]
    mov  ecx, [rsi + cell_168_t.e3]
    imul ecx, [rdx + cell_168_t.e0]
    add  eax, ecx
    FANO_CROSS 4, 7
    FANO_CROSS 6, 1
    FANO_CROSS 5, 2
    mov  [rsp + 12], eax

    ; --- c4: L2(7,3,4), L4(5,1,4), L6(2,6,4) ---
    mov  eax, [rsi + cell_168_t.e0]
    imul eax, [rdx + cell_168_t.e4]
    mov  ecx, [rsi + cell_168_t.e4]
    imul ecx, [rdx + cell_168_t.e0]
    add  eax, ecx
    FANO_CROSS 7, 3
    FANO_CROSS 5, 1
    FANO_CROSS 2, 6
    mov  [rsp + 16], eax

    ; --- c5: L3(6,7,5), L4(1,4,5), L7(2,3,5) ---
    mov  eax, [rsi + cell_168_t.e0]
    imul eax, [rdx + cell_168_t.e5]
    mov  ecx, [rsi + cell_168_t.e5]
    imul ecx, [rdx + cell_168_t.e0]
    add  eax, ecx
    FANO_CROSS 6, 7
    FANO_CROSS 1, 4
    FANO_CROSS 2, 3
    mov  [rsp + 20], eax

    ; --- c6: L3(7,5,6), L5(1,3,6), L6(4,2,6) ---
    mov  eax, [rsi + cell_168_t.e0]
    imul eax, [rdx + cell_168_t.e6]
    mov  ecx, [rsi + cell_168_t.e6]
    imul ecx, [rdx + cell_168_t.e0]
    add  eax, ecx
    FANO_CROSS 7, 5
    FANO_CROSS 1, 3
    FANO_CROSS 4, 2
    mov  [rsp + 24], eax

    ; --- c7 (Стабилизатор горизонта): L1(1,2,7), L2(3,4,7), L3(5,6,7) ---
    mov  eax, [rsi + cell_168_t.e0]
    imul eax, [rdx + cell_168_t.e7]
    mov  ecx, [rsi + cell_168_t.e7]
    imul ecx, [rdx + cell_168_t.e0]
    add  eax, ecx
    FANO_CROSS 1, 2
    FANO_CROSS 3, 4
    FANO_CROSS 5, 6
    mov  [rsp + 28], eax

    ; Записываем c0..c7 в dst
    mov  rax, [rsp + 0]
    mov  [rdi + cell_168_t.e0], rax
    mov  rax, [rsp + 8]
    mov  [rdi + cell_168_t.e2], rax
    mov  rax, [rsp + 16]
    mov  [rdi + cell_168_t.e4], rax
    mov  rax, [rsp + 24]
    mov  [rdi + cell_168_t.e6], rax

    ; Обновляем проекции 7 линий Фано (слоты 1..7)
    FANO_ENERGY 0, 1, 2, 7      ; L1 = (1, 2, 7)
    FANO_ENERGY 1, 3, 4, 7      ; L2 = (3, 4, 7)
    FANO_ENERGY 2, 5, 6, 7      ; L3 = (5, 6, 7)
    FANO_ENERGY 3, 1, 4, 5      ; L4 = (1, 4, 5)
    FANO_ENERGY 4, 1, 3, 6      ; L5 = (1, 3, 6)
    FANO_ENERGY 5, 2, 6, 4      ; L6 = (2, 6, 4)
    FANO_ENERGY 6, 2, 3, 5      ; L7 = (2, 3, 5)

    add  rsp, 32
    ret

fano_klein_interact:
    push rbx
    mov  rbx, rdi

    CALL_PLT klein_step_168
    push rax

    mov  rdi, rbx
    mov  rsi, rbx
    mov  rdx, rax
    call fano_mul_octonion

    pop  rax
    pop  rbx
    ret
