# NexaCore Active Directory Identity Governance — Project Instructions

## 1. Project Overview
- **Short Description:** Graph-theoretic analysis of NexaCore's Active Directory topology to identify hidden privilege escalation paths from standard user accounts to Domain Admin.
- **Description:** This project models NexaCore's Active Directory environment as a directed graph and applies graph-theoretic analysis — shortest paths, centrality metrics, and reachability — to surface hidden privilege escalation routes. Using a synthetic but operationally realistic 175-principal topology (160 human users, 15 service accounts, 33 groups, 274 membership edges), the analysis demonstrates how six deliberate misconfigurations create multi-hop paths from unprivileged accounts to Domain Admin access. The project is intended to serve as a practical framework for identity governance reviews and AD security assessments in financial services environments.
- **Abstract:** none. The Introduction carries the motivation and headline results.
- **Target Audience:** Information security leadership, enterprise risk officers, and board-level risk committees
- **Output Format:** Quarto website (see `project_spec.md`)
- **Render Command:** `quarto render`
- **Expected Output Path:** `docs/`
- **Data Sources:**
  - `data/users.csv` — 175 principals (160 human, 15 service); generated synthetically via `scripts/generate_ad_data.py`
  - `data/groups.csv` — 33 groups across 4 declared privilege tiers
  - `data/memberships.csv` — 274 membership edges (user→group and group→group), misconfiguration-flagged
  - `data/group_nesting.csv` — group→group subset for graph construction
  - `data/ou_structure.csv` — OU hierarchy reference
- **Project Status:** In Progress

---

## 2. Directory Structure

See "Repository Structure" in `README.md`.

---

## 3. Document Sections — Required & Ordered

Page assignment is in `project_spec.md`; Session Information sits on the Reproducibility page.

Introduction; Graph Theory as a Risk Framework; The NexaCore AD Topology; Graph Construction; Privilege Escalation Path Analysis; Chokepoints and Critical Nodes; Declared Tier and Effective Tier; Blast Radius Assessment; Remediation Prioritization (including residual exposure); Membership Edge List; On Methodological Validity; Key Takeaways & Conclusion; Session Information.

The model covers group-membership edges only. Every result number in the body is computed inline.

---

## 4. YAML Header

Site settings are in `_quarto.yml`. Only `index.qmd` carries author and date. No `abstract:` field.

---

## 5. Brand & Theme Configuration

`_brand.yml` is present in root. See file for full specification.

Brand color variables (defined in Setup chunk):
```r
brand_primary   <- "#1A1A2E"
brand_secondary <- "#16213E"
brand_accent    <- "#0F3460"
brand_highlight <- "#E94560"
brand_surface   <- "#F5F5F5"
brand_text      <- "#1A1A2E"

brand_palette <- c(
  primary   = brand_primary,
  secondary = brand_secondary,
  accent    = brand_accent,
  highlight = brand_highlight
)
```

Graph-specific color mapping (tier-based node coloring):
```r
tier_colors <- c(
  "1" = brand_highlight,   # Domain-Admins — red/highlight
  "2" = brand_accent,      # Privileged infrastructure — deep blue
  "3" = brand_secondary,   # Department senior/manager groups
  "4" = brand_surface,     # Standard department groups
  "human"   = "#4A90D9",   # Human user nodes
  "service" = "#E8A838"    # Service account nodes — amber warning
)
```

---

## 6. Visualization Rules

- Default stack: `ggraph` for graphs, `ggplot2` otherwise; ask before using plotly
- `ggraph` is the primary tool for all graph visualizations; use `layout = "sugiyama"` for DAG-style privilege hierarchy, `layout = "fr"` (Fruchterman-Reingold) for the full topology view
- `scale_fill_manual` / `scale_color_manual` applied throughout using `brand_palette` and `tier_colors`
- Misconfiguration edges rendered in `brand_highlight` (#E94560) with increased stroke width
- Escalation path traces rendered as highlighted subgraphs over a muted full-graph background

---

## 7. Table Rules

- Default: `kable` + `kableExtra`; `reactable` for interactive tables
- Default kable setup:
```r
kable(
  data,
  format    = "html",
  digits    = 3,
  caption   = "Table N: [Description]",
  col.names = c("Col 1", "Col 2", "Col 3")
) |>
  kable_styling(
    bootstrap_options = c("striped", "hover", "condensed"),
    full_width        = TRUE,
    position          = "left",
    font_size         = 13
  )
```
- `reactable` used for the full membership edge list where interactive filtering adds value

---

## 8. R Libraries

Pinned in `renv.lock`: tidyverse, igraph, ggraph, ggrepel, kableExtra, knitr, reactable, sessioninfo, jsonlite, testthat.

---

## 9. Writing Standards

- Voice: Third person, direct, precise
- Grammar: Vary sentence length deliberately. Avoid flat, homogeneous AI-generated rhythm.
- Structural Rules: Lead with the non-obvious insight, not the methodology. One idea per paragraph. No bullet-point dumps masquerading as analysis. Lists for genuinely enumerable items only. Minimize em-dashes.
- Banned vocabulary: delve, leverage (verb), harness, unlock, seamlessly, robust (outside statistical context), transformative, elevate, navigate (metaphor), landscape (metaphor), ecosystem (metaphor), paradigm, game-changer, cutting-edge, state-of-the-art, empower, innovative (unless citing a specific novel technique), holistic, synergy, streamline, deep dive (noun), unpack (metaphor), "it's worth noting", "it is important to note", "in today's world", "in conclusion" (never opens a closing paragraph)
- Domain-specific terms to use consistently:
  - **Principal** — any user or service account (never "account" generically)
  - **Domain-Admins** — always hyphenated, always capitalized as a proper noun when referring to the group
  - **Privilege escalation path** — preferred over "attack path" in governance contexts
  - **Misconfiguration** — preferred over "vulnerability" for AD group nesting issues
  - **Blast radius** — acceptable technical term; use consistently in Section 3.7
  - **Tier** — the four-level group hierarchy (Tier 1 through Tier 4)
- Number formatting: Percentages: one decimal place (99.2%). Monetary values: $X,XXX. Statistical intervals: bracket notation [lower, upper].
- Figures and tables carry their own narrative weight — captions should add information, not repeat axis labels.

---

## 10. Deliverables Checklist

- [ ] Five site pages plus `license.qmd`
- [ ] `_brand.yml` — confirmed in root
- [ ] `README.md` — complete
- [ ] `quarto render` completes without warnings
- [ ] LinkedIn post (if requested)

---

## 11. README.md Structure

```
# Mapping the Invisible: Active Directory Privilege Escalation Through Graph Theory Analysis

> An identity governance case study demonstrating how graph theory surfaces hidden privilege escalation paths in enterprise Active Directory environments.

Author: Patrick Lefler
Published: May 21, 2026
Rendered: [leave blank]

## Overview
...

## Tech Stack
- Language: R
- Framework: Quarto
- Primary Libraries: tidyverse, igraph, ggraph, kableExtra, reactable
- Output: Self-contained HTML

## Repository Structure
...

## Key Findings
...

## License
MIT License.

## Contact
Patrick Lefler | https://www.linkedin.com/in/patricklefler/ | patrick-lefler.github.io | https://substack.com/@pflefler
```

---

## 12. Open Issues & Decisions Log

- [2026-12-12] — Reader notes on tables and figures are pending, to be added on request.

---

## 13. Change Log

See `CHANGELOG.md`.
