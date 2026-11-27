pragma ComponentBehavior: Bound
import QtQml
import QtQml.Models
import org.kde.kdeconnect as KdeConnect

Instantiator {
    id: backend

    // Список от kdeconnectd содержит начальные значения. Правки приходят
    // отдельными сигналами, поэтому модели живут и между открытиями панели.
    property var devices: []

    model: KdeConnect.DevicesModel {
        displayFilter: KdeConnect.DevicesModel.Paired
    }

    delegate: QtObject {
        id: phone
        required property string deviceId
        required property string name
        required property KdeConnect.DeviceDbusInterface device
        readonly property bool reachable: device?.isReachable ?? false
        readonly property var sinks: sinkLoader.object
        readonly property var player: reachable && mediaPlugin.available
            ? KdeConnect.MprisDbusInterfaceFactory.create(deviceId) : null

        readonly property KdeConnect.PluginChecker systemPlugin: KdeConnect.PluginChecker {
            device: phone.device
            pluginName: "remotesystemvolume"
        }

        readonly property KdeConnect.PluginChecker mediaPlugin: KdeConnect.PluginChecker {
            device: phone.device
            pluginName: "mprisremote"
        }

        readonly property Instantiator sinkLoader: Instantiator {
            active: phone.reachable && phone.systemPlugin.available
            model: 1
            delegate: KdeConnect.RemoteSinksModel { deviceId: phone.deviceId }
        }
    }

    onObjectAdded: (_, phone) => devices = [...devices, phone]
    onObjectRemoved: (_, phone) => devices = devices.filter(device => device !== phone)
}
