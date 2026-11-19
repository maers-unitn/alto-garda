%% Uncertainty Decomposition (law of total variance)
%  ================================================================
%  Santa Lucia earthquake (1976) - Damage Scenario Calculator
%
%  Goal: decompose EXACTLY the total variance computed in
%  m11_uncertainty_propagation into the 3 components fragility, exposure
%  and hazard, so that their SUM (of variances, not of standard
%  deviations) gives the total variance.
%
%  An earlier one-at-a-time (OAT) version did not guarantee this
%  property: it fixed the other two factors while varying only one, so
%  the 3 OAT variances were conditional on a single branch/exposure
%  model, not averaged over the whole population.
%
%  This code uses ALL the data (like m11) and applies the law of total
%  variance recursively on the nested structure
%  branch (i) -> exposure model (j) -> hazard realization (k):
%
%    Var_total = Var_i[ mu_ij ]                              <- fragility
%              + E_i[ Var_j[ mu_ijk | i ] ]                  <- exposure
%              + E_i[ E_j[ Var_k[ x_ijk | i,j ] ] ]          <- hazard
%
%  where:
%   - mu_ij  = mean of the variable over all the hazard realizations
%              of exposure model j in branch i
%   - mu_i   = mean of mu_ij over the exposure models of branch i
%              (uniform weights 1/n_i, the exposure models are equally
%              plausible)
%   - Var_i[...] = variance weighted with the branch weights (BRANCH_WEIGHTS)
%
%  This decomposition is exact by construction (mathematical identity),
%  not an approximation: the code also verifies it numerically, by
%  recomputing the "direct" total variance (pooling of all the hazard
%  realizations with consistent nested weights) and comparing it with
%  the sum of the 3 components.
%
%  The hazard component is further split into an EPISTEMIC part (choice
%  of the GMPE) and an ALEATORY part (variability among the GMFs of the
%  same GMPE), applying the law of total variance one level deeper inside
%  each (branch, exposure model) pair:
%
%    Var_hazard(i,j) = Var_epistemic(i,j) + Var_aleatory(i,j)
%
%  The code therefore reports, side by side: fragility, exposure, the
%  unsplit hazard (for comparison) and the hazard split into epistemic +
%  aleatory - verifying that epistemic + aleatory equals the unsplit
%  hazard, and that fragility + exposure + epistemic + aleatory equals
%  the total variance of m11.
%
%  The GMPE split uses the actual layout of the OpenQuake events (odd
%  event_id -> Lanzano 2019, even -> Cauzzi 2014, not two blocks 0-499 /
%  500-999 as assumed previously) and the GMPE weights enter explicitly in
%  the row weights. With GMPE_WEIGHTS = [0.5 0.5] the total variance
%  coincides with that of m11 (all the rows weigh the same).
%
%  Set up to be tested first on Microzonation/All_LoD0.

clear; clc; close all;

%% ------------------------------------------------------------------
%  CONFIGURATION (the same as m11)
%  ------------------------------------------------------------------

% Working folder of the pipeline: results/<RESULTS_SOURCE> inside the repository (see config/paths.py)
RESULTS_SOURCE = 'example';    % 'example' (example data) or 'paper' (real data): must match EXPOSURE_SOURCE in config/paths.py
this_file = mfilename('fullpath');
if isempty(this_file)             % code run line by line: the current folder must be the folder of this script
    this_file = fullfile(pwd, 'uncertainty_decomposition');
end
REPO_ROOT = fileparts(fileparts(fileparts(fileparts(this_file))));      % this script is in <repository>/analysis/matlab/extras
BASE_PATH = fullfile(REPO_ROOT, 'results', RESULTS_SOURCE, 'Damage_Scenario_Calculator_SDC', 'SantaLucia_1976');

SCENARIO = 'Microzonation';   % Microzonation / Vs30 / STIFF_Soil
SDC = 'All_LoD0';

% The lists have two sets of values: those of the real data and those of the example data (data/exposure/example).
% The set that corresponds to RESULTS_SOURCE is activated ('paper' = real data, 'example' = example data).
if strcmp(RESULTS_SOURCE, 'paper')

    % REAL data
    % Total number of buildings of each building stock
    TOTAL_BUILDINGS = containers.Map( ...
        {'All_LoD0', 'All_LoD1',  'HC_LoD0', 'HC_LoD1', 'Riva_LoD0', 'Riva_LoD1'}, ...
        {5608,    5608 - 214 + 273,    214,     273,      2082,        2082 - 214 + 273});

    % Total monetary value of the building stock (for the loss ratio)
    TOTAL_VALUE = containers.Map( ...
        {'All_LoD0',    'All_LoD1',     'HC_LoD0',       'HC_LoD1',      'Riva_LoD0',   'Riva_LoD1'}, ...
        {3.36e9,    3.31e9,   257158541.6,   205164861.6,   1487484327.2,  1.44e9});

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

BRANCH_WEIGHTS = containers.Map( ...
    {'INPUT_Branch1','INPUT_Branch2','INPUT_Branch3','INPUT_Branch4', ...
     'INPUT_Branch5','INPUT_Branch6','INPUT_Branch7','INPUT_Branch8'}, ...
    {0.20, 0.18, 0.15, 0.12, 0.12, 0.09, 0.08, 0.06});

VALUE_COLS = {'no_damage', 'slight', 'discrete', 'moderate', 'extensive', 'collapse', ...
    'losses', 'loss_ratio'};

% --- Parameters for the epistemic/aleatory split of the hazard ---
GMPE_WEIGHTS = [0.5, 0.5];     % weights of the 2 GMPEs in the order (Lanzano 2019, Cauzzi 2014); they must sum to 1.
                               % Equal, as in m11.
N_GMF_PER_GMPE = 500;          % number of ground motion fields generated for each GMPE
GMPE_SPLIT_MODE = 'parity_odd_first';  % 'parity_odd_first' | 'sequential_blocks' | 'interleaved'
% SPLIT: in the OpenQuake example run the events of the 2 GMPEs are INTERLEAVED:
% odd event_id -> rlz 0 (LanzanoEtAl2019_RJB_OMO), even -> rlz 1 (CauzziEtAl2014).
% (Verified by comparing the means of the two groups with avg_damages-rlz-000/001.)
% The code prints a warning if the number of rows per GMPE is not 500/500.

%% ------------------------------------------------------------------
%  MAIN - initial test on Microzonation/All_LoD0
%  ------------------------------------------------------------------

decomposition_results = run_uncertainty_decomposition(SCENARIO, SDC, BASE_PATH, ...
    TOTAL_BUILDINGS, TOTAL_VALUE, BRANCH_WEIGHTS, VALUE_COLS, ...
    GMPE_WEIGHTS, N_GMF_PER_GMPE, GMPE_SPLIT_MODE); %#ok<NASGU>

% Once everything has been verified to work, comment out the call above
% and uncomment the one below to repeat the analysis on
% Microzonation/All_LoD0, Vs30/All_LoD0 and STIFF_Soil/All_LoD0:
% all_decomposition = run_all_scenarios_decomposition(BASE_PATH, TOTAL_BUILDINGS, ...
%     TOTAL_VALUE, BRANCH_WEIGHTS, VALUE_COLS, GMPE_WEIGHTS, N_GMF_PER_GMPE, GMPE_SPLIT_MODE);


%% ====================================================================
%  LOCAL FUNCTIONS
%  ====================================================================

function csv_path = find_risk_csv(output_folder)
% Finds the risk_by_event_K.csv file inside an OUTPUT folder.
    d = dir(fullfile(output_folder, 'risk_by_event_*.csv'));
    if isempty(d)
        error('No risk_by_event_K.csv file found in: %s', output_folder);
    end
    if numel(d) > 1
        fprintf('  [WARNING] Multiple files found in %s, using: %s\n', output_folder, d(1).name);
    end
    csv_path = fullfile(d(1).folder, d(1).name);
end


function T = load_and_process_csv(csv_path, total_buildings, total_value)
% Reads risk_by_event_K.csv and adds no_damage and loss_ratio
% (same logic as m11).
    T = readtable(csv_path, 'NumHeaderLines', 1);
    T.no_damage = total_buildings - ...
        (T.slight + T.discrete + T.moderate + T.extensive + T.collapse);
    T.loss_ratio = T.losses ./ total_value;

    ordered_cols = {'event_id', 'no_damage', 'slight', 'discrete', ...
        'moderate', 'extensive', 'collapse', 'losses', 'loss_ratio', 'loss_type'};
    T = T(:, ordered_cols);
end


function branch_dfs = collect_branch_data(sdc_path, total_buildings, total_value, branch_weights)
% Goes through the 8 INPUT_BranchX folders and all their sub-simulations,
% reading all the hazard realizations. Returns a containers.Map
% {branch_name -> table}, with the columns branch and sub_sim added.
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
        sub_folders = sort(names(startsWith(names, [branch_name '_'])));

        if isempty(sub_folders)
            fprintf('[WARNING] No sub-simulation found in: %s\n', branch_path);
            continue;
        end

        frames = {};
        for j = 1:numel(sub_folders)
            sub = sub_folders{j};
            input_sub_path = fullfile(branch_path, sub);

            expected_output_name = strrep(sub, 'INPUT_', 'OUTPUT_');
            output_folder = fullfile(input_sub_path, expected_output_name);

            if ~isfolder(output_folder)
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
            branch_dfs(branch_name) = vertcat(frames{:});
        else
            fprintf('[WARNING] No data loaded for %s\n', branch_name);
        end
    end
end


function gmpe_id = assign_gmpe_group(event_id, n_gmf_per_gmpe, n_gmpe, mode)
% Assigns to each event_id the GMPE it belongs to.
%   'parity_odd_first':   odd event_id -> gmpe 1 (rlz 0, Lanzano 2019),
%                         even event_id -> gmpe 2 (rlz 1, Cauzzi 2014).
%                         This is the layout VERIFIED on the OpenQuake
%                         example run (job 3571), for 2 GMPEs only.
%   'sequential_blocks': event_id in [0, n-1] -> gmpe 1,
%                         [n, 2n-1] -> gmpe 2, etc.
%   'interleaved':        event_id % n_gmpe + 1 (alternating events, even first)
    switch mode
        case 'parity_odd_first'
            if n_gmpe ~= 2
                error('parity_odd_first is defined for 2 GMPEs only.');
            end
            gmpe_id = mod(double(event_id) + 1, 2) + 1;
        case 'sequential_blocks'
            gmpe_id = floor(double(event_id) / n_gmf_per_gmpe) + 1;
        case 'interleaved'
            gmpe_id = mod(double(event_id), n_gmpe) + 1;
        otherwise
            error('Unknown GMPE_SPLIT_MODE: %s', mode);
    end
end


function rw = gmpe_row_weights(gmpe_id, gmpe_w)
% Weight of each row (hazard realization) inside an exposure model:
% weight of its GMPE divided by the number of rows of that GMPE. With
% GMPE_WEIGHTS = [0.5 0.5] and 500/500 rows all the rows weigh the same
% (1/1000), as in m11.
    gmpe_w = gmpe_w(:);
    counts = accumarray(gmpe_id(:), 1, [numel(gmpe_w), 1]);
    rw = gmpe_w(gmpe_id(:)) ./ counts(gmpe_id(:));
    rw = rw / sum(rw);
end


function check_gmpe_split(T, n_gmf_per_gmpe, n_gmpe, mode, label)
% Checks that the assumed GMPE split actually gives the expected number
% of rows for each group (n_gmf_per_gmpe for each).
    gmpe_id = assign_gmpe_group(T.event_id, n_gmf_per_gmpe, n_gmpe, mode);
    counts = accumarray(gmpe_id, 1, [n_gmpe, 1]);
    expected = repmat(n_gmf_per_gmpe, n_gmpe, 1);
    if ~isequal(counts, expected)
        fprintf(['[WARNING] %s: event count per GMPE = [%s], expected [%s]. ' ...
            'The GMPE_SPLIT_MODE=''%s'' split may be wrong for this file.\n'], ...
            label, num2str(counts'), num2str(expected'), mode);
    end
end


function results = compute_variance_decomposition(branch_dfs, branch_weights, value_cols, ...
        gmpe_weights, n_gmf_per_gmpe, gmpe_split_mode)
% Applies the law of total variance on the nested structure
% branch -> exposure model -> GMPE -> hazard realization, returning
% for each variable: total mean, the fragility and exposure components,
% the UNSPLIT hazard (for comparison, as before) and the hazard split
% into epistemic (GMPE) + aleatory (GMF), such that
% fragility + exposure + epistemic + aleatory = total variance.
    branch_names = keys(branch_dfs);
    n_branches = numel(branch_names);
    n_vars = numel(value_cols);
    n_gmpe = numel(gmpe_weights);
    gmpe_w = gmpe_weights(:)';   % row vector

    mu_i_all = zeros(n_branches, n_vars);           % branch mean (equal weight over the exposure models)
    var_exposure_i_all = zeros(n_branches, n_vars); % variance among exposure models, inside the branch
    var_hazard_i_all = zeros(n_branches, n_vars);   % mean of the intra-exposure variance (unsplit)
    var_epi_i_all = zeros(n_branches, n_vars);      % mean of the intra-exposure epistemic variance
    var_ale_i_all = zeros(n_branches, n_vars);      % mean of the intra-exposure aleatory variance
    w_all = zeros(n_branches, 1);

    for bi = 1:n_branches
        branch_name = branch_names{bi};
        T = branch_dfs(branch_name);
        sub_sims = unique(T.sub_sim);
        n_i = numel(sub_sims);

        mu_ij = zeros(n_i, n_vars);       % mean of the variable, for exposure model j
        var_ij = zeros(n_i, n_vars);      % variance (unsplit) among the hazard realizations
        var_epi_ij = zeros(n_i, n_vars);  % epistemic variance (among the GMPEs), for exposure model j
        var_ale_ij = zeros(n_i, n_vars);  % aleatory variance (within the GMPEs), for exposure model j

        for j = 1:n_i
            mask = (T.sub_sim == sub_sims(j));
            Tj = T(mask, :);

            check_gmpe_split(Tj, n_gmf_per_gmpe, n_gmpe, gmpe_split_mode, ...
                sprintf('%s / %s', branch_name, sub_sims(j)));
            gmpe_id = assign_gmpe_group(Tj.event_id, n_gmf_per_gmpe, n_gmpe, gmpe_split_mode);

            rw = gmpe_row_weights(gmpe_id, gmpe_w);   % row weights consistent with the GMPE weights

            for c = 1:n_vars
                x = Tj.(value_cols{c});
                mu = sum(rw .* x);
                v = sum(rw .* (x - mu).^2);   % variance (unsplit), with the row weights
                mu_ij(j, c) = mu;
                var_ij(j, c) = v;

                mu_g = zeros(n_gmpe, 1);
                var_g = zeros(n_gmpe, 1);
                for g = 1:n_gmpe
                    xg = x(gmpe_id == g);
                    mu_g(g) = mean(xg);
                    var_g(g) = mean((xg - mu_g(g)).^2);
                end
                mu_from_gmpe = sum(gmpe_w(:) .* mu_g);
                var_epi_ij(j, c) = sum(gmpe_w(:) .* (mu_g - mu_from_gmpe).^2);   % among the GMPEs
                var_ale_ij(j, c) = sum(gmpe_w(:) .* var_g);                     % within each GMPE
            end
        end

        % branch mean and intra-branch components (uniform weights 1/n_i over the exposure models,
        % because they are considered equally plausible)
        mu_i = mean(mu_ij, 1);
        var_exposure_i = mean((mu_ij - mu_i).^2, 1);   % dispersion among exposure models
        var_hazard_i = mean(var_ij, 1);                % mean of the intra-exposure dispersion (unsplit)
        var_epi_i = mean(var_epi_ij, 1);               % mean of the intra-exposure epistemic dispersion
        var_ale_i = mean(var_ale_ij, 1);                % mean of the intra-exposure aleatory dispersion

        mu_i_all(bi, :) = mu_i;
        var_exposure_i_all(bi, :) = var_exposure_i;
        var_hazard_i_all(bi, :) = var_hazard_i;
        var_epi_i_all(bi, :) = var_epi_i;
        var_ale_i_all(bi, :) = var_ale_i;
        w_all(bi) = branch_weights(branch_name);
    end

    % renormalize the branch weights in case data are missing for some of them
    w_all = w_all / sum(w_all);

    mu_total = sum(w_all .* mu_i_all, 1);
    var_fragility = sum(w_all .* (mu_i_all - mu_total).^2, 1);   % dispersion among the branches
    var_exposure = sum(w_all .* var_exposure_i_all, 1);          % mean (weighted over the branches) of the dispersion among exposure models
    var_hazard = sum(w_all .* var_hazard_i_all, 1);              % UNSPLIT hazard (as in the original version of this code)
    var_hazard_epistemic = sum(w_all .* var_epi_i_all, 1);       % epistemic component of the hazard (GMPE)
    var_hazard_aleatory = sum(w_all .* var_ale_i_all, 1);        % aleatory component of the hazard (GMF)

    var_total_decomposed = var_fragility + var_exposure + var_hazard_epistemic + var_hazard_aleatory;

    results = struct();
    for c = 1:n_vars
        col = value_cols{c};
        results.(col) = struct( ...
            'mean_total', mu_total(c), ...
            'var_fragility', var_fragility(c), ...
            'var_exposure', var_exposure(c), ...
            'var_hazard', var_hazard(c), ...
            'var_hazard_epistemic', var_hazard_epistemic(c), ...
            'var_hazard_aleatory', var_hazard_aleatory(c), ...
            'var_total_decomposed', var_total_decomposed(c), ...
            'std_fragility', sqrt(var_fragility(c)), ...
            'std_exposure', sqrt(var_exposure(c)), ...
            'std_hazard', sqrt(var_hazard(c)), ...
            'std_hazard_epistemic', sqrt(var_hazard_epistemic(c)), ...
            'std_hazard_aleatory', sqrt(var_hazard_aleatory(c)), ...
            'std_total_decomposed', sqrt(var_total_decomposed(c)));
    end
end


function results_direct = compute_direct_total_variance(branch_dfs, branch_weights, value_cols, ...
        gmpe_weights, n_gmf_per_gmpe, gmpe_split_mode)
% Numerical check: computes the total variance by pooling ALL the
% hazard realizations, with a row weight that reflects exactly the same
% nested structure used in the decomposition:
% w_i / n_i * (row weight inside the exposure model), where n_i = n.
% of exposure models in branch i and the row weight is GMPE_weight / n.
% of rows of that GMPE (with GMPE 0.5/0.5 and 500/500 rows it is 1/m_ij).
% With these weights the result coincides exactly (up to numerical
% rounding) with the sum of the components.
    n_gmpe = numel(gmpe_weights);
    branch_names = keys(branch_dfs);
    all_tables = {};

    for bi = 1:numel(branch_names)
        branch_name = branch_names{bi};
        T = branch_dfs(branch_name);
        sub_sims = unique(T.sub_sim);
        n_i = numel(sub_sims);
        w_i = branch_weights(branch_name);

        T.weight = zeros(height(T), 1);
        for j = 1:n_i
            mask = (T.sub_sim == sub_sims(j));
            gmpe_id = assign_gmpe_group(T.event_id(mask), n_gmf_per_gmpe, n_gmpe, gmpe_split_mode);
            T.weight(mask) = (w_i / n_i) * gmpe_row_weights(gmpe_id, gmpe_weights);
        end
        all_tables{end+1} = T; %#ok<AGROW>
    end

    combined = vertcat(all_tables{:});
    combined.weight = combined.weight / sum(combined.weight);   % renormalize if data are missing

    w = combined.weight;
    results_direct = struct();
    for c = 1:numel(value_cols)
        col = value_cols{c};
        x = combined.(col);
        m = sum(x .* w) / sum(w);
        v = sum(w .* (x - m).^2) / sum(w);
        results_direct.(col) = struct('mean', m, 'var', v, 'std', sqrt(v));
    end
end


function results_m11 = compute_m11_total_variance(branch_dfs, branch_weights, value_cols)
% For comparison: the total variance computed with the weighting scheme
% of m11 (row weight = w_i / n_rows_in_branch, i.e. every hazard
% realization of the branch weighs the same, whichever exposure model
% it belongs to). It coincides with compute_direct_total_variance only
% if all the exposure models of a branch have the same number of hazard
% realizations (m_ij constant); otherwise it differs slightly, because
% m11 implicitly weighs the exposure models in proportion to the number
% of realizations they have, instead of equally.
    branch_names = keys(branch_dfs);
    all_tables = {};

    for bi = 1:numel(branch_names)
        branch_name = branch_names{bi};
        T = branch_dfs(branch_name);
        n_rows = height(T);
        w_i = branch_weights(branch_name);
        T.weight = repmat(w_i / n_rows, n_rows, 1);
        all_tables{end+1} = T; %#ok<AGROW>
    end

    combined = vertcat(all_tables{:});
    combined.weight = combined.weight / sum(combined.weight);

    w = combined.weight;
    results_m11 = struct();
    for c = 1:numel(value_cols)
        col = value_cols{c};
        x = combined.(col);
        m = sum(x .* w) / sum(w);
        v = sum(w .* (x - m).^2) / sum(w);
        results_m11.(col) = struct('mean', m, 'var', v, 'std', sqrt(v));
    end
end


function summary_table = build_decomposition_summary(results_decomp, results_direct, results_m11, value_cols)
% Summary table: for each variable, the variance components
% (fragility, exposure, epistemic hazard, aleatory hazard), the
% UNSPLIT hazard for comparison, their sum, the "direct" total variance
% (numerical check) and the one computed as in m11, with the
% respective differences.
    n = numel(value_cols);
    var_frag = zeros(n,1); var_exp = zeros(n,1); var_haz = zeros(n,1);
    var_epi = zeros(n,1); var_ale = zeros(n,1);
    var_sum = zeros(n,1); var_direct = zeros(n,1); var_m11 = zeros(n,1);
    diff_sum_vs_direct = zeros(n,1); diff_m11_vs_direct = zeros(n,1);
    diff_epi_ale_vs_haz = zeros(n,1);
    std_frag = zeros(n,1); std_exp = zeros(n,1); std_haz = zeros(n,1);
    std_epi = zeros(n,1); std_ale = zeros(n,1); std_direct = zeros(n,1);

    for i = 1:n
        col = value_cols{i};
        var_frag(i) = results_decomp.(col).var_fragility;
        var_exp(i) = results_decomp.(col).var_exposure;
        var_haz(i) = results_decomp.(col).var_hazard;
        var_epi(i) = results_decomp.(col).var_hazard_epistemic;
        var_ale(i) = results_decomp.(col).var_hazard_aleatory;
        var_sum(i) = results_decomp.(col).var_total_decomposed;
        var_direct(i) = results_direct.(col).var;
        var_m11(i) = results_m11.(col).var;

        diff_sum_vs_direct(i) = var_sum(i) - var_direct(i);
        diff_m11_vs_direct(i) = var_m11(i) - var_direct(i);
        diff_epi_ale_vs_haz(i) = (var_epi(i) + var_ale(i)) - var_haz(i);

        std_frag(i) = sqrt(var_frag(i));
        std_exp(i) = sqrt(var_exp(i));
        std_haz(i) = sqrt(var_haz(i));
        std_epi(i) = sqrt(var_epi(i));
        std_ale(i) = sqrt(var_ale(i));
        std_direct(i) = sqrt(var_direct(i));
    end

    summary_table = table(value_cols(:), var_frag, var_exp, var_epi, var_ale, var_haz, ...
        diff_epi_ale_vs_haz, var_sum, var_direct, diff_sum_vs_direct, var_m11, diff_m11_vs_direct, ...
        std_frag, std_exp, std_epi, std_ale, std_haz, std_direct, ...
        'VariableNames', {'variable', ...
        'var_fragility', 'var_exposure', 'var_hazard_epistemic', 'var_hazard_aleatory', ...
        'var_hazard_unsplit', 'diff_epiAle_vs_hazard', ...
        'var_sum_components', 'var_total_direct', 'diff_sum_vs_direct', ...
        'var_total_m11', 'diff_m11_vs_direct', ...
        'std_fragility', 'std_exposure', 'std_hazard_epistemic', 'std_hazard_aleatory', ...
        'std_hazard_unsplit', 'std_total_direct'});
end


function plot_variance_decomposition(summary_table, output_dir, scenario_label)
% Stacked bar chart of the total variance, split into the 4 components
% fragility/exposure/epistemic hazard/aleatory hazard,
% variable by variable.
    if ~isfolder(output_dir)
        mkdir(output_dir);
    end

    var_matrix = [summary_table.var_fragility, summary_table.var_exposure, ...
        summary_table.var_hazard_epistemic, summary_table.var_hazard_aleatory];

    fig = figure('Position', [100 100 1200 600]);
    b = bar(var_matrix, 'stacked');
    b(1).FaceColor = [0.30 0.45 0.69];   % fragility
    b(2).FaceColor = [0.33 0.66 0.41];   % exposure
    b(3).FaceColor = [0.55 0.35 0.75];   % hazard epistemic
    b(4).FaceColor = [0.93 0.69 0.13];   % hazard aleatory

    set(gca, 'XTickLabel', summary_table.variable, 'XTickLabelRotation', 30);
    ylabel('Variance');
    title(sprintf('Exact decomposition of the total variance - %s', scenario_label), 'Interpreter', 'none');
    legend({'Fragility', 'Exposure', 'Hazard (epistemic)', 'Hazard (aleatory)'}, 'Location', 'best');
    grid on;

    saveas(fig, fullfile(output_dir, 'variance_decomposition_stacked.png'));

    % Second plot: percentage share of each component
    pct_matrix = var_matrix ./ sum(var_matrix, 2) * 100;
    fig2 = figure('Position', [100 100 1200 600]);
    b2 = bar(pct_matrix, 'stacked');
    b2(1).FaceColor = [0.30 0.45 0.69];
    b2(2).FaceColor = [0.33 0.66 0.41];
    b2(3).FaceColor = [0.55 0.35 0.75];
    b2(4).FaceColor = [0.93 0.69 0.13];
    set(gca, 'XTickLabel', summary_table.variable, 'XTickLabelRotation', 30);
    ylabel('% of the total variance');
    ylim([0 100]);
    title(sprintf('Percentage contribution to the total variance - %s', scenario_label), 'Interpreter', 'none');
    legend({'Fragility', 'Exposure', 'Hazard (epistemic)', 'Hazard (aleatory)'}, 'Location', 'best');
    grid on;
    saveas(fig2, fullfile(output_dir, 'variance_decomposition_percent.png'));
end


function decomposition_results = run_uncertainty_decomposition(scenario, sdc, base_path, ...
        total_buildings_map, total_value_map, branch_weights, value_cols, ...
        gmpe_weights, n_gmf_per_gmpe, gmpe_split_mode)
    sdc_path = fullfile(base_path, scenario, sdc);
    total_buildings = total_buildings_map(sdc);
    total_value = total_value_map(sdc);

    fprintf('\n%s\nUncertainty decomposition: %s / %s\n%s\n', repmat('=', 1, 70), scenario, sdc, repmat('=', 1, 70));

    if abs(sum(gmpe_weights) - 1.0) > 1e-6
        error('The GMPE weights (GMPE_WEIGHTS) must sum to 1.');
    end

    branch_dfs = collect_branch_data(sdc_path, total_buildings, total_value, branch_weights);

    results_decomp = compute_variance_decomposition(branch_dfs, branch_weights, value_cols, ...
        gmpe_weights, n_gmf_per_gmpe, gmpe_split_mode);
    results_direct = compute_direct_total_variance(branch_dfs, branch_weights, value_cols, ...
        gmpe_weights, n_gmf_per_gmpe, gmpe_split_mode);
    results_m11 = compute_code1_total_variance(branch_dfs, branch_weights, value_cols);

    summary_table = build_decomposition_summary(results_decomp, results_direct, results_m11, value_cols);

    fprintf('\n--- CHECK 1: epistemic + aleatory hazard vs unsplit hazard ---\n');
    disp(summary_table(:, {'variable', 'var_hazard_epistemic', 'var_hazard_aleatory', ...
        'var_hazard_unsplit', 'diff_epiAle_vs_hazard'}));

    fprintf('\n--- CHECK 2: sum of fragility + exposure + hazard (epi+ale) vs direct total variance ---\n');
    disp(summary_table(:, {'variable', 'var_fragility', 'var_exposure', ...
        'var_hazard_epistemic', 'var_hazard_aleatory', ...
        'var_sum_components', 'var_total_direct', 'diff_sum_vs_direct'}));

    fprintf('\n--- For comparison: std of the components vs total std (they do NOT add up) ---\n');
    disp(summary_table(:, {'variable', 'std_fragility', 'std_exposure', ...
        'std_hazard_epistemic', 'std_hazard_aleatory', 'std_total_direct'}));

    output_dir = fullfile(sdc_path, 'results_decomposition');
    if ~isfolder(output_dir)
        mkdir(output_dir);
    end

    writetable(summary_table, fullfile(output_dir, 'variance_decomposition_summary.csv'));
    plot_variance_decomposition(summary_table, output_dir, sprintf('%s/%s', scenario, sdc));

    fprintf('\nSaved in: %s\n', output_dir);
    fprintf('  - variance_decomposition_summary.csv\n');
    fprintf('  - variance_decomposition_stacked.png\n');
    fprintf('  - variance_decomposition_percent.png\n');

    decomposition_results = struct( ...
        'results_decomp', results_decomp, ...
        'results_direct', results_direct, ...
        'results_m11', results_m11, ...
        'summary_table', summary_table);
end


function all_decomposition = run_all_scenarios_decomposition(base_path, total_buildings_map, ...
        total_value_map, branch_weights, value_cols, gmpe_weights, n_gmf_per_gmpe, gmpe_split_mode)
% Repeats the decomposition on Microzonation/All_LoD0, Vs30/All_LoD0 and
% STIFF_Soil/All_LoD0.
    scenarios = {'Microzonation', 'Vs30', 'STIFF_Soil'};
    sdc = 'All_LoD0';

    all_decomposition = containers.Map();
    for i = 1:numel(scenarios)
        scenario = scenarios{i};
        path_i = fullfile(base_path, scenario, sdc);
        if ~isfolder(path_i)
            fprintf('[WARNING] Path not found, skipping: %s\n', path_i);
            continue;
        end
        decomposition_results = run_uncertainty_decomposition(scenario, sdc, base_path, ...
            total_buildings_map, total_value_map, branch_weights, value_cols, ...
            gmpe_weights, n_gmf_per_gmpe, gmpe_split_mode);
        all_decomposition(scenario) = decomposition_results; %#ok<NASGU>
    end
end
