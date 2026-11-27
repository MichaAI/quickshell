pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell.Services.Pipewire
import "../../config"
import "../../services"
import "../../components"

Item {
    id: root

    property bool devicesExpanded: false

    implicitWidth: 340
    implicitHeight: Math.min(col.implicitHeight + 28, Settings.popoutMaxHeight)

    PwObjectTracker {
        objects: root.devicesExpanded ? [...Audio.sinks, ...Audio.sources, ...Audio.streams] : Audio.streams
    }

    component LocalRow: VolumeRow {
        id: localRow
        property PwNode node: null
        property bool input: false
        property bool stream: false

        wheelEnabled: !flick.interactive
        available: !!node?.ready && !!node.audio
        label: stream && node ? Audio.streamName(node) : Audio.deviceName(node)
        muted: node?.audio?.muted ?? false
        value: node?.audio?.volume ?? 0
        icon: input ? (muted ? "󰍭" : "󰍬")
            : node === Audio.sink ? Audio.icon : (muted ? "󰝟" : "󰕾")
        iconColor: muted ? Theme.red : input ? Theme.sky : stream ? Theme.lavender : Theme.teal
        onMoved: v => Audio.setDeviceVolume(localRow.node, v)
        onMutePressed: Audio.toggleDeviceMute(localRow.node)
        onDefaultPressed: Audio.setDefaultDevice(localRow.node)
    }

    component VolumeGroup: Column {
        id: group
        property alias title: heading.text
        property var nodes: []
        property PwNode defaultNode: null
        property bool devices: true
        property bool inputs: false

        width: parent.width
        spacing: 6

        Text {
            id: heading
            font.family: Theme.font
            font.pixelSize: 12
            color: Theme.overlay1
        }

        Rectangle {
            width: parent.width
            implicitHeight: rows.implicitHeight + 20
            radius: 12
            color: Theme.cardBg

            Column {
                id: rows
                anchors.fill: parent
                anchors.margins: 10
                spacing: 4

                Text {
                    visible: group.nodes.length === 0
                    text: "Нет доступных устройств"
                    font.family: Theme.font
                    font.pixelSize: 11
                    color: Theme.overlay1
                }

                Repeater {
                    model: group.defaultNode && group.nodes.includes(group.defaultNode)
                        ? [group.defaultNode, ...group.nodes.filter(n => n !== group.defaultNode)]
                        : group.nodes

                    LocalRow {
                        required property PwNode modelData
                        node: modelData
                        input: group.inputs
                        stream: !group.devices
                        device: group.devices
                        isDefault: modelData === group.defaultNode
                    }
                }
            }
        }
    }

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.topMargin: 14
        anchors.bottomMargin: 14
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

        Column {
            id: col
            x: 16
            width: flick.width - 32
            spacing: 8

            Item {
                width: parent.width
                height: Math.max(title.implicitHeight, deviceToggle.implicitHeight)

                GradientText {
                    id: title
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Звук"
                    pixelSize: 17
                    display: true
                }

                AbstractButton {
                    id: deviceToggle
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.devicesExpanded ? "Устройства  ▴" : "Устройства  ▾"
                    padding: 6
                    leftPadding: 10
                    rightPadding: 10
                    onClicked: root.devicesExpanded = !root.devicesExpanded

                    contentItem: Text {
                        text: deviceToggle.text
                        font.family: Theme.font
                        font.pixelSize: 11
                        color: root.devicesExpanded ? Theme.teal : Theme.text
                    }

                    background: Rectangle {
                        radius: 8
                        color: deviceToggle.hovered || deviceToggle.activeFocus ? Theme.surface1 : Theme.surface0
                    }
                }
            }

            Rectangle {
                width: parent.width
                implicitHeight: current.implicitHeight + 12
                visible: !root.devicesExpanded
                radius: 12
                color: Theme.cardBg

                Column {
                    id: current
                    anchors.fill: parent
                    anchors.margins: 6
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    LocalRow { node: Audio.sink; label: Audio.sink ? Audio.sinkName : "Нет выхода" }
                    LocalRow { node: Audio.source; input: true; label: Audio.source ? Audio.sourceName : "Нет входа" }
                }
            }

            KdeConnectVolume {
                width: parent.width
                visible: KdeConnectAudio.available
                wheelEnabled: !flick.interactive
            }

            VolumeGroup {
                title: "Выходы"
                defaultNode: Audio.sink
                nodes: root.devicesExpanded ? Audio.sinks : []
                visible: root.devicesExpanded
            }

            VolumeGroup {
                title: "Входы"
                inputs: true
                defaultNode: Audio.source
                nodes: root.devicesExpanded ? Audio.sources : []
                visible: root.devicesExpanded
            }

            VolumeGroup {
                title: "Приложения"
                devices: false
                nodes: Audio.streams
                visible: nodes.length > 0
            }
        }
    }
}
