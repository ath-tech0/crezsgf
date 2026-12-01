import SwiftUI

enum FFMode: String {
    case normal = "FF Normal"
    case max = "FF Max"

    var subtitle: String {
        switch self {
        case .normal: return "Balanced profile for everyday play"
        case .max: return "Maximum performance profile"
        }
    }

    var icon: String {
        switch self {
        case .normal: return "bolt.horizontal.circle"
        case .max: return "bolt.horizontal.circle.fill"
        }
    }
}

struct FFModeView: View {
    let mode: FFMode
    @AppStorage private var isEnabled: Bool

    init(mode: FFMode) {
        self.mode = mode
        _isEnabled = AppStorage(wrappedValue: false, "ff.mode.\(mode.rawValue.lowercased().replacingOccurrences(of: " ", with: "-"))")
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Image(systemName: mode.icon)
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundStyle(AppTheme.accent)
                        Text(mode.rawValue)
                            .font(.title2.weight(.bold))
                        Text(mode.subtitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 8)
                }

                Section {
                    Toggle(isOn: $isEnabled) {
                        Label("Enable \(mode.rawValue)", systemImage: isEnabled ? "checkmark.circle.fill" : "circle")
                    }
                    .tint(AppTheme.accent)

                    Text(isEnabled
                         ? "\(mode.rawValue) is selected for the next launch."
                         : "Turn this on to select the \(mode.rawValue) profile.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("Profile")
                }
            }
            .navigationTitle(mode.rawValue)
        }
    }
}

struct AccountView: View {
    @Environment(\.appLanguage) private var language
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var licenseManager: LicenseManager

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: Date(), by: 60)) { timeline in
                List {
                    Section {
                        Label("ATH EXTERNAL", systemImage: "person.crop.circle.fill")
                            .font(.headline)
                        LabeledContent("Status", value: licenseManager.licenseStatus)
                        if let expiry = licenseManager.expirationDate {
                            LabeledContent("Valid until", value: expiry.formatted(date: .abbreviated, time: .shortened))
                            LabeledContent("Time remaining", value: remainingValidity(until: expiry, now: timeline.date))
                        }
                    } header: {
                        Text("Account")
                    }

                    Section {
                        if let key = licenseManager.activeLicenseKey {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("License key")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Text(key)
                                    .font(.system(.body, design: .monospaced))
                                    .textSelection(.enabled)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(.vertical, 2)
                        }
                        LabeledContent(
                            "Injection",
                            value: licenseManager.injectionAllowed ? "Allowed" : "Disabled"
                        )
                    } header: {
                        Text("License")
                    }

                    Section {
                        HStack {
                            Text(language.text("settings.current_version"))
                            Spacer()
                            Text(language.text(appState.isSupported ? "settings.supported" : "settings.unsupported"))
                                .foregroundStyle(appState.isSupported ? Color.green : Color.red)
                        }
                        LabeledContent("Device", value: AppInfo.displayMachineName)
                        LabeledContent("iOS", value: "\(AppInfo.osVersion) (\(AppInfo.osBuild))")
                        LabeledContent("Backend", value: SandboxAccess.backend.displayName)
                        LabeledContent("iOS 17", value: ExploitSupportPolicy.verifiedIOS17Range)
                        LabeledContent("iOS 18", value: ExploitSupportPolicy.verifiedIOS18Range)
                        LabeledContent(
                            "iOS 26",
                            value: "\(ExploitSupportPolicy.verifiedIOS26BadQueryRange) · \(ExploitSupportPolicy.verifiedIOS26WorseQueryRange)"
                        )
                        LabeledContent("iOS 27", value: ExploitSupportPolicy.verifiedIOS27Range)
                        LabeledContent(
                            "iOS 27.3",
                            value: "\(ExploitSupportPolicy.verifiedIOS27BuildGatedRange) · \(ExploitSupportPolicy.verifiedIOS27Builds.joined(separator: ", "))"
                        )
                        if let reason = appState.unsupportedMessage {
                            Text(reason)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    } header: {
                        Text(language.text("settings.verified_versions"))
                    } footer: {
                        Text(language.text("settings.supported_versions_footer"))
                    }

                    Section {
                        Button("Remove activation", role: .destructive) {
                            licenseManager.deactivate()
                        }
                    }
                }
                .navigationTitle("Account")
            }
        }
    }

    private func remainingValidity(until expiry: Date, now: Date) -> String {
        let seconds = expiry.timeIntervalSince(now)
        guard seconds > 0 else { return "Expired" }

        let totalMinutes = Int(seconds / 60)
        let days = totalMinutes / (24 * 60)
        let hours = (totalMinutes % (24 * 60)) / 60
        let minutes = totalMinutes % 60

        if days > 0 {
            return "\(days) day\(days == 1 ? "" : "s") \(hours) hour\(hours == 1 ? "" : "s") remaining"
        }
        if hours > 0 {
            return "\(hours) hour\(hours == 1 ? "" : "s") \(minutes) minute\(minutes == 1 ? "" : "s") remaining"
        }
        return "\(max(minutes, 1)) minute\(minutes == 1 ? "" : "s") remaining"
    }
}
