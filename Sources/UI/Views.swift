import SwiftUI

extension Color {
    static let leapBlue = Color(red: 0.12, green: 0.44, blue: 0.92)
}

struct AppIconView: View {
    let size: CGFloat

    var body: some View {
        Image(nsImage: NSApp.applicationIconImage)
            .resizable()
            .frame(width: size, height: size)
    }
}

struct AccessibilityStatusRow: View {
    @ObservedObject var state: AppState

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: state.isTrusted ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .font(.title2)
                .foregroundStyle(state.isTrusted ? Color.green : Color.orange)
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
                Toggle("Enable Leap", isOn: $enabled)
                Toggle("Open at login", isOn: Binding(
                    get: { state.openAtLogin },
                    set: { state.setOpenAtLogin($0) }
                ))
                if state.loginItemStatus == .requiresApproval {
                    HStack {
                        Text("Approve Leap in Login Items to finish.")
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
                Text("When the icon is hidden, open Leap again to show this window.")
                    .foregroundStyle(.secondary)
            }
            Section("Updates") {
                Toggle("Check for updates automatically", isOn: Binding(
                    get: { updates.automaticallyChecks },
                    set: { updates.automaticallyChecks = $0 }
                ))
                Toggle(isOn: Binding(
                    get: { updates.automaticallyInstalls },
                    set: { updates.automaticallyInstalls = $0 }
                )) {
                    Text("Download and install updates automatically")
                    Text("Leap restarts by itself in about a second.")
                }
                .disabled(!updates.automaticallyChecks)
                HStack {
                    Text("Version \(leapVersion)")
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

struct SwitchingSettingsView: View {
    @ObservedObject var state = AppState.shared
    @AppStorage(Preferences.Key.appsEnabled) private var appsEnabled = true
    @AppStorage(Preferences.Key.shortcutEnabled) private var arrowsEnabled = true
    @AppStorage(Preferences.Key.desktopNumbersEnabled) private var numbersEnabled = false
    @AppStorage(Preferences.Key.shortcutModifiers) private var modifiers = ShortcutModifiers.controlOption
    @AppStorage(Preferences.Key.swipeEnabled) private var swipeEnabled = true

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $arrowsEnabled) {
                    Text("Arrow keys")
                    Text("\(modifiers.symbols) ← / → moves one Space left or right.")
                }
                Toggle(isOn: $numbersEnabled) {
                    Text("Number keys")
                    Text("\(modifiers.symbols) 1 … 9 goes straight to that Space.")
                }
                Picker("Modifier keys", selection: $modifiers) {
                    ForEach(ShortcutModifiers.allCases) { option in
                        Text(option.symbols).tag(option)
                    }
                }
                .disabled(!arrowsEnabled && !numbersEnabled)
                Toggle(isOn: $swipeEnabled) {
                    Text("Three-finger swipe")
                    Text("Horizontal swipes use Leap. Mission Control and App Exposé are untouched.")
                }
                if state.shortcutUnavailable {
                    Label("Some \(modifiers.symbols) shortcuts are already used by another app. Choose different modifier keys.",
                          systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(Color.orange)
                }
            } header: {
                Text("Spaces")
            } footer: {
                Text("Leap never changes macOS settings. The macOS ⌃ shortcuts keep working as usual.")
                    .foregroundStyle(.secondary)
            }
            Section {
                Toggle(isOn: Binding(
                    get: { appsEnabled && !state.systemSwitchesOnActivation },
                    set: { appsEnabled = $0 }
                )) {
                    Text("Jump to an app's Space instantly")
                    Text("When you switch to an app on another Space with ⌘ Tab, the Dock or any app switcher.")
                }
                .disabled(state.systemSwitchesOnActivation)
                if state.systemSwitchesOnActivation {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Available when \"When switching to an application, switch to a Space with open windows\" is off in System Settings › Desktop & Dock.",
                              systemImage: "info.circle.fill")
                            .foregroundStyle(.secondary)
                        Button("Open Desktop & Dock…") { state.openDesktopSettings() }
                    }
                }
            } header: {
                Text("Apps")
            } footer: {
                Text("With that macOS setting off, switching to an app only changes Space while Leap runs.")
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
            Text("Leap")
                .font(.title.bold())
            Text("Version \(leapVersion)")
                .foregroundStyle(.secondary)
            Text("Instant switching for macOS.")
            Button("Quit Leap") { NSApp.terminate(nil) }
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
            Text("Welcome to Leap")
                .font(.largeTitle.bold())
            Text("Switch Spaces instantly with Control-Option ← / → and a three-finger swipe.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 12) {
                AccessibilityStatusRow(state: state)
                Divider()
                Label("Click Allow, then turn on Leap in Privacy & Security › Accessibility.", systemImage: "1.circle.fill")
                Label("Leap starts working right away.", systemImage: "2.circle.fill")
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
        .tint(.leapBlue)
    }
}
