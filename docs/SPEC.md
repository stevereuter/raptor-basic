# Raptor BASIC Specifications

Raptor BASIC is a multi-level, Ahead-of-Time (AOT) compiled interpreter for the Commodore 64. It is specifically designed to be:

- **Fast:** Code is fully tokenized, linked, and optimized before execution ever starts.
- **Accessible:** Native on-hardware development — runs entirely on the C64 with no external PC or cross-compiler required, while offering a modern, clean syntax.
- **Efficient:** Only compiled bytecode is stored, with variable allocations and references resolved inline.

## The Compilation Pipeline

Raptor BASIC operates through four distinct processing phases:

- **Entry:** Converts source code text into intermediate byte data.
- **Linker:** Performs pre-run symbol resolution and pointer linking.
- **Runtime:** Executes the flattened bytecode stream with maximum 6502 speed.
- **List:** Reconstructs readable source lines back from the compiled byte data.

## Performance Comparison: C64 BASIC 2.0 vs. Raptor BASIC

### Memory Layout Example

**C64 BASIC 2.0 (20 bytes total):** Allocates 13 bytes for code and 7 bytes for the variable, split across separate memory locations.

```basic
1000 X = 255
```

**_Raptor BASIC _** (6 bytes total): Code and variable data are stored compactly inline.

```basic
1000 LET X = 255
```

### Execution Speedups

1. Variable Resolution: At runtime, C64 BASIC 2.0 must perform a lookup in its variable table every time X is referenced. The Raptor BASIC linker updates all variable references to direct pointers at compile time, making values instantly available.
2. Control Flow (GOTO): Stock C64 BASIC has to sequentially traverse the program's linked list to find target line numbers during jumps. The Raptor BASIC linker replaces all line number references with direct memory pointers for instant jumps.

## Program Structure

Programs should be split into distinct parts. All variable definitions, functions, and subroutines should be grouped together, and the main program code on its own. These sections will act as lookup tables during linking. The first and last instance of these is stored in the program header.

- constants
- variables
- functions
- subroutines
- program

These section do not need to be in this order, but if the program is not last it will require the [END](#end) keyword to signal a stop. As the first for sections are only used by the AOT process, only the program section is executed at run-time.

The program is written with a single instruction per line, although some instructions have multiple parts that are written in blocks over multiple lines that contain other instructions, such as a `FOR` loop.

Each line in the program will start with the line number and the length of the line. The length will be used for jumps and line shifting.

{type}{line number x2}{length}{...instruction}

### Line Numbers

Line numbers are stored as an unsigned integer from 1-65025.

### Zero Page usage

- **Entry:** Holds input stream
- **Linker:** Holds pointer references (may not be needed)
- **Runtime:** Holds status, function values, and return stack
- **List:** Holds the parsed readable line

#### Input Layout

Streams the entry into $0C (up to 84 characters) and adds the length to $03.

| Register | Use             |
| -------- | --------------- |
| $03      | line length     |
| $0C      | line characters |

#### Run Time Layout

| Register | Use                     |
| -------- | ----------------------- |
| $03      | stack length            |
| $04      | program position        |
| $06      | return value holder     |
| $08      | first parameter holder  |
| $0A      | second parameter holder |
| $0C      | third parameter holder  |
| $0E      | temporary storage       |
| $10      | call stack              |

### Program header

| Register    | Use                 |
| ----------- | ------------------- |
| $0801       | State               |
| $0802-5     | constants pointers  |
| $0806-9     | variable pointers   |
| $080A-D     | function pointers   |
| $080E-11    | subroutine pointers |
| $0802-$9FFF | program pointers    |

## Interpreter

### Type system

Once the program is interpreted it's stored as byte code. Everything to be processed is defined by a type definition that the runtime interpreter uses to execute the program. After the type definition will be the data that is needed for the type. For example a `PRINT "HELLO"` instruction would contain:

- type of system function with 1 parameter
- PRINT system ID
- PRINT sub pointers
- type of static string value for the parameter
- string length
- string size
- string data

#### General

| Bit     | Description | Values                                                           |
| ------- | ----------- | ---------------------------------------------------------------- |
| 1       | source      | 0: system (named sub/func) 1: user (lines, varables, fn, sub)    |
| 2 and 3 | data type   | 00: byte, 01: int, 10: string, 11: function                      |
| 4       | mutable     | 0: no, static, 1: yes, variable                                  |
| 5       | array       | 0: no, single, 1: yes, array                                     |
| 6       | source      | 0: no, reference, 1: yes, is source                              |
| 7 and 8 | options     | param count/number type 0: value, 1: variable (named), 2: scoped |

#### Variables

| Bit     | Description | Values                                      |
| ------- | ----------- | ------------------------------------------- |
| 1       | source      | 1: user                                     |
| 2 and 3 | data        | 00: byte, 01: int, 10: string, 11: function |
| 4       | mutable     | 0: static, 1: variable                      |
| 5       | array       | 0: single, 1: array                         |
| 6       | value       | 0: value, 1: reference                      |
| 7 and 8 | options     | scope level 0 - 3                           |

#### System Functions

| Bit     | Description | Values                 |
| ------- | ----------- | ---------------------- |
| 1       | source      | 0: system              |
| 2 and 3 | data        | 11: function           |
| 4       | mutable     | 0: static              |
| 5       | array       | 0: single              |
| 6       | value       | 1: reference           |
| 7 and 8 | options     | func param count 0 - 3 |

#### Index

| Name         | Use |              Data type 2, 4 | Mutable 8 | Array 16 | Source 32 |      Options 64, 128 |    Value |
| :----------- | --: | --------------------------: | --------: | -------: | --------: | -------------------: | -------: |
| Line numbers |   0 |                     1 (int) |         0 |        0 |      0, 1 |                    0 |    2, 34 |
| Labels       |   0 |                     1 (int) |         0 |        0 |      0, 1 |            1 (named) | 130, 162 |
| LET BYTE     |   1 |                           0 |         1 |     0, 1 |      0, 1 |        0, 2 (scoped) |        - |
| LET INT      |   1 |                     1( int) |         1 |     0, 1 |      0, 1 |        0, 2 (scoped) |        - |
| LET STRING   |   1 | 0, 1, 2 (byte, int, string) |         1 |        1 |      0, 1 |        0, 2 (scoped) |        - |
| CONST BYTE   |   1 |                    0 (byte) |         0 |     0, 1 |      0, 1 | 0, 1 (named, scoped) |        - |
| CONST INT    |   1 |                    1 ( int) |         0 |     0, 1 |      0, 1 | 0, 1 (named, scoped) |        - |
| CONST STRING |   1 |                 2 ( string) |         0 |     0, 1 |      0, 1 | 0, 1 (named, scoped) |        - |

### Line entry

This is the part of the interpreter that takes the input for the user and processes it. The input stream is first converted into byte code, then either written to the program RAM or executed. Nested functions will be moved to the front of the line and stored in anonymous variables which will be referenced as the parent functions parameter to allow for the LTR program flow.

1. write the line into zero page
2. generate byte code at end of program RAM
3. shift nested functions to the front and add anonymous variables
4. remove spaces
5. add to program or execute

| Register | Use              |
| -------- | ---------------- |
| $03      | stack length     |
| $04      | program position |
| $10      | call stack       |

### AOT line linker

May not be needed

### AOT variable resolver

May not be needed

### AOT block scoped variable resolver

Functions and subroutines will push the return register into the runtime stack. The end keywords will pop the register and jump back to the program.

GOSUB and FN will push the next register into the stack. ENDSUB and ENDFN will pull register and jump.
Inline FN will do the same thing with a hidden ENDFN keyword at the end of the line.

### Run time processor

TODO: this looks like a duplicate

| Register | Use                     |
| -------- | ----------------------- |
| $03      | stack length            |
| $04      | program position        |
| $06      | return value holder     |
| $08      | first parameter holder  |
| $0A      | second parameter holder |
| $0C      | third parameter holder  |
| $0E      | temporary storage       |
| $10      | call stack              |

## Assignment operators

Assign the value of 25:

```basic
B = 25
```

Assign a run time value based on a condition:
Ternary operator (condition) ? assign if true : assign if false

```basic
B = (A == 5) ? 1 : 0
```

Using shorthand to add to and subtract from the variable value:

```basic
B += 10 (B = B + 10)
B -= 10 (B = B - 10)
```

Shorthand for single increment and decrement:

```basic
B++ (B = B + 1)
B-- (B = B - 1)
```

Using shorthand to multiply and divide the variable value:

```basic
B *= 10 (B = B * 10)
B /= 10 (B = B / 10)
```

## Comparison operators

Comparison operators are evaluated using a false value of 0. All other values are considereed truethy.

```basic
IF A THEN PRINT "TRUE"

IF NOT A THEN PRINT "FALSE"
```

| Comparison               | Expression |
| ------------------------ | ---------: |
| equal to                 |     3 == 3 |
| not equal to             |     3 <> 5 |
| greater than             |      5 > 3 |
| less than                |      3 < 5 |
| greater than or equal to |     5 >= 5 |
| less than or equal to    |     5 <= 5 |

All comparisons are done from left to right with the type being set by the left value. So comparing a byte with an int would ignore the high byte of the int. If comparing a byte to a string, the length will be used.

## Bitwise Operators

AND
| Expression | Result |
| --- | ---: |
| 0 AND 0 | 0 |
| 0 AND 1 | 0 |
| 1 AND 0 | 0 |
| 1 AND 1 | 1 |

OR
| Expression | Result |
| --- | ---: |
| 0 OR 0 | 0 |
| 0 OR 1 | 1 |
| 1 OR 0 | 1 |
| 1 OR 1 | 1 |

XOR
| Expression | Result |
| --- | ---: |
| 0 XOR 0 | 0 |
| 0 XOR 1 | 1 |
| 1 XOR 0 | 1 |
| 1 XOR 1 | 0 |

## Language Paradigms: Subroutines vs. Functions

Raptor BASIC makes a strict distinction between Subroutines (imperative commands) and Functions (value-returning operations). This design keeps high-level code readable while giving the compiler room to generate optimal bytecode.

**_Subroutines_** (Imperative Commands)
Subroutines perform actions or control program flow. They use a natural-language, clause-driven syntax with contextual keywords (such as STEP, TO, or FROM) to modify their behavior without wrapping parameters in heavy function calls.

- Syntax Style: Natural keyword clauses, separated by commas or modifiers.
- Return Value: None.
- Side Effects: Directly alters system state, memory, or execution flow.

Subroutine examples using contextual modifier keywords

```Basic
FOR I = 0 TO 100 STEP 2
WRITE 1024, AR STEP 40
```

**_Functions_** (Functional Expressions)
Functions transform input data into a single output value. They rely on strict functional scope marked by parentheses () to clarify operator precedence and nested parameter boundaries. The parameters that are defined use block scope.

- Syntax Style: Explicit parenthesized argument lists NAME(arg1, arg2).
- Return Value: Evaluates to a typed result (BYTE, WORD, STR).
- Placement: Used inline within assignments, logic checks, or passed as arguments into Subroutines.

Function examples operating within expressions and subroutines

```Basic
LET X = ABS(Y)
PRINT LEFT(S, 1)
```

## System Stack

The custom zero page stack is used when jumping to a function or subroutine that requires so that the interpreter can return to the part of the progrem that if left. All system functions and subroutines do this automatically using RTS. For user define functions and subroutines this is handled with specific keywords.

Used to push the current position into the stack:

- [FN](#def-fn)
- [GOSUB](#gosub)

Use to pop the position off of the stack and continue the interpreter:

- [ENDFN](#endfn)
- [ENDSUB](#endsub)

The stack has an index and values. When the pointer is 0 it points to the first byte in the stack data. When a 16 bit address is added, the pointer is incremented on each byte ending on the next empty register. So if the value is 2 there is 1 address in memory.

## System Keywords

### BOT

Returns the bottom index of a [QUE](#que). Unlike [POP](#pop) the bottom index is not changed leaving the value at the bottom of the QUE.

```basic
RETURN_VALUE = BOT(QUE_REFERENCE)
B = BOT(Q)
```

### BYTE

The `BYTE` function can be used to convert a string to a byte.

```basic
RETURN_BYTE = BYTE(STRING_VALUE)
B = BYTE("255")
```

Also used as a type definition when defining a byte variable or constant, see [CONST](#const) and [LET](#let). This is the default data type and doesn't need the BYTE keyword.

[Variable](#let) or type byte

```basic
LET B
```

[Constant](#const) of type byte

```basic
CONST CB = 25
```

A [block scoped variable](#block-scoped-variables) with type byte. Block scoped variables are only used as parameters in FOR, FN, and SUB in those blocks.

```basic
FOR I = 0 TO 9
PRINT I
NEXT
```

### CONST

Saving a value as a constant instead of a variable will add speed as the value will actually be copied to all locations instead of the pointer reference. It will take up no more space than a variable but will avoid the lookup. Like variables, multiple constants can be defined inline. Variables are byte by default and require the the INT keyword for an integer value.

```basic
CONST B = 255

CONST A = 10, B = 20, C = 20

CONST INT I = 1000
```

### DEF FN

For defining custom functions that return a value from any part of the program. Functions use 3-4 character names, can have 1 to 3 parameters which are [block scope variables](#temporary-block-scope-variables), and return a value. The return value is byte by default by can be int using the INT keyword. Functions can be written 2 ways.

**_Inline functions_** are for simple calculations and address immediately returned.

```basic
DEF FN NAME([PARAM_1, PARAM_2, PARAM_3]) => RETURN_OPEEATION

DEF FN ROLL(BYTE D) => RND(D) + 1
```

**_Block Functions_** can be any number of lines, must return a value using [RETURN](#RETURN), and must end using [ENDFN](#endfn).

```basic
DEF FN SUP(BYTE X, BYTE Y)
IF !X THEN RETURN 0
IF !Y THEN RETURN 0
RETURN X\*Y
ENDFN
```

Returning INT
```basic
DEF FN INT RSCN() => RND(1000)
```

#### RETURN

For setting the return value in user defined block functions. This will also trigger a jump to the [ENDFN](#endfn) keword at the end of the block.

#### ENDFN

For defining the end of a user defined block function. This will pull the past location from the runtime stack to return the program back to the point where the function was called.

### DIM

Define an array dimension of a specified type. A string cannot be defined as an array because it is actually an array type. See [STR](#str) for more details.

`{type}{name x2}{size x2}{data...}`

Define with an explicit size

```basic
DIM BYTE[10] B
```

Define with an implicit size

```basic
DIM BYTE B = [1, 2, 3, 4]
```

### END

Stops the runtime interpreter.

```basic
END
```

### FOR

For creating a loop based on a range or array.

#### FOR TO

Loop through a number range from a specified starting point, end point, and increment step. A block scoped variable is use to hold the index value. See [block scoped variables](#block-scoped-variables) for more details.

Default single step increment

```basic
FOR [TYPE] INDEX_NAME =  TO END_VALUE [STEP STEP_VALUE = 1]

FOR I = 0 TO 10
PRINT I
NEXT
```

Increment with a different value.

```basic
FOR INT I = 0 TO 1000 STEP 100
PRINT I
NEXT
```

Use a decending index with a decrement.

```basic
FOR INT I = 100 TO 0 STEP -10
PRINT I
NEXT
```

#### FOR IN

Loop through an array. A block scoped variable is use to hold the value of the current array element. See [block scoped variables](#block-scoped-variables) for more details.

Use an array reference.

```basic
DIM BA = [1, 2, 3]

FOR B IN BA
PRINT B
NEXT
```

Use an inline array constant.

```basic
FOR I IN [1, 2, 3]
PRINT I
NEXT
```

### GET

Get key press from buffer

### GOTO

Used to jump to a different line in the program. A line number or [label](#labels) can be used for the target.

```basic
GOTO 10
GOTO MAIN
```

### GOSUB

Used to jump to a user defined [SUB](#sub), and return when complete. A line number or [label](#labels) can be used for the target.

```basic
GOSUB 500
GOSUB DRAW
```

#### SUB

User defined subroutine definition. A subroutine is any block of code that starts with `SUB` ends with [ENDSUB](#endsub). Which is used to return to the [GOSUB](#gosub) command that called it. A `SUB` can be called by name which must be 3-4 characters or by line number. These should only be reached via a `GOSUB` due to how the [Stack](#system-stack) is used. Up to 3 parameters can also, which are Block Scoped Variables.

#### ENDSUB

Defines the end of a user subroutine. This is a trigger that will return the program to the code that called the subroutine.

```basic
GOSUB BRDR
...
SUB BRDR
POKE 53281, 0
ENDSUB
```

### IF

Used to conditionally execute code. The `IF` code will be executed when the condition evaluates to a truthy value, and an `ELSE` can be used to execute values of a falsy value. There are 2 ways to write an `IF` statement.
_Memory note_: Due to the LTR processing, anonymous variables will be added to the code before the IF statement when compassion operators are used.

**_Inline IF Statements_** are written on a single line and can be used to jump to a line.

Using if to jump to lines of code.

```basic
IF CONDITION_TRUTHY THEN GOTO_LINE [ELSE GOTO_LINE]

IF A THEN 200
IF A THEN 200 ELSE 300
```

**_Block IF Statements_** are written across multiple lines using block scope.

```basic
IF A == 3
PRINT "A IS 3"
GOSUB 500
ENDIF

IF A ==3
PRINT "A IS 3"
GOSUB 500
ELSE
PRINT "A IS NOT 3"
GOSUB 600
ENDIF
```

### INPUT

For getting input from the user

### INT

The `INT` function can be used to convert a string to an integer.

```basic
RETURN_INT = INT(STRING_VALUE)
B = INT("255")
```

Also used as a type definition when defining a integer variable or constant, see [CONST](#const) and [LET](#let), and a function for parsing a string to an integer.

[Variable](#let) or type integer

```basic
LET INT B
```

[Constant](#const) of type integer

```basic
CONST INT CB = 25
```

A [block scoped variable](#block-scoped-variables) with type integer

```basic
FOR INT I = 1000 TO 1009
PRINT I
NEXT
```

### Labels

You can create a label that can be used to jump to using [GOTO](#goto) and [GOSUB](#gosub) instead of using the line number. The interpreter will replace the label with the correct pointer to the line. Labels must be 3-4 characters

```basic
MAIN:
...
GOTO MAIN
```

### LEFT

Returns the left part of a string of X length.

```basic
RETURN_STR = LEFT(STR_VAL, LENGTH)

L = LEFT(SV, 2)
```

### LEN

Returns the length byte value from an array. For regular number [DIM](#dim) type arrays, ([BYTE](#byte) and [INT](#int), the size of the array is returned. For [STR](#str) the length is returned. For [QUE](#que)) the range is used (difference for bottom to top.)

```basic
RETURN_VAL = LEN(ARRAY)

LET STR[10] ST = "HI"
REM RETURNS 2
L = LEN(ST)

LET BYTE[10] BT
REM RETURNS 10
L = LEN(BT)
```

### LET

Define a variable with global scope that can be accessed and assigned to at any point in the program (except when overwritten by [block scoped variables](#block-scoped-variables).) Variables must use 1-2 character names.
A string is handled as an array type in Raptor BASIC. See [STR](#str) for more information.

Define an integer or byte variable.
Memory: {type}{name x2}{value base on data type} (byte 4, int 5)

```basic
LET [TYPE] NAME [= INITIAL VALUE]

LET B
LET INT I
```

Multiple definition of the same type can be defined inline. All variables must be defined before used.

```basic
LET A, B, C, D, E
```

Defining with a default value will add that value into memory. TODO: should it be okay to run these lines of code multiple times as we are really only doing an assignment, as the actual definition will be handled AOT?
Memory: {type}{name x2}{value base on data type}{default value} (byte 5, int 7)

```basic
LET B = 255
LET INT I = 1000
```

#### Block Scoped Variables

Variables defined with [LET](#let) and [CONST](#const) have global scope and can be accessed anywhere. Block scoped variables are function and subroutines parameters defined that will only be available in that block, and will prevent access to any global variables with the same name. Block Scoped variables must use a single character name. If you want to use a global variable, just reference it and make sure no parameter has the same name.

`FOR` loops use these for the index variable, `I` below:

```basic
FOR I = 1 TO 10
REM I IS ONLY AVAILABLE HERE AND
REM WILL PREVENT ACCESS TO A GLOBAL I
NEXT
```

Custom functions use these as parameters, `X` and `Y` below:

```basic
DEF FN ARA(X, Y)
REN X AND Y ARE ONLY AVAILABLE HERE
ENDIF
```

Custom subroutines can also use these as parameters, `X` and `Y` below:

```basic
SUB ARA(X, Y)
REN X AND Y ARE ONLY AVAILABLE HERE
ENDSUB

GOSUB ARA 2, 4
```

A block of code is code that has a specific start and end point that is only reached via a condition. See the table below for all blacks:

| Start         | End                              |
| ------------- | -------------------------------- |
| [FOR](#for)   | [NEXT](#next)                    |
| [FN](#def-fn) | [ENDFN](#endfn)                  |
| [SUB](#sub)   | [ENDSUB](#endsub)                |

### LINK

AOT interpreter pre-run variable and line linking. Can be run independently so that the program can be saved in a ready state.
TODO:

1. write constants
2. link variables
3. link labels
4. link functions
5. link subroutines
6. link block variables
7. link anonymous variables

### LIST

For listing the program lines in the readable form.
TODO: need to add short cuts and filters

### ON

Used to jump to a line or subroutine based on a variable index value. The value relates to the index of the parameter. Index 1 would jump to the first parameter, 2 to the second, and so on. Indexes out of range will be ignored.

#### ON GOTO

```basic
ON VALUE GOTO ...LINE

ON X GOTO 10, 20, 30
```

#### ON GOSUB

This can only be used with subroutines without parameters.

```basic
ON VALUE GOSUB ...LINE

ON X GOSUB 10, 20, 30
```

### PRINT

Outputs PETSCII text and characters to the screen at the current cursor position. Multiple strings and PETSCII byte values can be chained with commas without inserting extra spaces or trailing newlines (use 13 explicitly when you want a carriage return).

```basic
PRINT STRING
PRINT "HELLO"

LET STR NM = "RAPTOR"
PRINT "HELLO ", NM

PRINT BYTE
REM PRINT WITH EXPLICIT RETURN
PRINT "HELLO RAPTOR", 13
```

### PEEK

Returns the value stored in memory.

```basic
RETURN_VAL_BYTE = PEEK(REGISTER)
B = PEEK(57820)
```

### POKE

Set the value in memory.

```basic
POKE REGISTER_INT, VALUE_BYTE
POKE 57280, 1
```

### POP

Returns the bottom value from a [QUE](#que) and updates the bottom index pointer. Unlike [BOT](#bot), this will essentially remove the value returned as it is now beyond the index pointer.
Note that if the `QUE` is empty, zero is returned.

```basic
VALUE = POP(QUE_REF)
V = POP(Q)
```

### PULL

Returns the top value from a [QUE](#que) and updates the top index pointer. Unlike [TOP](#top), this will essentially remove the value returned as it is now beyond the index pointer.
Note that if the `QUE` is empty, zero is returned.

```basic
VALUE = PULL(QUE_REF)
V = PULL(Q)
```

### PUSH

Pushes the value to the top of a [QUE](#que) and updates the top index pointer. This is the only way to add values to a QUE.
Now if the `QUE` is full, the bottom value will be dropped.

```basic
PUSH QUE_REF, VALUE
PUSH QUE, 25
```

### QUE

A queue is an array with a top and bottom pointer for tracking items that are added and removed. A negative 1 offset is used for an empty state which requires an extra register in the array to allow for the correct length. So a queue with a size of 10 will actually use 11 registers. If a pointer reaches either end of the index range, they will loop to the other end based on the current action. This allows values to be continuosly added. The [PUSH](#push), [PULL](#pull), and [POP](#pop) functions are used to add and remove value based on FIFO or FILO principals. The [TOP](#top) and [BOT](#bot) can be used to return the end values without moving the pointers. The reference can be passed to array type subroutines to return all the items from the bottom to the top.

`{type}{name x2}{size x2}{top x2}{bottom x2}{data...}`

Empty state
| 0 | 1 | 2 | 3 | 4 | 5 |
| --- | --- | --- | --- | --- | --- |
| top | | | | | |
| | | | | | |
| | bot | | | | |

```basic
DIM QUE BYTE[5] QB
REM ADD VALUES
PUSH(QB, 10)
PUSH(QB, 20)
PUSH(QB, 30)
```

| 0   | 1   | 2   | 3   | 4   | 5   |
| --- | --- | --- | --- | --- | --- |
|     |     |     | top |     |     |
|     | 10  | 20  | 30  |     |     |
|     | bot |     |     |     |     |

Get the top value of 30

```basic
B = TOP(QB)
```

Get the bottom value of 10

```basic
B = BOT(QB)
```

Return the bottom value while moving the bottom pointer up.

```basic
B = POP(QB)
```

| 0   | 1   | 2   | 3   | 4   | 5   |
| --- | --- | --- | --- | --- | --- |
|     |     |     | top |     |     |
|     | 10  | 20  | 30  |     |     |
|     |     | bot |     |     |     |

Return the top value while moving the top pointer down.

```basic
B = PULL(QB)
```

| 0   | 1   | 2   | 3   | 4   | 5   |
| --- | --- | --- | --- | --- | --- |
|     | top |     |     |     |     |
| 10  | 20  | 30  |     |     |     |
|     | bot |     |     |     |     |

To allow the queue to work continuously, when a push occurs with top at the max index, it will be set to 0 and the value added in the first index. Values will constantly loop in this way.
Pushing a 6th value to a queue with a size of 5 would hit the zero state of a negative 1 offset causing the bottom to be incremented and lost.

| 0   | 1       | 2   | 3   | 4   | 5   |
| --- | ------- | --- | --- | --- | --- |
| top |         |     |     |     |     |
| 60  | 10 lost | 20  | 30  | 40  | 50  |
|     | bot ->  | bot |     |     |     |

TODO: May drop this in favor of specific subroutines as this will create large anonymous variables.
The `QUE` keyword can also be used to get all the current data from bottom to top.

```basic
PRINT QUE(Q)
```

### READ

Returns data from memory into an array.

```basic
BYTE_ARR = READ(START_REG, LENGTH)
LET BYTE[3] BA
BA = READ(1024, 3)

WRITE 52244, "HELLO WORLD"
PRINT READ(52244, 11)
```

### RIGHT

Returns the left pay off a string up to X length.

```basic
RETURN_STR = RIGHT(STR_REF, LENGTH)
R = RIGHT(SV, 2)
```

### REM

Used for leaving a comment (remark) in the program. The interpreter will automatically jump over these lines by creating a hidden `GOTO` to the next line number.

```basic
REM THIS IS A COMMENT
```

### RND

Random number generator.

### RPT

TODO: Evaluate the need for this as it could create large anonymous variables which can not be determined at run time.
Returns a string of repeated characters X number of times.

```basic
RETURN_STR = RPT(CHAR, COUNT)

S = RPT("*", 10)
```

### RUN

Starts the program execution. This will first run [LINK](#link) if the program status is dirty, then runs the program.

### SCR

Returns the C64 screen code corresponding to a PETSCII character, making it easy to write readable characters to screen memory without memorizing screen code numbers.

"A" -> 65 -> 1

```basic
REG_VAL = SCR(CHAR)
C = SCR("A")

POKE 1024, SCR("A")
```

### STR

The `STR` function can be used to convert a number to a string.

```basic
LET STR[4] NM
NM = STR(1234)
```

The `STR` keyword is also used for your definition in variables and constants.

String are a type of array that require a length to be defined. This is due to how Raptor BASIC stores all data within the program. See [DIM](#dim) for more details. The main difference between a string and array is that the size is split into 2 values, the first byte is the length and the second is the size. This means string are limited to 255 in length. When [LEN](#len) is used it will only return the length data.

`{type}{name x2}{length}{size}{data...}`

Define a string by explicit length.

```basic
LET STR[10] SV
```

Define a string with an implicit length based on the default value.

```basic
LET STR SV = "HELLO"
```

Define a string with an explicit length and a default value which is less than the length.

```basic
LET STR[10] SV = "HELLO"
```

You can also manipulate the string length by assigning a number value. Assigning a byte will be stored in the length. The string data is not changed, so setting it back will restore the original value.

```basic
LET STRING HI = "HELLO"
HI = 0
```

### SUBSTR

Returns part of a string.

```basic
RETURN_STR = SUBSTR(STR_REF, START_POS, LENGTH)
S = SUBSTR(SV, 2, 2)
```

### TOP

Returns the top value from a [QUE](#que). Unlike [PULL](#pull) the index is not changed and the value stays at the top.

```basic
VALUE = TOP(QUE_REF)
V = TOP(Q)
```

### WRITE

Write data to multiple memory registers. This is a companion to [POKE](#poke) which writes a single byte.

```basic
WRITE TARGET, DATA [STEP OFFSET = 1]
```

Write from static array to consecutive registers.

```basic
WRITE 1024, [1, 2, 3]
```

This would write ABC at the beginning of the screen.

Write from array variable.

```basic
LET BYTE BA = [1, 2, 3]
WRITE 1024, BA
```

Write to non consecutive registers by step interval.

```basic
WRITE 1024, BA STEP 40
```

This would write vertically on the screen.

You can also write from an `INT` value instead of an array to allow a simplified way to update registers that are designed to hold `INT` values (such as SID frequency and pulse width.)

```basic
WRITE $D400, 12000
```
