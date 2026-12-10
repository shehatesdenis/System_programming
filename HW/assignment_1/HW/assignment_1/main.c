typedef struct {
    int size;
    int capacity;
    int data[];
} Queue;

Queue *init_queue(int capacity);
int free_queue(Queue *q);
int add_to_end(Queue *q, int value);
int remove_from_start(Queue *q);
int fill_random(Queue *q);
int get_odds(Queue *q, int *out);
int count_ends_with_1(Queue *q);
int count_primes(Queue *q);
int write_stdout(const char *s, unsigned n);
_Noreturn void exit_program(int status);

void print(const char *s)
{
    unsigned n = 0;
    while (s[n]) n++;
    if (write_stdout(s, n) != (int)n) exit_program(1);
}

void number(int n)
{
    char s[11];
    int i = 11;
    unsigned x = n < 0 ? 0u - (unsigned)n : (unsigned)n;
    do {
        s[--i] = '0' + x % 10;
        x /= 10;
    } while (x);
    if (n < 0) s[--i] = '-';
    if (write_stdout(s + i, 11 - i) != 11 - i) exit_program(1);
}

void show(int *a, int n)
{
    for (int i = 0; i < n; i++) {
        number(a[i]);
        print(i + 1 == n ? "\n" : " ");
    }
    if (n == 0) print("\n");
}

int main(void)
{
    Queue *q = init_queue(10);
    if (!q) return 1;
    int a[] = {2, 3, 4, 11, 21, 25, -11, 0, 1, 97};
    int odd[10];
    for (int i = 0; i < 10; i++)
        if (add_to_end(q, a[i]) != 0) return 1;

    print("Очередь: ");
    show(q->data, q->size);
    print("Нечётные: ");
    show(odd, get_odds(q, odd));
    print("Оканчиваются на 1: ");
    number(count_ends_with_1(q));
    print("\nПростые: ");
    number(count_primes(q));
    print("\n");

    if (remove_from_start(q) != 0 || add_to_end(q, 31) != 0) return 1;
    print("После удаления первого и добавления 31: ");
    show(q->data, q->size);

    if (fill_random(q) != 0) return 1;
    print("Случайные числа: ");
    show(q->data, q->size);
    return free_queue(q) != 0;
}
