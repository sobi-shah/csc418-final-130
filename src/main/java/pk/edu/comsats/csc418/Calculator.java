package pk.edu.comsats.csc418;

public class Calculator {

    // Personal parameters for FA23-BCS-130 (N = 130):
    // K = (130 mod 9) + 2 = 6, C = 130 mod 13 = 0 -> score(x) = 6x
    public static final int K = 6;
    public static final int C = 0;

    public int add(int a, int b) {
        return a + b;
    }

    public int subtract(int a, int b) {
        return a - b;
    }

    public int multiply(int a, int b) {
        return a * b;
    }

    public int divide(int a, int b) {
        if (b == 0) {
            throw new IllegalArgumentException("Cannot divide by zero");
        }
        return a / b;
    }

    public int score(int x) {
        return x * K + C;
    }
}
