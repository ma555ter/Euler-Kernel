# Euler-Kernel — Точка входа для продолжения разработки (v2.2.0)

## 1. Окружение и железо
* **Машина:** Intel iMac, macOS 11.7.11 (Big Sur), VS Code 1.106.3 (автообновления отключены).
* **Стек сборки:** NASM 3.01 (`macho64` / `elf64`), Clang/GCC (`-O3 -mavx2`), Python 3.14 (`ctypes`).
* **Репозиторий:** `https://github.com` (ветка `main`, последний тег `v2.2.0`).

## 2. Философия и правила разработки (из шпаргалки)
* **Zero-branching:** никаких `cmp`/`jmp` в арифметике и топологии — только битовые маски, индексная адресация и арифметика по модулю.
* **Реентерабельность:** запрещена секция `.bss` и глобальное состояние в ASM; всё передаётся через указатели и регистры.
* **Алгебраический фундамент:**
  * Оператор **`!i` (`op_i`)** — проектор горизонта ($r_{\min} \ge 1$) с синхронизацией циклов $\text{НОК}(24, 21) = 168$.
  * **Ячейка БД (`168` байт = `21 qword`)** — 3D-кластер `5×5×5` (`125` ячеек = `21 000` байт) в топологии **бутылки Клейна / тора Мёбиуса** (перекрут по оси $X$: $y \to 4 - y$, центр горизонта $(2,2,2)$ стабилизирует ось октониона $e_7$).
  * **Плоскость Фано $PSL(2,7)$:** ориентированное умножение октонионов $\mathbb{O}$ (`e0..e7`) по 7 линиям.

## 3. Структура модулей (v2.2.0)
* `include/cell_i.inc`, `include/cell_168.inc`, `include/euler_kernel.h` — структуры и C-интерфейсы.
* `src/!i.asm` — базовый оператор `!i` (`op_i`, ~311 Mops/s).
* `src/klein_5x5x5.asm` — инициализация и шаг в бутылке Клейна (`klein_init_cluster`, `klein_step_168`).
* `src/fractal_db.asm` — линейный аллокатор арены (`125^N`), `db_fractal_unpack`, `db_fractal_archive`, скалярный `db_arena_rebase`.
* `src/fano_octonion.asm` — умножение октонионов по 7 линиям Фано (`fano_mul_octonion`).
* `src/db_ops.asm` — движок БД (`db_put` ~1.45 Mops/s, `db_get` ~9.91 Mops/s).
* `src/simd_avx2.asm` — 256-битные AVX2-ускорители (`db_arena_rebase_avx2`, `klein_step_cluster_avx2`, `fano_cluster_energy_avx2`).
* `euler_kernel/core.py` — Python API `EulerDB` + `trace()`.
* `euler_kernel/net.py` — 17-байтный бинарный TCP-сервер/клиент с кольцевой репликацией (`OP_REPL_PUT = 0x05`) и удалённой трассировкой (`OP_TRACE = 0x04`).
* `euler_kernel/cli.py` — интерактивная консоль `euler-cli`.
* `euler_kernel/web.py`, `euler_kernel/dashboard.py` — HTTP REST + RFC-6455 WebSocket-шлюз и 3D Canvas дашборд.

## 4. Команды быстрого старта
* **Сборка и все 11 тестов:** `make clean && make test`
* **Нативный бенчмарк C:** `make bench`
* **Интерактивная консоль:** `PYTHONPATH=. python3 -m euler_kernel.cli --standalone`
* **3D Веб-дашборд (http://127.0.0.1:8080):** `PYTHONPATH=. python3 -m euler_kernel.web --standalone`

## 5. Следующие задачи (v2.3.0+)
1. Протокол автосинхронизации новых узлов (`OP_SYNC`) при входе в кольцо репликации.
2. Упаковка в Docker / фоновый системный сервис (`launchd` для macOS / `systemd` для Linux).
