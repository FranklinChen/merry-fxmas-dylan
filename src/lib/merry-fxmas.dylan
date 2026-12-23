Module: merry-fxmas-impl
Synopsis: A recursive syntactic macro that expands to a countdown of greetings.
Author: Franklin Chen
Copyright: (c) 2012-2026 Franklin Chen

// Write a single greeting to `stream`.
//
// Private to this library. Only `count-down` below calls it, and only with a
// position of the form 1 + 1 + ..., so no caller passes zero or less. Macro hygiene lets a client's expansion call it all the same.
define function greet
    (stream :: <stream>, position :: <integer>) => ()
  format(stream, "Merry Christmas Bill %d!\n", position);
end function;

// The demonstration piece (docs/tutorial.md builds it step by step): write a countdown whose length is given as a
// decimal numeral, one digit per token.
//
//   repeat-greeting(stream, 2 5);    // Bill 25 down to Bill 1
//
// The digits are separate tokens because a macro can match a token but cannot
// look inside one: 25 is a single token, and is a syntax error here.
//
// The stream expression is evaluated exactly once. Requiring ?first makes an
// empty numeral a syntax error rather than a silent countdown from zero.
define macro repeat-greeting
  { repeat-greeting(?stream:expression, ?first:token ?rest:*) }
    => { begin
           let greeting-stream = ?stream;
           read-numeral(greeting-stream [] ?first ?rest)
         end }
end macro;

// Private helpers. Each takes the output stream's name, then the tally.
//
// The tally is the number read so far, in unary: 3 is `+ 1 + 1 + 1`. The
// brackets delimit it, which keeps an empty tally unambiguous. (Delimiting
// with semicolons does not work: Open Dylan 2026.2 mismatches empty sections.)

// Read digits left to right: value = value * 10 + digit.
define macro read-numeral
  { read-numeral(?out:name [?tally:*]) }
    => { count-down(?out ?tally) }
  { read-numeral(?out:name [?tally:*] ?digits:*) }
    => { add-digit(?out
                     [?tally ?tally ?tally ?tally ?tally
                      ?tally ?tally ?tally ?tally ?tally]
                     ?digits) }
end macro;

// Add the leading digit to the tally, one mark at a time: each digit is one
// mark more than the digit below it. Any token other than a digit matches no
// rule, which fails the build.
define macro add-digit
  { add-digit(?out:name [?tally:*] 0 ?rest:*) }
    => { read-numeral(?out [?tally] ?rest) }
  { add-digit(?out:name [?tally:*] 1 ?rest:*) }
    => { add-digit(?out [?tally + 1] 0 ?rest) }
  { add-digit(?out:name [?tally:*] 2 ?rest:*) }
    => { add-digit(?out [?tally + 1] 1 ?rest) }
  { add-digit(?out:name [?tally:*] 3 ?rest:*) }
    => { add-digit(?out [?tally + 1] 2 ?rest) }
  { add-digit(?out:name [?tally:*] 4 ?rest:*) }
    => { add-digit(?out [?tally + 1] 3 ?rest) }
  { add-digit(?out:name [?tally:*] 5 ?rest:*) }
    => { add-digit(?out [?tally + 1] 4 ?rest) }
  { add-digit(?out:name [?tally:*] 6 ?rest:*) }
    => { add-digit(?out [?tally + 1] 5 ?rest) }
  { add-digit(?out:name [?tally:*] 7 ?rest:*) }
    => { add-digit(?out [?tally + 1] 6 ?rest) }
  { add-digit(?out:name [?tally:*] 8 ?rest:*) }
    => { add-digit(?out [?tally + 1] 7 ?rest) }
  { add-digit(?out:name [?tally:*] 9 ?rest:*) }
    => { add-digit(?out [?tally + 1] 8 ?rest) }
end macro;

// Emit one greeting per mark. Writing `1` in place of the first `+ 1` turns
// the tally into the expression `1 + 1 + ...`, which is the position itself
// and which the compiler folds to a constant.
define macro count-down
  { count-down(?out:name) }
    => { }
  { count-down(?out:name + 1 ?fewer:*) }
    => { greet(?out, 1 ?fewer); count-down(?out ?fewer) }
end macro;

// Write the traditional countdown, 25 descending to 1.
//
// The numeral is the only statement of the length in this library.
define function write-greetings (stream :: <stream>) => ()
  repeat-greeting(stream, 2 5);
end function;
