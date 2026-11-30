LEAN_SYSROOT := $(shell lean --print-prefix)

.PHONY: all native test clean

all: test

native: native/libcell_native.dylib

native/cell_i_macos.o: native/cell_i_macos.asm
	nasm -f macho64 native/cell_i_macos.asm -o native/cell_i_macos.o

native/ffi_bridge.o: native/ffi_bridge.c
	clang -O2 -c native/ffi_bridge.c -I"$(LEAN_SYSROOT)/include" -o native/ffi_bridge.o

native/libcell_native.dylib: native/cell_i_macos.o native/ffi_bridge.o
	clang -shared -undefined dynamic_lookup native/cell_i_macos.o native/ffi_bridge.o -o native/libcell_native.dylib

test: native
	lake env lean --load-dynlib=native/libcell_native.dylib --run EulerKernelLean4/VerifyNative.lean

clean:
	rm -f native/*.o native/*.dylib
