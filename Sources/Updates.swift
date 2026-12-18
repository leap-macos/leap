import Foundation
import Sparkle

final class Updates: NSObject, ObservableObject, SPUUpdaterDelegate {
    static let shared = Updates()

    @Published private(set) var canCheck = false

    private var controller: SPUStandardUpdaterController!
    private var observation: NSKeyValueObservation?

    private var updater: SPUUpdater { controller.updater }

    var isAvailable: Bool { Bundle.main.object(forInfoDictionaryKey: "SUFeedURL") != nil }

    var automaticallyChecks: Bool {
        get { updater.automaticallyChecksForUpdates }
        set {
            objectWillChange.send()
            updater.automaticallyChecksForUpdates = newValue
        }
    }

    var automaticallyInstalls: Bool {
        get { updater.automaticallyDownloadsUpdates }
        set {
            objectWillChange.send()
            updater.automaticallyDownloadsUpdates = newValue
        }
    }

    private override init() {
        super.init()
        controller = SPUStandardUpdaterController(
            startingUpdater: false, updaterDelegate: self, userDriverDelegate: nil)
    }

    func start() {
        guard isAvailable else { return }
        controller.startUpdater()
        observation = updater.observe(\.canCheckForUpdates, options: [.initial, .new]) { [weak self] updater, _ in
            DispatchQueue.main.async { self?.canCheck = updater.canCheckForUpdates }
        }
    }

    func checkForUpdates() {
        guard canCheck else { return }
        controller.checkForUpdates(nil)
    }

    @objc(updater:willInstallUpdateOnQuit:immediateInstallationBlock:)
    func updater(_ updater: SPUUpdater, willInstallUpdateOnQuit item: SUAppcastItem,
                 immediateInstallationBlock immediateInstallHandler: @escaping () -> Void) -> Bool {
        log("installing Blink \(item.displayVersionString)")
        immediateInstallHandler()
        return true
    }
}
