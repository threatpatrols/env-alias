# Makefile for env-alias
# Enforces isolated Python virtual environments using uv to prevent local .venv leakage.

.PHONY: help \
	setup sync check \
	test test-verbose test-all coverage \
	lint format lint-fix typecheck \
	build smoke-wheel bump-patch bump-minor bump-major clean \
	docs-sync docs-build docs-serve

.DEFAULT_GOAL := help

# Isolated uv execution prefix — keeps the venv out of the repo directory.
VENV := $(HOME)/.local/venvs/env-alias
CACHE := /tmp/.uv-cache-env-alias
UV := UV_PROJECT_ENVIRONMENT=$(VENV) UV_CACHE_DIR=$(CACHE) UV_LINK_MODE=copy uv

# Show help menu of available commands
help:
	@echo "Setup & Environment:"
	@echo "  make setup         - Create virtual environment and sync dependencies"
	@echo "  make sync          - Sync python dependencies (dev environment)"
	@echo ""
	@echo "Testing:"
	@echo "  make test          - Run unit and integration tests (skips network/slow)"
	@echo "  make test-verbose  - Run tests verbosely (skips network/slow)"
	@echo "  make test-all      - Run the full test suite incl. slow + network tests"
	@echo "  make coverage      - Run tests with coverage report (htmlcov/)"
	@echo ""
	@echo "Code Quality:"
	@echo "  make check         - Run full local quality gate (lint + typecheck + test + docs-build)"
	@echo "  make lint          - Run linting and format checks (ruff)"
	@echo "  make format        - Format code (ruff)"
	@echo "  make lint-fix      - Auto-fix linting and formatting issues"
	@echo "  make typecheck     - Run type checking (basedpyright)"
	@echo ""
	@echo "Build & Release:"
	@echo "  make build         - Build wheel and source distributions"
	@echo "  make smoke-wheel   - Build wheel, install into throwaway venv, run CLI"
	@echo "  make bump-patch    - Bump the patch version number (e.g. 0.1.0 -> 0.1.1)"
	@echo "  make bump-minor    - Bump the minor version number (e.g. 0.1.0 -> 0.2.0)"
	@echo "  make bump-major    - Bump the major version number (e.g. 0.1.0 -> 1.0.0)"
	@echo "  make clean         - Clean build and cache artifacts"
	@echo ""
	@echo "Documentation:"
	@echo "  make docs-sync     - Sync documentation dependencies"
	@echo "  make docs-build    - Build documentation with strict warning checks"
	@echo "  make docs-serve    - Serve documentation locally"
	@echo ""


# =============================================================================
# Setup & Environment
# =============================================================================

# Create virtual environment and sync dependencies
setup:
	@echo "Initializing isolated virtual environment at $(VENV)..."
	$(UV) venv --clear $(VENV)
	@echo "Syncing dependencies..."
	$(UV) sync --group dev

# Sync Python dependencies
sync:
	$(UV) sync --group dev


# =============================================================================
# Testing
# =============================================================================

# Run tests
test:
	$(UV) run --group dev pytest

# Run tests verbosely
test-verbose:
	$(UV) run --group dev pytest -v

# Run the full test suite including slow and network tests
test-all:
	$(UV) run --group dev pytest -m "not network or network"

# Run tests with coverage
coverage:
	$(UV) run --group dev pytest --cov=env_alias --cov-report=term-missing --cov-report=html
	@echo "Coverage report generated in htmlcov/"


# =============================================================================
# Code Quality
# =============================================================================

# Run full local quality gate
check: lint typecheck test docs-build

# Run linting and format checks
lint:
	$(UV) run --group dev ruff check src tests
	$(UV) run --group dev ruff format --check src tests

# Format code
format:
	$(UV) run --group dev ruff format src tests

# Auto-fix linting and formatting issues
lint-fix:
	$(UV) run --group dev ruff check --fix src tests
	$(UV) run --group dev ruff format src tests

# Run type checking
typecheck:
	$(UV) run --group dev basedpyright


# =============================================================================
# Build & Release
# =============================================================================

# Build distribution packages
build:
	$(UV) build

# Build the wheel, install it into a throwaway venv, and run the CLI.
# Regression guard: the setuptools migration once
# produced a wheel that dropped env_alias.lib / env_alias.models, which a
# --version-only smoke test would not have caught.
#
# `clean` removes stale wheels from a previous version, otherwise the
# dist/env_alias-*.whl install glob would pull conflicting URLs and the
# throwaway venv would never actually get the binary. The `&&` chain aborts on
# the first failing step instead of printing success through an error.
smoke-wheel: clean build
	@tmpdir=$$(mktemp -d); \
	trap 'rm -rf $$tmpdir' EXIT; \
	$(UV) venv $$tmpdir/venv \
	&& $(UV) pip install --python $$tmpdir/venv/bin/python dist/env_alias-*.whl \
	&& echo "-> wheel install OK" \
	&& $$tmpdir/venv/bin/env-alias --version \
	&& printf '\nenv-alias:\n  SMOKE:\n    source: %s/data.txt\n    selector: 1\n' "$$tmpdir" > $$tmpdir/def.yml \
	&& printf 'hello-wheel\n' > $$tmpdir/data.txt \
	&& $$tmpdir/venv/bin/env-alias --generator $$tmpdir/def.yml \
	&& echo "-> generator run OK"

# Bump helper (pure stdlib — avoids pulling in hatch solely for version bumps)
define BUMP_SCRIPT
import pathlib, re, sys
part = sys.argv[1]
path = pathlib.Path("src/env_alias/__init__.py")
text = path.read_text(encoding="utf-8")
m = re.search(r'^__version__\s*=\s*"(\d+)\.(\d+)\.(\d+)"', text, re.M)
assert m, "__version__ not found"
major, minor, patch = map(int, m.groups())
old = f"{major}.{minor}.{patch}"
if part == "major":
    new = f"{major + 1}.0.0"
elif part == "minor":
    new = f"{major}.{minor + 1}.0"
elif part == "patch":
    new = f"{major}.{minor}.{patch + 1}"
else:
    raise SystemExit(f"unknown bump part: {part}")
path.write_text(text[:m.start()] + f'__version__ = "{new}"' + text[m.end():], encoding="utf-8")
print(f"Old: {old}\nNew: {new}")
endef
export BUMP_SCRIPT

# Bump the patch version number (e.g. 0.1.0 -> 0.1.1)
bump-patch:
	@python3 -c "$$BUMP_SCRIPT" patch

# Bump the minor version number (e.g. 0.1.0 -> 0.2.0)
bump-minor:
	@python3 -c "$$BUMP_SCRIPT" minor

# Bump the major version number (e.g. 0.1.0 -> 1.0.0)
bump-major:
	@python3 -c "$$BUMP_SCRIPT" major

# Clean build/test/cache artifacts. Scoped finds never touch _dev/ or .git.
clean:
	rm -rf dist build *.egg-info src/*.egg-info
	find src tests docs -type d \( -name __pycache__ -o -name .pytest_cache -o -name .ruff_cache \) -prune -exec rm -rf {} +
	rm -rf .pytest_cache .ruff_cache htmlcov .coverage


# =============================================================================
# Documentation
# =============================================================================

# UV configuration for documentation (isolated to prevent package dev conflict)
DOCS_VENV := $(HOME)/.local/venvs/env-alias-docs
DOCS_CACHE := /tmp/.uv-cache-env-alias-docs
DOCS_UV := UV_PROJECT_ENVIRONMENT=$(DOCS_VENV) UV_CACHE_DIR=$(DOCS_CACHE) UV_LINK_MODE=copy uv

# Sync documentation dependencies
docs-sync:
	cd docs && $(DOCS_UV) sync --locked

# Build documentation site
docs-build:
	cd docs && $(DOCS_UV) sync --locked && $(DOCS_UV) run zensical build --clean --strict

# Serve documentation locally
docs-serve:
	cd docs && $(DOCS_UV) run zensical serve
