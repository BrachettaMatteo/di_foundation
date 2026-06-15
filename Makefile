# Prevent commands from being displayed on the screen during execution
.SILENT:

.PHONY: all help get format format-check analyze test check clean
COVERAGE_DIR = ./coverage
# Detect operating system
UNAME_S := $(shell uname -s)

ifeq ($(UNAME_S),Darwin)
    # Syntax for macOS
    SED_INPLACE := sed -i ""
else
    # Syntax for Linux (e.g., GitHub Actions)
    SED_INPLACE := sed -i
endif
# Default target runs all validation checks
all: check

help: ## Display this help menu
	@echo "Usage: make [target]"
	@echo ""
	@echo "Available Targets:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-15s\033[0m %s\n", $$1, $$2}'

get: ## Fetch package dependencies
	echo ">>> Fetching dependencies..."
	dart pub get

format: ## Format Dart source code
	echo ">>> Formatting Dart code..."
	dart format .

format-check: ## Check if Dart code is properly formatted
	echo ">>> Checking code formatting..."
	dart format --output=none --set-exit-if-changed .

analyze: ## Run static analysis with fatal warnings
	echo ">>> Running static analysis..."
	dart analyze --fatal-warnings

test: ## Run unit tests
	echo ">>> Running unit tests..."
	dart test

test-coverage: ## Run unit tests and collect raw coverage data
	echo ">>> Cleaning old coverage data..."
	rm -rf $(COVERAGE_DIR)
	echo ">>> Creating coverage directory..."
	mkdir -p $(COVERAGE_DIR)/json
	echo ">>> Running tests with coverage tracking..."
	dart test --coverage=$(COVERAGE_DIR)/json

coverage: test-coverage ## Generate readable LCOV coverage report
	echo ">>> Formatting coverage report into LCOV..."
	dart run coverage:format_coverage --lcov --in=$(COVERAGE_DIR)/json --out=$(COVERAGE_DIR)/lcov.info --report-on=lib
	echo ">>> Coverage report generated successfully at: $(COVERAGE_DIR)/lcov.info"
check: format-check analyze test ## Run format check, static analysis, and tests
	echo ">>> All local validation checks passed successfully."

clean: ## Remove build artifacts and temporary files
	echo ">>> Cleaning build artifacts and cache..."
	rm -rf .dart_tool/ .packages pubspec.lock .coverage/ build/

bump-version: ## Bump project version and date across all tracked files. Usage: make bump-version VERSION=M.m.p DATE=yyyy-mm-dd
	@echo "Updating files to version $(VERSION) with date $(DATE)..."
	
	# Update pubspec.yaml
	$(SED_INPLACE) "s/^version:.*/version: $(VERSION)/" pubspec.yaml
	
	# Update CITATION.cff
	$(SED_INPLACE) "s/^version:.*/version: $(VERSION)/" CITATION.cff
	$(SED_INPLACE) "s/^date-released:.*/date-released: $(DATE)/" CITATION.cff
	
	# Update version badge in README.md (Image URL)
	$(SED_INPLACE) "s/badge\/Version-[0-9.]*-/badge\/Version-$(VERSION)-/" README.md
	
	# Update alt text in README.md (translated to English)
	$(SED_INPLACE) "s/current version .* of project/current version $(VERSION) of project/" README.md

	# Update git dependency version ref in README.md
	$(SED_INPLACE) "s/ref: v.*/ref: v$(VERSION)/" README.md