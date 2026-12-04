%macro CALL_PLT 1
  %ifidn __OUTPUT_FORMAT__, elf64
    call %1 wrt ..plt
  %else
    call %1
  %endif
%endmacro

%include "cell_168.inc"

extern klein_init_cluster

section .text
    global db_arena_init
    global db_fractal_unpack
    global db_fractal_archive

%ifidn __OUTPUT_FORMAT__, macho64
    global _db_arena_init
    global _db_fractal_unpack
    global _db_fractal_archive
    _db_arena_init:
        jmp db_arena_init
    _db_fractal_unpack:
        jmp db_fractal_unpack
    _db_fractal_archive:
        jmp db_fractal_archive
%endif

; Структура заголовка арены памяти (32 байта):
;   +0  base_ptr   (qword) - начало буфера памяти
;   +8  capacity   (qword) - общий размер буфера в байтах
;   +16 offset     (qword) - текущее смещение свободной памяти
;   +24 levels     (qword) - количество выделенных кластеров 5x5x5

; ----------------------------------------------------------------------------
; cell_168_t* db_arena_init(void *arena_hdr, void *mem_pool, uint64_t capacity)
; rdi = указатель на заголовок арены (32 байта)
; rsi = указатель на выделенный пул памяти
; rdx = размер пула в байтах (минимум 21000)
; Возврат: rax = указатель на корневой кластер 5x5x5 (или 0 при нехватке памяти)
; ----------------------------------------------------------------------------
db_arena_init:
    cmp  rdx, CLUSTER_BYTES
    jb   .oom

    mov  [rdi + 0], rsi         ; base_ptr = mem_pool
    mov  [rdi + 8], rdx         ; capacity = capacity
    mov  qword [rdi + 16], CLUSTER_BYTES ; offset = 21000
    mov  qword [rdi + 24], 1    ; levels = 1 (корневой кластер)

    push rsi
    mov  rdi, rsi
    CALL_PLT klein_init_cluster     ; Инициализируем корневую бутылку Клейна
    pop  rax                    ; Возвращаем базовый адрес корневого кластера
    ret

.oom:
    xor  eax, eax
    ret

; ----------------------------------------------------------------------------
; cell_168_t* db_fractal_unpack(void *arena_hdr, cell_168_t *cell)
; rdi = указатель на заголовок арены
; rsi = указатель на разворачиваемую ячейку
; Если sub_cluster_ptr == 0, выделяет новый кластер 5x5x5 (21000 байт),
; связывает parent_ptr всех 125 ячеек с rsi и переносит payload в центр (2,2,2).
; Возврат: rax = указатель на дочерний кластер (или 0 при нехватке арены).
; ----------------------------------------------------------------------------
db_fractal_unpack:
    mov  rax, [rsi + cell_168_t.sub_cluster_ptr]
    test rax, rax
    jnz  .already_unpacked      ; Если уже развёрнуто — сразу возвращаем указатель

    ; Проверяем наличие свободных 21000 байт в арене
    mov  rcx, [rdi + 16]        ; rcx = current offset
    mov  rdx, rcx
    add  rdx, CLUSTER_BYTES     ; rdx = new offset
    cmp  rdx, [rdi + 8]         ; new_offset <= capacity ?
    ja   .oom

    ; Фиксируем выделение блока в арене
    mov  [rdi + 16], rdx
    inc  qword [rdi + 24]       ; Счётчик кластеров++

    ; Вычисляем адрес нового кластера: rax = base_ptr + old_offset
    mov  rax, [rdi + 0]
    add  rax, rcx

    ; Сохраняем sub_cluster_ptr и переводим ячейку в режим UNPACK (0)
    mov  [rsi + cell_168_t.sub_cluster_ptr], rax
    mov  byte [rsi + cell_168_t.direction], 0

    ; Инициализируем новый кластер 5x5x5 в бутылку Клейна
    push rsi
    push rax
    mov  rdi, rax
    CALL_PLT klein_init_cluster
    pop  rax                    ; rax = новый кластер
    pop  rsi                    ; rsi = родительская ячейка

    ; Проставляем parent_ptr = rsi для всех 125 ячеек нового кластера
    mov  rdx, rax
    mov  ecx, CLUSTER_CELLS
.set_parent_loop:
    mov  [rdx + cell_168_t.parent_ptr], rsi
    add  rdx, CELL_SIZE
    dec  ecx
    jnz  .set_parent_loop

    ; Переносим 8-байтный payload родителя в центральную ячейку горизонта (2,2,2)
    ; Индекс центра = (2*5 + 2)*5 + 2 = 62; смещение = 62 * 168 = 10416 байт
    mov  rdx, [rsi + cell_168_t.payload]
    mov  [rax + 62*CELL_SIZE + cell_168_t.payload], rdx

.already_unpacked:
    ret

.oom:
    xor  eax, eax
    ret

; ----------------------------------------------------------------------------
; uint64_t db_fractal_archive(cell_168_t *cell)
; rdi = указатель на родительскую ячейку
; Сворачивает 125 дочерних ячеек обратно в родительский payload через
; алгебраическую XOR-ротацию по 7 линиям Фано и переводит ячейку в ARCHIVE (1).
; ----------------------------------------------------------------------------
db_fractal_archive:
    mov  rsi, [rdi + cell_168_t.sub_cluster_ptr]
    test rsi, rsi
    jz   .leaf_cell             ; Если дочернего кластера нет — возвращаем свой payload

    xor  rax, rax               ; Аккумулятор свёртки
    mov  ecx, CLUSTER_CELLS     ; 125 ячеек
.fold_loop:
    mov  rdx, [rsi + cell_168_t.payload]
    xor  rax, rdx
    rol  rax, 7                 ; Сдвиг по 7 линиям плоскости Фано
    add  rsi, CELL_SIZE
    dec  ecx
    jnz  .fold_loop

    ; Записываем свёрнутый результат в родителя и ставим флаг ARCHIVE (1)
    mov  [rdi + cell_168_t.payload], rax
    mov  byte [rdi + cell_168_t.direction], 1
    ret

.leaf_cell:
    mov  rax, [rdi + cell_168_t.payload]
    ret

section .text
    global db_arena_rebase

%ifidn __OUTPUT_FORMAT__, macho64
    global _db_arena_rebase
    _db_arena_rebase:
        jmp db_arena_rebase
%endif

; ----------------------------------------------------------------------------
; uint64_t db_arena_rebase(arena_hdr_t *arena, void *new_base)
; rdi = заголовок арены (содержит старый base_ptr на +0 и offset на +16)
; rsi = новый базовый адрес буфера (после загрузки с диска или mmap)
; Пересчитывает все ненулевые внутренние указатели (parent_ptr, sub_cluster_ptr,
; neighbors[0..5]) во всех активных ячейках на дельту (new_base - old_base).
; Возврат: rax = количество релоцированных ячеек.
; ----------------------------------------------------------------------------
db_arena_rebase:
    mov  rax, [rdi + 0]         ; rax = old_base
    mov  [rdi + 0], rsi         ; обновляем base_ptr = new_base
    mov  r8, rsi
    sub  r8, rax                ; r8 = delta (new_base - old_base)
    jz   .done_zero             ; Если адрес совпал — релокация не требуется

    ; Вычисляем общее количество активных ячеек: rcx = offset / 168
    mov  rax, [rdi + 16]        ; rax = offset в байтах
    xor  edx, edx
    mov  r9d, CELL_SIZE         ; 168
    div  r9                     ; rax = total_cells
    mov  rcx, rax
    test rcx, rcx
    jz   .done_zero

    mov  rdx, rsi               ; rdx = указатель на текущую ячейку (начиная с new_base)
    xor  r9d, r9d               ; r9  = счётчик обработанных ячеек

.rebase_loop:
    ; 1. parent_ptr (+96)
    mov  r10, [rdx + cell_168_t.parent_ptr]
    test r10, r10
    jz   .skip_parent
    add  [rdx + cell_168_t.parent_ptr], r8
.skip_parent:

    ; 2. sub_cluster_ptr (+104)
    mov  r10, [rdx + cell_168_t.sub_cluster_ptr]
    test r10, r10
    jz   .skip_sub
    add  [rdx + cell_168_t.sub_cluster_ptr], r8
.skip_sub:

    ; 3. neighbors[0..5] (+112..+159) — всегда ненулевые в инициализированном кластере
%assign n 0
%rep 6
    mov  r10, [rdx + cell_168_t.neighbors + n*8]
    test r10, r10
    jz   .skip_neigh_%+n
    add  [rdx + cell_168_t.neighbors + n*8], r8
.skip_neigh_%+n:
%assign n n+1
%endrep

    add  rdx, CELL_SIZE
    inc  r9
    dec  rcx
    jnz  .rebase_loop

    mov  rax, r9
    ret

.done_zero:
    xor  eax, eax
    ret
