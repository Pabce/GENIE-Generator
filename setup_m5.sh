#!/usr/bin/env bash
# Source from bash or zsh: source /Users/pbarham/opt/genie-dev/setup_m5.sh
# Deliberately select this checkout and its config, independent of shell startup.
export GENIE=/Users/pbarham/opt/genie-dev
export ROOTSYS="$(/opt/homebrew/bin/root-config --prefix)"
export GXMLPATH="$GENIE/config"
export TPYTHIA6=/Users/pbarham/opt/ROOTEGPythia6
export PYTHIA6="$TPYTHIA6/lib"
export LHAPATH="$(/opt/homebrew/bin/lhapdf-config --datadir)"
export PATH="$GENIE/bin:$ROOTSYS/bin:/opt/homebrew/bin:$PATH"
export CPATH="$TPYTHIA6/inc:$TPYTHIA6/include${CPATH:+:$CPATH}"
export ROOT_INCLUDE_PATH="$GENIE/src:$TPYTHIA6/inc:$TPYTHIA6/include${ROOT_INCLUDE_PATH:+:$ROOT_INCLUDE_PATH}"
export LIBRARY_PATH="$GENIE/lib:$TPYTHIA6/lib${LIBRARY_PATH:+:$LIBRARY_PATH}"
export DYLD_LIBRARY_PATH="$GENIE/lib:$TPYTHIA6/lib:$ROOTSYS/lib/root:/opt/homebrew/opt/gsl/lib:/opt/homebrew/opt/lhapdf/lib:/opt/homebrew/opt/libxml2/lib:/opt/homebrew/opt/log4cpp/lib${DYLD_LIBRARY_PATH:+:$DYLD_LIBRARY_PATH}"
