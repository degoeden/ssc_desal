function fig = plot_desal_seastates(Hs, Tp, production, rr_plus, varargin)
% PLOT_DESAL_SEASTATES  Bubble chart of wave-driven desalination performance.
%
%   fig = plot_desal_seastates(Hs, Tp, production, rr_plus)
%   fig = plot_desal_seastates(Hs, Tp, production, rr_plus, Name, Value, ...)
%   fig = plot_desal_seastates(Hs, Tp, production, conc, 'ColorBy', 'concentration')
%
%   Positional inputs (all length-N vectors)
%   ----------------------------------------
%   Hs          Significant wave height (m)
%   Tp          Peak wave period (s)
%   production  Daily water production (m3/day)  -> bubble size
%   rr_plus     Modified recovery ratio RR+ (-)  -> bubble colour
%               (or permeate concentration when 'ColorBy' is 'concentration')
%
%   Optional name-value arguments
%   -----------------------------
%   ColorBy         'rr' or 'concentration'. Sets the default colormap
%                   ('nebula' / 'winter') and colourbar label; explicit
%                   'Colormap' / 'RRLabel' values still take precedence.  (default: 'rr')
%   Labels          Cell array of strings, e.g. {'SS1','SS2',...}  (default: none)
%   Colormap        Colormap name or Nx3 matrix                     (default: 'nebula')
%   MaxBubbleArea   Max marker area in pt^2                         (default: 800)
%   ProductionMax   Production (m^3/day) drawn at MaxBubbleArea. Fix this
%                   across plots for comparable bubble sizes.       (default: max(production))
%   CLim            [lo hi] colour limits. Fix this across plots for
%                   comparable colours.                             (default: data range)
%   ProductionLabel Legend title for bubble size                    (default: 'm^3/day')
%   RRLabel         Colourbar label                                 (default: 'RR+ (-)')
%   Title           Plot title                                      (default: see below)
%   Ax              Existing axes handle to draw into               (default: new figure)
%   FailedHs/FailedTp  Hs/Tp of seastates with too little energy transfer
%                   to drive desalination; drawn as grey 'x'        (default: none)
%   ShowLegend      Draw the production (bubble size) legend        (default: true)
%   ShowColorbar    Draw this axes' own colourbar                   (default: true)
%   ShowAxisLabels  Draw this axes' x/y labels                      (default: true)
%   ShowXTickLabels / ShowYTickLabels  Tick numbers on each axis    (default: true)
%   XLim / YLim     Fixed axis limits (shared across panels)        (default: padded data range)
%
%   Title is drawn above the axes only when non-empty. For multi-panel
%   figures turn off the per-axes colourbar/labels/legend and draw shared
%   ones instead (see run_desal_plot.m and draw_production_legend.m).
%
%   Output
%   ------
%   fig             Figure handle
%
%   Example
%   -------
%   fig = plot_desal_seastates(Hs, Tp, production, rr_plus, ...
%             'Labels', cellstr("SS" + string(1:20)));
%   exportgraphics(fig, 'seastate_performance.png', 'Resolution', 150);

    % --- input parsing ---
    p = inputParser;
    addRequired(p, 'Hs',         @(x) isnumeric(x) && isvector(x));
    addRequired(p, 'Tp',         @(x) isnumeric(x) && isvector(x));
    addRequired(p, 'production', @(x) isnumeric(x) && isvector(x));
    addRequired(p, 'rr_plus',    @(x) isnumeric(x) && isvector(x));
    addParameter(p, 'ColorBy',         'rr',      @(x) any(strcmpi(x, {'rr','rr+','concentration','brine'})));
    addParameter(p, 'Labels',          [],        @(x) iscell(x) || isstring(x));
    addParameter(p, 'Colormap',        'jet',  @(x) ischar(x) || isstring(x) || (isnumeric(x) && size(x,2)==3));
    addParameter(p, 'MaxBubbleArea',   1600,       @isnumeric);
    addParameter(p, 'ProductionMax',   [],        @(x) isempty(x) || (isnumeric(x) && isscalar(x) && x > 0));
    addParameter(p, 'CLim',            [],        @(x) isempty(x) || (isnumeric(x) && numel(x)==2 && x(2) > x(1)));
    addParameter(p, 'ProductionLabel', 'm^3/day', @(x) ischar(x) || isstring(x));
    addParameter(p, 'RRLabel',         'RR+ (-)', @(x) ischar(x) || isstring(x));
    addParameter(p, 'Title',           '',        @(x) ischar(x) || isstring(x));
    addParameter(p, 'Ax',             [],         @(x) isempty(x) || isa(x,'matlab.graphics.axis.Axes'));
    addParameter(p, 'FailedHs',       [],         @(x) isempty(x) || (isnumeric(x) && isvector(x)));
    addParameter(p, 'FailedTp',       [],         @(x) isempty(x) || (isnumeric(x) && isvector(x)));
    addParameter(p, 'ShowLegend',     true,       @(x) islogical(x) || isnumeric(x));
    addParameter(p, 'ShowColorbar',   true,       @(x) islogical(x) || isnumeric(x));
    addParameter(p, 'ShowAxisLabels', true,       @(x) islogical(x) || isnumeric(x));
    addParameter(p, 'ShowXTickLabels',true,       @(x) islogical(x) || isnumeric(x));
    addParameter(p, 'ShowYTickLabels',true,       @(x) islogical(x) || isnumeric(x));
    addParameter(p, 'XLim',           [],         @(x) isempty(x) || (isnumeric(x) && numel(x)==2));
    addParameter(p, 'YLim',           [],         @(x) isempty(x) || (isnumeric(x) && numel(x)==2));
    parse(p, Hs, Tp, production, rr_plus, varargin{:});
    opt = p.Results;

    % --- colour-variable defaults ---
    if strcmpi(opt.ColorBy, 'concentration')
        if ismember('Colormap', p.UsingDefaults), opt.Colormap = 'nebula'; end
        if ismember('RRLabel',  p.UsingDefaults), opt.RRLabel  = 'Permeate concentration (mg/L)'; end
    end

    if strcmpi(opt.ColorBy, 'brine')
        if ismember('Colormap', p.UsingDefaults), opt.Colormap = 'nebula'; end
        if ismember('RRLabel',  p.UsingDefaults), opt.RRLabel  = 'Brine concentration (g/L)'; end
    end

    % --- flatten to column vectors ---
    Hs         = opt.Hs(:);
    Tp         = opt.Tp(:);
    production = opt.production(:);
    rr_plus    = opt.rr_plus(:);
    N = numel(Hs);

    if ~isequal(numel(Tp), numel(production), numel(rr_plus), N)
        error('plot_desal_seastates:inputSize', ...
              'Hs, Tp, production and rr_plus must all be the same length.');
    end

    Hs_fail = opt.FailedHs(:);
    Tp_fail = opt.FailedTp(:);
    if numel(Hs_fail) ~= numel(Tp_fail)
        error('plot_desal_seastates:failedSize', ...
              'FailedHs and FailedTp must be the same length.');
    end
    has_failed = ~isempty(Hs_fail);

    % --- bubble areas (proportional to production) ---
    if isempty(opt.ProductionMax)
        prod_max = max(production);
    else
        prod_max = opt.ProductionMax;
        if max(production) > prod_max
            warning('plot_desal_seastates:prodExceedsMax', ...
                'Max production (%.3g) exceeds ProductionMax (%.3g); some bubbles exceed MaxBubbleArea.', ...
                max(production), prod_max);
        end
    end
    area = (production ./ prod_max) .* opt.MaxBubbleArea;

    % --- axes / figure ---
    if isempty(opt.Ax)
        fig = figure('Color', 'w');
        ax  = axes(fig);
    else
        ax  = opt.Ax;
        fig = ancestor(ax, 'figure');   % Parent may be a tiledlayout
    end

    % --- scatter plot ---
    sc = scatter(ax, Tp, Hs, area, rr_plus, 'filled', ...
        'MarkerEdgeColor', 'w', 'LineWidth', 0.8, 'MarkerFaceAlpha', 0.88);

    % --- seastates with too little energy transfer (heavy backflow) ---
    fail_color = [0.45 0.45 0.45];
    if has_failed
        hold(ax, 'on');
        plot(ax, Tp_fail, Hs_fail, 'x', 'Color', fail_color, ...
            'MarkerSize', 9, 'LineWidth', 1.6);
        hold(ax, 'off');
    end

    % --- colourmap ---
    colormap(ax, opt.Colormap);
    if ~isempty(opt.CLim)
        clim(ax, opt.CLim);
    else
        c_lo = min(rr_plus);  c_hi = max(rr_plus);
        if c_hi > c_lo, clim(ax, [c_lo, c_hi]); end
    end

    if opt.ShowColorbar
        cb = colorbar(ax);
        cb.Label.String   = opt.RRLabel;
        cb.Label.FontSize = 10;
        cb.FontSize       = 9;
    end

    % --- seastate labels inside bubbles ---
    %if ~isempty(opt.Labels)
    %    lbls = opt.Labels;
    %    if isstring(lbls), lbls = cellstr(lbls); end
    %    for i = 1:N
    %        text(ax, Tp(i), Hs(i), lbls{i}, ...
    %            'HorizontalAlignment', 'center', ...
    %            'VerticalAlignment',   'middle', ...
    %            'FontSize', 7, 'FontWeight', 'bold', 'Color', 'w');
    %    end
    %end

    % --- labels and formatting ---
    if opt.ShowAxisLabels
        xlabel(ax, 'Peak wave period  \itT_p\rm  (s)',          'FontSize', 10);
        ylabel(ax, 'Significant wave height  \itH_s\rm  (m)',   'FontSize', 10);
    end
    if strlength(string(opt.Title)) > 0
        title(ax, opt.Title, 'FontSize', 11, 'FontWeight', 'normal');
    end
    grid(ax, 'on');
    ax.GridLineStyle    = '--';
    ax.GridAlpha        = 0.4;
    ax.TickDir          = 'out';
    ax.FontSize         = 9;
    ax.Box              = 'off';

    % pad axes so edge bubbles are not clipped
    % (include failed seastates so their markers aren't clipped)
    Tp_all = [Tp; Tp_fail];
    Hs_all = [Hs; Hs_fail];
    x_pad = (max(Tp_all) - min(Tp_all)) * 0.08;
    y_pad = (max(Hs_all) - min(Hs_all)) * 0.12;
    if isempty(opt.XLim)
        xlim(ax, [min(Tp_all) - x_pad,       max(Tp_all) + x_pad]);
    else
        xlim(ax, opt.XLim);
    end
    if isempty(opt.YLim)
        ylim(ax, [max(0, min(Hs_all)-y_pad),  max(Hs_all) + y_pad]);
    else
        ylim(ax, opt.YLim);
    end
    if ~opt.ShowXTickLabels, ax.XTickLabel = {}; end
    if ~opt.ShowYTickLabels, ax.YTickLabel = {}; end

    % --- manual bubble size legend ---
    if ~opt.ShowLegend
        return
    end

    % With a fixed ProductionMax the legend uses fixed reference values so it
    % is identical across plots; otherwise it shows this dataset's min/median/max.
    if isempty(opt.ProductionMax)
        ref_prods = [min(production); median(production); max(production)];
    else
        ref_prods = [];
    end
    draw_production_legend(ax, prod_max, opt.MaxBubbleArea, has_failed, ref_prods);
end
