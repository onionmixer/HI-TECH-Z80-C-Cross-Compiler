/*
 * msxhello.c - MSX BIOS Hello World Example
 *
 * This example uses MSX BIOS calls directly instead of
 * standard C library functions. This is useful for:
 *   - Smaller code size
 *   - Direct hardware access
 *   - Game development
 *
 * Compile with:
 *   ../../../scripts/msx/compile-msxdos.sh msxhello.c
 *
 * Note: This uses inline assembly for BIOS calls since
 * the MSX BIOS wrapper library is not yet built.
 */

/* MSX BIOS entry points */
#define BIOS_CHPUT  0x00A2  /* Output character */
#define BIOS_CLS    0x00C3  /* Clear screen */
#define BIOS_POSIT  0x00C6  /* Set cursor position */
#define BIOS_BEEP   0x00C0  /* Beep sound */

/* Output a character using MSX BIOS */
void msx_putchar(char c)
{
#asm
    ld      hl,2
    add     hl,sp
    ld      a,(hl)      ; Get character from stack
    call    00A2h       ; BIOS CHPUT
#endasm
}

/* Output a string using MSX BIOS */
void msx_print(char *str)
{
    while (*str) {
        msx_putchar(*str++);
    }
}

/* Clear screen using MSX BIOS */
void msx_cls(void)
{
#asm
    call    00C3h       ; BIOS CLS
#endasm
}

/* Set cursor position using MSX BIOS */
void msx_locate(int x, int y)
{
#asm
    ld      hl,2
    add     hl,sp
    ld      a,(hl)      ; Y position
    inc     hl
    inc     hl
    ld      h,(hl)      ; X position (in H for BIOS)
    ld      l,a         ; Y position (in L for BIOS)
    call    00C6h       ; BIOS POSIT
#endasm
}

/* Beep sound using MSX BIOS */
void msx_beep(void)
{
#asm
    call    00C0h       ; BIOS BEEP
#endasm
}

int main(void)
{
    int i;

    /* Clear screen */
    msx_cls();

    /* Print title at top */
    msx_locate(10, 1);
    msx_print("MSX BIOS Demo");

    /* Print message */
    msx_locate(5, 5);
    msx_print("Hello from MSX BIOS!");

    msx_locate(5, 7);
    msx_print("This uses direct BIOS calls");

    msx_locate(5, 8);
    msx_print("instead of printf().");

    /* Show some cursor positioning */
    msx_locate(5, 11);
    msx_print("Cursor positioning demo:");

    for (i = 0; i < 10; i++) {
        msx_locate(5 + i * 2, 13);
        msx_putchar('0' + i);
    }

    /* Beep to indicate completion */
    msx_beep();

    /* Wait message */
    msx_locate(5, 16);
    msx_print("Press any key to exit...");

    /* Wait for keypress (use BDOS function) */
#asm
    ld      c,1         ; BDOS function 1: console input
    call    0005h       ; Call BDOS
#endasm

    return 0;
}
