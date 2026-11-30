#include <lean/lean.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

typedef struct __attribute__((packed)) {
    uint8_t  phase, mod_4, direction, entropy_arrow;
    uint8_t  cycle_24, cycle_21, turns_to_close, closed;
    int64_t  fano_0, fano_1, fano_2, fano_3, fano_4, fano_5, fano_6;
    int32_t  e0, e1, e2, e3, e4, e5, e6, e7;
    uint64_t parent_ptr;
    uint64_t sub_cluster_ptr;
    uint64_t neigh_px, neigh_nx, neigh_py, neigh_ny, neigh_pz, neigh_nz;
    uint64_t payload;
} Cell168_DB;

typedef struct {
    void    *base_ptr;
    uint64_t capacity;
    uint64_t offset;
    uint64_t levels;
} ArenaHdr_DB;

extern Cell168_DB* db_arena_init(ArenaHdr_DB *arena_hdr, void *mem_pool, uint64_t capacity);
extern uint64_t db_fractal_archive(Cell168_DB *cell);
extern uint64_t db_arena_rebase(ArenaHdr_DB *arena, void *new_base);
extern uint32_t db_put(ArenaHdr_DB *arena, uint64_t key, uint64_t value);
extern uint32_t db_get(ArenaHdr_DB *arena, uint64_t key, uint64_t *out_value);

LEAN_EXPORT lean_obj_res lean_verify_fractal_db_native(b_lean_obj_arg unit) {
    (void)unit;
    const size_t POOL_BYTES = 8 * 1024 * 1024;
    void *pool1 = calloc(1, POOL_BYTES);
    uint64_t *keys = (uint64_t *)malloc(1000 * sizeof(uint64_t));
    uint64_t *vals = (uint64_t *)malloc(1000 * sizeof(uint64_t));
    if (!pool1 || !keys || !vals) {
        free(pool1); free(keys); free(vals);
        return lean_box_uint32(99);
    }

    ArenaHdr_DB arena;
    memset(&arena, 0, sizeof(arena));

    Cell168_DB *root = db_arena_init(&arena, pool1, POOL_BYTES);
    if (!root || arena.levels != 1 || arena.offset != 21000) {
        free(pool1); free(keys); free(vals);
        return lean_box_uint32(10);
    }

    for (uint64_t i = 0; i < 1000; i++) {
        uint64_t k = (i < 500) ? (0x100000ULL + i * 7ULL)
                               : ((i % 37ULL) + ((i - 500ULL) / 37ULL) * 125ULL + 125ULL);
        uint64_t v = (k * 0x9E3779B97F4A7C15ULL) ^ 0xA5A5A5A55A5A5A5AULL;
        *(keys + i) = k;
        *(vals + i) = v;

        if (!db_put(&arena, k, v)) {
            free(pool1); free(keys); free(vals);
            return lean_box_uint32(11);
        }
    }

    if (arena.levels <= 1) {
        free(pool1); free(keys); free(vals);
        return lean_box_uint32(12);
    }

    for (uint64_t i = 0; i < 1000; i++) {
        uint64_t out = 0;
        if (db_get(&arena, *(keys + i), &out) != 1 || out != *(vals + i)) {
            free(pool1); free(keys); free(vals);
            return lean_box_uint32(13);
        }
    }

    uint64_t missing_out = 0;
    if (db_get(&arena, 0xDEADBEEFCAFEBABEULL, &missing_out) != 0) {
        free(pool1); free(keys); free(vals);
        return lean_box_uint32(14);
    }

    void *pool2 = malloc(POOL_BYTES);
    if (!pool2) {
        free(pool1); free(keys); free(vals);
        return lean_box_uint32(99);
    }
    memcpy(pool2, pool1, (size_t)arena.offset);
    memset(pool1, 0xCC, (size_t)arena.offset);
    free(pool1);

    uint64_t rebased_cells = db_arena_rebase(&arena, pool2);
    if (rebased_cells != arena.offset / 168) {
        free(pool2); free(keys); free(vals);
        return lean_box_uint32(15);
    }

    for (uint64_t i = 0; i < 1000; i++) {
        uint64_t out = 0;
        if (db_get(&arena, *(keys + i), &out) != 1 || out != *(vals + i)) {
            free(pool2); free(keys); free(vals);
            return lean_box_uint32(16);
        }
    }

    Cell168_DB *root2 = (Cell168_DB *)pool2;
    Cell168_DB *unpacked_cell = NULL;
    for (int i = 0; i < 125; i++) {
        if ((root2 + i)->sub_cluster_ptr != 0) {
            unpacked_cell = root2 + i;
            break;
        }
    }
    if (!unpacked_cell) {
        free(pool2); free(keys); free(vals);
        return lean_box_uint32(17);
    }

    Cell168_DB *sub = (Cell168_DB *)(uintptr_t)unpacked_cell->sub_cluster_ptr;
    uint64_t expected_fold = 0;
    for (int i = 0; i < 125; i++) {
        expected_fold ^= (sub + i)->payload;
        expected_fold = (expected_fold << 7) | (expected_fold >> (64 - 7));
    }

    uint64_t actual_fold = db_fractal_archive(unpacked_cell);
    if (actual_fold != expected_fold || unpacked_cell->payload != expected_fold || unpacked_cell->direction != 1) {
        free(pool2); free(keys); free(vals);
        return lean_box_uint32(18);
    }

    free(pool2); free(keys); free(vals);
    return lean_box_uint32(0);
}

LEAN_EXPORT lean_obj_res l_EulerKernel_verify__fractal__db__native(b_lean_obj_arg unit) {
    return lean_verify_fractal_db_native(unit);
}
