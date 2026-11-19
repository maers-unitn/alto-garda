%% m11 - Forward Uncertainty Propagation and Quantification
%  ================================================================
%  Santa Lucia earthquake (1976) - Damage Scenario Calculator
%
%  This script:
%  1. Navigates the folder structure of a logic tree
%     (8 fragility branches -> N sub-simulations per branch -> output files)
%  2. Reads the "risk_by_event_K.csv" files (K = progressive OpenQuake number)
%  3. Adds the columns "no_damage" and "loss_ratio"
%  4. Propagates the uncertainty with a weighted mean over the fragility branches
%     (each row = one hazard realization of a given exposure model)
%  5. Computes the weighted mean and standard deviation of the damage states,
%     losses and loss ratio
%  6. Plots the resulting distributions (damage states and losses)
%
%  The code is run ONCE for all the combinations of hazard scenario
%  (HAZARD_SCENARIOS) and exposure scenario (EXPOSURE_SCENARIOS) listed in the
%  configuration, which can be shortened. A combination whose folder does not
%  exist is skipped, an error in one combination does not stop the others, and
%  a summary of the run is printed at the end. Output of each combination:
%  <BASE_PATH>/<hazard scenario>/<exposure scenario>/results_UQ

clear; clc; close all;

%% ------------------------------------------------------------------
%  CONFIGURATION
%  ------------------------------------------------------------------

% Working folder of the pipeline: results/<RESULTS_SOURCE> inside the repository (see config/paths.py)
RESULTS_SOURCE = 'example';    % 'example' (example data) or 'paper' (real data): must match EXPOSURE_SOURCE in config/paths.py
this_file = mfilename('fullpath');
if isempty(this_file)             % code run line by line: the current folder must be the folder of this script
    this_file = fullfile(pwd, 'm11_uncertainty_propagation');
end
REPO_ROOT = fileparts(fileparts(fileparts(this_file)));      % this script is in <repository>/analysis/matlab
BASE_PATH = fullfile(REPO_ROOT, 'results', RESULTS_SOURCE, 'Damage_Scenario_Calculator_SDC', 'SantaLucia_1976');

% Hazard and exposure scenarios to process: all the combinations are run (shorten the lists to process only some of them)
HAZARD_SCENARIOS = {'Microzonation', 'Vs30', 'STIFF_Soil'};
EXPOSURE_SCENARIOS = {'All_LoD0', 'All_LoD1', 'HC_LoD0', 'HC_LoD1', 'Riva_LoD0', 'Riva_LoD1'};

% The lists have two sets of values: those of the real data and those of the example data (data/exposure/example).
% The set that corresponds to RESULTS_SOURCE is activated ('paper' = real data, 'example' = example data).
if strcmp(RESULTS_SOURCE, 'paper')

    % REAL data
    % Total number of buildings of each building stock
    TOTAL_BUILDINGS = containers.Map( ...
        {'All_LoD0', 'All_LoD1', 'HC_LoD0', 'HC_LoD1', 'Riva_LoD0', 'Riva_LoD1'}, ...
        {5608,     5608 - 214 + 273,     214,     273,      2082,     2082 - 214 + 273});   % 2141

    % Total monetary value of the building stock (for the loss ratio)
    TOTAL_VALUE = containers.Map( ...
        {'All_LoD0',    'All_LoD1',    'HC_LoD0',       'HC_LoD1',      'Riva_LoD0',   'Riva_LoD1'}, ...
        {3.36e9,   3.31e9,   257158541.6,   205164861.6,   1487484327.2,  1.44e9});

elseif strcmp(RESULTS_SOURCE, 'example')

    % EXAMPLE data
    % Total number of buildings of each building stock (those of data/exposure/example/expected_counts.csv: the buildings of the example
    % are always the same, since the random seed of the tools is fixed, and so is their number)
    TOTAL_BUILDINGS = containers.Map( ...
        {'All_LoD0', 'All_LoD1', 'HC_LoD0', 'HC_LoD1', 'Riva_LoD0', 'Riva_LoD1'}, ...
        {5609,     5609 - 20 + 274,     20,     274,      2082,     2082 - 20 + 274});   % 5863, 2336

    % Total monetary value of the building stock (for the loss ratio): sum of area x structural unit cost of the buildings, mean of the
    % 160 exposure models of step 06 (8 branches x 20 runs, seed 12345); it stays the same as long as the seeds do not change
    TOTAL_VALUE = containers.Map( ...
        {'All_LoD0', 'All_LoD1', 'HC_LoD0', 'HC_LoD1', 'Riva_LoD0', 'Riva_LoD1'}, ...
        {3356780810,   3554696080,   12777455.4,   205164918.1,   1486375183.5,   1684290453.5});

else
    error('RESULTS_SOURCE must be ''example'' or ''paper''.');
end

% Weights of the branches of the fragility logic tree (sum = 1)
BRANCH_WEIGHTS = containers.Map( ...
    {'INPUT_Branch1','INPUT_Branch2','INPUT_Branch3','INPUT_Branch4', ...
     'INPUT_Branch5','INPUT_Branch6','INPUT_Branch7','INPUT_Branch8'}, ...
    {0.20, 0.18, 0.15, 0.12, 0.12, 0.09, 0.08, 0.06});

%% ------------------------------------------------------------------
%  MAIN - all the combinations of hazard and exposure scenarios
%  ------------------------------------------------------------------

all_results = run_all_scenarios(HAZARD_SCENARIOS, EXPOSURE_SCENARIOS, BASE_PATH, ...
    TOTAL_BUILDINGS, TOTAL_VALUE, BRANCH_WEIGHTS); %#ok<NASGU>


%% ====================================================================
%  LOCAL FUNCTIONS
%  ====================================================================

function csv_path = find_risk_csv(output_folder)
% Finds the risk_by_event_K.csv file inside an OUTPUT folder
% (K is the progressive simulation number assigned by OpenQuake).
    d = dir(fullfile(output_folder, 'risk_by_event_*.csv'));
    if isempty(d)
        error('No risk_by_event_K.csv file found in: %s', output_folder);
    end
    if numel(d) > 1
        fprintf('  [WARNING] Multiple files found in %s, using: %s\n', ...
            output_folder, d(1).name);
    end
    csv_path = fullfile(d(1).folder, d(1).name);
end


function T = load_and_process_csv(csv_path, total_buildings, total_value)
% Reads the csv (skipping the initial comment row) and adds
% the columns no_damage and loss_ratio.
    T = readtable(csv_path, 'NumHeaderLines', 1);

    T.no_damage = total_buildings - ...
        (T.slight + T.discrete + T.moderate + T.extensive + T.collapse);
    T.loss_ratio = T.losses ./ total_value;

    ordered_cols = {'event_id', 'no_damage', 'slight', 'discrete', ...
        'moderate', 'extensive', 'collapse', 'losses', 'loss_ratio', 'loss_type'};
    T = T(:, ordered_cols);
end


function branch_dfs = collect_branch_data(sdc_path, total_buildings, total_value, branch_weights)
% Goes through the 8 INPUT_BranchX folders inside sdc_path and, for each,
% all the sub-simulations INPUT_BranchX_Y, reading the corresponding output
% csv. Returns a containers.Map {branch_name -> table}.
    branch_dfs = containers.Map();
    branch_names = keys(branch_weights);

    for i = 1:numel(branch_names)
        branch_name = branch_names{i};
        branch_path = fullfile(sdc_path, branch_name);

        if ~isfolder(branch_path)
            fprintf('[WARNING] Branch folder not found, skipping: %s\n', branch_path);
            continue;
        end

        d = dir(branch_path);
        d = d([d.isdir]);
        names = {d.name};
        sub_folders = names(startsWith(names, [branch_name '_']));
        sub_folders = sort(sub_folders);

        if isempty(sub_folders)
            fprintf('[WARNING] No sub-simulation found in: %s\n', branch_path);
            continue;
        end

        frames = {};
        for j = 1:numel(sub_folders)
            sub = sub_folders{j};
            input_sub_path = fullfile(branch_path, sub);

            % The output folder has the same name but with OUTPUT_ instead of INPUT_
            expected_output_name = strrep(sub, 'INPUT_', 'OUTPUT_');
            output_folder = fullfile(input_sub_path, expected_output_name);

            if ~isfolder(output_folder)
                % fallback: look for any folder that starts with OUTPUT
                dd = dir(input_sub_path);
                dd = dd([dd.isdir]);
                cand_names = {dd.name};
                cand = cand_names(startsWith(cand_names, 'OUTPUT'));
                if ~isempty(cand)
                    output_folder = fullfile(input_sub_path, cand{1});
                else
                    fprintf('  [WARNING] No OUTPUT folder in: %s, skipping.\n', input_sub_path);
                    continue;
                end
            end

            try
                csv_path = find_risk_csv(output_folder);
            catch ME
                fprintf('  [WARNING] %s\n', ME.message);
                continue;
            end

            T = load_and_process_csv(csv_path, total_buildings, total_value);
            n = height(T);
            T.branch = repmat(string(branch_name), n, 1);
            T.sub_sim = repmat(string(sub), n, 1);
            frames{end+1} = T; %#ok<AGROW>
        end

        if ~isempty(frames)
            branch_table = vertcat(frames{:});
            branch_dfs(branch_name) = branch_table;
            fprintf('Branch %s: %d sub-simulations, %d rows in total (hazard realizations).\n', ...
                branch_name, numel(sub_folders), height(branch_table));
        else
            fprintf('[WARNING] No data loaded for %s\n', branch_name);
        end
    end
end


function [combined, results] = compute_weighted_stats(branch_dfs, weights)
% Assigns to each row a weight = branch_weight / n_rows_in_branch, so
% that the sum of the weights in each branch equals the weight of the
% branch itself, and the total sum is 1. Computes the weighted mean and
% standard deviation of each variable of interest.
    branch_names = keys(branch_dfs);
    all_tables = {};

    for i = 1:numel(branch_names)
        branch_name = branch_names{i};
        T = branch_dfs(branch_name);
        n_rows = height(T);
        if n_rows == 0
            continue;
        end
        branch_weight = weights(branch_name);
        T.weight = repmat(branch_weight / n_rows, n_rows, 1);
        all_tables{end+1} = T; %#ok<AGROW>
    end

    if isempty(all_tables)
        error('No data available for the statistical computation.');
    end

    combined = vertcat(all_tables{:});

    total_weight = sum(combined.weight);
    if abs(total_weight - 1.0) > 1e-3
        fprintf(['[WARNING] The sum of the weights is %.4f instead of 1.0 ' ...
            '(data probably missing for one or more branches).\n'], total_weight);
    end

    value_cols = {'no_damage', 'slight', 'discrete', 'moderate', ...
        'extensive', 'collapse', 'losses', 'loss_ratio'};

    results = struct();
    w = combined.weight;
    for i = 1:numel(value_cols)
        col = value_cols{i};
        x = combined.(col);
        m = sum(x .* w) / sum(w);
        v = sum(w .* (x - m).^2) / sum(w);
        s = sqrt(v);
        results.(col) = struct('mean', m, 'std', s);
    end
end


function plot_weighted_hist(x, w, nbins, color)
% Weighted histogram: sum of the weights per bin instead of the raw count.
    edges = linspace(min(x), max(x), nbins + 1);
    bin_idx = discretize(x, edges);
    valid = ~isnan(bin_idx);
    counts = accumarray(bin_idx(valid), w(valid), [nbins, 1], @sum, 0);
    centers = edges(1:end-1) + diff(edges) / 2;
    bar(centers, counts, 1, 'FaceColor', color, 'EdgeColor', 'white');
end


function plot_distributions(combined, results, output_dir, scenario_label)
% Plots the weighted distributions of the damage states and of the losses.
    if ~isfolder(output_dir)
        mkdir(output_dir);
    end

    damage_states = {'no_damage', 'slight', 'discrete', 'moderate', 'extensive', 'collapse'};

    fig1 = figure('Position', [100 100 1400 800]);
    for i = 1:numel(damage_states)
        ds = damage_states{i};
        subplot(2, 3, i);
        plot_weighted_hist(combined.(ds), combined.weight, 40, [0.30 0.45 0.69]);
        hold on;
        xline(results.(ds).mean, '--r', 'LineWidth', 1.5);
        title(ds, 'Interpreter', 'none');
        xlabel('Number of buildings');
        ylabel('weighted density');
        legend({'', sprintf('mean = %.1f, std = %.1f', results.(ds).mean, results.(ds).std)}, ...
            'Location', 'best', 'FontSize', 8);
    end
    sgtitle(sprintf('Weighted distributions of the damage states - %s', scenario_label), 'Interpreter', 'none');
    saveas(fig1, fullfile(output_dir, 'damage_states_distributions.png'));
    close(fig1);

    fig2 = figure('Position', [100 100 800 500]);
    plot_weighted_hist(combined.losses, combined.weight, 40, [0.87 0.52 0.32]);
    hold on;
    xline(results.losses.mean, '--r', 'LineWidth', 1.5);
    title(sprintf('Weighted distribution of the losses - %s', scenario_label), 'Interpreter', 'none');
    xlabel('losses [euro]');
    ylabel('weighted density');
    legend({'', sprintf('mean = %.2e, std = %.2e', results.losses.mean, results.losses.std)}, ...
        'Location', 'best');
    saveas(fig2, fullfile(output_dir, 'losses_distribution.png'));
    close(fig2);
end


function [combined, results] = run_single_scenario(scenario, sdc, base_path, ...
        total_buildings_map, total_value_map, branch_weights)
    sdc_path = fullfile(base_path, scenario, sdc);
    total_buildings = total_buildings_map(sdc);
    total_value = total_value_map(sdc);

    fprintf('\n%s\nProcessing: %s / %s\n%s\n', repmat('=', 1, 70), scenario, sdc, repmat('=', 1, 70));
    fprintf('Path: %s\n', sdc_path);
    fprintf('Total number of buildings: %d\n', total_buildings);
    fprintf('Total value of the building stock: %.3e\n\n', total_value);

    branch_dfs = collect_branch_data(sdc_path, total_buildings, total_value, branch_weights);
    [combined, results] = compute_weighted_stats(branch_dfs, branch_weights);

    fprintf('\n--- RESULTS (weighted mean +/- weighted standard deviation) ---\n');
    value_cols = fieldnames(results);
    for i = 1:numel(value_cols)
        k = value_cols{i};
        fprintf('%-12s: mean = %.4f   std = %.4f\n', k, results.(k).mean, results.(k).std);
    end

    output_dir = fullfile(sdc_path, 'results_UQ');
    plot_distributions(combined, results, output_dir, sprintf('%s/%s', scenario, sdc));

    writetable(combined, fullfile(output_dir, 'combined_weighted_data.csv'));

    names = fieldnames(results);
    means = zeros(numel(names), 1);
    stds = zeros(numel(names), 1);
    for i = 1:numel(names)
        means(i) = results.(names{i}).mean;
        stds(i) = results.(names{i}).std;
    end
    summary_table = table(names, means, stds, 'VariableNames', {'variable', 'mean', 'std'});
    writetable(summary_table, fullfile(output_dir, 'summary_stats.csv'));

    fprintf('\nSaved in: %s\n', output_dir);
    fprintf('  - combined_weighted_data.csv  (all the rows with their weight)\n');
    fprintf('  - summary_stats.csv           (mean and std of each variable)\n');
    fprintf('  - damage_states_distributions.png\n');
    fprintf('  - losses_distribution.png\n');
end


function all_results = run_all_scenarios(scenarios, sdcs, base_path, total_buildings_map, ...
        total_value_map, branch_weights)
% All the combinations of hazard scenario (scenarios) and exposure scenario (sdcs).
% A combination whose folder does not exist is skipped; an error in one
% combination does not stop the others. A summary is printed at the end.
    all_results = containers.Map();
    summary_lines = {};
    for i = 1:numel(scenarios)
        for j = 1:numel(sdcs)
            scenario = scenarios{i};
            sdc = sdcs{j};
            label = sprintf('%s / %s', scenario, sdc);
            path_ij = fullfile(base_path, scenario, sdc);
            if ~isfolder(path_ij)
                fprintf('[WARNING] Path not found, skipping: %s\n', path_ij);
                summary_lines{end+1} = sprintf('  %-26s skipped (folder not found)', label); %#ok<AGROW>
                continue;
            end
            try
                [~, results] = run_single_scenario(scenario, sdc, base_path, ...
                    total_buildings_map, total_value_map, branch_weights);
                all_results(sprintf('%s_%s', scenario, sdc)) = results;
                summary_lines{end+1} = sprintf('  %-26s done', label); %#ok<AGROW>
            catch ME
                close all;
                fprintf('[ERROR] %s: %s\n', label, ME.message);
                summary_lines{end+1} = sprintf('  %-26s FAILED: %s', label, ME.message); %#ok<AGROW>
            end
        end
    end
    fprintf('\n%s\nSummary of the run\n%s\n', repmat('=', 1, 70), repmat('=', 1, 70));
    fprintf('%s\n', summary_lines{:});
end
