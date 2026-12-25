/* Spectral norm, as b_spectral.ex. */
#include "common.h"

enum { SIZE = 300 };

static double cell(int row, int column)
{
	return 1.0 / ((row + column) * (row + column + 1) / 2 + row + 1);
}

static void times(const double *v, double *result)
{
	for (int row = 0; row < SIZE; row++) {
		double total = 0;
		for (int column = 0; column < SIZE; column++)
			total += cell(row, column) * v[column];
		result[row] = total;
	}
}

static void times_swapped(const double *v, double *result)
{
	for (int row = 0; row < SIZE; row++) {
		double total = 0;
		for (int column = 0; column < SIZE; column++)
			total += cell(column, row) * v[column];
		result[row] = total;
	}
}

static double spectral_norm(int rounds)
{
	double u[SIZE], v[SIZE] = {0}, between[SIZE], uv = 0, vv = 0;
	for (int i = 0; i < SIZE; i++)
		u[i] = 1;
	for (int i = 0; i < rounds; i++) {
		times(u, between);
		times_swapped(between, v);
		times(v, between);
		times_swapped(between, u);
	}
	for (int i = 0; i < SIZE; i++) {
		uv += u[i] * v[i];
		vv += v[i] * v[i];
	}
	return sqrt(uv / vv);
}

int main(int argc, char **argv)
{
	volatile double norm = spectral_norm(1); /* warm-up */
	double t0 = now();
	norm = spectral_norm(10);
	report(argc, argv, "spectral", SIZE, now() - t0, norm);
	return 0;
}
