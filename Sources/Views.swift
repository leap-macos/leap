import SwiftUI

extension Color {
    static let blinkYellow = Color(red: 1.0, green: 0.78, blue: 0.04)
    static let blinkOrange = Color(red: 1.0, green: 0.58, blue: 0.0)
}

struct AppIconView: View {
    @Environment(\.colorScheme) private var colorScheme
    let size: CGFloat

    var body: some View {
        let name = colorScheme == .dark ? "AppIcon-dark" : "AppIcon-light"
        if let url = Bundle.main.url(forResource: name, withExtension: "png"),
           let image = NSImage(contentsOf: url) {
            Image(nsImage: image)
                .resizable()
                .frame(width: size, height: size)
        } else {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: size, height: size)
        }
    }
}

struct AccessibilityStatusRow: View {
    @ObservedObject var state: AppState

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: state.isTrusted ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .font(.title2)
                .foregroundStyle(state.isTrusted ? Color.green : Color.blinkOrange)
            VStack(alignment: .leading, spacing: 2) {
                Text("Accessibility")
                    .font(.headline)
                Text(state.isTrusted ? "Allowed" : "Needed to send the instant switch to the Dock")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if !state.isTrusted {
                Button("Allow…") { state.requestAccessibility() }
            }
        }
    }
}

struct GeneralSettingsView: View {
    @ObservedObject var state = AppState.shared
    @ObservedObject var updates = Updates.shared
    @AppStorage(Preferences.Key.enabled) private var enabled = true
    @AppStorage(Preferences.Key.showMenuBarIcon) private var showMenuBarIcon = true
    @AppStorage(Preferences.Key.showSpaceNumber) private var showSpaceNumber = true

    var body: some View {
        Form {
            Section {
                Toggle("Enable Blink", isOn: $enabled)
                Toggle("Open at login", isOn: Binding(
                    get: { state.openAtLogin },
                    set: { state.setOpenAtLogin($0) }
                ))
                if state.loginItemStatus == .requiresApproval {
                    HStack {
                        Text("Approve Blink in Login Items to finish.")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Open Login Items") { state.openLoginItemsSettings() }
                    }
                }
            }
            Section {
                Toggle("Show menu bar icon", isOn: $showMenuBarIcon)
                Toggle("Show current Space number", isOn: $showSpaceNumber)
                    .disabled(!showMenuBarIcon)
            } header: {
                Text("Menu Bar")
            } footer: {
                Text("When the icon is hidden, open Blink again to show this window.")
                    .foregroundStyle(.secondary)
            }
            Section("Updates") {
                Toggle("Check for updates automatically", isOn: Binding(
                    get: { updates.automaticallyChecks },
                    set: { updates.automaticallyChecks = $0 }
                ))
                HStack {
                    Text("Version \(blinkVersion)")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Check for Updates…") { updates.checkForUpdates() }
                        .disabled(!updates.canCheck)
                }
            }
            .disabled(!updates.isAvailable)
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .fixedSize()
    }
}

struct ShortcutsSettingsView: View {
    @ObservedObject var state = AppState.shared
    @AppStorage(Preferences.Key.shortcutEnabled) private var shortcutEnabled = true
    @AppStorage(Preferences.Key.shortcutModifiers) private var modifiers = ShortcutModifiers.control
    @AppStorage(Preferences.Key.swipeEnabled) private var swipeEnabled = true
    @AppStorage(Preferences.Key.switchSpeed) private var switchSpeed = 0.0

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $shortcutEnabled) {
                    Text("Keyboard shortcut")
                    Text("Moves one Space left or right.")
                }
                Picker("Shortcut", selection: $modifiers) {
                    ForEach(ShortcutModifiers.allCases) { option in
                        Text("\(option.symbols) ← / →").tag(option)
                    }
                }
                .disabled(!shortcutEnabled)
                if shortcutEnabled && state.shortcutUnavailable {
                    Label("\(modifiers.symbols) ← / → is already used by another app. Choose a different shortcut.",
                          systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(Color.blinkOrange)
                }
            } header: {
                Text("Keyboard")
            } footer: {
                Text(modifiers.replacesSystemShortcut
                     ? "While Blink runs, it replaces the animated macOS ⌃ ← / → shortcut and restores it when you pause or quit."
                     : "The macOS ⌃ ← / → shortcut keeps its default animated behavior.")
                    .foregroundStyle(.secondary)
            }
            Section {
                Toggle(isOn: $swipeEnabled) {
                    Text("Three-finger swipe")
                    Text("Horizontal swipes use Blink. Mission Control and App Exposé are untouched.")
                }
            } header: {
                Text("Trackpad")
            }
            Section {
                Slider(value: $switchSpeed, in: 0...1) {
                    Text("Speed")
                } minimumValueLabel: {
                    Text("Instant")
                } maximumValueLabel: {
                    Text("Slower")
                }
            } header: {
                Text("Switch Speed")
            } footer: {
                Text("Experimental. Slower settings let macOS draw part of the slide; very low values may not switch at all.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .fixedSize()
    }
}

struct PermissionsSettingsView: View {
    @ObservedObject var state = AppState.shared

    var body: some View {
        Form {
            Section {
                AccessibilityStatusRow(state: state)
            } footer: {
                VStack(alignment: .leading, spacing: 8) {
                    Text("After you allow Blink, it restarts on its own to apply the permission.")
                        .foregroundStyle(.secondary)
                    Button("Open Privacy & Security…") { state.openAccessibilitySettings() }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 480)
        .fixedSize()
    }
}

struct AboutView: View {

    var body: some View {
        VStack(spacing: 10) {
            AppIconView(size: 96)
            Text("Blink")
                .font(.title.bold())
            Text("Version \(blinkVersion)")
                .foregroundStyle(.secondary)
            Text("Instant Space switching for macOS.")
            Button("Quit Blink") { NSApp.terminate(nil) }
                .padding(.top, 8)
        }
        .padding(24)
        .frame(width: 480)
    }
}

struct OnboardingView: View {
    @ObservedObject var state = AppState.shared

    var body: some View {
        VStack(spacing: 16) {
            AppIconView(size: 96)
            Text("Welcome to Blink")
                .font(.largeTitle.bold())
            Text("Switch Spaces instantly with Control ← / → and a three-finger swipe.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 12) {
                AccessibilityStatusRow(state: state)
                Divider()
                Label("Click Allow, then turn on Blink in Privacy & Security › Accessibility.", systemImage: "1.circle.fill")
                Label("Blink restarts on its own and starts working.", systemImage: "2.circle.fill")
                Label("Until then, your Control ← / → shortcuts work as usual.", systemImage: "info.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .padding(16)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 12))

            HStack {
                Button("Open Privacy & Security…") { state.openAccessibilitySettings() }
                Spacer()
                Button("Allow Accessibility…") { state.requestAccessibility() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(28)
        .frame(width: 480)
        .tint(.blinkOrange)
    }
}
