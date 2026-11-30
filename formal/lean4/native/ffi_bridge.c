#include <lean/lean.h>
#include <stdint.h>
#include <stdlib.h>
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
    int64_t  fano_0, fano_1, fano_2, fano_3, fano_4, fano_5, fano_6;
    int32_t  e0, e1, e2, e3, e4, e5, e6, e7;
    uint64_t parent_ptr;
    uint64_t sub_cluster_ptr;
    uint64_t neigh_px, neigh_nx, neigh_py, neigh_ny, neigh_pz, neigh_nz;
    uint64_t payload;
} Cell168_C;

_Static_assert(sizeof(Cell168_C) == 168, "Cell168_C must be exactly 168 bytes");
_Static_assert(offsetof(Cell168_C, e0) == 64, "e0 offset must match cell_168_t.e0");
_Static_assert(offsetof(Cell168_C, neigh_px) == 112, "neighbors offset must match cell_168_t.neighbors");

extern uint32_t step_cell(Cell32 *c);
extern void fano_mul_octonion(Cell168_C *dst, const Cell168_C *a, const Cell168_C *b);
extern void klein_init_cluster(Cell168_C *cluster);
extern void klein_step_168(Cell168_C *cell);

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

LEAN_EXPORT lean_obj_res lean_verify_klein_5x5x5_native(b_lean_obj_arg unit) {
    (void)unit;
    Cell168_C *cluster = (Cell168_C *)calloc(125, sizeof(Cell168_C));
    if (!cluster) return lean_box_uint32(99);

    klein_init_cluster(cluster);

    uintptr_t base = (uintptr_t)cluster;
    uintptr_t end  = base + 125 * sizeof(Cell168_C);

    for (int z = 0; z < 5; z++) {
        for (int y = 0; y < 5; y++) {
            for (int x = 0; x < 5; x++) {
                int idx = (z * 5 + y) * 5 + x;
                Cell168_C *cur = cluster + idx;

                int expected_e7 = (x == 2 && y == 2 && z == 2) ? 1 : 0;
                if (cur->e7 != expected_e7) { free(cluster); return lean_box_uint32(2); }

                uint64_t *neigh_arr = &cur->neigh_px;
                for (int dir = 0; dir < 6; dir++) {
                    uintptr_t p = (uintptr_t)(*(neigh_arr + dir));
                    if (p < base || p >= end || ((p - base) % sizeof(Cell168_C)) != 0) {
                        free(cluster);
                        return lean_box_uint32(1);
                    }
                }

                Cell168_C *walk = cur;
                for (int s = 0; s < 5; s++) {
                    walk = (Cell168_C *)(uintptr_t)walk->neigh_px;
                }
                int expected_wrap_idx = (z * 5 + (4 - y)) * 5 + x;
                if (walk != (cluster + expected_wrap_idx)) { free(cluster); return lean_box_uint32(3); }

                for (int s = 0; s < 5; s++) {
                    walk = (Cell168_C *)(uintptr_t)walk->neigh_px;
                }
                if (walk != cur) { free(cluster); return lean_box_uint32(4); }
            }
        }
    }

    Cell168_C *c0 = cluster;
    for (int t = 1; t <= 336; t++) {
        klein_step_168(c0);
        if (c0->cycle_24 != (uint8_t)(t % 24) || c0->cycle_21 != (uint8_t)(t % 21)) {
            free(cluster);
            return lean_box_uint32(5);
        }
        uint8_t expected_closed = (t % 168 == 0) ? 1 : 0;
        if (c0->closed != expected_closed) {
            free(cluster);
            return lean_box_uint32(6);
        }
    }

    free(cluster);
    return lean_box_uint32(0);
}

LEAN_EXPORT lean_obj_res l_EulerKernel_verify__klein__5x5x5__native(b_lean_obj_arg unit) {
    return lean_verify_klein_5x5x5_native(unit);
}
