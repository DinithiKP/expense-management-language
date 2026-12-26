%option noyywrap yylineno noinput nounput
%{
#include "parser.tab.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

int lexical_error = 0;
int trace_tokens = 0;
static int emit_token(int token, const char *name) {
    if (trace_tokens)
        printf("Line %d: %-12s %s\n", yylineno, name, yytext);
    return token;
}
static int invalid(const char *message) {
    fprintf(stderr, "Lexical error on line %d: %s (%s)\n",
            yylineno, message, yytext);
    lexical_error = 1;
    return INVALID;
}
%}
DIGIT   [0-9]
%%
"BEGIN"       { return emit_token(START, "BEGIN"); }
"END"         { return emit_token(END, "END"); }
"INCOME"      { return emit_token(INCOME, "INCOME"); }
"EXPENSE"     { return emit_token(EXPENSE, "EXPENSE"); }
"BUDGET"      { return emit_token(BUDGET, "BUDGET"); }
"TOTAL"       { return emit_token(TOTAL, "TOTAL"); }
"CATEGORY"    { return emit_token(CATEGORY, "CATEGORY"); }
"BALANCE"     { return emit_token(BALANCE, "BALANCE"); }
"CHECK"       { return emit_token(CHECK, "CHECK"); }
"SUMMARY"     { return emit_token(SUMMARY, "SUMMARY"); }
"COUNT"       { return emit_token(COUNT, "COUNT"); }
"MAX"         { return emit_token(MAXIMUM, "MAX"); }
"AVERAGE"     { return emit_token(AVERAGE, "AVERAGE"); }
"ALL"         { return emit_token(ALL, "ALL"); }
"BUDGETS"     { return emit_token(BUDGETS, "BUDGETS"); }
";"           { return emit_token(SEMICOLON, "SEMICOLON"); }
{DIGIT}+(\.{DIGIT}+)? {
    yylval.number = strtod(yytext, NULL);
    if (!isfinite(yylval.number)) return invalid("number too large");
    return emit_token(NUMBER, "NUMBER");
}
\"[^\"\r\n]*\" {
    yylval.string = malloc(yyleng - 1);
    if (!yylval.string) return invalid("out of memory");
    memcpy(yylval.string, yytext + 1, yyleng - 2);
    yylval.string[yyleng - 2] = '\0';
    return emit_token(STRING, "STRING");
}
"#"[^\r\n]*     { /* Ignore comments. */ }
[ \t\r\n]+      { /* Ignore whitespace. */ }
[A-Za-z_][A-Za-z_0-9]* { return invalid("unknown keyword"); }
.             { return invalid("unexpected character"); }
%%
