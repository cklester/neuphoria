/* Switching between tasks does not work in the browser yet. be_task.c needs
   these to link; a program that makes no tasks never calls them. Emscripten's
   fibers can take their place. */
#include <stdio.h>
#include <stdlib.h>
#include <ucontext.h>

static void no_tasks(void)
{
	fputs("Tasks do not work in the browser yet\n", stderr);
	abort();
}

int getcontext(ucontext_t *uc) { no_tasks(); return -1; }
int swapcontext(ucontext_t *from, const ucontext_t *to) { no_tasks(); return -1; }
void makecontext(ucontext_t *uc, void (*f)(void), int n, ...) { no_tasks(); }
