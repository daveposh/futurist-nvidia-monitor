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
            // Seed initial particles immediately so stage transitions are instant
            var seedCount = fireStage === 1 ? 10 : (fireStage === 2 ? 18 : (fireStage === 3 ? 28 : 42));
            for (var i = 0; i < seedCount; i++) {
                spawnParticle(true);
            }
            backCanvas.requestPaint();
            frontCanvas.requestPaint();
        }
    }

    function spawnParticle(prewarm) {
        var cardW = gpuImage.paintedWidth > 0 ? gpuImage.paintedWidth : width * 0.85;
        var cardH = gpuImage.paintedHeight > 0 ? gpuImage.paintedHeight : height * 0.72;
        var cardX = (width - cardW) * 0.5;
        var cardY = height - cardH - 4;

        var st = fxRoot.fireStage;
        if (st <= 0) return;

        var kind = "ember";
        var r = Math.random();
        if (st === 1) {
            kind = r < 0.75 ? "ember" : "wisp";
        } else if (st === 2) {
            kind = r < 0.62 ? "smoke" : "ember";
        } else if (st === 3) {
            kind = r < 0.52 ? "flame" : (r < 0.80 ? "smoke" : "ember");
        } else if (st >= 4) {
            kind = r < 0.58 ? "flame" : (r < 0.78 ? "smoke" : "ember");
        }

        // Emitter spans along the top exhaust vent & upper shroud
        var rx = cardX + cardW * (0.16 + Math.random() * 0.68);
        var ry = kind === "flame"
            ? cardY + cardH * (0.06 + Math.random() * 0.24)
            : cardY + cardH * (0.10 + Math.random() * 0.40);

        var vx = (Math.random() - 0.5) * (kind === "ember" ? 1.1 : 0.65);
        var vy = 0;
        var life = 1.0;
        var decay = 0.02;
        var size = 4;

        if (kind === "ember") {
            vy = -(0.8 + Math.random() * (0.9 + st * 0.45));
            decay = 0.015 + Math.random() * 0.015;
            size = 1.6 + Math.random() * 2.4;
        } else if (kind === "wisp") {
            vy = -(0.5 + Math.random() * 0.7);
            decay = 0.012 + Math.random() * 0.010;
            size = 10 + Math.random() * 14;
        } else if (kind === "smoke") {
            vy = -(0.7 + Math.random() * (0.8 + st * 0.25));
            decay = 0.010 + Math.random() * 0.009;
            size = 14 + Math.random() * (14 + st * 3);
        } else if (kind === "flame") {
            vy = -(1.1 + Math.random() * (0.9 + st * 0.35));
            decay = 0.032 + Math.random() * 0.024;
            size = 8 + Math.random() * (7 + st * 2.5);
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
            front: (kind === "ember") || (kind === "flame" && Math.random() < 0.30) || (kind === "smoke" && Math.random() < 0.25),
            seed: Math.random() * 6.28
        };

        if (prewarm) {
            var steps = Math.floor((1.0 - p.life) / p.decay);
            p.x += p.vx * steps * 0.4;
            p.y += p.vy * steps * 0.4;
        }

        particles.push(p);
    }

    function stepParticles() {
        _time += 0.033;
        var st = fxRoot.fireStage;
        if (st <= 0) return;

        var maxParticles = st === 1 ? 26 : (st === 2 ? 48 : (st === 3 ? 85 : 140));
        var spawnPerTick = st === 1 ? 1 : (st === 2 ? 2 : (st === 3 ? 4 : 7));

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

            p.x += p.vx + Math.sin(_time * 4.0 + p.seed) * (p.kind === "ember" ? 0.35 : 0.22);
            p.y += p.vy;

            if (p.kind === "smoke" || p.kind === "wisp") {
                p.size += 0.32;
                p.vy *= 0.992;
            } else if (p.kind === "flame") {
                p.size *= 0.985;
                p.vy *= 1.012;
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
        var cardH = gpuImage.paintedHeight > 0 ? gpuImage.paintedHeight : h * 0.72;
        var cx = w * 0.5;
        var cy = h - cardH * 0.52;

        // Ambient heat/fire aura behind the 5090 FE (contained inside bounds so edges never clip)
        if (!isFront && st > 0) {
            var pulse = 0.85 + 0.15 * Math.sin(fxRoot._time * (2.5 + st * 2.0));
            var auraAlpha = (st === 1 ? 0.22 : (st === 2 ? 0.28 : (st === 3 ? 0.46 : 0.65))) * pulse;
            var auraR = Math.min(w * 0.46, h * 0.46);
            var aura = ctx.createRadialGradient(cx, cy, cardH * 0.10, cx, cy - cardH * 0.08, auraR);
            if (st <= 2) {
                aura.addColorStop(0.0, "rgba(255, 85, 0, " + auraAlpha.toFixed(3) + ")");
                aura.addColorStop(0.55, "rgba(180, 35, 0, " + (auraAlpha * 0.45).toFixed(3) + ")");
                aura.addColorStop(1.0, "rgba(0, 0, 0, 0)");
            } else {
                aura.addColorStop(0.0, "rgba(255, 195, 40, " + auraAlpha.toFixed(3) + ")");
                aura.addColorStop(0.45, "rgba(255, 65, 0, " + (auraAlpha * 0.65).toFixed(3) + ")");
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

            if (p.kind === "smoke" || p.kind === "wisp") {
                ctx.globalCompositeOperation = "source-over";
                var smokeAlpha = (p.kind === "wisp" ? 0.16 : 0.36) * Math.sin(a * Math.PI);
                var g = ctx.createRadialGradient(p.x, p.y, 1, p.x, p.y, p.size);
                if (a > 0.65 && st >= 2) {
                    g.addColorStop(0.0, "rgba(110, 62, 42, " + smokeAlpha.toFixed(3) + ")");
                } else {
                    g.addColorStop(0.0, "rgba(70, 74, 82, " + smokeAlpha.toFixed(3) + ")");
                }
                g.addColorStop(1.0, "rgba(30, 32, 38, 0)");
                ctx.fillStyle = g;
                ctx.beginPath();
                ctx.arc(p.x, p.y, p.size, 0, Math.PI * 2);
                ctx.fill();
            } else if (p.kind === "flame") {
                ctx.globalCompositeOperation = "lighter";
                var flameH = p.size * (st >= 4 ? 1.85 : 1.55);
                var flameW = p.size * 0.60;
                var sway = Math.sin(fxRoot._time * 13.0 + p.seed) * flameW * 0.45;
                var tipY = Math.max(4, p.y - flameH);
                var edgeFade = Math.max(0.0, Math.min(1.0, (p.y - flameH * 0.4) / 26.0));

                var fg = ctx.createLinearGradient(p.x, p.y + flameW * 0.4, p.x + sway, tipY);
                var fa = Math.min(0.85, a * (st >= 4 ? 0.72 : 0.58)) * edgeFade;
                if (st >= 4 && a > 0.55) {
                    fg.addColorStop(0.0, "rgba(255, 245, 190, " + fa.toFixed(3) + ")");
                    fg.addColorStop(0.45, "rgba(255, 130, 15, " + (fa * 0.78).toFixed(3) + ")");
                    fg.addColorStop(1.0, "rgba(210, 30, 0, 0)");
                } else {
                    fg.addColorStop(0.0, "rgba(255, 190, 50, " + fa.toFixed(3) + ")");
                    fg.addColorStop(0.5, "rgba(255, 70, 5, " + (fa * 0.72).toFixed(3) + ")");
                    fg.addColorStop(1.0, "rgba(180, 15, 0, 0)");
                }

                ctx.fillStyle = fg;
                ctx.beginPath();
                ctx.moveTo(p.x, p.y + flameW * 0.35);
                ctx.quadraticCurveTo(p.x - flameW, p.y - flameH * 0.32, p.x + sway, tipY);
                ctx.quadraticCurveTo(p.x + flameW, p.y - flameH * 0.32, p.x, p.y + flameW * 0.35);
                ctx.closePath();
                ctx.fill();
            } else if (p.kind === "ember") {
                ctx.globalCompositeOperation = "lighter";
                ctx.beginPath();
                ctx.arc(p.x, p.y, p.size, 0, Math.PI * 2);
                ctx.fillStyle = st >= 4
                    ? "rgba(255, 235, 130, " + a.toFixed(3) + ")"
                    : "rgba(255, 130, 25, " + a.toFixed(3) + ")";
                ctx.fill();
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

    // Front layer: embers, sparks, and foreground flame/smoke wisps
    Canvas {
        id: frontCanvas
        anchors.fill: parent
        onPaint: fxRoot.drawParticles(getContext("2d"), true)
    }
}
