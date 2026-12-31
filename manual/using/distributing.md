# Distributing A Program

Euphoria provides you with 2 distinct ways of distributing a program.

- Interpreted
- Translate/Compile

The Interpreted method requires you to simply ship your users the Euphoria interpreter along with your
Euphoria program source files, including any Euphoria includes that may be necessary
from the `euphoria/include` directory. If the Euphoria source files and the
interpreter are placed together in one directory, then your user can run your
program by typing `neu` followed by the path of your main executable source
file. You might also provide a small `.bat` file so people will not actually
have to type the interpreter name. This way assumes that you are willing to
share your Euphoria source code with your users.

With the [Euphoria To C Translator], you can translate your
Euphoria program into C and then compile it with a C compiler to get an
executable program.

[Euphoria To C Translator]: ../guides/translator.md
