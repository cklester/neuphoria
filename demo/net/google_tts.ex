#!/usr/bin/env eui
--****
-- === net/google_tts.ex
--
-- Use the Google TTS service to create an MP3 file
-- of the text given on the command line
--
-- ==== Usage
-- {{{
-- eui google_tts.ex Hello World
-- }}}
--
-- Then open in your MP3 player the resulting ##google_tts.mp3## file.
--

include std/net/webclient.e
include std/net/url.e as url
include std/sequence.e
include std/io.e

sequence cmds = command_line()
if length(cmds) < 3 then
	puts(1, "usage: google_tts.ex what to convert to mp3\n")
	abort(1)
end if

sequence u = sprintf("https://translate.google.com/translate_tts?client=tw-ob&tl=en&q=%s", {
	encode(join(cmds[3..$])) })

sequence r = http_get(u)
if is_error(r) then
	printf(1, "Web error: %s\n", { r[2] })
elsif r[HTTP_STATUS] != 200 then
	printf(1, "Google answered with status %d\n", { r[HTTP_STATUS] })
elsif length(r[HTTP_BODY]) = 0 then
	puts(1, "Google did not translate for us.\n")
	puts(1, "They do have an unpublished 'max' character count, maybe\n")
	puts(1, "you exceeded this?\n")
else
	write_file("google_tts.mp3", r[HTTP_BODY])
	puts(1, "MP3 stored as google_tts.mp3\n")
end if

