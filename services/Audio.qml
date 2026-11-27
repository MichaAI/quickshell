pragma Singleton
import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property string sinkName: deviceName(sink)

    readonly property real micVolume: source?.audio?.volume ?? 0
    readonly property bool micMuted: source?.audio?.muted ?? false
    readonly property string sourceName: deviceName(source)

    readonly property var sinks: Pipewire.nodes.values // qmllint disable missing-property
        .filter(n => n.type === PwNodeType.AudioSink)
    readonly property var sources: Pipewire.nodes.values // qmllint disable missing-property
        .filter(n => n.type === PwNodeType.AudioSource)

    // Аудио-потоки приложений (для микшера).
    // Фильтруем ТОЛЬКО по n.type: это CONSTANT-свойство, заполняемое при создании
    // объекта в реестре. Опираться здесь на n.properties нельзя — они существуют
    // лишь пока нода привязана (bound), а привязкой управляет PwObjectTracker,
    // подписанный на этот же список. Получается петля биндинга: нода
    // привязывается -> появляется media.class -> выпадает из фильтра ->
    // отвязывается -> properties очищаются -> снова попадает в фильтр. Отвязка
    // при этом происходит прямо внутри обработки pipewire-события, после чего
    // quickshell дёргает pw_node_enum_params() на уже уничтоженном proxy и падает
    // с SIGSEGV. Ловилось на Stream/Input/Audio (микрофон в OBS и т.п.).
    readonly property var streams: Pipewire.nodes.values // qmllint disable missing-property
        .filter(n => n.type === PwNodeType.AudioOutStream)

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource]
    }

    readonly property string icon: {
        if (muted) return "󰝟"
        if (volume < 0.34) return "󰕿"
        if (volume < 0.67) return "󰖀"
        return "󰕾"
    }

    function setVolume(v) {
        setDeviceVolume(sink, v)
    }

    function change(delta) {
        setVolume(volume + delta)
    }

    function toggleMute() {
        toggleDeviceMute(sink)
    }

    function toggleMicMute() {
        toggleDeviceMute(source)
    }

    function setMicVolume(v) {
        setDeviceVolume(source, v)
    }

    function deviceName(node) {
        return node?.description || node?.nickname || node?.name || "—"
    }

    function setDefaultDevice(node) {
        if (node.type === PwNodeType.AudioSink)
            Pipewire.preferredDefaultAudioSink = node
        else if (node.type === PwNodeType.AudioSource)
            Pipewire.preferredDefaultAudioSource = node
    }

    function setDeviceVolume(node, v) {
        if (!node?.ready || !node.audio)
            return

        if (node.type === PwNodeType.AudioSink)
            node.audio.muted = false
        node.audio.volume = Math.max(0, Math.min(1, v))
    }

    function toggleDeviceMute(node) {
        if (node?.ready && node.audio)
            node.audio.muted = !node.audio.muted
    }

    function streamName(node) {
        return node.properties?.["application.name"]
            || node.properties?.["node.name"]
            || node.description
            || node.name
    }
}
