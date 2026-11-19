# tools

They are used only by the authors, who have the real data: they create the example building database in `data/exposure/example/`.

1. `randomize_building_positions_LOD0.ipynb` moves every building of the LoD0 database (`LOD0_2023_Buildings`) to a random position inside its own municipality; shape, area and attributes remain the real ones.
2. `randomize_building_positions_LOD1.ipynb`, run after the previous one, moves the LoD1 buildings to random positions inside the polygon of the historic centre of Riva del Garda, without overlapping the LoD0 buildings that remain in the scenario. If the first notebook is run again (for example with another seed), this one has to be run again too.

Seed and parameters are in the first code cell of each notebook: the same seed always gives the same result. The tools read the real databases from `data/exposure/real/` and the layers `Comuni`, `Comuni_reshaped` and `R_Stations_Voronoi` of `data/exposure/common/`.

The attribute `Position` (adjacency with other buildings, used in the taxonomy as BP1, BP2, BP3 and BPD) is treated differently by the two tools. The first keeps the real value of every building. The second recomputes it for the LoD1 buildings from the contacts between the buildings after the move (`recompute_Position = True`, in which case all of them become detached) or keeps the real value (`recompute_Position = False`).
