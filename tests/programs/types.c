/*
 * types.c - Data type test
 * For HI-TECH Z80 C Compiler testing
 */

char gc;
int gi;
long gl;
unsigned char guc;
unsigned int gui;
unsigned long gul;

int test_char(void)
{
    char c = 'A';
    return c == 65;
}

int test_int(void)
{
    int i = 1234;
    return i == 1234;
}

int test_long(void)
{
    long l = 123456L;
    return l == 123456L;
}

int main(void)
{
    int pass = 0;

    if (test_char()) pass++;
    if (test_int()) pass++;
    if (test_long()) pass++;

    /* Return 0 if all 3 tests pass */
    return pass == 3 ? 0 : 1;
}
