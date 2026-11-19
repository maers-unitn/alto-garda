%% m13 - Loss curves (probability of exceedance)
%  ================================================================
%  Santa Lucia earthquake (1976) - Damage Scenario Calculator
%
%  The code is run ONCE for all the combinations of hazard scenario
%  (HAZARD_SCENARIOS) and exposure scenario (EXPOSURE_SCENARIOS) listed in the
%  configuration, which can be shortened. A combination whose folder does not
%  exist is skipped, an error in one combination does not stop the others, and
%  a summary of the run is printed at the end.
%
%  For each combination the code builds one exceedance curve for EVERY
%  combination of fragility branch x exposure model x GMPE, i.e.
%  8 x N_exposure x N_GMPE curves (e.g. 8 x 20 x 2 = 320).
%
%  Curve definition (for a single simulation s and GMPE g):
%      P_sg(l) = P(L > l) = fraction of the hazard realizations generated
%                with GMPE g (e.g. 500 of the 1000 rows of
%                risk_by_event_K.csv) having loss > l
%  (empirical complementary CDF).
%
%  GMPE SPLIT: in the OpenQuake example run (job 3571) the events of the two
%  GMPEs are INTERLEAVED, not in blocks: odd event_id -> rlz 0
%  (LanzanoEtAl2019_RJB_OMO), even event_id -> rlz 1 (CauzziEtAl2014). This was
%  verified by matching the mean damages/losses of each event group against
%  avg_damages-rlz-000/001 (agreement to 5-6 digits). It is assumed to hold
%  for all the simulations; the code warns if a file does not split 500/500.
%  Equal GMPE weights (0.5/0.5) are used where weights matter; the curves
%  themselves do not depend on the GMPE weights.
%
%  Two PNG figures are saved: a colour version (curves coloured by fragility
%  branch) and a black/white version (suffix _BW: all single curves grey and
%  the pointwise median of the curves, thicker, in red). The GMPE is
%  distinguished by line style in the colour version only. A single legend is placed above the plot, outside the
%  axes. Output is saved in the folder of each analysed combination:
%  <BASE_PATH>/<hazard scenario>/<exposure scenario>/results_loss_curves
%  together with two csv files (names for PLOT_VAR = 'losses'):
%  loss_curves_all_losses.csv (one column per curve, named BranchB_S__GMPEg:
%  B = fragility branch, S = exposure model of the branch, g = GMPE, e.g.
%  Branch1_1__GMPE1) and loss_curves_median_losses.csv.
%
%  Axis scales can be switched independently (LOG_X, LOG_Y).
%  Default: logarithmic y axis, linear x axis.

clear; clc; close all;

%% ------------------------------------------------------------------
%  CONFIGURATION
%  ------------------------------------------------------------------

% Working folder of the pipeline: results/<RESULTS_SOURCE> inside the repository (see config/paths.py)
RESULTS_SOURCE = 'example';    % 'example' (example data) or 'paper' (real data): must match EXPOSURE_SOURCE in config/paths.py
this_file = mfilename('fullpath');
if isempty(this_file)             % code run line by line: the current folder must be the folder of this script
    this_file = fullfile(pwd, 'm13_loss_curves');
end
REPO_ROOT = fileparts(fileparts(fileparts(this_file)));      % this script is in <repository>/analysis/matlab
BASE_PATH = fullfile(REPO_ROOT, 'results', RESULTS_SOURCE, 'Damage_Scenario_Calculator_SDC', 'SantaLucia_1976');

% Hazard and exposure scenarios to process: all the combinations are run (shorten the lists to process only some of them)
HAZARD_SCENARIOS = {'Microzonation', 'Vs30', 'STIFF_Soil'};
EXPOSURE_SCENARIOS = {'All_LoD0', 'All_LoD1', 'HC_LoD0', 'HC_LoD1', 'Riva_LoD0', 'Riva_LoD1'};

PLOT_VAR = 'losses';          % 'losses' | 'loss_ratio'
N_GRID = 500;                 % number of points of the grid
LOG_X = false;                % true -> logarithmic x axis (default: linear)
LOG_Y = true;                 % true -> logarithmic y axis (default: logarithmic)
X_LIM = [0 3.5e8];            % fixed x limits [min max]; [] -> automatic (0 to max loss)
                              % (with LOG_X = true the lower limit is the smallest positive loss)

% --- GMPE split of the hazard realizations ---
GMPE.n_gmpe = 2;                       % number of GMPEs
GMPE.n_gmf_per_gmpe = 500;             % ground motion fields generated per GMPE
GMPE.split_mode = 'parity_odd_first';  % 'parity_odd_first' | 'sequential_blocks' | 'interleaved'
GMPE.names = {'Lanzano 2019', 'Cauzzi 2014'};   % GMPE 1 = rlz 0 (odd event_id), GMPE 2 = rlz 1 (even event_id)

% --- Figure style ---
STYLE.gmpe_linestyles = {'-', '--'};   % one line style per GMPE (GMPE 1, GMPE 2)
STYLE.font_name = 'Times New Roman';
STYLE.font_size = 16;                % minimum allowed: 8 pt
STYLE.line_width = 1.5;              % single curves
STYLE.line_alpha = 0.4;              % transparency of single curves
STYLE.font_size = max(8, STYLE.font_size);
STYLE.fig_size_cm = [10 12];         % figure size [width height] in cm
STYLE.legend_columns = 4;            % legend columns (8 branches -> 2 rows of 4)
STYLE.legend_short_labels = true;    % true: "B1".."B8" (fits a 6 cm width); false: "Branch 1".."Branch 8"
STYLE.export_dpi = 600;
STYLE.y_min = 0.02;                  % lower limit of the y axis; [] -> automatic (1/N_GMF for log, 0 for linear)
% y label: MATLAB's LaTeX interpreter does not support \mathbb, so the blackboard P is
% obtained with the classic I\!P construction. Alternatives if it does not render:
%   '$\mathbf{P}(L>l)$'  (bold P)   |   '$\mathcal{P}(L>l)$'  (calligraphic P)
STYLE.y_label = '$\mathrm{I\!P}(L>l)$';

% --- Black/white version (saved in addition to the colour one, suffix _BW) ---
STYLE.bw_gray_level = 0.45;          % grey level of the single curves (0 = black, 1 = white)
STYLE.bw_alpha = 0.5;                % transparency of the grey curves
STYLE.median_color = [0.85 0 0];     % median curve colour (red)
STYLE.median_line_width = 4;         % median curve thickness (single curves: STYLE.line_width)
STYLE.median_weighted = true;        % true: median weighted as in m11/m12 (branch weight / n. exposure models,
                                     % GMPEs equal); false: all curves equally weighted
STYLE.legend_columns_bw = 2;         % legend columns of the black/white figure (single curves + median)

% The lists have two sets of values: those of the real data and those of the example data (data/exposure/example).
% The set that corresponds to RESULTS_SOURCE is activated ('paper' = real data, 'example' = example data).
if strcmp(RESULTS_SOURCE, 'paper')

    % REAL data
    % Total monetary value of the building stock (for the loss ratio)
    TOTAL_VALUE = containers.Map( ...
        {'All_LoD0',  'All_LoD1',    'HC_LoD0',       'HC_LoD1',      'Riva_LoD0',   'Riva_LoD1'}, ...
        {3.36e9,    3.31e9,    257158541.6,   205164861.6,   1487484327.2,  1.44e9});

elseif strcmp(RESULTS_SOURCE, 'example')

    % EXAMPLE data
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

%% ------------------------------------------------------------------
%  MAIN - all the combinations of hazard and exposure scenarios
%  ------------------------------------------------------------------

all_results = run_all_loss_curves(HAZARD_SCENARIOS, EXPOSURE_SCENARIOS, BASE_PATH, ...
    TOTAL_VALUE, BRANCH_WEIGHTS, PLOT_VAR, N_GRID, LOG_X, LOG_Y, X_LIM, GMPE, STYLE); %#ok<NASGU>


%% ====================================================================
%  LOCAL FUNCTIONS
%  ====================================================================

function csv_path = find_risk_csv(output_folder)
    d = dir(fullfile(output_folder, 'risk_by_event_*.csv'));
    if isempty(d)
        error('No risk_by_event_K.csv file found in: %s', output_folder);
    end
    if numel(d) > 1
        fprintf('  [WARNING] Multiple files found in %s, using: %s\n', output_folder, d(1).name);
    end
    csv_path = fullfile(d(1).folder, d(1).name);
end


function T = load_risk_csv(csv_path, total_value)
% Reads risk_by_event_K.csv and adds loss_ratio.
    T = readtable(csv_path, 'NumHeaderLines', 1);
    T.loss_ratio = T.losses ./ total_value;
end


function gmpe_id = assign_gmpe_group(event_id, n_gmf_per_gmpe, n_gmpe, mode)
% Assigns each event_id to its GMPE.
%   'parity_odd_first':  odd event_id -> GMPE 1 (rlz 0), even -> GMPE 2 (rlz 1)
%                        (layout observed in the OpenQuake run, 2 GMPEs only)
%   'sequential_blocks': event_id in [0, n-1] -> GMPE 1, [n, 2n-1] -> GMPE 2, ...
%   'interleaved':       mod(event_id, n_gmpe) + 1 (alternating, even first)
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
            error('Unknown GMPE split mode: %s', mode);
    end
end


function sims = collect_simulations(sdc_path, total_value, branch_weights, plot_var, gmpe)
% Returns a struct array with one entry per simulation:
%   .branch, .sub_sim, .x (values of the chosen variable, one per hazard
%   realization), .gmpe (GMPE index of each realization).
    sims = struct('branch', {}, 'sub_sim', {}, 'x', {}, 'gmpe', {});
    branch_names = sort(keys(branch_weights));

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

        n_loaded = 0;
        for j = 1:numel(sub_folders)
            sub = sub_folders{j};
            input_sub_path = fullfile(branch_path, sub);
            output_folder = fullfile(input_sub_path, strrep(sub, 'INPUT_', 'OUTPUT_'));

            if ~isfolder(output_folder)
                dd = dir(input_sub_path);
                dd = dd([dd.isdir]);
                cand_names = {dd.name};
                cand = cand_names(startsWith(cand_names, 'OUTPUT'));
                if isempty(cand)
                    fprintf('  [WARNING] No OUTPUT folder in: %s, skipping.\n', input_sub_path);
                    continue;
                end
                output_folder = fullfile(input_sub_path, cand{1});
            end

            try
                csv_path = find_risk_csv(output_folder);
            catch ME
                fprintf('  [WARNING] %s\n', ME.message);
                continue;
            end

            T = load_risk_csv(csv_path, total_value);
            gmpe_id = assign_gmpe_group(T.event_id, gmpe.n_gmf_per_gmpe, gmpe.n_gmpe, gmpe.split_mode);
            counts = accumarray(gmpe_id(:), 1, [gmpe.n_gmpe, 1]);
            if ~isequal(counts(:), repmat(gmpe.n_gmf_per_gmpe, gmpe.n_gmpe, 1))
                fprintf(['  [WARNING] %s: rows per GMPE = [%s], expected %d each. ' ...
                    'The GMPE split ''%s'' may be wrong for this file.\n'], ...
                    sub, num2str(counts'), gmpe.n_gmf_per_gmpe, gmpe.split_mode);
            end
            sims(end+1) = struct('branch', branch_name, 'sub_sim', sub, ...
                'x', T.(plot_var), 'gmpe', gmpe_id(:)); %#ok<AGROW>
            n_loaded = n_loaded + 1;
        end
        fprintf('  %s: %d simulations (exposure models).\n', branch_name, n_loaded);
    end

    if isempty(sims)
        error('No simulation found in: %s', sdc_path);
    end
end


function all_results = run_all_loss_curves(hazard_scenarios, exposure_scenarios, base_path, ...
        total_value_map, branch_weights, plot_var, n_grid, log_x, log_y, x_lim, gmpe, style)
% Loss curves of all the combinations of hazard scenario and exposure scenario.
% A combination whose folder does not exist is skipped; an error in one
% combination does not stop the others. A summary is printed at the end.
    all_results = containers.Map();
    summary_lines = {};
    for i = 1:numel(hazard_scenarios)
        for j = 1:numel(exposure_scenarios)
            scenario = hazard_scenarios{i};
            sdc = exposure_scenarios{j};
            label = sprintf('%s / %s', scenario, sdc);
            path_ij = fullfile(base_path, scenario, sdc);
            if ~isfolder(path_ij)
                fprintf('[WARNING] Path not found, skipping: %s\n', path_ij);
                summary_lines{end+1} = sprintf('  %-26s skipped (folder not found)', label); %#ok<AGROW>
                continue;
            end
            try
                all_results(sprintf('%s_%s', scenario, sdc)) = run_loss_curves(scenario, sdc, ...
                    base_path, total_value_map, branch_weights, plot_var, n_grid, log_x, log_y, ...
                    x_lim, gmpe, style);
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


function results = run_loss_curves(scenario, sdc, base_path, total_value_map, ...
        branch_weights, plot_var, n_grid, log_x, log_y, x_lim, gmpe, style)
    sdc_path = fullfile(base_path, scenario, sdc);
    total_value = total_value_map(sdc);

    fprintf('\n%s\nLoss curves: %s / %s  (variable: %s)\n%s\n', ...
        repmat('=', 1, 70), scenario, sdc, plot_var, repmat('=', 1, 70));

    sims = collect_simulations(sdc_path, total_value, branch_weights, plot_var, gmpe);
    n_sims = numel(sims);
    n_gmpe = gmpe.n_gmpe;
    n_curves = n_sims * n_gmpe;
    fprintf('  Total simulations: %d  ->  total curves (x %d GMPE): %d\n', n_sims, n_gmpe, n_curves);

    % ---------------- Grid of loss values ----------------
    all_x = vertcat(sims.x);
    if isempty(x_lim)
        x_lo = 0;
        x_max = max(all_x);
    else
        x_lo = x_lim(1);
        x_max = x_lim(2);
    end
    if log_x
        pos = all_x(all_x > 0);
        if isempty(pos)
            error('No positive loss value: a logarithmic x axis cannot be used.');
        end
        x_lo = max(x_lo, min(pos));   % log axis cannot start at 0
        grid_l = logspace(log10(x_lo), log10(x_max), n_grid);
    else
        grid_l = linspace(x_lo, x_max, n_grid);
    end

    % ---------------- Exceedance curves P(L > l), one per (simulation, GMPE) ----------------
    P = zeros(n_curves, n_grid);
    curve_sim = zeros(n_curves, 1);    % index of the simulation of each curve
    curve_gmpe = zeros(n_curves, 1);   % GMPE index of each curve
    c = 0;
    for s = 1:n_sims
        for g = 1:n_gmpe
            c = c + 1;
            x = sims(s).x(sims(s).gmpe == g);
            x = x(:);
            P(c, :) = mean(x > grid_l, 1);
            curve_sim(c) = s;
            curve_gmpe(c) = g;
        end
    end

    % ---------------- Median curve (pointwise across all curves) ----------------
    % Weights: branch weight / n. exposure models of the branch, split equally
    % between the GMPEs (1/n_gmpe each). With style.median_weighted = false all
    % curves have the same weight.
    n_per_branch = containers.Map();
    for s = 1:n_sims
        b = sims(s).branch;
        if isKey(n_per_branch, b)
            n_per_branch(b) = n_per_branch(b) + 1;
        else
            n_per_branch(b) = 1;
        end
    end
    w_curve = ones(n_curves, 1);
    if style.median_weighted
        for c = 1:n_curves
            b = sims(curve_sim(c)).branch;
            w_curve(c) = branch_weights(b) / n_per_branch(b) / n_gmpe;
        end
    end
    w_curve = w_curve / sum(w_curve);
    P_median = zeros(1, n_grid);
    for k = 1:n_grid
        P_median(k) = weighted_quantile(P(:, k), w_curve, 0.5);
    end

    % ---------------- Figures: colour version and black/white version ----------------
    output_dir = fullfile(sdc_path, 'results_loss_curves');
    if ~isfolder(output_dir)
        mkdir(output_dir);
    end
    scale_tag = sprintf('X%s_Y%s', ternary(log_x, 'log', 'lin'), ternary(log_y, 'log', 'lin'));

    ctx = struct('grid_l', grid_l, 'P', P, 'P_median', P_median, 'sims', {sims}, ...
        'curve_sim', curve_sim, 'curve_gmpe', curve_gmpe, 'branch_weights', branch_weights, ...
        'plot_var', plot_var, 'log_x', log_x, 'log_y', log_y, 'x_lo', x_lo, 'x_max', x_max, ...
        'gmpe', gmpe, 'style', style);

    versions = {false, ''; true, '_BW'};
    saved = {};
    ref_inner = [];   % plotting area of the colour figure, reused for the B/W one
    for v = 1:size(versions, 1)
        [fig, inner_pos] = build_figure(ctx, versions{v, 1}, ref_inner);
        if v == 1
            ref_inner = inner_pos;
        end
        base_name = sprintf('loss_curves_%s_%s%s', plot_var, scale_tag, versions{v, 2});
        png_file = fullfile(output_dir, [base_name '.png']);
        try
            exportgraphics(fig, png_file, 'Resolution', style.export_dpi);
        catch
            saveas(fig, png_file);   % fallback for MATLAB versions before R2020a
        end
        close(fig);
        saved{end+1} = [base_name '.png']; %#ok<AGROW>
    end

    % all curves (one column per simulation and GMPE), named BranchB_S__GMPEg, e.g. Branch1_1__GMPE1
    sim_sub = strrep({sims.sub_sim}', 'INPUT_', '');
    labels = strcat(sim_sub(curve_sim), '__GMPE', string(curve_gmpe));
    labels = cellstr(labels);
    curves_table = array2table(P', 'VariableNames', matlab.lang.makeValidName(labels));
    curves_table = [table(grid_l', 'VariableNames', {plot_var}), curves_table];
    writetable(curves_table, fullfile(output_dir, sprintf('loss_curves_all_%s.csv', plot_var)));

    median_table = table(grid_l', P_median', 'VariableNames', {plot_var, 'P_median'});
    writetable(median_table, fullfile(output_dir, sprintf('loss_curves_median_%s.csv', plot_var)));

    fprintf('\nSaved in: %s\n', output_dir);
    for k = 1:numel(saved)
        fprintf('  - %s\n', saved{k});
    end
    fprintf('  - loss_curves_all_%s.csv\n', plot_var);
    fprintf('  - loss_curves_median_%s.csv\n', plot_var);

    results = struct('grid', grid_l, 'P', P, 'P_median', P_median, 'curve_sim', curve_sim, ...
        'curve_gmpe', curve_gmpe, 'sims', sims);
end


function [fig, inner_pos] = build_figure(ctx, bw, ref_inner)
% Builds the loss-curve figure.
%   bw = false: curves coloured by fragility branch (line style = GMPE).
%   bw = true : all single curves grey (line style = GMPE) and the median
%               curve thicker and in red.
%   ref_inner : [] -> automatic layout (tiled layout with the legend on top);
%               otherwise the plotting area (InnerPosition, cm) is forced to
%               this value, so that the black/white figure has exactly the same
%               plotting area and size as the colour one. inner_pos returns the
%               plotting area actually used.
    style = ctx.style;
    gmpe = ctx.gmpe;
    n_gmpe = gmpe.n_gmpe;
    n_curves = size(ctx.P, 1);

    branch_names_all = sort(keys(ctx.branch_weights));
    n_br = numel(branch_names_all);
    colors = lines(n_br);
    if style.legend_short_labels
        branch_labels = regexprep(branch_names_all, 'INPUT_Branch(\d+)', '\$B_{$1}\$');
    else
        branch_labels = regexprep(branch_names_all, 'INPUT_Branch(\d+)', 'Branch $1');
    end

    if strcmp(ctx.plot_var, 'losses')
        x_label = 'Loss, $l$ [EUR]';
    else
        x_label = 'Loss ratio, $l$';
    end

    fig_w = style.fig_size_cm(1);
    fig_h = style.fig_size_cm(2);
    fig = figure('Units', 'centimeters', 'Position', [3 3 fig_w fig_h], 'Color', 'w', ...
        'PaperUnits', 'centimeters', 'PaperSize', [fig_w fig_h], ...
        'PaperPosition', [0 0 fig_w fig_h]);
    if isempty(ref_inner)
        tl = tiledlayout(fig, 1, 1, 'TileSpacing', 'tight', 'Padding', 'tight');
        ax = nexttile(tl);
    else
        ax = axes(fig, 'Units', 'centimeters');
        ax.InnerPosition = ref_inner;
    end
    hold(ax, 'on');

    P_plot = ctx.P;
    P_med_plot = ctx.P_median;
    if ctx.log_y
        P_plot(P_plot == 0) = NaN;       % zeros cannot be shown on a log axis
        P_med_plot(P_med_plot == 0) = NaN;
    end

    for c = 1:n_curves
        if bw
            col = [style.bw_gray_level * [1 1 1], style.bw_alpha];
        else
            bi = find(strcmp(branch_names_all, ctx.sims(ctx.curve_sim(c)).branch));
            col = [colors(bi, :) style.line_alpha];
        end
        if bw
            ls = '-';   % B/W version: GMPEs are not differentiated
        else
            ls = style.gmpe_linestyles{ctx.curve_gmpe(c)};
        end
        plot(ax, ctx.grid_l, P_plot(c, :), ls, 'Color', col, 'LineWidth', style.line_width);
    end
    if bw
        plot(ax, ctx.grid_l, P_med_plot, '-', 'Color', style.median_color, ...
            'LineWidth', style.median_line_width);
    end

    set(ax, 'FontName', style.font_name, 'FontSize', style.font_size, 'Box', 'on', ...
        'TickLabelInterpreter', 'latex');
    grid(ax, 'on');

    if ctx.log_x
        set(ax, 'XScale', 'log', 'XLim', [ctx.grid_l(1) ctx.grid_l(end)]);
    else
        set(ax, 'XScale', 'linear', 'XLim', [ctx.x_lo ctx.x_max]);
    end

    if ctx.log_y
        y_min = 10^floor(log10(1 / gmpe.n_gmf_per_gmpe) + 1e-9);   % smallest probability resolvable
        if ~isempty(style.y_min)
            y_min = style.y_min;
        end
        set(ax, 'YScale', 'log', 'YLim', [y_min 1]);
    else
        y_min = 0;
        if ~isempty(style.y_min)
            y_min = style.y_min;
        end
        set(ax, 'YScale', 'linear', 'YLim', [y_min 1]);
    end

    xlabel(ax, x_label, 'Interpreter', 'latex', 'FontName', style.font_name, 'FontSize', style.font_size);
    ylabel(ax, style.y_label, 'Interpreter', 'latex', 'FontName', style.font_name, 'FontSize', style.font_size);

    % ---------------- Legend above the axes (outside), horizontal ----------------
    % dummy opaque handles (the real curves are semi-transparent)
    gmpe_labels = cell(1, n_gmpe);
    for g = 1:n_gmpe
        gmpe_labels{g} = gmpe.names{g};
    end
    if bw
        h = gobjects(2, 1);
        h(1) = plot(ax, NaN, NaN, '-', 'Color', style.bw_gray_level * [1 1 1], ...
            'LineWidth', style.line_width * 2);
        h(2) = plot(ax, NaN, NaN, '-', 'Color', style.median_color, ...
            'LineWidth', style.median_line_width);
        legend_labels = {'Single curves', 'Median'};
        n_cols = style.legend_columns_bw;
    else
        h = gobjects(n_br + n_gmpe, 1);
        for b = 1:n_br
            h(b) = plot(ax, NaN, NaN, '-', 'Color', colors(b, :), 'LineWidth', style.line_width * 2);
        end
        for g = 1:n_gmpe
            h(n_br + g) = plot(ax, NaN, NaN, style.gmpe_linestyles{g}, 'Color', 'k', ...
                'LineWidth', style.line_width * 2);
        end
        legend_labels = [branch_labels(:)', gmpe_labels];
        n_cols = style.legend_columns;
    end
    lgd = legend(ax, h, legend_labels, 'Orientation', 'horizontal', ...
        'NumColumns', n_cols, 'Box', 'off', 'Interpreter', 'latex', ...
        'FontName', style.font_name, 'FontSize', style.font_size);
    if isempty(ref_inner)
        lgd.Layout.Tile = 'north';
        drawnow;
        ax.Units = 'centimeters';
        inner_pos = ax.InnerPosition;
    else
        % legend centred in the band above the (fixed) plotting area
        lgd.Location = 'none';
        lgd.Units = 'centimeters';
        drawnow;
        lp = lgd.Position;
        band_bottom = ref_inner(2) + ref_inner(4);
        band_h = fig_h - band_bottom;
        lgd.Position = [(fig_w - lp(3)) / 2, band_bottom + max(0, (band_h - lp(4)) / 2), lp(3), lp(4)];
        inner_pos = ref_inner;
    end
end


function q = weighted_quantile(values, weights, p)
% Weighted quantile (column vectors values and weights, p in [0,1]):
% smallest value whose cumulative weight reaches p.
    [v, idx] = sort(values);
    w = weights(idx);
    cw = cumsum(w) / sum(w);
    k = find(cw >= p, 1, 'first');
    q = v(k);
end


function out = ternary(cond, a, b)
    if cond
        out = a;
    else
        out = b;
    end
end
