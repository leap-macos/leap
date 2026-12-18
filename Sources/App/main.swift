import Cocoa

func runCommand(_ command: String) -> Int32 {
    switch command {
    case "left", "right":
        SpaceNavigator.move(right: command == "right")
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
    case "list":
        guard let layout = SystemSpaces.currentLayout() else { return 1 }
        print(layout.position)
    case "restore-shortcuts":
        SystemShortcuts.restoreFromPreferences()
        AppFollowRule.restore()
        print("macOS Control-arrow Space shortcuts and app Space switching restored for this session.")
    case "watchdog":
        guard let pid = CommandLine.arguments.dropFirst(2).first.flatMap({ pid_t($0) }) else { return 1 }
        Watchdog.wait(for: pid)
    case "version", "--version":
        print("Leap \(leapVersion)")
    default:
        FileHandle.standardError.write(Data("usage: Leap [left | right | list | restore-shortcuts | version]\n".utf8))
        return 1
    }
    return 0
}

if let command = CommandLine.arguments.dropFirst().first, !command.hasPrefix("-") || command == "--version" {
    exit(runCommand(command))
}

Preferences.registerDefaults()

MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let delegate = AppDelegate()
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
}
