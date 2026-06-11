# Prevent commands from being displayed on the screen during execution
.SILENT:

.PHONY: all help get format format-check analyze test check clean
COVERAGE_DIR = ./coverage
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