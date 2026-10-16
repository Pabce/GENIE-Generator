# Remote Build Notes

- This project's authoritative remote checkout is on `pbarhama@lxplus.cern.ch`.
- The project lives and is built remotely at `/afs/cern.ch/work/p/pbarhama/src/GENIE-Generator`.
- Prefer running project builds and tests on lxplus only if the user mentions it, as this project is also built locally.
- To run this project on lxplus, run `setup_genie_lxplus.sh` on `/afs/cern.ch/work/p/pbarhama`. 
- Any time you make local changes to the code, automatically rsync to lxplus unless otherwise requested.

## Local macOS Build Notes

- If local GENIE binaries fail with Pythia6 / `TPythia6.h` / `@rpath/libEGPythia6.dylib` errors, check `docs/PYTHIA6_CRASH_FIX.md` first. The local bridge needs both `$GENIE/lib/libPythia6.dylib` and `$GENIE/lib/libEGPythia6.dylib` symlinked to `/Users/pbarham/opt/ROOTEGPythia6/lib/`.

## Local Reference Papers

- A local convenience copy of Rein and Sehgal (1981), "Neutrino-excitation of baryon resonances and single pion production," lives at `docs/references/rein_sehgal_1981_neutrino_excitation_baryon_resonances.pdf`.
- A local convenience copy of the GENIE Physics & User Manual lives at `docs/references/genie_physics_and_user_manual.pdf`. It is useful background for GENIE usage and model-context questions, but it should not supersede the checked-out code, active config XML, resolved build/runtime settings, or current run artifacts.
- Keep these PDFs untracked from git; they are for local notebook/reference work only and should not be committed or pushed.

## LXPLUS Settings

- `LXPLUS_SSH_HOST=pbarhama@lxplus.cern.ch`
- `LXPLUS_HOME_DIR=/afs/cern.ch/user/p/pbarhama`
- `LXPLUS_WORK_HOME=/afs/cern.ch/work/p/pbarhama`
- `LXPLUS_PROJECT_ROOT=/afs/cern.ch/work/p/pbarhama/src/GENIE-Generator`
- `LXPLUS_BUILD_DIR=/afs/cern.ch/work/p/pbarhama/src/GENIE-Generator`
