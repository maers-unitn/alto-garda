# analysis/matlab

Analysis of the OpenQuake outputs exported by step 10 (folders `INPUT_BranchX_N/OUTPUT_BranchX_N`). Requirements: MATLAB R2024b and, for `m12_goodness_of_fit.m`, the Statistics and Machine Learning Toolbox.

| File | What it does | Article |
|---|---|---|
| `m11_uncertainty_propagation.m` | propagates the uncertainties: mean and standard deviation weighted over the fragility branches | Tables 5 and 6 |
| `m12_goodness_of_fit.m` | compares the model with the damage observed in Riva del Garda in 1976 (`data/observed_1976/`); the scenarios are `Riva_LoD0` (default) and `Riva_LoD1` | Table 7 |
| `m13_loss_curves.m` | exceedance-probability curves of the losses | Fig. 11 |
| `extras/uncertainty_decomposition.m` | splits the total variance into fragility, exposure and hazard | not in the article |

Every code finds the repository from its own location. Set at the top of the file `RESULTS_SOURCE` (`'example'` or `'paper'`, it must match `EXPOSURE_SOURCE` in `config/paths.py`) and the hazard and exposure scenarios to process. The outputs are written in the folder of each scenario, inside the working folder:

- `m11`, `m12`: `results_UQ/` (`summary_stats.csv`, `combined_weighted_data.csv`, `goodness_of_fit.csv`, plots)
- `m13`: `results_loss_curves/`
- `uncertainty_decomposition.m`: `results_decomposition/`
