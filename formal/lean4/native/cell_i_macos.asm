bits 64
default rel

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
    global step_cell

%ifidn __OUTPUT_FORMAT__, macho64
    global _step_cell
    _step_cell:
%endif

step_cell:
    mov     eax, [rdi + CELL_CLOSED]
    test    eax, eax
    jnz     .already_closed

    mov     ecx, [rdi + CELL_PHASE]
    and     ecx, 1

    mov     eax, [rdi + CELL_UNPACK]
    mov     edx, [rdi + CELL_ARCHIVE]
    test    ecx, ecx
    cmovnz  eax, edx
    mov     [rdi + CELL_PHASE], eax

    mov     edx, [rdi + CELL_ENTROPY]
    neg     edx
    xor     eax, edx
    sub     eax, edx
    and     eax, PHASE_MASK
    mov     [rdi + CELL_MOD4], eax

    xor     [rdi + CELL_ENTROPY], ecx
    xor     ecx, 1
    mov     [rdi + CELL_DIR], ecx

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
