# Example building database

**Non-real** data sets that allow to run the workflow without the real building databases (`EXPOSURE_SOURCE = "example"` in `config/paths.py`, the default). Shapes, areas and attributes are those of the real data; only the position of the buildings is random: the LoD0 buildings inside their own municipality, the LoD1 buildings inside the polygon of the historic centre of Riva del Garda (the same polygon with which step 03 builds the LoD1 scenarios). The attributes that depend on the position are recomputed only for the LoD1 buildings (`siteclass` and `Position`); the LoD0 buildings keep the real values.

Files, with the same schema as the real data sets read by step 03:

- `LOD0_Randomized_Example/LOD0_Randomized_Example.shp`: 5609 LoD0 buildings
- `LOD1_Randomized_Example/LOD1_Randomized_Example.shp`: 274 LoD1 buildings
- `expected_counts.csv`: number of buildings of each exposure scenario that step 03 gives with these two files

They are created by the authors, who have the real data, with `tools/randomize_building_positions_LOD0.ipynb` and then `tools/randomize_building_positions_LOD1.ipynb`; the same seed always gives the same result.

## Buildings of each exposure scenario

Step 03 prints `Scenario <name>: <n> buildings` for each scenario. With the example database the numbers are those of `expected_counts.csv`:

| Exposure scenario | Buildings |
|---|---|
| `All_LoD0` | 5609 |
| `All_LoD1` | 5863 |
| `Riva_LoD0` | 2082 |
| `Riva_LoD1` | 2336 |
| `HC_LoD0` | 20 |
| `HC_LoD1` | 274 |

The scenarios `All_LoD0`, `Riva_LoD0` and `HC_LoD1` have as many buildings as with the real data. The other three do not: the LoD0 buildings are spread at random over their municipality, so only 20 of them fall inside the polygon of the historic centre; these are the buildings of `HC_LoD0` and the ones that `All_LoD1` and `Riva_LoD1` replace with the 274 LoD1 buildings.

The MATLAB codes of `analysis/matlab/` use these numbers, and the total value of each scenario, when `RESULTS_SOURCE = 'example'` (lists `TOTAL_BUILDINGS` and `TOTAL_VALUE` at the top of the files). If the example database is generated again, update them.
