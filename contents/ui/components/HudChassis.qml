import QtQuick

Item {
    id: chassis

    property color accentColor: "#00f0ff"
    property color secondaryColor: "#00ff9d"
    property color bgColor: "#060b14"
    property real bgOpacity: 0.88
    property real chamfer: 14

    function rgbaStr(c, alpha) {
        return "rgba(" + Math.round(c.r * 255) + ","
                       + Math.round(c.g * 255) + ","
                       + Math.round(c.b * 255) + ","
                       + alpha.toFixed(3) + ")";
    }

    onAccentColorChanged: chassisCanvas.requestPaint()
    onBgColorChanged: chassisCanvas.requestPaint()
    onBgOpacityChanged: chassisCanvas.requestPaint()
    onWidthChanged: chassisCanvas.requestPaint()
    onHeightChanged: chassisCanvas.requestPaint()

    Canvas {
        id: chassisCanvas
        anchors.fill: parent
        antialiasing: true

        onPaint: {
            var ctx = getContext("2d");
            var w = width;
            var h = height;
            if (w <= 0 || h <= 0) return;
            ctx.clearRect(0, 0, w, h);

            var c = Math.min(chassis.chamfer, w * 0.12, h * 0.12);
            var pad = 2.0;

            function traceChamfer() {
                ctx.beginPath();
                ctx.moveTo(pad + c, pad);
                ctx.lineTo(w - pad - c, pad);
                ctx.lineTo(w - pad, pad + c);
                ctx.lineTo(w - pad, h - pad - c);
                ctx.lineTo(w - pad - c, h - pad);
                ctx.lineTo(pad + c, h - pad);
                ctx.lineTo(pad, h - pad - c);
                ctx.lineTo(pad, pad + c);
                ctx.closePath();
            }

            // Clean translucent obsidian plate
            traceChamfer();
            var grad = ctx.createLinearGradient(0, 0, w, h);
            grad.addColorStop(0.0, chassis.rgbaStr(chassis.bgColor, chassis.bgOpacity));
            grad.addColorStop(1.0, chassis.rgbaStr(Qt.darker(chassis.bgColor, 1.25), chassis.bgOpacity));
            ctx.fillStyle = grad;
            ctx.fill();

            // Subtle outer glow border
            traceChamfer();
            ctx.strokeStyle = chassis.rgbaStr(chassis.accentColor, 0.34);
            ctx.lineWidth = 1.1;
            ctx.stroke();

            // Minimalist corner bracket accents
            var bLen = 14;
            ctx.strokeStyle = chassis.rgbaStr(chassis.accentColor, 0.88);
            ctx.lineWidth = 1.8;

            // Top-left
            ctx.beginPath();
            ctx.moveTo(pad, pad + c + bLen * 0.55);
            ctx.lineTo(pad, pad + c);
            ctx.lineTo(pad + c, pad);
            ctx.lineTo(pad + c + bLen, pad);
            ctx.stroke();

            // Top-right
            ctx.beginPath();
            ctx.moveTo(w - pad - c - bLen, pad);
            ctx.lineTo(w - pad - c, pad);
            ctx.lineTo(w - pad, pad + c);
            ctx.lineTo(w - pad, pad + c + bLen * 0.55);
            ctx.stroke();

            // Bottom-left
            ctx.beginPath();
            ctx.moveTo(pad, h - pad - c - bLen * 0.55);
            ctx.lineTo(pad, h - pad - c);
            ctx.lineTo(pad + c, h - pad);
            ctx.lineTo(pad + c + bLen, h - pad);
            ctx.stroke();

            // Bottom-right
            ctx.beginPath();
            ctx.moveTo(w - pad - c - bLen, h - pad);
            ctx.lineTo(w - pad - c, h - pad);
            ctx.lineTo(w - pad, h - pad - c);
            ctx.lineTo(w - pad, h - pad - c - bLen * 0.55);
            ctx.stroke();
        }
    }
}
