/*
 * biostest2.c - MSX BIOS wrapper test (with inline declarations)
 */

/* BIOS function declarations */
void chput(char c);
char chget(void);
void cls(void);
void posit(int x, int y);
void beep(void);
int gtstck(int stick);
int gttrig(int trigger);

/* Print a string using chput */
void print(char *s)
{
    while (*s) {
        chput(*s++);
    }
}

int main(void)
{
    /* Clear screen and beep */
    cls();
    beep();

    /* Print at position */
    posit(5, 3);
    print("MSX BIOS Test OK!");

    posit(5, 5);
    print("Press SPACE to exit");

    /* Wait for space */
    while (!gttrig(0));

    beep();
    return 0;
}
