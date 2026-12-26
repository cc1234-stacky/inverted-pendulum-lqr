# Inverted Pendulum LQR Control (MATLAB / Simulink)

[![Verify](https://github.com/cc1234-stacky/inverted-pendulum-lqr/actions/workflows/ci.yml/badge.svg)](https://github.com/cc1234-stacky/inverted-pendulum-lqr/actions/workflows/ci.yml)
[![MATLAB](https://img.shields.io/badge/MATLAB-R2026b_%7C_R2012b-E16737?logo=mathworks&logoColor=white)](https://www.mathworks.com/)
[![Simulink](https://img.shields.io/badge/Simulink-4_Standalone_.slx-0076A8)](https://www.mathworks.com/products/simulink.html)
[![Figures](https://img.shields.io/badge/Plots-14_Curves_(150_dpi)-2EA44F)](./figs/)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](./LICENSE)

**English** | [中文说明](./README.md)

Complete simulation project for single and double inverted pendulums on a cart: state-space modeling, controllability/observability checks, LQR state feedback, full-order observer, loop margins, actuator saturation, Q/R weight comparison, and energy/resonance-based **swing-up** control. Every result is available both from MATLAB scripts and from ready-to-run Simulink models.

- Verified on MATLAB **R2026b** + Simulink + Control System Toolbox; an R2012b-compatible script pair lives in `legacy_r2012b/`.
- Full report (Chinese): `实验一_倒立摆LQR控制_仿真报告.docx`
- Static checks: `python3 tests/verify_repo.py` (zero dependencies, run in CI).

## Highlights

| Single Swing-Up (Energy + LQR, 6.42 s) | Double Swing-Up (Resonance + LQR, 15.27 s) |
| :---: | :---: |
| ![Single Swing-Up](./figs/fig13_swingup.png) | ![Double Swing-Up](./figs/fig14_swingup_double.png) |

| Single Q/R Weight Sweep (0.2 m Step) | Double Actuator Saturation (±10 m/s², 0.4%) |
| :---: | :---: |
| ![Single Q/R Sweep](./figs/fig5_single_sweep.png) | ![Double Saturation](./figs/fig12_double_saturation.png) |

## Quick start

```matlab
exp1_single_lqr        % single pendulum: LQR, step, disturbance, observer, Q/R, margins
exp1_double_lqr        % double pendulum: LQR, step, disturbance, saturation, Q/R
exp1_swingup           % single swing-up (energy method + LQR takeover)
exp1_swingup_double    % double swing-up (resonant excitation + LQR takeover)
build_simulink_models  % regenerate LQR_Single_Sim.slx / LQR_Double_Sim.slx
run_simulink_models    % simulate .slx and compare against lsim
build_swingup_models   % regenerate SwingUp_Single.slx / SwingUp_Double.slx
```

All `.slx` files embed numeric A/B/C/D/K/N̄ and can be opened and run directly without any workspace variables.

| Model | Content | Result |
|---|---|---|
| `LQR_Single_Sim.slx` | single pendulum stabilization + position step | deviation vs `lsim` ≤ 1.3e-7 m / 4.2e-7 rad |
| `LQR_Double_Sim.slx` | double pendulum stabilization with ±10 saturation | θ₁ deviation ≤ 0.0034° |
| `SwingUp_Single.slx` | energy swing-up, LQR when \|φ\| < 10° | swing-up at 6.42 s, settles in 0.61 s |
| `SwingUp_Double.slx` | resonant swing-up, LQR when both angles < 10° | swing-up at 15.27 s, settles in 2.12 s |

## Repository layout

```
exp1_params.m            single source of parameters, A/B/C/D, Q/R, K, N̄
exp1_single_lqr.m        single pendulum main script (observer, Q/R, margins)
exp1_double_lqr.m        double pendulum main script (with ±10 saturation case)
exp1_swingup.m           single swing-up: energy + boost + LQR (hysteresis 10°/22°)
exp1_swingup_double.m    double swing-up: resonance + rail fade-out + LQR (hysteresis 10°/25°)
loop_margins.m           phase/finite-gain margins and sensitivity peak Ms
build_simulink_models.m  builds LQR_Single_Sim.slx / LQR_Double_Sim.slx
build_swingup_models.m   builds SwingUp_Single.slx / SwingUp_Double.slx
run_simulink_models.m    runs the LQR models and writes data/simulink_check.txt
*.slx                    4 standalone Simulink models
figs/                    14 PNG figures (150 dpi)
data/                    logs (txt) and data tables (csv); *.mat is git-ignored
legacy_r2012b/           R2012b-compatible two-part scripts (no Simulink needed)
tools/make_report.py     rebuilds the report docx with python-docx
tests/verify_repo.py     static verification (files, numbers, fixes, CSV integrity)
LICENSE                  MIT
```

## Key results

### Single pendulum — Q = diag([5000 0 100 0]), R = 1

- **K = [−70.7107 −39.0053 116.6972 21.2456]**, closed-loop poles −5.2196 ± 1.0444j, −5.9657 ± 5.4814j
- 0.2 m position step: rise **0.400 s**, overshoot **0.00%**, settling **0.920 s**, max tilt **7.86°**, max force **14.142 N**
- 0.1 rad initial tilt: max force 11.670 N, max cart offset 0.0681 m, tilt −1.221e−11 rad after 5 s
- 2 N impulse (0.1 s): max tilt deviation **0.80°**, max force 2.497 N
- Full-order observer (poles −40…−43): max estimation error **5.79e−08** after t > 0.5 s
- Loop margins: phase margin **60.7°**, gain margin ≥ **−8.7 dB** (upper ∞), **Ms = 1.00**

### Double pendulum — Q = diag([1000 0 0 0 100 100]), R = 1

- **K = [31.6228 232.0947 −393.5966 33.2472 7.2749 −65.5163]**, min damping 0.5773
- 0.1 m step: rise **0.760 s**, overshoot **5.2%**, settling **2.560 s**, θ₁ max 1.481°, θ₂ max 1.047°
- Initial θ₁ = 3°, θ₂ = −3°: θ₁ peak 7.100°, θ₂ peak 3.622°, cart offset 0.1418 m
- ±10 m/s² saturation: saturated only **0.4%** of the time, settling **2.65 s**, θ₁ peak 7.933° — still stable

### Swing-up

| Item | Single (energy) | Double (resonance) |
|---|---|---|
| Parameters | kE=8, kx=4, kv=2, Fboost=2 N | Aex=8 m/s², ωex=4.5 rad/s, kx=30, kv=15 |
| Saturation | ±10 N swing / ±15 N LQR | ±10 m/s² swing / ±15 m/s² LQR |
| LQR switch | \|φ\|<10°, \|φ̇\|<2.5 rad/s | both angles <10°, both rates <3 rad/s |
| Hysteresis back to swing | \|φ\|>22° | either angle >25° |
| Swing-up time t_sw | **6.42 s** | **15.27 s** |
| Max cart travel | **0.343 m** (rail half-length 0.4 m) | **0.427 m** (slightly over 0.4 m, see note) |
| Max control effort | 7.01 N | 15.00 m/s² (LQR takeover saturates) |
| Settling after switch | 0.61 s (to ±0.5°) | 2.12 s (to ±2°) |

Note: the double-pendulum swing-up peaks at 0.427 m, slightly beyond the 0.4 m rail half-length; increasing kx (45, 60) or lowering Aex prevents swing-up within 35 s, so this parameter set is kept and the overshoot is stated explicitly in the report.

### Simulink vs analytic solution

| Model | Signals | Max deviation |
|---|---|---|
| Single stabilization | x / φ / u | 7.03e−08 m / 2.32e−07 rad / 3.21e−06 N |
| Single step | x / φ | 1.32e−07 m / 4.24e−07 rad |
| Double stabilization | θ₁ / θ₂ / u | 0.00344° / 7.4e−05° / 0.0407 |

The swing-up models were re-verified independently: single t_first = 6.416 s, max|x| = 0.3426 m, max|u| = 7.007 N; double t_first = 15.265 s, max|x| = 0.4265 m, max|u| = 15.000, settles to ±2° in 2.123 s, final angles 0.000°.

## Two pitfalls in the lab manual

1. **Column position of the A matrix (double pendulum)**: the manual places k₁₂/k₁₃, k₂₂/k₂₃ in columns 1–2 (state order [θ₁, θ₂, x, …]). For the stated state order x = [x, θ₁, θ₂, ẋ, θ̇₁, θ̇₂] they belong in columns 2–3; copying the manual matrix makes θ₂ uncontrollable and `lqr` rejects it.
2. **Observer augmented matrix**: the manual writes [A−BK, BK; 0, A−LC], omitting LC·x and B·N̄·r, which makes the estimate stay zero. The correct form is `[A, −BK; LC, A−BK−LC]` with `[BN̄; BN̄]`, giving poles eig(A−BK) ∪ eig(A−LC).

## Fixes applied in this repository

1. `exp1_single_lqr.m`: "tilt after 3 s" printed the velocity `x_a(end,2)` → now `x_a(end,3)`.
2. `exp1_single_lqr.m`: CSV fields with commas were unquoted and shifted columns → quoted string fields.
3. `exp1_single_lqr.m`: infinite upper gain margin printed glued to text → formatted via `gmStr`.
4. `exp1_double_lqr.m`: `u2(end)` was not saturated in the limited-actuator case; settling index could be empty → saturation applied first, empty-index guard added.
5. `exp1_swingup.m` / `exp1_swingup_double.m`: `t(i_sw+idx)` could overflow for extreme parameters → bounds-clamped index.
6. `build_simulink_models.m`: existing `.slx` with the same name caused shadowing errors → delete before `new_system`.
7. `build_swingup_models.m`: gains and model coefficients were hard-coded with rounding, and the double controller did not match the script (the old `SwingUp_Double.slx` never swung up) → all constants are generated from `exp1_params()` with `%.17g`; the double controller now mirrors `exp1_swingup_double.m` exactly.
8. `build_swingup_models.m` / `SwingUp_*.slx`: Simulink re-sampled the continuous controller inside RK4 sub-steps, making the chaotic double pendulum miss the switching window; the model also lacked the hysteresis state machine of the script → added a **Zero-Order Hold (0.001 s)** before the plant and a `persistent inlqr` hysteresis latch (10°/22° single, 10°/25° double) with explicit `SystemSampleTime = 0.001`. Rebuilt models now match the scripts (double: 15.27 s swing-up, 2.12 s settling).
9. `tools/make_report.py`: hard-coded machine paths → paths are derived from the script location.

Generated artifacts (`*.mat`, `slprj/`, etc.) are git-ignored; the report docx is reproducible via `tools/make_report.py`.

## Verification

```bash
python3 tests/verify_repo.py
```

Static checks only (no MATLAB needed): required files, no generated artifacts committed, log numbers consistent with README, CSV column counts, presence of all fixes above, no credentials/local paths, and valid `.slx` zip containers.

## License

MIT © 2026 c (cc1234-stacky). See [LICENSE](LICENSE).