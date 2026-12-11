import QtQuick

Item {
    id: graph

    // Array of objects: [{ data: [0..100], color: "#00f0ff", fill: true }]
    property var channels: []
    property int sampleTick: 0
    property int maxPoints: 60
    property color gridColor: "#00f0ff"
    property bool showGrid: true

    implicitHeight: 54
    implicitWidth: 200

    function rgbaStr(c, alpha) {
        var col = Qt.color(c);
        return "rgba(" + Math.round(col.r * 255) + ","
                       + Math.round(col.g * 255) + ","
                       + Math.round(col.b * 255) + ","
                       + alpha.toFixed(3) + ")";
    }

    onSampleTickChanged: graphCanvas.requestPaint()
    onChannelsChanged: graphCanvas.requestPaint()
    onGridColorChanged: graphCanvas.requestPaint()
    onWidthChanged: graphCanvas.requestPaint()
    onHeightChanged: graphCanvas.requestPaint()

    Canvas {
        id: graphCanvas
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            var ctx = getContext("2d");
            var w = width;
            var h = height;
            if (w <= 0 || h <= 0) return;
            ctx.clearRect(0, 0, w, h);

            // Subtle oscilloscope backdrop
            ctx.fillStyle = "rgba(4, 10, 18, 0.55)";
            ctx.fillRect(0, 0, w, h);

            if (graph.showGrid) {
                ctx.strokeStyle = graph.rgbaStr(graph.gridColor, 0.12);
                ctx.lineWidth = 1;
                ctx.beginPath();
                // 25%, 50%, 75% horizontal guide lines
                for (var r = 1; r <= 3; r++) {
                    var gy = Math.round(h * (r * 0.25)) + 0.5;
                    ctx.moveTo(0, gy);
                    ctx.lineTo(w, gy);
                }
                // Vertical time ticks
                for (var c = 1; c < 6; c++) {
                    var gx = Math.round(w * (c / 6)) + 0.5;
                    ctx.moveTo(gx, 0);
                    ctx.lineTo(gx, h);
                }
                ctx.stroke();
            }

            // Outer hairline border
            ctx.strokeStyle = graph.rgbaStr(graph.gridColor, 0.24);
            ctx.lineWidth = 1;
            ctx.strokeRect(0.5, 0.5, w - 1, h - 1);

            var chans = graph.channels || [];
            var padY = 4;
            var drawH = Math.max(4, h - padY * 2);

            for (var chIdx = 0; chIdx < chans.length; chIdx++) {
                var ch = chans[chIdx];
                if (!ch || !ch.data || ch.data.length < 2) continue;

                var pts = ch.data;
                var n = pts.length;
                var maxPts = Math.max(2, graph.maxPoints);
                var stepX = (w - 4) / (maxPts - 1);
                var startX = w - 2 - (n - 1) * stepX;

                // Build curve coordinates
                var coords = [];
                for (var i = 0; i < n; i++) {
                    var val = Math.max(0, Math.min(100, Number(pts[i]) || 0));
                    var px = startX + i * stepX;
                    var py = (h - padY) - (val / 100.0) * drawH;
                    coords.push({ x: px, y: py });
                }

                // Translucent gradient under curve
                if (ch.fill !== false) {
                    var fillGrad = ctx.createLinearGradient(0, 0, 0, h);
                    fillGrad.addColorStop(0.0, graph.rgbaStr(ch.color, 0.28));
                    fillGrad.addColorStop(1.0, graph.rgbaStr(ch.color, 0.01));
                    ctx.beginPath();
                    ctx.moveTo(coords[0].x, h - 1);
                    for (var f = 0; f < coords.length; f++) {
                        ctx.lineTo(coords[f].x, coords[f].y);
                    }
                    ctx.lineTo(coords[coords.length - 1].x, h - 1);
                    ctx.closePath();
                    ctx.fillStyle = fillGrad;
                    ctx.fill();
                }

                // Glowing waveform line
                ctx.beginPath();
                ctx.moveTo(coords[0].x, coords[0].y);
                for (var k = 1; k < coords.length; k++) {
                    ctx.lineTo(coords[k].x, coords[k].y);
                }
                ctx.strokeStyle = graph.rgbaStr(ch.color, 0.95);
                ctx.lineWidth = 1.75;
                ctx.lineJoin = "round";
                ctx.stroke();

                // Active head node dot
                var last = coords[coords.length - 1];
                ctx.beginPath();
                ctx.arc(last.x, last.y, 4.2, 0, Math.PI * 2);
                ctx.fillStyle = graph.rgbaStr(ch.color, 0.35);
                ctx.fill();

                ctx.beginPath();
                ctx.arc(last.x, last.y, 2.1, 0, Math.PI * 2);
                ctx.fillStyle = "#ffffff";
                ctx.fill();
            }
        }
    }
}
