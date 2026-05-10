---
name: requirements-management
description: Requirements traceability, NFR ownership, change management, and MoSCoW prioritization. Owned by the product-manager agent.
---

# Requirements Management

## Requirements Hierarchy

```
Vision
  -> Project Objective
       -> Phase Goal
            -> Epic
                 -> User Story
                      -> Acceptance Criteria  (Given / When / Then)
                           -> Test            (test case)
```

Every item traces up and down. A change at any level must be evaluated for impact on all levels below it.

---

## Functional vs Non-Functional Requirements

### Functional Requirements (FR)
What the system does. Captured as user stories with Given/When/Then AC.
Owner: **product-manager**

### Non-Functional Requirements (NFR)
How well the system does it. Must have explicit acceptance criteria just like FRs.
Owner: **architect** (defines targets) + **product-manager** (validates they are met)

| NFR (example) | Target | Acceptance criterion | Measured by |
|---|---|---|---|
| API response time | p95 < 200 ms | All list endpoints respond < 200 ms under normal load | metrics scrape |
| Data freshness | Within freshness SLO | Projection updated within SLO of upstream change | freshness query |
| Reliability | > 99% daily success | No more than 1 failed run per week | run-history table |
| Test coverage | ≥ 80% per module | CI fails below 80% | coverage tool |
| Onboarding | New dev setup < 15 min | `git clone -> make up -> working system` | manual verification |
| Migration safety | All migrations idempotent | CI migration-check workflow passes | CI |
| Secret exposure | Zero secrets in git history | `gitleaks` scan passes | CI |

NFRs must be tested just like FRs. If an NFR cannot be verified automatically, add a check to the CI pipeline.

---

## Requirement Traceability Matrix (RTM)

Maintain `docs/requirements/traceability.md`. Format:

```markdown
| ID | User Story | Phase | AC count | Design artifact | Test file(s) | Status |
|----|---|---|---|---|---|---|
| US-01 | <story summary> | 1 | 4 | <doc>.md | <test_file>.py | Done |
| US-02 | <story summary> | 1 | 3 | <doc>.md | <test_file>.py | In Progress |
| NFR-01 | API p95 < 200 ms | 1 | 1 | api-design.md | <perf_test>.py | Pending |
```

Update the RTM when:
- A story is added, changed, or completed
- A design artifact is produced
- A test file is created

The RTM is the source of truth for what has been built and what remains.

---

## MoSCoW Prioritisation

Use MoSCoW within each phase to decide what ships vs what defers when time pressure occurs:

| Priority | Meaning | Rule |
|---|---|---|
| **Must** | Required for the phase to be considered complete | Cannot defer — blocks next phase |
| **Should** | High value, expected to ship | Defer only under explicit time pressure, log the decision |
| **Could** | Nice to have, adds value | First to defer when scope is tight |
| **Won't** | Deliberately excluded from this phase | Documented so it's not re-debated |

Every story in the backlog has a MoSCoW label. When a Must is threatened, escalate to the orchestrator before deferring.

---

## Change Management

### When a requirement changes mid-phase:

1. **Document the change** — what changed, why, who requested it
2. **Impact assessment** — which design artifacts, tests, and implementations are affected?
3. **MoSCoW check** — does this change a Must? If so, what Must is being dropped to make room?
4. **Orchestrator approval** — changes affecting scope, design, or phase completion require orchestrator sign-off
5. **Update RTM** — reflect the change in the traceability matrix

### Change log format (in `docs/requirements/changes.md`):

```markdown
## YYYY-MM-DD — <short description>

**Requested by**: <role / person>
**Change**: <what changed>
**Reason**: <why>
**Impact**: <which stories, artifacts, tests affected>
**Decision**: Approved / Deferred / Rejected
**Approved by**: orchestrator
```

### What never changes without explicit approval:
- Phase scope (adding stories to a phase already in progress)
- NFR targets (relaxing coverage or latency targets)
- Domain-critical thresholds (require domain-expert sign-off)

---

## Requirements Smells

Flag these to the orchestrator immediately:

| Smell | Example | Problem |
|---|---|---|
| Ambiguous AC | "should be fast" | Not testable — quantify |
| Missing error case | Only happy path AC | Incomplete coverage |
| Implementation in story | "use library X to fetch" | Story dictates how, not what |
| Untraceable story | Story with no test file | Can't verify it was built |
| Orphan test | Test with no linked story | Unknown what requirement it validates |
| Gold plating | Engineer adds unasked features | Scope creep — remove or log as new story |
