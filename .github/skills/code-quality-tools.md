---
name: code-quality-tools
description: Static analysis, linting, formatting, type checking, security scanning, and complexity tools enforced in CI. For engineer and devops use.
---

# Code Quality Tools

All quality gates run in CI. A PR cannot merge if any gate fails.

This skill describes the *categories* of tooling every project must run, and gives concrete tool suggestions per common stack. Pick the tools for your language; the gates themselves are non-negotiable.

---

## Required Quality Gates

| Gate | Why | Pass criterion |
|---|---|---|
| Format | Consistent style, no diff noise | Repo-wide formatter run, no diff |
| Lint | Catch bug patterns and style issues | Zero violations |
| Type check | Catch contract violations before runtime | Strict mode, zero errors |
| Cyclomatic complexity | Hard cap on function complexity | CC ≤ 10 per function |
| Security scan (code) | Catch unsafe patterns | Zero HIGH or CRITICAL |
| Dependency audit | Catch known CVEs in deps | Zero known CVEs above policy threshold |
| License audit | Block forbidden licences (GPL/AGPL/SSPL) for commercial work | Zero forbidden licences |
| Test coverage | Floor on tested code | 80% per module minimum |
| Secret scan | No credentials in git history | gitleaks (or equivalent) clean |
| Container scan (if shipping images) | Catch image CVEs | trivy clean for HIGH/CRITICAL |

If a gate is genuinely not applicable (e.g. no container images shipped) — document the omission in `decisions/` rather than silently dropping it.

---

## Tool Suggestions Per Stack

Pick the tools native to your stack — the gates are what matter.

### Python

| Gate | Tool |
|---|---|
| Format + lint | `ruff` (replaces flake8, isort, pyupgrade) |
| Type check | `mypy --strict` |
| Complexity | `radon cc` |
| Security (code) | `bandit` |
| Coverage | `pytest-cov` |
| Dep audit | `pip-audit` |
| License audit | `pip-licenses` |

### TypeScript / Node

| Gate | Tool |
|---|---|
| Format | `prettier --check` |
| Lint | `eslint` (with `@typescript-eslint`) |
| Type check | `tsc --noEmit` (strict) |
| Complexity | `eslint` `complexity` rule |
| Security (code) | `eslint-plugin-security` |
| Coverage | `vitest --coverage` / `jest --coverage` |
| Dep audit | `npm audit` / `pnpm audit` |
| License audit | `license-checker` |

### Go

| Gate | Tool |
|---|---|
| Format | `gofmt -l` |
| Lint | `golangci-lint` |
| Type check | built into `go build` |
| Complexity | `gocyclo` |
| Security (code) | `gosec` |
| Coverage | `go test -coverprofile` |
| Dep audit | `govulncheck` |

### Universal

| Gate | Tool |
|---|---|
| Secret scan | `gitleaks` |
| Container scan | `trivy` |

---

## Cyclomatic Complexity Rules

Cyclomatic complexity (CC) measures the number of linearly independent paths through code.

| CC | Rating | Action |
|---|---|---|
| 1–5 | A — Simple | Acceptable |
| 6–10 | B — Moderate | Acceptable, consider simplifying |
| 11–15 | C — Complex | CI fails — must refactor before merge |
| 16–20 | D — Very complex | CI fails |
| 21+ | F — Untestable | CI fails |

**Common causes of high CC and their fixes**:

```
# Bad — CC=8, nested conditions
def classify(score, history, flags):
    if score > 60:
        if history.count > 5:
            if flags.verified:
                return "platinum"
            else:
                return "gold"
        else:
            return "gold"
    elif score > 25:
        ...

# Good — extract early returns and a lookup table
TIERS = [(60, "gold"), (25, "silver"), (-25, "bronze")]

def classify(score: float) -> str:
    for threshold, tier in TIERS:
        if score >= threshold:
            return tier
    return "none"
```

---

## Type Checking Standards

All code must pass the type checker in strict mode. No `# type: ignore` (or equivalent) without a documented reason in a comment.

```
# Bad — untyped
def total(items):
    sum_ = 0
    for x in items:
        sum_ += x["amount"]
    return sum_

# Good — fully typed
def total(items: list[LineItem]) -> Money:
    return sum((item.amount for item in items), start=Money.zero())
```

---

## Security Scanning Notes

The most common high-severity finding across stacks is **SQL injection** via string-built queries. Always use parameterised queries.

```
# CRITICAL vulnerability — never
db.execute(f"SELECT * FROM users WHERE id = '{user_id}'")

# Correct
db.execute("SELECT * FROM users WHERE id = $1", user_id)
```

Other recurring issues to scan for: hardcoded secrets, deserialisation of untrusted input, unsafe URL handling, and weak cryptography choices.

---

## CI Quality Gate (template)

The exact YAML differs per stack — see `.github/workflows/ci.yml` for the skeleton. Pattern:

```
- name: Format check
- name: Lint
- name: Type check
- name: Complexity check
- name: Security scan (code)
- name: Tests + coverage gate
- name: Dependency audit
- name: License audit
- name: Secret scan (gitleaks)
- name: Container scan (trivy, if applicable)
```

All gates must pass. No skip-on-failure suppression.

---

## Pre-commit Hooks (local)

Install pre-commit hooks so issues are caught before they reach CI. The hook tool itself (`pre-commit`) is stack-agnostic; the hooks you wire in are stack-specific.

```yaml
# .pre-commit-config.yaml — pick the hooks for your stack
repos:
  # gitleaks runs on every project regardless of stack
  - repo: https://github.com/gitleaks/gitleaks
    rev: v8.18.2
    hooks:
      - id: gitleaks

  # Add language-specific hooks below — examples:
  # - repo: https://github.com/astral-sh/ruff-pre-commit (Python)
  # - repo: https://github.com/pre-commit/mirrors-prettier (JS/TS)
  # - repo: https://github.com/golangci/golangci-lint (Go)
```

```bash
# Install once per clone
pre-commit install

# Run manually on all files
pre-commit run --all-files
```

The principle: every hook that runs in CI should also be available locally. The local run is the developer's first feedback loop; the CI run is the merge gate.
