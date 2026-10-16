# Fast gmkspl spline production handoff - 2026-06-17

Branch: `codex/fast-gmkspl-splines`

Objective: accelerate `gmkspl`, starting with neutrino splines under the standard q2 cut, while preserving reasonable pointwise and total-area agreement with normal splines.

## Morning summary

- Best 30-knot deuterium Default profile: 23.96 s after the global missing-spline queue, XML-identical to the earlier 30.97 s quiet-worker profile.
- Best 100-knot/20-GeV deuterium Default profile: 53.17 s with `--jobs 8 --fast-spline-quiet-knot-workers`, XML-identical to the earlier 1:01.39 post-area-guard profile.
- Best 100-knot/20-GeV Ar40 Default profile: 1:26.76 with `--jobs 8 --fast-spline-quiet-knot-workers`, XML-identical to the earlier 1:40.21 turbo profile.
- Optional DIS area-guard profiles are now effectively free under the global queue: deuterium took 53.07 s and Ar40 took 1:26.14, with sub-percent total-area DIS/charm shifts and pointwise DIS relative differences up to about `0.272`.
- The largest algorithmic wins are QEL exact-work reduction/caching, sparse guarded knots, analytic COH inner `t`, RES-specific refinement, and the global per-spline worker queue.

## Implemented

- `gmkspl --fast-spline-eval`
  - Skips exact integrations at or below threshold.
  - Emits per-spline timing summaries instead of a line per knot.

- `gmkspl --fast-spline-knots N`
  - Opt-in sparse mode.
  - Evaluates `N` above-threshold knots exactly, biased toward the threshold bend, keeps the threshold zero anchor and high-energy endpoint, and interpolates the regular output grid.

- `gmkspl --fast-spline-checks M --fast-spline-tol T`
  - Evaluates `M` held-out guard knots exactly.
  - Passing guards are promoted into the interpolation anchor set and the curve is reinterpolated.
  - If worst held-out relative difference exceeds `T`, rebuilds that spline exactly.

- `gmkspl --fast-spline-refine-rounds R`
  - Opt-in adaptive sparse refinement.
  - When the first guard set fails the tolerance, promotes the failing guard knots, reinterpolates, chooses a new guard set, and repeats up to `R` rounds before falling back to the full exact grid.
  - This improved the standard-q2 CCQE deuterium and Ar40 area agreement without giving up most of the speedup.

- `gmkspl --fast-spline-knot-jobs N`
  - Opt-in worker processes for exact knot integrations inside a single spline.
  - This covers the CCQE bottleneck that `--jobs` cannot split when there is only one expensive interaction.
  - The forked children evaluate one exact knot each and return only `(index, xsec, timing)` to the parent; the parent remains the only process that owns and saves the final spline object.
  - This changes stochastic-integrator stream consumption relative to serial execution. In the tested QEL cases it acts like common-random-number sampling across knots and improved pointwise smoothness, but it should stay opt-in.

- `gmkspl --fast-spline-quiet-knot-workers`
  - Opt-in log-cleanliness mode for exact-knot worker children.
  - Redirects stdout/stderr to `/dev/null` only in the forked exact-knot workers; parent summaries and worker failure messages remain visible.
  - This keeps XML unchanged and reduces worker-side log interleaving. It is not a meaningful speed win on the already-muted profiles.

- `gmkspl --fast-qel-throws N`
  - Opt-in override of `NewQELXSec/Default` `NumNucleonThrows`.
  - This is the main standard-q2 speed/accuracy knob for nuclear QE spline work.

- `gmkspl --fast-qel-low-e-throws N --fast-qel-low-e-max E`
  - Opt-in mixed QEL throw budget.
  - Uses the low-energy throw count for `probeE <= E` and the base `--fast-qel-throws` count above that.
  - This targets the near-threshold region where the worst pointwise differences showed up.

- `gmkspl --fast-qel-rel-tol T --fast-qel-max-eval N`
  - Opt-in overrides for the inner `NewQELXSec` multidimensional GSL budget.
  - Implemented for scans, but the best validated overnight speedup came from the throw budget.

- `gmkspl --fast-qel-skip-kin-check`
  - Opt-in skip for the model-level `ValidKinematics()` call inside `NewQELXSec`.
  - `ComputeFullQELPXSec()` still checks the Q2 range before calling the model.
  - On the q2=0.02 deuterium tests this was bit-for-bit identical and modestly faster.

- `gmkspl --fast-qel-spline-tol T`
  - QEL-only sparse guard tolerance override.
  - This lets dense production-style grids accept a controlled sparse QEL curve without loosening the global sparse guard for DIS, NuElectron, or other non-QEL rows.

- `gmkspl --fast-spline-area-tol T`
  - Optional sparse guard area-difference tolerance.
  - The guard check now compares both pointwise held-out values and the area correction implied by promoting held-out guards into the exact anchor set.
  - If either the pointwise guard or guard-area tolerance fails after the allowed refinement rounds, the spline falls back to the full exact grid.

- `gmkspl --fast-dis-spline-*`
  - DIS-only sparse policy overrides: exact knots, guard knots, point tolerance, area tolerance, refinement rounds, and refinement trigger tolerance.
  - These were added after a global loose tolerance probe showed unacceptable DIS area drift. The DIS area guard allows controlled DIS experiments without loosening QEL, RES, COH, NuElectron, or other rows.

- `NewQELXSec` QEL integral preparation cache
  - Hoists hit-nucleon binding and Q2-limit calculation out of the GSL angular integrand.
  - The sampled nucleon state and Q2 limits are invariant during one angular integral, so this removes repeated work without changing the spline values.
  - Post-hoist deuterium/Ar40 CCQE XMLs were bit-for-bit identical to pre-hoist outputs in the tested 25-throw modes.

- `gmkspl --jobs N`
  - Forks independent probe-target initial states into worker processes and imports their XML output.
  - For commands with exactly one probe-target initial state, `--jobs N` now builds one global queue of all missing spline tasks for that state and imports each worker XML. This removes the earlier event-generator-by-event-generator barriers.
  - This gives real parallelism for multi-process event-generator lists such as RES/Default/DIS/charm, while avoiding nested fanout when there are multiple initial states.
  - Worker children now use `_exit(0)` after writing their XML, which preserves the imported XML path and avoids extra C++ singleton cleanup in forked children.

- `NievesQELCCPXSec::vcr()` Coulomb-potential memoization
  - Exact cache for repeated target/radius calls during the inner angular integration.
  - q2=0.02 sparse2 default-budget runtime dropped from 97.10 s integral time to 50.43 s with bit-for-bit identical XML.

- `src/scripts/production/python/xsec_splines/compare_spline_xml_fastlane.py`
  - Dependency-free XML comparator.
  - Reports max pointwise relative difference and trapezoid-area relative difference.
  - Supports `--ignore-point-below` for tiny near-threshold points where relative error is not meaningful.
  - Fails on missing/extra/no-common splines or configured warning thresholds.

- `config/Messenger_fast_gmkspl.xml`
  - Optional message-threshold profile for production spline runs.
  - Keeps `XSecSplLst` NOTICE summaries but mutes high-volume `Interaction`/`Kinematics` warnings.
  - On the full-list deuterium speed-mode test, this reduced the log from 36 MB to 2 MB and preserved bit-for-bit identical XML.

## Local runtime note

Do not wrap `gmkspl` with `/usr/bin/time` or `/usr/bin/env` on macOS; SIP strips `DYLD_LIBRARY_PATH` and breaks the ROOT/Pythia6 bridge. Use the shell `time` keyword with inline variable assignments.

Runtime environment used:

```bash
GENIE=/Users/pbarham/opt/genie-dev
GXMLPATH=/Users/pbarham/opt/genie-dev/config
PATH=/Users/pbarham/opt/genie-dev/bin:$PATH
DYLD_LIBRARY_PATH=/Users/pbarham/opt/genie-dev/lib:/Users/pbarham/opt/ROOTEGPythia6/lib:/opt/homebrew/Cellar/root/6.40.00/lib/root
LD_LIBRARY_PATH=/opt/homebrew/Cellar/root/6.40.00/lib/root
```

## Benchmarks

Output tree:

```text
outputs/fast-gmkspl-20260617/
```

### Standard q2 cut: numu CCQE deuterium, q2-min 0.02

Reference:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list CCQE --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --fast-spline-eval -o outputs/fast-gmkspl-20260617/xml/ccqe_numu_deuterium_q2_0p02_exact_fast_eval_vcrcache.xml
```

Reference result:

- Wall time: 13:08.45.
- Exact evaluations: 24 of 30 knots; 6 at/below threshold skipped.
- Integral time: 786.925 s.
- XML: `outputs/fast-gmkspl-20260617/xml/ccqe_numu_deuterium_q2_0p02_exact_fast_eval_vcrcache.xml`.

Cache-only sparse2 timing check:

- Pre-cache sparse2 default-budget integral time: 97.1031 s.
- Post-cache sparse2 default-budget integral time: 50.4321 s.
- Comparator pre-cache vs post-cache: bit-for-bit identical XML.

Fast full-grid QEL-budget checks versus the 500-throw reference:

| Candidate | Wall time | Integral time | Max rel diff | Max rel energy | Area rel diff |
| --- | ---: | ---: | ---: | ---: | ---: |
| full grid, 25 throws | 38.23 s | 37.3085 s | 0.197466 | 0.15139 GeV | 0.00221775 |
| full grid, 50 throws | 1:14.63 | 73.7182 s | 0.252311 | 0.15139 GeV | 0.00223044 |
| full grid, 25 throws, skip kin check, Q2 cache | 31.01 s | 30.1568 s | 0.197466 | 0.15139 GeV | 0.00221775 |
| full grid, 25 throws, skip kin check, knot jobs 4 | 10.24 s | 32.7425 s | 0.0546515 | 0.15139 GeV | 0.00135504 |

Notes:

- The 25-vs-50 throw full-grid area difference was `1.27161e-05`.
- The largest pointwise differences are near threshold where the absolute cross section is tiny and MC throw noise is visible.
- `--fast-qel-skip-kin-check` and the Q2-limit cache were bit-for-bit identical to the same 25-throw full-grid XML.

Validated sparse/guard candidates versus the 500-throw reference:

| Candidate | Wall time | Integral time | Exact evals | Guard worst rel | Max rel diff | Area rel diff |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| sparse8 guard4, 25 throws | 24.65 s | 23.9392 s | 12/30 | 0.168571 | 0.197466 | 0.00269496 |
| sparse8 guard4, 50 throws | 47.82 s | 47.1278 s | 12/30 | 0.145483 | 0.252311 | 0.00164131 |
| sparse8 guard4, 25 throws, skip kin check | 25.15 s | 22.8084 s | 12/30 | 0.168571 | 0.197466 | 0.00269496 |
| sparse8 guard4, tol 0.1, refine2, 25 throws, skip kin check, Q2 cache | 24.55 s | 22.5519 s | 16/30 | 0.0405291 | 0.197466 | 0.00151723 |
| sparse8 guard4, tol 0.1, refine2, 25 throws, skip kin check, knot jobs 4 | 8.87 s | 21.522 s | 12/30 | 0.0952987 | 0.0546515 | 0.000858065 |
| sparse10 guard6, 25 throws, skip kin check | 30.09 s | 28.5079 s | 16/30 | 0.083047 | 0.197466 | 0.00249031 |
| sparse12 guard6, 25 throws, skip kin check | 31.97 s | 30.4714 s | 18/30 | 0.0671586 | 0.197466 | 0.00262961 |
| sparse8 guard4, 100 throws, skip kin check | 1:38.96 | 97.5393 s | 12/30 | 0.107877 | 0.0825265 | 0.00073586 |
| sparse8 guard4, 25 throws with 100 throws below 0.3 GeV, skip kin check | 1:19.93 | 77.4076 s | 12/30 | 0.113175 | 0.0825265 | 0.00362668 |

Best speed/accuracy point so far:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list CCQE --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --message-thresholds config/Messenger_fast_gmkspl.xml --fast-spline-knots 8 --fast-spline-checks 4 --fast-spline-tol 0.1 --fast-spline-refine-rounds 2 --fast-spline-knot-jobs 4 --fast-qel-throws 25 --fast-qel-skip-kin-check -o outputs/fast-gmkspl-20260617/xml/ccqe_numu_deuterium_q2_0p02_sparse8_guard4_refine2_tol0p1_throws25_skipkin_knotjobs4_v2.xml
```

This is about 88.9x faster than the local 500-throw full-grid reference on this 30-knot deuterium CCQE standard-q2 test, with `0.0858065%` area difference and worst above-floor pointwise difference `5.46515%` at `0.15139 GeV`. The guard set passed without a refinement round under the knot-worker sampling, promoted 4 guard anchors, avoided fallback, and was bit-for-bit repeatable across two local runs.

Best non-sparse exact-grid point so far:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list CCQE --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --message-thresholds config/Messenger_fast_gmkspl.xml --fast-spline-eval --fast-spline-knot-jobs 4 --fast-qel-throws 25 --fast-qel-skip-kin-check -o outputs/fast-gmkspl-20260617/xml/ccqe_numu_deuterium_q2_0p02_fullgrid_throws25_skipkin_knotjobs4.xml
```

This uses the normal 30-knot grid with no sparse interpolation. It took `10.24 s` wall (`8.474 s` spline wall) with `0.135504%` area difference and `5.46515%` worst pointwise difference versus the 500-throw reference.

Fastest passing exploratory point:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list CCQE --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --fast-spline-knots 8 --fast-spline-checks 4 --fast-spline-tol 999 --fast-qel-throws 25 --fast-qel-skip-kin-check -o outputs/fast-gmkspl-20260617/xml/ccqe_numu_deuterium_q2_0p02_sparse8_guard4_vcrcache_throws25_skipkin.xml
```

This earlier no-refine run is about 31x faster than the reference, with `0.269496%` area difference.

Best pointwise-quality mode so far:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list CCQE --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --fast-spline-knots 8 --fast-spline-checks 4 --fast-spline-tol 999 --fast-qel-throws 25 --fast-qel-low-e-throws 100 --fast-qel-low-e-max 0.3 --fast-qel-skip-kin-check -o outputs/fast-gmkspl-20260617/xml/ccqe_numu_deuterium_q2_0p02_sparse8_guard4_vcrcache_throws25_lowE100_0p3_skipkin.xml
```

This mixed-budget run has the same worst above-floor pointwise difference as the 100-throw sparse candidate (`8.25265%` at `0.15139 GeV`) while running faster than full sparse 100 throws. Its area difference is higher (`0.362668%`), so it is useful when near-threshold pointwise quality matters more than the smallest area shift.

Sparse2 warning:

- sparse2 is too crude for the standard q2 curve shape.
- Default-budget sparse2 area was low by `22.8868%` versus the full reference.

### Standard q2 cut: numu CCQE Ar40, q2-min 0.02

Reference:

```bash
bin/gmkspl -p 14 -t 1000180400 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list CCQE --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --fast-spline-eval -o outputs/fast-gmkspl-20260617/xml/ccqe_numu_ar40_q2_0p02_exact_fast_eval_vcrcache.xml
```

Reference result:

- Wall time: 13:07.91.
- Exact evaluations: 24 of 30 knots; 6 at/below threshold skipped.
- Integral time: 786.431 s.
- XML: `outputs/fast-gmkspl-20260617/xml/ccqe_numu_ar40_q2_0p02_exact_fast_eval_vcrcache.xml`.

Fast candidates versus the 500-throw reference:

| Candidate | Wall time | Integral time | Exact evals | Guard worst rel | Max rel diff | Max rel energy | Area rel diff |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| sparse8 guard4, 25 throws, skip kin check | 23.24 s | 21.8307 s | 12/30 | 0.122777 | 1.0 | 0.15139 GeV | 0.0081866 |
| sparse8 guard4, tol 0.1, refine2, 25 throws, skip kin check, Q2 cache | 25.42 s | 23.4751 s | 16/30 | 0.0648918 | 1.0 | 0.15139 GeV | 0.00180178 |
| sparse8 guard4, tol 0.1, refine2, 25 throws, skip kin check, knot jobs 4 | 12.18 s | 30.2703 s | 16/30 | 0.0420044 | 0.166509 | 0.17748 GeV | 0.00792309 |
| sparse8 guard4, tol 0.05, refine2, 25 throws, skip kin check | 41.51 s | not logged with whisper profile | not logged | not logged | 1.0 | 0.15139 GeV | 0.00363838 |
| sparse8 guard4, 25 throws with 100 throws below 0.3 GeV, skip kin check | 1:08.90 | 67.0431 s | 12/30 | 0.0779732 | 0.204982 | 0.24391 GeV | 0.0225768 |
| sparse8 guard4, tol 0.1, refine2, 25 throws with 100 throws below 0.3 GeV, skip kin check | 1:07.67 | 65.7429 s | 12/30 | 0.0779732 | 0.204982 | 0.24391 GeV | 0.0225768 |
| sparse8 guard4, 100 throws, skip kin check | 1:34.16 | 93.3928 s | 12/30 | 0.0906264 | 0.204982 | 0.24391 GeV | 0.00372939 |

Notes:

- The pure 25-throw mode is about 34x faster than the 500-throw full-grid reference and has `0.81866%` area difference, but one near-threshold exact anchor lands at zero where the 500-throw reference is small and nonzero.
- The adaptive pure 25-throw mode is the best speed/area Ar40 point so far: about 31.0x faster than the reference with `0.180178%` area difference. The max relative difference is still dominated by the noisy low-energy point at `0.15139 GeV`.
- The knot-worker pure 25-throw adaptive mode is the fastest passing Ar40 point so far: about 64.7x faster than the reference, with `0.792309%` area difference and no pathological 100% near-threshold point. It is less area-accurate than the serial adaptive mode but still under 1% area difference.
- Tightening the adaptive tolerance to `0.05` made Ar40 worse on area (`0.363838%`) at 41.51 s. Extra low-throw anchors can add MC noise; this is not automatically a quality improvement.
- The mixed low-energy throw budget improves guard error and removes the near-threshold zero, but it undershoots total area more than uniform 100 throws for Ar40.
- The adaptive mixed low-energy scan did not refine further because the first guard set already passed `tol=0.1`; it is not better than the pure adaptive 25-throw mode on total area.

### Pain target: numu CCQE deuterium, q2-min 1e-4

Command shape:

```bash
time GENIE=/Users/pbarham/opt/genie-dev GXMLPATH=/Users/pbarham/opt/genie-dev/config PATH=/Users/pbarham/opt/genie-dev/bin:$PATH DYLD_LIBRARY_PATH=/Users/pbarham/opt/genie-dev/lib:/Users/pbarham/opt/ROOTEGPythia6/lib:/opt/homebrew/Cellar/root/6.40.00/lib/root LD_LIBRARY_PATH=/opt/homebrew/Cellar/root/6.40.00/lib/root bin/gmkspl -p 14 -t 1000010020 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list CCQE --q2-min 0.0001 --disable-bare-xsec-pre-calc --no-copy --fast-spline-knots 8 --fast-spline-checks 4 --fast-spline-tol 999 -o outputs/fast-gmkspl-20260617/xml/ccqe_numu_deuterium_q2_1em4_sparse8bias_guard4_promoted.xml
```

Result:

- Wall time: 2:19.25.
- Exact/guard evaluations: 12 of 30 knots.
- Guard worst relative difference: 0.0850308 at knot 17.
- Passing guard anchors promoted: 4.
- Fallback: no.
- XML: `outputs/fast-gmkspl-20260617/xml/ccqe_numu_deuterium_q2_1em4_sparse8bias_guard4_promoted.xml`.
- Log: `outputs/fast-gmkspl-20260617/logs/ccqe_numu_deuterium_q2_1em4_sparse8bias_guard4_promoted.log`.
- Promoting the guards changed the previous sparse8 candidate by 1.26007% in total area.

Notes:

- A direct exact 30-knot deuterium q2-min reference completed in 4:28.99 wall time.
- The 8-knot/4-guard promoted sparse profile is 1.93x faster for this small local grid and should become more attractive for larger target/process/grid workloads.

Exact-vs-fast comparator:

```bash
python3 src/scripts/production/python/xsec_splines/compare_spline_xml_fastlane.py outputs/fast-gmkspl-20260617/xml/ccqe_numu_deuterium_q2_1em4_exact_long.xml outputs/fast-gmkspl-20260617/xml/ccqe_numu_deuterium_q2_1em4_sparse8bias_guard4_promoted.xml --point-rel-warn 0.2 --area-rel-warn 0.05 --ignore-point-below 1e-13 --csv outputs/fast-gmkspl-20260617/reports/ccqe_numu_deuterium_exact_vs_sparse8_guard4_promoted_q2_1em4.csv
```

Exact-vs-fast result:

- Max absolute difference: `5.0858e-13`.
- Max pointwise relative difference: `0.139603` at `0.12914 GeV`, ignoring points where both values are below `1e-13`.
- Area relative difference: `0.00239757`.
- Area exact: `1.03634871704e-10`.
- Area sparse: `1.03386400034e-10`.
- Comparator passed configured thresholds.

### Exact reference sanity: anti-numu CCQE hydrogen, q2-min 1e-4

Exact:

```bash
bin/gmkspl -p -14 -t 1000010010 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list CCQE --q2-min 0.0001 --disable-bare-xsec-pre-calc --no-copy -o outputs/fast-gmkspl-20260617/xml/ccqe_anumu_hydrogen_q2_1em4_exact.xml
```

Sparse:

```bash
bin/gmkspl -p -14 -t 1000010010 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list CCQE --q2-min 0.0001 --disable-bare-xsec-pre-calc --no-copy --fast-spline-knots 8 --fast-spline-checks 4 --fast-spline-tol 0.1 -o outputs/fast-gmkspl-20260617/xml/ccqe_anumu_hydrogen_q2_1em4_sparse8_guard4_promoted.xml
```

Comparator:

```bash
python3 src/scripts/production/python/xsec_splines/compare_spline_xml_fastlane.py outputs/fast-gmkspl-20260617/xml/ccqe_anumu_hydrogen_q2_1em4_exact.xml outputs/fast-gmkspl-20260617/xml/ccqe_anumu_hydrogen_q2_1em4_sparse8_guard4_promoted.xml --point-rel-warn 0.2 --area-rel-warn 0.05 --csv outputs/fast-gmkspl-20260617/reports/ccqe_anumu_hydrogen_exact_vs_sparse8_guard4_promoted_q2_1em4.csv
```

Result:

- Max pointwise relative difference: 0.0164241 at 0.3414 GeV.
- Area relative difference: 0.00453902.
- Area exact: `6.87930156168e-11`.
- Area sparse: `6.84807627431e-11`.
- Comparator passed configured thresholds.

### Per-spline worker smoke test: numu RES deuterium, q2-min 0.02

Command shape:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 30 -e 2 --tune G18_10a_02_11a --event-generator-list RES --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --fast-spline-knots 2 --fast-spline-checks 0 --fast-spline-tol 999 --jobs 4 -o outputs/fast-gmkspl-20260617/xml/res_numu_deuterium_q2_0p02_sparse2_jobs4.xml
```

Result:

- Serial `--jobs 1`: 8.406 s wall.
- Parallel `--jobs 4`: 3.612 s wall, 266% CPU after the logging rebuild.
- Comparator `jobs1` vs `jobs4`: 59 common splines, zero pointwise differences and zero area differences.
- This is a structural speedup for real multi-spline production; it does not help single-spline CCQE commands.

### Full-list smoke test: numu Default deuterium, q2-min 0.02

Speed-mode command shape:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list Default --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --fast-spline-knots 8 --fast-spline-checks 4 --fast-spline-tol 999 --fast-qel-throws 25 --fast-qel-skip-kin-check --jobs 6 -o outputs/fast-gmkspl-20260617/xml/default_numu_deuterium_q2_0p02_sparse8_guard4_throws25_skipkin_jobs6.xml
```

Result:

- Serial `--jobs 1`: 1:48.89 wall, 98 splines.
- Parallel `--jobs 6`: 1:19.99 wall, 98 splines.
- Comparator `jobs1` vs `jobs6`: zero pointwise differences and zero area differences.
- The realistic full-list speedup is modest (`1.36x`) because the remaining wall time is dominated by serial CCQE and coherent spline calculations; the many RES/DIS/charm splines do benefit from worker import/fanout.
- GENIE logs a high-threshold channel above `e=5` as `FATAL XSecSplLst`, but the app continues and saves the XML. This looks like existing severity wording for a skipped unavailable spline, not a run crash.

Message-profile speed-mode result:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list Default --message-thresholds Messenger_fast_gmkspl.xml --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --fast-spline-knots 8 --fast-spline-checks 4 --fast-spline-tol 999 --fast-qel-throws 25 --fast-qel-skip-kin-check --jobs 6 -o outputs/fast-gmkspl-20260617/xml/default_numu_deuterium_q2_0p02_sparse8_guard4_throws25_skipkin_jobs6_fastmsg.xml
```

- Wall time: 1:16.87.
- Log size: 2.0 MB, versus 36 MB for the same run with default thresholds.
- Comparator versus the default-threshold `jobs6` XML: 98 splines, zero pointwise differences and zero area differences.
- After the QEL Q2-limit cache, the same command took 1:13.54 with bit-for-bit identical XML versus the pre-cache fast-message run.

Combined per-spline plus per-knot speed-mode result:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list Default --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --message-thresholds config/Messenger_fast_gmkspl.xml --fast-spline-knots 8 --fast-spline-checks 4 --fast-spline-tol 0.1 --fast-spline-knot-jobs 4 --fast-qel-throws 25 --fast-qel-skip-kin-check --jobs 6 -o outputs/fast-gmkspl-20260617/xml/default_numu_deuterium_q2_0p02_sparse8_guard4_throws25_skipkin_jobs6_knotjobs4_fastmsg_final.xml
```

- Wall time: 51.32 s.
- XML: `outputs/fast-gmkspl-20260617/xml/default_numu_deuterium_q2_0p02_sparse8_guard4_throws25_skipkin_jobs6_knotjobs4_fastmsg_final.xml`.
- Log: `outputs/fast-gmkspl-20260617/logs/default_numu_deuterium_q2_0p02_sparse8_guard4_throws25_skipkin_jobs6_knotjobs4_fastmsg_final.log`.
- Comparator versus the pre-cleanup combined worker XML: bit-for-bit identical.
- Comparator versus the previous non-knot-worker full-list speed XML: 98 splines; top area drift was `9.84065%` in a small NC RES channel, with no channels above `10%`.
- The combined mode is `1.43x` faster than the previous best fast-message/Q2-cache full-list run (`1:13.54`) and `1.56x` faster than the original default-threshold `jobs6` fast run (`1:19.99`).
- The log still contains some duplicated/interleaved lines from nested fork logging, but the XML import/output path is stable.

Adaptive quality-mode result:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list Default --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --fast-spline-knots 8 --fast-spline-checks 4 --fast-spline-tol 0.1 --fast-spline-refine-rounds 2 --fast-qel-throws 25 --fast-qel-skip-kin-check --jobs 6 -o outputs/fast-gmkspl-20260617/xml/default_numu_deuterium_q2_0p02_sparse8_guard4_refine2_tol0p1_throws25_skipkin_jobs6.xml
```

- Wall time: 2:00.83.
- It hit 81 exact fallbacks and 25 non-fallback sparse splines in the log.
- Comparator versus loose speed-mode XML: 98 splines; max area difference between the two fast modes was `9.84065%` in a small NC RES channel, with no channels above `10%`.
- This is a quality/safety mode for non-QE-heavy lists, not the best throughput mode.

## Verification

- `make -j4` completed locally after the adaptive-refinement cleanup using the required GENIE runtime environment.
- `make -j4` completed locally after the QEL Q2-cache hoist using the required GENIE runtime environment.
- `make -j4` completed locally after the knot-worker and worker-`_exit` changes using the required GENIE runtime environment.
- `python3 -m py_compile src/scripts/production/python/xsec_splines/compare_spline_xml_fastlane.py` passed.
- `gmkspl --help` captured the new `--fast-spline-*`, `--fast-qel-*`, `--q2-min`, and `--jobs` options in `outputs/fast-gmkspl-20260617/logs/gmkspl_help_post_refine.log`.
- `git diff --check` passed.
- Comparator now fails on empty-overlap XML pairs.
- Post-hoist QEL cache checks passed bit-for-bit XML comparisons for deuterium full-grid 25-throw, deuterium adaptive sparse, and Ar40 adaptive sparse.
- Post-hoist full-list speed-mode check passed bit-for-bit XML comparison for 98 splines and reduced the fast-message run from 1:16.87 to 1:13.54.
- Knot-worker deuterium sparse CCQE was bit-for-bit repeatable across two local runs.
- Knot-worker Ar40 sparse CCQE was bit-for-bit repeatable across two local runs.
- RES per-spline worker output after switching child exits to `_exit(0)` was bit-for-bit identical to the pre-change worker XML.
- Final combined full-list knot-worker XML was bit-for-bit identical to the pre-`_exit` combined worker XML.

## Next

- Try per-process tolerance policies: loose sparse mode is best for throughput, while strict adaptive mode is useful for selected channels but too expensive/noisy as a blanket Default-list policy.
- Tune mixed low-energy throw budgets; the first 100-below-0.3-GeV scan improved pointwise quality but overcorrected the total area versus the pure 25-throw sparse run.
- Investigate a safer explicit correlated-sampling design for `NewQELXSec`; the knot-worker fork path appears to improve QEL pointwise smoothness by sharing the inherited random stream shape across independent knot processes, but that semantics is implicit.
- Clean up nested fork logging if this becomes production-facing; the XML path is stable, but concurrent worker logs can still interleave or duplicate notice lines.

## Overnight continuation: COH, RES, and heavier targets

Additional implemented knobs:

- `--fast-coh-analytic-t`
  - Replaces the inner Berger-Sehgal coherent-pion `t` quadrature with a closed-form exponential integral. Defaults remain unchanged.
- `--fast-coh-t-steps N`
  - Optional step-count override for the original numeric COH `t` quadrature.
- `--fast-coh-spline-tol T`
  - COH-only sparse guard tolerance. Useful because the analytic inner integral makes the exact COH knots cheap and smooth.
- `--fast-res-spline-tol T`
  - RES-only sparse fallback tolerance.
- `--fast-res-spline-checks N`
  - RES-only guard-count override.
- `--fast-res-spline-knots N`
  - RES-only exact-knot override. Tested, but not currently recommended as a main profile; it did not fix the low-energy turn-on relative-error pathology better than guard promotion.
- `--fast-res-spline-refine-rounds N --fast-res-spline-refine-tol T`
  - RES-only guard promotion policy. This lets RES refine on a strict trigger tolerance while falling back only at a looser tolerance.
- `--fast-qel-spline-refine-rounds N`
  - QEL-only sparse refinement. This avoids using global refinement, which changed DIS/charm behavior on Ar40.

Important sparse-anchor fix:

- Sparse mode previously marked knot 0 as an exact zero threshold anchor when `Ethr < e_min`. That created artificial 100% pointwise misses for channels such as low-threshold NC RES where the first output knot should be evaluated, not assumed zero.
- The fixed logic only inserts a zero threshold anchor when the grid actually contains an `E <= Ethr` knot. Otherwise the first output knot is part of the evaluated sparse/guard set.

### COH analytic inner integral

Standalone COHPION checks:

- Deuterium numeric COH baseline: 26.575 s wall.
- Deuterium analytic COH: 8.733 s wall.
  - CC max_rel `2.48e-05`, area_rel `4.80e-06`.
  - NC max_rel `3.74e-05`, area_rel `1.97e-06`.
- Ar40 numeric COH baseline: 27.757 s wall.
- Ar40 analytic COH: 8.713 s wall.
  - CC max_rel `0.001585`, area_rel `2.14e-06`.
  - NC max_rel `0.001116`, area_rel `4.73e-06`.

Full-list deuterium:

- Analytic COH clean profile: 34.543 s wall.
- Analytic COH plus `--fast-coh-spline-tol 0.5`: 30.413 s wall.
- Relative to clean analytic COH, only the two COH rows changed:
  - COH CC max_rel `0.0649`, area_rel `0.000531`.
  - COH NC max_rel `0.199`, area_rel `0.000424`.

### Recommended profile tiers

Strict-ish deuterium profile, keeps RES exact by letting RES fail back:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list Default --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --message-thresholds config/Messenger_fast_gmkspl.xml --fast-spline-knots 8 --fast-spline-checks 4 --fast-spline-tol 0.1 --fast-coh-spline-tol 0.5 --fast-spline-knot-jobs 4 --fast-qel-throws 25 --fast-qel-skip-kin-check --fast-coh-analytic-t --jobs 6 -o outputs/fast-gmkspl-20260617/xml/default_numu_deuterium_q2_0p02_sparse8_guard4_cohtol0p5_throws25_skipkin_jobs6_knotjobs4_fastmsg_analytic_coh.xml
```

- Wall time: 30.413 s.
- QEL vs 500-throw CCQE reference: max_rel `0.0547`, area_rel `0.000858`.
- Good morning-default if pointwise RES fidelity matters.

Aggressive deuterium RES policy:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list Default --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --message-thresholds config/Messenger_fast_gmkspl.xml --fast-spline-knots 8 --fast-spline-checks 4 --fast-res-spline-checks 6 --fast-spline-tol 0.1 --fast-coh-spline-tol 0.5 --fast-res-spline-tol 1.1 --fast-spline-knot-jobs 4 --fast-qel-throws 25 --fast-qel-skip-kin-check --fast-coh-analytic-t --jobs 6 -o outputs/fast-gmkspl-20260617/xml/default_numu_deuterium_q2_0p02_sparse8_anchorfix_guard4_resguard6_cohtol0p5_restol1p1_throws25_skipkin_jobs6_knotjobs4_fastmsg_analytic_coh.xml
```

- Wall time: 22.829 s.
- Relative to the strict-ish profile, top RES area_rel `0.0165`; max_rel is still near 1 at low-energy NC/CC turn-on points.
- Useful when total area matters more than low-value turn-on pointwise relative error.

Balanced deuterium RES-refine policy, superseded by refine3 below:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list Default --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --message-thresholds config/Messenger_fast_gmkspl.xml --fast-spline-knots 8 --fast-spline-checks 4 --fast-res-spline-checks 6 --fast-spline-tol 0.1 --fast-coh-spline-tol 0.5 --fast-res-spline-tol 1.1 --fast-res-spline-refine-rounds 2 --fast-res-spline-refine-tol 0.1 --fast-spline-knot-jobs 4 --fast-qel-throws 25 --fast-qel-skip-kin-check --fast-coh-analytic-t --jobs 6 -o outputs/fast-gmkspl-20260617/xml/default_numu_deuterium_q2_0p02_sparse8_anchorfix_guard4_resguard6_resrefine2_refinetol0p1_cohtol0p5_restol1p1_throws25_skipkin_jobs6_knotjobs4_fastmsg_analytic_coh.xml
```

- Wall time: 30.091 s.
- Relative to the strict-ish profile, top RES area_rel `0.00296`.
- Relative pointwise errors can still be high on tiny low-energy NC RES turn-on values, so strict-ish is cleaner when pointwise tolerance is interpreted literally.
- With `--ignore-point-below 1e-13` in the comparator, the worst remaining deuterium pointwise relative difference is `0.323` in an NC RES row whose total-area difference is only `0.000143`.

Recommended deuterium RES-refine3 policy:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list Default --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --message-thresholds config/Messenger_fast_gmkspl.xml --fast-spline-knots 8 --fast-spline-checks 4 --fast-res-spline-checks 6 --fast-spline-tol 0.1 --fast-coh-spline-tol 0.5 --fast-res-spline-tol 1.1 --fast-res-spline-refine-rounds 3 --fast-res-spline-refine-tol 0.1 --fast-spline-knot-jobs 4 --fast-qel-throws 25 --fast-qel-skip-kin-check --fast-coh-analytic-t --jobs 6 -o outputs/fast-gmkspl-20260617/xml/default_numu_deuterium_q2_0p02_sparse8_anchorfix_guard4_resguard6_resrefine3_refinetol0p1_cohtol0p5_restol1p1_throws25_skipkin_jobs6_knotjobs4_fastmsg_analytic_coh.xml
```

- Wall time: 30.231 s.
- Relative to the strict-ish profile, all RES rows are identical. The only reported difference is `NuElectronPXSec` at the first knot: max_abs `3.88e-17`, area_rel `9.32e-07`.
- This is now the best deuterium morning-default profile: it keeps the strict profile's RES fidelity with essentially the same wall time.

Production-like deuterium 100-knot/20-GeV scaling probe:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 100 -e 20 --tune G18_10a_02_11a --event-generator-list Default --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --message-thresholds config/Messenger_fast_gmkspl.xml --fast-spline-knots 12 --fast-spline-checks 6 --fast-res-spline-checks 8 --fast-spline-tol 0.1 --fast-qel-spline-tol 0.2 --fast-coh-spline-tol 0.8 --fast-res-spline-tol 1.1 --fast-res-spline-refine-rounds 3 --fast-res-spline-refine-tol 0.1 --fast-spline-knot-jobs 4 --fast-spline-quiet-knot-workers --fast-qel-throws 25 --fast-qel-skip-kin-check --fast-coh-analytic-t --jobs 8 -o outputs/fast-gmkspl-20260617/xml/default_numu_deuterium_q2_0p02_n100_e20_sparse12_guard6_resguard8_resrefine3_qeltol0p2_cohtol0p8_restol1p1_throws25_skipkin_jobs8_globalqueue_knotjobs4_quiet_fastmsg_analytic_coh.xml
```

- Wall time: 53.17 s; this is the best validated 100-knot/20-GeV deuterium full-list profile so far.
- QEL uses the new QEL-only tolerance: `18/100` exact+guard knots, 7.220 s wall, worst held-out guard relative difference `0.118239`, no fallback.
- NC COH uses the looser COH tolerance: `18/100` exact+guard knots, about 3.0 s wall, worst held-out guard relative difference `0.714683`, no fallback.
- Relative to the conservative 100-knot profile with exact-QEL and exact-NC-COH fallback, the leading differences are NC COH max_rel `0.508512` at `E = 0.20236 GeV`, area_rel `0.00134853`; and QEL max_rel `0.115124` at `E = 0.214 GeV`, area_rel `0.00118184`.
- A safer 100-knot profile with `--fast-coh-spline-tol 0.5` keeps NC COH exact and took 1:14.40. It differs from the conservative exact-QEL fallback profile only in the QEL row.
- The clean QEL-specific XML is identical to the temporary global `--fast-spline-tol 0.2` workaround, while keeping the global sparse tolerance at `0.1` for non-QEL rows.
- The conservative exact-QEL fallback variant, without `--fast-qel-spline-tol 0.2`, took 1:36.56. QEL failed the 0.1 guard at `0.118239`, fell back to 94/100 exact knots, and took 28.656 s wall.
- `--fast-qel-spline-refine-rounds 2` is an intermediate option: it took 1:20.64, evaluated QEL 30/100 knots, and reduced the QEL area drift versus exact fallback to `0.000775`.
- Accepted sparse rows included CC COH (`18/100` exact+guard knots, about 3.4 s wall, worst_rel `0.499466` under the COH 0.5 tolerance) and IMD (`18/100`, about 0.1 s wall).
- DIS rows and NuElectron still fell back exact under the turbo policy; RES rows evaluate about 44/100 knots under the loose/refine policy, though some RES summary lines are corrupted by forked stdout.
- A `--jobs 8` repeat took 1:01.46 and was bit-for-bit identical to `--jobs 6`; the difference is noise-level, so `--jobs 6` remains the calmer default on this Mac.
- After switching the single-initial-state per-spline workers to a global missing-spline queue, the same profile took 55.20 s with `--jobs 6` and 53.17 s with `--jobs 8`. Both XMLs were bit-for-bit identical to the pre-global-queue post-area-guard XML; `--jobs 10` was slower at 55.05 s. The current deuterium dense-grid default on this Mac is therefore the same physics profile with `--jobs 8 --fast-spline-quiet-knot-workers`.
- A mixed QEL budget with `--fast-qel-throws 12 --fast-qel-low-e-throws 25 --fast-qel-low-e-max 0.3` took 1:01.14, essentially tied with the 25-throw turbo wall time. It keeps QEL sparse at `18/100` exact+guard knots, 6.616 s wall, no fallback, and improves QEL pointwise agreement versus the plain 12-throw shortcut:
  - Versus the 25-throw turbo profile: QEL max_rel `0.0170702` at `E = 7.80706 GeV`, area_rel `0.00988751`.
  - Versus the conservative exact-QEL/exact-NC-COH fallback profile: QEL max_rel `0.103948` at `E = 0.16228 GeV`, area_rel `0.00948441`.
  - This is the better optional 12-throw QEL profile. It does not materially reduce the full-list wall time because QEL is no longer the dominant 100-knot bottleneck.
- A global `--fast-spline-tol 0.5` probe was rejected: it only improved wall time to 58.39 s but introduced large DIS/NuElectron area drifts, including DIS rows around `0.10` area_rel and NuElectron area_rel `0.0895`.
- A DIS-only `--fast-spline-refine-rounds 3` probe was also rejected: most DIS rows still fell back exact, and the accepted rows included one CC DIS row with area_rel `0.0547`.
- New DIS area-guard support was added after those rejected probes.
  - Optional compromise full-list profile:

```bash
bin/gmkspl -p 14 -t 1000010020 -n 100 -e 20 --tune G18_10a_02_11a --event-generator-list Default --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --message-thresholds config/Messenger_fast_gmkspl.xml --fast-spline-knots 12 --fast-spline-checks 6 --fast-res-spline-checks 8 --fast-dis-spline-checks 16 --fast-spline-tol 0.1 --fast-qel-spline-tol 0.2 --fast-coh-spline-tol 0.8 --fast-res-spline-tol 1.1 --fast-dis-spline-tol 0.25 --fast-dis-spline-area-tol 0.01 --fast-res-spline-refine-rounds 3 --fast-res-spline-refine-tol 0.1 --fast-dis-spline-refine-rounds 5 --fast-dis-spline-refine-tol 0.08 --fast-spline-knot-jobs 4 --fast-qel-throws 25 --fast-qel-skip-kin-check --fast-coh-analytic-t --jobs 6 -o outputs/fast-gmkspl-20260617/xml/default_numu_deuterium_q2_0p02_n100_e20_sparse12_guard6_resguard8_disguard16_disrefine5_disarea0p01_qeltol0p2_cohtol0p8_restol1p1_distol0p25_throws25_skipkin_jobs6_knotjobs4_fastmsg_analytic_coh.xml
```

  - Wall time: 1:01.78, so it does not improve the best validated 100-knot wall time.
  - Relative to the conservative exact-QEL/exact-NC-COH fallback profile, the changed DIS rows have max area_rel `0.001756` and max_rel `0.271699`; charm DIS rows were effectively exact in this profile.
  - With the global missing-spline queue and `--jobs 8 --fast-spline-quiet-knot-workers`, the same DIS area-guard profile took 53.07 s, effectively tied with the 53.17 s exact-DIS global-queue turbo profile. The changed DIS rows again had max area_rel `0.001756` and max_rel `0.271699` relative to the exact-DIS global-queue turbo profile.
  - This is an optional DIS compromise, not the default recommendation, because pointwise DIS relative differences are higher than the cleaner exact-DIS turbo profile even though total areas are excellent.
- A strict 100-knot comparison profile without the loose RES/refine policy was terminated after more than 10 minutes without producing XML. It was still consuming CPU in RES exact fallback; one clean RES row had already evaluated 94/100 knots and taken 10.789 s wall. Treat this as a capped negative result showing why strict dense fallback is not production-friendly at 100 knots.

Ar40 balanced heavy-target profile, superseded by refine3 below:

```bash
bin/gmkspl -p 14 -t 1000180400 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list Default --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --message-thresholds config/Messenger_fast_gmkspl.xml --fast-spline-knots 8 --fast-spline-checks 4 --fast-res-spline-checks 6 --fast-spline-tol 0.1 --fast-qel-spline-refine-rounds 2 --fast-coh-spline-tol 0.5 --fast-res-spline-tol 1.1 --fast-res-spline-refine-rounds 2 --fast-res-spline-refine-tol 0.1 --fast-spline-knot-jobs 4 --fast-qel-throws 25 --fast-qel-skip-kin-check --fast-coh-analytic-t --jobs 6 -o outputs/fast-gmkspl-20260617/xml/default_numu_ar40_q2_0p02_sparse8_anchorfix_guard4_resguard6_resrefine2_refinetol0p1_qelrefine2_cohtol0p5_restol1p1_throws25_skipkin_jobs6_knotjobs4_fastmsg_analytic_coh.xml
```

- Wall time: 41.638 s.
- QEL vs 500-throw Ar40 CCQE reference: max_rel `0.1665`, area_rel `0.007923`.
- Relative to the Ar40 strict-ish profile, top RES area_rel `0.00296`; QEL area changes by `0.00127` relative to the strict-ish no-QEL-refine Ar40 profile.
- The earlier Ar40 strict-ish profile was 45.680 s; the earlier Ar40 RES-only aggressive profile was 37.753 s with top RES area_rel `0.0147`.
- With `--ignore-point-below 1e-12`, the worst remaining Ar40 RES pointwise relative difference is `0.493`, again in a low-energy NC turn-on row with area_rel `0.000239`.

Recommended Ar40 RES-refine3 plus QEL-refine2 heavy-target profile:

```bash
bin/gmkspl -p 14 -t 1000180400 -n 30 -e 5 --tune G18_10a_02_11a --event-generator-list Default --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --message-thresholds config/Messenger_fast_gmkspl.xml --fast-spline-knots 8 --fast-spline-checks 4 --fast-res-spline-checks 6 --fast-spline-tol 0.1 --fast-qel-spline-refine-rounds 2 --fast-coh-spline-tol 0.5 --fast-res-spline-tol 1.1 --fast-res-spline-refine-rounds 3 --fast-res-spline-refine-tol 0.1 --fast-spline-knot-jobs 4 --fast-qel-throws 25 --fast-qel-skip-kin-check --fast-coh-analytic-t --jobs 6 -o outputs/fast-gmkspl-20260617/xml/default_numu_ar40_q2_0p02_sparse8_anchorfix_guard4_resguard6_resrefine3_refinetol0p1_qelrefine2_cohtol0p5_restol1p1_throws25_skipkin_jobs6_knotjobs4_fastmsg_analytic_coh.xml
```

- Wall time: 41.881 s.
- Relative to the Ar40 strict-ish profile, all RES rows are identical.
- QEL vs 500-throw Ar40 CCQE reference remains max_rel `0.1665`, area_rel `0.007923`.
- Relative to the Ar40 strict-ish profile, the leading physical difference is QEL area_rel `0.00127`; `NuElectronPXSec` has a first-knot max_abs of `6.99e-16` and area_rel `9.32e-07`.
- This is the best current heavy-target recommendation when QEL-only refinement is acceptable.

Ar40 100-knot/20-GeV heavy-target scaling probe:

```bash
bin/gmkspl -p 14 -t 1000180400 -n 100 -e 20 --tune G18_10a_02_11a --event-generator-list Default --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --message-thresholds config/Messenger_fast_gmkspl.xml --fast-spline-knots 12 --fast-spline-checks 6 --fast-res-spline-checks 8 --fast-spline-tol 0.1 --fast-qel-spline-tol 0.2 --fast-coh-spline-tol 1.0 --fast-res-spline-tol 1.1 --fast-res-spline-refine-rounds 3 --fast-res-spline-refine-tol 0.1 --fast-qel-spline-refine-rounds 2 --fast-spline-knot-jobs 4 --fast-spline-quiet-knot-workers --fast-qel-throws 25 --fast-qel-skip-kin-check --fast-coh-analytic-t --jobs 8 -o outputs/fast-gmkspl-20260617/xml/default_numu_ar40_q2_0p02_n100_e20_sparse12_guard6_resguard8_resrefine3_qelrefine2_qeltol0p2_cohtol1p0_restol1p1_throws25_skipkin_jobs8_globalqueue_knotjobs4_quiet_fastmsg_analytic_coh.xml
```

- Wall time: 1:26.76; `gmkspl` reported 84.898 s for the initial-state spline build.
- With the global missing-spline queue and `--jobs 8 --fast-spline-quiet-knot-workers`, the same Ar40 100-knot turbo profile took 1:26.76 and produced XML identical to the pre-global-queue profile. A `--jobs 4` global-queue repeat was slightly slower at 1:27.67.
- QEL accepted sparse with refinement: `30/100` exact+guard knots, 12.279 s wall, worst guard relative difference `0.1232`, no fallback.
- COH accepted sparse with `--fast-coh-spline-tol 1.0`: CC COH `18/100`, 3.488 s wall; NC COH `18/100`, 3.036 s wall.
- Relative to the Ar40 100-knot profile with exact-COH fallback, CC COH has max_rel `0.628024`, area_rel `0.00362036`; NC COH has max_rel `0.79831`, area_rel `0.00446829`.
- The safer Ar40 100-knot profile with `--fast-coh-spline-tol 0.8` kept COH exact and took 2:03.24. Use COH tol 1.0 only when sub-percent COH area drift with large near-threshold pointwise relative errors is acceptable.
- Optional DIS area-guard variant:

```bash
bin/gmkspl -p 14 -t 1000180400 -n 100 -e 20 --tune G18_10a_02_11a --event-generator-list Default --q2-min 0.02 --disable-bare-xsec-pre-calc --no-copy --message-thresholds config/Messenger_fast_gmkspl.xml --fast-spline-knots 12 --fast-spline-checks 6 --fast-res-spline-checks 8 --fast-dis-spline-checks 16 --fast-spline-tol 0.1 --fast-qel-spline-tol 0.2 --fast-coh-spline-tol 1.0 --fast-res-spline-tol 1.1 --fast-dis-spline-tol 0.25 --fast-dis-spline-area-tol 0.01 --fast-res-spline-refine-rounds 3 --fast-res-spline-refine-tol 0.1 --fast-qel-spline-refine-rounds 2 --fast-dis-spline-refine-rounds 5 --fast-dis-spline-refine-tol 0.08 --fast-spline-knot-jobs 4 --fast-qel-throws 25 --fast-qel-skip-kin-check --fast-coh-analytic-t --jobs 6 -o outputs/fast-gmkspl-20260617/xml/default_numu_ar40_q2_0p02_n100_e20_sparse12_guard6_resguard8_disguard16_disrefine5_disarea0p01_qelrefine2_qeltol0p2_cohtol1p0_restol1p1_distol0p25_throws25_skipkin_jobs6_knotjobs4_fastmsg_analytic_coh.xml
```

  - Wall time: 1:39.10, about one second faster than the previous Ar40 100-knot turbo profile.
  - Relative to the previous Ar40 100-knot turbo profile, changed DIS rows have max area_rel `0.002745` and max_rel `0.271699`; one charm DIS row changes by area_rel `0.000256` and max_rel `0.0805`.
  - With the global missing-spline queue and `--jobs 8 --fast-spline-quiet-knot-workers`, the same DIS area-guard profile took 1:26.14, effectively tied with the 1:26.76 exact-DIS global-queue turbo profile. The DIS/charm deltas relative to the exact-DIS global-queue turbo profile remained max area_rel `0.002745`, max_rel `0.271699`, and one charm DIS row at area_rel `0.000256`, max_rel `0.0805`.
  - Treat this as an optional DIS compromise, not a replacement for the default Ar40 recommendation.

Fast deuterium turbo profile:

- `--fast-qel-throws 12` plus aggressive RES gave 18.306 s wall.
- QEL vs 500-throw deuterium CCQE reference: max_rel `0.179`, area_rel `0.0125`.
- On the 100-knot deuterium full-list profile, prefer the mixed low-energy variant (`--fast-qel-throws 12 --fast-qel-low-e-throws 25 --fast-qel-low-e-max 0.3`) over the plain QEL12 shortcut. It kept the full-list wall time at 1:01.14 but improved QEL max_rel versus the exact-QEL fallback profile from `0.171083` to `0.103948`.
- Do not use that same plain QEL12 shortcut for Ar40: the tested Ar40 QEL12 full-list profile had QEL max_rel `0.729` versus the 500-throw CCQE reference.

### Updated verification

- `make -j4` passed after the COH analytic, RES refinement, sparse-anchor, QEL-specific sparse tolerance, and option-plumbing changes.
- `make -j4` passed again after adding DIS-specific sparse policy and guard-area tolerance support.
- `make -j4` passed again after adding `--fast-spline-quiet-knot-workers`.
- `make -j4` passed again after moving single-initial-state `--jobs` execution to a global missing-spline queue.
- `python3 -m py_compile src/scripts/production/python/xsec_splines/compare_spline_xml_fastlane.py` passed after adding `--key-contains` and `--sort-by`.
- `gmkspl --help` shows `--fast-spline-area-tol`, all `--fast-dis-spline-*` options, and `--fast-spline-quiet-knot-workers`.
- A deuterium CCQE clone-cache regression after preserving cached Q2 limits in `FullQELdXSec::Clone()` was bit-for-bit identical to the previous sparse QEL output.
- Comparator checks above were run against the saved XMLs in `outputs/fast-gmkspl-20260617/xml`.
- Comparator floor scans were saved as `outputs/fast-gmkspl-20260617/reports/deuterium_strict_vs_resrefine2_floor1e13.csv`, `outputs/fast-gmkspl-20260617/reports/deuterium_strict_vs_resrefine3_floor1e13.csv`, `outputs/fast-gmkspl-20260617/reports/ar40_strict_vs_resqelrefine2_floor1e12.csv`, and `outputs/fast-gmkspl-20260617/reports/ar40_strict_vs_resqelrefine3_floor1e12.csv`.
- 100-knot dense-grid QEL/COH reports were saved as `outputs/fast-gmkspl-20260617/reports/deuterium_n100_exactqel_vs_qelrefine2.csv`, `outputs/fast-gmkspl-20260617/reports/deuterium_n100_exactqel_vs_qeltol0p2.csv`, `outputs/fast-gmkspl-20260617/reports/deuterium_n100_globaltol0p2_vs_qeltol0p2.csv`, `outputs/fast-gmkspl-20260617/reports/deuterium_n100_exactfallback_vs_qeltol0p2_cohtol0p8.csv`, and `outputs/fast-gmkspl-20260617/reports/deuterium_n100_exactfallback_vs_tol0p5_qeltol0p2_cohtol0p8.csv`.
- Deuterium 100-knot operational/rejected-profile reports include `outputs/fast-gmkspl-20260617/reports/deuterium_n100_jobs6_vs_jobs8.csv`, `outputs/fast-gmkspl-20260617/reports/deuterium_n100_cohturbo_vs_globaltol0p5.csv`, and `outputs/fast-gmkspl-20260617/reports/deuterium_n100_dis_exact_vs_refine3.csv`.
- Area-guard regression report: `outputs/fast-gmkspl-20260617/reports/deuterium_n100_pre_vs_post_area_guard.csv`; the rerun XML was bit-for-bit identical to the pre-area-guard XML and took 1:01.39.
- Quiet-worker report: `outputs/fast-gmkspl-20260617/reports/deuterium_30k_fastmsg_vs_quiet_workers.csv`; XML was bit-for-bit identical to the normal 30-knot deuterium RES-refine3 profile, wall time was 30.97 s, and log size dropped from 1.8 MB to 1.6 MB.
- Global-queue reports: `outputs/fast-gmkspl-20260617/reports/deuterium_30k_quiet_vs_globalqueue.csv`, `outputs/fast-gmkspl-20260617/reports/deuterium_n100_postarea_vs_globalqueue.csv`, `outputs/fast-gmkspl-20260617/reports/deuterium_n100_globalqueue_jobs6_vs_jobs8.csv`, `outputs/fast-gmkspl-20260617/reports/deuterium_n100_globalqueue_jobs8_vs_jobs10.csv`, `outputs/fast-gmkspl-20260617/reports/ar40_n100_turbo_vs_globalqueue_jobs8.csv`, and `outputs/fast-gmkspl-20260617/reports/ar40_n100_globalqueue_jobs8_vs_jobs4.csv`; all compared XMLs were identical.
- Global-queue DIS area-guard reports: `outputs/fast-gmkspl-20260617/reports/deuterium_n100_globalqueue_turbo_vs_disguard16_area0p01.csv` and `outputs/fast-gmkspl-20260617/reports/deuterium_n100_exactfallback_vs_globalqueue_disguard16_area0p01.csv`.
- Current-build RES worker smoke after the global-queue refactor: `--jobs 1` took 8.79 s, `--jobs 4` took 3.34 s, and `outputs/fast-gmkspl-20260617/reports/res_jobs1_vs_jobs4_post_globalqueue.csv` was bit-for-bit identical.
- Mixed low-energy QEL reports: `outputs/fast-gmkspl-20260617/reports/deuterium_n100_throws25_vs_throws12_lowE25.csv` and `outputs/fast-gmkspl-20260617/reports/deuterium_n100_exactfallback_vs_throws12_lowE25.csv`.
- Deuterium DIS area-guard reports include `outputs/fast-gmkspl-20260617/reports/deuterium_n100_dis_exact_vs_disguard16_area0p01.csv`, `outputs/fast-gmkspl-20260617/reports/deuterium_n100_dis_exact_vs_disguard20_area0p005.csv`, `outputs/fast-gmkspl-20260617/reports/deuterium_n100_exactfallback_vs_disarea_guard.csv`, `outputs/fast-gmkspl-20260617/reports/deuterium_n100_exactfallback_vs_disguard16_area0p01_full.csv`, `outputs/fast-gmkspl-20260617/reports/deuterium_n100_turbo_vs_disarea_guard.csv`, and `outputs/fast-gmkspl-20260617/reports/deuterium_n100_turbo_vs_disguard16_area0p01_full.csv`.
- Ar40 100-knot COH/DIS reports were saved as `outputs/fast-gmkspl-20260617/reports/ar40_n100_coh_exact_vs_cohtol1p0.csv`, `outputs/fast-gmkspl-20260617/reports/ar40_n100_cohfallback_vs_cohtol1p0.csv`, `outputs/fast-gmkspl-20260617/reports/ar40_n100_turbo_vs_disguard16_area0p01_full.csv`, and `outputs/fast-gmkspl-20260617/reports/ar40_n100_coh0p8_vs_disguard16_coh1p0_full.csv`.
- Ar40 global-queue DIS area-guard reports: `outputs/fast-gmkspl-20260617/reports/ar40_n100_globalqueue_turbo_vs_disguard16_area0p01.csv` and `outputs/fast-gmkspl-20260617/reports/ar40_n100_coh0p8_vs_globalqueue_disguard16_coh1p0_full.csv`.
- `compare_spline_xml_fastlane.py --key-contains BergerSehgalRESPXSec2014 --sort-by max_rel` confirms deuterium RES-refine3 rows have zero pointwise and area differences versus the strict-ish profile.
- Remaining known issue: forked worker logs can interleave notice lines. XML output and import remained stable in the tested profiles.
