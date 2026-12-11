import QtQuick

Item {
    id: fxRoot

    // 0 = Idle, 1 = Smolder, 2 = Smoke, 3 = Fire, 4 = Blazing Fire
    property int fireStage: 0
    property color accentColor: "#00f0ff"
    property real glowPulse: 0.0
    readonly property real cardTopY: gpuImage.y

    property var particles: []
    property real _time: 0.0

    onFireStageChanged: {
        if (fireStage === 0) {
            particles = [];
            backCanvas.requestPaint();
            frontCanvas.requestPaint();
        } else {
            var seedCount = fireStage === 1 ? 14 : (fireStage === 2 ? 26 : (fireStage === 3 ? 55 : 85));
            for (var i = 0; i < seedCount; i++) {
                spawnParticle(true);
            }
            backCanvas.requestPaint();
            frontCanvas.requestPaint();
        }
    }

    function spawnParticle(prewarm) {
        var cardW = gpuImage.paintedWidth > 0 ? gpuImage.paintedWidth : width * 0.85;
        var cardH = gpuImage.paintedHeight > 0 ? gpuImage.paintedHeight : height * 0.65;
        var cardX = (width - cardW) * 0.5;
        var cardY = height - cardH;

        var st = fxRoot.fireStage;
        if (st <= 0) return;

        var kind = "spark";
        var r = Math.random();
        if (st === 1) {
            kind = r < 0.72 ? "spark" : "wisp";
        } else if (st === 2) {
            kind = r < 0.68 ? "smoke" : (r < 0.90 ? "spark" : "wisp");
        } else if (st === 3) {
            kind = r < 0.62 ? "flame" : (r < 0.84 ? "smoke" : "spark");
        } else if (st >= 4) {
            kind = r < 0.68 ? "flame" : (r < 0.86 ? "smoke" : "spark");
        }

        // Match the 3/4 perspective slope of the RTX 5090 FE top exhaust edge
        var fracX = 0.18 + Math.random() * 0.66;
        var topSlopeY = cardY + cardH * (0.26 - 0.18 * fracX);
        var rx = cardX + cardW * fracX;
        var ry = (kind === "flame")
            ? topSlopeY + cardH * (Math.random() * 0.10)
            : topSlopeY + cardH * (-0.02 + Math.random() * 0.24);

        var vx = (Math.random() - 0.5) * (kind === "spark" ? 1.4 : 0.45);
        var vy = 0;
        var decay = 0.02;
        var size = 8;

        if (kind === "spark") {
            vy = -(1.4 + Math.random() * (1.2 + st * 0.65));
            decay = 0.020 + Math.random() * 0.022;
            size = 1.0 + Math.random() * 1.3;
        } else if (kind === "wisp") {
            vy = -(0.6 + Math.random() * 0.7);
            decay = 0.015 + Math.random() * 0.012;
            size = 12 + Math.random() * 14;
        } else if (kind === "smoke") {
            vy = -(0.8 + Math.random() * (0.8 + st * 0.30));
            decay = 0.012 + Math.random() * 0.010;
            size = 14 + Math.random() * (14 + st * 4);
            if (st >= 3) ry -= cardH * 0.14; // Smoke rises from the top of the flames
        } else if (kind === "flame") {
            vy = -(1.1 + Math.random() * (0.9 + st * 0.45));
            decay = 0.028 + Math.random() * 0.022;
            size = 14 + Math.random() * (12 + st * 4);
        }

        var p = {
            x: rx,
            y: ry,
            vx: vx,
            vy: vy,
            life: prewarm ? Math.random() : 1.0,
            decay: decay,
            size: size,
            kind: kind,
            tilt: (Math.random() - 0.5) * 0.28,
            front: (kind === "spark") || (kind === "flame" && Math.random() < 0.28) || (kind === "smoke" && Math.random() < 0.25),
            seed: Math.random() * 6.28
        };

        if (prewarm) {
            var steps = Math.floor((1.0 - p.life) / p.decay);
            p.x += p.vx * steps * 0.35;
            p.y += p.vy * steps * 0.35;
        }

        particles.push(p);
    }

    function stepParticles() {
        _time += 0.033;
        var st = fxRoot.fireStage;
        if (st <= 0) return;

        var maxParticles = st === 1 ? 30 : (st === 2 ? 56 : (st === 3 ? 110 : 170));
        var spawnPerTick = st === 1 ? 1 : (st === 2 ? 2 : (st === 3 ? 6 : 10));

        for (var s = 0; s < spawnPerTick; s++) {
            if (particles.length < maxParticles) {
                spawnParticle(false);
            }
        }

        var alive = [];
        for (var i = 0; i < particles.length; i++) {
            var p = particles[i];
            p.life -= p.decay;
            if (p.life <= 0) continue;

            // Turbulent upward curl
            var turb = Math.sin(_time * 6.5 + p.y * 0.05 + p.seed);
            p.x += p.vx + turb * (p.kind === "spark" ? 0.55 : 0.42);
            p.y += p.vy;

            if (p.kind === "smoke" || p.kind === "wisp") {
                p.size += 0.38;
                p.vy *= 0.990;
            } else if (p.kind === "flame") {
                p.size *= 0.978;
                p.vy *= 1.018;
                p.tilt = turb * 0.18;
            } else if (p.kind === "spark") {
                p.vx *= 0.985;
            }
            alive.push(p);
        }
        particles = alive;
    }

    Timer {
        id: fxTimer
        interval: 33
        running: fxRoot.fireStage > 0
        repeat: true
        onTriggered: {
            fxRoot.stepParticles();
            backCanvas.requestPaint();
            frontCanvas.requestPaint();
        }
    }

    function drawParticles(ctx, isFront) {
        var w = width;
        var h = height;
        if (w <= 0 || h <= 0) return;
        ctx.clearRect(0, 0, w, h);

        var st = fxRoot.fireStage;
        var cardW = gpuImage.paintedWidth > 0 ? gpuImage.paintedWidth : w * 0.85;
        var cardH = gpuImage.paintedHeight > 0 ? gpuImage.paintedHeight : h * 0.65;
        var cx = w * 0.5;
        var cy = h - cardH * 0.55;

        // Ambient heat/fire aura behind the 5090 FE (contained inside bounds)
        if (!isFront && st > 0) {
            var pulse = 0.88 + 0.12 * Math.sin(fxRoot._time * (3.0 + st * 2.2));
            var auraAlpha = (st === 1 ? 0.22 : (st === 2 ? 0.28 : (st === 3 ? 0.48 : 0.68))) * pulse;
            var auraR = Math.min(w * 0.46, h * 0.46);
            var aura = ctx.createRadialGradient(cx, cy, cardH * 0.08, cx, cy - cardH * 0.14, auraR);
            if (st <= 2) {
                aura.addColorStop(0.0, "rgba(255, 80, 0, " + auraAlpha.toFixed(3) + ")");
                aura.addColorStop(0.55, "rgba(170, 30, 0, " + (auraAlpha * 0.45).toFixed(3) + ")");
                aura.addColorStop(1.0, "rgba(0, 0, 0, 0)");
            } else {
                aura.addColorStop(0.0, "rgba(255, 200, 50, " + auraAlpha.toFixed(3) + ")");
                aura.addColorStop(0.45, "rgba(255, 60, 0, " + (auraAlpha * 0.65).toFixed(3) + ")");
                aura.addColorStop(1.0, "rgba(0, 0, 0, 0)");
            }
            ctx.fillStyle = aura;
            ctx.fillRect(0, 0, w, h);
        }

        var list = fxRoot.particles;
        for (var i = 0; i < list.length; i++) {
            var p = list[i];
            if (p.front !== isFront) continue;

            var a = Math.max(0, Math.min(1, p.life));
            // Smooth fade near top canvas edge so nothing ever cuts off flat
            var edgeFade = Math.max(0.0, Math.min(1.0, (p.y - 6.0) / 30.0));
            a *= edgeFade;
            if (a <= 0.01) continue;

            if (p.kind === "smoke" || p.kind === "wisp") {
                ctx.globalCompositeOperation = "source-over";
                var smokeAlpha = (p.kind === "wisp" ? 0.15 : 0.34) * Math.sin(p.life * Math.PI) * edgeFade;
                var sg = ctx.createRadialGradient(p.x, p.y, 1, p.x, p.y, p.size);
                if (p.life > 0.60 && st >= 2) {
                    sg.addColorStop(0.0, "rgba(105, 55, 38, " + smokeAlpha.toFixed(3) + ")");
                } else {
                    sg.addColorStop(0.0, "rgba(58, 62, 70, " + smokeAlpha.toFixed(3) + ")");
                }
                sg.addColorStop(1.0, "rgba(25, 27, 32, 0)");
                ctx.fillStyle = sg;
                ctx.beginPath();
                ctx.arc(p.x, p.y, p.size, 0, Math.PI * 2);
                ctx.fill();
            } else if (p.kind === "flame") {
                // Soft volumetric stretched plasma wisp with additive blending (zero hard edges)
                ctx.globalCompositeOperation = "lighter";
                ctx.save();
                ctx.translate(p.x, p.y);
                ctx.rotate(p.tilt);
                ctx.scale(0.58, 1.75);

                var fg = ctx.createRadialGradient(0, 0, 0.5, 0, 0, p.size);
                var fa = Math.min(0.75, a * (st >= 4 ? 0.55 : 0.44));
                if (p.life > 0.62) {
                    // White-hot / bright yellow base core
                    fg.addColorStop(0.0, "rgba(255, 250, 210, " + fa.toFixed(3) + ")");
                    fg.addColorStop(0.35, "rgba(255, 175, 35, " + (fa * 0.78).toFixed(3) + ")");
                    fg.addColorStop(0.75, "rgba(255, 65, 5, " + (fa * 0.32).toFixed(3) + ")");
                    fg.addColorStop(1.0, "rgba(180, 15, 0, 0)");
                } else if (p.life > 0.28) {
                    // Flickering orange mid-flame
                    fg.addColorStop(0.0, "rgba(255, 165, 30, " + fa.toFixed(3) + ")");
                    fg.addColorStop(0.45, "rgba(255, 60, 0, " + (fa * 0.72).toFixed(3) + ")");
                    fg.addColorStop(1.0, "rgba(160, 10, 0, 0)");
                } else {
                    // Deep crimson dying flame tip
                    fg.addColorStop(0.0, "rgba(255, 55, 0, " + (fa * 0.8).toFixed(3) + ")");
                    fg.addColorStop(0.6, "rgba(170, 15, 0, " + (fa * 0.35).toFixed(3) + ")");
                    fg.addColorStop(1.0, "rgba(80, 0, 0, 0)");
                }

                ctx.fillStyle = fg;
                ctx.beginPath();
                ctx.arc(0, 0, p.size, 0, Math.PI * 2);
                ctx.fill();
                ctx.restore();
            } else if (p.kind === "spark") {
                // Motion-streaked ember spark
                ctx.globalCompositeOperation = "lighter";
                ctx.strokeStyle = st >= 4
                    ? "rgba(255, 235, 145, " + a.toFixed(3) + ")"
                    : "rgba(255, 145, 30, " + a.toFixed(3) + ")";
                ctx.lineWidth = p.size;
                ctx.lineCap = "round";
                ctx.beginPath();
                ctx.moveTo(p.x, p.y);
                ctx.lineTo(p.x - p.vx * 2.2, p.y - p.vy * 2.6);
                ctx.stroke();
            }
        }
        ctx.globalCompositeOperation = "source-over";
    }

    // Back layer: ambient fire glow, main flames, and rising smoke behind card
    Canvas {
        id: backCanvas
        anchors.fill: parent
        onPaint: fxRoot.drawParticles(getContext("2d"), false)
    }

    // RTX 5090 Founders Edition centerpiece (leaves generous flame headroom above)
    Image {
        id: gpuImage
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 0
        width: parent.width * 0.94
        height: parent.height * 0.68
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        source: "../../assets/rtx5090_fe.png"
    }

    // Front layer: sparks and foreground flame/smoke wisps
    Canvas {
        id: frontCanvas
        anchors.fill: parent
        onPaint: fxRoot.drawParticles(getContext("2d"), true)
    }
}
