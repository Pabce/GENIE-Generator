# GENIE development context — local M5

Established 2026-10-16 from live inspection of the M5 and M1 checkouts. This is the
starting point for new chats in this repository. `AGENTS.md` supplies the working
rules; this document supplies project context. Recheck dated operational facts
before acting on them.

## Purpose and ownership

This is the user's development fork of the GENIE event generator, including
electromagnetic Q2-cut work, MAID electromagnetic resonance models, comparisons
with Rein–Sehgal and Luis's reference curves, and experimental spline acceleration.
GENIE-VAE is a separate project; its training/validation workflows are not the
default workflow here.

The user designated the M5 as the main development computer on 2026-10-16. Its
checkout is `/Users/pbarham/opt/genie-dev`. The M1 remains the always-on hub and
holds historical builds, validation environments, and outputs. The generic
inter-device skill still calls the M1 the canonical hub; that does not override
the user's choice of the M5 as primary for this project's new development.

## Current M5 development setup (2026-10-16)

The M5 now runs `maid-dev`, tracking `origin/maid-dev`. The imported context is
committed on this branch (initial context commit `cf0f0dd6c`); a preservation
branch, `codex/m5-context-import`, also retains the original import. Local setup
and verification documentation are committed with the build helpers. No push
was requested. The migration table below records the earlier state, not the
current checkout.

For a fresh bash or zsh shell:

```bash
source /Users/pbarham/opt/genie-dev/setup_m5.sh
cd "$GENIE"
./build_m5.sh
```

`setup_m5.sh` selects this checkout's binaries, configuration, ROOT, bridge
headers/libraries, and LHAPDF location. `build_m5.sh` performs an incremental
12-worker build and saves timestamped logs in `build/m5/`. Set
`GENIE_BUILD_JOBS` to change concurrency; use `./build_m5.sh --configure` to
regenerate local configuration. Completed object files remain available after a
failure. The install prefix is `build/m5/install`; no system installation is
needed or performed.

Verified with Apple clang 21.0.0, Homebrew ROOT 6.40.00, LHAPDF 6.5.4, GSL 2.8,
libxml2, log4cpp, and the existing ROOTEGPythia6 bridge. Both required bridge
symlinks exist in `lib/`. Full compilation completed successfully. Compiler and
linker warnings remain (including the deprecated `-bind_at_load` flag); no
physics source or XML changes were needed.

Validation performed on the M5:

- `gevgen -h` and `gmkspl -h` load and print usage. The latter deliberately exits
  1 for usage in this source version; its actual spline run exits 0.
- `make -C src/contrib/test gtestMAID2007Helicity` followed by
  `bin/gtestMAID2007Helicity`: all MAID2007/2008 checks passed.
- `gmkspl`: 12 knots through 3 GeV, electron on proton, `MAID07_00a_00_000`,
  `Default` generator list, `P33(1232)` only, `--em-q2-min 0.02`.
- `gevgen`: 10 events at 2 GeV using those splines and matching settings,
  seed 12345; then `gntpc -f gst` conversion. ROOT confirmed 10/10 entries are
  electromagnetic resonance events with Q2 >= 0.02 GeV2.
- Runtime loader tracing confirmed this checkout's GENIE libraries are used.

Commands, logs, splines, and ROOT smoke outputs are in `build/m5/` (ignored).
The portable summary and hashes are in
[the M5 build receipt](context/m5-build-2026-10-16.json). This is a development
smoke test, not a production-precision spline or a broad physics validation.
Additional tune-specific data, including external LHAPDF sets, may be needed
for other workflows; only the MAID path above was exercised.

The M1 and LXPLUS were not changed. These host-specific macOS setup scripts do
not alter Linux build settings or generator physics. Historical validation tools
that are ignored on the M1 still need a deliberate import if a task requires
them; selecting the Git branch does not copy every M1 file.

## Initial migration snapshot (before branch switch/build)

### PR publication incident and recovery: 2026-10-17

The M1 chat **Create upstream GitHub project** published all local branches on
2026-10-16 at 15:30 Europe/Paris using `git push --atomic --set-upstream
--force-with-lease=refs/heads/master:... origin --all`. This advanced
`command-line-q2` from `e5a6e4b7cab98629cb66e6f2dd276a1d519af176` to
`bef7393a0635b8633edb3d6a197e7097151f63b4`. Because that branch is the head of
existing upstream PR [#492](https://github.com/GENIE-MC/Generator/pull/492),
GitHub automatically added three previously local commits to the PR. No new PR
was found. The added commits were `b5f0e70d5` (F), `c45cc3328` (F2), and
`bef7393a0` (build/validation refactoring), including 442 files under `outputs/`.

At the user's request, the PR branch was restored on 2026-10-17 to its exact
pre-push tip `e5a6e4b7c` with an explicit force-with-lease, atomically preserving
the later tip on `codex/preserve-q2-local-work-20261017` in the fork. That
preservation branch also exists locally on both Macs. GitHub confirmed the PR
remains open with 9 commits and 25 changed files, instead of 12 commits and 481
files. The M1's inactive local `command-line-q2` branch was aligned with the
restored remote after preserving its old tip; its current checkout and files
were unchanged. The M5 MAID checkout and scientific artifacts were preserved.
Raw before/after API and Git receipts are local to the M5 under
`.git/pr492-retraction-20261017/`.

For future migration or backup pushes, inspect PR head-branch associations and
push explicit refs. Do not use `--all` for migration: advancing an existing PR
head updates its review automatically. Keep exploratory work on separate
branches. This recovery did not rewrite the fork's `master`, which had also
been changed by the migration push, or any MAID/fast-spline development branch.

The two checkouts were **not identical** when inspected:

| Item | M5 | M1 |
| --- | --- | --- |
| Host identity | `pbarham-m5-2`, `100.83.82.29` | `m1hub`, `100.64.212.65` |
| Checkout | `/Users/pbarham/opt/genie-dev` | Same path on M1 |
| Branch | `master` | `maid-dev` |
| HEAD | `2f4ed245ab10b514dc2ea681c4a64d6bbbd5f0e0` | `05b959b72c994f4c32c95ac739380924de0e611f` |
| Working tree before import | Clean | Clean |
| Local build directories | No `bin/`, `lib/`, or generated `Make.config` | Present |
| MAID study tools/results | Absent from checked-out tree | `validation/`, `output/` |

The M5 already has `origin/maid-dev` at the M1 HEAD. Its current `master` HEAD is
the merge base with that branch. Source migration can therefore use Git after
checking fresh state; a whole-tree rsync is unnecessary. This context import did
not switch branches, merge code, build GENIE, change remotes, or modify the M1.
The initial import was later committed and carried onto `maid-dev`, as recorded
above. A new worktree does not automatically inherit uncommitted files.

The fork remote is `https://github.com/Pabce/GENIE-Generator` (`origin`, optional
`.git` suffix). The M1 additionally has `upstream` pointing to
`https://github.com/GENIE-MC/Generator.git`; the M5 did not have `upstream` configured.

M1 branches observed during the final inspection:

| Branch | Commit | Relevance |
| --- | --- | --- |
| `maid-dev` | `05b959b72` | Current MAID development and saved comparisons |
| `master` | `2f4ed245a` | Current M5 source baseline; EM Q2 CLI work |
| `command-line-q2` | `bef7393a0` | Additional build/validation and Q2 development |
| `codex/fast-gmkspl-splines` | `c45cc3328` | Experimental accelerated spline work |
| `codex/create-test-tune-override` | `28a9ba2dc` | Tune override work |

All five were tracking corresponding `origin` branches without ahead/behind
markers at that inspection. The M1 also retains a clean detached worktree at
`/Users/pbarham/opt/genie-dev-stock-baseline`, commit `c45cc3328`. Preserve it;
the directory name alone does not identify an upstream stock release.

The branch selection and local build are now complete. Inventory any needed
ignored M1 validation sources and data before continuing a particular study.
Do not infer that a clean Git status means all useful local artifacts are published.

## Legacy local setup notes (from the initial import)

`/Users/pbarham/opt/genie_setup.sh` exists on both Macs and was identical when
read. It takes a checkout path as its first argument, sets `GENIE`, adjusts
`PATH`/`DYLD_LIBRARY_PATH`, derives `LHAPATH`, and points `PYTHIA6` at a checkout-local
external-library directory. It assumes ROOT is already configured. It does not
build or validate anything, and its legacy Pythia6 path must be checked.

Before the new setup, on the M5, `root-config` resolved to `/opt/homebrew/bin/root-config`, while
`gevgen` and `gmkspl` resolved to `/usr/local/bin/`. Both bridge libraries exist
under `/Users/pbarham/opt/ROOTEGPythia6/lib/`. The follow-up build and runtime
checks above supersede the initial unverified build status.

After configuring/building the intended checkout, initialize ROOT appropriately
and source the setup script with the checkout path. Set `GXMLPATH` deliberately
for the chosen config/overlay. Verify `GENIE`, executable and linked-library
locations, then run explicit `$GENIE/bin/gevgen -h` and `$GENIE/bin/gmkspl -h`.
Both Pythia6 bridge links are needed; see [the repair note](PYTHIA6_CRASH_FIX.md).
Do not copy generated M1 build settings as an M5 configuration without checking
dependency paths and ABI compatibility.

## Physics and configuration conventions

### Q2 limits and spline consistency

Both source trees inspected here parse `--em-q2-min` in `src/Apps/gEvGen.cxx`
and `src/Apps/gMakeSplines.cxx`. Older general notes recommending `--q2-min`
apply to other development states and must not override the selected source.
`IMPLEMENTATION_REPORT.md` describes an earlier stage of the EM-Q2 work; inspect
the actual parser and current XML loading before following its examples.

Inspect `config/EventGeneratorListAssembler.xml` and tune-local configuration
before choosing a generator list. `NuNucleus` is not a universal supported name.
Match splines to the event-generation model, tune, probe/target, energy support,
generator list, cuts, and selected resonances. A `Default` list can include
additional interactions, including IMD, depending on the resolved configuration.

### MAID development (`maid-dev`, now checked out on M5)

The July implementation added `genie::MAIDRESPXSec/Default`, the dedicated
`genie::MAIDRESXSecFast/Default` integrator, the MAID helicity models and RS bridge,
and the `MAID07_00a` and `G21_11m` tune directories. It also added `--resonances`
to `gevgen` and `gmkspl`. See the imported implementation report for the file map.
Treat its July defaults as historical; current source and resolved XML decide.

Key distinctions from the later amplitude correction:

- `AmplitudeSource` chooses the MAID2007/2008 helicity fit. Width settings are
  independent of that choice.
- `MAID2008-P33WidthScaled` adds `sqrt(130/115)` only to Delta(1232)'s MAID2008
  proton amplitudes. Neutron fits retain MAID2007 values.
- XML named parameter sets overlay `Default`. Version-qualified fit keys avoid
  accidentally mixing MAID2007 coefficients into MAID2008. Unqualified fit keys
  are explicit overrides and must not populate shared `Default` baselines.
- An older Luis comparison curve was a hybrid despite its MAID2008 label. Use the
  corrected September results or regenerate with matching code and XML.
- Run the branch's `gtestMAID2007Helicity` for changes to these models/configs;
  inspect resolved algorithms, not only analytical helper values.

### Latest saved width comparison: 2026-10-15

M1 output: `output/maid_luis_simple_width_20261015/`; main report:
`maid08_full_vs_simple_width.pdf`. Its `verification.json` records a historical
run at `475092fa6` with a dirty working tree, source/artifact hashes, 1,924 rows
per variant, and six visually inspected PDF pages. These are existing run
receipts, not validation performed during this context import.

The full variant uses the corrected opt-in
`MAIDRESPXSec/DirectAS-MAID2008LuisComparison`. The simple variant changes only
`MAIDRunningWidthMode=RSOriginal` and `MAIDTotalWidthMode=PionOnly`.
It applies the entire pole width with the pion momentum power law; it is not the
physical pi-N partial width of the full model. Amplitudes, pole parameters,
longitudinal settings, and disabled RES/DIS cut remain aligned between variants.

The reference curves were extracted from vector paths in Luis's 30 July 2026
`inclusive2d.pdf`. The figure does not specify ordinate units or the width choice
for individual resonances. RMS comparison metrics are descriptive and have no
uncertainty model; they do not establish Luis's exact settings. Preserve that
qualification in future plots or discussions.

M1 working tools are under `validation/maid_luis_comparison/`. The imported README
contains scanner and plotting recipes; its absolute Mail attachment and virtualenv
paths are M1-specific and must be located or recreated before use on the M5.
Earlier output directories are `output/maid_luis_comparison/` and
`output/maid_luis_comparison_corrected/`; use the latter for corrected amplitudes.

### Fast spline work

The imported June handoff describes opt-in parallel/sparse `gmkspl` evaluation,
guard knots, refinement, area checks, and QEL/DIS controls on a separate branch.
Those options and benchmark timings are not a promise about `master`, `maid-dev`,
or M5 performance. Read that handoff and verify branch contents before continuing
that line of work. Retain exact-versus-approximate accuracy checks.

## Imported evidence and references

Exact text/JSON copies from the M1 are in `docs/context/m1-2026-10-16/`:

- [Original project instructions](context/m1-2026-10-16/M1_AGENTS.snapshot.md).
  The original called LXPLUS authoritative; the current rules retain its paths
  and source-sync preference while making the M5 the primary development location.
- [MAID implementation report](context/m1-2026-10-16/MAID2007_IMPLEMENTATION_REPORT.md).
- [Amplitude configuration correction](context/m1-2026-10-16/MAID_AMPLITUDE_CONFIGURATION.md).
- [Luis comparison workflow](context/m1-2026-10-16/maid-luis-comparison-README.md).
- [Width comparison receipt](context/m1-2026-10-16/maid-width-verification.json).
- [Fast spline handoff](context/m1-2026-10-16/fast-gmkspl-20260617.md).
- [Import manifest with source paths and SHA-256 hashes](context/m1-2026-10-16/manifest.json).

Local, untracked reference copies were also imported:
`docs/references/genie_physics_and_user_manual.pdf` and
`docs/references/rein_sehgal_1981_neutrino_excitation_baryon_resonances.pdf`.
They provide background; executable code, resolved configuration, and actual run
evidence remain authoritative. Do not commit or push these PDFs.

For conversational follow-up, the M1 Codex chat **Review and address email chain**
(`01a13fd0-0ef7-77f2-8057-25371ce51c92`) contains the recent MAID discussion.
**Create upstream GitHub project** (`01a144da-2701-76e1-9fde-722ab02de527`)
contains the branch publication audit. Inspect fresh Git state before reusing
their status reports; branches changed during the migration day.


### Direct Luis numerical-table comparison: 2026-10-16

The M5 comparison against Luis Alvarez Ruso's 15 October email **ficheros**
uses `kin51v122.tar.gz`, `kin52v122.tar.gz`, `kin61v122.tar.gz`, and
`kin62v122.tar.gz`: 13 resonance tables per kinematics, with W, W2, and
`d2sigma/(dOmega dEprime)` in nb/sr/GeV. The scanner evaluates the supplied
W2 grids directly, without digitization, interpolation, or fitted rescaling.
All variants use a shared `EM-Q2-min=0` comparison override, removing the tune's
artificial 0.02 GeV2 floor while retaining physical kinematic checks. The first
scan with the tune-default floor is preserved under `q2min002/`.

Artifacts: `output/maid_luis_tables_20261016/`; 18-page report:
`output/pdf/maid_luis_v122_comparison.pdf`. Reproduction commands and the choice
table are in the output `REPORT.md`; input/source hashes and grid checks are in
`verification.json`. All 57,304 numerical reference values were checked for
finite, nonnegative values, monotonic W, and W/W2 consistency. Fresh local
`gtestMAID2007Helicity` passed. No production physics source or XML was changed.

Full MAID widths improve RMS/peak over simple widths for all 40 supported
individual resonance/kinematics pairs. For the sum of the ten common nonzero
curves, full-width RMS/peak is 0.472%, 0.647%, 0.271%, 0.412% in kin51, kin52,
kin61, kin62; simple widths give 1.674%, 1.783%, 1.183%, 2.655%.

**Coverage limitation:** F35(1905), P31(1910), F37(1950) are nonzero in Luis's
new files but zero in GENIE at positive Q2. The proton amplitude implementation
rejects F35/F37 real-photon-only fits at positive Q2; it does not load a P31 fit.
These channels are configured in the resonance list, so their absence is not a
list-selection effect. They account for 3.97-6.57% of the integrated Luis sum.
The report therefore includes both all-13 and common-10 totals. Luis's email
specifies kinematics and units, not a complete internal model configuration;
matching curves alone do not establish his exact settings.

Local validation sources imported from M1 were preserved, and the new tools
are `validation/maid_luis_comparison/scan_tables.cxx` and `compare_tables.py`.
The M5 remains the execution host for this comparison. The existing LXPLUS
checkout is on `command-line-q2` with substantial local changes; it must not be
replaced or treated as an identical MAID build.

The two new comparison tools were synced to LXPLUS at the project path above;
SHA-256 hashes match M5. No remote physics files or binaries were changed, and
no remote comparison was run. This receipt is saved in the output directory.


### P11 and high-mass amplitude diagnosis: 2026-10-16

Follow-up controlled diagnostics explain the P11 shape discrepancy without
changing its MAID08 coefficients. The effective longitudinal response in Luis's
v122 tables equals the current result times
`q_lab(W,Q2)^2 / q_lab(M_R,Q2)^2`. This is **not** equivalent to simply replacing
`q*(M_R)` by `q*(W)` in the denominator. It is consistent with a pole dictionary
and a running-W scalar prefactor, but Luis's exact code path remains unconfirmed.
The same factor explains differences in several other longitudinal channels.

For P11 on W>1.12 GeV, Q2>0.03 GeV2, RMS/peak falls from 1.27-6.98% to
0.084-0.102%; additionally setting the width pion mass to 0.138 GeV gives
0.00011-0.00024%. The 0.138 value is inferred from the numerical agreement,
not confirmed from Luis's input card. Full-grid metrics are also saved. A
separate diagnostic bypass of physical checks isolates the remaining endpoint
mismatch; it is not a generation recommendation.

The MAID review arXiv:1109.6745 (Table 3 and page 12) supplies the missing states:
F35 A12/A32=+18/-28, P31=+18/0, F37=-94/-121, in 1e-3 GeV^-1/2, with
`exp(-2 Q2/GeV2)` and zero longitudinal amplitudes in the tested prescription.
This published high-mass extrapolation reproduces all twelve new reference
curves; with pion mass 0.138, interior RMS/peak is 0.00012-0.00103%.
It is a model extrapolation, not a measured Q2-dependent fit.

F35/F37 already have fit loaders: named XML Beta=2 overrides suffice. P31 needs
one fit loader with no_fit defaults, followed by explicit opt-in XML coefficients.
Keep default behavior and neutron assumptions separate. An off-pole longitudinal
mode belongs in SigmaTLDirectAS; pion mass 0.138 belongs only in a named
Luis-reproduction bundle. No production physics source or XML was changed.

Artifacts: `output/maid_luis_diagnosis_20261016/REPORT.md`, diagnostic scans,
hypothesis/decomposition metrics, and verification.json. Eight-page report:
`output/pdf/maid_luis_p11_and_missing_resonances.pdf`. Reproducible compiled
snapshots and a proton-amplitude wrapper are in `validation/maid_luis_diagnosis/`;
the unmodified baseline agrees with the current GENIE scan at every point.

Diagnostic tools and the analytic helper were synced to LXPLUS; SHA-256 hashes
match M5. The physics diagnosis was run locally, with no remote model changes.


### Shareable longitudinal comparison for Luis: 2026-10-16

New controlled scans compare Luis v122 with two full-width MAID08 variants.
Both GENIE variants include all 13 states through the same published Gaussian
F35/P31/F37 wrapper. The only difference is the longitudinal factor
`q_lab(W)^2/q_lab(M_R)^2`, applied to every resonance. Both use the unchanged
GENIE width pion mass 0.13957039 GeV, existing amplitude precision, identical
full MAID widths/poles, no RES/DIS cut, and shared artificial Q2 floor=0 with
physical phase-space checks enabled. No production physics source/XML changed.

The 16-page handoff PDF (settings, two totals, 13 individual resonance pages;
four kinematics with difference panels on every plot) is
`output/pdf/maid08_full_width_longitudinal_comparison_for_luis.pdf`.
A 15-page plots-only version is
`output/pdf/maid08_full_width_longitudinal_plots_only.pdf`.
`output/maid_luis_longitudinal_comparison_20261016/plots_for_luis.zip` includes
PNGs, PDFs, metrics and parameter notes. Raw scans, per-point comparisons,
logs and input/source hashes are saved in that output directory.

The comparison executes `scan_diagnosis --diagnostic high` versus
`--diagnostic high_all_long`. Baseline matches the previous high-state scan
exactly; changed P11 matches the prior longitudinal-only scan exactly; the three
S12=0 high-state curves coincide between variants. Resolved cross-section
registries are identical. Plots were rendered and visually inspected. No email
was sent; the user intends to send the plots and ask Luis about the convention.

### Updated Luis masses and coefficient-precision comparison: 2026-10-29

Luis's 28 October `Re: ficheros` email (Apple Mail ID 77587) supplies four
`kin*v123.tar.gz` archives after the requested pion/eta mass alignment to
0.13957039/0.547 GeV. Its quoted thread also confirms on 19 October that his
longitudinal response corresponds to the modified-L curve. A separate Luis
input card remains unavailable.

Fresh M5 scans cover all 52 tables, 57,226 reference values, and 4,402 grid
points per variant. The v123 grids differ slightly from v122's 4,408 points;
each GENIE comparison uses its reference's native W2 grid without interpolation.
The two original longitudinal variants retain the previous full-width settings
and Gaussian high-state wrapper. Production physics source/XML hashes match
the 16 October run.

For modified L, P11 interior RMS/peak drops from 0.0837-0.1022% against v122
to 0.000115-0.000237% against v123. The three S-wave residuals remain about
1-1.8% at maximum, normalized to each reference peak. A separately labeled
diagnostic using the existing wrapper's four precision overrides
(`A12(0)` 66 -> 66.4 for S11(1535), 66 -> 65.6 for S31(1620), 33 -> 33.3
for S11(1650), and alpha_1535 1.61 -> 1.608) reduces all 52 individual
interior RMS/peak discrepancies below 0.001%. The ten non-S curves remain
exactly identical. These values were not fitted to v123. This supports
coefficient rounding as the remaining S-wave cause without independently
establishing Luis's internal settings.

Interior means W>1.12 GeV and Q2>0.03 GeV2. A very-low-Q2 endpoint difference
persists with physical checks retained: some high-state curves reach 3.125%
full-grid RMS/peak and 100% maximum/peak. Full-grid and interior metrics are
both retained. For the all-13 sum, precision-diagnostic interior RMS/peak is
0.000232%, 0.000176%, 0.000266%, and 0.000331% for kin51/52/61/62.

Artifacts: `output/maid_luis_v123_20261029/REPORT.md`, inputs, source snapshots,
three fresh scan CSVs, resolved registries, metrics, plots, and provenance/hash
receipts. Main report: `output/pdf/maid_luis_v123_comparison.pdf` (21 pages);
bundle: `output/maid_luis_v123_20261029/plots_for_luis_v123.zip`.
Production source/XML were unchanged; no remote build or email send was made.

### 2026-12-16 · MAID08 production defaults in PR #598

The isolated M5 checkout /Users/pbarham/.codex/worktrees/maid-upstream/genie-dev
on codex/maid-upstream at bfce9ca48 is the source for GENIE-MC/Generator #598.
G21_11m_00_000 and the RES-only MAID08_00a_00_000 both select
MAIDRESPXSec/DirectAS-MAID2008Full. This uses MAID08, the P33-only
sqrt(130/115) amplitude scale, FullMAID partial widths, and the W = 1.7 GeV
join. The unjoined Luis comparison and DirectAS-MAID2007 remain selectable.
Regenerate RES splines made with earlier defaults. The updated M5 checks and
55-spline file are in build/maid-check/maid08/ in the PR checkout. The local
carbon QE header overlay remains in build/maid-check/g21/qe-header-overlay.
The 128-event test yielded 68 QE, 8 MEC, 29 RES and 23 DIS, with two missing
ion lookups in transport. All RES events passed the selected Ws cut.
The historical maid-dev source and LXPLUS command-line-q2 checkout remain
separate. The latter had untracked files at all five affected paths.
