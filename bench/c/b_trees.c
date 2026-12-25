/* Binary trees, as b_trees.ex. */
#include "common.h"

enum { DEEPEST = 14 };

struct tree {
	struct tree *left, *right;
};

static struct tree *make(int depth)
{
	struct tree *t = malloc(sizeof *t);
	if (t == NULL)
		exit(1);
	t->left = depth ? make(depth - 1) : NULL;
	t->right = depth ? make(depth - 1) : NULL;
	return t;
}

static void let_go(struct tree *t)
{
	if (t == NULL)
		return;
	let_go(t->left);
	let_go(t->right);
	free(t);
}

static long count(struct tree *t)
{
	return t->left ? 1 + count(t->left) + count(t->right) : 1;
}

static long count_new(int depth)
{
	struct tree *t = make(depth);
	long total = count(t);
	let_go(t);
	return total;
}

static long work(int deepest)
{
	long total = count_new(deepest + 1);
	struct tree *stays = make(deepest);
	for (int depth = 4; depth <= deepest; depth += 2)
		for (int i = 0; i < 1 << (deepest - depth + 4); i++)
			total += count_new(depth);
	total += count(stays);
	let_go(stays);
	return total;
}

int main(int argc, char **argv)
{
	work(8); /* warm-up */
	double t0 = now();
	long total = work(DEEPEST);
	report(argc, argv, "trees", DEEPEST, now() - t0, total);
	return 0;
}
