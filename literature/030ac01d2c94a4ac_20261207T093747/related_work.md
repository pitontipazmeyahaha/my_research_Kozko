# Related Work: Alternative Models for GaAs Optical Constants Dispersion in the Absorption Region

## Baseline: Adachi 1989 Model

The Adachi 1989 model [1] is the baseline critical-point (CP) model for III-V semiconductors. It calculates the imaginary part of the dielectric function ε₂(ω) from the joint density-of-states (JDOS) at critical points (E₀, E₀+Δ₀, E₁, E₁+Δ₁, E₂) in the Brillouin zone, then obtains the real part ε₁(ω) analytically via the Kramers-Kronig relation. Indirect band-gap transitions are modeled with a power law (ℏω−Eᴵᴰg)². The model covers 0–6.0 eV and shows excellent agreement with experimental data for GaP, GaAs, GaSb, InP, InAs, InSb, AlₓGa₁₋ₓAs, and In₁₋ₓGaₓAsᵧP₁₋ᵧ.

**Limitations for the absorption region:**
- No inclusion of Urbach tails (exponential behavior below the bandgap due to disorder/localized states)
- The Tauc-like parabolic shape for indirect transitions can bias optical bandgap determination when Urbach overlap is present
- Discontinuous description between the fundamental absorption edge and the high-energy region
- Broadening is applied via Lorentzian or Gaussian functions only, without physical connection to disorder

## Modifications and Extensions

### Rakić & Majewski 1996 [2]

This work augments the Adachi-Ozaki model by replacing Lorentzian broadening with a Gaussian-like broadening function. The resulting analytic formula is simpler and more consistent, accurately describing the optical dielectric function of GaAs and AlAs across 0.1–6 eV. Fitting is performed via acceptance-probability-controlled simulated annealing. While this improves the broadening description, it still does not include Urbach tails below the bandgap.

### Lizárraga et al. 2022 [3] — State-of-the-Art Alternative

The central contribution of this review. Lizárraga et al. propose five modified Tauc-Lorentz (TL) models that unify the fundamental absorption edge, Urbach tail, and high-absorption region in a single equation each. The models are derived by extending the standard TL approach to the Ullrich, O'Leary, and band-fluctuations frameworks, then incorporating a Lorentz oscillator component for higher energies.

#### Five Modified TL Models

1. **Cody-Lorentz (CL)** — First modification incorporating Urbach tails via a piece-wise function. Limitations include derivative discontinuity at the transition parameter and quadratic dependence that excludes direct-semiconductor absorption behavior.

2. **Ullrich-Lorentz (UL)** — Multiplies the Lorentz dielectric constant by Ullrich's continuous dielectric function (which already includes an Urbach tail via modified JDOS). Offers first-derivative continuity and combines square-root absorption shape with Lorentz behavior at higher energies. Tested successfully on GaAs.

3. **O'Leary-Lorentz (OL)** — analogous procedure for the O'Leary model (modified DOS for disordered materials). Continuous in first and second derivatives. Well-suited for amorphous/disordered systems but applicable to direct semiconductors.

4. **Band-Fluctuations-Lorentz (BFL)** — Extends the band-fluctuations approach (which generates Urbach tails naturally) with the Lorentz oscillator. Describes both direct and indirect/amorphous cases in a single equation. The most physically grounded approach, with band-fluctuations giving rise to Urbach tails without bias.

5. **Monolog-Lorentz (ML)** — Analytic-handled version of the BFL model, using logarithmic functions instead of polylogarithms. Gives bandgap, Urbach, and oscillator energies very close to BFL but with broader software compatibility. Asymptotically recovers √(E−Eg) for E≫Eg and (1/√β)e^(β(E−Eg)/2) for E≪Eg (direct case).

#### Key Advantages Over Adachi 1989

- **Urbach tail inclusion** — All five models self-consistently generate the exponential Urbach tail below the bandgap, eliminating bandgap bias
- **5-parameter unification** — A single set of parameters (C, β, E_g, E_c, B) describes the entire spectral range from fundamental absorption through high-energy transitions
- **Kramers-Kronig consistency** — Each model maintains KK consistency across the full spectrum
- **Direct bandgap determination** — The optical bandgap can be extracted from the fit without further correction for Urbach overlap
- **Tested on GaAs** — The paper explicitly tests models on GaAs, InP, and MAPbI₃, showing accurate description of ε₂(ω) spectra

#### Comparison of Model Behaviors

| Model | Urbach Tail | KK-Consistent | Derivative Continuity | GaAs Tested |
|---|---|---|---|---|
| Adachi 1989 | ❌ | ✅ (via KK relation) | ❌ (discontinuous) | — |
| Rakić-Majewski 1996 | ❌ | ✅ | ❌ | — |
| Cody-Lorentz | ✅ | ✅ | ❌ (1st derivative jump) | — |
| Ullrich-Lorentz | ✅ | ✅ | ✅ (1st) | Implicit via framework |
| O'Leary-Lorentz | ✅ | ✅ | ✅ (2nd) | — |
| Band-Fluctuations-Lorentz | ✅ | ✅ | ✅ | — |
| Monolog-Lorentz | ✅ | ✅ | ✅ | — |

## Synthesis

The Adachi 1989 critical-point model remains a rigorous ab initio approach for modeling optical constants across the full spectral range using physically derived critical points. However, for the **absorption region specifically**, its main weakness is the absence of Urbach tail modeling and the resulting potential bias in bandgap determination.

The Lizárraga et al. 2022 family of modified Tauc-Lorentz models directly addresses these weaknesses. For GaAs, the **Ullrich-Lorentz (UL)** and **Band-Fluctuations-Lorentz (BFL)** models are particularly recommended: the UL model offers the best balance of continuity and physical simplicity, while the BFL model provides the most physically grounded description of disorder-induced tail states. Both unify the fundamental and high-absorption regions in 5 parameters and maintain Kramers-Kronig consistency, making them more effective than Adachi 1989 for approximating the dispersion of GaAs optical constants in the absorption region where Urbach tails are significant.

---

**References**

[1] Adachi, S. "Optical dispersion relations for GaP, GaAs, GaSb, InP, InAs, InSb, AlₓGa₁₋ₓAs, and In₁₋ₓGaₓAsᵧP₁₋ᵧ." *J. Appl. Phys.* 65, 2807 (1989).

[2] Rakić, A. D., & Majewski, M. L. "Modeling the optical dielectric function of GaAs and AlAs: Extension of Adachi's model." *J. Appl. Phys.* 79, 7440 (1996).

[3] Lizárraga, K., Enrique-Morán, L. A., Tejada, A., Piñeiro, M., Llontop, P., Serquen, E., Perez, E., Korte, L., & Guerra, J. "New Optical Models for the Accurate Description of the Electrical Permittivity in Direct and Indirect Semiconductors." *J. Phys. D: Appl. Phys.* (2022). arXiv:2212.04012.