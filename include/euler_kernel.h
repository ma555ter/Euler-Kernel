#ifndef EULER_KERNEL_H
#define EULER_KERNEL_H

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct {
    uint32_t phase;
    uint32_t mod_4;
    uint32_t direction;
    uint32_t entropy_arrow;
    uint32_t next_unpack;
    uint32_t next_archive;
    uint32_t turns_to_close;
    uint32_t closed;
} cell_i_t;

uint32_t op_i(cell_i_t *cell);

#ifdef __cplusplus
}
#endif

#endif
