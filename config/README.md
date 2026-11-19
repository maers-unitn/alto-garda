# config

- `paths.py`: the paths of the repository. All of them are relative to the folder that contains `config/`, so the pipeline runs wherever the zip file is extracted. Every notebook and script of `pipeline/` and `tools/` imports its paths from here.

What can be set in `paths.py`:

| Variable | Default | Meaning |
|---|---|---|
| `EXPOSURE_SOURCE` | `"example"` | building database: `"example"` (`data/exposure/example/`, working folder `results/example/`) or `"real"` (`data/exposure/real/`, working folder `results/paper/`) |
| `OQ_EXE` | automatic | OpenQuake executable (`oq`): found on the `PATH` or in the default folder of the Windows installer; otherwise write its full path |

After editing `paths.py`, restart the kernel of the notebooks that are already open.

The other settings and the numerical assumptions of the case study are not in `config/`: they are written in the notebooks and in the MATLAB codes, where they are used.

- At the top of each notebook of `pipeline/`: the scenarios (the lists `hazard_scenarios` and `exposure_scenarios` in steps 02, 03 and 06–10), `branches` (steps 02, 06, 07, 08 and 10; in steps 09a–09h the branch is fixed by the notebook), `num_runs` and, where they exist, `year` (steps 04 and 06), `season` (step 07) and `seed` (step 06).
- Further down, in the code that does the work: the percentages of materials of each municipality, the rules for LLRS and ductility and the unit repair costs (step 06), the occupancy calibration (step 04), the consequence models of Table 3 (step 08) and the fragility parameters (steps 09a–09h).
- `BRANCH_WEIGHTS`, the weights of the 8 fragility branches, is in `analysis/matlab/m11_uncertainty_propagation.m` (and in `extras/uncertainty_decomposition.m`).
- `HAZARD_SCENARIOS` and `EXPOSURE_SCENARIOS`, the hazard and exposure scenarios processed (all the combinations, in a single run), are at the top of `m11`, `m12` and `m13`.
- `TOTAL_BUILDINGS` and `TOTAL_VALUE`, the number of buildings and the total value of each exposure scenario (one set of values for the real data and one for the example data, chosen with `RESULTS_SOURCE`), are in the same codes (`m13_loss_curves.m` has only `TOTAL_VALUE`).
