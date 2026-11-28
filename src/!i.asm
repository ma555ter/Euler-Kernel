%include "cell_i.inc"

section .text
    global op_i

%ifidn __OUTPUT_FORMAT__, macho64
    global _op_i
    _op_i:
%endif

op_i:
    cmp  dword [rdi + cell_i_t.closed], 1
    je   .already_closed

    mov  ecx, [rdi + cell_i_t.phase]
    and  ecx, 1

    mov  eax, [rdi + rcx*4 + cell_i_t.next_unpack]
    mov  [rdi + cell_i_t.phase], eax

    mov  edx, [rdi + cell_i_t.entropy_arrow]
    neg  edx
    xor  eax, edx
    sub  eax, edx
    and  eax, PHASE_MASK
    mov  [rdi + cell_i_t.mod_4], eax

    xor  [rdi + cell_i_t.entropy_arrow], ecx

    mov  edx, ecx
    xor  edx, 1
    mov  [rdi + cell_i_t.direction], edx

    dec  dword [rdi + cell_i_t.turns_to_close]
    jnz  .not_closed

    mov  dword [rdi + cell_i_t.closed], 1
    mov  eax, 1
    ret

.not_closed:
    xor  eax, eax
    ret

.already_closed:
    mov  eax, 1
    ret
