// Dragon Ball Super OS - SDDM login theme
// Midnight background, electric blue focus, Dragon Ball orange action.

import QtQuick 2.15
import QtQuick.Controls 2.15

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#0B0E17"

    property string accent: "#29B6F6"
    property string accentAlt: "#FF8F00"
    property string cardColor: "#131826"
    property string textColor: "#E6EAF2"
    property string dimColor: "#A7B0C0"

    Image {
        id: background
        anchors.fill: parent
        source: "background.png"
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
    }

    // Dark wash keeps the card readable on bright art.
    Rectangle {
        anchors.fill: parent
        color: "#0B0E17"
        opacity: 0.35
    }

    // Clock
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 96
        spacing: 4

        Text {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.textColor
            font.family: "Noto Sans"
            font.pixelSize: 64
            font.weight: Font.Light
            text: Qt.formatTime(new Date(), "HH:mm")

            Timer {
                interval: 1000
                running: true
                repeat: true
                onTriggered: {
                    clock.text = Qt.formatTime(new Date(), "HH:mm")
                    dateLabel.text = Qt.formatDate(new Date(), "dddd, d MMMM yyyy")
                }
            }
        }

        Text {
            id: dateLabel
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.dimColor
            font.family: "Noto Sans"
            font.pixelSize: 18
            text: Qt.formatDate(new Date(), "dddd, d MMMM yyyy")
        }
    }

    // Login card
    Rectangle {
        id: card
        width: 420
        height: cardColumn.implicitHeight + 64
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 60
        radius: 18
        color: root.cardColor
        border.width: 1
        border.color: "#22304A"

        // Electric blue edge light
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 3
            radius: 2
            color: root.accent
        }

        Column {
            id: cardColumn
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 32
            spacing: 14
            width: parent.width - 64

            Image {
                anchors.horizontalCenter: parent.horizontalCenter
                source: "logo.png"
                sourceSize.width: 84
                sourceSize.height: 84
                smooth: true
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.textColor
                font.family: "Noto Sans"
                font.pixelSize: 24
                font.weight: Font.DemiBold
                text: "LINUXABRIDGED"
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.dimColor
                font.family: "Noto Sans"
                font.pixelSize: 13
                text: "Debian 13 - KDE Plasma - Btrfs snapshots"
            }

            Item { width: 1; height: 6 }

            TextField {
                id: userField
                width: parent.width
                placeholderText: "Username"
                text: userModel.lastUser
                color: root.textColor
                font.family: "Noto Sans"
                font.pixelSize: 15
                selectByMouse: true
                leftPadding: 14
                rightPadding: 14
                background: Rectangle {
                    height: 44
                    radius: 8
                    color: "#0F1420"
                    border.width: 1
                    border.color: userField.activeFocus ? root.accent : "#22304A"
                }
                Keys.onReturnPressed: login()
                Keys.onEnterPressed: login()
            }

            TextField {
                id: passField
                width: parent.width
                placeholderText: "Password"
                echoMode: TextInput.Password
                color: root.textColor
                font.family: "Noto Sans"
                font.pixelSize: 15
                leftPadding: 14
                rightPadding: 14
                passwordCharacter: "•"
                background: Rectangle {
                    height: 44
                    radius: 8
                    color: "#0F1420"
                    border.width: 1
                    border.color: passField.activeFocus ? root.accent : "#22304A"
                }
                Keys.onReturnPressed: login()
                Keys.onEnterPressed: login()
            }

            Rectangle {
                width: parent.width
                height: 46
                radius: 8
                color: loginArea.pressed ? "#E07E00" : root.accentAlt
                opacity: loginArea.pressed ? 0.95 : 1.0

                Text {
                    anchors.centerIn: parent
                    color: "#0B0E17"
                    font.family: "Noto Sans"
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    text: root.busy ? "Signing in..." : "Sign in"
                }

                MouseArea {
                    id: loginArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: login()
                }
            }

            Text {
                id: errorLabel
                width: parent.width
                color: "#FF5C5C"
                font.family: "Noto Sans"
                font.pixelSize: 13
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: ""
            }
        }
    }

    // Power actions
    Row {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 56
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 18

        Repeater {
            model: [
                { label: "Suspend", action: "suspend" },
                { label: "Reboot", action: "reboot" },
                { label: "Shut down", action: "shutdown" }
            ]

            Rectangle {
                width: 120
                height: 38
                radius: 19
                color: actionArea.containsMouse ? "#1B2233" : "#131826"
                border.width: 1
                border.color: actionArea.containsMouse ? root.accent : "#22304A"

                Text {
                    anchors.centerIn: parent
                    color: root.dimColor
                    font.family: "Noto Sans"
                    font.pixelSize: 13
                    text: modelData.label
                }

                MouseArea {
                    id: actionArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (modelData.action === "reboot") sddm.reboot()
                        else if (modelData.action === "shutdown") sddm.powerOff()
                        else sddm.suspend()
                    }
                }
            }
        }
    }

    property bool busy: false

    function login() {
        if (passField.text.length === 0)
            return
        root.busy = true
        errorLabel.text = ""
        sddm.login(userField.text, passField.text, sessionModel.lastIndex)
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.busy = false
            errorLabel.text = "Login failed. Check your password. Your power level is too low."
            passField.text = ""
            passField.forceActiveFocus()
        }
        function onLoginSucceeded() {
            root.busy = false
        }
    }

    Component.onCompleted: {
        showPasswordHint()
    }

    function showPasswordHint() {
        if (userField.text !== "" && passField.text === "")
            passField.forceActiveFocus()
        else
            userField.forceActiveFocus()
    }
}
