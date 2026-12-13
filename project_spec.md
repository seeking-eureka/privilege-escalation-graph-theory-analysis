# Project specification

**Tier:** Medium (5 rendered pages; `license.qmd` does not count). Approved 2026-12-12. Adding a page needs approval.

| File | Sidebar label | Contents |
|---|---|---|
| `index.qmd` | Overview | Introduction and headline results, graph theory framing, key takeaways |
| `directory.qmd` | Directory | NexaCore topology, graph construction, membership edge list |
| `escalation.qmd` | Escalation | Reachability, hop counts, misconfigurations, paths, chokepoints, declared vs. effective tier |
| `remediation.qmd` | Remediation | Blast radius, backlog, effort vs. exposure, residual exposure, methodological validity |
| `reproducibility.qmd` | Reproducibility | Standard template, including model limitations and session information |

**Decisions**

- Reader notes under tables and figures are deferred until requested, including on the Reproducibility page.
- No `freeze`, so edits to `R/` always reach the rendered pages.
- No `params.yaml`; settings are listed on the Reproducibility page.
