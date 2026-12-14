function draw_production_legend(ax, prod_max, max_area, show_failed, ref_prods, font_sz)
% DRAW_PRODUCTION_LEGEND  Bubble-size legend anchored to an axes' upper-right corner.
%
%   draw_production_legend(ax, prod_max, max_area, show_failed)
%   draw_production_legend(ax, prod_max, max_area, show_failed, ref_prods)
%   draw_production_legend(ax, prod_max, max_area, show_failed, ref_prods, font_sz)
%
%   ax          Axes to anchor the legend to (may live in a tiledlayout)
%   prod_max    Production (m^3/day) drawn at max_area
%   max_area    Bubble area (pt^2) for prod_max (plot_desal_seastates MaxBubbleArea)
%   show_failed Add a 'Not recommended' row with a grey x
%   ref_prods   Production values to show (default: prod_max * [0.25 0.5 1])
%   font_sz     Legend font size in pt (default: 8); text box sizes scale with it
%
%   The legend is built from figure annotations in points so circle sizes
%   match the scatter bubbles exactly (scatter SizeData is area in pt^2 ->
%   diameter = sqrt(area)). Call it after the figure layout is final
%   (colourbars, titles, labels added), since annotations do not follow the
%   axes if it moves afterwards.

    if nargin < 5 || isempty(ref_prods)
        ref_prods = prod_max .* [0.25; 0.5; 1];
    end
    if nargin < 6 || isempty(font_sz)
        font_sz = 8;
    end
    ref_prods = ref_prods(:);
    fig       = ancestor(ax, 'figure');
    fail_color = [0.45 0.45 0.45];

    % axes plot box in figure points (works inside tiledlayouts too)
    drawnow;
    ax_pos = getpixelposition(ax, true) * 72 / get(groot, 'ScreenPixelsPerInch');

    ref_d     = sqrt(ref_prods ./ prod_max) .* sqrt(max_area);   % circle diameters (pt)
    x_size    = 9;     % matches 'x' MarkerSize
    pad       = 6;     % inner padding of the box (pt)
    gap       = 3;     % vertical space between rows (pt)
    fs_scale  = font_sz / 8;          % layout below was tuned for 8 pt text
    line_h    = 12 * fs_scale;        % min height of a text row (pt)
    title_h   = line_h;               % height of the 'Production' title row (pt)
    text_w    = 70 * fs_scale;        % label column width (pt)
    text_gap  = 6;     % symbol column -> label column (pt)

    sym_w      = max([ref_d; x_size]);                  % symbol column width
    row_hs     = max(ref_d, line_h);                    % one row per circle
    labels_txt = arrayfun(@(v) sprintf('%.0f m^3/day', v), ref_prods, ...
                          'UniformOutput', false);
    if show_failed
        row_hs     = [row_hs; line_h];
        labels_txt = [labels_txt; {'Not recommended'}];
    end
    n_rows = numel(row_hs);

    box_w = pad + sym_w + text_gap + text_w + pad;
    box_h = pad + title_h + sum(row_hs) + gap*(n_rows-1) + pad;
    box_x = ax_pos(1) + ax_pos(3) - box_w - 4;         % 4 pt in from axes edge
    box_y = ax_pos(2) + ax_pos(4) - box_h - 4;

    annotation(fig, 'rectangle', 'Units', 'points', 'Position', [box_x, box_y, box_w, box_h], ...
        'FaceColor', 'w', 'EdgeColor', [0.8 0.8 0.8], 'LineWidth', 0.5);

    annotation(fig, 'textbox', 'Units', 'points', 'Position', ...
        [box_x + pad, box_y + box_h - pad - title_h, box_w - 2*pad, title_h], ...
        'String', 'Production', 'FontSize', font_sz, 'FontWeight', 'bold', ...
        'Margin', 0, 'VerticalAlignment', 'middle', 'EdgeColor', 'none');

    sym_cx  = box_x + pad + sym_w/2;                    % shared symbol centre x
    txt_x   = box_x + pad + sym_w + text_gap;
    row_top = box_y + box_h - pad - title_h;
    for k = 1:n_rows
        cy = row_top - row_hs(k)/2;                     % row centre y

        if k <= numel(ref_d)
            d = ref_d(k);
            annotation(fig, 'ellipse', 'Units', 'points', 'Position', [sym_cx - d/2, cy - d/2, d, d], ...
                'FaceColor', [0.6 0.6 0.6], 'EdgeColor', 'w', 'LineWidth', 0.8);
        else
            % draw the 'x' as two lines so it is exactly centred
            h = x_size/2 * 0.75;
            annotation(fig, 'line', 'Units', 'points', 'Position', [sym_cx - h, cy - h, 2*h,  2*h], ...
                'Color', fail_color, 'LineWidth', 1.6);
            annotation(fig, 'line', 'Units', 'points', 'Position', [sym_cx - h, cy + h, 2*h, -2*h], ...
                'Color', fail_color, 'LineWidth', 1.6);
        end

        annotation(fig, 'textbox', 'Units', 'points', ...
            'Position', [txt_x, cy - row_hs(k)/2, text_w, row_hs(k)], ...
            'String', labels_txt{k}, 'FontSize', font_sz, ...
            'Margin', 0, 'VerticalAlignment', 'middle', 'EdgeColor', 'none');

        row_top = row_top - row_hs(k) - gap;
    end
end
