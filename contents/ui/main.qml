import QtQuick

import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5Support

import "../code/util.js" as Util

PlasmoidItem {
    id: root

    property var usage: null
    property bool loading: false
    property bool refreshQueued: false
    property string lastError: ""
    property string period: plasmoid.configuration.period || "today"
    property string scriptPath: decodeURIComponent(Qt.resolvedUrl("../code/opencode-usage.sh").toString().replace(/^file:\/\//, ""))

    readonly property var totals: usage && usage.totals ? usage.totals : null
    readonly property var models: usage && usage.models ? usage.models : []
    readonly property var providers: usage && usage.providers ? usage.providers : []
    readonly property var sessions: usage && usage.sessions ? usage.sessions : []
    readonly property real openrouterCost: usage && usage.openrouterCost !== undefined ? Number(usage.openrouterCost) : 0
    readonly property real openrouterCredit: usage && usage.openrouterCredit !== undefined ? Number(usage.openrouterCredit) : 0
    readonly property string compactText: totals ? Util.formatTokens(totals.tokens) : "\u2014"
    readonly property string compactCost: totals && Number(totals.cost) > 0 ? Util.formatCost(totals.cost) : ""

    toolTipMainText: i18n("OpenCode Usage")
    toolTipSubText: {
        if (!totals) {
            return lastError !== "" ? lastError : i18n("Loading\u2026");
        }
        return i18n("%1 tokens \u00b7 %2 sessions \u00b7 %3", Util.formatFull(totals.tokens), Util.formatFull(totals.sessions), Util.formatCost(totals.cost));
    }

    compactRepresentation: CompactRepresentation {
        widget: root
        shortText: root.compactText
        costText: root.compactCost
        loading: root.loading
    }

    fullRepresentation: FullRepresentation {
        usage: root.usage
        period: root.period
        loading: root.loading
        lastError: root.lastError
        models: root.models
        providers: root.providers
        sessions: root.sessions
        openrouterCost: root.openrouterCost
        openrouterCredit: root.openrouterCredit

        onPeriodRequested: function (p) {
            root.setPeriod(p);
        }
        onRefreshRequested: {
            root.refresh();
        }
    }

    P5Support.DataSource {
        id: execSource
        engine: "executable"
        connectedSources: []

        onNewData: function (sourceName, data) {
            execSource.disconnectSource(sourceName);
            root.loading = false;
            timeoutTimer.stop();

            if (!data) {
                if (root.refreshQueued) {
                    root.refreshQueued = false;
                    root.refresh();
                }
                return;
            }

            if (Number(data["exit code"]) !== 0) {
                const err = data.stderr ? String(data.stderr).trim() : "";
                root.lastError = err !== "" ? err : i18n("Could not read usage data");
            } else {
                try {
                    const parsed = JSON.parse(String(data.stdout));
                    if (parsed && parsed.error) {
                        root.lastError = String(parsed.error);
                    } else {
                        root.usage = parsed;
                        root.lastError = "";
                    }
                } catch (e) {
                    root.lastError = i18n("Could not parse usage data");
                }
            }

            if (root.refreshQueued) {
                root.refreshQueued = false;
                root.refresh();
            }
        }
    }

    Timer {
        id: refreshTimer
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Timer {
        id: timeoutTimer
        interval: 20000
        onTriggered: {
            const pending = execSource.connectedSources.slice();
            for (let i = 0; i < pending.length; i++) {
                execSource.disconnectSource(pending[i]);
            }
            root.loading = false;
            root.lastError = i18n("Refresh timed out");
            if (root.refreshQueued) {
                root.refreshQueued = false;
                root.refresh();
            }
        }
    }

    onPeriodChanged: root.refresh()

    function setPeriod(p) {
        if (root.period === p) {
            return;
        }
        plasmoid.configuration.period = p;
        root.refresh();
    }

    function refresh() {
        if (root.loading) {
            root.refreshQueued = true;
            return;
        }
        root.loading = true;
        timeoutTimer.restart();
        const cmd = "sh " + root.scriptPath + " " + root.period;
        execSource.connectSource(cmd);
    }
}