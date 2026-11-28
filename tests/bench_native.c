#define _POSIX_C_SOURCE 199309L
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <time.h>
#include "euler_kernel.h"

static inline double now_sec(void) {
    struct timespec ts;
    clock_gettime(CLOCK_MONOTONIC, &ts);
    return (double)ts.tv_sec + (double)ts.tv_nsec * 1e-9;
}

static void print_metric(const char *name, uint64_t ops, double elapsed) {
    double mops = ((double)ops / elapsed) / 1e6;
    double ns_op = (elapsed * 1e9) / (double)ops;
    printf("%-24s | %10llu ops | %7.2f ms | %8.2f Mops/s | %6.2f ns/op\n",
           name, (unsigned long long)ops, elapsed * 1000.0, mops, ns_op);
}

int main(void) {
    printf("=== Euler-Kernel Native C / x86-64 Assembly Benchmark ===\n\n");

    const uint64_t micro_iters = 10000000ULL;

    // 1. Базовый оператор !i (op_i)
    uint32_t cell_basic[8] = {1, 1, 0, 0, 2, 0, 0xFFFFFFFFU, 0};
    double t0 = now_sec();
    for (uint64_t i = 0; i < micro_iters; ++i) {
        op_i(cell_basic);
    }
    double t1 = now_sec();
    print_metric("op_i (!i step)", micro_iters, t1 - t0);

    // 2. Шаг по бутылке Клейна + цикл 24x21=168
    cell_168_t *cluster = (cell_168_t *)calloc(125, sizeof(cell_168_t));
    klein_init_cluster(cluster);
    cell_168_t *cur = &cluster[0];
    t0 = now_sec();
    for (uint64_t i = 0; i < micro_iters; ++i) {
        cur = klein_step_168(cur);
    }
    t1 = now_sec();
    if (cur == NULL) return 1;
    print_metric("klein_step_168", micro_iters, t1 - t0);

    // 3. Умножение октонионов на плоскости Фано
    cell_168_t a = { .e0 = 1, .e1 = 2, .e2 = -1, .e3 = 3, .e4 = 1, .e5 = -2, .e6 = 1, .e7 = 4 };
    cell_168_t b = { .e0 = -2, .e1 = 1, .e2 = 3, .e3 = -1, .e4 = 2, .e5 = 1, .e6 = -3, .e7 = 2 };
    cell_168_t dst = {0};
    t0 = now_sec();
    for (uint64_t i = 0; i < micro_iters; ++i) {
        fano_mul_octonion(&dst, &a, &b);
        a.e0 ^= (int32_t)i;
    }
    t1 = now_sec();
    if (dst.e7 == 0x7FFFFFFF) return 1;
    print_metric("fano_mul_octonion", micro_iters, t1 - t0);
    free(cluster);

    // 4. Фрактальная БД: 500 000 PUT и GET (арена на 30 000 кластеров)
    const uint64_t db_ops = 500000ULL;
    const uint64_t pool_size = 21000ULL * 30000ULL;
    void *pool = calloc(1, pool_size);
    if (!pool) {
        fprintf(stderr, "Failed to allocate arena pool\n");
        return 1;
    }

    arena_hdr_t arena = {0};
    if (!db_arena_init(&arena, pool, pool_size)) {
        fprintf(stderr, "db_arena_init failed\n");
        free(pool);
        return 1;
    }

    t0 = now_sec();
    for (uint64_t i = 1; i <= db_ops; ++i) {
        uint64_t key = i * 0x9E3779B97F4A7C15ULL;
        uint64_t val = i ^ 0xCAFEBABEDEADBEEFULL;
        if (db_put(&arena, key, val) == 0) {
            fprintf(stderr, "Arena OOM at key %llu\n", (unsigned long long)i);
            free(pool);
            return 1;
        }
    }
    t1 = now_sec();
    print_metric("db_put (fractal)", db_ops, t1 - t0);

    uint64_t out_val = 0;
    t0 = now_sec();
    for (uint64_t i = 1; i <= db_ops; ++i) {
        uint64_t key = i * 0x9E3779B97F4A7C15ULL;
        uint64_t expected = i ^ 0xCAFEBABEDEADBEEFULL;
        if (db_get(&arena, key, &out_val) != 1 || out_val != expected) {
            fprintf(stderr, "Verification failed at key %llu\n", (unsigned long long)i);
            free(pool);
            return 1;
        }
    }
    t1 = now_sec();
    print_metric("db_get (fractal)", db_ops, t1 - t0);

    printf("\nFractal Arena Stats: %llu active 5x5x5 clusters (%.2f MB used)\n",
           (unsigned long long)arena.levels, (double)arena.offset / (1024.0 * 1024.0));

    free(pool);
    return 0;
}
