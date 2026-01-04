/*
 * minimal.c - Minimal test program (no stdio)
 * For HI-TECH Z80 C Compiler testing
 */

int add(int a, int b)
{
    return a + b;
}

int main(void)
{
    int result;
    result = add(3, 4);
    return result - 7;  /* Should return 0 */
}
