# Build a countdown out of macros

This project prints 25 greetings from one line, `repeat-greeting(stream, 2 5)`,
with no loop. This tutorial builds that macro from nothing, in six steps. You
need to know how to program; you do not need to know Dylan.

Each step asks you to predict something. Do it before reading on: the wrong
guesses are where the learning is.

**This page is a program.** `make tutorial` compiles every code block on it, in
order, and checks the output shown. So you can experiment by editing a block
here and running `make tutorial` again. Error messages use this page's line
numbers.

## Just enough Dylan

```dylan
define function say (n :: <integer>) => ()
  format-out("Merry Christmas Bill %d!\n", n);
end function;

say(3);
```

```text
Merry Christmas Bill 3!
```

`n :: <integer>` declares a type, and `=> ()` says that nothing is returned.
Names may contain hyphens, so `greet-twice` is one name, not a subtraction.

## Step 1: a macro rewrites code

A function receives values while the program runs. A macro receives *code*
while the program compiles, and replaces it with other code.

```dylan
define macro greet-twice
  { greet-twice(?n:expression) }
    => { begin say(?n); say(?n) end }
end macro;

greet-twice(5);
```

```text
Merry Christmas Bill 5!
Merry Christmas Bill 5!
```

Left of `=>` is a pattern, right of it a template. `?n:expression` matches any
expression and names it `?n`; the template pastes it back in. The compiler sees
`begin say(5); say(5) end`, as if you had typed that.

**Predict.** This function returns 1, then 2, then 3, and so on. What does the
last line print?

```dylan
define variable *last-number* = 0;

define function next-number () => (n :: <integer>)
  *last-number* := *last-number* + 1;
end function;

greet-twice(next-number());
```

<details>
<summary>Answer</summary>

```text
Merry Christmas Bill 1!
Merry Christmas Bill 2!
```

`?n` stands for the code `next-number()`, not for its value. The code was
pasted twice, so it ran twice.

</details>

To run it once, have the template store the value in a variable:

```dylan
define macro greet-same-twice
  { greet-same-twice(?n:expression) }
    => { begin let n = ?n; say(n); say(n) end }
end macro;

greet-same-twice(next-number());
```

```text
Merry Christmas Bill 3!
Merry Christmas Bill 3!
```

> **Used in the real macro:** `let greeting-stream = ?stream;` is there so that
> the stream expression runs once, not 25 times.

## Step 2: a macro's variables are its own

That template created a variable called `n`. What if the caller has an `n` too?

**Predict.** Pasting text would give `let n = 100; say(n); say(n)`. Is that what
happens?

```dylan
define macro greet-then-100
  { greet-then-100(?x:expression) }
    => { begin let n = 100; say(?x); say(n) end }
end macro;

begin
  let n = 7;
  greet-then-100(n);
end;
```

<details>
<summary>Answer</summary>

```text
Merry Christmas Bill 7!
Merry Christmas Bill 100!
```

The caller's `n` and the macro's `n` are different variables that happen to be
spelled alike. Each name keeps the meaning it had where it was written. This is
called **hygiene**.

</details>

> **Used in the real macro:** hygiene also covers functions. The library's
> `greet` is private, yet the macro can call it from your code, because the name
> `greet` was written inside the library.

## Step 3: recursion instead of a loop

A macro may have several rules, tried from top to bottom, and a template may
use the macro again. That is enough to walk along a list:

```dylan
define macro greet-each
  { greet-each() }
    => { }
  { greet-each(?n:token ?rest:*) }
    => { say(?n); greet-each(?rest) }
end macro;

greet-each(3 2 1);
```

```text
Merry Christmas Bill 3!
Merry Christmas Bill 2!
Merry Christmas Bill 1!
```

A **token** is the smallest unit of code: a name, a number, an operator.
`?n:token` takes exactly one, and `?rest:*` takes everything left, even if that
is nothing. So the compiler works like this:

```
greet-each(3 2 1)
say(3); greet-each(2 1)
say(3); say(2); greet-each(1)
say(3); say(2); say(1); greet-each()
say(3); say(2); say(1);
```

No loop remains. The first rule, matching an empty list, is what stops the
recursion.

The project itself used to work this way: someone typed every number from 25
down to 1. But `greet-each(3 2 2)` would compile just as happily. It would be better
to write only the 25.

## Step 4: macros cannot do arithmetic

The obvious plan is to greet `?n`, then recur with `?n - 1` until reaching 0.

**Predict.** What does each line print?

```dylan
define macro describe
  { describe(2) }        => { "two" }
  { describe(?other:*) } => { "not two" }
end macro;

format-out("%s\n", describe(2));
format-out("%s\n", describe(3 - 1));
```

<details>
<summary>Answer</summary>

```text
two
not two
```

`3 - 1` is three tokens. It will *become* 2, but only after macros have
finished. At this stage it is just code that does not look like `2`.

</details>

So the obvious plan never stops: `3 - 1 - 1 - 1` never matches `0`. The macro
keeps expanding until the compiler itself crashes (Open Dylan 2026.2 does so with
a segmentation fault). We need a way to count that uses only what macros can do, which is matching and pasting
tokens.

## Step 5: count with marks

Count as you would on a wall: one mark per item. Removing a mark is just
matching it and not pasting it back.

Any token could be the mark. We use the pair `+ 1`, and here is why:

```dylan
define macro greet-marks
  { greet-marks() }
    => { }
  { greet-marks(+ 1 ?fewer:*) }
    => { say(1 ?fewer); greet-marks(?fewer) }
end macro;

greet-marks(+ 1 + 1 + 1);
```

```text
Merry Christmas Bill 3!
Merry Christmas Bill 2!
Merry Christmas Bill 1!
```

Look at `say(1 ?fewer)`. We matched three marks, `+ 1 + 1 + 1`. With the first
one replaced by a plain `1`, that is `1 + 1 + 1`: ordinary Dylan, worth 3.

```
greet-marks(+ 1 + 1 + 1)
say(1 + 1 + 1); greet-marks(+ 1 + 1)
say(1 + 1 + 1); say(1 + 1); greet-marks(+ 1)
say(1 + 1 + 1); say(1 + 1); say(1); greet-marks()
```

**This is the central idea of the project.** The marks are something a macro can
count *and* code the compiler can evaluate. The macro never learns what the
number is. It hands over the sum, and the compiler works it out.

Notice what else we gained. The numbers are now 3, 2, 1 because the marks run
out one at a time. There is no longer a way to write them in the wrong order.

## Step 6: turn digits into marks

Nobody wants to type 25 marks. People read `25` from left to right like this:

| Read | Total so far |
| --- | --- |
| nothing | 0 |
| `2` | 0 × 10 + 2 = 2 |
| `5` | 2 × 10 + 5 = 25 |

Both operations are possible with marks. Multiplying by ten is pasting the marks
ten times. Adding a digit is adding that many marks. This version knows only the
digits 0 to 3, to keep it short:

```dylan
define macro greet-number
  { greet-number(?digits:*) }
    => { read-digits([] ?digits) }
end macro;

define macro read-digits
  // No digits left: the marks are complete.
  { read-digits([?marks:*]) }
    => { greet-marks(?marks) }
  // Otherwise, multiply by ten and then add the next digit.
  { read-digits([?marks:*] ?digits:*) }
    => { add-one-digit([?marks ?marks ?marks ?marks ?marks
                        ?marks ?marks ?marks ?marks ?marks] ?digits) }
end macro;

define macro add-one-digit
  { add-one-digit([?marks:*] 0 ?rest:*) } => { read-digits([?marks] ?rest) }
  { add-one-digit([?marks:*] 1 ?rest:*) } => { add-one-digit([?marks + 1] 0 ?rest) }
  { add-one-digit([?marks:*] 2 ?rest:*) } => { add-one-digit([?marks + 1] 1 ?rest) }
  { add-one-digit([?marks:*] 3 ?rest:*) } => { add-one-digit([?marks + 1] 2 ?rest) }
end macro;

greet-number(1 2);
```

```text
Merry Christmas Bill 12!
Merry Christmas Bill 11!
Merry Christmas Bill 10!
Merry Christmas Bill 9!
Merry Christmas Bill 8!
Merry Christmas Bill 7!
Merry Christmas Bill 6!
Merry Christmas Bill 5!
Merry Christmas Bill 4!
Merry Christmas Bill 3!
Merry Christmas Bill 2!
Merry Christmas Bill 1!
```

- The brackets keep the marks apart from the digits still to be read. They are
  not a Dylan list; the macro only uses them as a fence.
- Each digit adds one mark and becomes the digit below it. To add 3, add 1 and
  then add 2.

Here is `1 2` being read:

```
read-digits  ([] 1 2)              nothing read yet
add-one-digit([] 1 2)              0 × 10 is still no marks
add-one-digit([+ 1] 0 2)           1 is one mark and then 0
read-digits  ([+ 1] 2)             the 1 is done
add-one-digit([ten marks] 2)       1 × 10
add-one-digit([eleven marks] 1)
add-one-digit([twelve marks] 0)
read-digits  ([twelve marks])      no digits left
greet-marks  (twelve marks)
```

**Predict.** Which of these compile?

```dylan reject
greet-number(1 7);
```

```dylan reject
greet-number(12);
```

<details>
<summary>Answer</summary>

Neither. There is no rule for `7` in our short version. And `12` without a space
is one token: a macro can compare it with another token, but cannot look inside
it to find a 1 and a 2. That is why the project writes `2 5`.

When no rule matches, the build fails, so a mistake here is found before the
program ever runs.

</details>

## Read the real thing

You can now read all of [`merry-fxmas.dylan`](../src/lib/merry-fxmas.dylan):

| Here | In the library | What the library adds |
| --- | --- | --- |
| `say` | `greet` | Writes to any stream, not only the screen |
| `greet-number` | `repeat-greeting` | Evaluates the stream once; requires a digit |
| `read-digits` | `read-numeral` | |
| `add-one-digit` | `add-digit` | Digits 4 to 9 |
| `greet-marks` | `count-down` | |

```dylan
repeat-greeting(*standard-output*, 3);
```

```text
Merry Christmas Bill 3!
Merry Christmas Bill 2!
Merry Christmas Bill 1!
```

Are the sums really gone before the program runs? The compiler can print its
intermediate code. For `write-greetings` it contains 25 calls, starting with
these (shortened):

```
METHOD write-greetings (stream :: <stream>) => ()
  [CALL greet (stream, ^25)]
  [CALL greet (stream, ^24)]
  [CALL greet (stream, ^23)]
```

`make check` tests exactly this. It matters because a loop would print the same
greetings, so no test of the output could tell the difference.

## Exercises

**1.** What does `greet-number(0 3)` print?

<details>
<summary>Answer</summary>

```dylan
greet-number(0 3);
```

```text
Merry Christmas Bill 3!
Merry Christmas Bill 2!
Merry Christmas Bill 1!
```

The leading 0 adds no marks, and ten times no marks is still none.

</details>

**2.** What would happen if you deleted the first rule of `greet-marks`? Decide,
then try it.

<details>
<summary>Answer</summary>

The build fails. When the marks run out, `greet-marks()` matches no rule. An
empty list is not a special case that takes care of itself; some rule has to
accept it.

</details>

**3.** Write `greet-binary`, so that `greet-binary(1 0 1)` counts down from 5.
Hint: very little changes.

<details>
<summary>Answer</summary>

Paste the marks twice instead of ten times, and keep only the digits 0 and 1.
The base of the number system is simply how many times `?marks` appears.

```dylan
define macro greet-binary
  { greet-binary(?bits:*) } => { read-bits([] ?bits) }
end macro;

define macro read-bits
  { read-bits([?marks:*]) }         => { greet-marks(?marks) }
  { read-bits([?marks:*] ?bits:*) } => { add-bit([?marks ?marks] ?bits) }
end macro;

define macro add-bit
  { add-bit([?marks:*] 0 ?rest:*) } => { read-bits([?marks] ?rest) }
  { add-bit([?marks:*] 1 ?rest:*) } => { read-bits([?marks + 1] ?rest) }
end macro;

greet-binary(1 0 1);
```

```text
Merry Christmas Bill 5!
Merry Christmas Bill 4!
Merry Christmas Bill 3!
Merry Christmas Bill 2!
Merry Christmas Bill 1!
```

</details>

**4.** Counting down from 500 takes far more than twice as long to compile as
250. Why?

<details>
<summary>Answer</summary>

Greeting number *n* is written as a sum of *n* ones. All the sums together for
250 contain 250 + 249 + ... + 1 = 31,375 ones; for 500 they contain 125,250,
which is four times as many. The compiler was slower still than that suggests: 3
seconds against 30 when measured. We have not looked into where the rest goes.

</details>
