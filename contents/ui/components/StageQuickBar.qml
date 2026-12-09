import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property string activeMode: "none" // "none" | "pet" | "media"
    property bool hovered: false
    property bool barEnabled: true
    property string uiFontFamily: ""
    property color textColor: "#f8fafc"
    property color accentColor: "#c4b5fd"

    signal modeSelected(string modeValue)

    readonly property var modes: [
        { value: "none", icon: "🕒", label: "Reloj" },
        { value: "pet", icon: "🐾", label: "Mascota" },
        { value: "media", icon: "🎬", label: "Media" }
    ]

    implicitWidth: pill.implicitWidth
    implicitHeight: pill.implicitHeight

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        implicitWidth: buttonsRow.implicitWidth + 10
        implicitHeight: 28
        radius: 14
        color: Qt.rgba(0.05, 0.06, 0.11, 0.78)
        border.width: 1
        border.color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.38)

        opacity: (root.barEnabled && (root.hovered || pillHover.hovered)) ? 1.0 : 0.0
        visible: opacity > 0.01

        Behavior on opacity {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }

        HoverHandler {
            id: pillHover
        }

        RowLayout {
            id: buttonsRow
            anchors.centerIn: parent
            spacing: 4

            Repeater {
                model: root.modes

                delegate: Rectangle {
                    id: modeBtn
                    required property var modelData
                    readonly property bool isSelected: root.activeMode === modelData.value
                    readonly property bool compactMode: root.width > 0 && root.width < 250

                    implicitWidth: btnRow.implicitWidth + 12
                    implicitHeight: 22
                    radius: 11

                    color: isSelected
                        ? Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.32)
                        : (btnMouse.containsMouse
                            ? Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.14)
                            : "transparent")
                    border.width: isSelected ? 1 : 0
                    border.color: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.62)

                    RowLayout {
                        id: btnRow
                        anchors.centerIn: parent
                        spacing: 3

                        Text {
                            text: modeBtn.modelData.icon
                            font.pointSize: 8.5
                        }

                        Text {
                            visible: !modeBtn.compactMode
                            text: modeBtn.modelData.label
                            color: modeBtn.isSelected
                                ? root.textColor
                                : Qt.rgba(root.textColor.r, root.textColor.g, root.textColor.b, 0.78)
                            font.family: root.uiFontFamily
                            font.pointSize: 8
                            font.weight: modeBtn.isSelected ? Font.DemiBold : Font.Normal
                        }
                    }

                    MouseArea {
                        id: btnMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (!modeBtn.isSelected) {
                                root.modeSelected(modeBtn.modelData.value)
                            }
                        }
                    }
                }
            }
        }
    }
}
