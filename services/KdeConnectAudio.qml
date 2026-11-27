pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property var devices: backend?.devices ?? []
    readonly property bool available: backend !== null
    property var backend: null

    Component.onCompleted: {
        // Модуль KDE Connect устанавливается вместе с сервисом.
        const component = Qt.createComponent("KdeConnectAudioBackend.qml")
        if (component.status === Component.Ready)
            backend = component.createObject(root)
    }
}
