# Expense Management Language (EML)
A small compiler-construction project using Flex, GNU Bison and C.

## Windows setup (Ubuntu/WSL)
If WSL is not installed, use Administrator PowerShell: `wsl --install`.
Restart if requested. Open Ubuntu and run:
```bash
sudo apt update
sudo apt install flex bison build-essential -y
```

Extract the ZIP, open the ExpenseManagementLanguage folder in a terminal
inside Ubuntu (for example, `cd /mnt/c/Users/YOUR_WINDOWS_NAME/Downloads/ExpenseManagementLanguage`).
Alternatively, open the folder in VS Code using its WSL extension.

## Build
```bash
bison -d -o parser.tab.c parser.y
flex -o lex.yy.c lexer.l
gcc -Wall -Wextra parser.tab.c lex.yy.c -o eml
```
Or simply run `make`.

## Run
```bash
./eml input.eml
```

To see the lexer token stream as well, run `./eml --tokens input.eml`.

## Expected output
```text
Syntax analysis successful.
Total income: LKR 50000.00
Total expenses: LKR 11500.00
Food expenses: LKR 6500.00
Balance: LKR 38500.00
Food budget exceeded by LKR 500.00

--- Expense Summary ---
Total income: LKR 50000.00
Total expenses: LKR 11500.00
Balance: LKR 38500.00
Expenses by category:
  Food: LKR 6500.00
  Transport: LKR 3000.00
  Shopping: LKR 2000.00
```

## Tests
```bash
make test
```
Or run the files individually:
- `./eml tests/within_budget.eml` — valid syntax, Food budget remaining LKR 8799.50, balance LKR 18799.50.
- `./eml tests/invalid_syntax.eml` — syntax error (wrong operand order).
- `./eml tests/missing_semicolon.eml` — syntax error.
- `./eml tests/invalid_keyword.eml` — lexical error.

Capture your own screenshots after running the valid and invalid cases.

## Explain the implementation
- lexer.l: regular expressions recognize keywords, numbers, quoted strings and semicolons; whitespace is ignored; invalid characters/keywords are reported with line numbers.
- parser.y: grammar requires BEGIN, one or more valid statements, and END. It collects commands using semantic actions and executes them only after successful parsing. C functions calculate values and keep category totals.
- input.eml: source program in the custom language.
- Makefile: generates the lexer and parser then compiles the C program.

## Report outline
1. Introduction: need for a simple command language for managing expenses; define lexical and syntax analysis.
2. Problem definition: record income and expenses, group by category, track budgets, and display totals.
3. Methodology: Flex patterns, Bison grammar rules, token stream example, semantic actions, and error handling.
4. Results: actual screenshots of the valid example, an invalid keyword, and an invalid statement.
5. Conclusion: successful analysis and processing; limitations and possible improvements.

Design limits: input keywords are uppercase, category names are quoted and case-sensitive, data is only in memory, amounts are non-negative decimal numbers, and computations use double precision (not production-grade financial arithmetic). A budget check is only active when explicitly requested. Commands execute in source order after the whole program passes syntax analysis. The project does not store data between executions or have a GUI.
