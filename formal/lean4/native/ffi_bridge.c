#include <lean/lean.h>
#include <stdint.h>

typedef struct {
    uint32_t phase;
    uint32_t mod_4;
    uint32_t direction;
    uint32_t entropy_arrow;
    uint32_t next_unpack;
    uint32_t next_archive;
    uint32_t turns_to_close;
    uint32_t closed;
} Cell32;

extern uint32_t step_cell(Cell32 *c);

// Мост Lean 4 -> NASM (_step_cell) -> Lean 4
LEAN_EXPORT lean_obj_res lean_step_cell_native(b_lean_obj_arg cell_obj) {
    Cell32 c;
    c.phase          = lean_ctor_get_uint32(cell_obj, 0);
    c.mod_4          = lean_ctor_get_uint32(cell_obj, 4);
    c.direction      = lean_ctor_get_uint32(cell_obj, 8);
    c.entropy_arrow  = lean_ctor_get_uint32(cell_obj, 12);
    c.next_unpack    = lean_ctor_get_uint32(cell_obj, 16);
    c.next_archive   = lean_ctor_get_uint32(cell_obj, 20);
    c.turns_to_close = lean_ctor_get_uint32(cell_obj, 24);
    c.closed         = lean_ctor_get_uint8(cell_obj, 28) ? 1 : 0;

    uint32_t ret_eax = step_cell(&c);

    lean_object *new_cell = lean_alloc_ctor(0, 0, 29);
    lean_ctor_set_uint32(new_cell, 0,  c.phase);
    lean_ctor_set_uint32(new_cell, 4,  c.mod_4);
    lean_ctor_set_uint32(new_cell, 8,  c.direction);
    lean_ctor_set_uint32(new_cell, 12, c.entropy_arrow);
    lean_ctor_set_uint32(new_cell, 16, c.next_unpack);
    lean_ctor_set_uint32(new_cell, 20, c.next_archive);
    lean_ctor_set_uint32(new_cell, 24, c.turns_to_close);
    lean_ctor_set_uint8(new_cell,  28, c.closed ? 1 : 0);

    lean_object *pair = lean_alloc_ctor(0, 2, 0);
    lean_ctor_set(pair, 0, new_cell);
    lean_ctor_set(pair, 1, lean_box_uint32(ret_eax));
    return pair;
}

// Точка входа для интерпретатора `lean --run`
LEAN_EXPORT lean_obj_res l_EulerKernel_step__cell__native(b_lean_obj_arg cell_obj) {
    return lean_step_cell_native(cell_obj);
}
