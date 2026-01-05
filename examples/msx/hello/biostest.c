/*
 * biostest.c - MSX BIOS wrapper test program
 *
 * This program tests the MSX BIOS wrapper functions from libmsx.lib
 *
 * Compile with:
 *   ../../../scripts/msx/compile-msxdos.sh biostest.c
 */

#include <msx/bios.h>

/* Print a string using chput */
void print(char *s)
{
    while (*s) {
        chput(*s++);
    }
}

/* Print a number (0-255) */
void print_num(int n)
{
    if (n >= 100) {
        chput('0' + n / 100);
        n %= 100;
    }
    if (n >= 10) {
        chput('0' + n / 10);
        n %= 10;
    }
    chput('0' + n);
}

int main(void)
{
    int stick;
    int trig;

    /* Clear screen and beep */
    cls();
    beep();

    /* Print title */
    posit(10, 1);
    print("MSX BIOS Wrapper Test");

    /* Test chput */
    posit(1, 4);
    print("chput test: ");
    chput('A');
    chput('B');
    chput('C');

    /* Test posit */
    posit(1, 6);
    print("posit test: cursor at (1,6)");

    /* Test joystick read */
    posit(1, 8);
    print("gtstck(0) = ");
    stick = gtstck(0);
    print_num(stick);
    print(" (cursor keys)");

    /* Test trigger read */
    posit(1, 10);
    print("gttrig(0) = ");
    trig = gttrig(0);
    print_num(trig & 0xFF);
    print(" (space bar)");

    /* Prompt to exit */
    posit(1, 14);
    print("Press SPACE to exit...");

    /* Wait for space bar */
    while (!gttrig(0)) {
        /* Show joystick status */
        posit(1, 12);
        print("Joystick: ");
        stick = gtstck(0);
        print_num(stick);
        print("  ");
    }

    /* Final beep */
    beep();

    posit(1, 16);
    print("Test complete!");

    return 0;
}
