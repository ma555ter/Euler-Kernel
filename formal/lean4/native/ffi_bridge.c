#include <lean/lean.h>
#include <stdint.h>
#include <string.h>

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

typedef struct __attribute__((packed)) {
    uint8_t  phase;
    uint8_t  mod_4;
    uint8_t  direction;
    uint8_t  entropy_arrow;
    uint8_t  cycle_24;
    uint8_t  cycle_21;
    uint8_t  turns_to_close;
    uint8_t  closed;
    int64_t  fano_lines[7];                 // +8..+63 (56 bytes)
    int32_t  e0, e1, e2, e3, e4, e5, e6, e7; // +64..+95 (32 bytes)
    uint64_t parent_ptr;                    // +96
    uint64_t sub_cluster_ptr;               // +104
    uint64_t neighbors[6];                  // +112..+159 (48 bytes)
    uint64_t payload;                       // +160..+167 (8 bytes)
} Cell168_C;

_Static_assert(sizeof(Cell168_C) == 168, "Cell168_C must be exactly 168 bytes");
_Static_assert(offsetof(Cell168_C, e0) == 64, "e0 offset must match cell_168_t.e0");

extern uint32_t step_cell(Cell32 *c);
extern void fano_mul_octonion(Cell168_C *dst, const Cell168_C *a, const Cell168_C *b);

void klein_step_168(void) {}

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

LEAN_EXPORT lean_obj_res l_EulerKernel_step__cell__native(b_lean_obj_arg cell_obj) {
    return lean_step_cell_native(cell_obj);
}

static inline int32_t unbox_lean_int32(b_lean_obj_arg obj) {
    if (lean_is_scalar(obj)) {
        return (int32_t)(intptr_t)lean_unbox(obj);
    }
    return (int32_t)lean_int64_of_int(obj);
}

LEAN_EXPORT lean_obj_res lean_octo_mul_native(b_lean_obj_arg a_obj, b_lean_obj_arg b_obj) {
    Cell168_C ca, cb, cdst;
    memset(&ca, 0, sizeof(ca));
    memset(&cb, 0, sizeof(cb));
    memset(&cdst, 0, sizeof(cdst));

    ca.e0 = unbox_lean_int32(lean_ctor_get(a_obj, 0));
    ca.e1 = unbox_lean_int32(lean_ctor_get(a_obj, 1));
    ca.e2 = unbox_lean_int32(lean_ctor_get(a_obj, 2));
    ca.e3 = unbox_lean_int32(lean_ctor_get(a_obj, 3));
    ca.e4 = unbox_lean_int32(lean_ctor_get(a_obj, 4));
    ca.e5 = unbox_lean_int32(lean_ctor_get(a_obj, 5));
    ca.e6 = unbox_lean_int32(lean_ctor_get(a_obj, 6));
    ca.e7 = unbox_lean_int32(lean_ctor_get(a_obj, 7));

    cb.e0 = unbox_lean_int32(lean_ctor_get(b_obj, 0));
    cb.e1 = unbox_lean_int32(lean_ctor_get(b_obj, 1));
    cb.e2 = unbox_lean_int32(lean_ctor_get(b_obj, 2));
    cb.e3 = unbox_lean_int32(lean_ctor_get(b_obj, 3));
    cb.e4 = unbox_lean_int32(lean_ctor_get(b_obj, 4));
    cb.e5 = unbox_lean_int32(lean_ctor_get(b_obj, 5));
    cb.e6 = unbox_lean_int32(lean_ctor_get(b_obj, 6));
    cb.e7 = unbox_lean_int32(lean_ctor_get(b_obj, 7));

    fano_mul_octonion(&cdst, &ca, &cb);

    lean_object *res = lean_alloc_ctor(0, 8, 0);
    lean_ctor_set(res, 0, lean_int_to_int(cdst.e0));
    lean_ctor_set(res, 1, lean_int_to_int(cdst.e1));
    lean_ctor_set(res, 2, lean_int_to_int(cdst.e2));
    lean_ctor_set(res, 3, lean_int_to_int(cdst.e3));
    lean_ctor_set(res, 4, lean_int_to_int(cdst.e4));
    lean_ctor_set(res, 5, lean_int_to_int(cdst.e5));
    lean_ctor_set(res, 6, lean_int_to_int(cdst.e6));
    lean_ctor_set(res, 7, lean_int_to_int(cdst.e7));
    return res;
}

LEAN_EXPORT lean_obj_res l_EulerKernel_octo__mul__native(b_lean_obj_arg a_obj, b_lean_obj_arg b_obj) {
    return lean_octo_mul_native(a_obj, b_obj);
}
