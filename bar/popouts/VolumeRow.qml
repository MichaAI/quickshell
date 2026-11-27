import QtQuick
import QtQuick.Controls
import "../../config"
import "../../components"

Item {
    id: volRow
    property alias icon: ico.text
    property alias iconColor: ico.color
    property string label: ""
    property real value: 0
    property bool muted: false
    property bool canMute: true
    property bool available: false
    property bool wheelEnabled: true
    property bool device: false
    property bool isDefault: false
    signal moved(real value)
    signal mutePressed()
    signal defaultPressed()

    width: parent?.width ?? 0
    height: Math.max(44, body.implicitHeight)

    Text {
        id: ico
        width: 24
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        font.family: Theme.font
        font.pixelSize: 17
        horizontalAlignment: Text.AlignHCenter

        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            enabled: volRow.available && volRow.canMute
            cursorShape: Qt.PointingHandCursor
            onClicked: volRow.mutePressed()
        }
    }

    Column {
        id: body
        anchors.left: ico.right
        anchors.leftMargin: 10
        anchors.right: perc.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Row {
            width: parent.width
            spacing: 6

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - (selectDefault.visible ? selectDefault.width + parent.spacing : 0)
                text: volRow.label
                elide: Text.ElideMiddle
                font.family: Theme.font
                font.pixelSize: 11
                color: volRow.isDefault ? Theme.text : Theme.overlay1
                ToolTip.visible: truncated && labelHover.hovered
                ToolTip.text: text
                ToolTip.delay: 500

                HoverHandler { id: labelHover }
            }

            AbstractButton {
                id: selectDefault
                visible: volRow.device
                enabled: volRow.available && !volRow.isDefault
                text: volRow.isDefault ? "По умолчанию" : "Выбрать"
                Accessible.name: volRow.isDefault ? text : "Выбрать по умолчанию: " + volRow.label
                leftPadding: 5
                rightPadding: 5
                topPadding: 2
                bottomPadding: 2
                onClicked: volRow.defaultPressed()

                contentItem: Text {
                    text: selectDefault.text
                    font.family: Theme.font
                    font.pixelSize: 10
                    color: volRow.isDefault ? Theme.teal : Theme.overlay1
                }

                background: Rectangle {
                    radius: 5
                    color: selectDefault.hovered || selectDefault.activeFocus ? Theme.surface1 : Theme.surface0
                }
            }
        }
        StyledSlider {
            width: parent.width
            enabled: volRow.available
            wheelEnabled: volRow.wheelEnabled
            value: volRow.value
            onMoved: v => volRow.moved(v)
        }
    }

    Text {
        id: perc
        width: 34
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: Math.round(parent.value * 100) + "%"
        horizontalAlignment: Text.AlignRight
        font.family: Theme.font
        font.pixelSize: 12
        color: parent.muted ? Theme.overlay0 : Theme.text
    }
}
