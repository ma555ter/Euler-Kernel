%include "cell_168.inc"

section .text
    global klein_init_cluster
    global klein_step_168

%ifidn __OUTPUT_FORMAT__, macho64
    global _klein_init_cluster
    global _klein_step_168
    _klein_init_cluster:
        jmp klein_init_cluster
    _klein_step_168:
        jmp klein_step_168
%endif

; ----------------------------------------------------------------------------
; void klein_init_cluster(cell_168_t *cluster)
; Инициализирует 125 ячеек (21000 байт), связывает их в бутылку Клейна
; и ставит барьер горизонта e7 = 1 в центре (2,2,2).
; ----------------------------------------------------------------------------
klein_init_cluster:
    push rbx
    push r12
    push r13
    push r14
    push r15

    mov  r12, rdi               ; r12 = база кластера
    xor  r13d, r13d             ; r13 = z (0..4)

.loop_z:
    xor  r14d, r14d             ; r14 = y (0..4)
.loop_y:
    xor  r15d, r15d             ; r15 = x (0..4)
.loop_x:
    ; Индекс idx = (z*5 + y)*5 + x
    mov  eax, r13d
    imul eax, 5
    add  eax, r14d
    imul eax, 5
    add  eax, r15d
    imul rbx, rax, CELL_SIZE
    add  rbx, r12               ; rbx = &cluster[idx]

    ; Инициализация Слота 0 (!i):
    ; phase=1, mod_4=1, dir=0, entropy=0, cycle_24=0, cycle_21=0, turns=168, closed=0
    mov  byte [rbx + cell_168_t.phase], 1
    mov  byte [rbx + cell_168_t.mod_4], 1
    mov  byte [rbx + cell_168_t.direction], 0
    mov  byte [rbx + cell_168_t.entropy_arrow], 0
    mov  byte [rbx + cell_168_t.cycle_24], 0
    mov  byte [rbx + cell_168_t.cycle_21], 0
    mov  byte [rbx + cell_168_t.turns_to_close], 168
    mov  byte [rbx + cell_168_t.closed], 0

    ; Проверка на центр (2,2,2) -> стабилизатор горизонта e7 = 1
    mov  eax, r15d
    xor  eax, 2
    mov  ecx, r14d
    xor  ecx, 2
    or   eax, ecx
    mov  ecx, r13d
    xor  ecx, 2
    or   eax, ecx
    setz al
    movzx eax, al
    mov  [rbx + cell_168_t.e7], eax

    ; --- Сосед +X (индекс 0) с перекрутом Клейна Y -> 4-Y ---
    mov  eax, r15d
    inc  eax
    mov  edx, r14d
    cmp  eax, 5
    jne  .px_ok
    xor  eax, eax
    mov  edx, 4
    sub  edx, r14d
.px_ok:
    call .calc_ptr
    mov  [rbx + cell_168_t.neighbors + 0*8], rax

    ; --- Сосед -X (индекс 1) с перекрутом Клейна Y -> 4-Y ---
    mov  eax, r15d
    dec  eax
    mov  edx, r14d
    jns  .nx_ok
    mov  eax, 4
    mov  edx, 4
    sub  edx, r14d
.nx_ok:
    call .calc_ptr
    mov  [rbx + cell_168_t.neighbors + 1*8], rax

    ; --- Сосед +Y (индекс 2) ---
    mov  eax, r15d
    mov  edx, r14d
    inc  edx
    cmp  edx, 5
    jne  .py_ok
    xor  edx, edx
.py_ok:
    call .calc_ptr
    mov  [rbx + cell_168_t.neighbors + 2*8], rax

    ; --- Сосед -Y (индекс 3) ---
    mov  eax, r15d
    mov  edx, r14d
    dec  edx
    jns  .ny_ok
    mov  edx, 4
.ny_ok:
    call .calc_ptr
    mov  [rbx + cell_168_t.neighbors + 3*8], rax

    ; --- Сосед +Z (индекс 4) ---
    mov  eax, r15d
    mov  edx, r14d
    mov  ecx, r13d
    inc  ecx
    cmp  ecx, 5
    jne  .pz_ok
    xor  ecx, ecx
.pz_ok:
    call .calc_ptr_z
    mov  [rbx + cell_168_t.neighbors + 4*8], rax

    ; --- Сосед -Z (индекс 5) ---
    mov  eax, r15d
    mov  edx, r14d
    mov  ecx, r13d
    dec  ecx
    jns  .nz_ok
    mov  ecx, 4
.nz_ok:
    call .calc_ptr_z
    mov  [rbx + cell_168_t.neighbors + 5*8], rax

    inc  r15d
    cmp  r15d, 5
    jl   .loop_x
    inc  r14d
    cmp  r14d, 5
    jl   .loop_y
    inc  r13d
    cmp  r13d, 5
    jl   .loop_z

    pop  r15
    pop  r14
    pop  r13
    pop  r12
    pop  rbx
    ret

.calc_ptr:
    mov  ecx, r13d
.calc_ptr_z:
    imul ecx, 5
    add  ecx, edx
    imul ecx, 5
    add  ecx, eax
    imul rax, rcx, CELL_SIZE
    add  rax, r12
    ret

; ----------------------------------------------------------------------------
; cell_168_t* klein_step_168(cell_168_t *cell)
; Выполняет 1 такт оператора !i над 168-байтной ячейкой:
;   - обновляет phase (Z4) и mod_4 без ветвлений
;   - крутит два внутренних цикла: cycle_24 (mod 24) и cycle_21 (mod 21)
;   - фиксирует закрытие (closed = 1) на 168-м такте (НОК(24, 21) = 168)
;   - маршрутизирует в следующую ячейку с отскоком от горизонта e7
; ----------------------------------------------------------------------------
klein_step_168:
    ; 1. Читаем текущую фазу и parity в ecx (0 или 1)
    movzx eax, byte [rdi + cell_168_t.phase]
    mov   ecx, eax
    and   ecx, 1                ; ecx = parity (0 или 1)

    ; 2. Эволюция фазы в Z4:
    ;    parity == 0 (unpack: +1 -> 2), parity == 1 (archive: -1 -> 0)
    ;    Формула без ветвлений: next_phase = (phase + 1 - 2*parity) & 3
    ;    Проверим: phase=1 (parity=1) -> (1 + 1 - 2) & 3 = 0;
    ;               phase=0 (parity=0) -> (0 + 1 - 0) & 3 = 2 (или +2: 2 - 2*parity)
    mov   eax, 2
    mov   edx, ecx
    shl   edx, 1
    sub   eax, edx              ; ecx=0 -> eax=2 (next_unpack), ecx=1 -> eax=0 (next_archive)
    mov   [rdi + cell_168_t.phase], al

    ; 3. Расчёт mod_4 по entropy_arrow без ветвлений
    movzx edx, byte [rdi + cell_168_t.entropy_arrow]
    neg   edx                   ; 0x00000000 или 0xFFFFFFFF
    xor   eax, edx
    sub   eax, edx
    and   eax, PHASE_MASK
    mov   [rdi + cell_168_t.mod_4], al

    ; 4. Перекрут Мёбиуса: инвертируем entropy_arrow при ecx == 1
    xor   [rdi + cell_168_t.entropy_arrow], cl

    ; 5. Обновляем direction = ecx ^ 1
    mov   edx, ecx
    xor   edx, 1
    mov   [rdi + cell_168_t.direction], dl

    ; 6. Внутренний цикл 24 (mod 24 без деления/ветвлений через cmov)
    movzx eax, byte [rdi + cell_168_t.cycle_24]
    inc   eax
    xor   ecx, ecx
    cmp   eax, 24
    cmove eax, ecx
    mov   [rdi + cell_168_t.cycle_24], al

    ; 7. Внутренний цикл 21 (mod 21 без ветвлений через cmov)
    movzx edx, byte [rdi + cell_168_t.cycle_21]
    inc   edx
    cmp   edx, 21
    cmove edx, ecx
    mov   [rdi + cell_168_t.cycle_21], dl

    ; 8. Синхронизация циклов 24 и 21: если оба обнулились (168-й такт) -> closed = 1
    or    eax, edx              ; eax == 0 только когда cycle_24 == 0 И cycle_21 == 0
    setz  al
    mov   [rdi + cell_168_t.closed], al

    ; 9. Декремент счётчика тактов (циклический перезапуск с 168)
    movzx eax, byte [rdi + cell_168_t.turns_to_close]
    dec   eax
    mov   ecx, 168
    cmovz eax, ecx
    mov   [rdi + cell_168_t.turns_to_close], al

    ; 10. Выбор соседа по (mod_4 + direction) % 6 и отскок от горизонта e7
    movzx eax, byte [rdi + cell_168_t.mod_4]
    movzx edx, byte [rdi + cell_168_t.direction]
    add   eax, edx
    xor   edx, edx
    mov   ecx, 6
    div   ecx                   ; edx = индекс соседа (0..5)

    mov   rax, [rdi + rdx*8 + cell_168_t.neighbors]
    mov   ecx, [rax + cell_168_t.e7]
    and   ecx, 1
    xor   [rdi + cell_168_t.entropy_arrow], cl

    ret
