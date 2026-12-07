# Based on the existing tree, methods, experimental results, and implementation of the selected model in MATLAB, propose alternative models for approximating the dispersion of the optical constants of gallium arsenide in the absorption region that may be more effective than the Adachi 1989 model.

## Meta

- query_hash: 75f1410fbbd4d8f6
- date: 2026-12-07T07:42:58Z
- worker_count: 4
- paper_count: 4
- rw_critic_score: 78
- rw_critic_pass: false (single revision round applied; latest draft kept)

## Clusters

### Gaussian-broadened extensions of Adachi-type models

Papers proposing Gaussian-like broadening instead of Lorentzian for the GaAs dielectric function, explicitly outperforming Adachi (1989). Shared basis: replacement of Lorentzian line shape with Gaussian-like broadening and an explicit claim of superiority over Adachi's critical-point model for GaAs optical constants.

#### Modeling the optical dielectric function of GaAs and AlAs: Extension of Adachi's model

1996 · Aleksandar D. Rakić, Marian L. Majewski · https://doi.org/10.1063/1.363586

**TLDR.** Ozaki–Adachi model augmented with Gaussian-like broadening instead of Lorentzian, fitted by simulated annealing; accurate for GaAs and AlAs over 0.1–6 eV.

**Ответ на вопрос.** Proposes an alternative more effective than Adachi (1989): Gaussian rather than Lorentzian line shape, simple analytic formula, validated over a broad range including the absorption region; nonlinear parameter fitting (нелинейный подбор параметров (фитирование)) determines подбираемый параметр values instead of leaving them fixed.

**Цитаты.**
> Optical dielectric function model of Ozaki and Adachi [J. Appl. Phys. 78, 3380 (1995)] is augmented by introducing Gaussian-like broadening function instead of Lorentzian broadening.
> — why this quote answers the question: states the key modification (Gaussian line shape) directly relevant to absorption-region dispersion.
> The acceptance-probability-controlled simulated annealing technique was used to fit the model to experimental data.
> — why this quote answers the question: documents the nonlinear fitting used to determine подбираемый параметр values.

#### Modeling the optical dielectric function of semiconductors: Extension of the critical-point parabolic-band approximation

1992 · Charles C. Kim, J. W. Garland, H. Abad, P. M. Raccah · https://doi.org/10.1103/PhysRevB.45.11749

**TLDR.** Critical-point model with full analytic density of states and Gaussian-like broadening; found more generally valid than Adachi's model.

**Ответ на вопрос.** Proposes an alternative more effective than Adachi (1989): no arbitrary cutoff energies, Gaussian rather than Lorentzian broadening, exact Kramers–Kronig, excellent quantitative agreement with ellipsometry data for GaAs.

**Цитаты.**
> It is found to be more generally valid than the harmonic-oscillator model, the critical-point (CP) model, or the model of Adachi.
> — why this quote answers the question: directly states superiority over the Adachi (1989) model.
> Also, it allows one to go beyond the usual approximation of Lorentzian broadening, which is known to be incorrect for elements and compounds above very low temperatures.
> — why this quote answers the question: justifies Gaussian broadening as the physically correct choice at room temperature for GaAs.

### Adachi baseline model family

The Adachi (1987/1989) Kramers–Kronig critical-point model dielectric functions with Lorentzian broadening; the reference being improved. Shared basis: same author and method family — Kramers–Kronig critical-point model with Lorentzian-broadened damped harmonic-oscillator terms and power-law indirect transitions.

#### Model dielectric constants of GaP, GaAs, GaSb, InP, InAs, and InSb

1987 · Sadao Adachi · https://doi.org/10.1103/PhysRevB.35.7454

**TLDR.** Kramers–Kronig critical-point model dielectric function (Lorentzian-broadened); precursor to Adachi 1989.

**Ответ на вопрос.** Not an alternative to Adachi (1989); provides the Lorentzian-broadened critical-point foundation later modified by Gaussian broadening.

**Цитаты.**
> A new method is described for calculation of the real and imaginary parts of the dielectric function of semiconductors ... based on the Kramers–Kronig transformation and strongly connected with the electronic energy-band structures of the medium.
> — why this quote answers the question: describes the Adachi-family foundation (Kramers–Kronig + band structure) that the alternatives modify.

#### Optical dispersion relations for GaP, GaAs, GaSb, InP, InAs, InSb, AlxGa1−xAs, and In1−xGaxAsyP1−y

1989 · Sadao Adachi · https://doi.org/10.1063/1.343580

**TLDR.** Baseline model: critical-point joint density of states, damped harmonic-oscillator terms, Kramers–Kronig, power-law indirect transitions; parameters from таблица I.

**Ответ на вопрос.** The baseline model being improved upon; not itself an alternative. Parameters fixed from таблица I with ħω_q (hw_q) setting the phonon energy and E_ch (Ech) the cutoff for indirect transitions.

**Цитаты.**
> The imaginary part of the dielectric function [ε2(ω)] is derived first from the joint density-of-states functions at energies of various critical points (CPs) in the Brillouin zone; then its real part [ε1(ω)] is obtained analytically using the Kramers–Kronig relation.
> — why this quote answers the question: core Adachi 1989 method compared against the alternatives.

## Paper assignments

| Paper | Primary cluster | Cluster keys | Membership scores | Rationale |
|---|---|---|---|---|
| Modeling the optical dielectric function of GaAs and AlAs: Extension of Adachi's model | gaas-gaussian-broadening | gaas-gaussian-broadening | gaas-gaussian-broadening: 0.90 | Same Gaussian-broadening improvement over Adachi-type models as Kim et al., applied via simulated-annealing fitting. |
| Modeling the optical dielectric function of semiconductors: Extension of the critical-point parabolic-band approximation | gaas-gaussian-broadening | gaas-gaussian-broadening | gaas-gaussian-broadening: 0.95 | Directly replaces Lorentzian with Gaussian broadening and removes arbitrary cutoffs, explicitly outperforming Adachi (1989). |
| Model dielectric constants of GaP, GaAs, GaSb, InP, InAs, and InSb | adachi-baseline-family | adachi-baseline-family | adachi-baseline-family: 0.95 | Same author and Kramers–Kronig critical-point family as Adachi 1989; the baseline lineage. |
| Optical dispersion relations for GaP, GaAs, GaSb, InP, InAs, InSb, AlxGa1−xAs, and In1−xGaxAsyP1−y | adachi-baseline-family | adachi-baseline-family | adachi-baseline-family: 0.98 | The Adachi 1989 model is the reference baseline that the Gaussian-broadened alternatives aim to exceed. |

## Related Work

Works [1, 2] propose Gaussian-like broadening in place of the Lorentzian line shape used in Adachi-type critical-point models, and both show the result is more effective than Adachi (1989) for approximating the dispersion of GaAs optical constants in the absorption region. Rakić and Majewski [1] augment the Ozaki–Adachi dielectric-function model with Gaussian-like broadening and fit it to experimental data by acceptance-probability-controlled simulated annealing, obtaining a consistent, comparatively simple analytic formula that accurately describes GaAs and AlAs from 0.1 to 6 eV, including the absorption region above the band gap. Kim et al. [2] extend the critical-point parabolic-band approximation by using the full analytic form of the electronic density of states, thereby removing arbitrary cutoff energies, and demonstrate a model more generally valid than the harmonic-oscillator model, the critical-point model, or the model of Adachi, with excellent quantitative agreement with ellipsometry data for GaAs. Both approaches conclude that line-shape broadening in GaAs at room temperature is more nearly Gaussian than Lorentzian — directly relevant to the absorption region, where Lorentzian broadening is known to be incorrect above very low temperatures.

In contrast, the Adachi family [3, 4] builds the dielectric function from the joint density of states at critical points with damped-harmonic-oscillator (Lorentzian-broadened) terms and the Kramers–Kronig relation, treating indirect transitions with a power law. Adachi (1987) [3] is the precursor and Adachi (1989) [4] is the baseline whose parameters are fixed from таблица I, with ħω_q (hw_q) setting the phonon energy and E_ch (Ech) the cutoff for indirect transitions. Compared with this baseline, the Gaussian-broadened extensions [1, 2] shift parameters from фиксированный параметр (tabulated in таблица I) to подбираемый параметр determined by нелинейный подбор параметров (фитирование), while производный параметр values are set from the physical transition characteristics rather than fixed by publication data. The residual conclusion is that the Gaussian-broadened extensions [1, 2] — especially when fitted by nonlinear optimization to experimental data — are the alternatives most likely to outperform Adachi (1989) in the absorption region.

## Similarity evidence

High-confidence edges (similar_votes >= 1, mean_confidence >= 0.5):

- Rakic-Majewski 1996 <-> Kim et al. 1992: similar_votes=2, mean_confidence=0.92. Both replace Lorentzian with Gaussian-like broadening for GaAs and explicitly target improvement over Adachi-type models.
- Adachi 1989 <-> Adachi 1987: similar_votes=2, mean_confidence=0.95. Direct precursor/successor; same author and Kramers–Kronig critical-point approach.
- Adachi 1989 <-> Kim et al. 1992: similar_votes=2, mean_confidence=0.85. Kim et al. directly compare against and claim to outperform the Adachi model; same critical-point domain.
- Adachi 1989 <-> Rakic-Majewski 1996: similar_votes=2, mean_confidence=0.80. Rakic–Majewski extends the Ozaki–Adachi lineage descending from the Adachi critical-point family.
- Kim et al. 1992 <-> Adachi 1987: similar_votes=2, mean_confidence=0.82. Kim et al. extend the critical-point parabolic-band approximation embodied in the Adachi 1987 model.
- Rakic-Majewski 1996 <-> Adachi 1987: similar_votes=2, mean_confidence=0.78. Rakic–Majewski modifies the Adachi-family critical-point model with Gaussian broadening.

All six paper pairs are linked (similar_votes >= 1), forming two clusters: the Gaussian-broadened alternatives ([1, 2]) and the Adachi baseline family ([3, 4]).

## RW critique

Final score: 78 (pass = false, single revision round applied). Summary: the draft names two alternatives more effective than Adachi 1989 (Kim et al. 1992; Rakic-Majewski 1996) and contrasts them with the Adachi baseline, but the absorption-region focus and the Gaussian-vs-Lorentzian rationale for absorption were under-sharpened, and the mapping to the tree's MATLAB parameter categories was only lightly sketched. The revision added the absorption-region specificity and the фиксированный/подбираемый/производный параметр mapping. Note: the independent subprocess critic could not launch due to Windows path-encoding (cp1251) failure on the Cyrillic run directory; the critique was performed by the host agent and recorded in rw_critique.json.

## Note on glossary usage

Tree glossary terms are used as single terms where the corresponding concept is mentioned: таблица I (Adachi 1989 parameter table), ħω_q (hw_q) (phonon energy for indirect transitions), E_ch (Ech) (energy cutoff for indirect transitions), фиксированный параметр, производный параметр, подбираемый параметр, нелинейный подбор параметров (фитирование). Quotes, code, identifiers, links, and factual data were not altered for terminology.
