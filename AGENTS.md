# GENIE Development (`genie-dev`)

Read `docs/PROJECT_CONTEXT.md` for project history and conventions (check live git status before relying on dated snapshots).

## Local Builds & Branch Traps
- Primary development runs locally on M5 (`maid-dev`). Source `/Users/pbarham/opt/genie-dev/setup_m5.sh` in a fresh shell and run `./build_m5.sh` (`--configure` to refresh deps). Avoid `make clean` to resume failed builds because full GENIE rebuilds are slow.
- Invoke explicit checkout binaries (`$GENIE/bin/gevgen`), not `/usr/local/bin/gevgen`, which may be an older system install.
- **Pythia6 dynamic-link trap (`docs/PYTHIA6_CRASH_FIX.md`):** both `$GENIE/lib/libPythia6.dylib` and `$GENIE/lib/libEGPythia6.dylib` must symlink to `/Users/pbarham/opt/ROOTEGPythia6/lib/`.
- **Branch flag difference:** `master` and `maid-dev` use `--em-q2-min`, whereas other branches may use `--q2-min` — check the active binary's `-h` output. Do not assume `NuNucleus` exists in XML generator lists.
- Keep MAID comparisons opt-in; helicity source, width prescription, and RES/DIS joining are independent controls.

## LXPLUS Settings
Use skill: `lxplus-connect`.
- `LXPLUS_SSH_HOST=pbarhama@lxplus.cern.ch` | `LXPLUS_HOME_DIR=/afs/cern.ch/user/p/pbarhama` | `LXPLUS_WORK_HOME=/afs/cern.ch/work/p/pbarhama` | `LXPLUS_PROJECT_ROOT=/afs/cern.ch/work/p/pbarhama/src/GENIE-Generator` | `LXPLUS_BUILD_DIR=/afs/cern.ch/work/p/pbarhama/src/GENIE-Generator`
- Remote setup: `/afs/cern.ch/work/p/pbarhama/setup_genie_lxplus.sh`.
- Sync only changed source/config files to LXPLUS (after checking remote base), because mirroring the checkout copies macOS binaries into the Linux build; doc-only changes do not trigger code sync.

## Local References
- Untracked PDFs under `docs/references/` (`rein_sehgal_1981_neutrino_excitation_baryon_resonances.pdf`, `genie_physics_and_user_manual.pdf`) stay untracked; `docs/context/m1-2026-10-16/` is historical evidence only.
