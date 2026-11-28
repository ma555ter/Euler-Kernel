ASM      = nasm
CC       = clang
ASMFLAGS = -f macho64 -Iinclude/
CFLAGS   = -O2 -Wall -Wextra -arch x86_64 -Iinclude/

SRC_I    = src/!i.asm
SRC_KL   = src/klein_5x5x5.asm
OBJ_I    = build/op_i.o
OBJ_KL   = build/klein_5x5x5.o
LIB_OUT  = build/libeuler.dylib

all: $(LIB_OUT)

build:
	mkdir -p build

$(OBJ_I): $(SRC_I) include/cell_i.inc | build
	$(ASM) $(ASMFLAGS) "$(SRC_I)" -o $(OBJ_I)

$(OBJ_KL): $(SRC_KL) include/cell_168.inc | build
	$(ASM) $(ASMFLAGS) "$(SRC_KL)" -o $(OBJ_KL)

$(LIB_OUT): $(OBJ_I) $(OBJ_KL)
	$(CC) -arch x86_64 -dynamiclib $(OBJ_I) $(OBJ_KL) -o $(LIB_OUT)

clean:
	rm -rf build

.PHONY: all clean
