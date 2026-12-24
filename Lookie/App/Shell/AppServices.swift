//
//  AppServices.swift
//  Lookie
//
//  Created by Filbert Naldo Wijaya on 05/11/26.
//

import Foundation
import Network

// The parts that live as long as the app does; there is only one Supabase connection so logins never clash.
@MainActor
final class AppServices {
    static let shared = AppServices()

    let auth: AuthStage
    let localStore: LocalGalleryStore
    let drafts: CanvasDraftShelf
    let uploader: BackgroundImageUploader
    let sync: SyncEngine
    let templateStore: LocalTemplateStore
    let templates: TemplateLibrary
    let templateGenerator: any TemplateGenerator
    let camera = CameraStage(source: PoseTracker())
    let quests: any QuestSource = DailyQuestSource()
    let sound = SoundBoard()
    let settings = SettingsStore()
    let launch = LaunchLoader()
    let reminder: DailyReminder
    let homeRoom = HomeRoomLoader()
    let roomClock = RoomClock()
    lazy var galleryRoom = GalleryRoomLoader(clock: roomClock)

    private let monitor = NWPathMonitor()

    private init() {
        let client = SupabaseConfig.makeClient()
        let service = SupabaseAuthService(client: client)
        let store = LocalGalleryStore()
        localStore = store
        reminder = DailyReminder(paintings: { (try? await store.allPaintings()) ?? [] })
        let drafts = CanvasDraftShelf()
        self.drafts = drafts
        let imageUploader = BackgroundImageUploader(baseURL: SupabaseConfig.url, apiKey: SupabaseConfig.key) {
            try await service.uploadCredentials()
        }
        uploader = imageUploader
        let templateStore = LocalTemplateStore()
        self.templateStore = templateStore
        let library = TemplateLibrary(repository: templateStore)
        templates = library
        templateGenerator = SupabaseTemplateGenerator(client: client, baseURL: SupabaseConfig.url, apiKey: SupabaseConfig.key)
        let engine = SyncEngine(
            local: localStore,
            remote: SupabaseRemoteGallery(gallery: SupabaseGalleryRepository(client: client),
                                          stats: SupabaseStatsRepository(client: client)),
            uploader: imageUploader,
            templates: TemplateSync(local: templateStore, remote: SupabaseTemplateRepository(client: client),
                                    onChange: { await library.reload() }))
        sync = engine
        library.onSaved = { Task { await engine.run() } }
        auth = AuthStage(
            service: service, profiles: SupabaseProfileRepository(client: client), nickname: NicknameStore(),
            forgetBackupState: {
                await imageUploader.cancelAll()
                try? await store.resetSyncState()
                try? await templateStore.resetTemplateSyncState()
            },
            finishBackup: { await engine.finishBackup() },
            clearLocalData: {
                await engine.disable()
                await imageUploader.cancelAll()
                await drafts.discard().value
                try? await store.deleteAll()
                try? await templateStore.deleteAll()
                await library.reload()
            })
        imageUploader.setOnFinish { id, success in
            Task { await engine.imageUploadFinished(id, success: success) }
        }
        sound.follow(settings.values)
        settings.onChange = { [sound] in sound.follow($0) }
        monitor.pathUpdateHandler = { path in
            if path.status == .satisfied { Task { await engine.run() } }
        }
        monitor.start(queue: DispatchQueue(label: "lookie.network"))
        launch.add { [homeRoom] in _ = await homeRoom.ready() }
        launch.add { [galleryRoom] in _ = await galleryRoom.ready() }
        launch.add { await CalibrationModels.shared.preload() }
        launch.add { await RealityCastModels.shared.preload() }
        launch.add { await library.reload() }
        launch.add { await drafts.load() }
        Task { await bootstrap() }
    }

    func bootstrap() async {
        await templates.reload()
        await auth.start(agreement: ConsentStore().agreement)
        await startSyncIfReady()
    }

    func startSyncIfReady() async {
        guard auth.isReady else { return }
        await sync.enable()
        await sync.run()
    }
}
