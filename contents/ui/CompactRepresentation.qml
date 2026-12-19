import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami

MouseArea {
    id: compact

    property var widget
    property string shortText: "\u2014"
    property string costText: ""
    property bool loading: false

    Layout.minimumWidth: row.implicitWidth + Kirigami.Units.smallSpacing * 2
    Layout.preferredWidth: Layout.minimumWidth
    Layout.maximumWidth: Kirigami.Units.gridUnit * 12
    implicitHeight: row.implicitHeight + Kirigami.Units.smallSpacing

    hoverEnabled: true
    onClicked: {
        if (widget) {
            widget.expanded = !widget.expanded
        }
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: Kirigami.Units.smallSpacing

        Kirigami.Icon {
            source: "ai.opencode.desktop"
            implicitWidth: Kirigami.Units.iconSizes.smallMedium
            implicitHeight: Kirigami.Units.iconSizes.smallMedium
            opacity: compact.loading ? 0.5 : 1.0
        }

        PlasmaComponents3.Label {
            text: compact.shortText
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }

        PlasmaComponents3.Label {
            visible: compact.costText.length > 0
            text: compact.costText
            opacity: 0.7
            font.pointSize: Kirigami.Theme.smallFont.pointSize
        }
    }
}