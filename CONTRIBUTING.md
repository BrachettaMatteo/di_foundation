# Contributing to DI Foundation

First off, thank you for considering contributing to **DI Foundation**! It's people like you who make this library robust, scalable, and reliable for the Dart & Flutter community.

To ensure a smooth collaboration process and maintain high code quality, please read and follow this architectural guide before submitting your contributions.

## Local Development Setup

We officially support **Development Containers** to automate your environment setup. You can choose between the automated containerized setup or manual configuration.

### Option A: Automated Setup (Recommended)

If you use **VS Code** and have the **Dev Containers** extension installed (or use GitHub Codespaces):

1. Open the project folder in VS Code.
2. Click **"Reopen in Container"** when prompted (or open the Command Palette and select `Dev Containers: Reopen in Container`).
3. The environment will automatically install `make`, project dependencies, and configure your Git Hooks seamlessly. You are ready to code!

### Option B: Manual Setup

If you prefer to develop directly on your host machine, ensure your environment is properly configured:

#### Prerequisites

- **Dart SDK:** `^3.9.2` (or a compatible Flutter version)
- **Make:** Installed on your system (highly recommended for running automation tasks)

#### 1. Configure Git Hooks Manually

Link the local automated validations (formatting, static analysis, and commit message syntax checking) by running these commands once in your terminal:

```bash
# Redirect Git to read hooks from the tracked repository directory
git config core.hooksPath .githooks

# Grant execution permissions to the native hook scripts (macOS/Linux)
chmod +x .githooks/pre-commit
chmod +x .githooks/commit-msg
```

### Useful Makefile Commands

Whether you use the Dev Container or manual setup, you can manage the lifecycle using our `Makefile` shortcuts:

- `make help` — Display all available commands and targets.
- `make get` — Install project dependencies.
- `make format` — Automatically format all Dart source code.
- `make format-check` — Verify if the project code conforms to standard formatting rules.
- `make analyze` — Run the Dart analyzer with strict fatal warning flags.
- `make test` — Run the full suite of local unit tests.
- `make coverage` — Run tests, collect coverage data, and build a structured LCOV report at `./coverage/lcov.info`.
- `make check` — Run the complete local quality pipeline (format verification, analysis, and tests).
- `make bump-version VERSION=X.Y.Z DATE=YYYY-MM-DD` — Safely update the project version across `pubspec.yaml`, `CITATION.cff`, and `README.md` badges.
- `make clean` — Wipe temporary build artifacts, system caches, and previous coverage folders.

> **Important:** Always run `make check` and ensure it passes completely before pushing your changes or opening a PR.

## Commit Message Guidelines

We strictly enforce the **Conventional Commits** specification. This policy is automatically validated by our local `.githooks/commit-msg` script.
Your commit messages must follow this structural pattern:

```text
<type>(<scope>): <description>
```

### Common Types:
* `feat:` A new feature for the user.
* `fix:` A bug fix for the user.
* `docs:` Changes to the documentation (like the `README.md` or API comments).
* `style:` Formatting, missing semi-colons, etc. (no production code changes).
* `refactor:` Refactoring production code (e.g., renaming a variable).
* `test:` Adding missing tests or refactoring tests (no production code changes).

## Contribution Workflow

We implement a strict branching model to guarantee the stability of our production codebase. Please execute these steps in order:

### 1. Branch out from `dev`

All standard development happens exclusively on the `dev` branch. Never branch out directly from `main`.

```bash
# Ensure you are tracking the latest dev branch
git checkout dev
git pull origin dev

# Create your isolated feature or bugfix branch
git checkout -b feature/my-awesome-feature
# or
git checkout -b fix/my-bug-fix
```

### 2. Implement Changes & Sync with Remote `dev`

- Write your code following Dart best practices.
- **Add tests** for any new features or bug fixes to avoid test coverage regressions.
- Before pushing, always synchronize your feature branch with the latest changes from the official remote `dev` branch to prevent integration conflicts:

```bash
# Fetch the latest updates from the remote repository
git checkout dev
git pull origin dev

# Go back to your feature branch and integrate the latest dev changes
git checkout feature/my-awesome-feature
git merge dev  # or: git rebase dev

# Run the automation suite locally to ensure everything still passes perfectly
make check
```

### 3. Step 1: Pull Request towards `dev`

Push your local branch changes to the remote repository and open a **Pull Request pointing directly to the `dev` branch**.

- Describe your changes clearly in the PR template.
- Resolve any conflicts and wait for community or maintainer reviews.

### 4. Step 2: Pull Request towards `main`

Once features and fixes on the `dev` branch are thoroughly verified, tested, and marked for a stable release, a **Pull Request from `dev` to `main`** will be initiated.

> **Strict Pipeline Rule:** The `main` branch **exclusively accepts** Pull Requests originating from the `dev` branch. Direct Pull Requests from feature or personal branches into `main` will be automatically rejected.

> **Approval Policy:** Any PR directed to the `main` branch **must be reviewed and approved** by a Maintainer or Admin before it can be merged into production.

## Emergency Hotfixes (Exemption Policy)

- **Exemption Rule:** In the event of critical bugs, production crashes, or severe security vulnerabilities that require immediate resolution, the **Repository Owner** and **Designated Maintainers** are **completely exempt** from the standard workflow restrictions.
- They are authorized to **commit directly to the `main` branch** (or open an emergency hotfix PR bypassing the `dev` branch stage) to ensure immediate service recovery.
- Right after the hotfix is successfully applied to `main`, the Maintainers will perform an immediate backport to sync and realign the `dev` branch.

## Code Style & Guidelines

- **Formatting:** Run `dart format .` or use `make check` to ensure your code matches the official Dart style guide.
- **Static Analysis:** Address all warnings. The Dart analyzer is configured with strict flags (`fatal-warnings`); any warning will cause the CI/CD pipeline to fail.
- **Documentation:** Update the `README.md` or inline documentation (triple-slash `///` comments) if you introduce public API changes or new architectural features.

Thank you again for dedicating your time to helping us grow! Happy coding!
