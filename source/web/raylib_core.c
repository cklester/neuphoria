/* raylib's rcore.c, with other ways to wait in a browser, and its shaders.

   A program there must hand control back in every frame, or the page freezes.
   raylib does it with a sleep of 12 ms in WindowShouldClose(), on top of the
   frame's own work, and then EndDrawing() keeps the page busy until the time
   of SetTargetFPS() is over. Here WindowShouldClose() waits for the moment when
   the screen is ready for the next picture, and nothing else waits. */
#include <time.h>
#include <emscripten.h>
#include "config.h"
#undef SUPPORT_BUSY_WAIT_LOOP
#undef SUPPORT_PARTIALBUSY_WAIT_LOOP
#define SUPPORT_BUSY_WAIT_LOOP 0
#define SUPPORT_PARTIALBUSY_WAIT_LOOP 0

EM_ASYNC_JS(double, neu_screen_ready, (void), {
	return await new Promise(requestAnimationFrame);
});

static double frame_ms = 0; /* of SetTargetFPS(); 0: every picture of the screen */

static void next_frame(void)
{
	static double due = 0;
	const double early = 3.5; /* ms: half a picture of a 144 Hz screen */
	double now = neu_screen_ready();

	if (frame_ms <= 0)
		return;
	/* a screen that is faster than the program: wait for a later picture */
	while (now < due - early && due - now < 1000)
		now = neu_screen_ready();
	/* The next is due a frame after this one was, not after it came, so that the
	   average is right. A screen's 60 Hz are not exact: follow it slowly. */
	due += (now - due) * 0.1 + frame_ms;
	if (due < now || due > now + 2 * frame_ms)
		due = now + frame_ms;
}

static int sleep_for(const struct timespec *t)
{
	emscripten_sleep((unsigned)(t->tv_sec * 1000 + t->tv_nsec / 1000000));
	return 0;
}

/* A browser wants "#version 300 es" where a computer has "#version 330", and
   the precision of numbers. The rest is the same, for most shaders. */
#include <ctype.h>
#include <stdlib.h>
#include <string.h>
#include <GLES3/gl3.h>
static void shader_source(GLuint shader, GLsizei count, const GLchar *const *text, const GLint *length)
{
	static const char start[] = "#version 300 es\nprecision highp float; precision highp int; "
		"precision highp sampler2D; precision highp samplerCube;\n#line 2\n";
	const char *at = text[0], *rest;
	char *changed;

	while (isspace((unsigned char)*at))
		at++;
	if (count == 1 && strncmp(at, "#version ", 9) == 0 && atoi(at + 9) >= 130 && (rest = strchr(at, '\n')) != NULL
			&& memmem(at, rest - at, " es", 3) == NULL
			&& (changed = malloc(sizeof start + strlen(rest))) != NULL) {
		strcpy(changed, start);
		strcat(changed, rest + 1);
		glShaderSource(shader, 1, (const GLchar *const *)&changed, NULL);
		free(changed);
		return;
	}
	glShaderSource(shader, count, text, length);
}
#define glShaderSource shader_source

#define emscripten_sleep(ms) next_frame()    /* in WindowShouldClose() */
#define nanosleep(t, left) sleep_for(t)      /* in WaitTime() */
#define SetTargetFPS raylib_SetTargetFPS     /* EndDrawing() must not know of it */
#include "rcore.c"
#undef SetTargetFPS

void SetTargetFPS(int fps)
{
	frame_ms = fps < 1 ? 0 : 1000.0 / fps;
}
