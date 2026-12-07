Use the skill `literature-cluster-orchestrator` (.cursor/skills/literature-cluster-orchestrator/SKILL.md).

Run the full multi-agent protocol (partition → worker findings → cross-judgments → orchestrator clusters + Related Work) for this staged literature job.

## Research question
Based on the existing tree, methods, experimental results, and implementation of the selected model in MATLAB, propose alternative models for approximating the dispersion of the optical constants of gallium arsenide in the absorption region that may be more effective than the Adachi 1989 model using web search and works available online..

## Staged inputs (already selected by the user)
- Papers JSON: `C:\Users\Иван\Documents\tree\my_research_Kozko-2\koi-structure\literature\030ac01d2c94a4ac_20261207T093747\input.json`
- Output directory: `C:\Users\Иван\Documents\tree\my_research_Kozko-2\koi-structure\literature\030ac01d2c94a4ac_20261207T093747/`
- run_id: `030ac01d2c94a4ac_20261207T093747`
- query_hash: `030ac01d2c94a4ac` (question fingerprint only — not the directory name)

## Selected papers (4)
1. Optical dispersion relations for GaP, GaAs, GaSb, InP, InAs, InSb, Al <i>x</i> Ga1− <i>x</i> As, and In1− <i>x</i> Ga <i>x</i> As <i>y</i> P1− <i>y</i>
   1989 · Sadao Adachi
   https://doi.org/10.1063/1.343580
2. Modeling the optical dielectric function of GaAs and AlAs: Extension of Adachi’s model
   1996 · Aleksandar D. Rakić, Marian L. Majewski
   https://doi.org/10.1063/1.363586
3. Modeling the optical dielectric function of semiconductors: Extension of the critical-point parabolic-band approximation
   1992 · Charles C. Kim, J. W. Garland, H. Abad, P. M. Raccah
   https://doi.org/10.1103/PhysRevB.45.11749
4. Model dielectric constants of GaP, GaAs, GaSb, InP, InAs, and InSb
   1987 · Sadao Adachi
   https://doi.org/10.1103/PhysRevB.35.7454

## Required outputs (write under the output directory)
Follow the skill storage contract exactly:
- `input.json` is already written — read papers + abstracts from it (fetch PDF/HTML text when useful)
- `workers/wXX_findings.json`, `workers/wXX_judgments.json`
- `findings.json`, `similarity.json`
- `related_work.draft.md`, then critic→revise → `related_work.md`, `rw_critique.json`, `report.md`
- In `report.md` / cluster UI: each paper under a cluster must show **TLDR**, **answer to the question**, and **quotes** (from findings)
- `index.json` (machine-readable manifest for the UI; include both `run_id` and `query_hash`)
- Upsert this run into `../index.json` keyed by **`run_id` only** (never replace other history rows that share the same question / query_hash)

Do not invent paper titles. Every selected paper must land in a primary cluster.
Related Work must be continuous survey prose with contrast across groups
(`[1, 2, 3]` vs `[4, 5]`), never one paragraph/heading per cluster.
After the draft Related Work, run the RW Critic (does it answer the research question?)
and revise from the comments (up to 2 rounds) before finalizing `report.md`.
When finished, leave `report.md` ready for the Literature page to poll and render.
