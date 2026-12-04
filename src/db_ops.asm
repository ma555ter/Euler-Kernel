%macro CALL_PLT 1
  %ifidn __OUTPUT_FORMAT__, elf64
    call %1 wrt ..plt
  %else
    call %1
  %endif
%endmacro

%include "cell_168.inc"

extern klein_step_168
extern db_fractal_unpack

section .text
    global db_put
    global db_get

%ifidn __OUTPUT_FORMAT__, macho64
    global _db_put
    global _db_get
    _db_put:
        jmp db_put
    _db_get:
        jmp db_get
%endif

; Вспомогательная макрокоманда: раскладывает 64-битный ключ (r8) в 8 int32 (e0..e7)
; с гарантией e7 != 0 (защита от сингулярности Psi = 0)
%macro KEY_TO_OCTONION 1
    mov  rax, %1
    mov  [rdi + cell_168_t.e0], eax
    shr  rax, 8
    mov  [rdi + cell_168_t.e1], eax
    shr  rax, 8
    mov  [rdi + cell_168_t.e2], eax
    shr  rax, 8
    mov  [rdi + cell_168_t.e3], eax
    shr  rax, 8
    mov  [rdi + cell_168_t.e4], eax
    shr  rax, 8
    mov  [rdi + cell_168_t.e5], eax
    shr  rax, 8
    mov  [rdi + cell_168_t.e6], eax
    mov  eax, %1d
    xor  eax, 0x9E3779B9
    or   eax, 1                 ; e7 всегда нечётен (!= 0), барьер горизонта активен
    mov  [rdi + cell_168_t.e7], eax
%endmacro

; ----------------------------------------------------------------------------
; uint32_t db_put(arena_hdr_t *arena, uint64_t key, uint64_t value)
; rdi = заголовок арены (base_ptr на +0)
; rsi = 64-битный ключ (key)
; rdx = 8-байтные данные (value / payload)
; Возврат: eax = глубина уровня, на котором записаны данные (1..N), или 0 при OOM.
; ----------------------------------------------------------------------------
db_put:
    push rbx
    push r12
    push r13
    push r14
    push r15

    mov  r12, rdi               ; r12 = arena_hdr
    mov  r13, rsi               ; r13 = исходный key
    mov  r14, rdx               ; r14 = value (payload)
    mov  rbx, [r12 + 0]         ; rbx = текущий кластер (начинаем с корневого)
    mov  r8,  r13               ; r8  = рабочий остаток ключа для проекции (X,Y,Z)
    mov  r15d, 1                ; r15d = текущий фрактальный уровень (1..)

.descend_loop:
    ; Проекция ключа на 3 поколения плоскости Фано (X, Y, Z): idx = r8 % 125
    mov  rax, r8
    xor  edx, edx
    mov  ecx, CLUSTER_CELLS     ; 125
    div  rcx                    ; rax = r8 / 125, rdx = r8 % 125 (0..124)
    mov  r8, rax                ; сохраняем частное для следующего фрактального уровня

    ; Вычисляем адрес целевой ячейки: rdi = rbx + rdx * 168
    imul rdx, rdx, CELL_SIZE
    lea  rdi, [rbx + rdx]

    ; Вычисляем эталонный маркер e7 для данного ключа
    mov  ecx, r13d
    xor  ecx, 0x9E3779B9
    or   ecx, 1

    ; Проверяем, занята ли ячейка: сравниваем e0 == r13d и e7 == ecx
    mov  eax, [rdi + cell_168_t.e0]
    or   eax, [rdi + cell_168_t.e7]
    test eax, eax
    jz   .write_cell            ; Ячейка полностью свободна -> пишем сюда

    ; Проверяем, не наш ли это ключ (обновление существующей записи)
    cmp  [rdi + cell_168_t.e0], r13d
    jne  .collision
    cmp  [rdi + cell_168_t.e7], ecx
    je   .write_cell            ; Ключ совпал -> перезаписываем payload

.collision:
    ; Коллизия! Упругий отскок от горизонта: разворачиваем ячейку в кластер 5x5x5
    push rdi
    mov  rsi, rdi               ; cell
    mov  rdi, r12               ; arena_hdr
    CALL_PLT db_fractal_unpack      ; rax = sub_cluster_ptr
    pop  rdi

    test rax, rax
    jz   .oom                   ; Если арена заполнена -> возврат 0

    mov  rbx, rax               ; Переходим в дочерний кластер 5x5x5
    inc  r15d                   ; Глубина фрактала++
    jmp  .descend_loop

.write_cell:
    KEY_TO_OCTONION r13         ; Записываем октонионную подпись ключа в e0..e7
    mov  [rdi + cell_168_t.payload], r14 ; Записываем 8 байт данных

    ; Делаем такт оператора !i над обновлённой ячейкой
    CALL_PLT klein_step_168

    mov  eax, r15d              ; Возвращаем глубину уровня записи (1..N)
    pop  r15
    pop  r14
    pop  r13
    pop  r12
    pop  rbx
    ret

.oom:
    xor  eax, eax
    pop  r15
    pop  r14
    pop  r13
    pop  r12
    pop  rbx
    ret

; ----------------------------------------------------------------------------
; uint32_t db_get(arena_hdr_t *arena, uint64_t key, uint64_t *out_value)
; rdi = заголовок арены
; rsi = 64-битный ключ (key)
; rdx = указатель для записи найденного 8-байтного значения
; Возврат: eax = 1 если ключ найден (и *out_value заполнено), 0 если не найден.
; ----------------------------------------------------------------------------
db_get:
    push rbx
    push r12
    push r13

    mov  rbx, [rdi + 0]         ; rbx = корневой кластер
    mov  r12, rsi               ; r12 = исходный key
    mov  r13, rdx               ; r13 = out_value ptr
    mov  r8,  r12               ; r8  = рабочий остаток ключа

    ; Эталонный e7 для искомого ключа
    mov  r9d, r12d
    xor  r9d, 0x9E3779B9
    or   r9d, 1

.search_loop:
    mov  rax, r8
    xor  edx, edx
    mov  ecx, CLUSTER_CELLS     ; 125
    div  rcx                    ; rax = r8 / 125, rdx = r8 % 125
    mov  r8, rax

    imul rdx, rdx, CELL_SIZE
    lea  rdi, [rbx + rdx]       ; rdi = целевая ячейка на текущем уровне

    ; Проверяем совпадение октонионной подписи (e0 и e7)
    cmp  [rdi + cell_168_t.e0], r12d
    jne  .check_subcluster
    cmp  [rdi + cell_168_t.e7], r9d
    jne  .check_subcluster

    ; Ключ найден! Извлекаем 8 байт payload
    mov  rax, [rdi + cell_168_t.payload]
    mov  [r13], rax
    mov  eax, 1
    pop  r13
    pop  r12
    pop  rbx
    ret

.check_subcluster:
    ; Если ключ не совпал, спускаемся по sub_cluster_ptr (если ветка развёрнута)
    mov  rbx, [rdi + cell_168_t.sub_cluster_ptr]
    test rbx, rbx
    jnz  .search_loop

    ; Дошли до листа — ключ отсутствует в БД
    xor  eax, eax
    pop  r13
    pop  r12
    pop  rbx
    ret
