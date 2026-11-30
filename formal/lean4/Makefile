UNAME_S := $(shell uname -s)
LEAN_SYSROOT := $(shell lean --print-prefix)
INC_DIR := $(shell find ../.. -maxdepth 2 -name "cell_168.inc" -exec dirname {} \; | head -n 1)

ifeq ($(UNAME_S),Darwin)
  NASM_FMT := macho64
  CC := clang
  LDFLAGS := -shared -undefined dynamic_lookup
  LIB_EXT := dylib
else
  NASM_FMT := elf64
  CC := gcc
  LDFLAGS := -shared -Wl,-Bsymbolic
  LIB_EXT := so
endif

LIB_TARGET := native/libcell_native.$(LIB_EXT)
OBJS := native/cell_i.o native/fano_octonion.o native/klein_5x5x5.o native/simd_avx2.o native/fractal_db.o native/db_ops.o native/ffi_bridge.o native/db_verify.o

.PHONY: all native test clean

all: test

native: $(LIB_TARGET)

native/cell_i.o: native/cell_i_macos.asm
	nasm -f $(NASM_FMT) native/cell_i_macos.asm -o native/cell_i.o

native/fano_octonion.o: ../../src/fano_octonion.asm
	nasm -f $(NASM_FMT) -I"$(INC_DIR)/" ../../src/fano_octonion.asm -o native/fano_octonion.o

native/klein_5x5x5.o: ../../src/klein_5x5x5.asm
	nasm -f $(NASM_FMT) -I"$(INC_DIR)/" ../../src/klein_5x5x5.asm -o native/klein_5x5x5.o

native/simd_avx2.o: ../../src/simd_avx2.asm
	nasm -f $(NASM_FMT) -I"$(INC_DIR)/" ../../src/simd_avx2.asm -o native/simd_avx2.o

native/fractal_db.o: ../../src/fractal_db.asm
	nasm -f $(NASM_FMT) -I"$(INC_DIR)/" ../../src/fractal_db.asm -o native/fractal_db.o

native/db_ops.o: ../../src/db_ops.asm
	nasm -f $(NASM_FMT) -I"$(INC_DIR)/" ../../src/db_ops.asm -o native/db_ops.o

native/ffi_bridge.o: native/ffi_bridge.c
	$(CC) -O2 -fPIC -c native/ffi_bridge.c -I"$(LEAN_SYSROOT)/include" -o native/ffi_bridge.o

native/db_verify.o: native/db_verify.c
	$(CC) -O2 -fPIC -c native/db_verify.c -I"$(LEAN_SYSROOT)/include" -o native/db_verify.o

$(LIB_TARGET): $(OBJS)
	$(CC) $(LDFLAGS) $(OBJS) -o $(LIB_TARGET)

test: $(LIB_TARGET)
	lake env lean --load-dynlib=$(LIB_TARGET) --run EulerKernelLean4/VerifyNative.lean

clean:
	rm -f native/*.o native/*.dylib native/*.so
