/*
 * hello.c - MSX-DOS Hello World Example
 *
 * This is a simple Hello World program for MSX-DOS.
 * It uses standard C library functions that work with MSX-DOS.
 *
 * Compile with:
 *   ../../../scripts/msx/compile-msxdos.sh hello.c
 *
 * Run on MSX:
 *   HELLO
 */

#include <stdio.h>

int main(void)
{
    printf("Hello, MSX World!\n");
    printf("Compiled with HI-TECH Z80 C\n");
    printf("\n");
    printf("This program runs on:\n");
    printf("  - MSX-DOS 1.x\n");
    printf("  - MSX-DOS 2.x\n");
    printf("  - Any MSX with disk drive\n");

    return 0;
}
