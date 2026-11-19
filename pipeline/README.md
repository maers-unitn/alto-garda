# pipeline

All the steps, in the order of execution (overview in the [main README](../README.md#how-to-run)). Every notebook starts with a cell that defines its folders (taken from `config/paths.py`) and its parameters. Step 03 processes in a single run all the exposure scenarios (the shapefile of each one is saved for every hazard scenario). Steps 06, 07, 08 and 10 process in a single run all the combinations of hazard scenario, exposure scenario and branch, and steps 09a–09h (one notebook per branch) all the combinations of hazard scenario and exposure scenario: the lists `hazard_scenarios`, `exposure_scenarios` and `branches` are in that cell and can be shortened to process only a part.

Notation: `<results>` is the working folder (`results/example` or `results/paper`), `<scenario>` is `<results>/Damage_Scenario_Calculator_SDC/SantaLucia_1976/<hazard>/<exposure>` and `<run>` is `<scenario>/INPUT_BranchX/INPUT_BranchX_N`.

| Step | Reads | Writes |
|---|---|---|
| `00_data_fusion_footprints.ipynb` | footprints (OSM, Microsoft, cadastre), DSM and DTM in `data/exposure/real/` | `data/exposure/real/RAW_Data_Fusion/RAW_Data_Fusion.shp` |
| `01a_site_model_Microzonation.ipynb` | `data/hazard/input/Stazioni_TNxx_complete`, `TN_Stations_Voronoi_correct` | `data/hazard/Microzonation/Site_Model_Microzonation.csv` |
| `01b_site_model_Vs30.ipynb` | `data/hazard/input/MASW`, `MASW_Voronoi_correct` | `data/hazard/Vs30/Site_Model_Vs30.csv` |
| `01c_run_hazard.py` | `data/hazard/<hazard>/job.ini` and the files it cites | calculations in the OpenQuake database and `data/hazard/Hazard_calculation_ids.csv` |
| `02_setup_folders.ipynb` | – | `job_risk.ini` and `Exposure_model.xml` in every `<run>` |
| `03_assign_fixed_parameters.ipynb` | LoD0 and LoD1 building databases, `data/exposure/common/Comuni` and `Voronoi_cluster_attributes` | `<scenario>/Alto_Garda_fixed_parameters/Alto_Garda_fixed_parameters.shp` (the same file in each hazard folder) |
| `04_calculate_occupancy.ipynb` | `All_LoD0` shapefile of step 03 | `<results>/Occupancy_density_1976.csv` |
| `05a_exploratory_bubble_plots.ipynb`, `05b_exploratory_plot_fig6.ipynb` | `All_LoD0` shapefile of step 03 | plots only |
| `06_sample_latent_attributes.ipynb` | shapefile of step 03 of the scenario, occupancy table of step 04 | `<run>/Alto_Garda_complete_parameters_runN.csv` |
| `07_build_exposure_model.ipynb` | `<run>/Alto_Garda_complete_parameters_runN.csv` | `<run>/Exposure_Model.csv` and `<run>/Alto_Garda_unique_taxonomy.xlsx` |
| `08_build_consequence_model.ipynb` | `<run>/Alto_Garda_unique_taxonomy.xlsx` | `<run>/Consequence_model_structural.xml` |
| `09a_…` … `09h_build_fragility_model_branch1…8.ipynb` | `<run>/Alto_Garda_unique_taxonomy.xlsx` | `<run>/Fragility_model_structural.xml` (one notebook per branch) |
| `10_run_and_export_openquake.ipynb` | the files of `<run>`, `data/hazard/Hazard_calculation_ids.csv` | `<run>/OUTPUT_BranchX_N/` |

In steps 03 and 06–10 a scenario whose input does not exist yet (for step 03 a layer of the building database, for example the LoD1 layer; for step 06 the shapefile of step 03; for the others the folder `INPUT_BranchX`) is skipped and reported in the final summary; a run without its input file (for example the Excel file of the taxonomies in steps 08 and 09) is reported with a `WARNING` and the code goes on. Step 10 reads the ids of all the hazard calculations before launching anything, exports each combination as soon as its simulations are finished and ends with a summary of the simulations that did not succeed.

Steps 01c and 10 call OpenQuake Engine as an external program (`oq engine --run ...`, `--export-outputs`); `oq` is found automatically or set in `config/paths.py`.
