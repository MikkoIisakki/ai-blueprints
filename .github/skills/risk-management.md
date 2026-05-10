---
name: risk-management
description: Risk identification, classification, mitigation, and tracking. Covers project, technical, domain, and operational risk categories. Used by orchestrator, architect, product-manager, and domain-expert.
---

# Risk Management

## Risk Classification

Every risk is rated on two dimensions:

**Likelihood**: How probable is the risk materialising?
| Rating | Label | Meaning |
|---|---|---|
| 1 | Rare | Unlikely under normal conditions |
| 2 | Unlikely | Could happen, not expected |
| 3 | Possible | Might happen at some point |
| 4 | Likely | Will probably happen |
| 5 | Almost certain | Expected to happen |

**Impact**: What is the effect if it materialises?
| Rating | Label | Meaning |
|---|---|---|
| 1 | Negligible | Minor inconvenience, no data loss |
| 2 | Minor | Small delay, easily recovered |
| 3 | Moderate | Significant effort to recover, some data loss possible |
| 4 | Major | Phase delayed, meaningful data/time loss |
| 5 | Critical | System unusable, downstream decisions compromised |

**Risk Score** = Likelihood × Impact

| Score | Level | Action |
|---|---|---|
| 1–4 | Low | Monitor |
| 5–9 | Medium | Mitigate |
| 10–16 | High | Mitigate urgently |
| 17–25 | Critical | Stop and address before proceeding |

---

## Risk Register Format

Each risk in `docs/risks/risk-register.md` follows this format:

```markdown
### RISK-NNN: <Title>

| Field | Value |
|---|---|
| Category | Project / Technical / Domain / Operational |
| Likelihood | 1–5 |
| Impact | 1–5 |
| Score | L × I |
| Level | Low / Medium / High / Critical |
| Status | Open / Mitigated / Accepted / Closed |
| Owner | Which agent monitors this |

**Description**: What could go wrong and why.

**Consequences**: What happens if this risk materialises.

**Mitigation**: Concrete steps taken or planned to reduce likelihood or impact.

**Contingency**: What to do if it materialises despite mitigation.

**Review trigger**: Condition that should prompt re-evaluation of this risk.
```

---

## Risk Categories

### Project Risks
Threaten delivery timeline, scope, or quality. Generic examples:
- **Scope creep** — adding features beyond the current phase
- **Over-engineering** — building infrastructure for future needs that never materialise
- **External dependency change** — an upstream API or vendor changes terms or schema
- **Learning curve** — new technology slowing delivery beyond budget

### Technical Risks
Threaten system correctness, reliability, or performance. Generic examples:
- **Data quality** — upstream returning stale, incorrect, or missing data without indication
- **Schema migration failure** — a bad migration corrupts or loses data
- **Performance degradation** — query latency grows as data accumulates
- **Missing index** — a slow query in production that wasn't caught in testing
- **Silent processing failure** — a worker crashes without alert; output goes stale unnoticed

### Domain Risks
Specific to the system's purpose. Examples for a recommendation / analytics system:
- **Model decay** — a signal that worked historically stops working
- **Look-ahead bias** — using data that wouldn't have been available at decision time
- **Regime change** — distribution shift breaks assumptions
- **Output mistaken for advice** — users treat probabilistic output as deterministic

Define domain risks per project — see your domain-expert agent.

### Operational Risks
Threaten the running system in production. Generic examples:
- **Secret exposure** — a credential committed to git or logged
- **Data loss** — single-node DB with no backup
- **Silent ingest failure** — outputs go stale but no alert fires
- **TLS / certificate expiry** — automatic renewal fails, HTTPS breaks
- **Manual infra drift** — someone changes something out-of-band that isn't in git

---

## Failure Mode and Effects Analysis (FMEA)

For critical components, the architect produces an FMEA table:

```markdown
## FMEA: <Component Name>

| Failure Mode | Effect | Likelihood | Severity | Detection | RPN | Mitigation |
|---|---|---|---|---|---|---|
| Upstream returns empty payload | No data ingested | 3 | 4 | Low (silent) | 48 | Check empty after fetch; raise NoDataError |
| DB connection pool exhausted | API returns 503 | 2 | 4 | Medium (health check) | 32 | Pool size tuning; circuit breaker on DB calls |
| Worker crashes mid-run | Partial outputs | 2 | 3 | Low (staleness alert) | 24 | Idempotent processing; freshness alert |
```

**Risk Priority Number (RPN)** = Likelihood × Severity × (6 - Detection rating)
Detection: 1 = immediate, 5 = never detected

---

## Risk Review Process

### Before starting a new phase
1. Review the risk register — re-score open risks
2. Identify new risks introduced by the upcoming phase work
3. Ensure all High/Critical risks have mitigations in place before proceeding

### Before a significant design decision
- The architect includes a risk section in every ADR
- Any new external dependency gets a risk entry

### Before adding a new domain rule / model / threshold
- The domain-expert documents failure conditions in the specification
- Validation criteria address bias and overfitting explicitly

### Ongoing
- Operational dashboards surface operational risks automatically (stale data, failed runs)
- Run-history failures auto-populate as observable events

---

## Risk Response Strategies

| Strategy | When to use | Example |
|---|---|---|
| **Avoid** | Risk is too high; change the approach | Don't use a single-node DB for critical data — use a managed DB |
| **Mitigate** | Reduce likelihood or impact | Add staleness alerts to detect silent ingest failures |
| **Transfer** | Move risk to a third party | Use a managed service so backup is the provider's responsibility |
| **Accept** | Risk is low enough; cost of mitigation exceeds benefit | Accept the unofficial-API risk — free, easy to swap |
| **Contingency** | Plan for if it happens | If primary upstream breaks, fall back to secondary; if both break, serve stale data with a clear warning |

---

## Risk Escalation

| Level | Action |
|---|---|
| Low | Log in risk register, monitor |
| Medium | Define mitigation steps, assign to relevant agent |
| High | Block current phase task until mitigation is in place; document in an ADR |
| Critical | Stop work, escalate to orchestrator, do not proceed until resolved |
