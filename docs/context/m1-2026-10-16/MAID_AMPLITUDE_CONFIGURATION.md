# MAID amplitude configuration

`AmplitudeSource` selects the MAID2007 or MAID2008 helicity fit. The
`MAID2008-P33WidthScaled` configuration uses the same MAID2008 proton fits as
`MAID2008`, with the additional factor `sqrt(130/115)` applied only to
Delta(1232). Neutron fits retain their MAID2007 values in both versions.

GENIE overlays each named XML parameter set on `Default`; it does not infer
inheritance from the name or from `AmplitudeSource`. Consequently, the fit
tables in `Default` use version-qualified keys, for example:

```xml
<param type="double" name="MAID2007-A32@P13(1720)-Beta"> 1.55 </param>
<param type="double" name="MAID2008-A32@P13(1720)-Beta"> 0.43 </param>
```

The loader chooses the matching version, falling back to that version's
compiled coefficients for entries not specified in XML. It never fills a
missing MAID2008 entry from the MAID2007 XML table. Explicit, unqualified
keys such as `A32@P13(1720)-Beta` override the selected baseline, preserving
the existing interface for custom fits and reconfiguration. Do not put
unqualified resonance fit coefficients in `Default`: that would turn them
into overrides for every source.

The width convention is selected separately in `MAIDRESPXSec`.
`MAIDRunningWidthMode=MAID2007` does not select the helicity version.

## Regression and comparison checks

`gtestMAID2007Helicity` checks analytic amplitude values and loads the actual
proton/neutron XML configurations through `AlgFactory`. It compares all 13
resonances at Q2 = 0, 0.5, 2, and 4 GeV2 against the source-specific models,
checks the helicity subalgorithm used by
`MAIDRESPXSec/DirectAS-MAID2008LuisComparison`, and exercises repeated source
switching and explicit coefficient overrides.

For proton N(1720) at Q2 = 2 GeV2, A3/2 in units of 10^-3 GeV^-1/2 is:

| Configuration | A3/2 |
| --- | ---: |
| Default (MAID2007) | -16.35286047 |
| MAID2008 | -97.42460621 |
| MAID2008-P33WidthScaled | -97.42460621 |

The earlier Luis comparison PDF labeled its second GENIE curve as MAID2008,
but the P33-scaled variant inherited generic MAID2007 coefficients while
using some MAID2008 polynomial terms. That curve was a hybrid. Regenerate
comparisons with matching rebuilt libraries and updated XML files; changing
only the plot label or only `AmplitudeSource` does not repair old results.
