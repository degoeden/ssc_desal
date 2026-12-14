% RUN_DESAL_PLOT
% Loads simulation results across seastates for several PTO designs and
% draws one bubble-chart panel per design (via plot_desal_seastates), with a
% shared colourbar, shared axis labels and a single production legend.
%
% Set the configuration block below, then run the script.

% =========================================================================
%  CONFIGURATION
% =========================================================================

% One panel per design, filled row by row (2 columns).
designs = struct( ...
    'arch',       {'basic', 'basic', 'bro', 'eru'}, ...
    'resistance', {'low',   'high',  '',    ''   }, ...
    'name',       {'Basic (low brine resistance)', 'Basic (high brine resistance)', ...
                   'BRO', 'ERU'});

membrane   = 'fixed';
feed_x     = 36;

color_by   = 'rr+';   % 'rr' | 'rr+' | 'concentration' | 'brine'
legend_panel = 1;               % panel that carries the production legend
out_file   = fullfile([color_by '.png']);

% Font sizes (pt)
fs_tick    = 14;                % tick numbers (panels + colourbar)
fs_title   = 16;                % panel titles
fs_label   = 18;                % shared axis labels + colourbar label
fs_legend  = 14;                % production legend text
cb_label_shift = 0.8;           % move colourbar label right (in colourbar widths)

% Fixed scales so all panels (and figures) are directly comparable.
% Leave [] to autoscale across the loaded designs.
prod_max   = 2000;              % m3/day drawn at the max bubble size
max_area   = 1600;              % pt^2 bubble area for prod_max
clim_fixed = struct('rr',            [0,0.6], ...
                    'rrplus',        [0,0.6], ...
                    'concentration', [250,1200], ...
                    'brine',         [36,52]);

% Seastate grid
Hs_vec = [1.7707093836756636 1.4757467428690545 1.1146362808579522 0.8000118789813867 4.635898379970542 2.574394045126751 2.5349366630610004 1.001865613432608 1.0779023831039394 1.1922186822432743 2.063874210861717 1.681761551332142 3.315881129382017 2.732203169230346 6.713700854700875 1.91849027165957 0.9823690678767296 1.3107230273390404 3.193034002888281 3.8642559652928448];
Tp_vec = [13.23112333956173 10.234793700202095 22.584459732902232 13.81664042372318 10.638863524791551 16.56912770411745 9.191129829212345 9.976561213254367 5.855232218554694 13.593014631352435 12.833294612926467 9.84231198249586 10.284139549631792 13.011144410022865 12.274136752136759 7.900205063645171 17.167737568529763 7.344880379199283 8.939529998687709 15.374832971800414];

% =========================================================================
%  LOAD AND PROCESS
% =========================================================================

switch lower(color_by)
    case 'concentration'
        color_label = 'Permeate concentration (mg/L)';  color_lim = clim_fixed.concentration;
    case 'brine'
        color_label = 'Brine concentration (g/L)';      color_lim = clim_fixed.brine;
    case 'rr+'
        color_label = 'RR+ (-)';                        color_lim = clim_fixed.rrplus;
    otherwise
        color_label = 'RR (-)';                         color_lim = clim_fixed.rr;
end

n_designs = numel(designs);
D = cell(1, n_designs);
for k = 1:n_designs
    D{k} = load_design(designs(k).arch, designs(k).resistance, membrane, ...
                       feed_x, Hs_vec, Tp_vec, color_by);
end
loaded = ~cellfun(@isempty, D);
if ~any(loaded)
    error('No seastate files were loaded for any design. Check paths and naming.');
end

if isempty(prod_max)
    prod_max = max(cellfun(@(d) max(d.production), D(loaded)));
end
any_failed = any(cellfun(@(d) any(d.failed), D(loaded)));

% Shared axis limits: whole seastate grid, padded so edge bubbles aren't clipped
x_pad = (max(Tp_vec) - min(Tp_vec)) * 0.08;
y_pad = (max(Hs_vec) - min(Hs_vec)) * 0.12;
x_lim = [min(Tp_vec) - x_pad,          max(Tp_vec) + x_pad];
y_lim = [max(0, min(Hs_vec) - y_pad),  max(Hs_vec) + y_pad];

% =========================================================================
%  PLOT
% =========================================================================

n_cols = min(2, n_designs);
n_rows = ceil(n_designs / n_cols);

fig = figure('Color', 'w', 'Units', 'pixels', ...
             'Position', [100 100 560*n_cols 400*n_rows + 60]);
tl  = tiledlayout(fig, n_rows, n_cols, 'TileSpacing', 'tight', 'Padding', 'compact');

ax = gobjects(1, n_designs);
for k = 1:n_designs
    ax(k) = nexttile(tl, k);
    row   = ceil(k / n_cols);
    col   = k - (row-1)*n_cols;
    % bottom tick numbers on the lowest panel in each column
    is_bottom = (k + n_cols > n_designs);
    panel_title = sprintf('(%c) %s', 'a' + k - 1, designs(k).name);

    if ~loaded(k)
        ax(k).FontSize = fs_tick;
        title(ax(k), panel_title, 'FontSize', fs_title, 'FontWeight', 'bold');
        text(ax(k), 0.5, 0.5, 'no data', 'Units', 'normalized', 'FontSize', fs_tick, ...
             'HorizontalAlignment', 'center', 'Color', [0.5 0.5 0.5]);
        xlim(ax(k), x_lim);  ylim(ax(k), y_lim);
        continue
    end

    d = D{k};
    plot_desal_seastates(d.Hs, d.Tp, d.production, d.color, ...
          'Ax',              ax(k), ...
          'ColorBy',         color_by, ...
          'ProductionMax',   prod_max, ...
          'MaxBubbleArea',   max_area, ...
          'CLim',           color_lim, ...
          'RRLabel',         color_label, ...
          'FailedHs',        d.Hs_failed, ...
          'FailedTp',        d.Tp_failed, ...
          'Title',           panel_title, ...
          'XLim',            x_lim, ...
          'YLim',            y_lim, ...
          'ShowXTickLabels', is_bottom, ...
          'ShowYTickLabels', col == 1, ...
          'ShowColorbar',    false, ...
          'ShowAxisLabels',  false, ...
          'ShowLegend',      false);

    % override the helper's default fonts
    ax(k).FontSize         = fs_tick;
    ax(k).Title.FontSize   = fs_title;
    ax(k).Title.FontWeight = 'bold';
end

% shared colourbar (all panels use the same colormap and CLim)
cb = colorbar(ax(find(loaded, 1)));
cb.Layout.Tile    = 'east';
cb.Label.String   = color_label;
cb.FontSize         = fs_tick;
cb.Label.FontSize   = fs_label;
cb.Label.FontWeight = 'bold';
% MATLAB leaves too little room for the bigger tick numbers; nudge the label
% out, and shrink the layout so the moved label still fits inside the figure
% (the layout stops reserving space for a manually positioned label)
drawnow;
cb_px     = getpixelposition(cb, true);
margin_px = ceil(cb_label_shift * cb_px(3) + 2*fs_label);  % shift + label height, generous (exportgraphics crops the excess)
fig_px    = getpixelposition(fig);
tl.Units         = 'normalized';
tl.OuterPosition = [0 0 1 - margin_px/fig_px(3) 1];
drawnow;
cb.Label.Position(1) = cb.Label.Position(1) + cb_label_shift;

xlabel(tl, 'Peak wave period  \itT_p\rm  (s)',        'FontSize', fs_label, 'FontWeight', 'bold');
ylabel(tl, 'Significant wave height  \itH_s\rm  (m)', 'FontSize', fs_label, 'FontWeight', 'bold');

% legend last, once the layout has stopped moving
draw_production_legend(ax(legend_panel), prod_max, max_area, any_failed, [], fs_legend);

exportgraphics(fig, out_file, 'Resolution', 150);
fprintf('Saved %s\n', out_file);


% =========================================================================
%  LOCAL FUNCTIONS
% =========================================================================

function d = load_design(PTO_arch, resistance, membrane, feed_x, Hs_vec, Tp_vec, color_by)
% Load every seastate for one design. Returns [] if nothing was found.
    N          = numel(Hs_vec);
    production = nan(1, N);   % m3/day
    rr         = nan(1, N);   % (-)
    rr_plus    = nan(1, N);   % (-)
    perm_conc  = nan(1, N);   % mg/L
    brine_conc = nan(1, N);   % g/L
    failed     = false(1, N); % loaded, but rejected for excessive backflow

    for i = 1:N
        savename = strcat(PTO_arch, resistance, membrane, ...
                          decimalToString(Hs_vec(i)), decimalToString(Tp_vec(i)), ...
                          decimalToString(feed_x));
        fpath = "data/completed/" + savename + ".mat";

        if ~isfile(fpath)
            warning('File not found, skipping: %s', fpath);
            continue
        end

        S = load(fpath);
        if isfield(S, 'simout')
            simout = S.simout;
        elseif isfield(S, 'simout1')
            simout = S.simout1;
        elseif isfield(S, 'simout2')
            simout = S.simout2;
        else
            warning('No simout variable in %s, skipping', fpath);
            continue
        end

        % --- extract timeseries ---
        t_q     = simout.In_Flow.Time;       % s
        Q_in    = simout.In_Flow.Data;       % m3/s
        Q_perm  = simout.Perm_Flow.Data;     % m3/s
        Q_brine = simout.Brine_Flow.Data;    % m3/s

        % --- time-integrate with trapezoid rule ---
        V_in    = trapz(t_q, Q_in);          % total volume in  [m3]
        V_perm  = trapz(t_q, Q_perm);        % total permeate   [m3]
        V_brine = trapz(t_q, Q_brine);       % total brine      [m3]

        % Too little energy transfer: heavy permeate backflow, so the PTO cant
        % consistently drive desalination. Kept for plotting as an x.
        perm_loss_fraction = (trapz(t_q, max(Q_perm,0)) - V_perm) / trapz(t_q, max(Q_perm,0));
        if perm_loss_fraction >= 0.1
            failed(i) = true;
            continue
        end

        rr(i)      = V_perm / (V_perm + V_brine);
        rr_plus(i) = V_perm / V_in;                              % permeate / feedwater in
        production(i) = V_perm / (t_q(end) - t_q(1)) * 86400;    % m3/day

        if strcmpi(color_by, 'concentration')   % flow-weighted mean [mg/L]
            c_perm = simout.Perm_Concentration.Data;            % g/L
            perm_conc(i) = trapz(t_q, c_perm .* Q_perm) / V_perm * 1e3;
        end
        if strcmpi(color_by, 'brine')           % flow-weighted mean [g/L]
            c_brine = simout.Brine_Concentration.Data;          % g/L
            brine_conc(i) = trapz(t_q, c_brine .* Q_brine) / V_brine;
        end
    end

    valid = ~isnan(production);
    if ~any(valid) && ~any(failed)
        d = [];
        return
    end

    switch lower(color_by)
        case 'concentration', c = perm_conc;
        case 'brine',         c = brine_conc;
        case 'rr+',           c = rr_plus;
        otherwise,            c = rr;
    end

    d.Hs         = Hs_vec(valid);
    d.Tp         = Tp_vec(valid);
    d.production = production(valid);
    d.color      = c(valid);
    d.failed     = failed;
    d.Hs_failed  = Hs_vec(failed);
    d.Tp_failed  = Tp_vec(failed);
end

function str = decimalToString(num)
    str = replace(sprintf("%.2f", num), ".", "_");
end
