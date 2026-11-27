pragma Singleton
import Quickshell
import Quickshell.Services.Mpris
import QtQuick

Singleton {
    id: root

    // playerctld зеркалит другие плееры и дублирует их в списке.
    readonly property var list: Mpris.players.values.filter(p => p.dbusName !== "org.mpris.MediaPlayer2.playerctld") // qmllint disable missing-property
    readonly property var playingList: list.filter(p => p.isPlaying)

    // Первый плеер задаёт начальный выбор. Дальше меняем его только из попаута.
    property string selectedName: ""
    readonly property MprisPlayer active: list.find(p => p.dbusName === selectedName) ?? null

    function select(p) {
        if (p && list.includes(p))
            selectedName = p.dbusName
    }

    function selectInitialPlayer() {
        if (selectedName === "" && list.length > 0)
            select(list[0])
    }

    onListChanged: selectInitialPlayer()
    Component.onCompleted: {
        selectInitialPlayer()
        takeMeta(true)
    }

    readonly property bool playing: active?.isPlaying ?? false
    readonly property string title: !active && list.length > 0 ? "Плеер не выбран" : meta.title || "Ничего не играет"
    readonly property string artist: meta.artist
    readonly property string album: meta.album

    // Метаданные меняются разом — название, исполнитель, альбом и обложка
    // одновременно, чтобы смена трека была одним переходом. На смене
    // трека плеер сначала на миг отдаёт пустое название, а обложку часто
    // присылает отдельно и позже. Поэтому, пока плеер тот же:
    //  · пустое название — ждём до metaGrace, держим прежнее;
    //  · новое название без новой обложки — ждём обложку до artWait,
    //    потом берём что есть;
    //  · новая обложка — сразу всё.
    // Другой плеер — сразу всё
    readonly property int metaGrace: 1500
    readonly property int artWait: 700
    readonly property var raw: ({
        title: active?.trackTitle ?? "",
        artist: active?.trackArtist ?? "",
        album: active?.trackAlbum ?? "",
        length: Math.round(active?.length ?? 0),
        art: active?.trackArtUrl ?? ""
    })
    property var meta: ({ title: "", artist: "", album: "", length: 0 })
    property string artUrl: ""
    property MprisPlayer metaOf: null

    function commit() {
        metaWait.stop()
        const r = raw
        meta = { title: r.title, artist: r.artist, album: r.album, length: r.length }
        artUrl = r.art
    }

    function takeMeta(force) {
        const same = active === metaOf
        metaOf = active
        const r = raw
        if (force || !same) return commit()
        const newArt = r.art !== "" && r.art !== artUrl
        if (r.title === "") {
            // Пустое: держим прежнее, если было что держать
            if (meta.title === "" && !newArt) return commit()
            if (!metaWait.running) { metaWait.interval = metaGrace; metaWait.start() }
            return
        }
        const newTrack = r.title !== meta.title || r.artist !== meta.artist
        if (!newTrack) {
            // Тот же трек: обложка пришла позже, длина уточнилась…
            if (r.art === "" && artUrl !== "") {
                if (!metaWait.running) { metaWait.interval = metaGrace; metaWait.start() }
                meta = { title: r.title, artist: r.artist, album: r.album, length: r.length }
                return
            }
            return commit()
        }
        if (newArt || artUrl === "") return commit()
        // Новый трек, а обложка ещё старая или пустая — подождать её
        if (!metaWait.running || metaWait.interval !== artWait) {
            metaWait.interval = artWait
            metaWait.restart()
        }
    }
    onRawChanged: takeMeta(false)
    Timer { id: metaWait; onTriggered: root.commit() }

    // Тикаем позицию, пока что-то играет
    Timer {
        interval: 1000
        running: root.playing
        repeat: true
        onTriggered: root.active.positionChanged()
    }

    function fmt(sec) {
        if (isNaN(sec) || sec < 0) return "0:00"
        const m = Math.floor(sec / 60)
        const s = Math.floor(sec % 60)
        return `${m}:${s < 10 ? "0" : ""}${s}`
    }

    readonly property string timeText: active
        ? fmt(active.position) + "/" + fmt(active.length)
        : ""
}
