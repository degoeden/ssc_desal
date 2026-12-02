% RUN_DESAL_PLOT
% Loads simulation results across seastates and calls plot_desal_seastates.
%
% Set the configuration block below, then run the script.

% =========================================================================
%  CONFIGURATION
% =========================================================================

PTO_arch   = 'eru';
resistance = '';
membrane   = 'fixed';
feed_x     = 36; 

color_by   = 'rr';
show_legend = false;   % production (bubble size) legend

% Fixed scales so plots of different designs are directly comparable.
% Leave [] to autoscale to this dataset.
prod_max   = [2000];                 % m3/day drawn at the max bubble size
clim_fixed = struct('rr',            [0,0.6], ...   
                    'rrplus',        [0,0.6], ...   
                    'concentration', [250,1200],...
                    'brine',[36,52]);      

% Seastate grid
Hs_vec = [1.7707093836756636 1.4757467428690545 1.1146362808579522 0.8000118789813867 4.635898379970542 2.574394045126751 2.5349366630610004 1.001865613432608 1.0779023831039394 1.1922186822432743 2.063874210861717 1.681761551332142 3.315881129382017 2.732203169230346 6.713700854700875 1.91849027165957 0.9823690678767296 1.3107230273390404 3.193034002888281 3.8642559652928448];
Tp_vec = [13.23112333956173 10.234793700202095 22.584459732902232 13.81664042372318 10.638863524791551 16.56912770411745 9.191129829212345 9.976561213254367 5.855232218554694 13.593014631352435 12.833294612926467 9.84231198249586 10.284139549631792 13.011144410022865 12.274136752136759 7.900205063645171 17.167737568529763 7.344880379199283 8.939529998687709 15.374832971800414];

% =========================================================================
%  LOAD AND PROCESS
% =========================================================================

N          = numel(Hs_vec);
production = nan(1, N);   % m3/day
rr         = nan(1, N);   % (-)
rr_plus    = nan(1, N);   % (-)
perm_conc  = nan(1, N);   % mg/L
brine_conc = nan(1, N);   % g/L
labels     = cell(1, N);
failed     = false(1, N); % loaded, but rejected for excessive backflow

for i = 1:N
    Hs = Hs_vec(i);
    Tp = Tp_vec(i);

    savename = strcat(PTO_arch, resistance, membrane, ...
                      decimalToString(Hs), decimalToString(Tp), ...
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
    t_q    = simout.In_Flow.Time;       % s
    Q_in   = simout.In_Flow.Data;       % m3/s (or consistent flow units)
    Q_perm = simout.Perm_Flow.Data;     % m3/s
    Q_brine= simout.Brine_Flow.Data;    % m3/s

    % --- time-integrate with trapezoid rule ---
    V_in   = trapz(t_q, Q_in);         % total volume in  [m3]
    V_perm = trapz(t_q, Q_perm);       % total permeate   [m3]
    V_brine= trapz(t_q, Q_brine);      % total brine in [m3]
    rr(i) = V_perm / (V_perm+V_brine);

    perm_loss_fraction = (trapz(t_q, max(Q_perm,0)) - V_perm)/trapz(t_q, max(Q_perm,0));

    % --- daily production: scale permeate volume to a 24-hour equivalent ---
    sim_duration_s     = t_q(end) - t_q(1);
    production(i)      = V_perm / sim_duration_s * 86400;   % m3/day

    % --- RR+: permeate / total inlet (feedwater that entered the system) ---
    rr_plus(i) = V_perm / V_in;

    % --- permeate concentration: flow-weighted mean over the run [g/L] ---
    if strcmpi(color_by, 'concentration')
        c_perm = simout.Perm_Concentration.Data;   % g/L
        perm_conc(i) = trapz(t_q, c_perm .* Q_perm) / V_perm * 1e3; % mg/L
    end

    if strcmpi(color_by, 'brine')
        c_brine = simout.Brine_Concentration.Data;   % g/L
        brine_conc(i) = trapz(t_q, c_brine .* Q_brine) / V_brine; % mg/L
    end

    % Too little energy transfer: heavy permeate backflow, so the PTO cant
    % consistently drive desalination. Kept for plotting as an x.
    if perm_loss_fraction >= 0.1
        failed(i)     = true;
        production(i) = NaN;
        rr_plus(i)    = NaN;
        perm_conc(i)  = NaN;
        continue
    end

    labels{i} = sprintf('SS%d', i);
end

% --- split seastates: valid (bubbles), failed (x markers), missing (dropped) ---
valid      = ~isnan(production);
Hs_failed  = Hs_vec(failed);
Tp_failed  = Tp_vec(failed);
Hs_plot    = Hs_vec(valid);
Tp_plot    = Tp_vec(valid);
prod_plot  = production(valid);
rr_plot    = rr(valid);
rrplus_plot= rr_plus(valid);
conc_plot  = perm_conc(valid);
brine_plot = brine_conc(valid);
lbl_plot   = labels(valid);

if sum(valid) == 0
    error('No seastate files were loaded successfully. Check paths and naming.');
end

% =========================================================================
%  PLOT
% =========================================================================

if strcmpi(color_by, 'concentration')
    color_plot  = conc_plot;
    color_label = 'Permeate concentration (mg/L)';
    color_lim   = clim_fixed.concentration;
elseif strcmpi(color_by, 'brine')
    color_plot  = brine_plot;
    color_label = 'Brine concentration (g/L)';
    color_lim   = clim_fixed.brine;
elseif strcmpi(color_by, 'rr+')
    color_plot  = rrplus_plot;
    color_label = 'RR+ (-)';
    color_lim   = clim_fixed.rrplus;
else
    color_plot = rr_plot;
    color_label = 'RR (-)';
    color_lim   = clim_fixed.rr;
end

fig = plot_desal_seastates(Hs_plot, Tp_plot, prod_plot, color_plot, ...
          'ColorBy',         color_by, ...
          'ProductionMax',   prod_max, ...
          'CLim',            color_lim, ...
          'Labels',          lbl_plot, ...
          'ProductionLabel', 'm^3/day', ...
          'RRLabel',         color_label, ...
          'FailedHs',        Hs_failed, ...
          'FailedTp',        Tp_failed, ...
          'ShowLegend',      show_legend, ...
          'Title',           sprintf('Wave desal performance — %s %s %s', ...
                                     PTO_arch, resistance, membrane));

exportgraphics(fig, [color_by,PTO_arch,resistance,'.png'], 'Resolution', 150);


function str = decimalToString(num)
    str = replace(sprintf("%.2f", num), ".", "_");
end