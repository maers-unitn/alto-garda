"""Paths of the repository.

Every notebook and script of the pipeline imports its paths from here, so the repository works wherever the zip file
is extracted: all the paths are relative to the folder that contains this "config" folder, and nothing has to be edited.

Only two things can be set here:
  - EXPOSURE_SOURCE: which building database is used ("example" or "real");
  - OQ_EXE: the OpenQuake executable, only if it is not found automatically.

After changing this file, restart the kernel of the notebooks that are already open.
"""
import os
import shutil

# ---------------------------------------------------------------- Building database
# "example": randomly relocated buildings, included in the repository (data/exposure/example)
# "real":    the real databases, available on request: copy them into data/exposure/real (see its README)
EXPOSURE_SOURCE = "example"

# ---------------------------------------------------------------- Folders of the repository
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA_DIR = os.path.join(ROOT, "data")

HAZARD_DIR = os.path.join(DATA_DIR, "hazard")                          # one folder per hazard scenario (job.ini, site model, ...)
HAZARD_INPUT_DIR = os.path.join(HAZARD_DIR, "input")                   # MASW points, TN stations and their Voronoi cells

EXPOSURE_REAL_DIR = os.path.join(DATA_DIR, "exposure", "real")         # real building databases (on request)
EXPOSURE_EXAMPLE_DIR = os.path.join(DATA_DIR, "exposure", "example")   # example building databases (random positions)
EXPOSURE_COMMON_DIR = os.path.join(DATA_DIR, "exposure", "common")     # municipalities and Voronoi cells, the same for both

if EXPOSURE_SOURCE == "example":
    EXPOSURE_DIR = EXPOSURE_EXAMPLE_DIR
    LOD0_BUILDINGS = os.path.join(EXPOSURE_DIR, "LOD0_Randomized_Example", "LOD0_Randomized_Example.shp")
    LOD1_BUILDINGS = os.path.join(EXPOSURE_DIR, "LOD1_Randomized_Example", "LOD1_Randomized_Example.shp")
    RESULTS_DIR = os.path.join(ROOT, "results", "example")
elif EXPOSURE_SOURCE == "real":
    EXPOSURE_DIR = EXPOSURE_REAL_DIR
    LOD0_BUILDINGS = os.path.join(EXPOSURE_DIR, "LOD0_SLucia_Buildings", "LOD0_SLucia_Buildings.shp")
    LOD1_BUILDINGS = os.path.join(EXPOSURE_DIR, "LOD1_Riva_1976", "LOD1_Riva_1976.shp")
    RESULTS_DIR = os.path.join(ROOT, "results", "paper")
else:
    raise ValueError(f'EXPOSURE_SOURCE must be "example" or "real", not "{EXPOSURE_SOURCE}"')

# ---------------------------------------------------------------- Working folder
# RESULTS_DIR is where the pipeline writes everything it generates: the folders of the OpenQuake runs
# (Damage_Scenario_Calculator_SDC/SantaLucia_1976/<hazard>/<exposure>/INPUT_Branch*/...), the occupancy table and the outputs of the analysis.
# The example and the real database have separate working folders, so that one never overwrites the other.

# ---------------------------------------------------------------- OpenQuake Engine (installed separately)
# "oq" is found automatically if it is on the PATH or, on Windows, in the default folder of the OpenQuake installer.
# Otherwise write its full path here, for example OQ_EXE = r"D:\OpenQuake Engine\python3\Scripts\oq.exe".
OQ_EXE = shutil.which("oq") or os.path.expandvars(r"%LOCALAPPDATA%\Programs\OpenQuake Engine\python3\Scripts\oq.exe")
