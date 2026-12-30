#ifndef H_BE_PLACES
#define H_BE_PLACES
/* where an error is in a translated program: see be_places.c */

struct routine_line {
	const char *routine;   /* "<TopLevel>": the code that is in no routine */
	const char *kind;      /* "procedure", "function" or "type" */
	const char *file;
	int line;              /* 0: not known */
};

typedef int (*place_user)(struct routine_line *place, void *param);
int each_place(place_user use, void *param);
extern int no_places;      /* do not look for them: that failed */
#if defined(_WIN32) || defined(__APPLE__)
extern void *exception_context;
#endif
#endif
