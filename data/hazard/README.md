# Hazard

One folder per scenario. Each `job.ini` cites with relative paths the rupture model, the GMPE logic tree, the site model and the amplification table, so every folder is self-contained and is run as it is (`oq engine --run job.ini`, step 01c).

| Folder | Scenario | Site model | Files |
|---|---|---|---|
| `Microzonation/` | cMZ, complete microzonation | grid of 200 m with the amplification code of the TN stations (01a) | `job.ini`, `gmpe.xml`, `SL_Rupture_Model.xml`, `Site_Model_Microzonation.csv`, `FA_Station.csv` |
| `Vs30/` | pMZ, partial microzonation | grid of 200 m with the Vs30 of the MASW points (01b) | `job.ini`, `gmpe.xml`, `SL_Rupture_Model.xml`, `Site_Model_Vs30.csv`, `amplification.csv` |
| `STIFF_Soil/` | nMZ, no site characterisation | reference Vs30 of 800 m/s, written in the `job.ini` | `job.ini`, `gmpe.xml`, `SL_Rupture_Model.xml` |

`input/` contains the data from which 01a and 01b build the site models: `MASW` (MASW points) and `MASW_Voronoi_correct` (their Voronoi polygons) for pMZ, `Stazioni_TNxx_complete` (TN stations) and `TN_Stations_Voronoi_correct` (their Voronoi polygons) for cMZ. The polygons were drawn in QGIS and their borders corrected by hand. Outside the polygons, i.e. outside the zone investigated by the microzonation, the site models assume rock (amplification code `O`, no amplification); in pMZ and nMZ its Vs30 is the representative value of 800 m/s.

`Microzonation/` also contains `FA_Station_sigma.csv` (the same table with the sigma of the amplification, not cited by the `job.ini`) and `FA_sigma_reading_table.csv` (how the sigma were read).

## Settings common to the three scenarios

The three `job.ini` use the same GMPE weights (0.5 / 0.5 for Lanzano et al. 2019 and Cauzzi et al. 2014), the same hypocentre depth (6 km) and the same list of intensity measures (PGA and SA from 0.1 s to 2.0 s, including SA(0.25)).

They differ only in the site conditions and in `rupture_mesh_spacing`, which is 1.0 in `Microzonation` and `Vs30` and 2.0 in `STIFF_Soil`.
