.PHONY: all test clean

all: homework_exe

homework_exe: hw.asm main.c
	fasm hw.asm hw.o
	gcc -m32 -O2 -Wall -Wextra -ffreestanding -fno-pie -fno-stack-protector -c main.c -o main.o
	ld -m elf_i386 -e _start -z noexecstack main.o hw.o -o homework_exe

test: homework_exe
	./homework_exe

clean:
	rm -f hw.o main.o homework_exe
