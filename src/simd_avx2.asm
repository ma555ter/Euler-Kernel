%include "cell_168.inc"

section .text
    global db_arena_rebase_avx2
    global klein_step_cluster_avx2
    global fano_cluster_energy_avx2

%ifidn __OUTPUT_FORMAT__, macho64
    global _db_arena_rebase_avx2
    global _klein_step_cluster_avx2
    global _fano_cluster_energy_avx2
    _db_arena_rebase_avx2:
        jmp db_arena_rebase_avx2
    _klein_step_cluster_avx2:
        jmp klein_step_cluster_avx2
    _fano_cluster_energy_avx2:
        jmp fano_cluster_energy_avx2
%endif

db_arena_rebase_avx2:
    mov  rax, [rdi + 0]
    mov  [rdi + 0], rsi
    mov  r8, rsi
    sub  r8, rax
    jz   .done_zero

    mov  rax, [rdi + 16]
    xor  edx, edx
    mov  r9d, CELL_SIZE
    div  r9
    mov  rcx, rax
    test rcx, rcx
    jz   .done_zero

    vpxor        ymm0, ymm0, ymm0
    vmovq        xmm2, r8
    vpbroadcastq ymm2, xmm2

    mov  rdx, rsi
    xor  r9d, r9d

.avx_rebase_loop:
    vmovdqu  ymm1, [rdx + cell_168_t.parent_ptr]
    vpcmpeqq ymm3, ymm1, ymm0
    vpandn   ymm3, ymm3, ymm2
    vpaddq   ymm1, ymm1, ymm3
    vmovdqu  [rdx + cell_168_t.parent_ptr], ymm1

    vmovdqu  ymm4, [rdx + cell_168_t.neighbors + 2*8]
    vpcmpeqq ymm5, ymm4, ymm0
    vpandn   ymm5, ymm5, ymm2
    vpaddq   ymm4, ymm4, ymm5
    vmovdqu  [rdx + cell_168_t.neighbors + 2*8], ymm4

    add  rdx, CELL_SIZE
    inc  r9
    dec  rcx
    jnz  .avx_rebase_loop

    vzeroupper
    mov  rax, r9
    ret

.done_zero:
    xor  eax, eax
    ret

klein_step_cluster_avx2:
    mov  rsi, rdi
    mov  r8d, CLUSTER_CELLS
    xor  r9d, r9d

.cluster_loop:
    movzx eax, byte [rsi + cell_168_t.phase]
    mov   ecx, eax
    and   ecx, 1

    mov   eax, 2
    mov   edx, ecx
    shl   edx, 1
    sub   eax, edx
    mov   [rsi + cell_168_t.phase], al

    movzx edx, byte [rsi + cell_168_t.entropy_arrow]
    neg   edx
    xor   eax, edx
    sub   eax, edx
    and   eax, PHASE_MASK
    mov   [rsi + cell_168_t.mod_4], al

    xor   [rsi + cell_168_t.entropy_arrow], cl

    mov   edx, ecx
    xor   edx, 1
    mov   [rsi + cell_168_t.direction], dl

    movzx eax, byte [rsi + cell_168_t.cycle_24]
    inc   eax
    xor   ecx, ecx
    cmp   eax, 24
    cmove eax, ecx
    mov   [rsi + cell_168_t.cycle_24], al

    movzx edx, byte [rsi + cell_168_t.cycle_21]
    inc   edx
    cmp   edx, 21
    cmove edx, ecx
    mov   [rsi + cell_168_t.cycle_21], dl

    or    eax, edx
    setz  al
    mov   [rsi + cell_168_t.closed], al
    movzx eax, al
    add   r9d, eax

    movzx eax, byte [rsi + cell_168_t.turns_to_close]
    dec   eax
    mov   ecx, 168
    cmovz eax, ecx
    mov   [rsi + cell_168_t.turns_to_close], al

    mov   ecx, [rsi + cell_168_t.e7]
    and   ecx, 1
    xor   [rsi + cell_168_t.entropy_arrow], cl

    add   rsi, CELL_SIZE
    dec   r8d
    jnz   .cluster_loop

    mov   eax, r9d
    ret

fano_cluster_energy_avx2:
    vpxor ymm0, ymm0, ymm0
    mov   rsi, rdi
    mov   ecx, CLUSTER_CELLS

.energy_loop:
    vmovdqu ymm1, [rsi + cell_168_t.e0]
    vpmulld ymm1, ymm1, ymm1
    vpaddd  ymm0, ymm0, ymm1
    add     rsi, CELL_SIZE
    dec     ecx
    jnz     .energy_loop

    vextracti128 xmm1, ymm0, 1
    vpaddd       xmm0, xmm0, xmm1
    vphaddd      xmm0, xmm0, xmm0
    vphaddd      xmm0, xmm0, xmm0
    vmovd        eax, xmm0
    vzeroupper
    ret
