# Based on the existing tree, methods, experimental results, and implementation of the selected model in MATLAB, propose alternative models for approximating the dispersion of the optical constants of gallium arsenide in the absorption region that may be more effective than the Adachi 1989 model.

## Meta
- run_id: 75f1410fbbd4d8f6_20261207T070038
- query_hash: 75f1410fbbd4d8f6
- date: 2026-12-07
- workers: 4
- papers: 4
- cluster_backend: multi_agent
- RW critic score: 82
- RW critic pass: true
- language: English (matches the research question in input.json)

## Clusters

### Adachi model line (baseline and predecessor)

Adachi's own dielectric-function models: the 1989 reference baseline and its 1987 predecessor, both Kramers–Kronig band-structure critical-point models with damped-harmonic-oscillator line shapes. Same author and same solution family (Adachi critical-point model); 1987 is the predecessor, 1989 is the reference to beat.

#### Model dielectric constants of GaP, GaAs, GaSb, InP, InAs, and InSb
1987 · Sadao Adachi · https://doi.org/10.1103/PhysRevB.35.7454

**TLDR.** Adachi 1987 Kramers–Kronig band-structure model, predecessor to Adachi 1989.

**Ответ на вопрос.** Predecessor of the Adachi 1989 baseline: it calculates the real and imaginary dielectric function below and above the lowest band gaps via Kramers–Kronig tied to electronic band structures, with structures at E0, E0+Δ0, E1, E1+Δ1 and E2, and satisfactory (not excellent) agreement — it sets context for the baseline rather than offering a more effective alternative.

**Цитаты.**
> A new method is described for calculation of the real and imaginary parts of the dielectric function of semiconductors at energies below and above the lowest band gaps, in which the model is based on the Kramers-Kronig transformation and strongly connected with the electronic energy-band structures of the medium.
> — establishes the Kramers–Kronig band-structure basis that the 1989 model extends

> results are in satisfactory agreement with the experimental information over the entire range of energies.
> — only satisfactory agreement, so not the more effective alternative sought

#### Optical dispersion relations for GaP, GaAs, GaSb, InP, InAs, InSb, Al x Ga1−x As, and In1−x Gax Asy P1−y
1989 · Sadao Adachi · https://doi.org/10.1063/1.343580

**TLDR.** Adachi 1989 critical-point joint-density-of-states model with Kramers–Kronig and damped-harmonic-oscillator critical points.

**Ответ на вопрос.** The reference baseline that alternatives must exceed: GaAs optical constants over 0–6.0 eV, ε2(ω) from joint density-of-states functions at critical points, ε1(ω) analytically via Kramers–Kronig, indirect transitions as a (ℏω−EIDg)² power law, and damped-harmonic-oscillator structures at E0, E0+Δ0, E1, E1+Δ1 and E2/E′0, with excellent agreement with experiment.

**Цитаты.**
> The imaginary part of the dielectric function [ε2(ω)] is derived first from the joint density-of-states functions at energies of various critical points (CPs) in the Brillouin zone; then its real part [ε1(ω)] is obtained analytically using the Kramers–Kronig relation.
> — defines the baseline Adachi 1989 method that alternative models are compared against

> Excellent agreement is achieved between our calculations and published experimental data for these semiconductors over a wide range of the photon energies.
> — states the accuracy level of the reference model

### Post-Adachi extensions (Gaussian broadening, full density of states)

Extensions claiming to outperform Adachi 1989: Kim et al. 1992 (full analytic density of states, no arbitrary cutoffs, Gaussian-like broadening) and Rakić & Majewski 1996 (Gaussian instead of Lorentzian broadening, simulated-annealing fit). Both replace Lorentzian with Gaussian-like broadening, cover the full photon-energy range for GaAs, and claim better quantitative agreement than Adachi's model.

#### Modeling the optical dielectric function of GaAs and AlAs: Extension of Adachi's model
1996 · Aleksandar D. Rakić, Marian L. Majewski · https://doi.org/10.1063/1.363586

**TLDR.** Ozaki–Adachi extension with Gaussian-like broadening and simulated-annealing fitting.

**Ответ на вопрос.** Extends the Ozaki–Adachi model by replacing Lorentzian broadening with a Gaussian-like broadening function, giving a comparatively simple analytic formula accurate for GaAs and AlAs from 0.1 to 6 eV, fitted to experimental data by acceptance-probability-controlled simulated annealing — a candidate alternative more effective than Adachi 1989.

**Цитаты.**
> Optical dielectric function model of Ozaki and Adachi [J. Appl. Phys. 78, 3380 (1995)] is augmented by introducing Gaussian-like broadening function instead of Lorentzian broadening.
> — proposes Gaussian instead of Lorentzian broadening as the key improvement

> In this way a consistent and comparatively simple analytic formula has been obtained, which accurately describes the optical dielectric function of GaAs and AlAs in a wide spectral range between 0.1 and 6 eV.
> — claims accuracy over a wide range relevant to the absorption region

> The acceptance-probability-controlled simulated annealing technique was used to fit the model to experimental data.
> — describes the nonlinear parameter fitting method

#### Modeling the optical dielectric function of semiconductors: Extension of the critical-point parabolic-band approximation
1992 · Charles C. Kim, J. W. Garland, H. Abad, P. M. Raccah · https://doi.org/10.1103/PhysRevB.45.11749

**TLDR.** Full density-of-states line-shape model with Gaussian-like broadening, no arbitrary cutoffs, Kramers–Kronig satisfied exactly.

**Ответ на вопрос.** Proposes a line-shape model for zinc-blende semiconductors that is more generally valid than the harmonic-oscillator model, the critical-point model, or Adachi's model; applies below and above the lowest band gaps; incorporates the full analytic electronic density of states with no arbitrary cutoff energies; GaAs broadening at room temperature is more nearly Gaussian than Lorentzian; reaches excellent quantitative agreement much better than earlier models, with physically significant parameters easily determined as functions of composition.

**Цитаты.**
> It is found to be more generally valid than the harmonic-oscillator model, the critical-point (CP) model, or the model of Adachi.
> — directly positions the model as superior to Adachi's

> it results in excellent quantitative agreement with experimental results for the dielectric function and for its derivatives with respect to photon energy, much better than that given by earlier models.
> — claims better accuracy than earlier models including Adachi

> does not require the use of arbitrary cutoff energies.
> — removes the arbitrary energy cutoff used in CP/Adachi models

> the line-shape broadening in GaAs at room temperature is more nearly Gaussian than Lorentzian.
> — supports Gaussian-like rather than Lorentzian broadening

## Paper assignments

| Paper | Primary cluster | Membership score | Rationale |
|---|---|---|---|
| Model dielectric constants of GaP, GaAs, GaSb, InP, InAs, and InSb | adachi-baseline | 1.0 | Adachi 1987 is the direct predecessor of the Adachi 1989 baseline; same author and same Kramers–Kronig critical-point solution family. |
| Optical dispersion relations for GaP, GaAs, GaSb, InP, InAs, InSb, Al x Ga1−x As, and In1−x Gax Asy P1−y | adachi-baseline | 1.0 | The Adachi 1989 model is the reference baseline that the research question asks to improve upon. |
| Modeling the optical dielectric function of GaAs and AlAs: Extension of Adachi's model | post-adachi-extensions | 1.0 | Extends Ozaki–Adachi with Gaussian-like broadening and simulated-annealing fitting; claims accurate GaAs/AlAs description over 0.1–6 eV. |
| Modeling the optical dielectric function of semiconductors: Extension of the critical-point parabolic-band approximation | post-adachi-extensions | 1.0 | Full density-of-states line-shape model, no arbitrary cutoffs, Gaussian-like broadening; explicitly more generally valid than the model of Adachi. |

## Related Work

[1] and [2] are Adachi's own dielectric-function models: [1] is the 1987 predecessor based on the Kramers–Kronig transformation tied to electronic band structures, revealing structures at E0, E0+Δ0, E1, E1+Δ1 and E2 with satisfactory agreement over the entire energy range, and [2] is the 1989 reference baseline that computes GaAs optical constants over 0–6.0 eV from joint density-of-states functions at critical points with ε1(ω) obtained analytically by Kramers–Kronig, indirect transitions following a (ℏω−EIDg)² power law, and damped-harmonic-oscillator structures at E0, E0+Δ0, E1, E1+Δ1 and E2/E′0, achieving excellent agreement with experiment. These Adachi models set the benchmark that alternatives must exceed.

In contrast, [3] and [4] propose extensions intended to be more effective than Adachi 1989. [3] augments the Ozaki–Adachi model by replacing Lorentzian broadening with a Gaussian-like broadening function, giving a comparatively simple analytic formula accurate for GaAs and AlAs from 0.1 to 6 eV, fitted to experimental data by acceptance-probability-controlled simulated annealing — a nonlinear подбор параметров (фитирование) in which the подбираемый параметр values are optimised against experiment while fixed and derived parameters keep their published or physics-based meaning (таблица I of Adachi 1989 supplies the reference parameter set). [4] goes further: a line-shape model for zinc-blende semiconductors built on the full analytic electronic density of states with no arbitrary cutoff energies, exactly satisfying Kramers–Kronig, with room-temperature GaAs broadening more nearly Gaussian than Lorentzian; it is explicitly more generally valid than the harmonic-oscillator, critical-point, or Adachi model and reaches excellent quantitative agreement much better than earlier models, with physically significant parameters easily determined as functions of composition.

Thus the shared mechanism of the post-Adachi group is Gaussian-like rather than Lorentzian broadening across the full photon-energy range, without the arbitrary energy cutoffs of the critical-point approximation. The residual point is that the selected papers address the analytical model and its fit to experiment; none reports a MATLAB implementation or the fixed/derived/fittable parameter split used in the existing tree.

## Similarity evidence

High-confidence similar edges (similar_votes >= 1, mean_confidence >= 0.5), undirected:
- Adachi 1989 ↔ Adachi 1987: similar_votes 2, dissimilar_votes 0, mean_confidence 0.95 (same author/solution family; 1987 is the direct predecessor of 1989).
- Adachi 1989 ↔ Rakić & Majewski 1996: similar_votes 2, dissimilar_votes 0, mean_confidence 0.825 (Rakić & Majewski 1996 explicitly extends the Ozaki–Adachi model family).
- Rakić & Majewski 1996 ↔ Kim et al. 1992: similar_votes 2, dissimilar_votes 0, mean_confidence 0.8 (both replace Lorentzian with Gaussian-like broadening, cover the full photon-energy range for GaAs, and claim better quantitative agreement than earlier models).

Dissimilar edges (kept apart in the two-cluster refinement): Adachi 1989 ↔ Kim et al. 1992; Rakić & Majewski 1996 ↔ Adachi 1987; Kim et al. 1992 ↔ Adachi 1987. Although the Adachi 1989 ↔ Rakić & Majewski 1996 edge connects the groups, the orchestrator refined the connected-component hint into two semantic clusters aligned with the question (Adachi baseline vs. post-Adachi extensions claiming superiority).

## RW critique

Score: 82 / 100. Pass: true. answers_question: true.
Summary: The Related Work names [3] Rakić–Majewski 1996 and [4] Kim et al. 1992 as alternatives more effective than Adachi 1989, contrasting Gaussian-like broadening / full density of states against the Adachi critical-point baseline [1, 2], and honestly notes the selected papers do not cover MATLAB implementation. It answers the question with continuous [n]-cited prose and no per-cluster headings.
Note: critic criteria were applied strictly within this session (spawn_agents/subagent could not be used due to cwd path-encoding and backend-id limitations). No blocking gaps; no revision round required.
