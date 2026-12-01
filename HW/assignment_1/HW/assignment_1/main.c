#include <assert.h>
#include <limits.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>

/* Заголовок и массив размещены одним malloc в ассемблерной реализации. */
typedef struct {
    int size;
    int capacity;
    int data[];
} Queue;

void *init_queue(int initial_capacity);
int add_to_end(void *queue, int value);
int remove_from_start(void *queue);
int fill_random(void *queue);
int count_primes(void *queue);
/* out_list должен вмещать size элементов. NULL возвращает 0 без записи. */
int get_odds(void *queue, int *out_list);
int count_ends_with_1(void *queue);

_Static_assert(sizeof(int) == 4, "Assembly requires 32-bit int");
_Static_assert(offsetof(Queue, data) == 8, "Queue layout mismatch");

static int reference_prime(int n)
{
    if (n < 2) return 0;
    for (int d = 2; d <= n / d; ++d)
        if (n % d == 0) return 0;
    return 1;
}

static void check_queue(Queue *q, const int *expected, int size)
{
    int primes = 0, ends = 0, odd_count = 0;
    assert(q != NULL);
    assert(q->size == size);
    assert(size <= q->capacity);
    /* Сторожевые элементы выявляют лишние записи get_odds. */
    int *output = malloc(((size_t)size + 2) * sizeof(*output));
    assert(output != NULL);
    for (int i = 0; i < size + 2; ++i) output[i] = INT_MIN;
    for (int i = 0; i < size; ++i) {
        assert(q->data[i] == expected[i]);
        primes += reference_prime(expected[i]);
        /* Знак не учитывается: -1, -11 заканчиваются цифрой 1. */
        ends += expected[i] % 10 == 1 || expected[i] % 10 == -1;
    }
    assert(count_primes(q) == primes);
    assert(count_ends_with_1(q) == ends);
    assert(get_odds(q, NULL) == 0);
    int actual_count = get_odds(q, output + 1);
    for (int i = 0; i < size; ++i)
        if (expected[i] % 2 != 0)
            assert(output[++odd_count] == expected[i]);
    assert(actual_count == odd_count);
    assert(output[0] == INT_MIN);
    for (int i = odd_count + 1; i < size + 2; ++i)
        assert(output[i] == INT_MIN);
    /* Анализ очереди не должен менять её содержимое. */
    assert(q->size == size);
    for (int i = 0; i < size; ++i) assert(q->data[i] == expected[i]);
    free(output);
}

static void check_boundaries(void)
{
    int sentinel = 123;
    assert(init_queue(-1) == NULL);
    assert(init_queue(INT_MIN) == NULL);
    assert(init_queue(1073741822) == NULL); /* Переполнение capacity*4+8. */
    assert(init_queue(INT_MAX) == NULL);
    assert(add_to_end(NULL, 1) == -1);
    assert(remove_from_start(NULL) == -1);
    assert(fill_random(NULL) == -1);
    assert(count_primes(NULL) == 0);
    assert(count_ends_with_1(NULL) == 0);
    assert(get_odds(NULL, &sentinel) == 0 && sentinel == 123);
    assert(get_odds(NULL, NULL) == 0);

    Queue *q = init_queue(0);
    check_queue(q, NULL, 0);
    assert(add_to_end(q, 11) == -1);
    assert(remove_from_start(q) == -1);
    assert(fill_random(q) == 0);
    check_queue(q, NULL, 0);
    free(q);

    q = init_queue(1);
    check_queue(q, NULL, 0);
    assert(remove_from_start(q) == -1);
    int value = -11;
    assert(add_to_end(q, value) == 0);
    check_queue(q, &value, 1);
    assert(add_to_end(q, 2) == -1);
    check_queue(q, &value, 1);
    assert(remove_from_start(q) == 0);
    check_queue(q, NULL, 0);
    assert(remove_from_start(q) == -1);
    free(q);
}

static void check_fixed_values(void)
{
    const int values[] = {
        INT_MIN, INT_MAX, -101, -11, -1, 0, 1, 2, 3, 4, 9, 11, 21, 25,
        31, 49, 97, 121, 561, 1105, 46337, 2147395600, 2147483646
    };
    const int count = (int)(sizeof(values) / sizeof(values[0]));
    Queue *q = init_queue(count);
    check_queue(q, NULL, 0);
    for (int i = 0; i < count; ++i) {
        assert(add_to_end(q, values[i]) == 0);
        check_queue(q, values, i + 1);
    }
    assert(add_to_end(q, 11) == -1);
    check_queue(q, values, count);
    for (int i = 1; i <= count; ++i) {
        assert(remove_from_start(q) == 0);
        check_queue(q, values + i, count - i);
    }
    assert(remove_from_start(q) == -1);
    free(q);
}

static void check_random_values(void)
{
    enum { CAPACITY = 128 };
    int expected[CAPACITY];
    Queue *q = init_queue(CAPACITY);
    assert(q != NULL);
    srand(2301);
    for (int i = 0; i < CAPACITY; ++i) {
        int value = rand();
        expected[i] = i % 2 ? -value : value;
        assert(add_to_end(q, expected[i]) == 0);
    }
    check_queue(q, expected, CAPACITY);
    assert(add_to_end(q, 1) == -1);
    for (int i = 0; i < 17; ++i) assert(remove_from_start(q) == 0);
    check_queue(q, expected + 17, CAPACITY - 17);

    /* Два одинаковых seed дают побайтово проверяемый результат fill_random. */
    for (unsigned int seed = 23; seed < 26; ++seed) {
        srand(seed);
        for (int i = 0; i < CAPACITY; ++i) expected[i] = rand();
        srand(seed);
        assert(fill_random(q) == 0);
        check_queue(q, expected, CAPACITY);
    }
    free(q);
}

static void demonstrate_queue(void)
{
    const int values[] = {2, 3, 4, 11, 21, 25, -11, 0, 1, 97};
    const int after[] = {3, 4, 11, 21, 25, -11, 0, 1, 97, 31};
    Queue *q = init_queue(10);
    assert(q != NULL);
    for (int i = 0; i < 10; ++i) assert(add_to_end(q, values[i]) == 0);
    check_queue(q, values, 10);
    printf("Queue:");
    for (int i = 0; i < q->size; ++i) printf(" %d", q->data[i]);
    puts("");
    int odds[10];
    int count = get_odds(q, odds);
    printf("Odds (%d):", count);
    for (int i = 0; i < count; ++i) printf(" %d", odds[i]);
    puts("");
    printf("Primes: %d; ending in 1: %d\n", count_primes(q), count_ends_with_1(q));
    assert(count_primes(q) == 4 && count_ends_with_1(q) == 4 && count == 7);
    assert(add_to_end(q, 31) == -1);
    assert(remove_from_start(q) == 0);
    assert(add_to_end(q, 31) == 0);
    check_queue(q, after, 10);
    printf("After removing the first and appending 31:");
    for (int i = 0; i < q->size; ++i) printf(" %d", q->data[i]);
    puts("");
    free(q);
}

int main(void)
{
    demonstrate_queue();
    check_boundaries();
    puts("Empty/full/singleton/NULL and allocation limits: OK");
    check_fixed_values();
    puts("FIFO and analyses for negative values, INT_MIN/INT_MAX, primes/composites: OK");
    check_random_values();
    puts("Signed random data and fill_random with seeds 23, 24, 25: OK");
    puts("Variant 23: all queue operations passed deterministic assertions.");
    return 0;
}
