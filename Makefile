ASM     := nasm
UNAME_S := $(shell uname -s)

ifeq ($(UNAME_S),Darwin)
    CC       := clang
    ASMFLAGS := -f macho64 -Iinclude/
    CFLAGS   := -O3 -mavx2 -std=c11 -Wall -Wextra -arch x86_64 -Iinclude/
    LDFLAGS  := -arch x86_64 -dynamiclib
    LIB_EXT  := dylib
else
    CC       := gcc
    ASMFLAGS := -f elf64 -Iinclude/
    CFLAGS   := -O3 -mavx2 -std=c11 -Wall -Wextra -Iinclude/
    LDFLAGS  := -shared -fPIC -Wl,-z,noexecstack
    LIB_EXT  := so
endif

SRC_I    := src/!i.asm
SRC_KL   := src/klein_5x5x5.asm
SRC_FR   := src/fractal_db.asm
SRC_FN   := src/fano_octonion.asm
SRC_DB   := src/db_ops.asm
SRC_SIMD := src/simd_avx2.asm

OBJS    := build/op_i.o build/klein_5x5x5.o build/fractal_db.o build/fano_octonion.o build/db_ops.o build/simd_avx2.o
LIB_OUT := build/libeuler.$(LIB_EXT)
BENCH   := build/bench_native

all: $(LIB_OUT)

build:
	mkdir -p build

build/op_i.o: $(SRC_I) include/cell_i.inc | build
	$(ASM) $(ASMFLAGS) "$(SRC_I)" -o $@

build/klein_5x5x5.o: $(SRC_KL) include/cell_168.inc | build
	$(ASM) $(ASMFLAGS) "$(SRC_KL)" -o $@

build/fractal_db.o: $(SRC_FR) include/cell_168.inc | build
	$(ASM) $(ASMFLAGS) "$(SRC_FR)" -o $@

build/fano_octonion.o: $(SRC_FN) include/cell_168.inc | build
	$(ASM) $(ASMFLAGS) "$(SRC_FN)" -o $@

build/db_ops.o: $(SRC_DB) include/cell_168.inc | build
	$(ASM) $(ASMFLAGS) "$(SRC_DB)" -o $@

build/simd_avx2.o: $(SRC_SIMD) include/cell_168.inc | build
	$(ASM) $(ASMFLAGS) "$(SRC_SIMD)" -o $@

$(LIB_OUT): $(OBJS)
	$(CC) $(LDFLAGS) $(OBJS) -o $(LIB_OUT)

$(BENCH): tests/bench_native.c include/euler_kernel.h $(OBJS)
	$(CC) $(CFLAGS) tests/bench_native.c $(OBJS) -o $(BENCH)

bench: $(BENCH)
	./$(BENCH)

test: $(LIB_OUT)
	PYTHONPATH=tests python3 tests/test_op_i.py
	PYTHONPATH=tests python3 tests/test_klein_168.py
	PYTHONPATH=tests python3 tests/test_fractal.py
	PYTHONPATH=tests python3 tests/test_fano.py
	PYTHONPATH=tests python3 tests/test_db_api.py
	PYTHONPATH=tests python3 tests/test_persistence.py
	PYTHONPATH=.:tests python3 tests/test_pkg_and_net.py
	PYTHONPATH=. python3 tests/test_cli.py
	PYTHONPATH=.:tests python3 tests/test_simd_avx2.py
	PYTHONPATH=. python3 tests/test_replication.py
	PYTHONPATH=. python3 tests/test_web_gateway.py

clean:
	rm -rf build

.PHONY: all bench test clean

# --- juvenile-sense (Fractal 504 FSM & AVX2 Batch) ---
JUVENILE_DIR = external/juvenile-sense
JUVENILE_LIB = $(JUVENILE_DIR)/build/libjuvenile_sense.so

CFLAGS  += -I$(JUVENILE_DIR)/include
LDFLAGS += -L$(JUVENILE_DIR)/build -ljuvenile_sense -Wl,-rpath,'$$ORIGIN/../$(JUVENILE_DIR)/build'

$(JUVENILE_LIB):
	$(MAKE) -C $(JUVENILE_DIR) lib
