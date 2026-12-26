%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

extern FILE *yyin;
extern int yylineno;
extern int lexical_error;
extern int trace_tokens;
int yylex(void);
void yyerror(const char *message);

enum CommandType {
    ADD_INCOME, ADD_EXPENSE, SET_BUDGET, SHOW_INCOME, SHOW_EXPENSE,
    SHOW_CATEGORY, SHOW_BALANCE, CHECK_BUDGET, SHOW_SUMMARY,
    COUNT_INCOME, COUNT_EXPENSE, SHOW_MAX_EXPENSE, SHOW_AVERAGE_EXPENSE,
    SHOW_TOTAL_BUDGET, CHECK_ALL_BUDGETS
};
typedef struct {
    enum CommandType type;
    char *name;
    double amount;
} Command;

static Command *commands = NULL;
static size_t count = 0;
static size_t capacity = 0;
static void add_command(enum CommandType type, char *name, double amount);
static int execute_commands(void);
static void cleanup(void);
%}

%define parse.error detailed
%union {
    double number;
    char *string;
}
%token START END INCOME EXPENSE BUDGET TOTAL CATEGORY BALANCE CHECK SUMMARY
%token COUNT MAXIMUM AVERAGE ALL BUDGETS
%token SEMICOLON INVALID
%token <number> NUMBER
%token <string> STRING
%destructor { free($$); } <string>
%start program
%%
program:
    START statement_list END
    ;

statement_list:
    statement
    | statement_list statement
    ;

statement:
    INCOME STRING NUMBER SEMICOLON
        { add_command(ADD_INCOME, $2, $3); }
    | EXPENSE STRING NUMBER SEMICOLON
        { add_command(ADD_EXPENSE, $2, $3); }
    | BUDGET STRING NUMBER SEMICOLON
        { add_command(SET_BUDGET, $2, $3); }
    | TOTAL INCOME SEMICOLON
        { add_command(SHOW_INCOME, NULL, 0); }
    | TOTAL EXPENSE SEMICOLON
        { add_command(SHOW_EXPENSE, NULL, 0); }
    | TOTAL CATEGORY STRING SEMICOLON
        { add_command(SHOW_CATEGORY, $3, 0); }
    | BALANCE SEMICOLON
        { add_command(SHOW_BALANCE, NULL, 0); }
    | CHECK BUDGET STRING SEMICOLON
        { add_command(CHECK_BUDGET, $3, 0); }
    | SUMMARY SEMICOLON
        { add_command(SHOW_SUMMARY, NULL, 0); }
    | COUNT INCOME SEMICOLON
        { add_command(COUNT_INCOME, NULL, 0); }
    | COUNT EXPENSE SEMICOLON
        { add_command(COUNT_EXPENSE, NULL, 0); }
    | MAXIMUM EXPENSE SEMICOLON
        { add_command(SHOW_MAX_EXPENSE, NULL, 0); }
    | AVERAGE EXPENSE SEMICOLON
        { add_command(SHOW_AVERAGE_EXPENSE, NULL, 0); }
    | TOTAL BUDGET SEMICOLON
        { add_command(SHOW_TOTAL_BUDGET, NULL, 0); }
    | CHECK ALL BUDGETS SEMICOLON
        { add_command(CHECK_ALL_BUDGETS, NULL, 0); }
    ;
%%
/* Semantic actions save commands; execute only after valid syntax. */
static void add_command(enum CommandType type, char *name, double amount) {
    if (count == capacity) {
        size_t next = capacity ? capacity * 2 : 16;
        Command *new_commands = realloc(commands, next * sizeof(*commands));
        if (!new_commands) {
            fprintf(stderr, "Out of memory.\n");
            free(name);
            exit(EXIT_FAILURE);
        }
        commands = new_commands;
        capacity = next;
    }
    commands[count++] = (Command){type, name, amount};
}

typedef struct {
    const char *name;
    double spent;
    double budget;
    int has_budget;
} Category;

/* Report actual execution-state amounts for the graphical dashboard. */
static void report_budget_utilization(const Category *cat) {
    if (cat && cat->has_budget) {
        printf("Budget utilization: %s | spent LKR %.2f | budget LKR %.2f\n",
               cat->name, cat->spent, cat->budget);
    }
}

/* Reuse a single budget checker for both budget query commands. */
static void report_budget(const Category *cat, const char *name) {
    if (!cat || !cat->has_budget) {
        printf("%s: No budget set.\n", name);
    } else if (cat->spent > cat->budget) {
        printf("%s budget exceeded by LKR %.2f\n", name,
               cat->spent - cat->budget);
    } else {
        printf("%s budget remaining: LKR %.2f\n", name,
               cat->budget - cat->spent);
    }
    report_budget_utilization(cat);
}

static int execute_commands(void) {
    /* At most one new category can be created by each command. */
    Category *categories = calloc(count, sizeof(*categories));
    size_t category_count = 0;
    double income = 0, expenses = 0, max_expense = 0;
    size_t income_count = 0, expense_count = 0;

    if (!categories) {
        fprintf(stderr, "Out of memory.\n");
        return 1;
    }

    for (size_t i = 0; i < count; i++) {
        Command c = commands[i];
        Category *cat = NULL;

        if (c.type == ADD_EXPENSE || c.type == SET_BUDGET ||
            c.type == SHOW_CATEGORY || c.type == CHECK_BUDGET) {
            for (size_t j = 0; j < category_count; j++) {
                if (strcmp(categories[j].name, c.name) == 0) {
                    cat = &categories[j];
                    break;
                }
            }
            if (!cat && (c.type == ADD_EXPENSE || c.type == SET_BUDGET)) {
                cat = &categories[category_count++];
                cat->name = c.name;
            }
        }

        switch (c.type) {
        case ADD_INCOME:
            income += c.amount;
            income_count++;
            break;
        case ADD_EXPENSE:
            expenses += c.amount;
            expense_count++;
            if (c.amount > max_expense) max_expense = c.amount;
            cat->spent += c.amount;
            break;
        case SET_BUDGET:
            cat->budget = c.amount;
            cat->has_budget = 1;
            break;
        case SHOW_INCOME:
            printf("Total income: LKR %.2f\n", income);
            break;
        case SHOW_EXPENSE:
            printf("Total expenses: LKR %.2f\n", expenses);
            break;
        case SHOW_CATEGORY:
            printf("%s expenses: LKR %.2f\n", c.name, cat ? cat->spent : 0);
            break;
        case SHOW_BALANCE:
            printf("Balance: LKR %.2f\n", income - expenses);
            break;
        case CHECK_BUDGET:
            report_budget(cat, c.name);
            break;
        case COUNT_INCOME:
            printf("Income transactions: %zu\n", income_count);
            break;
        case COUNT_EXPENSE:
            printf("Expense transactions: %zu\n", expense_count);
            break;
        case SHOW_MAX_EXPENSE:
            printf("Maximum expense: LKR %.2f\n", max_expense);
            break;
        case SHOW_AVERAGE_EXPENSE:
            printf("Average expense: LKR %.2f\n",
                   expense_count ? expenses / expense_count : 0.0);
            break;
        case SHOW_TOTAL_BUDGET: {
            double total_budget = 0;
            for (size_t j = 0; j < category_count; j++) {
                if (categories[j].has_budget)
                    total_budget += categories[j].budget;
            }
            printf("Total budget: LKR %.2f\n", total_budget);
            break;
        }
        case CHECK_ALL_BUDGETS: {
            size_t checked = 0;
            for (size_t j = 0; j < category_count; j++) {
                if (categories[j].has_budget) {
                    report_budget(&categories[j], categories[j].name);
                    checked++;
                }
            }
            if (!checked) puts("No budgets set.");
            break;
        }
        case SHOW_SUMMARY:
            printf("\n--- Expense Summary ---\n");
            printf("Total income: LKR %.2f\n", income);
            printf("Total expenses: LKR %.2f\n", expenses);
            printf("Balance: LKR %.2f\n", income - expenses);
            printf("Expenses by category:\n");
            for (size_t j = 0; j < category_count; j++) {
                printf("  %s: LKR %.2f\n", categories[j].name,
                       categories[j].spent);
            }
            /* A summary also includes all currently assigned budgets. */
            for (size_t j = 0; j < category_count; j++)
                report_budget_utilization(&categories[j]);
            break;
        }
    }
    free(categories);
    return 0;
}

static void cleanup(void) {
    for (size_t i = 0; i < count; i++) free(commands[i].name);
    free(commands);
}

void yyerror(const char *message) {
    if (!lexical_error)
        fprintf(stderr, "Syntax error on line %d: %s\n", yylineno, message);
}

int main(int argc, char **argv) {
    if (argc == 3 && strcmp(argv[1], "--tokens") == 0) {
        trace_tokens = 1;
    } else if (argc != 2) {
        fprintf(stderr, "Usage: %s [--tokens] input.eml\n", argv[0]);
        return 1;
    }
    const char *filename = argv[argc - 1];
    yyin = fopen(filename, "r");
    if (!yyin) {
        perror(filename);
        return 1;
    }
    int result = yyparse();
    fclose(yyin);

    if (result == 0 && !lexical_error) {
        puts("Syntax analysis successful.");
        result = execute_commands();
    } else {
        result = 1;
    }

    cleanup();
    return result;
}
