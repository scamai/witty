import SwiftUI

struct AboutView: View {
    @Environment(\.openURL) var openURL

    // Witty: the repository and release notes are Witty's; the docs stay
    // Ghostty's, which document everything but the altscreen: prefix.
    private let githubURL = URL(string: "https://github.com/scamai/witty")
    private let docsURL = URL(string: "https://ghostty.org/docs")
    private let tmuxSetupURL = URL(string: "https://github.com/scamai/witty#quick-start")

    /// Read the commit from the bundle.
    private var build: String? { Bundle.main.infoDictionary?["CFBundleVersion"] as? String }
    private var commit: String? { Bundle.main.infoDictionary?["GhosttyCommit"] as? String }
    private var version: String? { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String }

    private enum VersionConfig {
        case stable(version: String)
        case tip(commit: String?)
        case other(String)
        case none

        init(version: String?) {
            guard let version else { self = .none; return }
            if version.range(of: #"^\d+\.\d+\.\d+$"#, options: .regularExpression) != nil {
                self = .stable(version: version)
                return
            }
            if version.range(of: #"^[0-9a-f]{7,40}$"#, options: .regularExpression) != nil {
                self = .tip(commit: version)
                return
            }
            self = .other(version)
        }

        var url: URL? {
            switch self {
            case .stable(let version):
                return URL(string: "https://github.com/scamai/witty/releases/tag/witty-v\(version)")
            default:
                return nil
            }
        }
    }

    private var versionConfig: VersionConfig { VersionConfig(version: version) }

    private var copyright: String? { Bundle.main.infoDictionary?["NSHumanReadableCopyright"] as? String }

    // This creates a background style similar to the Apple "About My Mac" Window
    private struct VisualEffectBackground: NSViewRepresentable {
        let material: NSVisualEffectView.Material
        let blendingMode: NSVisualEffectView.BlendingMode
        let isEmphasized: Bool

        init(material: NSVisualEffectView.Material,
             blendingMode: NSVisualEffectView.BlendingMode = .behindWindow,
             isEmphasized: Bool = false) {
            self.material = material
            self.blendingMode = blendingMode
            self.isEmphasized = isEmphasized
        }

        func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
            nsView.material = material
            nsView.blendingMode = blendingMode
            nsView.isEmphasized = isEmphasized
        }

        func makeNSView(context: Context) -> NSVisualEffectView {
            let visualEffect = NSVisualEffectView()
            visualEffect.autoresizingMask = [.width, .height]
            return visualEffect
        }
    }

    // Witty: put the fork's default pane shortcut and setup guide in About.
    var body: some View {
        VStack(spacing: 18) {
            VStack(spacing: 5) {
                CyclingIconView()

                Text("Witty")
                    .font(.title.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("A macOS terminal based on Ghostty.")
                    .font(.callout)
                    .multilineTextAlignment(.center)
            }
            .textSelection(.enabled)

            paneShortcut

            VStack(spacing: 10) {
                VStack(spacing: 2) {
                    switch versionConfig {
                    case .stable(let version):
                        PropertyRow(label: "Version", text: version, url: versionConfig.url)
                    case .tip:
                        PropertyRow(label: "Version", text: "Tip Release")
                    case .other(let v):
                        PropertyRow(label: "Version", text: v)
                    case .none:
                        EmptyView()
                    }
                    if let build {
                        PropertyRow(label: "Build", text: build)
                    }
                    if let commit, commit != "",
                       let url = githubURL?.appendingPathComponent("/commits/\(commit)") {
                        PropertyRow(label: "Commit", text: commit, url: url)
                    }
                }

                HStack(spacing: 8) {
                    if let url = docsURL {
                        Button("Ghostty Docs") {
                            openURL(url)
                        }
                    }
                    if let url = githubURL {
                        Button("GitHub") {
                            openURL(url)
                        }
                    }
                }

                if let copy = self.copyright {
                    Text(copy)
                        .font(.caption)
                        .textSelection(.enabled)
                        .multilineTextAlignment(.center)
                }
            }
        }
        .padding(.top, 8)
        .padding(24)
        .frame(minWidth: 368, idealWidth: 392)
        .background(VisualEffectBackground(material: .underWindowBackground).ignoresSafeArea())
    }

    private var paneShortcut: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Label("Balance panes", systemImage: "rectangle.split.2x1")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)

                Spacer(minLength: 8)

                HStack(spacing: 6) {
                    Text("Default")
                        .font(.caption)

                    Text("⌘⌃=")
                        .font(.system(.callout, design: .monospaced).weight(.semibold))
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(.background, in: RoundedRectangle(cornerRadius: 6))
                        .overlay {
                            RoundedRectangle(cornerRadius: 6).strokeBorder(.quaternary)
                        }
                }
                .accessibilityRepresentation {
                    Text("Default shortcut: Command, Control, Equals")
                }
            }

            VStack(spacing: 6) {
                shortcutBehavior("At the shell", action: "Balance Witty splits")
                shortcutBehavior("Inside configured tmux", action: "Balance tmux panes")
            }

            if let tmuxSetupURL {
                Divider()
                Link("Set Up tmux", destination: tmuxSetupURL)
                    .buttonStyle(.borderedProminent)
                    .accessibilityHint("Opens the Witty tmux setup guide in your browser")
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .font(.callout)
        .padding(14)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
        .overlay {
            RoundedRectangle(cornerRadius: 12).strokeBorder(.quaternary)
        }
    }

    private func shortcutBehavior(_ context: LocalizedStringKey, action: LocalizedStringKey) -> some View {
        HStack(spacing: 8) {
            Text(context)

            Spacer(minLength: 8)

            Text(action)
                .fontWeight(.medium)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }

    private struct PropertyRow: View {
        private let label: String
        private let text: String
        private let url: URL?

        init(label: String, text: String, url: URL? = nil) {
            self.label = label
            self.text = text
            self.url = url
        }

        @ViewBuilder private var textView: some View {
            Text(text)
                .frame(width: 125, alignment: .leading)
                .padding(.leading, 2)
                .tint(.secondary)
                .opacity(0.8)
                .monospaced()
        }

        var body: some View {
            HStack(spacing: 4) {
                Text(label)
                    .frame(width: 126, alignment: .trailing)
                    .padding(.trailing, 2)
                if let url {
                    Link(destination: url) {
                        textView
                    }
                } else {
                    textView
                }
            }
            .font(.callout)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity)
        }
    }
}

struct AboutView_Previews: PreviewProvider {
    static var previews: some View {
        AboutView()
    }
}
