ASM      = nasm
CC       = clang
ASMFLAGS = -f macho64 -Iinclude/
CFLAGS   = -O2 -Wall -Wextra -arch x86_64 -Iinclude/

SRC_ASM  = src/!i.asm
OBJ_ASM  = build/op_i.o
LIB_OUT  = build/libeuler.dylib

all: $(LIB_OUT)

build:
	mkdir -p build

$(OBJ_ASM): $(SRC_ASM) include/cell_i.inc | build
	$(ASM) $(ASMFLAGS) "$(SRC_ASM)" -o $(OBJ_ASM)

$(LIB_OUT): $(OBJ_ASM)
	$(CC) -arch x86_64 -dynamiclib $(OBJ_ASM) -o $(LIB_OUT)

clean:
	rm -rf build

.PHONY: all clean
