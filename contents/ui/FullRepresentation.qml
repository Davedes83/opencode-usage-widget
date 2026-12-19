import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2

import org.kde.plasma.components as PlasmaComponents3
import org.kde.plasma.extras as PlasmaExtras
import org.kde.kirigami as Kirigami

import "../code/util.js" as Util

PlasmaExtras.Representation {
    id: full

    property var usage: null
    property string period: "today"
    property bool loading: false
    property string lastError: ""
    property var models: []
    property var providers: []
    property var sessions: []
    readonly property var sessionsByProvider: {
        let map = {};
        for (let i = 0; i < sessions.length; i++) {
            let s = sessions[i];
            if (s && s.provider) {
                if (!map[s.provider]) map[s.provider] = [];
                map[s.provider].push(s);
            }
        }
        return map;
    }
    readonly property var totals: usage && usage.totals ? usage.totals : null
    readonly property bool hasData: totals !== null && Number(totals.messages) > 0
    property real openrouterCost: 0
    property real openrouterCredit: 0

    signal periodRequested(string period)
    signal refreshRequested()

    function providerMessages(p) {
        for (let i = 0; i < providers.length; i++) {
            if (providers[i] && providers[i].provider === p) {
                return Number(providers[i].messages || 0);
            }
        }
        return 0;
    }

    function openrouterRequests() {
        return providerMessages("openrouter");
    }

    function isLocalProvider(p) {
        return ["ollama", "lmstudio", "lm-studio", "llamacpp", "llama.cpp", "llama-cpp", "local", "vllm", "localai"].indexOf(p) >= 0;
    }

    function providerLabel(p) {
        if (!p) {
            return i18n("Unknown");
        }
        if (p === "openrouter") {
            return i18n("OpenRouter");
        }
        if (p === "opencode") {
            return i18n("Opencode");
        }
        if (isLocalProvider(p)) {
            return i18n("Local");
        }
        return p.charAt(0).toUpperCase() + p.slice(1);
    }

    function providerInitials(p) {
        if (p === "openrouter") {
            return "OR";
        }
        if (p === "opencode") {
            return "OC";
        }
        if (isLocalProvider(p)) {
            return "LO";
        }
        return (p || "?").substring(0, 2).toUpperCase();
    }

    collapseMarginsHint: true
    Layout.minimumWidth: Kirigami.Units.gridUnit * 40
    Layout.preferredWidth: Kirigami.Units.gridUnit * 40
    Layout.minimumHeight: Kirigami.Units.gridUnit * 54
    Layout.preferredHeight: Kirigami.Units.gridUnit * 64

    header: PlasmaExtras.PlasmoidHeading {
        RowLayout {
            anchors.fill: parent
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Icon {
                source: "ai.opencode.desktop"
                implicitWidth: Kirigami.Units.iconSizes.smallMedium
                implicitHeight: Kirigami.Units.iconSizes.smallMedium
                Layout.alignment: Qt.AlignVCenter
            }

            PlasmaComponents3.Label {
                text: i18n("OpenCode Usage")
                font.bold: true
                font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.2
                Layout.fillWidth: true
                Layout.leftMargin: Kirigami.Units.smallSpacing
                elide: Text.ElideRight
            }

            PlasmaComponents3.BusyIndicator {
                visible: full.loading
                running: full.loading
                implicitWidth: Kirigami.Units.iconSizes.smallMedium
                implicitHeight: Kirigami.Units.iconSizes.smallMedium
            }

            PlasmaComponents3.ToolButton {
                icon.name: "view-refresh"
                enabled: !full.loading
                onClicked: full.refreshRequested()

                PlasmaComponents3.ToolTip {
                    text: i18n("Refresh now")
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.smallSpacing
        spacing: Kirigami.Units.smallSpacing

        // Period selector
        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents3.Label {
                text: i18n("Period:")
                opacity: 0.6
            }

            Kirigami.ComboBox {
                id: periodCombo
                model: [
                    { text: i18n("Today"), value: "today" },
                    { text: i18n("7 days"), value: "7d" },
                    { text: i18n("30 days"), value: "30d" },
                    { text: i18n("All time"), value: "all" }
                ]
                currentIndex: periodCombo.model.find(function (m) { return m.value === full.period; })
                onActivated: {
                    full.periodRequested(periodCombo.model[periodCombo.currentIndex].value);
                }
                Layout.fillWidth: true
            }
        }

        // Totals cards
        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            StatBlock {
                label: i18n("Total Tokens")
                value: full.totals ? Util.formatTokens(full.totals.tokens) : "\u2014"
                sublabel: full.totals ? i18n("%1 in / %2 out / %3 reasoning",
                    Util.formatFull(full.totals.tokensIn), Util.formatFull(full.totals.tokensOut), Util.formatFull(full.totals.tokensReasoning)) : ""
                icon: "format-list-numbered"
            }

            StatBlock {
                label: i18n("Cost")
                value: full.totals ? Util.formatCost(full.totals.cost) : "\u2014"
                sublabel: full.openrouterCost > 0 ? i18n("OpenRouter: %1", Util.formatCost(full.openrouterCost)) : ""
                icon: "office-money"
            }

            StatBlock {
                label: i18n("Sessions")
                value: full.totals ? Util.formatFull(full.totals.sessions) : "\u2014"
                sublabel: full.totals ? i18n("%1 messages", Util.formatFull(full.totals.messages)) : ""
                icon: "system-run"
            }

            StatBlock {
                label: i18n("OpenRouter Credit")
                value: full.openrouterCredit > 0 ? Util.formatCost(full.openrouterCredit) : "\u2014"
                sublabel: full.openrouterCredit > 0 ? i18n("Remaining balance") : ""
                icon: "account-balance"
            }
        }

        // By provider
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.smallSpacing
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents3.Label {
                text: i18n("BY PROVIDER")
                font.bold: true
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                opacity: 0.6
            }

            Kirigami.Separator {
                Layout.fillWidth: true
            }
        }

        ListView {
            id: providerList
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 12
            visible: full.providers.length > 0
            clip: true
            model: full.providers
            spacing: 0
            boundsBehavior: Flickable.StopAtBounds

            QQC2.ScrollBar.vertical: QQC2.ScrollBar { policy: QQC2.ScrollBar.AlwaysOff }

            delegate: PlasmaComponents3.ItemDelegate {
                width: providerList.width
                hoverEnabled: true
                background: Rectangle { color: "transparent" }
                topPadding: Kirigami.Units.gridUnit * 0.7
                bottomPadding: Kirigami.Units.gridUnit * 0.7
                leftPadding: Kirigami.Units.smallSpacing
                rightPadding: Kirigami.Units.smallSpacing

                contentItem: RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.gridUnit * 0.5

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.gridUnit * 0.3

                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            text: full.providerLabel(modelData.provider)
                            font.bold: true
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }

                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            text: i18n("%1 msgs \u00b7 %2 in / %3 out",
                                Util.formatFull(modelData.messages),
                                Util.formatTokens(modelData.tokensIn),
                                Util.formatTokens(modelData.tokensOut))
                            opacity: 0.6
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }
                    }

                    ColumnLayout {
                        spacing: 0
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 5.5

                        PlasmaComponents3.Label {
                            text: Util.formatTokens(modelData.tokens)
                            font.bold: true
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.15
                            horizontalAlignment: Text.AlignRight
                            Layout.alignment: Qt.AlignRight
                            wrapMode: Text.NoWrap
                        }

                        PlasmaComponents3.Label {
                            text: Number(modelData.cost) > 0 ? Util.formatCost(modelData.cost) : ""
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            opacity: 0.6
                            horizontalAlignment: Text.AlignRight
                            Layout.alignment: Qt.AlignRight
                            wrapMode: Text.NoWrap
                        }
                    }
                }
            }
        }

        // By agent
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.smallSpacing
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents3.Label {
                text: i18n("BY AGENT")
                font.bold: true
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                opacity: 0.6
            }

            Kirigami.Separator {
                Layout.fillWidth: true
            }
        }

        ListView {
            id: agentList
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 12
            visible: full.usage && full.usage.agents.length > 0
            clip: true
            model: full.usage.agents
            spacing: 0
            boundsBehavior: Flickable.StopAtBounds

            QQC2.ScrollBar.vertical: QQC2.ScrollBar { policy: QQC2.ScrollBar.AlwaysOff }

            delegate: PlasmaComponents3.ItemDelegate {
                width: agentList.width
                hoverEnabled: true
                background: Rectangle { color: "transparent" }
                topPadding: Kirigami.Units.gridUnit * 0.7
                bottomPadding: Kirigami.Units.gridUnit * 0.7
                leftPadding: Kirigami.Units.smallSpacing
                rightPadding: Kirigami.Units.smallSpacing

                contentItem: RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.gridUnit * 0.5

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.gridUnit * 0.3

                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            text: modelData.agent
                            font.bold: true
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }

                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            text: i18n("%1 msgs \u00b7 %2 in / %3 out",
                                Util.formatFull(modelData.messages),
                                Util.formatTokens(modelData.tokensIn),
                                Util.formatTokens(modelData.tokensOut))
                            opacity: 0.6
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }
                    }

                    ColumnLayout {
                        spacing: 0
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 5.5

                        PlasmaComponents3.Label {
                            text: Util.formatTokens(modelData.tokens)
                            font.bold: true
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.15
                            horizontalAlignment: Text.AlignRight
                            Layout.alignment: Qt.AlignRight
                            wrapMode: Text.NoWrap
                        }

                        PlasmaComponents3.Label {
                            text: Number(modelData.cost) > 0 ? Util.formatCost(modelData.cost) : ""
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            opacity: 0.6
                            horizontalAlignment: Text.AlignRight
                            Layout.alignment: Qt.AlignRight
                            wrapMode: Text.NoWrap
                        }
                    }
                }
            }
        }

        // By model
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.smallSpacing
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents3.Label {
                text: i18n("BY MODEL")
                font.bold: true
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                opacity: 0.6
            }

            Kirigami.Separator {
                Layout.fillWidth: true
            }
        }

        ListView {
            id: modelList
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 12
            visible: full.models.length > 0
            clip: true
            model: full.models
            spacing: 0
            boundsBehavior: Flickable.StopAtBounds

            QQC2.ScrollBar.vertical: QQC2.ScrollBar { policy: QQC2.ScrollBar.AlwaysOff }

            delegate: PlasmaComponents3.ItemDelegate {
                width: modelList.width
                hoverEnabled: true
                background: Rectangle { color: "transparent" }
                topPadding: Kirigami.Units.gridUnit * 0.7
                bottomPadding: Kirigami.Units.gridUnit * 0.7
                leftPadding: Kirigami.Units.smallSpacing
                rightPadding: Kirigami.Units.smallSpacing

                contentItem: RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.gridUnit * 0.5

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.gridUnit * 0.3

                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            text: modelData.model.id
                            font.bold: true
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }

                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            text: i18n("%1 \u00b7 %2 msgs \u00b7 %3 in / %4 out",
                                full.providerLabel(modelData.model.providerID),
                                Util.formatFull(modelData.messages),
                                Util.formatTokens(modelData.tokensIn),
                                Util.formatTokens(modelData.tokensOut))
                            opacity: 0.6
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }
                    }

                    ColumnLayout {
                        spacing: 0
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 5.5

                        PlasmaComponents3.Label {
                            text: Util.formatTokens(modelData.tokens)
                            font.bold: true
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.15
                            horizontalAlignment: Text.AlignRight
                            Layout.alignment: Qt.AlignRight
                            wrapMode: Text.NoWrap
                        }

                        PlasmaComponents3.Label {
                            text: Number(modelData.cost) > 0 ? Util.formatCost(modelData.cost) : ""
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            opacity: 0.6
                            horizontalAlignment: Text.AlignRight
                            Layout.alignment: Qt.AlignRight
                            wrapMode: Text.NoWrap
                        }
                    }
                }
            }
        }

        // By session
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.smallSpacing
            spacing: Kirigami.Units.smallSpacing

            PlasmaComponents3.Label {
                text: i18n("BY SESSION")
                font.bold: true
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                opacity: 0.6
            }

            Kirigami.Separator {
                Layout.fillWidth: true
            }
        }

        ListView {
            id: sessionList
            Layout.fillWidth: true
            Layout.preferredHeight: Kirigami.Units.gridUnit * 12
            visible: full.sessions.length > 0
            clip: true
            model: full.sessions
            spacing: 0
            boundsBehavior: Flickable.StopAtBounds

            QQC2.ScrollBar.vertical: QQC2.ScrollBar { policy: QQC2.ScrollBar.AlwaysOff }

            delegate: PlasmaComponents3.ItemDelegate {
                width: sessionList.width
                hoverEnabled: true
                background: Rectangle { color: "transparent" }
                topPadding: Kirigami.Units.gridUnit * 0.7
                bottomPadding: Kirigami.Units.gridUnit * 0.7
                leftPadding: Kirigami.Units.smallSpacing
                rightPadding: Kirigami.Units.smallSpacing

                contentItem: RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.gridUnit * 0.5

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: Kirigami.Units.gridUnit * 0.3

                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            text: modelData.title || i18n("Session")
                            font.bold: true
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }

                        PlasmaComponents3.Label {
                            Layout.fillWidth: true
                            text: i18n("%1 msgs \u00b7 %2 in / %3 out",
                                Util.formatFull(modelData.messages),
                                Util.formatTokens(modelData.tokensIn),
                                Util.formatTokens(modelData.tokensOut))
                            opacity: 0.6
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            elide: Text.ElideRight
                            wrapMode: Text.NoWrap
                        }
                    }

                    ColumnLayout {
                        spacing: 0
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: Kirigami.Units.gridUnit * 5.5

                        PlasmaComponents3.Label {
                            text: Util.formatTokens(modelData.tokens)
                            font.bold: true
                            font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.15
                            horizontalAlignment: Text.AlignRight
                            Layout.alignment: Qt.AlignRight
                            wrapMode: Text.NoWrap
                        }

                        PlasmaComponents3.Label {
                            text: Number(modelData.cost) > 0 ? Util.formatCost(modelData.cost) : ""
                            font.pointSize: Kirigami.Theme.smallFont.pointSize
                            opacity: 0.6
                            horizontalAlignment: Text.AlignRight
                            Layout.alignment: Qt.AlignRight
                            wrapMode: Text.NoWrap
                        }
                    }
                }
            }
        }

        PlasmaComponents3.Label {
            visible: !full.hasData && !full.loading && full.lastError === ""
            Layout.fillWidth: true
            Layout.fillHeight: true
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            opacity: 0.7
            text: i18n("No usage recorded for this period")
        }

        PlasmaComponents3.Label {
            visible: full.lastError !== ""
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            color: Kirigami.Theme.negativeTextColor
            text: full.lastError
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Kirigami.Units.smallSpacing

            PlasmaComponents3.Label {
                Layout.fillWidth: true
                opacity: 0.5
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                elide: Text.ElideRight
                text: full.usage && full.usage.updated ? i18n("Updated %1", Qt.formatTime(new Date(full.usage.updated * 1000), "hh:mm")) : ""
            }

            PlasmaComponents3.Label {
                opacity: 0.4
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                text: i18n("OpenCode")
            }
        }
    }
}