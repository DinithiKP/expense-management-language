CC = gcc
CFLAGS = -Wall -Wextra
.PHONY: all test clean
all: eml

parser.tab.c: parser.y
	bison -d -o parser.tab.c parser.y

lex.yy.c: lexer.l parser.tab.c
	flex -o lex.yy.c lexer.l

eml: parser.tab.c lex.yy.c
	$(CC) $(CFLAGS) -o eml parser.tab.c lex.yy.c

test: eml
	./eml input.eml
	./eml tests/within_budget.eml
	! ./eml tests/invalid_syntax.eml
	! ./eml tests/missing_semicolon.eml
	! ./eml tests/invalid_keyword.eml

clean:
	rm -f eml parser.tab.c parser.tab.h lex.yy.c
