/* KlikBeres Admin Charts — 100% Offline Pure Vanilla JS Canvas Renderer
 * Palet Eco Green: #1B4332, #2D6A4F, #52B788, #95D5B2, #E9C46A, #D64545
 */
(function (global) {
    'use strict';

    var PALETTE = [
        '#1B4332',
        '#2D6A4F',
        '#52B788',
        '#95D5B2',
        '#E9C46A',
        '#D64545',
        '#3A86A8',
        '#74C69D'
    ];

    var FONT_SANS = "system-ui, -apple-system, BlinkMacSystemFont, 'Segoe UI', sans-serif";
    var FONT_MONO = "ui-monospace, SFMono-Regular, Menlo, Consolas, monospace";

    function formatNumber(n) {
        return Math.round(Number(n) || 0).toString().replace(/\B(?=(\d{3})+(?!\d))/g, '.');
    }

    function formatRupiah(n) {
        return 'Rp ' + formatNumber(n);
    }

    function escapeHtml(str) {
        return String(str)
            .replace(/&/g, '&amp;')
            .replace(/</g, '&lt;')
            .replace(/>/g, '&gt;')
            .replace(/"/g, '&quot;');
    }

    function createTooltip(container) {
        var existing = container.querySelector('.hc-chart-tooltip');
        if (existing) return existing;

        var tip = document.createElement('div');
        tip.className = 'hc-chart-tooltip';
        tip.setAttribute('aria-hidden', 'true');
        container.appendChild(tip);
        return tip;
    }

    function positionTooltip(tip, container, x, y, html) {
        tip.innerHTML = html;
        tip.classList.add('is-visible');

        var cw = container.clientWidth;
        var tw = tip.offsetWidth;
        var th = tip.offsetHeight;

        var left = x + 14;
        if (left + tw > cw - 8) {
            left = Math.max(8, x - tw - 14);
        }
        var top = Math.max(8, y - th - 12);
        tip.style.left = left + 'px';
        tip.style.top = top + 'px';
    }

    function hideTooltip(tip) {
        tip.classList.remove('is-visible');
    }

    function setupCanvas(canvas) {
        var rect = canvas.parentElement.getBoundingClientRect();
        var width = Math.max(240, Math.floor(rect.width));
        var height = Math.max(180, parseInt(canvas.dataset.height || '260', 10));
        var dpr = Math.min(window.devicePixelRatio || 1, 2);

        canvas.width = Math.floor(width * dpr);
        canvas.height = Math.floor(height * dpr);
        canvas.style.width = width + 'px';
        canvas.style.height = height + 'px';

        var ctx = canvas.getContext('2d');
        ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
        return { ctx: ctx, width: width, height: height };
    }

    function computeNiceMax(maxVal) {
        if (maxVal <= 4) return 4;
        var step = Math.ceil(maxVal / 4);
        if (step > 5) {
            var mag = Math.pow(10, Math.floor(Math.log10(step)));
            step = Math.ceil(step / mag) * mag;
        }
        return step * 4;
    }

    function drawRoundedTopRect(ctx, x, y, w, h, r) {
        if (h <= 0 || w <= 0) return;
        var radius = Math.min(r, w / 2, h);
        ctx.beginPath();
        ctx.moveTo(x, y + h);
        ctx.lineTo(x, y + radius);
        ctx.quadraticCurveTo(x, y, x + radius, y);
        ctx.lineTo(x + w - radius, y);
        ctx.quadraticCurveTo(x + w, y, x + w, y + radius);
        ctx.lineTo(x + w, y + h);
        ctx.closePath();
        ctx.fill();
    }

    // ---------------------------------------------------------
    // 1. Bar Chart — Pesanan Harian (14 hari terakhir)
    // ---------------------------------------------------------
    function renderBarChart(canvasId, data) {
        var canvas = document.getElementById(canvasId);
        if (!canvas || !Array.isArray(data)) return;

        var container = canvas.parentElement;
        var tooltip = createTooltip(container);
        var hoverIndex = -1;
        var barBoxes = [];

        function draw() {
            var setup = setupCanvas(canvas);
            var ctx = setup.ctx;
            var W = setup.width;
            var H = setup.height;

            ctx.clearRect(0, 0, W, H);

            var pad = { top: 18, right: 16, bottom: 38, left: 40 };
            var plotW = W - pad.left - pad.right;
            var plotH = H - pad.top - pad.bottom;

            var maxOrders = 0;
            for (var i = 0; i < data.length; i++) {
                if (data[i].orders > maxOrders) maxOrders = data[i].orders;
            }
            var niceMax = computeNiceMax(maxOrders);
            var steps = 4;

            // Gridlines + Y-axis labels
            ctx.font = '600 11px ' + FONT_MONO;
            ctx.textAlign = 'right';
            ctx.textBaseline = 'middle';
            for (var s = 0; s <= steps; s++) {
                var val = Math.round((niceMax / steps) * s);
                var y = pad.top + plotH - (plotH * (s / steps));

                ctx.strokeStyle = s === 0 ? '#D9D2C5' : '#EFECE4';
                ctx.lineWidth = 1;
                ctx.beginPath();
                ctx.moveTo(pad.left, y);
                ctx.lineTo(pad.left + plotW, y);
                ctx.stroke();

                ctx.fillStyle = '#607268';
                ctx.fillText(String(val), pad.left - 8, y);
            }

            barBoxes = [];
            var count = Math.max(1, data.length);
            var slotW = plotW / count;
            var barW = Math.max(8, Math.min(28, slotW * 0.58));

            for (var idx = 0; idx < data.length; idx++) {
                var item = data[idx];
                var centerX = pad.left + slotW * idx + slotW / 2;
                var bx = centerX - barW / 2;
                var bh = niceMax > 0 ? (item.orders / niceMax) * plotH : 0;
                var by = pad.top + plotH - bh;
                var isHover = idx === hoverIndex;

                barBoxes.push({
                    x: pad.left + slotW * idx,
                    w: slotW,
                    cx: centerX,
                    topY: by,
                    item: item
                });

                if (isHover) {
                    ctx.fillStyle = 'rgba(216, 243, 220, 0.45)';
                    ctx.fillRect(pad.left + slotW * idx + 2, pad.top, slotW - 4, plotH);
                }

                if (bh > 0) {
                    var grad = ctx.createLinearGradient(0, by, 0, pad.top + plotH);
                    if (isHover) {
                        grad.addColorStop(0, '#1B4332');
                        grad.addColorStop(1, '#2D6A4F');
                    } else {
                        grad.addColorStop(0, '#2D6A4F');
                        grad.addColorStop(1, '#52B788');
                    }
                    ctx.fillStyle = grad;
                    drawRoundedTopRect(ctx, bx, by, barW, bh, 6);
                } else {
                    ctx.fillStyle = '#E4DFD5';
                    ctx.fillRect(bx, pad.top + plotH - 2, barW, 2);
                }

                // X-axis label (skip every other label on narrow screens)
                var showLabel = W >= 520 || idx % 2 === 0 || idx === data.length - 1;
                if (showLabel) {
                    ctx.font = (isHover ? '700 ' : '500 ') + '10.5px ' + FONT_MONO;
                    ctx.fillStyle = isHover ? '#1B4332' : '#607268';
                    ctx.textAlign = 'center';
                    ctx.textBaseline = 'top';
                    ctx.fillText(item.label, centerX, pad.top + plotH + 10);
                }
            }
        }

        function handleMove(ev) {
            var rect = canvas.getBoundingClientRect();
            var mx = ev.clientX - rect.left;
            var my = ev.clientY - rect.top;
            var found = -1;

            for (var i = 0; i < barBoxes.length; i++) {
                var b = barBoxes[i];
                if (mx >= b.x && mx <= b.x + b.w) {
                    found = i;
                    break;
                }
            }

            if (found !== hoverIndex) {
                hoverIndex = found;
                draw();
            }

            if (found >= 0) {
                var d = barBoxes[found].item;
                var html = '<div class="hc-tt-title">' + escapeHtml(d.date_full || d.label) + '</div>'
                    + '<div class="hc-tt-row"><span>Pesanan</span><strong>' + formatNumber(d.orders) + '</strong></div>'
                    + '<div class="hc-tt-row"><span>Lunas</span><strong>' + escapeHtml(formatRupiah(d.revenue)) + '</strong></div>';
                positionTooltip(tooltip, container, mx, my, html);
                canvas.style.cursor = 'pointer';
            } else {
                hideTooltip(tooltip);
                canvas.style.cursor = 'default';
            }
        }

        canvas.addEventListener('mousemove', handleMove);
        canvas.addEventListener('mouseleave', function () {
            if (hoverIndex !== -1) {
                hoverIndex = -1;
                draw();
            }
            hideTooltip(tooltip);
        });

        draw();
        return draw;
    }

    // ---------------------------------------------------------
    // 2. Line Chart — Tren Pesanan Per Bulan (12 bulan terakhir)
    // ---------------------------------------------------------
    function renderLineChart(canvasId, data) {
        var canvas = document.getElementById(canvasId);
        if (!canvas || !Array.isArray(data)) return;

        var container = canvas.parentElement;
        var tooltip = createTooltip(container);
        var hoverIndex = -1;
        var points = [];

        function draw() {
            var setup = setupCanvas(canvas);
            var ctx = setup.ctx;
            var W = setup.width;
            var H = setup.height;

            ctx.clearRect(0, 0, W, H);

            var pad = { top: 22, right: 24, bottom: 38, left: 42 };
            var plotW = W - pad.left - pad.right;
            var plotH = H - pad.top - pad.bottom;

            var maxOrders = 0;
            for (var i = 0; i < data.length; i++) {
                if (data[i].orders > maxOrders) maxOrders = data[i].orders;
            }
            var niceMax = computeNiceMax(maxOrders);
            var steps = 4;

            // Gridlines + Y-axis labels
            ctx.font = '600 11px ' + FONT_MONO;
            ctx.textAlign = 'right';
            ctx.textBaseline = 'middle';
            for (var s = 0; s <= steps; s++) {
                var val = Math.round((niceMax / steps) * s);
                var y = pad.top + plotH - (plotH * (s / steps));

                ctx.strokeStyle = s === 0 ? '#D9D2C5' : '#EFECE4';
                ctx.lineWidth = 1;
                ctx.beginPath();
                ctx.moveTo(pad.left, y);
                ctx.lineTo(pad.left + plotW, y);
                ctx.stroke();

                ctx.fillStyle = '#607268';
                ctx.fillText(String(val), pad.left - 8, y);
            }

            points = [];
            var count = Math.max(1, data.length);
            var stepX = count > 1 ? plotW / (count - 1) : 0;

            for (var idx = 0; idx < data.length; idx++) {
                var item = data[idx];
                var px = count > 1 ? pad.left + stepX * idx : pad.left + plotW / 2;
                var py = pad.top + plotH - (niceMax > 0 ? (item.orders / niceMax) * plotH : 0);
                points.push({ x: px, y: py, item: item });
            }

            if (points.length > 0) {
                // Soft gradient area fill
                var areaGrad = ctx.createLinearGradient(0, pad.top, 0, pad.top + plotH);
                areaGrad.addColorStop(0, 'rgba(82, 183, 136, 0.28)');
                areaGrad.addColorStop(1, 'rgba(82, 183, 136, 0.02)');

                ctx.beginPath();
                ctx.moveTo(points[0].x, pad.top + plotH);
                for (var a = 0; a < points.length; a++) {
                    ctx.lineTo(points[a].x, points[a].y);
                }
                ctx.lineTo(points[points.length - 1].x, pad.top + plotH);
                ctx.closePath();
                ctx.fillStyle = areaGrad;
                ctx.fill();

                // Hover guide line
                if (hoverIndex >= 0 && points[hoverIndex]) {
                    ctx.save();
                    ctx.strokeStyle = 'rgba(27, 67, 50, 0.28)';
                    ctx.setLineDash([4, 4]);
                    ctx.lineWidth = 1.25;
                    ctx.beginPath();
                    ctx.moveTo(points[hoverIndex].x, pad.top);
                    ctx.lineTo(points[hoverIndex].x, pad.top + plotH);
                    ctx.stroke();
                    ctx.restore();
                }

                // Main Eco Green line
                ctx.beginPath();
                ctx.moveTo(points[0].x, points[0].y);
                for (var l = 1; l < points.length; l++) {
                    ctx.lineTo(points[l].x, points[l].y);
                }
                ctx.strokeStyle = '#1B4332';
                ctx.lineWidth = 2.6;
                ctx.lineJoin = 'round';
                ctx.lineCap = 'round';
                ctx.stroke();

                // Markers + X-axis labels
                for (var p = 0; p < points.length; p++) {
                    var pt = points[p];
                    var isHover = p === hoverIndex;

                    ctx.beginPath();
                    ctx.arc(pt.x, pt.y, isHover ? 6 : 4, 0, Math.PI * 2);
                    ctx.fillStyle = isHover ? '#1B4332' : '#FFFFFF';
                    ctx.fill();
                    ctx.lineWidth = 2.2;
                    ctx.strokeStyle = isHover ? '#52B788' : '#2D6A4F';
                    ctx.stroke();

                    var showLabel = W >= 620 || p % 2 === 0 || p === points.length - 1;
                    if (showLabel) {
                        ctx.font = (isHover ? '700 ' : '500 ') + '10.5px ' + FONT_MONO;
                        ctx.fillStyle = isHover ? '#1B4332' : '#607268';
                        ctx.textAlign = 'center';
                        ctx.textBaseline = 'top';
                        ctx.fillText(pt.item.label, pt.x, pad.top + plotH + 10);
                    }
                }
            }
        }

        function handleMove(ev) {
            var rect = canvas.getBoundingClientRect();
            var mx = ev.clientX - rect.left;
            var my = ev.clientY - rect.top;
            var closest = -1;
            var minDist = Infinity;

            for (var i = 0; i < points.length; i++) {
                var dist = Math.abs(mx - points[i].x);
                if (dist < minDist) {
                    minDist = dist;
                    closest = i;
                }
            }

            var threshold = points.length > 1 ? Math.max(24, (points[1].x - points[0].x) * 0.6) : 40;
            var found = minDist <= threshold ? closest : -1;

            if (found !== hoverIndex) {
                hoverIndex = found;
                draw();
            }

            if (found >= 0) {
                var d = points[found].item;
                var html = '<div class="hc-tt-title">' + escapeHtml(d.label) + '</div>'
                    + '<div class="hc-tt-row"><span>Pesanan</span><strong>' + formatNumber(d.orders) + '</strong></div>'
                    + '<div class="hc-tt-row"><span>Penghasilan</span><strong>' + escapeHtml(formatRupiah(d.revenue)) + '</strong></div>';
                positionTooltip(tooltip, container, points[found].x, my, html);
                canvas.style.cursor = 'pointer';
            } else {
                hideTooltip(tooltip);
                canvas.style.cursor = 'default';
            }
        }

        canvas.addEventListener('mousemove', handleMove);
        canvas.addEventListener('mouseleave', function () {
            if (hoverIndex !== -1) {
                hoverIndex = -1;
                draw();
            }
            hideTooltip(tooltip);
        });

        draw();
        return draw;
    }

    // ---------------------------------------------------------
    // 3. Doughnut Chart — Proporsi Pesanan per Kategori Jasa
    // ---------------------------------------------------------
    function renderDoughnutChart(canvasId, legendId, data) {
        var canvas = document.getElementById(canvasId);
        if (!canvas || !Array.isArray(data)) return;

        var container = canvas.parentElement;
        var legendEl = legendId ? document.getElementById(legendId) : null;
        var tooltip = createTooltip(container);
        var hoverIndex = -1;
        var slices = [];

        var totalOrders = 0;
        for (var i = 0; i < data.length; i++) {
            totalOrders += Number(data[i].total) || 0;
        }

        function renderLegend() {
            if (!legendEl) return;
            if (totalOrders === 0 || data.length === 0) {
                legendEl.innerHTML = '<div class="small text-center py-2" style="color: var(--hc-muted);">Belum ada data pesanan per kategori.</div>';
                return;
            }

            var html = '';
            for (var idx = 0; idx < data.length; idx++) {
                var item = data[idx];
                var color = PALETTE[idx % PALETTE.length];
                var pct = Number(item.percentage || 0).toFixed(1).replace('.', ',');
                var activeCls = idx === hoverIndex ? ' is-active' : '';
                html += '<div class="hc-legend-item' + activeCls + '" data-slice-index="' + idx + '">'
                    + '<span class="hc-legend-swatch" style="background:' + color + ';"></span>'
                    + '<span class="hc-legend-name">' + escapeHtml(item.label) + '</span>'
                    + '<span class="hc-legend-val hc-mono">' + formatNumber(item.total)
                    + ' <span class="hc-legend-pct">(' + pct + '%)</span></span>'
                    + '</div>';
            }
            legendEl.innerHTML = html;

            legendEl.querySelectorAll('.hc-legend-item').forEach(function (el) {
                el.addEventListener('mouseenter', function () {
                    hoverIndex = parseInt(el.dataset.sliceIndex, 10);
                    draw();
                });
                el.addEventListener('mouseleave', function () {
                    hoverIndex = -1;
                    draw();
                });
            });
        }

        function draw() {
            var setup = setupCanvas(canvas);
            var ctx = setup.ctx;
            var W = setup.width;
            var H = setup.height;

            ctx.clearRect(0, 0, W, H);

            var cx = W / 2;
            var cy = H / 2;
            var outerR = Math.max(48, Math.min(W, H) / 2 - 14);
            var innerR = outerR * 0.58;

            slices = [];

            if (totalOrders === 0 || data.length === 0) {
                ctx.beginPath();
                ctx.arc(cx, cy, outerR, 0, Math.PI * 2);
                ctx.arc(cx, cy, innerR, 0, Math.PI * 2, true);
                ctx.fillStyle = '#EFECE4';
                ctx.fill();

                ctx.fillStyle = '#607268';
                ctx.font = '600 12px ' + FONT_SANS;
                ctx.textAlign = 'center';
                ctx.textBaseline = 'middle';
                ctx.fillText('Belum ada data', cx, cy);
                return;
            }

            var startAngle = -Math.PI / 2;
            for (var idx = 0; idx < data.length; idx++) {
                var item = data[idx];
                var fraction = (Number(item.total) || 0) / totalOrders;
                var sweep = fraction * Math.PI * 2;
                var endAngle = startAngle + sweep;
                var midAngle = startAngle + sweep / 2;
                var isHover = idx === hoverIndex;
                var color = PALETTE[idx % PALETTE.length];

                var offset = isHover ? 6 : 0;
                var sx = cx + Math.cos(midAngle) * offset;
                var sy = cy + Math.sin(midAngle) * offset;

                slices.push({
                    start: startAngle,
                    end: endAngle,
                    cx: cx,
                    cy: cy,
                    innerR: innerR,
                    outerR: outerR + 6,
                    color: color,
                    item: item
                });

                ctx.beginPath();
                ctx.arc(sx, sy, outerR, startAngle, endAngle);
                ctx.arc(sx, sy, innerR, endAngle, startAngle, true);
                ctx.closePath();
                ctx.fillStyle = color;
                ctx.fill();

                if (data.length > 1) {
                    ctx.strokeStyle = '#FFFFFF';
                    ctx.lineWidth = 2;
                    ctx.stroke();
                }

                startAngle = endAngle;
            }

            // Center label
            var activeItem = hoverIndex >= 0 ? data[hoverIndex] : null;
            ctx.textAlign = 'center';
            ctx.textBaseline = 'middle';

            ctx.fillStyle = '#1B4332';
            ctx.font = '700 22px ' + FONT_MONO;
            ctx.fillText(
                activeItem ? formatNumber(activeItem.total) : formatNumber(totalOrders),
                cx,
                cy - 8
            );

            ctx.fillStyle = '#607268';
            ctx.font = '600 11px ' + FONT_SANS;
            ctx.fillText(
                activeItem
                    ? (Number(activeItem.percentage || 0).toFixed(1).replace('.', ',') + '%')
                    : 'Total Pesanan',
                cx,
                cy + 14
            );
        }

        function handleMove(ev) {
            if (slices.length === 0) return;

            var rect = canvas.getBoundingClientRect();
            var mx = ev.clientX - rect.left;
            var my = ev.clientY - rect.top;

            var dx = mx - slices[0].cx;
            var dy = my - slices[0].cy;
            var dist = Math.sqrt(dx * dx + dy * dy);
            var found = -1;

            if (dist >= slices[0].innerR && dist <= slices[0].outerR) {
                var angle = Math.atan2(dy, dx);
                if (angle < -Math.PI / 2) {
                    angle += Math.PI * 2;
                }
                for (var i = 0; i < slices.length; i++) {
                    if (angle >= slices[i].start && angle <= slices[i].end) {
                        found = i;
                        break;
                    }
                }
            }

            if (found !== hoverIndex) {
                hoverIndex = found;
                draw();
                if (legendEl) {
                    legendEl.querySelectorAll('.hc-legend-item').forEach(function (el, idx) {
                        el.classList.toggle('is-active', idx === hoverIndex);
                    });
                }
            }

            if (found >= 0) {
                var d = slices[found].item;
                var pct = Number(d.percentage || 0).toFixed(1).replace('.', ',');
                var html = '<div class="hc-tt-title">' + escapeHtml(d.label) + '</div>'
                    + '<div class="hc-tt-row"><span>Pesanan</span><strong>' + formatNumber(d.total) + ' (' + pct + '%)</strong></div>';
                positionTooltip(tooltip, container, mx, my, html);
                canvas.style.cursor = 'pointer';
            } else {
                hideTooltip(tooltip);
                canvas.style.cursor = 'default';
            }
        }

        canvas.addEventListener('mousemove', handleMove);
        canvas.addEventListener('mouseleave', function () {
            if (hoverIndex !== -1) {
                hoverIndex = -1;
                draw();
                if (legendEl) {
                    legendEl.querySelectorAll('.hc-legend-item').forEach(function (el) {
                        el.classList.remove('is-active');
                    });
                }
            }
            hideTooltip(tooltip);
        });

        renderLegend();
        draw();
        return draw;
    }

    function initDashboard(config) {
        var redraws = [];
        if (config.dailyCanvasId) {
            var fn1 = renderBarChart(config.dailyCanvasId, config.daily || []);
            if (fn1) redraws.push(fn1);
        }
        if (config.monthlyCanvasId) {
            var fn2 = renderLineChart(config.monthlyCanvasId, config.monthly || []);
            if (fn2) redraws.push(fn2);
        }
        if (config.categoryCanvasId) {
            var fn3 = renderDoughnutChart(config.categoryCanvasId, config.categoryLegendId, config.categories || []);
            if (fn3) redraws.push(fn3);
        }

        var resizeTimer = null;
        window.addEventListener('resize', function () {
            clearTimeout(resizeTimer);
            resizeTimer = setTimeout(function () {
                redraws.forEach(function (fn) { fn(); });
            }, 120);
        });
    }

    global.KlikBeresCharts = {
        PALETTE: PALETTE,
        renderBarChart: renderBarChart,
        renderLineChart: renderLineChart,
        renderDoughnutChart: renderDoughnutChart,
        initDashboard: initDashboard
    };
})(window);
