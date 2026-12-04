%macro CALL_PLT 1
  %ifidn __OUTPUT_FORMAT__, elf64
    call %1 wrt ..plt
  %else
    call %1
  %endif
%endmacro

; ============================================================================
; Euler-Kernel <-> juvenile-sense Bridge (168 <-> 504 / Plan B Sync)
; ============================================================================

section .text
    global sync_cell_with_504
    global sync_8x_cells_with_avx2

%ifidn __OUTPUT_FORMAT__, macho64
    global _sync_cell_with_504
    global _sync_8x_cells_with_avx2
    extern step_fractal_node
    extern step_batch_avx2
    %define CALL_STEP_NODE CALL_PLT step_fractal_node
    %define CALL_STEP_AVX2 CALL_PLT step_batch_avx2
    _sync_cell_with_504:
        jmp sync_cell_with_504
    _sync_8x_cells_with_avx2:
        jmp sync_8x_cells_with_avx2
%else
    extern step_fractal_node
    extern step_batch_avx2
    %define CALL_STEP_NODE CALL_PLT step_fractal_node
    %define CALL_STEP_AVX2 CALL_PLT step_batch_avx2
%endif

; ----------------------------------------------------------------------------
; uint32_t sync_cell_with_504(FractalNode *node, uint32_t *phase_168, uint32_t *arrow)
; Вход:  rdi = FractalNode*, rsi = &euler_phase_168, rdx = &euler_arrow
; Выход: eax = битовая маска статуса (0x00 = норма 504, 0x05 = уход в Plan B 168)
; ----------------------------------------------------------------------------
sync_cell_with_504:
    push rbx
    push r12
    push r13

    mov  rbx, rdi               ; rbx = FractalNode*
    mov  r12, rsi               ; r12 = &euler_phase_168
    mov  r13, rdx               ; r13 = &euler_arrow

    ; 1. Передаём текущую стрелу энтропии из Euler-Kernel в FractalNode
    mov  eax, [r13]
    and  eax, 1
    mov  [rbx + 20], eax        ; node->entropy_arrow

    ; 2. Выполняем шаг мета-контура 504 (с проверкой КТО 24/21 и отражением границ)
    mov  rdi, rbx
    CALL_STEP_NODE      ; eax = накопленная маска ошибок / Plan B

    ; 3. Обратная синхронизация: обновляем phase_168 и arrow в Euler-Kernel
    mov  ecx, [rbx + 8]         ; node->local_168 (0..167)
    mov  [r12], ecx             ; *euler_phase_168 = local_168

    mov  edx, [rbx + 20]        ; актуальная node->entropy_arrow (после отражения)
    mov  [r13], edx             ; *euler_arrow = entropy_arrow

    pop  r13
    pop  r12
    pop  rbx
    ret

; ----------------------------------------------------------------------------
; void sync_8x_cells_with_avx2(Batch504 *batch, uint32_t phases[8], uint32_t arrows[8])
; Вход:  rdi = Batch504* (32-byte aligned), rsi = uint32_t[8], rdx = uint32_t[8]
; ----------------------------------------------------------------------------
sync_8x_cells_with_avx2:
    push rbx
    push r12
    push r13

    mov  rbx, rdi               ; rbx = Batch504*
    mov  r12, rsi               ; r12 = phases[8]
    mov  r13, rdx               ; r13 = arrows[8]

    ; 1. Загружаем 8 стрел энтропии из Euler-Kernel в векторный батч (+160 байт)
    vmovdqu ymm0, [r13]
    vpand   ymm0, ymm0, [rel .mask_one]
    vmovdqa [rbx + 160], ymm0

    ; 2. Синхронный шаг 8 систем 504 на AVX2 (с поканальной изоляцией Plan B)
    mov  rdi, rbx
    CALL_STEP_AVX2

    ; 3. Возвращаем обновлённые 8 локальных фаз 168 (+64 байта) и стрел (+160 байт)
    vmovdqa ymm1, [rbx + 64]
    vmovdqu [r12], ymm1

    vmovdqa ymm2, [rbx + 160]
    vmovdqu [r13], ymm2

    vzeroupper
    pop  r13
    pop  r12
    pop  rbx
    ret

section .rodata
    align 32
    .mask_one times 8 dd 1
