bits 64
default rel

; Смещения в 32-байтной структуре Cell (идентично EulerKernel.Cell)
CELL_PHASE      equ 0
CELL_MOD4       equ 4
CELL_DIR        equ 8
CELL_ENTROPY    equ 12
CELL_UNPACK     equ 16
CELL_ARCHIVE    equ 20
CELL_TURNS      equ 24
CELL_CLOSED     equ 28

PHASE_MASK      equ 3

section .text
global _step_cell

; uint32_t _step_cell(Cell *rdi)
_step_cell:
    mov     eax, [rdi + CELL_CLOSED]
    test    eax, eax
    jnz     .already_closed

    ; 1. Чётность текущей фазы
    mov     ecx, [rdi + CELL_PHASE]
    and     ecx, 1

    ; 2. Выбор новой фазы без ветвлений (cmov)
    mov     eax, [rdi + CELL_UNPACK]
    mov     edx, [rdi + CELL_ARCHIVE]
    test    ecx, ecx
    cmovnz  eax, edx
    mov     [rdi + CELL_PHASE], eax

    ; 3. Знаковый mod_4 без ветвлений (верифицировано в Cell.lean через bv_decide)
    mov     edx, [rdi + CELL_ENTROPY]
    neg     edx
    xor     eax, edx
    sub     eax, edx
    and     eax, PHASE_MASK
    mov     [rdi + CELL_MOD4], eax

    ; 4. Переключение стрелы энтропии и направления
    xor     [rdi + CELL_ENTROPY], ecx
    xor     ecx, 1
    mov     [rdi + CELL_DIR], ecx

    ; 5. Декремент счётчика тактов до закрытия
    mov     eax, [rdi + CELL_TURNS]
    dec     eax
    mov     [rdi + CELL_TURNS], eax
    jz      .close_now

    xor     eax, eax
    ret

.close_now:
    mov     dword [rdi + CELL_CLOSED], 1
.already_closed:
    mov     eax, 1
    ret
