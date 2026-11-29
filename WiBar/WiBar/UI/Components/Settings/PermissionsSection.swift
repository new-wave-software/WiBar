import SwiftUI
import ApplicationServices

/// General pane section for the one permission WiBar needs: Accessibility
/// status, the recovery actions while it is missing, and the why/privacy
/// explanation.
struct PermissionsSection: View {
    let accessibilityGranted: Bool

    @CurrentLanguage private var lang

    var body: some View {
        Section {
            LabeledContent(lang[.accessibility]) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(accessibilityGranted ? Color.green : Color.orange)
                        .frame(width: 8, height: 8)
                    Text(accessibilityGranted ? lang[.granted] : lang[.notGranted])
                        .foregroundStyle(.secondary)
                }
            }
            if !accessibilityGranted {
                HStack {
                    Button(lang[.requestAccess]) {
                        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
                        AXIsProcessTrustedWithOptions(options)
                    }
                    Button(lang[.openSystemSettings]) {
                        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
                        AXIsProcessTrustedWithOptions(options)
                        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
                        NSWorkspace.shared.open(url)
                    }
                }
            }
        } header: {
            Text(lang[.permissions])
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                Text(lang[.permissionWhy])
                if !accessibilityGranted {
                    Text(lang[.permissionStep3])
                }
                PrivacyFootnote(font: .preferredFont(forTextStyle: .footnote))
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#if DEBUG
#Preview("Granted") {
    Form {
        PermissionsSection(accessibilityGranted: true)
    }
    .formStyle(.grouped)
    .frame(width: 488, height: 300)
}

#Preview("Not granted") {
    Form {
        PermissionsSection(accessibilityGranted: false)
    }
    .formStyle(.grouped)
    .frame(width: 488, height: 340)
}
#endif
