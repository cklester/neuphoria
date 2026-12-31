Random programs, run by neu and translated by neuc. Both must give the same answers.

    set NEU_BUILD=...\source\build       (the folder with neu, neuc and eu.a; this is the default)
    python tests/random/compare.py programs 1 60

makes 60 programs, from seeds 1 to 60, and tells which routines give different answers. It
works in the folder random-out, in the folder it is started from, and keeps only the programs
that differ there. The first word is what the programs are made of:

    programs    routines with all kinds of statements, variables, records and maps
    operators   every operator with every kind of operand, with numbers at the edges
    library     calls of the routines in include/std, from their signatures in the source

A number after the count is how many routines each program has. JOBS=8 sets how many run at
once, OPTIONS=... gives more options to neuc.

    python tests/random/shorten.py random-out/programs-7/p.neu answers short.neu

makes such a program as short as it can while it still goes wrong: "answers" for different
answers, "crash" when the translated program stops, "build" when it cannot be made, "says:TEXT" when neu
prints that text, as in "says:out of bounds". A last
number is how many seconds it may take (100).

What is no bug: neuc does not check types of your own (see "with type_check" in the manual),
and the words of an error message may differ, so only that there is an error is compared.
