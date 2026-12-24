-- decoding text twice stops with a message, and does not damage it
include std/unicode.e

sequence text = utf8_decode("5 €")
text = utf8_decode(text)
