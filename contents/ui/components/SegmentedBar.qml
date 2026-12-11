import QtQuick

Item {
    id: bar

    property real ratio: 0.0
    property real displayRatio: ratio
    property color accentColor: "#00f0ff"
    property color warningColor: "#ffb800"
    property color criticalColor: "#ff2a55"
    property real warningThreshold: 0.75
    property real criticalThreshold: 0.90

    implicitHeight: 18
    implicitWidth: 220

    Behavior on displayRatio {
        NumberAnimation {
            duration: 320
            easing.type: Easing.OutCubic
        }
    }

    readonly property color resolvedColor: {
        var r = Math.max(0, Math.min(1, displayRatio));
        if (r >= criticalThreshold) return criticalColor;
        if (r >= warningThreshold) return warningColor;
        return accentColor;
    }

    function rgbaStr(c, alpha) {
        return "rgba(" + Math.round(c.r * 255) + ","
                       + Math.round(c.g * 255) + ","
                       + Math.round(c.b * 255) + ","
                       + alpha.toFixed(3) + ")";
    }

    onDisplayRatioChanged: barCanvas.requestPaint()
    onAccentColorChanged: barCanvas.requestPaint()
    onResolvedColorChanged: barCanvas.requestPaint()
    onWidthChanged: barCanvas.requestPaint()
    onHeightChanged: barCanvas.requestPaint()

    Canvas {
        id: barCanvas
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            var ctx = getContext("2d");
            var w = width;
            var h = height;
            if (w <= 0 || h <= 0) return;
            ctx.clearRect(0, 0, w, h);

            var pad = 1.5;
            var trackW = Math.max(4, w - pad * 2);
            var trackH = Math.max(8, h - pad * 2);
            var y0 = pad;
            var r = 3.5;

            function roundedRect(x, y, rw, rh, rad) {
                var rr = Math.min(rad, rw * 0.5, rh * 0.5);
                ctx.beginPath();
                ctx.moveTo(x + rr, y);
                ctx.lineTo(x + rw - rr, y);
                ctx.arcTo(x + rw, y, x + rw, y + rr, rr);
                ctx.lineTo(x + rw, y + rh - rr);
                ctx.arcTo(x + rw, y + rh, x + rw - rr, y + rh, rr);
                ctx.lineTo(x + rr, y + rh);
                ctx.arcTo(x, y + rh, x, y + rh - rr, rr);
                ctx.lineTo(x, y + rr);
                ctx.arcTo(x, y, x + rr, y, rr);
                ctx.closePath();
            }

            // Framed dark track
            roundedRect(pad, y0, trackW, trackH, r);
            ctx.fillStyle = bar.rgbaStr(bar.accentColor, 0.11);
            ctx.fill();
            ctx.strokeStyle = bar.rgbaStr(bar.accentColor, 0.30);
            ctx.lineWidth = 1.0;
            ctx.stroke();

            // Active glowing gradient fill
            var clamped = Math.max(0.0, Math.min(1.0, bar.displayRatio));
            var innerPad = 2.0;
            var innerMaxW = Math.max(0, trackW - innerPad * 2);
            var innerH = Math.max(4, trackH - innerPad * 2);
            var fillW = clamped * innerMaxW;

            if (fillW > 1.5) {
                var fx = pad + innerPad;
                var fy = y0 + innerPad;

                // Soft bloom behind active fill
                roundedRect(fx, fy - 1, fillW, innerH + 2, 2.5);
                ctx.fillStyle = bar.rgbaStr(bar.resolvedColor, 0.28);
                ctx.fill();

                // Main energy bar
                var grad = ctx.createLinearGradient(fx, 0, fx + fillW, 0);
                grad.addColorStop(0.0, bar.rgbaStr(bar.resolvedColor, 0.62));
                grad.addColorStop(1.0, bar.rgbaStr(bar.resolvedColor, 0.96));
                roundedRect(fx, fy, fillW, innerH, 2.0);
                ctx.fillStyle = grad;
                ctx.fill();

                // Crisp white leading-edge indicator bar
                var capW = Math.min(3.5, fillW);
                var capX = fx + fillW - capW;
                ctx.fillStyle = "rgba(255, 255, 255, 0.95)";
                ctx.fillRect(capX, fy, capW, innerH);
            }

            // Subtle 10-division meter tick marks overlaid cleanly
            ctx.strokeStyle = "rgba(4, 10, 18, 0.55)";
            ctx.lineWidth = 1.0;
            ctx.beginPath();
            for (var i = 1; i < 10; i++) {
                var tx = Math.round(pad + (trackW * (i / 10.0))) + 0.5;
                ctx.moveTo(tx, y0 + 1);
                ctx.lineTo(tx, y0 + trackH - 1);
            }
            ctx.stroke();
        }
    }
}
