--****
-- === news.ex
--
-- Search news pages
--
-- All this demo does is read several Web pages and report on
-- the number of occurrences of a word or phrase.
-- Each page is handled by a separate job, and they all run at once.
--
-- ==== Usage
-- {{{
-- eui news.ex string
-- }}}
--
-- or:
--
-- {{{
-- eui news.ex "a multi-word phrase"
-- }}}
--
-- Search is case insensitive.
--
-- This demo uses std/async.e. While one job waits for its page in http_get(),
-- the others go on, so all the pages take about as long as the slowest of them.
--

include std/async.e    -- for async() and wait_all()
include std/console.e  -- for maybe_any_key()
include std/graphics.e -- for all the pretty screen formatting and colors
include std/net/webclient.e -- for http_get()
include std/search.e   -- for match_all()
include std/text.e	   -- for upper()

-- news sources
constant URLs = { -- feel free to add or delete your own. They need not be news.
	"https://www.cbc.ca/news/",
	"https://www.juancole.com/",
	"https://www.abc.net.au/",
	"https://abcnews.go.com/",
	"https://www.aljazeera.com/",
	"https://www.bbc.co.uk/news/",
	"https://www.cbsnews.com/",
	"https://www.cnn.com/",
	"https://www.democracynow.org/",
	"https://www.foxnews.com/",
	"https://www.theguardian.com/",
	"https://www.nbcnews.com/",
	"https://www.reuters.com/",
	"https://whatreallyhappened.com/",
	"https://news.yahoo.com/"
}

-- Download a web page and search if for a string
procedure search_url(integer number, sequence url, sequence search_term)
	position(number * 2 + 1, 1)
	text_color(WHITE)
	printf(1, "job %2d: %s\n", { number, url })
	text_color(BRIGHT_BLUE)
	puts(1, "        waiting for the internet...        ")
	text_color(WHITE)

	sequence page = http_get(url, {}, 10) -- the other jobs run meanwhile

	if is_error(page) then
		position(number * 2 + 2, 1)
		text_color(BRIGHT_RED)
		printf(1, "        %-40s", { page[2] })
		return
	end if

	object found = match_all(upper(search_term), upper(page[HTTP_BODY]))
	if sequence(found) then
		found = length(found) -- found what we were searching for!
	else
		found = 0
	end if

	position(number * 2 + 2, 1)
	text_color(BRIGHT_GREEN)
	printf(1, "        found %d instances    ", { found })
end procedure

sequence search_phrase

sequence cmds = command_line()
if length(cmds) >= 3 then
	search_phrase = cmds[3]
else
	puts(1, "Usage:\n")
	puts(1, "    eui news.ex search-phrase\n")
	maybe_any_key()
	abort(1)
end if

clear_screen()
if text_rows(43) then end if
printf(1, `Looking for lines containing "%s"`, { search_phrase })

sequence jobs = {}
for i = 1 to length(URLs) do
	jobs = append(jobs, async(routine_id("search_url"), { i, URLs[i], search_phrase }))
end for
wait_all(jobs)

text_color(WHITE)
position(2*length(URLs)+3, 1)
puts(1, "\nAll Done!\n")

