pragma ComponentBehavior: Bound
import QtQuick
import "../../config"
import "../../services"

Column {
    id: root
    property bool wheelEnabled: true
    spacing: 6

    component Caption: Text {
        width: parent?.width ?? 0
        font.family: Theme.font
        font.pixelSize: 11
        color: Theme.overlay1
        wrapMode: Text.WordWrap
    }

    Caption {
        visible: KdeConnectAudio.devices.length === 0
        text: "Нет сопряжённых устройств KDE Connect"
    }

    Repeater {
        model: KdeConnectAudio.devices

        Column {
            id: phone
            required property var modelData
            readonly property var player: modelData.player
            readonly property bool hasPlayer: (player?.playerList.length ?? 0) > 0
            width: root.width

            Rectangle {
                width: phone.width
                implicitHeight: rows.implicitHeight + 16
                radius: 12
                color: Theme.cardBg

                Column {
                    id: rows
                    anchors.fill: parent
                    anchors.margins: 8
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10

                    Caption {
                        text: "󰄜  " + phone.modelData.name + " · KDE Connect"
                        color: Theme.blue
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                    }

                    Repeater {
                        id: sinks
                        model: phone.modelData.sinks

                        VolumeRow {
                            required property var model
                            available: model.maxVolume > 0
                            wheelEnabled: root.wheelEnabled
                            icon: muted ? "󰝟" : "󰏲"
                            iconColor: muted ? Theme.red : Theme.blue
                            label: model.description || model.name
                            muted: model.muted
                            value: available ? model.volume / model.maxVolume : 0
                            onMoved: v => model.volume = Math.round(v * model.maxVolume)
                            onMutePressed: model.muted = !model.muted
                        }
                    }

                    VolumeRow {
                        visible: sinks.count === 0 && phone.hasPlayer
                        available: visible
                        canMute: false
                        wheelEnabled: root.wheelEnabled
                        icon: "󰎆"
                        iconColor: Theme.blue
                        label: phone.player?.playerList.length === 1
                            ? "Плеер · " + phone.player.playerList[0] : "Активный медиаплеер"
                        value: (phone.player?.volume ?? 0) / 100
                        onMoved: v => { if (phone.player) phone.player.volume = Math.round(v * 100) }
                    }

                    Caption {
                        visible: sinks.count === 0 && !phone.hasPlayer
                        text: !phone.modelData.reachable ? "Телефон не в сети"
                            : phone.player ? "Запустите на телефоне плеер, чтобы управлять его громкостью"
                            : "Удалённая громкость недоступна"
                    }
                }
            }
        }
    }
}
