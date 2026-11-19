"""01c: runs the three hazard calculations with OpenQuake (scenarios Microzonation, Vs30 and STIFF_Soil) and saves the calculation ids.

For each scenario it runs "oq engine --run job.ini" in its folder (data_folder\\<scenario>\\job.ini), shows the log of
OpenQuake and reads the calculation id from it (each log line has the form "[date time #id LEVEL] message"). The id is the one to be
passed to "--hc" in the risk calculations (notebook 10, variable "hazard"). If a job.ini cites a file that does not exist (for example
the site model, which is created with 01a and 01b), OpenQuake stops with an error and the scenario is reported as not completed.

Output: "Hazard_calculation_ids.csv" in "data_folder", with one row per scenario (scenario, calc_id, engine_version, date).
If the file already exists, the rows of the scenarios that are not re-run stay where they are and those of the re-run scenarios
are replaced: to re-run only some scenarios it is enough to remove the others from the list "scenarios". The file is updated after
each scenario, so the ids already obtained are kept even if a later scenario fails.
"""
import os
import re
import subprocess
import sys
import threading
from datetime import datetime

import pandas as pd

# Repository root (this script is in "pipeline/"): the paths are defined in config/paths.py
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from config.paths import HAZARD_DIR, OQ_EXE

# ---------------------------------------------------------------- Paths
data_folder = HAZARD_DIR       # scenario folders (each with its job.ini) and file with the ids
job_name = "job.ini"
output_name = "Hazard_calculation_ids.csv"

# Path to the OpenQuake executable (found automatically, or set in config/paths.py)
oq_exe_path = OQ_EXE

# ---------------------------------------------------------------- Hazard scenarios (subfolders of data_folder)
scenarios = ["Microzonation", "Vs30", "STIFF_Soil"]       # cMZ, pMZ, nMZ


def show_log(pipe, log_lines):
    """Shows the OpenQuake log line by line and keeps it in 'log_lines'"""
    for log_line in pipe:
        print(log_line, end="", flush=True)
        log_lines.append(log_line)


if __name__ == "__main__":
    if not os.path.exists(oq_exe_path):
        sys.exit(f"Error: the OpenQuake executable {oq_exe_path} does not exist: install OpenQuake Engine or set OQ_EXE in config/paths.py.")

    ids_path = os.path.join(data_folder, output_name)
    if os.path.exists(ids_path):
        ids = pd.read_csv(ids_path, index_col="scenario")       # the scenarios that are not re-run stay where they are
    else:
        ids = pd.DataFrame(columns=["calc_id", "engine_version", "date"])

    print(f"Starting {len(scenarios)} hazard calculations...")
    not_completed = []

    # Run the calculations
    for scenario in scenarios:
        folder_path = os.path.join(data_folder, scenario)
        job_file = os.path.join(folder_path, job_name)

        # Check that the job.ini file exists
        if not os.path.exists(job_file):
            print(f"Warning: File {job_name} not found in {folder_path}. Skipping this scenario.")
            not_completed.append(scenario)
            continue

        print(f"Running scenario {scenario} ...")
        start = datetime.now()

        # Command to run OpenQuake
        command = [
            #"&" must not be used in the Command Prompt. It is used only in PowerShell
            oq_exe_path,
            "engine",
            "--run",
            job_name
        ]

        # Run the command in the scenario directory (the OpenQuake log goes to stderr)
        log_lines = []
        process = subprocess.Popen(command, cwd=folder_path, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
                                    stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace")
        reader = threading.Thread(target=show_log, args=(process.stdout, log_lines), daemon=True)
        reader.start()
        process.wait()
        reader.join(timeout=2)         # if a process started by OpenQuake (the DbServer) keeps the pipe open, the reader does not terminate: there is no need to wait for it
        log = "".join(log_lines)

        if process.returncode != 0:
            print(f"Error while running the command in {folder_path}: exit code {process.returncode}")
            not_completed.append(scenario)
            continue

        # calculation id and OpenQuake version, from the log lines
        calc_id = re.search(r"\[[^\]]*?#(\d+)", log)                # "[2026-11-08 12:34:56 #3571 INFO] ..."
        version = re.search(r"Using engine version (\S+)", log)
        if calc_id is None:
            print(f"Error: calculation finished but id not found in the log. Look for it with \"oq engine --lhc\" (the last one of the list) and add it by hand to {output_name}.")
            not_completed.append(scenario)
            continue

        ids.loc[scenario] = [int(calc_id.group(1)), version.group(1) if version else "", datetime.now().strftime("%Y-%m-%d %H:%M:%S")]
        ids.rename_axis("scenario").to_csv(ids_path)             # updated after each scenario
        duration = str(datetime.now() - start).split(".")[0]
        print(f"Scenario {scenario}: calculation id {calc_id.group(1)} (OpenQuake {version.group(1) if version else 'version not found'}, duration {duration})")

    print(f"\nIds of the hazard calculations, saved in {ids_path}:")
    print(ids.rename_axis("scenario").to_string())
    if not_completed:
        print(f"\nScenarios not completed: {', '.join(not_completed)}")
        sys.exit(1)
