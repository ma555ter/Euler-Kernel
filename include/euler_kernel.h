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
    uint64_t fano_lines[7];

    // Слоты 8..11: Октонионный базис O (32 байта)
    int32_t  e0, e1, e2, e3, e4, e5, e6, e7;

    // Слоты 12..19: Бутылка Клейна и фрактал (64 байта)
    uint64_t parent_ptr;
    uint64_t sub_cluster_ptr;
    uint64_t neighbors[6];

    // Слот 20: Полезная нагрузка БД (8 байт)
    uint64_t payload;
} cell_168_t;

_Static_assert(sizeof(cell_168_t) == 168, "cell_168_t must be exactly 168 bytes");

uint32_t    op_i(void *cell);
void        klein_init_cluster(cell_168_t *cluster);
cell_168_t* klein_step_168(cell_168_t *cell);

#ifdef __cplusplus
}
#endif

#endif
