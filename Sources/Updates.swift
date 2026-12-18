import Foundation
import Sparkle

final class Updates: ObservableObject {
    static let shared = Updates()

    @Published private(set) var canCheck = false

    private let controller = SPUStandardUpdaterController(
        startingUpdater: false, updaterDelegate: nil, userDriverDelegate: nil)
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
}
