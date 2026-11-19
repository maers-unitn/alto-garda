# analysis/matlab

Analysis of the OpenQuake outputs exported by step 10 (folders `INPUT_BranchX_N/OUTPUT_BranchX_N`). Requirements: MATLAB R2024b (no toolbox is needed).

| File | What it does | Article |
|---|---|---|
| `m11_uncertainty_propagation.m` | propagates the uncertainties: mean and standard deviation weighted over the fragility branches | Tables 5 and 6 |
| `m12_goodness_of_fit.m` | compares the model with the damage observed in Riva del Garda in 1976 (`data/observed_1976/`) with the z-score, the only indicator; the exposure scenarios are `Riva_LoD0` and `Riva_LoD1` | Table 7 |
| `m13_loss_curves.m` | exceedance-probability curves of the losses (PNG figures and csv) | Fig. 11 |
| `extras/uncertainty_decomposition.m` | splits the total variance into fragility, exposure and hazard | not in the article |

Every code finds the repository from its own location. Set at the top of the file `RESULTS_SOURCE` (`'example'` or `'paper'`, it must match `EXPOSURE_SOURCE` in `config/paths.py`). `m11`, `m12` and `m13` are run once, for all the combinations of hazard scenario and exposure scenario: if only some combinations are needed, shorten the lists `HAZARD_SCENARIOS` (`Microzonation`, `Vs30`, `STIFF_Soil`) and `EXPOSURE_SCENARIOS` (the six scenarios of step 03 in `m11` and `m13`, only `Riva_LoD0` and `Riva_LoD1` in `m12`). A combination without data is skipped, an error in one combination does not stop the others, and a summary of the run is printed at the end. `m12` reads the `summary_stats.csv` written by `m11`: run `m11` first. `extras/uncertainty_decomposition.m` processes one scenario at a time, the one set in `SCENARIO` and `SDC`.

`RESULTS_SOURCE` also chooses the number of buildings and the total value of each exposure scenario, which `m11`, `m13` (only the value) and `extras/uncertainty_decomposition.m` need to get the number of undamaged buildings and the loss ratio. The lists `TOTAL_BUILDINGS` and `TOTAL_VALUE` at the top of these files have one set of values for the real data (`'paper'`) and one for the example building database (`'example'`). The buildings of the example are always the same (the tools in `tools/` have a fixed seed), so the numbers are fixed: the number of buildings is that of `data/exposure/example/expected_counts.csv` and the value is the sum of area × structural unit cost of the buildings (mean of the 160 exposure models of step 06: 8 branches × 20 runs, `seed = 12345`). If the example database is generated again, or the seed or the unit costs of step 06 change, update the lists of the example. `m12` does not have these lists: it takes the number of buildings from the results.

The outputs are written in the folder of each scenario, inside the working folder:

- `m11`: `results_UQ/` (`summary_stats.csv`, `combined_weighted_data.csv` and the plots `damage_states_distributions.png` and `losses_distribution.png`)
- `m12`: `results_UQ/goodness_of_fit.csv` (z-score of each damage state and of the losses, RMS z-score and the values used to compute them)
- `m13`: `results_loss_curves/` (the colour figure and the black/white figure `_BW`, both PNG; `loss_curves_all_losses.csv`, one column per curve, named `Branch<b>_<n>__GMPE<g>` with `b` = fragility branch 1–8, `n` = run 1–20 and `g` = GMPE, 1 for Lanzano 2019 and 2 for Cauzzi 2014, e.g. `Branch1_1__GMPE1`; `loss_curves_median_losses.csv`)
- `uncertainty_decomposition.m`: `results_decomposition/`
