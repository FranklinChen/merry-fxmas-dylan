Module: merry-fxmas-test-suite
Synopsis: Tests for the greeting countdown and the macro that generates it.

// Build the expected countdown without going through `format`.
//
// Deliberate: if the expectation were built with the same `format` call the
// implementation uses, a formatting bug would appear on both sides of the
// assertion and the test would pass anyway.
define function expected-countdown
    (length :: <integer>) => (output :: <string>)
  with-output-to-string (stream)
    for (n from length to 1 by -1)
      write(stream, "Merry Christmas Bill ");
      write(stream, integer-to-string(n));
      write(stream, "!\n");
    end for;
  end
end function;

// Exact text, order, and length of the production countdown. The 25 here is
// an independent expectation; the library exports no count to compare with.
define test test-write-greetings-counts-down-from-25 ()
  assert-equal(expected-countdown(25),
               with-output-to-string (stream) write-greetings(stream) end);
end test;

// Each digit's rule rewrites to the digit below it, so 9 runs every one.
define test test-repeat-greeting-reads-every-digit ()
  assert-equal(expected-countdown(9),
               with-output-to-string (stream)
                 repeat-greeting(stream, 9)
               end);
end test;

// Three digits, with a zero in the middle and unequal outer digits: catches
// a place-value error, reversed digits, or a zero that ends the numeral.
define test test-repeat-greeting-honours-place-value ()
  assert-equal(expected-countdown(102),
               with-output-to-string (stream)
                 repeat-greeting(stream, 1 0 2)
               end);
end test;

define test test-repeat-greeting-from-zero-writes-nothing ()
  assert-equal("",
               with-output-to-string (stream)
                 repeat-greeting(stream, 0)
               end);
end test;

// The stream expression has a side effect here, so evaluating it once per
// greeting instead of once per countdown would be visible.
define test test-repeat-greeting-evaluates-stream-expression-once ()
  let evaluations = 0;
  with-output-to-string (stream)
    local method counted-stream () => (s :: <stream>)
            evaluations := evaluations + 1;
            stream
          end method;
    repeat-greeting(counted-stream(), 3);
  end;
  assert-equal(1, evaluations);
end test;

// Use `_build/bin/merry-fxmas-test-suite --help` to see options.
run-test-application()
