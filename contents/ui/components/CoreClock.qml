import QtQuick
import QtQuick.Layouts

Item {
    id: root

    property bool showClock: true
    property bool use24Hour: false
    property bool showSeconds: false
    property bool showWeekday: true
    property bool showDate: true
    property string dateFormat: "d 'de' MMMM"
    property string clockAlignment: "center"
    property string fontFamily: ""
    property string uiFontFamily: ""
    property int clockFontSize: 54
    property int dateFontSize: 14
    property string fontWeightName: "light"
    property color textColor: "#f8fafc"
    property color dateColor: textColor
    property color greetingColor: accentColor
    property color accentColor: "#c4b5fd"
    property bool useTextShadow: true
    property string greetingText: ""

    property date currentDateTime: new Date()

    readonly property int resolvedHorizontalAlignment: {
        if (clockAlignment === "left") return Qt.AlignLeft
        if (clockAlignment === "right") return Qt.AlignRight
        return Qt.AlignHCenter
    }

    readonly property int resolvedTextAlignment: {
        if (clockAlignment === "left") return Text.AlignLeft
        if (clockAlignment === "right") return Text.AlignRight
        return Text.AlignHCenter
    }

    readonly property int resolvedFontWeight: {
        if (fontWeightName === "normal") return Font.Normal
        if (fontWeightName === "demibold") return Font.DemiBold
        if (fontWeightName === "bold") return Font.Bold
        return Font.Light
    }

    readonly property string formattedTime: {
        const dt = currentDateTime
        let hours = dt.getHours()
        const minutes = String(dt.getMinutes()).padStart(2, "0")
        const seconds = String(dt.getSeconds()).padStart(2, "0")

        if (use24Hour) {
            const hh = String(hours).padStart(2, "0")
            return showSeconds ? (hh + ":" + minutes + ":" + seconds) : (hh + ":" + minutes)
        }

        const hh12 = hours % 12 === 0 ? 12 : (hours % 12)
        return showSeconds ? (hh12 + ":" + minutes + ":" + seconds) : (hh12 + ":" + minutes)
    }

    readonly property string meridiemText: {
        if (use24Hour) return ""
        return currentDateTime.getHours() >= 12 ? "PM" : "AM"
    }

    readonly property string formattedWeekday: {
        const days = [
            "Domingo",
            "Lunes",
            "Martes",
            "Miércoles",
            "Jueves",
            "Viernes",
            "Sábado"
        ]
        return days[currentDateTime.getDay()] || ""
    }

    readonly property string formattedDate: {
        const fmt = dateFormat && dateFormat.trim().length > 0 ? dateFormat : "d 'de' MMMM"
        return Qt.formatDate(currentDateTime, fmt)
    }

    readonly property string combinedDateLine: {
        if (showWeekday && showDate) {
            return formattedWeekday + " · " + formattedDate
        }
        if (showWeekday) {
            return formattedWeekday
        }
        if (showDate) {
            return formattedDate
        }
        return ""
    }

    implicitWidth: clockColumn.implicitWidth
    implicitHeight: clockColumn.implicitHeight
    visible: showClock

    function syncAndScheduleTick() {
        const now = new Date()
        currentDateTime = now

        if (!showClock) {
            clockTimer.stop()
            return
        }

        if (showSeconds) {
            clockTimer.interval = Math.max(50, 1000 - now.getMilliseconds() + 15)
        } else {
            const msToNextMinute = (60 - now.getSeconds()) * 1000 - now.getMilliseconds() + 40
            clockTimer.interval = Math.max(250, msToNextMinute)
        }
        clockTimer.restart()
    }

    Timer {
        id: clockTimer
        repeat: false
        running: false
        onTriggered: root.syncAndScheduleTick()
    }

    onShowClockChanged: syncAndScheduleTick()
    onShowSecondsChanged: syncAndScheduleTick()
    Component.onCompleted: syncAndScheduleTick()

    ColumnLayout {
        id: clockColumn
        anchors.fill: parent
        spacing: 4

        // Time Row (Hour + optional subtle AM/PM)
        RowLayout {
            Layout.alignment: root.resolvedHorizontalAlignment
            spacing: 6

            Item {
                implicitWidth: timeLabel.implicitWidth
                implicitHeight: timeLabel.implicitHeight

                Text {
                    visible: root.useTextShadow
                    x: 0
                    y: 2
                    text: root.formattedTime
                    color: Qt.rgba(0, 0, 0, 0.45)
                    font.family: root.fontFamily
                    font.pointSize: root.clockFontSize
                    font.weight: root.resolvedFontWeight
                    font.letterSpacing: -1.0
                    renderType: Text.NativeRendering
                }

                Text {
                    id: timeLabel
                    text: root.formattedTime
                    color: root.textColor
                    font.family: root.fontFamily
                    font.pointSize: root.clockFontSize
                    font.weight: root.resolvedFontWeight
                    font.letterSpacing: -1.0
                    renderType: Text.NativeRendering
                }
            }

            Item {
                visible: root.meridiemText.length > 0
                Layout.alignment: Qt.AlignBaseline
                Layout.bottomMargin: Math.round(root.clockFontSize * 0.16)
                implicitWidth: meridiemLabel.implicitWidth
                implicitHeight: meridiemLabel.implicitHeight

                Text {
                    visible: root.useTextShadow
                    x: 0
                    y: 1
                    text: root.meridiemText
                    color: Qt.rgba(0, 0, 0, 0.45)
                    font.family: root.fontFamily
                    font.pointSize: Math.max(10, Math.round(root.clockFontSize * 0.24))
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.2
                }

                Text {
                    id: meridiemLabel
                    text: root.meridiemText
                    color: root.greetingColor
                    font.family: root.fontFamily
                    font.pointSize: Math.max(10, Math.round(root.clockFontSize * 0.24))
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1.2
                }
            }
        }

        // Weekday & Date Row
        Item {
            visible: root.combinedDateLine.length > 0
            Layout.alignment: root.resolvedHorizontalAlignment
            implicitWidth: dateLabel.implicitWidth
            implicitHeight: dateLabel.implicitHeight

            Text {
                visible: root.useTextShadow
                x: 0
                y: 1
                text: root.combinedDateLine
                color: Qt.rgba(0, 0, 0, 0.45)
                horizontalAlignment: root.resolvedTextAlignment
                font.family: root.uiFontFamily || root.fontFamily
                font.pointSize: root.dateFontSize
                font.weight: Font.Medium
                font.letterSpacing: 0.4
            }

            Text {
                id: dateLabel
                text: root.combinedDateLine
                color: Qt.rgba(root.dateColor.r, root.dateColor.g, root.dateColor.b, 0.94)
                horizontalAlignment: root.resolvedTextAlignment
                font.family: root.uiFontFamily || root.fontFamily
                font.pointSize: root.dateFontSize
                font.weight: Font.Medium
                font.letterSpacing: 0.4
            }
        }

        // Optional Subtle Greeting / Tagline
        Item {
            visible: root.greetingText.trim().length > 0
            Layout.alignment: root.resolvedHorizontalAlignment
            Layout.topMargin: 2
            implicitWidth: greetingLabel.implicitWidth
            implicitHeight: greetingLabel.implicitHeight

            Text {
                visible: root.useTextShadow
                x: 0
                y: 1
                text: root.greetingText
                color: Qt.rgba(0, 0, 0, 0.42)
                horizontalAlignment: root.resolvedTextAlignment
                font.family: root.uiFontFamily || root.fontFamily
                font.pointSize: Math.max(10, root.dateFontSize - 2)
                font.weight: Font.Normal
                font.letterSpacing: 0.6
            }

            Text {
                id: greetingLabel
                text: root.greetingText
                color: Qt.rgba(root.greetingColor.r, root.greetingColor.g, root.greetingColor.b, 0.95)
                horizontalAlignment: root.resolvedTextAlignment
                font.family: root.uiFontFamily || root.fontFamily
                font.pointSize: Math.max(10, root.dateFontSize - 2)
                font.weight: Font.Normal
                font.letterSpacing: 0.6
            }
        }
    }
}
