LEAN_SYSROOT := $(shell lean --print-prefix)
INC_DIR := $(shell find ../.. -maxdepth 2 -name "cell_168.inc" -exec dirname {} \; | head -n 1)

.PHONY: all native test clean

all: test

native: native/libcell_native.dylib

native/cell_i_macos.o: native/cell_i_macos.asm
	nasm -f macho64 native/cell_i_macos.asm -o native/cell_i_macos.o

native/fano_octonion_macos.o: ../../src/fano_octonion.asm
	nasm -f macho64 -I"$(INC_DIR)/" ../../src/fano_octonion.asm -o native/fano_octonion_macos.o

native/klein_5x5x5_macos.o: ../../src/klein_5x5x5.asm
	nasm -f macho64 -I"$(INC_DIR)/" ../../src/klein_5x5x5.asm -o native/klein_5x5x5_macos.o

native/ffi_bridge.o: native/ffi_bridge.c
	clang -O2 -c native/ffi_bridge.c -I"$(LEAN_SYSROOT)/include" -o native/ffi_bridge.o

native/libcell_native.dylib: native/cell_i_macos.o native/fano_octonion_macos.o native/klein_5x5x5_macos.o native/ffi_bridge.o
	clang -shared -undefined dynamic_lookup native/cell_i_macos.o native/fano_octonion_macos.o native/klein_5x5x5_macos.o native/ffi_bridge.o -o native/libcell_native.dylib

test: native
	lake env lean --load-dynlib=native/libcell_native.dylib --run EulerKernelLean4/VerifyNative.lean

clean:
	rm -f native/.o native/.dylib
