/*
 * romhello.c - Simple ROM Cartridge Example
 *
 * This is a minimal ROM example that doesn't use standard library
 * functions (like printf) which are not available in ROM context.
 *
 * Uses MSX BIOS calls directly for output.
 *
 * Compile with:
 *   compile-msxrom.sh romhello.c
 */

/* MSX BIOS addresses */
#define CHPUT   0x00A2  /* Character output */

/* Output a character using BIOS */
void chput(char c)
{
    /* Call BIOS routine at 0x00A2 */
    /* A = character to output */
#asm
    pop hl          ; return address
    pop bc          ; character in C
    push bc
    push hl
    ld a,c
    call 0A2h       ; CHPUT
#endasm
}

/* Output a string using BIOS */
void puts_bios(char *s)
{
    while (*s) {
        chput(*s++);
    }
}

void main(void)
{
    /* Clear screen (CLS = CTRL+L) */
    chput(12);

    /* Print message using BIOS */
    puts_bios("Hello from MSX ROM!\r\n");
    puts_bios("Press any key to reset.\r\n");

    /* Wait for keypress using BIOS */
#asm
wait_key:
    call 009Fh      ; CHSNS - check keyboard buffer
    jr z, wait_key
    call 009Ch      ; CHGET - get character
#endasm

    /* Infinite loop (ROM cannot exit) */
    for (;;);
}
