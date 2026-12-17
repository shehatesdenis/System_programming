# Лабораторная №8 — вариант 23

ИУ5-35Б Штыка Денис Александрович. Генератор задания: `[1, 6]`.

- `task1.asm`: TCP-крестики-нолики, режимы `server` и `client IPv4`, порт 39023.
- `task2.asm`: исследование косинусного ряда, аргументы `x eps`.
- `Lab_8_Report.ipynb`: полный код, алгоритмы, воспроизводимые ячейки, реальные выводы и таблица.
- `check.py`: сетевые проверки и независимый эталон mpmath с 60 знаками.
- `results.txt`: фактический вывод контрольного прогона.

Из корня проекта на Mac запустить `./run_fasm.sh`. В открывшемся Linux-контейнере:

```bash
cd Lab_8
fasm task1.asm task1.o
gcc -no-pie -Wl,-z,noexecstack task1.o -o task1.out
fasm task2.asm task2.o
gcc -no-pie -Wl,-z,noexecstack task2.o -lm -o task2.out
./task2.out 1 0.0001
./task1.out server
```

Во втором терминале Mac:

```bash
docker --context colima-fasm-x86 exec -it -w /system_programming/Lab_8 system-programming-fasm ./task1.out client 127.0.0.1
```

В Linux на другой машине вместо `127.0.0.1` указать IPv4 сервера. Для независимого тестирования из `Lab_8` на Mac с работающим контейнером или прямо в Linux: `python3 check.py` (нужен `mpmath==1.3.0`).

[Открыть отчёт в Colab](https://colab.research.google.com/github/shehatesdenis/System_programming/blob/main/Lab_8/Lab_8_Report.ipynb). Выполнить ячейки сверху вниз в среде CPU x86-64. Ноутбук содержит исходники и устанавливает недостающие инструменты; тест игры использует два реальных TCP-процесса в одной среде.

Точность ряда измеряется по первому попаданию частичной суммы в заданную абсолютную погрешность относительно известной правой части. Это не гарантия погрешности всех последующих частичных сумм. Диапазон eps: `1e-8..0.1`, максимум 100000000 слагаемых.
