SHELL := /usr/bin/env bash
.SHELLFLAGS := -euo pipefail -c

PYTHON ?= python3
SWIFT ?= swift
SWIFT_LLVM_COV ?= $(shell xcrun --find llvm-cov 2>/dev/null)
SWIFT_COVERAGE_MIN ?= 75
DOCS_OUTPUT_DIR ?= _site
DOCS_HOSTING_BASE_PATH ?= $(notdir $(CURDIR))

.PHONY: build test coverage coverage-check coverage-tools-test docs serve-docs sonar sonar-scan ci

build:
	$(SWIFT) build

test:
	$(SWIFT) test

coverage:
	@test -n "$(SWIFT_LLVM_COV)" || { printf 'llvm-cov is required\n' >&2; exit 1; }
	@: > coverage.lcov
	@: > coverage.xml
	$(SWIFT) test --enable-code-coverage
	@test_binary="$$(find .build -path '*ReformPackageTests.xctest/Contents/MacOS/ReformPackageTests' -type f -print -quit)"; \
	profile="$$(find .build -path '*/codecov/default.profdata' -type f -print -quit)"; \
	test -n "$$test_binary" && test -n "$$profile" || { printf 'Swift coverage artifacts are missing\n' >&2; exit 2; }; \
	"$(SWIFT_LLVM_COV)" export -format=lcov -instr-profile="$$profile" "$$test_binary" \
		--sources Models --sources Services --sources Stores > coverage.lcov
	$(PYTHON) Tools/coverage/lcov-to-sonarqube-generic.py coverage.lcov coverage.xml \
		--exclude '*/Services/AppleFoundationWritingService.swift' \
		--exclude '*/Services/DocumentImporter.swift' \
		--exclude '*/Services/KeychainService.swift' \
		--exclude '*/Services/OpenAIWritingService.swift'

coverage-check: coverage
	$(PYTHON) Tools/coverage/check-coverage.py --minimum "$(SWIFT_COVERAGE_MIN)" --coverage coverage.xml

coverage-tools-test:
	$(PYTHON) -m unittest discover -s Tools/coverage/tests -p 'test_*.py'

docs:
	DOCS_REPOSITORY="$${DOCS_REPOSITORY:-stephenlclarke/reforminator}" \
		./script/make_docs.sh "$(DOCS_OUTPUT_DIR)" "$(DOCS_HOSTING_BASE_PATH)"

serve-docs: docs
	$(PYTHON) -m http.server 8000 --directory "$(DOCS_OUTPUT_DIR)"

sonar: coverage sonar-scan

sonar-scan:
	@test -f coverage.xml || { printf 'coverage.xml is missing; run make coverage first\n' >&2; exit 2; }
	@sonar_token="$${SONAR_TOKEN:-$${SONAR_TOKEN_PERSONAL:-}}"; \
	test -n "$$sonar_token" || { printf 'SONAR_TOKEN or SONAR_TOKEN_PERSONAL is required\n' >&2; exit 2; }; \
	SONAR_TOKEN="$$sonar_token" sonar-scanner

ci: coverage-tools-test coverage-check docs
