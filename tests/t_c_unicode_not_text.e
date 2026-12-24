-- text that is decoded already stops with a message, and is not damaged
include std/unicode.e

sequence text = utf8_decode("5 €")
