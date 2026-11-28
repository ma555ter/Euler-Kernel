#ifndef EULER_KERNEL_H
#define EULER_KERNEL_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct {
    // Слот 0: Управляющее слово !i (8 байт)
    uint8_t  phase;
    uint8_t  mod_4;
    uint8_t  direction;
    uint8_t  entropy_arrow;
    uint8_t  cycle_24;
    uint8_t  cycle_21;
    uint8_t  turns_to_close;
    uint8_t  closed;

    // Слоты 1..7: 7 линий плоскости Фано (56 байт)
    uint64_t fano_lines;

    // Слоты 8..11: Октонионный базис O (32 байта)
    int32_t  e0, e1, e2, e3, e4, e5, e6, e7;

    // Слоты 12..19: Бутылка Клейна и фрактал (64 байта)
    uint64_t parent_ptr;
    uint64_t sub_cluster_ptr;
    uint64_t neighbors;

    // Слот 20: Полезная нагрузка БД (8 байт)
    uint64_t payload;
} cell_168_t;

typedef struct {
    uint64_t base_ptr;
    uint64_t capacity;
    uint64_t offset;
    uint64_t levels;
} arena_hdr_t;

_Static_assert(sizeof(cell_168_t) == 168, "cell_168_t must be exactly 168 bytes");

uint32_t    op_i(void *cell);
void        klein_init_cluster(cell_168_t *cluster);
cell_168_t* klein_step_168(cell_168_t *cell);

cell_168_t* db_arena_init(arena_hdr_t *arena, void *mem_pool, uint64_t capacity);
cell_168_t* db_fractal_unpack(arena_hdr_t *arena, cell_168_t *cell);
uint64_t    db_fractal_archive(cell_168_t *cell);

void        fano_mul_octonion(cell_168_t *dst, const cell_168_t *a, const cell_168_t *b);
cell_168_t* fano_klein_interact(cell_168_t *cell);

uint32_t    db_put(arena_hdr_t *arena, uint64_t key, uint64_t value);
uint32_t    db_get(arena_hdr_t *arena, uint64_t key, uint64_t *out_value);

#ifdef __cplusplus
}
#endif

#endif
