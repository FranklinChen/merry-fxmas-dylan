# merry-fxmas: say "Merry Christmas" 25 times, using a syntactic macro.
#
# CI runs these same targets, so a local pass predicts a CI pass.
#
# Requires Open Dylan: https://opendylan.org/

BINARIES := _build/bin/merry-fxmas-app _build/bin/merry-fxmas-test-suite

.PHONY: all update build run test check tutorial lint clean ci

# Targets share _build, so `make -j` must not interleave them.
.NOTPARALLEL:

all: build

# Installs dependencies into _packages/ and regenerates registry/, which is
# why neither is checked in. Cheap and idempotent on a warm workspace.
update:
	deft update

# `deft build` exits 0 even when the compiler fails (verified against deft
# v0.13.0), so its exit status is not a gate. Delete the binaries first, so
# that finding them afterwards proves this build linked them.
build: update
	rm -f $(BINARIES)
	deft build --all
	@for binary in $(BINARIES); do \
		test -x "$$binary" || { \
			echo "build failed: $$binary was not produced" >&2; \
			exit 1; \
		}; \
	done

run: build
	./_build/bin/merry-fxmas-app

# Depends on build rather than re-running update itself: changing the core
# library without relinking the executables produces a library-incompatibility
# error at startup, so always rebuild everything together.
test: build
	deft test --no-build

# What the test suite cannot see: the linked application's output, the
# compile-time expansion, and the calls that must be compile errors.
check: build
	./scripts/check-artifacts.sh

# Compile and run every example in docs/tutorial.md.
tutorial: build
	./scripts/run-tutorial.sh

# actionlint also shellchecks the workflow's own `run:` blocks. Both tools are
# required (brew install actionlint shellcheck): a gate that can skip itself is
# not a gate.
lint:
	shellcheck scripts/*.sh
	actionlint

# Remove everything generated so the next build starts from a clean checkout.
clean:
	rm -rf _build _packages _test registry

ci: lint test check tutorial
