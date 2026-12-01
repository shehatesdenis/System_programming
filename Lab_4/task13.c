#include <ctype.h>
#include <errno.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static int read_n(long long *n) {
    char input[128];
    if (fgets(input, sizeof input, stdin) == NULL) {
        return 0;
    }

    size_t length = strlen(input);
    if (length == sizeof input - 1 && input[length - 1] != '\n') {
        return 0;
    }

    char *end;
    errno = 0;
    long long value = strtoll(input, &end, 10);
    if (end == input || errno == ERANGE) {
        return 0;
    }
    while (isspace((unsigned char)*end)) {
        ++end;
    }
    if (*end != '\0') {
        return 0;
    }
    *n = value;
    return 1;
}

int main(void) {
    long long n;
    if (!read_n(&n)) {
        return 1;
    }

    printf("Numbers:");
    for (long long k = 10; k <= n; ++k) {
        long long last_digit = k % 10;
        long long tens_digit = (k / 10) % 10;
        if (last_digit != 0 && tens_digit != 0 &&
            k % last_digit == 0 && k % tens_digit == 0) {
            printf(" %lld", k);
        }
        if (k == n) {
            break;
        }
    }
    putchar('\n');
    return 0;
}
