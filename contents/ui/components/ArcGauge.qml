import QtQuick

Item {
    id: gauge

    property real ratio: 0.0
    property real displayRatio: ratio
    property string label: "METRIC"
    property string primaryValueText: ""
    property color accentColor: "#00f0ff"
    property color warningColor: "#ffb800"
    property color criticalColor: "#ff2a55"
    property real warningThreshold: 0.65
    property real criticalThreshold: 0.85

    implicitWidth: 130
    implicitHeight: 130

    Behavior on displayRatio {
        NumberAnimation {
            duration: 350
            easing.type: Easing.OutCubic
        }
    }

    readonly property real size: Math.min(width, height)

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

    onDisplayRatioChanged: dialCanvas.requestPaint()
    onAccentColorChanged: dialCanvas.requestPaint()
    onResolvedColorChanged: dialCanvas.requestPaint()
    onWidthChanged: dialCanvas.requestPaint()
    onHeightChanged: dialCanvas.requestPaint()

    Canvas {
        id: dialCanvas
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            var ctx = getContext("2d");
            var w = width;
            var h = height;
            var sz = Math.min(w, h);
            if (sz <= 8) return;
            ctx.clearRect(0, 0, w, h);

            var cx = w * 0.5;
            var cy = h * 0.50;
            var R = sz * 0.44;
            var ringW = Math.max(6, sz * 0.115);
            var arcR = R * 0.81;
            var outerZoneR = arcR + ringW * 0.66;

            var startDeg = 150;
            var sweepDeg = 240;
            var clamped = Math.max(0.0, Math.min(1.0, gauge.displayRatio));

            function deg2rad(d) { return d * Math.PI / 180.0; }

            // 1. Subtle radial ambient core glow inside dial scaled with load
            var coreAlpha = 0.08 + 0.24 * clamped;
            var coreGrad = ctx.createRadialGradient(cx, cy, 2, cx, cy, R * 0.74);
            coreGrad.addColorStop(0.0, gauge.rgbaStr(gauge.resolvedColor, coreAlpha));
            coreGrad.addColorStop(0.65, gauge.rgbaStr(gauge.resolvedColor, coreAlpha * 0.35));
            coreGrad.addColorStop(1.0, gauge.rgbaStr(gauge.resolvedColor, 0.0));
            ctx.fillStyle = coreGrad;
            ctx.beginPath();
            ctx.arc(cx, cy, R * 0.74, 0, Math.PI * 2);
            ctx.fill();

            // 2. Subtle outer color-zone reference arcs (cool / warning / critical)
            var warnDeg = startDeg + sweepDeg * gauge.warningThreshold;
            var critDeg = startDeg + sweepDeg * gauge.criticalThreshold;
            var endDeg = startDeg + sweepDeg;

            ctx.lineWidth = 2.0;
            ctx.lineCap = "butt";

            ctx.beginPath();
            ctx.arc(cx, cy, outerZoneR, deg2rad(startDeg), deg2rad(warnDeg - 1.5));
            ctx.strokeStyle = gauge.rgbaStr(gauge.accentColor, 0.35);
            ctx.stroke();

            ctx.beginPath();
            ctx.arc(cx, cy, outerZoneR, deg2rad(warnDeg + 1.0), deg2rad(critDeg - 1.5));
            ctx.strokeStyle = gauge.rgbaStr(gauge.warningColor, 0.48);
            ctx.stroke();

            ctx.beginPath();
            ctx.arc(cx, cy, outerZoneR, deg2rad(critDeg + 1.0), deg2rad(endDeg));
            ctx.strokeStyle = gauge.rgbaStr(gauge.criticalColor, 0.60);
            ctx.stroke();

            // 3. 18 chunky segmented arc blocks
            var segCount = 18;
            var gapDeg = 2.6;
            var segSpan = (sweepDeg - gapDeg * (segCount - 1)) / segCount;

            for (var i = 0; i < segCount; i++) {
                var a0 = startDeg + i * (segSpan + gapDeg);
                var a1 = a0 + segSpan;
                var segStartFrac = i / segCount;
                var segMidFrac = (i + 0.5) / segCount;

                var segColor = gauge.accentColor;
                if (segMidFrac >= gauge.criticalThreshold) {
                    segColor = gauge.criticalColor;
                } else if (segMidFrac >= gauge.warningThreshold) {
                    segColor = gauge.warningColor;
                }

                var isLit = (clamped > 0.005) && (segStartFrac < clamped);

                // Unlit track block
                ctx.beginPath();
                ctx.arc(cx, cy, arcR, deg2rad(a0), deg2rad(a1));
                ctx.strokeStyle = gauge.rgbaStr(segColor, isLit ? 0.25 : 0.14);
                ctx.lineWidth = ringW;
                ctx.stroke();

                if (isLit) {
                    // Bloom under lit segment
                    ctx.beginPath();
                    ctx.arc(cx, cy, arcR, deg2rad(a0), deg2rad(a1));
                    ctx.strokeStyle = gauge.rgbaStr(segColor, 0.32);
                    ctx.lineWidth = ringW + 4.5;
                    ctx.stroke();

                    // Vivid lit segment
                    ctx.beginPath();
                    ctx.arc(cx, cy, arcR, deg2rad(a0), deg2rad(a1));
                    ctx.strokeStyle = gauge.rgbaStr(segColor, 0.96);
                    ctx.lineWidth = ringW;
                    ctx.stroke();
                }
            }

            // 4. Bold, high-contrast tapered pointer needle
            var needleDeg = startDeg + sweepDeg * clamped;
            var nRad = deg2rad(needleDeg);
            var perpRad = nRad + Math.PI * 0.5;

            var tipR = arcR + ringW * 0.36;
            var tailR = -sz * 0.055;
            var baseHalfW = Math.max(2.0, sz * 0.026);
            var tipHalfW = 0.7;

            var tipX = cx + Math.cos(nRad) * tipR;
            var tipY = cy + Math.sin(nRad) * tipR;
            var tailX = cx + Math.cos(nRad) * tailR;
            var tailY = cy + Math.sin(nRad) * tailR;

            function traceNeedle(expand) {
                var bw = baseHalfW + expand;
                var tw = tipHalfW + expand * 0.5;
                ctx.beginPath();
                ctx.moveTo(tailX + Math.cos(perpRad) * bw, tailY + Math.sin(perpRad) * bw);
                ctx.lineTo(tipX + Math.cos(perpRad) * tw, tipY + Math.sin(perpRad) * tw);
                ctx.lineTo(tipX - Math.cos(perpRad) * tw, tipY - Math.sin(perpRad) * tw);
                ctx.lineTo(tailX - Math.cos(perpRad) * bw, tailY - Math.sin(perpRad) * bw);
                ctx.closePath();
            }

            // Neon glow behind needle
            traceNeedle(2.2);
            ctx.fillStyle = gauge.rgbaStr(gauge.resolvedColor, 0.45);
            ctx.fill();

            // Crisp white pointer needle
            traceNeedle(0.0);
            ctx.fillStyle = "#ffffff";
            ctx.fill();

            // 5. Center pivot hub cap
            var hubR = Math.max(5.0, sz * 0.072);
            ctx.beginPath();
            ctx.arc(cx, cy, hubR + 2.5, 0, Math.PI * 2);
            ctx.fillStyle = gauge.rgbaStr(gauge.resolvedColor, 0.35);
            ctx.fill();

            ctx.beginPath();
            ctx.arc(cx, cy, hubR, 0, Math.PI * 2);
            ctx.fillStyle = "#08111c";
            ctx.fill();
            ctx.strokeStyle = gauge.rgbaStr(gauge.resolvedColor, 0.95);
            ctx.lineWidth = 2.0;
            ctx.stroke();

            ctx.beginPath();
            ctx.arc(cx, cy, Math.max(2.0, sz * 0.026), 0, Math.PI * 2);
            ctx.fillStyle = "#ffffff";
            ctx.fill();
        }
    }

    // Compact value + bold label cleanly positioned in the bottom dial opening
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.50 + gauge.size * 0.135
        spacing: Math.max(1, Math.round(gauge.size * 0.015))

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: gauge.primaryValueText.length > 0
            text: gauge.primaryValueText
            color: "#dceeff"
            font.family: "Hack"
            font.pixelSize: Math.max(10, Math.round(gauge.size * 0.115))
            font.bold: true
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: gauge.label
            color: gauge.resolvedColor
            font.family: "Fira Sans Condensed"
            font.pixelSize: Math.max(10, Math.round(gauge.size * 0.125))
            font.bold: true
            font.letterSpacing: 1.4
        }
    }
}
