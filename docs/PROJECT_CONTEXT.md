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
