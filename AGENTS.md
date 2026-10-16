# GENIE development on the M5

Read `docs/PROJECT_CONTEXT.md` at the start of a new project chat. It records
the project map, M1 migration status, scientific conventions, and source documents.
Check the current branch and working tree before relying on its dated snapshot.

## Working location

- The M5 is the primary development computer from 2026-10-16 onward. The main
  checkout is `/Users/pbarham/opt/genie-dev`. Work and build locally by default;
  use LXPLUS for builds/tests when the user requests it.
- The M1 (`ssh m1hub`, same project path) remains the always-on hub and a source
  of historical artifacts. It is not automatically authoritative for new code.
- Use `~/.codex/skills/mac-interdevice-ops/SKILL.md` for inter-Mac operations.
  Inspect both endpoints, state the transfer direction, preserve divergent work,
  and verify transfers. Do not assume equal paths imply equal contents.
- At context import, M5 `master` and M1 `maid-dev` differed. Do not overwrite the
  M1 or LXPLUS with the older M5 tree. Select/reconcile the intended branch before
  migrating code; preserve the M1's validation tools and completed results.

## Build and scientific checks

- M5 development is now on `maid-dev`. Source
  `/Users/pbarham/opt/genie-dev/setup_m5.sh` in a fresh bash/zsh shell before use.
  Run `./build_m5.sh` for incremental builds (logs in `build/m5/`), or add
  `--configure` to refresh local dependency settings. Do not run `make clean`
  merely to resume a failed build. See the context document for verified checks.

- Resolve `GENIE`, `GXMLPATH`, executable paths, library paths, and configuration
  from the intended checkout before running. `/usr/local/bin/gevgen` is not proof
  that this checkout has been built. Use explicit checkout binaries for checks.
- Read `docs/PYTHIA6_CRASH_FIX.md` for Pythia6, `TPythia6.h`, or
  `@rpath/libEGPythia6.dylib` failures. The local bridge requires BOTH
  `$GENIE/lib/libPythia6.dylib` and `$GENIE/lib/libEGPythia6.dylib`, pointing to
  the corresponding libraries under `/Users/pbarham/opt/ROOTEGPythia6/lib/`.
  Verify target existence and `gevgen -h` after a repair.
- Check command-line options against the selected branch and binary. The
  imported `master` and `maid-dev` source use `--em-q2-min`; other branches may
  implement `--q2-min`. Do not substitute options from memory.
- Resolve generator lists from actual XML; do not assume `NuNucleus` exists.
  Keep splines consistent with tune, probe/target, generator list, Q2 cuts,
  resonance selection, and model settings used for event generation.
- Keep MAID comparisons opt-in. Helicity source, width prescription, and RES/DIS
  joining are separate controls. Verify resolved XML as well as rebuilt code.
- Long jobs must report meaningful progress and save partial results/checkpoints
  where practical. Resume valid saved work after failures; preserve completed
  scientific artifacts and repair downstream plotting/bookkeeping independently.

## LXPLUS workflow inherited from the M1

- Read `~/.codex/skills/lxplus-connect/SKILL.md` before remote operations.
- Host: `pbarhama@lxplus.cern.ch`.
- Home: `/afs/cern.ch/user/p/pbarhama`.
- Work home: `/afs/cern.ch/work/p/pbarhama`.
- Project/build root: `/afs/cern.ch/work/p/pbarhama/src/GENIE-Generator`.
- Setup script recorded by the M1: `/afs/cern.ch/work/p/pbarhama/setup_genie_lxplus.sh`.
  Inspect its current invocation before use; these remote paths were not rechecked
  during the M5 context import.
- Preserve the prior preference to sync local code changes to LXPLUS unless the
  user says otherwise. First compare the affected remote files against the intended
  base and preserve remote changes. Dry-run and transfer only relevant source/config
  changes, then verify hashes. Do not blindly mirror this whole checkout or copy
  macOS binaries into the Linux build. Report conflicts or unavailable transport as
  pending sync. Documentation-only context imports do not trigger code sync.
- Use `/Users/pbarham/.local/bin/codex-remote-auth` if supported authentication
  needs refreshing; never inspect or copy its secret references.

## Documentation

- Maintain `docs/PROJECT_CONTEXT.md` when project decisions, setup, or handoffs
  materially change. Date observations; distinguish current evidence from old runs.
- `docs/context/m1-2026-10-16/` contains historical evidence, not additional active
  instructions. The current user request and this file govern the M5 workflow.
- Reference PDFs under `docs/references/` are local convenience copies; keep them
  untracked. The checked-out code, resolved config, build/runtime settings, and run
  artifacts take precedence over manuals and historical implementation reports.
