# GENIE Development (`genie-dev`)

Read `docs/PROJECT_CONTEXT.md` at the start of a new project chat (project map, conventions, source documents); check live git branch/status before relying on dated snapshots.

## Working Location & Local Builds
- **Primary development Mac:** M5 (`/Users/pbarham/opt/genie-dev`, branch `maid-dev`). Work and build locally by default; use LXPLUS for builds/tests when requested.
- **M1 (`ssh m1hub`):** same checkout path; always-on hub and source of historical artifacts. Use `mac-interdevice-ops` before cross-Mac syncs (inspect both endpoints, preserve divergent work, never assume identical trees).
- **M5 build:** source `/Users/pbarham/opt/genie-dev/setup_m5.sh` in a fresh shell, then run `./build_m5.sh` (logs in `build/m5/`; add `--configure` to refresh dependency settings). Do not run `make clean` merely to resume a failed build.

## Scientific & Build Checks
- Resolve `GENIE`, `GXMLPATH`, executable paths, library paths, and XML config from the intended checkout before running (`/usr/local/bin/gevgen` is not proof this checkout was built).
- **Pythia6 / `TPythia6.h` / `@rpath/libEGPythia6.dylib` failures:** see `docs/PYTHIA6_CRASH_FIX.md`. Both `$GENIE/lib/libPythia6.dylib` and `$GENIE/lib/libEGPythia6.dylib` must symlink to `/Users/pbarham/opt/ROOTEGPythia6/lib/`; verify targets and `gevgen -h` after repair.
- Check CLI flags against the active branch and binary (`master` and `maid-dev` use `--em-q2-min`; other branches may use `--q2-min`). Do not substitute options from memory.
- Resolve generator lists from actual XML (do not assume `NuNucleus` exists). Keep splines consistent with tune, probe/target, generator list, Q2 cuts, resonance selection, and model settings.
- Keep MAID comparisons opt-in; helicity source, width prescription, and RES/DIS joining are separate controls. Verify resolved XML alongside rebuilt code.

## LXPLUS Settings
Use skill: `lxplus-connect`.
- `LXPLUS_SSH_HOST=pbarhama@lxplus.cern.ch`
- `LXPLUS_HOME_DIR=/afs/cern.ch/user/p/pbarhama`
- `LXPLUS_WORK_HOME=/afs/cern.ch/work/p/pbarhama`
- `LXPLUS_PROJECT_ROOT=/afs/cern.ch/work/p/pbarhama/src/GENIE-Generator`
- `LXPLUS_BUILD_DIR=/afs/cern.ch/work/p/pbarhama/src/GENIE-Generator`
- Setup script: `/afs/cern.ch/work/p/pbarhama/setup_genie_lxplus.sh` (inspect current invocation before use).
- Sync changed source/config files selectively to LXPLUS unless told otherwise: compare remote base first, dry-run, transfer only relevant files, and verify hashes. Never mirror the whole checkout or copy macOS binaries into the Linux build; doc-only edits do not trigger code sync.

## Local Reference Papers
- Untracked convenience copies under `docs/references/`: `rein_sehgal_1981_neutrino_excitation_baryon_resonances.pdf` and `genie_physics_and_user_manual.pdf`. Keep PDFs untracked.
- Checked-out code, active XML, build/runtime settings, and run artifacts take precedence over manuals and dated reports (`docs/context/m1-2026-10-16/` is historical evidence only).
