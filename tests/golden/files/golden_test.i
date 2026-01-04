# 1 "GOLDEN_T.C"



int add(int a, int b) {
    return a + b;
}

int multiply(int a, int b) {
    int result = 0;
    while (b > 0) {
        result = result + a;
        b = b - 1;
    }
    return result;
}

int main(void) {
    int x, y, sum, prod;
    x = 5;
    y = 3;
    sum = add(x, y);
    prod = multiply(x, y);
    return sum - prod + 7;
}
