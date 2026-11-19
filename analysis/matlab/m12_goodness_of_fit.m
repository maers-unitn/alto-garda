%% m12_goodness_of_fit.m
%
% Computes goodness-of-fit (GoF) metrics comparing a single OpenQuake
% Scenario Damage Calculator output against the observed 1976 Santa
% Lucia earthquake benchmark (Riva del Garda, post-event reconnaissance
% reports).
%
% Three GoF options are computed for the damage-state (DS0-DS5)
% distribution, plus a normalized comparison for the loss ratio:
%   Option A - RMSE / MAE on damage-state percentages
%   Option B - Normalized residual (z-score) using the model's own std
%   Option C - Chi-square goodness-of-fit test (DS4+DS5 merged to avoid
%              low expected-count bins)
%
% INPUT
%   summary_stats.csv, expected at:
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
% Requires the Statistics and Machine Learning Toolbox (chi2cdf, chi2inv).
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

% Choose ONE hazard scenario folder name:
%   "Microzonation"   -> cMZ (complete microzonation)
%   "Vs30"            -> pMZ (partial microzonation)
%   "STIFF_Soil"      -> nMZ (reference stiff-soil condition)
hazard_scenario = "STIFF_Soil";

% Choose the exposure scenario folder name:
%   "Riva_LoD0" -> coarse exposure model, whole Riva del Garda municipality
%   "Riva_LoD1" -> refined exposure model (targeted refinement of LoD#0),
%                  still whole Riva del Garda municipality, so the same
%                  observed benchmark (Table 4) applies
exposure_scenario = "Riva_LoD0";

% --- Observed benchmark (1976 Santa Lucia earthquake, Riva del Garda) ---
% Source: post-event reconnaissance reports (manuscript Table 4).
% Edit these values if comparing against a different observed benchmark
% (e.g. a different municipality or exposure subset).
N_obs           = 2081;                 % total building stock (Table 1, Riva del Garda, 1976)
obs_DS1_DS4     = [200, 120, 60, 35];   % observed counts: DS1, DS2, DS3, DS4
obs_DS5         = 0;                    % DS5 not reported in reconnaissance data
obs_loss_ratio  = 0.036;                % observed direct economic loss ratio (Table 4, 3.6%)

%% ------------------- BUILD PATHS -----------------------------------

results_folder = fullfile(base_path, hazard_scenario, exposure_scenario, "results_UQ");
input_file     = fullfile(results_folder, "summary_stats.csv");
output_file    = fullfile(results_folder, "goodness_of_fit.csv");

if ~isfile(input_file)
    error("File not found:\n%s\nCheck base_path / hazard_scenario / exposure_scenario.", input_file);
end

fprintf("Reading: %s\n", input_file);

%% ------------------- READ PREDICTED DATA ----------------------------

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

%% ------------------- BUILD OBSERVED VECTOR --------------------------

obs_counts    = zeros(1, n_ds);
obs_counts(1) = N_obs - sum(obs_DS1_DS4) - obs_DS5;   % DS0 = remainder
obs_counts(2:5) = obs_DS1_DS4;                        % DS1-DS4
obs_counts(6) = obs_DS5;                              % DS5

if obs_counts(1) < 0
    error("Observed DS0 count is negative — check N_obs and obs_DS1_DS4.");
end

obs_pct = obs_counts ./ N_obs * 100;

%% ------------------- OPTION A: RMSE / MAE ----------------------------

diff_pct = pred_mean_pct - obs_pct;
RMSE     = sqrt(mean(diff_pct.^2));
MAE      = mean(abs(diff_pct));

%% ------------------- OPTION B: NORMALIZED RESIDUAL (Z-SCORE) --------

z_ds     = diff_pct ./ pred_std_pct;
RMS_z    = sqrt(mean(z_ds.^2));

%% ------------------- OPTION C: CHI-SQUARE (DS4+DS5 MERGED) ----------

expected_counts = pred_mean_pct / 100 * N_obs;

% merge DS4 and DS5 (index 5 and 6) to avoid low expected-count bins
obs_merged = [obs_counts(1:4), obs_counts(5) + obs_counts(6)];
exp_merged = [expected_counts(1:4), expected_counts(5) + expected_counts(6)];

chi_terms = (obs_merged - exp_merged).^2 ./ exp_merged;
chi2_stat = sum(chi_terms);
dof       = numel(obs_merged) - 1;

p_value   = 1 - chi2cdf(chi2_stat, dof);
chi2_crit = chi2inv(0.95, dof);

reject_H0 = chi2_stat > chi2_crit;   % true = distributions differ significantly (alpha=0.05)

%% ------------------- LOSS RATIO COMPARISON ---------------------------

loss_diff_pp = (pred_loss_mean - obs_loss_ratio) * 100;   % percentage points
z_loss       = (pred_loss_mean - obs_loss_ratio) / pred_loss_std;

%% ------------------- DISPLAY SUMMARY ---------------------------------

fprintf("\n===== Goodness-of-fit summary: %s / %s =====\n", hazard_scenario, exposure_scenario);
fprintf("%-18s %10s %10s %10s %10s %10s\n", "DS", "Obs %", "Pred %", "Pred std%", "diff(pp)", "z-score");
for i = 1:n_ds
    fprintf("%-18s %10.2f %10.2f %10.2f %10.2f %10.2f\n", ...
        ds_labels(i), obs_pct(i), pred_mean_pct(i), pred_std_pct(i), diff_pct(i), z_ds(i));
end
fprintf("\nOption A - RMSE = %.3f pct points, MAE = %.3f pct points\n", RMSE, MAE);
fprintf("Option B - RMS z-score = %.3f\n", RMS_z);
fprintf("Option C - chi2 = %.3f, dof = %d, chi2_crit(0.05) = %.3f, p = %.5f -> reject H0 at 5%%: %d\n", ...
    chi2_stat, dof, chi2_crit, p_value, reject_H0);
fprintf("\nLoss ratio - predicted = %.4f +/- %.4f, observed = %.4f\n", pred_loss_mean, pred_loss_std, obs_loss_ratio);
fprintf("Loss ratio - diff = %.2f pct points, z-score = %.3f\n", loss_diff_pp, z_loss);

%% ------------------- WRITE OUTPUT CSV ---------------------------------

% --- Table 1: per-damage-state comparison ---
DS_table = table(ds_labels', obs_pct', pred_mean_pct', pred_std_pct', diff_pct', z_ds', ...
    'VariableNames', {'DS','Observed_pct','Predicted_mean_pct','Predicted_std_pct', ...
                       'Diff_pct_points','Z_score'});

% --- Table 2: summary metrics (single rows, written below the DS table) ---
summary_names  = {'RMSE_pct_points'; 'MAE_pct_points'; 'RMS_z_score'; ...
                   'Chi2_stat'; 'Chi2_dof'; 'Chi2_crit_alpha05'; 'Chi2_p_value'; 'Reject_H0_alpha05'; ...
                   'Pred_loss_ratio_mean'; 'Pred_loss_ratio_std'; 'Obs_loss_ratio'; ...
                   'Loss_diff_pct_points'; 'Loss_z_score'; ...
                   'N_model_total_buildings'; 'N_obs_total_buildings'};
summary_values = [RMSE; MAE; RMS_z; ...
                   chi2_stat; dof; chi2_crit; p_value; reject_H0; ...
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
