-- The spelling corrector of demo/spell.neu: a book is learned, then common mistakes
-- are corrected. Maps, slices and many short strings.
include common.e
include std/io.e
include ../demo/spelling.neu

-- a mistake, and what was meant
constant MISTAKES = {
	{"acident", "accident"}, {"agian", "again"}, {"anxoius", "anxious"}, {"begining", "beginning"},
	{"beleive", "believe"}, {"buisness", "business"}, {"cheif", "chief"}, {"childern", "children"},
	{"confuseing", "confusing"}, {"conversatoin", "conversation"}, {"curiuos", "curious"},
	{"diffrent", "different"}, {"dissapeared", "disappeared"}, {"enuogh", "enough"},
	{"feild", "field"}, {"freind", "friend"}, {"hapened", "happened"}, {"immediatly", "immediately"},
	{"intresting", "interesting"}, {"knowlege", "knowledge"}, {"lauging", "laughing"},
	{"mispell", "mispell"}, {"neccessary", "necessary"}, {"ocurred", "occurred"},
	{"peice", "piece"}, {"politly", "politely"}, {"posible", "possible"}, {"quetsion", "question"},
	{"realy", "really"}, {"recieved", "received"}, {"remeber", "remember"}, {"shuold", "should"},
	{"suprised", "surprised"}, {"teh", "the"}, {"thier", "their"}, {"tommorow", "tomorrow"},
	{"truely", "truly"}, {"untill", "until"}, {"wierd", "weird"}, {"wich", "which"}}

sequence book = read_file("../demo/alice.txt")
atom t0 = bench:now()
atom known = learn(book)
integer right = 0
for i = 1 to length(MISTAKES) do
	right += equal(correct(MISTAKES[i][1]), MISTAKES[i][2])
end for
bench:report("spell", length(MISTAKES), bench:now() - t0, known + right / 1000)
