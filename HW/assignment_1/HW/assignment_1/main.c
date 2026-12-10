#include <limits.h>
#include <stddef.h>

typedef struct {
    int size;
    int capacity;
    int data[];
} Queue;

void *init_queue(int initial_capacity);
int free_queue(void *queue);
void *get_heap_end(void);
void seed_random(unsigned seed);
int write_stdout(const char *text, unsigned length);
_Noreturn void exit_program(int status);
int add_to_end(void *queue, int value);
int remove_from_start(void *queue);
int fill_random(void *queue);
int count_primes(void *queue);

int get_odds(void *queue, int *out_list);
int count_ends_with_1(void *queue);

_Static_assert(sizeof(int) == 4, "Assembly requires 32-bit int");
_Static_assert(offsetof(Queue, data) == 8, "Queue layout mismatch");

static void print_text(const char *text)
{
    unsigned length = 0;
    while (text[length]) ++length;
    while (length) {
        int result = write_stdout(text, length);
        if (result == -4) continue;
        if (result <= 0) exit_program(1);
        text += result;
        length -= (unsigned)result;
    }
}

static void print_int(int value)
{
    char buffer[11];
    unsigned number = value < 0 ? 0u - (unsigned)value : (unsigned)value;
    unsigned length = 0;
    do {
        buffer[length++] = (char)('0' + number % 10);
        number /= 10;
    } while (number);
    if (value < 0) buffer[length++] = '-';
    for (unsigned i = 0; i < length / 2; ++i) {
        char c = buffer[i];
        buffer[i] = buffer[length - i - 1];
        buffer[length - i - 1] = c;
    }
    unsigned offset = 0;
    while (offset < length) {
        int result = write_stdout(buffer + offset, length - offset);
        if (result == -4) continue;
        if (result <= 0) exit_program(1);
        offset += (unsigned)result;
    }
}

static void check_failure(int line, const char *expression)
{
    print_text("Check failed at line ");
    print_int(line);
    print_text(": ");
    print_text(expression);
    print_text("\n");
}

#define CHECK(expression) do { if (!(expression)) { check_failure(__LINE__, #expression); return 1; } } while (0)

static unsigned next_random(unsigned *state)
{
    *state = 1664525u * *state + 1013904223u;
    return *state >> 1;
}

static int reference_prime(int n)
{
    if (n < 2) return 0;
    for (int d = 2; d <= n / d; ++d)
        if (n % d == 0) return 0;
    return 1;
}

static int check_queue(Queue *q, const int *expected, int size)
{
    int primes = 0, ends = 0, odd_count = 0;
    CHECK(q != NULL);
    CHECK(q->size == size);
    CHECK(size <= q->capacity);

    CHECK(size >= 0 && size <= 128);
    int output[size + 2];
    for (int i = 0; i < size + 2; ++i) output[i] = INT_MIN;
    for (int i = 0; i < size; ++i) {
        CHECK(q->data[i] == expected[i]);
        primes += reference_prime(expected[i]);

        ends += expected[i] % 10 == 1 || expected[i] % 10 == -1;
    }
    CHECK(count_primes(q) == primes);
    CHECK(count_ends_with_1(q) == ends);
    CHECK(get_odds(q, NULL) == 0);
    int actual_count = get_odds(q, output + 1);
    for (int i = 0; i < size; ++i)
        if (expected[i] % 2 != 0)
            CHECK(output[++odd_count] == expected[i]);
    CHECK(actual_count == odd_count);
    CHECK(output[0] == INT_MIN);
    for (int i = odd_count + 1; i < size + 2; ++i)
        CHECK(output[i] == INT_MIN);

    CHECK(q->size == size);
    for (int i = 0; i < size; ++i) CHECK(q->data[i] == expected[i]);
    return 0;
}

static int check_boundaries(void)
{
    int sentinel = 123;
    CHECK(init_queue(-1) == NULL);
    CHECK(init_queue(INT_MIN) == NULL);
    CHECK(init_queue(1073741821) == NULL);
    CHECK(init_queue(1073741822) == NULL);
    CHECK(init_queue(INT_MAX) == NULL);
    CHECK(add_to_end(NULL, 1) == -1);
    CHECK(remove_from_start(NULL) == -1);
    CHECK(fill_random(NULL) == -1);
    CHECK(count_primes(NULL) == 0);
    CHECK(count_ends_with_1(NULL) == 0);
    CHECK(get_odds(NULL, &sentinel) == 0 && sentinel == 123);
    CHECK(get_odds(NULL, NULL) == 0);

    Queue *q = init_queue(0);
    CHECK(check_queue(q, NULL, 0) == 0);
    CHECK(add_to_end(q, 11) == -1);
    CHECK(remove_from_start(q) == -1);
    CHECK(fill_random(q) == 0);
    CHECK(check_queue(q, NULL, 0) == 0);
    CHECK(free_queue(q) == 0);

    q = init_queue(1);
    CHECK(check_queue(q, NULL, 0) == 0);
    CHECK(remove_from_start(q) == -1);
    int value = -11;
    CHECK(add_to_end(q, value) == 0);
    CHECK(check_queue(q, &value, 1) == 0);
    CHECK(add_to_end(q, 2) == -1);
    CHECK(check_queue(q, &value, 1) == 0);
    CHECK(remove_from_start(q) == 0);
    CHECK(check_queue(q, NULL, 0) == 0);
    CHECK(remove_from_start(q) == -1);
    CHECK(free_queue(q) == 0);
    return 0;
}

static int check_fixed_values(void)
{
    const int values[] = {
        INT_MIN, INT_MAX, -101, -11, -1, 0, 1, 2, 3, 4, 9, 11, 21, 25,
        31, 49, 97, 121, 561, 1105, 46337, 2147395600, 2147483646
    };
    const int count = (int)(sizeof(values) / sizeof(values[0]));
    Queue *q = init_queue(count);
    CHECK(check_queue(q, NULL, 0) == 0);
    for (int i = 0; i < count; ++i) {
        CHECK(add_to_end(q, values[i]) == 0);
        CHECK(check_queue(q, values, i + 1) == 0);
    }
    CHECK(add_to_end(q, 11) == -1);
    CHECK(check_queue(q, values, count) == 0);
    for (int i = 1; i <= count; ++i) {
        CHECK(remove_from_start(q) == 0);
        CHECK(check_queue(q, values + i, count - i) == 0);
    }
    CHECK(remove_from_start(q) == -1);
    CHECK(free_queue(q) == 0);
    return 0;
}

static int check_random_values(void)
{
    enum { CAPACITY = 128 };
    int expected[CAPACITY];
    Queue *q = init_queue(CAPACITY);
    CHECK(q != NULL);
    unsigned state = 2301;
    for (int i = 0; i < CAPACITY; ++i) {
        int value = (int)next_random(&state);
        expected[i] = i % 2 ? -value : value;
        CHECK(add_to_end(q, expected[i]) == 0);
    }
    CHECK(check_queue(q, expected, CAPACITY) == 0);
    CHECK(add_to_end(q, 1) == -1);
    for (int i = 0; i < 17; ++i) CHECK(remove_from_start(q) == 0);
    CHECK(check_queue(q, expected + 17, CAPACITY - 17) == 0);

    for (unsigned int seed = 23; seed < 26; ++seed) {
        state = seed;
        for (int i = 0; i < CAPACITY; ++i) expected[i] = (int)next_random(&state);
        seed_random(seed);
        CHECK(fill_random(q) == 0);
        CHECK(check_queue(q, expected, CAPACITY) == 0);
    }
    CHECK(free_queue(q) == 0);
    return 0;
}

static int demonstrate_queue(void)
{
    const int values[] = {2, 3, 4, 11, 21, 25, -11, 0, 1, 97};
    const int after[] = {3, 4, 11, 21, 25, -11, 0, 1, 97, 31};
    Queue *q = init_queue(10);
    CHECK(q != NULL);
    for (int i = 0; i < 10; ++i) CHECK(add_to_end(q, values[i]) == 0);
    CHECK(check_queue(q, values, 10) == 0);
    print_text("Queue:");
    for (int i = 0; i < q->size; ++i) { print_text(" "); print_int(q->data[i]); }
    print_text("\n");
    int odds[10];
    int count = get_odds(q, odds);
    print_text("Odds (");
    print_int(count);
    print_text("):");
    for (int i = 0; i < count; ++i) { print_text(" "); print_int(odds[i]); }
    print_text("\n");
    print_text("Primes: ");
    print_int(count_primes(q));
    print_text("; ending in 1: ");
    print_int(count_ends_with_1(q));
    print_text("\n");
    CHECK(count_primes(q) == 4 && count_ends_with_1(q) == 4 && count == 7);
    CHECK(add_to_end(q, 31) == -1);
    CHECK(remove_from_start(q) == 0);
    CHECK(add_to_end(q, 31) == 0);
    CHECK(check_queue(q, after, 10) == 0);
    print_text("After removing the first and appending 31:");
    for (int i = 0; i < q->size; ++i) { print_text(" "); print_int(q->data[i]); }
    print_text("\n");
    CHECK(free_queue(q) == 0);
    return 0;
}

static int check_heap(void)
{
    void *initial = get_heap_end();
    CHECK(free_queue(NULL) == -1);
    CHECK(get_heap_end() == initial);
    for (int i = 0; i < 32; ++i) {
        Queue *q = init_queue(128);
        CHECK(q != NULL);
        CHECK(q->size == 0 && q->capacity == 128);
        CHECK(free_queue(q) == 0);
        CHECK(get_heap_end() == initial);
    }
    Queue *first = init_queue(3);
    CHECK(first != NULL);
    Queue *second = init_queue(7);
    CHECK(second != NULL);
    void *end = get_heap_end();
    CHECK(free_queue(first) == -1);
    CHECK(get_heap_end() == end);
    CHECK(add_to_end(first, 11) == 0);
    CHECK(add_to_end(second, 97) == 0);
    CHECK(first->data[0] == 11 && second->data[0] == 97);
    CHECK(free_queue(second) == 0);
    CHECK(get_heap_end() == second);
    CHECK(free_queue(first) == 0);
    CHECK(get_heap_end() == initial);
    Queue *large = init_queue(262144);
    CHECK(large != NULL);
    CHECK(large->size == 0 && large->capacity == 262144);
    large->data[0] = INT_MIN;
    large->data[262143] = INT_MAX;
    CHECK(large->data[0] == INT_MIN && large->data[262143] == INT_MAX);
    CHECK(free_queue(large) == 0);
    CHECK(get_heap_end() == initial);
    return 0;
}

int main(void)
{
    void *initial = get_heap_end();
    CHECK(check_heap() == 0);
    print_text("Heap allocation and LIFO release: OK\n");
    CHECK(demonstrate_queue() == 0);
    CHECK(check_boundaries() == 0);
    print_text("Empty/full/singleton/NULL and allocation limits: OK\n");
    CHECK(check_fixed_values() == 0);
    print_text("FIFO and analyses for negative values, INT_MIN/INT_MAX, primes/composites: OK\n");
    CHECK(check_random_values() == 0);
    print_text("Signed random data and fill_random with seeds 23, 24, 25: OK\n");
    CHECK(get_heap_end() == initial);
    print_text("Variant 23: all queue operations passed deterministic checks.\n");
    return 0;
}
