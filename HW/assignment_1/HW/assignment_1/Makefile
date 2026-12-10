CC = gcc
LD = ld
FASM = fasm
CFLAGS = -m32 -std=c11 -O2 -Wall -Wextra -Wpedantic -ffreestanding -fno-builtin -fno-stack-protector -fno-pie
LDFLAGS = -m elf_i386 -e _start -z noexecstack

.PHONY: all test clean
all: homework_exe

homework_exe: main.o hw.o
	$(LD) $(LDFLAGS) main.o hw.o -o $@

main.o: main.c
	$(CC) $(CFLAGS) -c $< -o $@

hw.o: hw.asm
	$(FASM) $< $@

test: homework_exe
	./homework_exe

clean:
	rm -f homework_exe main.o hw.o
