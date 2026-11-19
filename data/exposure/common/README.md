# Data common to the real and the example database

- `Comuni/`: boundaries of the municipalities (EPSG:32632, field `COMUNE`); step 03 uses them to assign the municipality to each building
- `Comuni_reshaped/`: five of the six municipalities of `Comuni` (not Ronzo-Chienis), with the areas resized so that the relocated buildings of the example database stay, as far as possible, inside the valley; read by the codes in `tools/`
- `R_Stations_Voronoi/`: Voronoi cells of the stations of Riva del Garda with `vs30`, `vs30Type`, `ampcode` and `siteclass`; the codes in `tools/` use them to recompute the soil attributes of the relocated buildings
- `Voronoi_cluster_attributes/`: Voronoi cells of the stations (EPSG:3857) with the cluster (`Nome`: GREEN, BLU or RED), the fundamental period `T_fondam` and the fundamental frequency `f0`; step 03 reads `f0` for the resonance check. The columns `T0.1-0.45`, `T0.45-0.75`, `T0.75-1.1` and `T1.1-2.5` are not read by the code
- `Stazioni_R0xx_complete/`: the stations from which `R_Stations_Voronoi` was drawn, with the same attributes (provenance only: no code reads it)
