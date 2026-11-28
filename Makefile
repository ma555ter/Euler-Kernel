ASM      = nasm
CC       = clang
ASMFLAGS = -f macho64 -Iinclude/
CFLAGS   = -O2 -Wall -Wextra -arch x86_64 -Iinclude/

SRC_I    = src/!i.asm
SRC_KL   = src/klein_5x5x5.asm
SRC_FR   = src/fractal_db.asm
SRC_FN   = src/fano_octonion.asm
SRC_DB   = src/db_ops.asm

OBJ_I    = build/op_i.o
OBJ_KL   = build/klein_5x5x5.o
OBJ_FR   = build/fractal_db.o
OBJ_FN   = build/fano_octonion.o
OBJ_DB   = build/db_ops.o
LIB_OUT  = build/libeuler.dylib

all: $(LIB_OUT)

build:
	mkdir -p build

$(OBJ_I): $(SRC_I) include/cell_i.inc | build
	$(ASM) $(ASMFLAGS) "$(SRC_I)" -o $(OBJ_I)

$(OBJ_KL): $(SRC_KL) include/cell_168.inc | build
	$(ASM) $(ASMFLAGS) "$(SRC_KL)" -o $(OBJ_KL)

$(OBJ_FR): $(SRC_FR) include/cell_168.inc | build
	$(ASM) $(ASMFLAGS) "$(SRC_FR)" -o $(OBJ_FR)

$(OBJ_FN): $(SRC_FN) include/cell_168.inc | build
	$(ASM) $(ASMFLAGS) "$(SRC_FN)" -o $(OBJ_FN)

$(OBJ_DB): $(SRC_DB) include/cell_168.inc | build
	$(ASM) $(ASMFLAGS) "$(SRC_DB)" -o $(OBJ_DB)

$(LIB_OUT): $(OBJ_I) $(OBJ_KL) $(OBJ_FR) $(OBJ_FN) $(OBJ_DB)
	$(CC) -arch x86_64 -dynamiclib $(OBJ_I) $(OBJ_KL) $(OBJ_FR) $(OBJ_FN) $(OBJ_DB) -o $(LIB_OUT)

clean:
	rm -rf build

.PHONY: all clean
