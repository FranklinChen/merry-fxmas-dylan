# AGENTS.md

Guidance for agents and contributors working in this repository.

## Intent

The point of this project is the recursive syntactic macro in
`src/lib/merry-fxmas.dylan`, which expands a decimal numeral into that many
straight-line calls at compile time. Replacing the expansion with a run-time
loop, or sidelining the macro, removes the reason the project exists.
`make check` fails if the greetings become a run-time loop; the unit tests do
not. Neither notices hand-written `greet` calls, so watch for those in review.

The README holds the reasoning behind the macro, the module split, and the
types. Read it before changing any of them.

## Build traps

Verified against Open Dylan 2026.2 and deft v0.13.0.

- **`deft build` exits 0 when the build fails**, emitting no binaries. Its exit
  status is not a gate; `make build` deletes the binaries, then requires them.
  `deft test` is unaffected and exits 1 correctly.
- **The log prints `Build of 'X' completed` immediately before `failed with
  exit status 3`.** Grepping for "completed" reports success on a broken build.
- **`Serious warning` is a build failure**, not something to triage later.
- **A source file missing from its `.lid` `Files:` list is silently ignored**,
  undefined references and all. Paths there are relative to the `.lid`.
- **Every `.dylan` file needs a `Module:` header.** Omitting it surfaces as
  `Internal error: Link failed: File dylanmakefile.mkf does not exist`.
- **`registry/` holds absolute paths.** A copied checkout builds the original's
  sources until `deft update` is run in the copy.
- **A constant of the wrong type is not a compile error.** Passing 0 where
  `limited(<integer>, min: 1)` is required compiles silently and fails at run
  time. Do not claim a limited type gives a compile-time guarantee.
- **Macro patterns: delimit a possibly empty part with brackets**, not
  semicolons, which failed to match empty parts.
- **Build with `--all`.** Libraries are version-checked at startup, so an
  executable left unrelinked against a rebuilt core library dies at run time.

## Commands

`make`, `make run`, `make test`, `make check`, `make tutorial`, `make lint`,
`make clean` cover normal work; run `make ci` before calling a change done. Test-runner
flags the README does not mention:

```
./_build/bin/merry-fxmas-test-suite --list tests
./_build/bin/merry-fxmas-test-suite --run <test-name>
./_build/bin/merry-fxmas-test-suite --progress all --report full
```

To add a dependency: put it in `dylan-package.json`, run `deft update`, then
add a `use` clause to the `define library`. It must exist in `pacman-catalog`.

## Rules

- Never name stdout in the core library. It writes to a `<stream>` it is
  handed, and that seam is what makes it testable.
- Never write a greeting position by hand, or add a greeting-count constant.
  The numeral in `write-greetings` is the single source of truth, and the test
  suite owns its own expected count.
- Never export `greet`. It takes any integer; being private is what keeps
  position 0 out.
- Never export the implementation module. The library exports only
  `merry-fxmas`, so its `create` list is exactly the public API.
- Never add a unit test for a call that must not compile. Add a `REJECT` line
  to `scripts/check-artifacts.sh`.
- Shell scripts are bash and pass `shellcheck` at its default severity.
- Keep `expected-countdown` free of `format`. Sharing the implementation's
  formatting call would let a bug cancel out on both sides of the assertion.
- Never commit `_build/`, `_packages/`, `registry/`, `_test/`. All generated.

## Docs

- `docs/tutorial.md` teaches; the README is reference. Explain an idea in one
  of them and link to it from the other.
- Tutorial code is compiled and its output compared. The meaning of each fence
  (`dylan`, `dylan reject`, `text`, bare) is at the top of
  `scripts/run-tutorial.sh`. A `reject` block must be a single line.
- A macro change in the library may need the same change in the tutorial's
  simplified version and its "Read the real thing" table.

## CI

`.github/workflows/build-and-test.yml` runs `make test check tutorial` on Linux
and macOS, and `make lint`. Change a gate in the Makefile, not in the workflow. `make ci`
runs the same gates locally.

All version pins, and the date they were last checked, live in the workflow
file. Re-check the published tags with `gh api` before bumping any of them;
never copy them forward on faith.
