import QtQuick
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    readonly property bool inPanel: (Plasmoid.formFactor === PlasmaCore.Types.Horizontal
        || Plasmoid.formFactor === PlasmaCore.Types.Vertical)

    preferredRepresentation: inPanel ? compactRepresentation : fullRepresentation
    switchWidth: 250
    switchHeight: 250

    fullRepresentation: FullRepresentation {}
    compactRepresentation: CompactRepresentation {}

    // Configuration bindings
    readonly property int pollInterval: Math.max(500, Plasmoid.configuration.pollInterval)
    readonly property int themeIndex: Plasmoid.configuration.themeIndex
    readonly property real bgOpacity: Math.max(0.30, Math.min(1.0, Plasmoid.configuration.bgOpacity / 100.0))

    // Theme palettes
    readonly property var themePalettes: [
        { name: "CYBER CYAN",     primary: "#00f0ff", secondary: "#00ff9d", tertiary: "#ffae00", bg: "#050b14" },
        { name: "NVIDIA EMERALD", primary: "#76b900", secondary: "#00f0ff", tertiary: "#ffd000", bg: "#060e07" },
        { name: "CRIMSON RED",    primary: "#ff2a55", secondary: "#00f0ff", tertiary: "#ffb800", bg: "#120509" },
        { name: "SYNTHWAVE UV",   primary: "#d44cff", secondary: "#00f0ff", tertiary: "#ff55b8", bg: "#0c0514" }
    ]

    readonly property var activePalette: themePalettes[((themeIndex % themePalettes.length) + themePalettes.length) % themePalettes.length]
    readonly property color primaryColor: activePalette.primary
    readonly property color secondaryColor: activePalette.secondary
    readonly property color tertiaryColor: activePalette.tertiary
    readonly property color warningColor: "#ffb800"
    readonly property color criticalColor: "#ff2a55"
    readonly property color bgDarkColor: activePalette.bg

    // GPU telemetry state
    property bool gpuOnline: false
    property string gpuName: "RTX 5090 FE"
    property real powerDraw: 0.0
    property real powerLimit: 575.0
    property real powerPercent: 0.0

    property real vramUsedMB: 0.0
    property real vramTotalMB: 1.0
    property real vramUsedGiB: 0.0
    property real vramTotalGiB: 0.0
    property real vramPercent: 0.0

    property int gpuUtil: 0
    property real gpuTemp: 0.0
    property int fanSpeed: 0
    property int gpuProcCount: 0
    property int gpuComputeProcCount: 0
    property var gpuProcesses: []

    // Fire stage: 0=Cool/Idle, 1=Smolder, 2=Smoke, 3=Fire, 4=Blazing Fire
    property int previewStageOverride: -1

    readonly property int liveFireStage: {
        if (!gpuOnline) return 0;
        if (powerPercent >= 85.0) return 4;
        if (powerPercent >= 60.0) return 3;
        if (powerPercent >= 35.0) return 2;
        if (powerPercent >= 15.0) return 1;
        return 0;
    }

    readonly property int effectiveFireStage: previewStageOverride >= 0 ? previewStageOverride : liveFireStage

    readonly property string fireStageLabel: {
        switch (effectiveFireStage) {
        case 1: return "SMOLDER";
        case 2: return "SMOKE";
        case 3: return "FIRE";
        case 4: return "BLAZING";
        default: return "IDLE";
        }
    }

    property bool _queryBusy: false
    property int _busyTicks: 0

    readonly property string telemetryCmd:
        "nvidia-smi --query-gpu=name,power.draw,power.limit,memory.used,memory.total,utilization.gpu,temperature.gpu,fan.speed --format=csv,noheader,nounits 2>/dev/null; " +
        "nvidia-smi --query-compute-apps=pid,used_memory --format=csv,noheader,nounits 2>/dev/null | awk -F',' '{gsub(/ /,\"\",$1); gsub(/ /,\"\",$2); if($1!=\"\") printf \"VMEM,%s,%s\\n\",$1,$2}'; " +
        "nvidia-smi pmon -c 1 2>/dev/null | awk '!/^#/ && NF>=10 {printf \"PROC,%s,%s,%s\\n\",$2,$3,$10}'"

    toolTipMainText: gpuName
    toolTipSubText: "PWR: " + Math.round(powerDraw) + "/" + Math.round(powerLimit) + "W | VRAM: "
        + vramUsedGiB.toFixed(1) + "/" + vramTotalGiB.toFixed(1) + " GB | PROCS: " + gpuProcCount

    function cycleTheme() {
        Plasmoid.configuration.themeIndex = (themeIndex + 1) % themePalettes.length;
    }

    function cyclePreviewStage() {
        if (previewStageOverride < 0) {
            previewStageOverride = 1;
        } else if (previewStageOverride >= 4) {
            previewStageOverride = -1;
        } else {
            previewStageOverride += 1;
        }
    }

    function safeFloat(val, fallback) {
        if (val === undefined || val === null) return fallback;
        var n = parseFloat(String(val).trim());
        return isNaN(n) ? fallback : n;
    }

    function safeInt(val, fallback) {
        if (val === undefined || val === null) return fallback;
        var n = parseInt(String(val).trim(), 10);
        return isNaN(n) ? fallback : n;
    }

    function parseTelemetry(stdout) {
        if (!stdout) return;
        var lines = stdout.split(/\r?\n/);
        var parsedGpu = false;
        var vramByPid = {};
        var procs = [];
        var compCount = 0;

        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim();
            if (!line) continue;

            if (line.indexOf("VMEM,") === 0) {
                var vParts = line.split(",");
                if (vParts.length >= 3) {
                    vramByPid[vParts[1].trim()] = safeFloat(vParts[2], 0);
                }
            } else if (line.indexOf("PROC,") === 0) {
                var pParts = line.split(",");
                if (pParts.length >= 4) {
                    var pidNum = safeInt(pParts[1], 0);
                    var pType = pParts[2].trim();
                    var pName = pParts.slice(3).join(",").trim();
                    if (pidNum > 0) {
                        var isComp = (pType.indexOf("C") !== -1);
                        if (isComp) compCount += 1;
                        procs.push({
                            pid: pidNum,
                            type: pType,
                            name: pName,
                            isCompute: isComp,
                            vramMB: vramByPid[String(pidNum)] || 0
                        });
                    }
                }
            } else if (!parsedGpu) {
                var gParts = line.split(",");
                if (gParts.length >= 8) {
                    parsedGpu = true;
                    gpuOnline = true;
                    gpuName = gParts[0].trim().toUpperCase();

                    var pDraw = safeFloat(gParts[1], 0.0);
                    var pLim = safeFloat(gParts[2], 1.0);
                    if (pLim <= 0) pLim = 1.0;

                    powerDraw = pDraw;
                    powerLimit = pLim;
                    powerPercent = Math.max(0, Math.min(100, (pDraw / pLim) * 100.0));

                    var vUsed = safeFloat(gParts[3], 0.0);
                    var vTotal = safeFloat(gParts[4], 1.0);
                    if (vTotal <= 0) vTotal = 1.0;

                    vramUsedMB = vUsed;
                    vramTotalMB = vTotal;
                    vramUsedGiB = vUsed / 1024.0;
                    vramTotalGiB = vTotal / 1024.0;
                    vramPercent = Math.max(0, Math.min(100, (vUsed / vTotal) * 100.0));

                    gpuUtil = safeInt(gParts[5], 0);
                    gpuTemp = safeFloat(gParts[6], 0.0);
                    fanSpeed = safeInt(gParts[7], 0);
                }
            }
        }

        if (!parsedGpu) {
            gpuOnline = false;
        }

        procs.sort(function(a, b) {
            if (a.isCompute !== b.isCompute) return a.isCompute ? -1 : 1;
            if (a.vramMB !== b.vramMB) return b.vramMB - a.vramMB;
            return b.pid - a.pid;
        });
        gpuProcesses = procs;
        gpuProcCount = procs.length;
        gpuComputeProcCount = compCount;
    }

    function killProcess(pid) {
        var pidInt = parseInt(pid, 10);
        if (isNaN(pidInt) || pidInt <= 0) return;
        var cmd = "kill -TERM " + pidInt + " 2>/dev/null; sleep 0.3; kill -0 " + pidInt + " 2>/dev/null && kill -KILL " + pidInt + " 2>/dev/null; true";
        killSource.connectSource(cmd);
    }

    Plasma5Support.DataSource {
        id: killSource
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName);
            root.pollNow();
        }
    }

    function pollNow() {
        if (_queryBusy) {
            _busyTicks += 1;
            if (_busyTicks < 5) return;
            telemetrySource.disconnectSource(telemetryCmd);
        }
        _queryBusy = true;
        _busyTicks = 0;
        telemetrySource.connectSource(telemetryCmd);
    }

    Plasma5Support.DataSource {
        id: telemetrySource
        engine: "executable"
        connectedSources: []
        onNewData: function(sourceName, data) {
            disconnectSource(sourceName);
            root._queryBusy = false;
            root._busyTicks = 0;
            if (data && data["stdout"] !== undefined) {
                root.parseTelemetry(data["stdout"]);
            }
        }
    }

    Timer {
        id: pollTimer
        interval: root.pollInterval
        running: true
        repeat: true
        onTriggered: root.pollNow()
    }

    Component.onCompleted: root.pollNow()
}
