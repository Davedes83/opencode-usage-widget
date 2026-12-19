import QtQuick
import QtQuick.Layouts

import org.kde.plasma.components as PlasmaComponents3
import org.kde.kirigami as Kirigami

Rectangle {
    id: stat

    property string label: ""
    property string value: ""
    property string icon: ""
    property string sublabel: ""

    Layout.fillWidth: true
    Layout.preferredHeight: Kirigami.Units.gridUnit * 5.25
    Layout.maximumHeight: Kirigami.Units.gridUnit * 5.25
    implicitWidth: Kirigami.Units.gridUnit * 8
    implicitHeight: Kirigami.Units.gridUnit * 5.25
    radius: Kirigami.Units.smallSpacing
    color: Qt.alpha(Kirigami.Theme.textColor, 0.06)
    border.color: Qt.alpha(Kirigami.Theme.textColor, 0.12)
    border.width: 1

    ColumnLayout {
        id: cardColumn
        anchors.fill: parent
        anchors.margins: Kirigami.Units.gridUnit * 0.6
        spacing: Kirigami.Units.smallSpacing

        RowLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            Kirigami.Icon {
                source: stat.icon
                implicitWidth: Kirigami.Units.iconSizes.small
                implicitHeight: Kirigami.Units.iconSizes.small
                color: "#3daee9"
                visible: stat.icon !== ""
            }

            PlasmaComponents3.Label {
                Layout.fillWidth: true
                text: stat.label.toUpperCase()
                font.bold: true
                font.pointSize: Kirigami.Theme.smallFont.pointSize
                opacity: 0.65
                elide: Text.ElideRight
                wrapMode: Text.NoWrap
            }
        }

        PlasmaComponents3.Label {
            Layout.fillWidth: true
            text: stat.value
            font.bold: true
            font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.45
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
        }

        PlasmaComponents3.Label {
            Layout.fillWidth: true
            text: stat.sublabel
            opacity: 0.55
            font.pointSize: Kirigami.Theme.smallFont.pointSize
            elide: Text.ElideRight
            wrapMode: Text.NoWrap
            visible: stat.sublabel !== ""
        }
    }
}