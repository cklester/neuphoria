/* The rows of demo/billion.neu, as b_rows.ex: read line by line, with a small hash table. */
#include "common.h"

enum { ROWS = 500000, SLOTS = 4096, LONGEST = 128 };
static const char *TMP = "bench_rows_c.tmp";

struct row {
	char place[LONGEST];
	int low, high;
	long count;
	long long sum;
};
static struct row table[SLOTS];
static int used;

static void make_rows(void)
{
	static struct { char place[LONGEST]; int tenths; } known[500];
	char line[400];
	int places = 0;
	/* the same list, from the program itself */
	FILE *file = fopen("../demo/rows.neu", "r");
	if (file == NULL)
		exit(1);
	while (fgets(line, sizeof line, file))
		for (char *at = line; (at = strstr(at, "{\"")) != NULL; at++)
			if (sscanf(at, "{\"%127[^\"]\", %d}", known[places].place, &known[places].tenths) == 2)
				places++;
	fclose(file);

	file = fopen(TMP, "wb");
	if (file == NULL)
		exit(1);
	long long number = 2026;
	for (int i = 0; i < ROWS; i++) {
		number = number * 16807 % 2147483647;
		int place = number % places;
		number = number * 16807 % 2147483647;
		int tenths = known[place].tenths + number % 301 - 150;
		fprintf(file, "%s;%s%d.%d\n", known[place].place, tenths < 0 ? "-" : "", abs(tenths) / 10, abs(tenths) % 10);
	}
	fclose(file);
}

static int by_place(const void *a, const void *b)
{
	const struct row *p = a, *q = b;
	if (p->count == 0 || q->count == 0)
		return (p->count == 0) - (q->count == 0);
	return strcmp(p->place, q->place);
}

static void add_up(void)
{
	char line[LONGEST + 20];
	FILE *file = fopen(TMP, "rb");
	if (file == NULL)
		exit(1);
	memset(table, 0, sizeof table);
	used = 0;
	while (fgets(line, sizeof line, file)) {
		unsigned hash = 2166136261u;
		char *at = line;
		for (; *at && *at != ';'; at++)
			hash = (hash ^ (unsigned char)*at) * 16777619u;
		if (*at == 0 || at - line >= LONGEST)
			continue;
		*at++ = 0;
		int minus = *at == '-', tenths = 0;
		for (; *at; at++)
			if (*at >= '0')
				tenths = tenths * 10 + *at - '0';
		if (minus)
			tenths = -tenths;

		struct row *row = &table[hash % SLOTS];
		while (row->count && strcmp(row->place, line) != 0)
			row = row == &table[SLOTS - 1] ? table : row + 1;
		if (row->count == 0) {
			if (++used == SLOTS)
				exit(1);
			strcpy(row->place, line);
			row->low = row->high = tenths;
		}
		if (tenths < row->low)
			row->low = tenths;
		if (tenths > row->high)
			row->high = tenths;
		row->sum += tenths;
		row->count++;
	}
	fclose(file);
	qsort(table, SLOTS, sizeof table[0], by_place);
}

int main(int argc, char **argv)
{
	make_rows();
	add_up(); /* warm-up */
	double t0 = now(), check = 0;
	add_up();
	double seconds = now() - t0;
	remove(TMP);
	for (int i = 0; i < used; i++) {
		struct row *row = &table[i];
		double average = floor((2.0 * row->sum + row->count) / (2.0 * row->count));
		check += (i + 1) * (row->low + average + row->high) + row->count;
	}
	report(argc, argv, "rows", ROWS, seconds, check);
	return 0;
}
