%% m12_goodness_of_fit.m
%
% Computes the goodness of fit (GoF) between the OpenQuake Scenario Damage
% Calculator results and the observed 1976 Santa Lucia earthquake benchmark
% (Riva del Garda, post-event reconnaissance reports).
%
% The code is run ONCE for all the combinations of hazard scenario
% (HAZARD_SCENARIOS) and exposure scenario (EXPOSURE_SCENARIOS) listed in the
% user settings, which can be shortened. A combination without the input file
% is skipped, an error in one combination does not stop the others, and a
% summary of the run is printed at the end.
%
% The only GoF indicator is the normalized residual (z-score), computed with
% the model's own standard deviation for each damage state (DS0-DS5) and for
% the loss ratio:
%     z = (predicted mean - observed) / predicted standard deviation
% together with the root mean square of the six damage-state z-scores
% (RMS_z_score).
%
% INPUT
%   summary_stats.csv (written by m11), expected at:
%       <base_path>\<hazard_scenario>\<exposure_scenario>\results_UQ\summary_stats.csv
%   with rows (variable,mean,std):
%       no_damage, slight, discrete, moderate, extensive, collapse,
%       losses, loss_ratio
%   (no_damage..collapse are DS0..DS5 building COUNTS, mean and std
%    across the Monte Carlo ground-motion-field realizations)
%
% OUTPUT
%   goodness_of_fit.csv, written to:
%       <base_path>\<hazard_scenario>\<exposure_scenario>\results_UQ\goodness_of_fit.csv
%
% -------------------------------------------------------------------

clear; clc;

%% ------------------- USER SETTINGS -------------------------------

% Root folder containing all scenarios
% Working folder of the pipeline: results/<RESULTS_SOURCE> inside the repository (see config/paths.py)
RESULTS_SOURCE = "example";    % "example" (example data) or "paper" (real data): must match EXPOSURE_SOURCE in config/paths.py
this_file = mfilename('fullpath');
if isempty(this_file)             % code run line by line: the current folder must be the folder of this script
    this_file = fullfile(pwd, 'm12_goodness_of_fit');
end
REPO_ROOT = fileparts(fileparts(fileparts(this_file)));      % this script is in <repository>/analysis/matlab
base_path = fullfile(REPO_ROOT, "results", RESULTS_SOURCE, "Damage_Scenario_Calculator_SDC", "SantaLucia_1976");

% Hazard scenario folder names to process (all the combinations with the
% exposure scenarios are run; shorten the list to process only some of them):
%   "Microzonation"   -> cMZ (complete microzonation)
%   "Vs30"            -> pMZ (partial microzonation)
%   "STIFF_Soil"      -> nMZ (reference stiff-soil condition)
HAZARD_SCENARIOS = ["Microzonation", "Vs30", "STIFF_Soil"];

% Exposure scenario folder names to process (the only two possible ones):
%   "Riva_LoD0" -> coarse exposure model, whole Riva del Garda municipality
%   "Riva_LoD1" -> refined exposure model (targeted refinement of LoD#0),
%                  still whole Riva del Garda municipality, so the same
%                  observed benchmark (Table 4) applies
EXPOSURE_SCENARIOS = ["Riva_LoD0", "Riva_LoD1"];

% --- Observed benchmark (1976 Santa Lucia earthquake, Riva del Garda) ---
% Source: post-event reconnaissance reports (manuscript Table 4).
% Edit these values if comparing against a different observed benchmark
% (e.g. a different municipality or exposure subset).
N_obs           = 2081;                 % total building stock (Table 1, Riva del Garda, 1976)
obs_DS1_DS4     = [200, 120, 60, 35];   % observed counts: DS1, DS2, DS3, DS4
obs_DS5         = 0;                    % DS5 not reported in reconnaissance data
obs_loss_ratio  = 0.036;                % observed direct economic loss ratio (Table 4, 3.6%)

%% ------------------- MAIN -----------------------------------------
% all the combinations of hazard and exposure scenarios

all_results = run_all_scenarios(HAZARD_SCENARIOS, EXPOSURE_SCENARIOS, base_path, ...
    N_obs, obs_DS1_DS4, obs_DS5, obs_loss_ratio); %#ok<NASGU>


%% ====================================================================
%  LOCAL FUNCTIONS
%  ====================================================================

function all_results = run_all_scenarios(hazard_scenarios, exposure_scenarios, base_path, ...
        N_obs, obs_DS1_DS4, obs_DS5, obs_loss_ratio)
% Goodness of fit of all the combinations of hazard scenario and exposure
% scenario. A combination without summary_stats.csv (written by m11) is
% skipped; an error in one combination does not stop the others. A summary
% is printed at the end.
    all_results = containers.Map();
    summary_lines = {};
    for i = 1:numel(hazard_scenarios)
        for j = 1:numel(exposure_scenarios)
            hazard_scenario = char(hazard_scenarios(i));
            exposure_scenario = char(exposure_scenarios(j));
            label = sprintf('%s / %s', hazard_scenario, exposure_scenario);
            input_file = fullfile(base_path, hazard_scenario, exposure_scenario, "results_UQ", "summary_stats.csv");
            if ~isfile(input_file)
                fprintf('[WARNING] File not found, skipping: %s\n', input_file);
                summary_lines{end+1} = sprintf('  %-26s skipped (summary_stats.csv not found, run m11 first)', label); %#ok<AGROW>
                continue;
            end
            try
                all_results(sprintf('%s_%s', hazard_scenario, exposure_scenario)) = goodness_of_fit( ...
                    hazard_scenario, exposure_scenario, base_path, N_obs, obs_DS1_DS4, obs_DS5, obs_loss_ratio);
                summary_lines{end+1} = sprintf('  %-26s done', label); %#ok<AGROW>
            catch ME
                fprintf('[ERROR] %s: %s\n', label, ME.message);
                summary_lines{end+1} = sprintf('  %-26s FAILED: %s', label, ME.message); %#ok<AGROW>
            end
        end
    end
    fprintf('\n%s\nSummary of the run\n%s\n', repmat('=', 1, 70), repmat('=', 1, 70));
    fprintf('%s\n', summary_lines{:});
end


function res = goodness_of_fit(hazard_scenario, exposure_scenario, base_path, ...
        N_obs, obs_DS1_DS4, obs_DS5, obs_loss_ratio)
% Goodness of fit of one combination of hazard scenario and exposure
% scenario: reads results_UQ/summary_stats.csv, compares it with the observed
% benchmark and writes results_UQ/goodness_of_fit.csv.

    % ------------------- BUILD PATHS -------------------------------------

    results_folder = fullfile(base_path, hazard_scenario, exposure_scenario, "results_UQ");
    input_file     = fullfile(results_folder, "summary_stats.csv");
    output_file    = fullfile(results_folder, "goodness_of_fit.csv");

    if ~isfile(input_file)
        error("File not found:\n%s\nCheck base_path / hazard_scenario / exposure_scenario.", input_file);
    end

    fprintf("Reading: %s\n", input_file);

    % ------------------- READ PREDICTED DATA ------------------------------

    T = readtable(input_file, "TextType", "string");

    % Damage-state variable names as they appear in summary_stats.csv,
    % in DS0->DS5 order
    ds_names_file = ["no_damage", "slight", "discrete", "moderate", "extensive", "collapse"];
    ds_labels     = ["DS0", "DS1", "DS2", "DS3", "DS4", "DS5"];
    n_ds          = numel(ds_names_file);

    pred_mean_counts = zeros(1, n_ds);
    pred_std_counts  = zeros(1, n_ds);

    for i = 1:n_ds
        row = T(T.variable == ds_names_file(i), :);
        if isempty(row)
            error("Variable '%s' not found in %s", ds_names_file(i), input_file);
        end
        pred_mean_counts(i) = row.mean(1);
        pred_std_counts(i)  = row.std(1);
    end

    % Loss ratio (mean and std across realizations)
    loss_row       = T(T.variable == "loss_ratio", :);
    pred_loss_mean = loss_row.mean(1);
    pred_loss_std  = loss_row.std(1);

    N_model = sum(pred_mean_counts);   % total predicted buildings (sanity check)
    fprintf("Total predicted buildings (sum of DS mean counts) = %.2f\n", N_model);
    fprintf("Total observed buildings (N_obs, user-set)         = %d\n", N_obs);

    if abs(N_model - N_obs) / N_obs > 0.05
        warning("Predicted total (%.1f) differs from N_obs (%d) by more than 5%%. " + ...
                "This script is only valid for 'Riva_LoD0' and 'Riva_LoD1' " + ...
                "(whole Riva del Garda municipality, matching Table 1/Table 4). " + ...
                "It is NOT valid for other exposure subsets.", ...
                N_model, N_obs);
    end

    pred_mean_pct = pred_mean_counts ./ N_model * 100;
    pred_std_pct  = pred_std_counts  ./ N_model * 100;

    % ------------------- BUILD OBSERVED VECTOR ----------------------------

    obs_counts    = zeros(1, n_ds);
    obs_counts(1) = N_obs - sum(obs_DS1_DS4) - obs_DS5;   % DS0 = remainder
    obs_counts(2:5) = obs_DS1_DS4;                        % DS1-DS4
    obs_counts(6) = obs_DS5;                              % DS5

    if obs_counts(1) < 0
        error("Observed DS0 count is negative - check N_obs and obs_DS1_DS4.");
    end

    obs_pct = obs_counts ./ N_obs * 100;

    % ------------------- NORMALIZED RESIDUAL (Z-SCORE) --------------------

    diff_pct = pred_mean_pct - obs_pct;       % residual, percentage points
    z_ds     = diff_pct ./ pred_std_pct;      % z-score of each damage state
    RMS_z    = sqrt(mean(z_ds.^2));           % root mean square of the z-scores DS0-DS5

    % ------------------- LOSS RATIO COMPARISON -----------------------------

    loss_diff_pp = (pred_loss_mean - obs_loss_ratio) * 100;   % percentage points
    z_loss       = (pred_loss_mean - obs_loss_ratio) / pred_loss_std;

    % ------------------- DISPLAY SUMMARY -----------------------------------

    fprintf("\n===== Goodness-of-fit summary: %s / %s =====\n", hazard_scenario, exposure_scenario);
    fprintf("%-18s %10s %10s %10s %10s %10s\n", "DS", "Obs %", "Pred %", "Pred std%", "diff(pp)", "z-score");
    for i = 1:n_ds
        fprintf("%-18s %10.2f %10.2f %10.2f %10.2f %10.2f\n", ...
            ds_labels(i), obs_pct(i), pred_mean_pct(i), pred_std_pct(i), diff_pct(i), z_ds(i));
    end
    fprintf("\nRMS z-score (DS0-DS5) = %.3f\n", RMS_z);
    fprintf("\nLoss ratio - predicted = %.4f +/- %.4f, observed = %.4f\n", pred_loss_mean, pred_loss_std, obs_loss_ratio);
    fprintf("Loss ratio - diff = %.2f pct points, z-score = %.3f\n", loss_diff_pp, z_loss);

    % ------------------- WRITE OUTPUT CSV -----------------------------------

    % --- Table 1: per-damage-state comparison ---
    DS_table = table(ds_labels', obs_pct', pred_mean_pct', pred_std_pct', diff_pct', z_ds', ...
        'VariableNames', {'DS','Observed_pct','Predicted_mean_pct','Predicted_std_pct', ...
                           'Diff_pct_points','Z_score'});

    % --- Table 2: summary metrics (single rows, written below the DS table) ---
    summary_names  = {'RMS_z_score'; ...
                       'Pred_loss_ratio_mean'; 'Pred_loss_ratio_std'; 'Obs_loss_ratio'; ...
                       'Loss_diff_pct_points'; 'Loss_z_score'; ...
                       'N_model_total_buildings'; 'N_obs_total_buildings'};
    summary_values = [RMS_z; ...
                       pred_loss_mean; pred_loss_std; obs_loss_ratio; ...
                       loss_diff_pp; z_loss; ...
                       N_model; N_obs];
    Summary_table = table(summary_names, summary_values, 'VariableNames', {'Metric','Value'});

    % Ensure results folder exists (it should, since input file was read from it)
    if ~isfolder(results_folder)
        mkdir(results_folder);
    end

    % Write DS-level comparison first, then append summary metrics below,
    % separated by a blank row, so everything lives in one CSV.
    writetable(DS_table, output_file);

    fid = fopen(output_file, 'a');
    fprintf(fid, "\n");
    fclose(fid);

    writetable(Summary_table, output_file, 'WriteMode', 'append');

    fprintf("\nResults written to:\n%s\n", output_file);

    res = struct('z_ds', z_ds, 'RMS_z', RMS_z, 'z_loss', z_loss);
end
