# Real building databases

The real building databases are not public: they are available on reasonable request to federico.ugolini@unitn.it, after authorisation. The files received are copied into this folder; everything except this README is ignored by Git (see `.gitignore`) and is used when `EXPOSURE_SOURCE = "real"` in `config/paths.py`.

Expected files (one shapefile per folder, with the same name as the folder):

- `LOD0_SLucia_Buildings`: buildings existing in 1976 (LoD0), read by step 03
- `LOD1_Riva_1976`: detailed survey of the historic centre of Riva del Garda (LoD1), read by step 03 for the LoD1 scenarios
- `LOD0_2023_Buildings`: current buildings (LoD0), result of the data fusion and of the manual corrections; it is the input of `tools/randomize_building_positions_LOD0.ipynb`

Sources of the data fusion (step 00 only):

- `Poligoni_OSM` (EPSG:4326), `Microsoft_footprints_processed` (EPSG:32633, fields `height` and `plan_error`) and `Catasto_geometrico` (EPSG:25832, fields `PT_TYPE`, `PT_CODE`, `PT_CCAT`, `PT_FABB`, `PT_PUB`): building footprints
- `DSM_extractions/QU1`, `QU2`, ... (`QU1_DSM_layer.tif`, ...) and `DTM_extractions/QU1`, `QU2`, ... (`QU1_DTM_layer.tif`, ...): DSM and DTM rasters (to be added)
- `RAW_Data_Fusion`: output of step 00 (`RAW_Data_Fusion.shp`); it is corrected by hand in QGIS and the corrected layer is saved with another name

Without these data use the example database (`../example/`): the workflow is the same from step 03 onwards.
