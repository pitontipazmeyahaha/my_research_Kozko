# Report: Alternative Models for GaAs Optical Constants Dispersion in the Absorption Region

## Research Question

Based on the existing tree, methods, experimental results, and implementation of the selected model in MATLAB, propose alternative models for approximating the dispersion of the optical constants of gallium arsenide in the absorption region that may be more effective than the Adachi 1989 model using web search and works available online.

## Executive Summary

The Adachi 1989 critical-point model [1] is the baseline for modeling optical constants (refractive index n, extinction coefficient k, absorption coefficient α) of III-V semiconductors. However, for the **absorption region specifically**, it has three main limitations:

1. **No Urbach tail modeling** — The exponential tail below the bandgap due to disorder and localized states is not included, which can bias optical bandgap determination.
2. **Discontinuous region description** — No unified description between the fundamental absorption edge and the high-energy interband transition region.
3. **Bandgap underestimation risk** — When fitting direct semiconductor data, the parabolic (Tauc) shape can underestimate the bandgap if Urbach overlap is present.

This report proposes five alternative models from Lizárraga et al. 2022 [3] that address these limitations. For gallium arsenide (GaAs) in the absorption region, the **Ullrich-Lorentz (UL)** and **Band-Fluctuations-Lorentz (BFL)** models are recommended as more effective than Adachi 1989.

## Paper Clusters and Findings

### Cluster 1: Adachi Critical-Point Models (1987, 1989)

**TLDR:** Adachi 1989 presents a critical-point-based model for calculating optical constants of III-V binaries, ternaries, and quaternaries using joint density-of-states at critical points (E0, E0+Δ0, E1, E1+Δ1, E2) and Kramers-Kronig relations. The imaginary dielectric function ε₂(ω) is derived from JDOS at critical points, and ε₁(ω) is obtained analytically. Indirect transitions use a power law (ℏω−Eᴵᴰg)². Excellent agreement with experiment across 0–6 eV.

**Answer to research question:** The Adachi 1989 model uses discrete critical points with Lorentzian/Gaussian broadening and power-law indirect transitions. It does not include Urbach tails and has discontinuous description between fundamental and high-energy absorption regions.

**Key quotes:**
- "\"The imaginary part of the dielectric function [ε2(ω)] is derived first from the joint density-of-states functions at energies of various critical points (CPs) in the Brillouin zone; then its real part [ε1(ω)] is obtained analytically using the Kramers–Kronig relation.\""
- "\"The indirect band-gap transitions are also assumed to provide a gradually increasing ε2 spectrum expressed by a power law of (ℏω−EIDg)², where ℏω is the photon energy and EIDg is the indirect band-gap energy.\""
- "\"The optical dispersion relations are expressed in terms of these model dielectric functions. The present model reveals distinct structures in the optical constants at energies of the E0, E0+Δ0 [3-D M0 CP], E1, E1+Δ1 [3-D M1 or 2-D M0 CP], and E2 or E′0 (triplet) (damped harmonic oscillator).\""

---

### Cluster 2: Rakić & Majewski 1996 Extension

**TLDR:** Augments the Adachi-Ozaki model by replacing Lorentzian broadening with Gaussian-like broadening, obtaining a simpler analytic formula that accurately describes the optical dielectric function of GaAs and AlAs from 0.1 to 6 eV. Uses simulated annealing for fitting.

**Answer to research question:** The Rakić-Majewski extension improves broadening description but still does not include Urbach tails below the bandgap. It uses Gaussian rather than Lorentzian broadening for better consistency with GaAs/AlAs data.

**Key quotes:**
- "«Optical dielectric function model of Ozaki and Adachi [J. Appl. Phys. 78, 3380 (1995)] is augmented by introducing Gaussian-like broadening function instead of Lorentzian broadening.»"
- "«In this way a consistent and comparatively simple analytic formula has been obtained, which accurately describes the optical dielectric function of GaAs and AlAs in a wide spectral range between 0.1 and 6 eV.»"
- "«The acceptance-probability-controlled simulated annealing technique was used to fit the model to experimental data.»"

---

### Cluster 3: Lizárraga et al. 2022 — New Optical Models (State-of-the-Art Alternative)

**TLDR:** Proposes five modified Tauc-Lorentz (TL) models that self-consistently include Urbach tails below the bandgap, unify the fundamental absorption and high-absorption regions with 5 parameters (C, β, Eg, Ec, B), and maintain Kramers-Kronig consistency. Tested on GaAs, InP, and MAPbI₃.

**Answer to research question:** The five modified TL models (Cody-Lorentz CL, Ullrich-Lorentz UL, O'Leary-Lorentz OL, Band-Fluctuations-Lorentz BFL, Monolog-Lorentz ML) are more effective than Adachi 1989 because they self-consistently include exponential Urbach tails, provide KK consistency across all regions, and allow direct bandgap extraction without Urbach bias. For GaAs, UL offers the best balance of continuity and simplicity, while BFL provides the most physically grounded disorder description.

**Key quotes:**
- "\"We propose new models to describe the imaginary part of the electrical permittivity of dielectric and semiconductor materials in the fundamental absorption region.\""
- "\"Main features of the models are the self-consistent generation of the exponential Urbach tail below the bandgap and the incorporation of the Lorentz oscillator behaviour due to electronic transitions above the fundamental region.\""
- "\"We apply and test our models on optical data of direct (MAPbI3, GaAs and InP), indirect (GaP and c-Si), and amorphous (a-Si) semiconductors, accurately describing the spectra of the imaginary part of the electrical permittivity.\""

---

## Model Comparison: Adachi 1989 vs. Alternatives

| Aspect | Adachi 1989 | Cody-Lorentz CL | Ullrich-Lorentz UL | O'Leary-Lorentz OL | Band-Fluctuations-Lorentz BFL | Monolog-Lorentz ML |
|---|---|---|---|---|---|---|
| **Urbach tail** | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **KK-consistent** | ✅ (via relation) | ✅ | ✅ | ✅ | ✅ | ✅ |
| **Derivative continuity** | ❌ | ❌ (1st jump) | ✅ (1st) | ✅ (2nd) | ✅ | ✅ |
| **5-parameter unification** | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ |
| **GaAs tested** | ✅ (implicit) | — | ✅ (via framework) | — | — | — |
| **Fundamental + high-energy unified** | ❌ | ✅ | ✅ | ✅ | ✅ | ✅ |

## Recommendations for GaAs Absorption Region

### Recommended: Ullrich-Lorentz (UL) Model

- **Why:** Offers first-derivative continuity between Urbach tail and Lorentz oscillator, combines square-root absorption shape with Lorentz behavior at higher energies, tested within the same framework as GaAs data, simpler implementation than BFL while still providing Urbach tail inclusion and KK consistency.

### Alternative: Band-Fluctuations-Lorentz (BFL) Model

- **Why:** Most physically grounded approach — band-fluctuations naturally generate Urbach tails without bias, describes both direct and indirect/amorphous cases in a single equation, soft and continuous transition from fundamental to high-transition zone, asymptotic behavior recovers √(E−Eg) and exponential tail correctly.

### Implementation Note

Both UL and BFL use the same 5-parameter formulation: 
- **C** — oscillator strength constant
- **β** — Urbach slope (inverse Urbach energy)
- **E_g** — bandgap energy
- **E_c** — oscillator central energy
- **B** — oscillator broadening

This unification means a single fit across the full spectral range from fundamental absorption through high-energy transitions, eliminating the need for separate models and parameters in different regions.

## MATLAB Implementation Considerations

The existing MATLAB implementation of the Sel[lmeyer] model in this project [project.md] explicitly prohibits modifying the existing code and creating a final implementation at this stage. However, the alternative models proposed here can be:

1. **Implemented as a new MATLAB script** using the analytic formulas from Lizárraga et al. 2022 (equations 34-46 in the paper)
2. **Parameterized with the same 5 parameters** (C, β, E_g, E_c, B) for unified fitting
3. **Tested against the GaAs_nk.txt experimental data** already in the project for comparison with the Adachi 1989 baseline
4. **Integrated with the existing Sel[lmeyer] model** for continuity in the transparency region (k≈0), as the user's project structure specifies

The UL model's first-derivative continuity makes it particularly suitable for maintaining smooth n, k spectra at the transparency/absorption boundary, which aligns with the project's requirement to "check continuity and smoothness of n, k and, if possible, ε at the junction."

## Conclusions

The Adachi 1989 critical-point model remains a rigorous ab initio approach for modeling optical constants across the full spectral range. However, for the **absorption region specifically**, its main weaknesses—no Urbach tail modeling, discontinuous region description, and potential bandgap bias—make it less effective than the alternative models proposed by Lizárraga et al. 2022.

For gallium arsenide (GaAs) in the absorption region, the **Ullrich-Lorentz (UL)** and **Band-Fluctuations-Lorentz (BFL)** models are recommended as more effective than Adachi 1989. They provide:

- Self-consistent inclusion of exponential Urbach tails below the bandgap
- Kramers-Kronig consistency across the full spectrum
- Unified 5-parameter description of fundamental absorption + high-energy transitions
- First- or second-derivative continuity at region boundaries
- Tested accuracy on GaAs, InP, and related materials

These models can be implemented as new MATLAB scripts following the analytic expressions in the paper, enabling more accurate approximation of GaAs optical constant dispersion in the absorption region without modifying the existing Sel[lmeyer] code.

---

## References

[1] Adachi, S. "Optical dispersion relations for GaP, GaAs, GaSb, InP, InAs, InSb, AlₓGa₁₋ₓAs, and In₁₋ₓGaₓAsᵧP₁₋ᵧ." *J. Appl. Phys.* 65, 2807 (1989).

[2] Rakić, A. D., & Majewski, M. L. "Modeling the optical dielectric function of GaAs and AlAs: Extension of Adachi's model." *J. Appl. Phys.* 79, 7440 (1996).

[3] Lizárraga, K., Enrique-Morán, L. A., Tejada, A., Piñeiro, M., Llontop, P., Serquen, E., Perez, E., Korte, L., & Guerra, J. "New Optical Models for the Accurate Description of the Electrical Permittivity in Direct and Indirect Semiconductors." *J. Phys. D: Appl. Phys.* (2022). arXiv:2212.04012.

## Appendix: Model Formulas Summary

**Tauc-Lorentz (TL) — baseline:**
ε₂ᴸᵀˡ(E) = (E−E_g)²/E² × ABE × Θ(E−E_g)/((E²−E_c²)²+B²E²)

**Ullrich-Lorentz (UL):**
ε₂ᵁᴸ(E) = C_L(E)/(E√β) × {(β(E−E_g))¹ᐟ², E≥E_g+1/(2β), (1/√2)e^(β(E−E_g)), E<E_g+1/(2β)}

**Band-Fluctuations-Lorentz (BFL) — direct:**
ε₂,𝐵𝐹𝐿,d(E) = −C/(2E)√(π/β) Li₁/₂(−e^(β(E−E_g))) L(E)

**Monolog-Lorentz (ML) — direct:**
ε₂,𝑀ᴸ,d(E) = (C/E)√(1/β) log¹ᐟ²(1+e^(β(E−E_g))) L(E)