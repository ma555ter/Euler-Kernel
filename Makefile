ASM     := nasm
UNAME_S := $(shell uname -s)

ifeq ($(UNAME_S),Darwin)
    CC       := clang
    ASMFLAGS := -f macho64 --prefix _ -Iinclude/
    ifeq ($(shell uname -m),arm64)
        PYTHON := arch -x86_64 /usr/bin/python3
    else
        PYTHON := python3
    endif
    CFLAGS   := -O3 -mavx2 -std=c11 -Wall -Wextra -arch x86_64 -Iinclude/
    LDFLAGS  := -arch x86_64 -dynamiclib
    LIB_EXT  := dylib
    RPATH_LD := -Wl,-rpath,@loader_path/../external/juvenile-sense/build
else
    CC       := gcc
    ASMFLAGS := -f elf64 -Iinclude/
    PYTHON   := python3
    CFLAGS   := -O3 -mavx2 -std=c11 -Wall -Wextra -Iinclude/
    LDFLAGS  := -shared -fPIC -Wl,-z,noexecstack
    LIB_EXT  := so
    RPATH_LD := -Wl,-rpath,'$$ORIGIN/../external/juvenile-sense/build'
endif

SRC_I      := src/!i.asm
SRC_KL     := src/klein_5x5x5.asm
SRC_FR     := src/fractal_db.asm
SRC_FN     := src/fano_octonion.asm
SRC_DB     := src/db_ops.asm
SRC_SIMD   := src/simd_avx2.asm
SRC_BRIDGE := src/bridge_504.asm

OBJS := build/op_i.o build/klein_5x5x5.o build/fractal_db.o build/fano_octonion.o build/db_ops.o build/simd_avx2.o
ifneq ($(wildcard $(SRC_BRIDGE)),)
    OBJS += build/bridge_504.o build/fractal_504.o build/avx2_batch.o
endif

JUVENILE_DIR := external/juvenile-sense
JUVENILE_LIB := $(JUVENILE_DIR)/build/libjuvenile_sense.$(LIB_EXT)

CFLAGS  += -I$(JUVENILE_DIR)/include
# External juvenile-sense objects are compiled directly into OBJS

LIB_OUT := build/libeuler.$(LIB_EXT)
BENCH   := build/bench_native

all: $(LIB_OUT)

$(JUVENILE_LIB):
	$(MAKE) -C $(JUVENILE_DIR) lib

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

build/bridge_504.o: $(SRC_BRIDGE) include/euler_juvenile_bridge.h | build
	$(ASM) $(ASMFLAGS) "$(SRC_BRIDGE)" -o $@


build/fractal_504.o: $(JUVENILE_DIR)/src/fractal_504.asm
	@mkdir -p build
	$(ASM) $(ASMFLAGS) -I$(JUVENILE_DIR)/include/ $< -o $@

build/avx2_batch.o: $(JUVENILE_DIR)/src/avx2_batch.asm
	@mkdir -p build
	$(ASM) $(ASMFLAGS) -I$(JUVENILE_DIR)/include/ $< -o $@

$(LIB_OUT): $(JUVENILE_LIB) $(OBJS)
	$(CC) $(LDFLAGS) $(OBJS) -o $@

test: $(LIB_OUT)
	PYTHONPATH=tests $(PYTHON) tests/test_op_i.py
	PYTHONPATH=tests $(PYTHON) tests/test_klein_168.py
	PYTHONPATH=tests $(PYTHON) tests/test_fractal.py
	PYTHONPATH=tests $(PYTHON) tests/test_fano.py
	PYTHONPATH=tests $(PYTHON) tests/test_db_api.py
	PYTHONPATH=tests $(PYTHON) tests/test_persistence.py
	PYTHONPATH=.:tests $(PYTHON) tests/test_pkg_and_net.py
	PYTHONPATH=. $(PYTHON) tests/test_cli.py
	PYTHONPATH=.:tests $(PYTHON) tests/test_simd_avx2.py
	PYTHONPATH=. $(PYTHON) tests/test_replication.py
	PYTHONPATH=. $(PYTHON) tests/test_web_gateway.py

clean:
	rm -rf build

.PHONY: all bench test clean
