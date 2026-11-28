%ifndef CELL_168_INC
%define CELL_168_INC

%define CELL_SIZE           168
%define CELL_QWORDS         21      ; 21 * 8 = 168 байт
%define CLUSTER_DIM         5
%define CLUSTER_CELLS       125     ; 5 * 5 * 5
%define CLUSTER_BYTES       21000   ; 125 * 168
%define PHASE_MASK          3

; Индексы соседей в массиве neighbors
%define NEIGH_PX            0       ; +X (Линия Фано L1)
%define NEIGH_NX            1       ; -X (Перекрут Клейна по Y)
%define NEIGH_PY            2       ; +Y (Линия Фано L2)
%define NEIGH_NY            3       ; -Y
%define NEIGH_PZ            4       ; +Z (Линия Фано L3)
%define NEIGH_NZ            5       ; -Z

; Структура ячейки БД: ровно 168 байт (21 qword)
struc cell_168_t
    ; --- Слот 0 (+0..+7): Управляющее слово !i (8 байт) ---
    .phase:             resb 1  ; +0  Текущая фаза (0..3)
    .mod_4:             resb 1  ; +1  Остаток mod 4 с учётом entropy_arrow
    .direction:         resb 1  ; +2  0 = unpack, 1 = archive
    .entropy_arrow:     resb 1  ; +3  0 = forward, 1 = backward
    .cycle_24:          resb 1  ; +4  Счётчик цикла 24 (0..23)
    .cycle_21:          resb 1  ; +5  Счётчик цикла 21 (0..20)
    .turns_to_close:    resb 1  ; +6  Оставшиеся такты до полного оборота (168)
    .closed:            resb 1  ; +7  Флаг закрытия цикла (1 на 168-м такте)

    ; --- Слоты 1..7 (+8..+63): 7 линий плоскости Фано (56 байт) ---
    .fano_lines:        resq 7  ; +8  L1..L7

    ; --- Слоты 8..11 (+64..+95): Октонионный базис O (32 байта) ---
    .e0:                resd 1  ; +64 Скалярная часть Re(Psi)
    .e1:                resd 1  ; +68 Поколение 1 (ось X)
    .e2:                resd 1  ; +72 Поколение 1 (ось X)
    .e3:                resd 1  ; +76 Поколение 2 (ось Y)
    .e4:                resd 1  ; +80 Поколение 2 (ось Y)
    .e5:                resd 1  ; +84 Поколение 3 (ось Z)
    .e6:                resd 1  ; +88 Поколение 3 (ось Z)
    .e7:                resd 1  ; +92 Стабилизатор горизонта e7

    ; --- Слоты 12..19 (+96..+159): Бутылка Клейна и фрактал (64 байта) ---
    .parent_ptr:        resq 1  ; +96  Указатель на родительскую ячейку
    .sub_cluster_ptr:   resq 1  ; +104 Указатель на вложенный кластер 5x5x5
    .neighbors:         resq 6  ; +112 Указатели на 6 соседей (±X, ±Y, ±Z)

    ; --- Слот 20 (+160..+167): Полезная нагрузка БД (8 байт) ---
    .payload:           resq 1  ; +160 Данные БД (синхронизация на 168-м такте)
endstruc

%endif
