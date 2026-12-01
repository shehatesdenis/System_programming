CC = gcc
FASM = fasm
CFLAGS = -m32 -std=c11 -O2 -Wall -Wextra -Wpedantic -fno-pie
LDFLAGS = -m32 -no-pie -Wl,-z,noexecstack

.PHONY: all test clean
all: homework_exe

homework_exe: main.o hw.o
	$(CC) $(LDFLAGS) main.o hw.o -o $@

main.o: main.c
	$(CC) $(CFLAGS) -c $< -o $@

hw.o: hw.asm
	$(FASM) $< $@

test: homework_exe
	./homework_exe

clean:
	rm -f homework_exe main.o hw.o
