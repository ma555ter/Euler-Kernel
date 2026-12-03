#ifndef EULER_JUVENILE_BRIDGE_H
#define EULER_JUVENILE_BRIDGE_H

#include <stdint.h>
#include "../external/juvenile-sense/include/juvenile_sense.h"

#ifdef __cplusplus
extern "C" {
#endif

/* Синхронизирует одиночный цикл 168 из Euler-Kernel с мета-контуром 504 / Plan B */
uint32_t sync_cell_with_504(FractalNode *node, uint32_t *euler_phase_168, uint32_t *euler_arrow);

/* Синхронизирует 8 параллельных контуров 168 с AVX2-батчем 504 */
void sync_8x_cells_with_avx2(Batch504 *batch, uint32_t phases_168[8], uint32_t arrows[8]);

#ifdef __cplusplus
}
#endif

#endif /* EULER_JUVENILE_BRIDGE_H */
