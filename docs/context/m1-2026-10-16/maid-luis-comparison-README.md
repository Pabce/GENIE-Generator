# Luis MAID before/after comparison

`scan_before_after.cxx` evaluates the four kinematics shown in
`inclusive2d.pdf` for a free proton. It writes the unchanged GENIE default
(`MAIDRESPXSec/Default`) and the new opt-in
`MAIDRESPXSec/DirectAS-MAID2008LuisComparison` in nb/sr/GeV.

`digitize_and_plot.py` uses PyMuPDF to read the original Cairo/PDF vector paths
for every colour-coded Luis curve and produces a six-page comparison PDF:
totals followed by P33, D13, S11, D33, and P13. This is not raster
digitisation and does not use OCR to infer curve values. It writes the native
path coordinates transformed to the plotted axes in `luis_digitized_curves.csv`
and records path/vertex counts and ranges in `vector_extraction_report.csv`.
Luis provided a figure rather than tabulated values, and its y-axis has no unit
label; GENIE's nb/sr/GeV units are retained separately in the scan metadata.
Install the one additional plotting dependency in the local validation virtual
environment with `uv pip install --python
validation/maid_form_factor_validation/.venv/bin/python pymupdf`.

For example, after building the scanner and sourcing `../genie_setup.sh`:

```sh
validation/maid_form_factor_validation/.venv/bin/python \
  validation/maid_luis_comparison/digitize_and_plot.py \
  --luis-pdf '/Users/pbarham/Library/Containers/com.apple.mail/Data/Library/Mail Downloads/EA70D3CC-D8C4-4CC3-89DD-BD90B393B83B/inclusive2d.pdf' \
  --genie-csv output/maid_luis_comparison/genie_before_after.csv \
  --outdir output/maid_luis_comparison
```

The `DirectAS-MAID2008LuisComparison` total uses the Gamma_MAID width model.
The source figure's purple Gamma_piN total is retained as a second digitised
reference on the total page.

## Controlled full versus simple width comparison

`scan_before_after.cxx --after-width simple` starts from the corrected
`DirectAS-MAID2008LuisComparison` bundle and overrides only
`MAIDRunningWidthMode=RSOriginal` and `MAIDTotalWidthMode=PionOnly` on a separate
algorithm instance. The default `--after-width full` retains the bundle exactly.
The simple prescription is `Gamma_R * (q_pi(W)/q_pi(M_R))^(2L+1)` above threshold:
the entire pole width follows the pion momentum law, without a branching factor,
barrier damping, an `M_R/W` factor, or explicit eta/2pi channels. It is not the
physical pi-N partial width of the full model. Both runs retain MAID08 amplitudes,
the Delta amplitude rescaling, the same pole parameters and longitudinal
prescription, and the disabled RES/DIS W cut. Production defaults are untouched.

The scanner writes its resolved after configuration beside each CSV, and reports
and flushes progress after each of the four kinematic panels. For the 15 October
2026 run, the local compiler command is saved in
`output/maid_luis_simple_width_20261015/build.sh`.

```sh
out=output/maid_luis_simple_width_20261015
"$out/scan_before_after" --after-width full --output "$out/genie_full.csv"
"$out/scan_before_after" --after-width simple --output "$out/genie_simple.csv"
validation/maid_form_factor_validation/.venv/bin/python \
  validation/maid_luis_comparison/plot_width_comparison.py \
  --full-csv "$out/genie_full.csv" --simple-csv "$out/genie_simple.csv" \
  --luis-csv output/maid_luis_comparison/luis_digitized_curves.csv \
  --outdir "$out"
```

This produces `maid08_full_vs_simple_width.pdf` (total plus five individual
resonances, four kinematics per page), individual PNGs, and
`comparison_metrics.csv`. References are the existing vector-extracted curves
from Luis's **30 July 2026** `inclusive2d.pdf`, not the later `REScomp.pdf`.
The source labels both width choices for the totals, but does not state the width
used for its individual resonance curves or label the ordinate units.
The metrics are descriptive RMS differences divided by the reference maximum
within the stated window: W2=1.2--2.85 GeV2 for total/Delta, 1.8--2.85 GeV2 for
the other resonances. They have no experimental or extraction uncertainty model
and do not prove which input settings Luis used.

`plot_full_maid_widths.py` independently renders the exact `GammaPi()`,
`Gamma2Pi()`, and `GammaEta()` expressions used by that same opt-in bundle.
It writes `full_maid_width_components.png` and
`full_maid_widths_at_pole.csv`; the plot contains S11(1535), which is the only
configured eta-N channel, and the selected resonances with effective 2pi-N
widths.

```sh
validation/maid_form_factor_validation/.venv/bin/python \
  validation/maid_luis_comparison/plot_full_maid_widths.py \
  --outdir output/maid_luis_comparison
```

`plot_p13_a32_maid07_vs_08.py` plots the proton P13(1720) A3/2 formulae
compiled into `MAIDHelicityAmplModelEMp`, along with tabulated values at the
six displayed Q2 points.

```sh
validation/maid_form_factor_validation/.venv/bin/python \
  validation/maid_luis_comparison/plot_p13_a32_maid07_vs_08.py \
  --outdir output/maid_luis_comparison
```
