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
        SystemShortcuts.setSpaceArrowsEnabled(true)
        print("macOS Control-arrow Space shortcuts restored for this session.")
    case "version", "--version":
        print("Blink \(blinkVersion)")
    default:
        FileHandle.standardError.write(Data("usage: Blink [left | right | list | restore-shortcuts | version]\n".utf8))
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
