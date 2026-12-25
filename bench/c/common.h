/* Shared by the C versions of the benchmarks: the same as python/common.py. They run in
 * the folder bench: b_trees results.csv */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static double now(void)
{
	struct timespec t;
	timespec_get(&t, TIME_UTC);
	return t.tv_sec + t.tv_nsec / 1e9;
}

static void report(int argc, char **argv, const char *name, long iterations, double seconds, double check)
{
	FILE *out = fopen(argc > 1 ? argv[1] : "bench_results.csv", "a");
	if (out == NULL)
		exit(1);
	fprintf(out, "%s,c,%ld,%.4f,%.9f\n", name, iterations, seconds, check);
	fclose(out);
	printf("%s,c,%ld,%.4f,%.9f\n", name, iterations, seconds, check);
}
