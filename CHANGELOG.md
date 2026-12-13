# Changelog

## 2026-12-12: reader notes (in progress)

- Escalation page: added reader notes to its tables and figures, merged the commentary that duplicated them into the notes, and shortened captions.

## 2026-12-12: multi-page website

- Split the single page into Overview, Directory, Escalation, Remediation and Reproducibility pages, with the standard sidebar, logo and footer. No findings changed.
- Shared setup and calculations moved to `R/setup.R`.
- `LICENSE.md` renamed to `LICENSE` (text unchanged) and shown on `license.qmd`.
- The output is no longer a single self-contained HTML file.
- Table and figure numbers now restart on each page.

## 2026-12-12: critical-review fixes

- **Reproducibility:** generator writes to `data/`; untraceable blast-radius input file removed; added `_quarto.yml`, `renv`, committed data.
- **Code:** fixed the misconfiguration type bug; analysis moved to `R/analysis.R`; added diagnostic assertions and `testthat` tests; removed `plotly`, `tidygraph`, `DT` and deprecated `igraph` calls.
- **Topology:** added `PRJ-DataPlatform`, three redundant or direct memberships, two named human administrators (`intended_admin`), unique senior titles, `misconfig_id` M1 to M6; department and All-Staff groups are now security groups.
- **Analyses:** declared vs. effective tier, escalation carriers, minimum cut, sequential blast radius, residual exposure, computed counterfactual, injected-nesting sanity check, effort vs. exposure figure, filterable edge list.
- **Prose:** result numbers are computed inline; abstract removed; unsupported claims replaced.
- **Figures:** Diagram 1 is now drawn in R; Domain-Admins at the top of Figure 1; five stale PNG exports deleted.

### Findings that changed

Values marked "topology" changed because the synthetic data changed by design, not because the old computation was wrong.

| Finding | Old | New | Reason |
|---|---|---|---|
| Misconfiguration edges shown on the page | 0 (table empty) | 6 | bug fix |
| Groups / membership edges | 32 / 261 | 33 / 274 | topology |
| Principals reaching Domain-Admins | 21 | 27 unintended, plus 2 intended | topology |
| Unintended: people / service accounts | 12 / 9 | 18 / 9 | topology |
| Shortest path example | four hops from a "Finance Analyst" | four hops from a Finance Director | false claim |
| Standard employees exposed | none (contrary to the old abstract) | 6, through `PRJ-DataPlatform` | topology |
| Most central group | `Backup-Operators` | `IT-Admins` (14 of 27 paths) | false claim, new measure |
| Paths through `Backup-Operators` | "every path" | 8 of 27 | false claim |
| Largest single fix | M1, "reduces exposure by 17" | M2, removes 11 | false claim; topology |
| Blast radius M1..M6 (M5, M6 are the service accounts) | 6, 5, 2, 4, 1, 1 | 6, 11, 1, 4, 1, 1 | topology |
| Exposed after all flagged fixes | not reported (6 computed in review) | 7 unintended, plus 2 intended | new analysis |
| Clean-topology betweenness | "concentrates on Tier 1 and 2" | replaced by computed carriers and tier mismatches | false claim |
| Remediation effort | "fewer than two days" | removed; effort ratings labelled as judgments | unsupported |
