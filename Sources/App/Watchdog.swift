import Cocoa

enum Watchdog {
    static func start() {
        guard let executable = Bundle.main.executableURL else { return }
        let process = Process()
        process.executableURL = executable
        process.arguments = ["watchdog", String(getpid())]
        do {
            try process.run()
        } catch {
            log("could not start the watchdog: \(error.localizedDescription)")
        }
    }

    static func wait(for pid: pid_t) {
        let source = DispatchSource.makeProcessSource(identifier: pid, eventMask: .exit, queue: .main)
        source.setEventHandler { restoreUnlessRunning() }
        source.resume()
        if kill(pid, 0) != 0 { restoreUnlessRunning() }
        dispatchMain()
    }

    private static func restoreUnlessRunning() {
        let others = Bundle.main.bundleIdentifier.map { NSRunningApplication.runningApplications(withBundleIdentifier: $0) } ?? []
        if others.isEmpty {
            SystemShortcuts.restoreFromPreferences()
            AppFollowRule.restore()
        }
        exit(0)
    }
}
