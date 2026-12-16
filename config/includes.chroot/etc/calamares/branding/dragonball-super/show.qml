/* Dragon Ball Super OS - installer slideshow */

import QtQuick 2.0
import calamares.slideshow 1.0

Presentation {
    id: presentation

    Timer {
        interval: 9000
        running: true
        repeat: true
        onTriggered: presentation.advance()
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0B0E17"

            Column {
                anchors.centerIn: parent
                width: parent.width * 0.8
                spacing: 18

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    color: "#FF8F00"
                    font.family: "Noto Sans"
                    font.pixelSize: 34
                    font.weight: Font.DemiBold
                    text: "Btrfs with instant rollback"
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    color: "#E6EAF2"
                    font.family: "Noto Sans"
                    font.pixelSize: 16
                    wrapMode: Text.WordWrap
                    text: "The installer creates @ and @home subvolumes, turns on zstd compression, and writes snapper configuration. Snapshot entries appear in the GRUB boot menu."
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 120
                    height: 3
                    radius: 2
                    color: "#29B6F6"
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0B0E17"

            Column {
                anchors.centerIn: parent
                width: parent.width * 0.8
                spacing: 18

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    color: "#FF8F00"
                    font.family: "Noto Sans"
                    font.pixelSize: 34
                    font.weight: Font.DemiBold
                    text: "Your tools, side by side"
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    color: "#E6EAF2"
                    font.family: "Noto Sans"
                    font.pixelSize: 16
                    wrapMode: Text.WordWrap
                    text: "VS Code, Neovim, Docker, Podman and Distrobox are ready. Run Arch, Fedora or Ubuntu containers and export their tools to your KDE menu."
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    color: "#A7B0C0"
                    font.family: "Noto Sans"
                    font.pixelSize: 14
                    wrapMode: Text.WordWrap
                    text: "Blender, Krita, GIMP, Inkscape, Kdenlive, OBS Studio and Audacity are included. Flatpak and Flathub are configured."
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0B0E17"

            Column {
                anchors.centerIn: parent
                width: parent.width * 0.8
                spacing: 18

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    color: "#FF8F00"
                    font.family: "Noto Sans"
                    font.pixelSize: 34
                    font.weight: Font.DemiBold
                    text: "Secure by default"
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    color: "#E6EAF2"
                    font.family: "Noto Sans"
                    font.pixelSize: 16
                    wrapMode: Text.WordWrap
                    text: "LUKS full-disk encryption is available in the partitioning step. UFW starts with a desktop profile, and ZRAM keeps memory pressure low."
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 120
                    height: 3
                    radius: 2
                    color: "#FF8F00"
                }
            }
        }
    }
}
