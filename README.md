# Mapping the Invisible: Active Directory Privilege Escalation Through Graph Theory Analysis

> An identity governance case study showing how graph analysis finds privilege escalation paths that direct membership reports do not show.

**Author:** Patrick Lefler
**Published:** May 21, 2026

## Overview

The project models the Active Directory of a fictitious fintech, NexaCore Financial Technologies, as a directed graph of group memberships: 175 principals (160 human, 15 service accounts), 33 groups and 274 membership edges. Six misconfigurations are flagged in the data. The analysis computes reachability to Domain-Admins, escalation carriers, a minimum cut, blast radius and a remediation backlog.

The scope is group membership only. ACLs, sessions, Group Policy and Kerberos delegation are not modeled. All data are synthetic, and the results are not estimates for any real directory.

## Key Findings

1. **27 principals reach Domain-Admins without being intended administrators** (18 people, 9 service accounts). Two named administrators reach it by design. A Finance Director gets there in four hops.
2. **`IT-Admins` is the main chokepoint.** It carries 14 of the 27 paths. Removing two group nestings (`IT-Admins` and `Security-Admins` out of `Domain-Admins`) would end every unintended path.
3. **The flagged fixes are not enough.** 20 principals depend on the six flagged edges; the largest single fix (`DevSecOps-Privileged` out of `Security-Admins`) removes the path for 11. Seven unintended principals survive all six, including six service accounts whose memberships are recorded as normal.

## Requirements

- R 4.5 (package versions pinned in `renv.lock`)
- Quarto 1.5 or later
- Python 3.9 or later, only to regenerate the data

## Reproducing the Analysis

Run from the repository root. The CSV files in `data/` are generator output and are committed, so Python is optional.

```bash
python3 scripts/generate_ad_data.py       # optional: regenerate data/ (seed 42)
Rscript -e 'renv::restore()'              # once: install pinned packages
Rscript scripts/pipeline_diagnostic.R     # check results against expected values
Rscript tests/testthat.R                  # unit tests
quarto render                             # writes the website to docs/
```

## Site Pages

| Page | Contents |
|---|---|
| Overview | Introduction, headline results, key takeaways |
| Directory | Environment, graph construction, membership edge list |
| Escalation | Paths, chokepoints, declared vs. effective tier |
| Remediation | Blast radius, backlog, methodological validity |
| Reproducibility | How to rebuild, limitations, licenses |

## Repository Structure

```
├── index.qmd, directory.qmd, escalation.qmd, remediation.qmd, reproducibility.qmd, license.qmd
├── R/                            # analysis.R (graph functions), setup.R (shared page setup), repro_env.R
├── data/                         # Generated CSVs
├── docs/                         # Rendered website
├── assets/images/                # Logo and favicon
├── images/                       # Original diagram files (not used by the site)
├── scripts/                      # Data generator, diagnostic, expected values
├── tests/                        # testthat tests
├── renv/, renv.lock, .Rprofile   # Pinned R environment
├── _quarto.yml, _brand.yml, theme.scss
├── CHANGELOG.md, INSTRUCTIONS.md, project_spec.md
└── LICENSE
```

## License

MIT License. See [LICENSE](LICENSE).

## Contact

Patrick Lefler | [LinkedIn](https://www.linkedin.com/in/patricklefler/) | [patrick-lefler.github.io](https://patrick-lefler.github.io) | [Substack](https://substack.com/@pflefler)
