import AppKit
import Combine
@preconcurrency import Sparkle
import SwiftUI

enum LumaViewProjectLinks {
    static let developer = URL(string: "https://daniwan.web.app/")!
    static let repository = URL(string: "https://github.com/n3o2k7i8ch5/glimview")!
    static let issues = URL(string: "https://github.com/n3o2k7i8ch5/glimview/issues/new/choose")!

    /// The site is in English. It redirects the language addresses to the main page.
    static func website(for language: AppLanguage) -> URL {
        let root = "https://glimview.web.app/"
        let language = language.resolvedLanguage
        if language == .english { return URL(string: root)! }
        let route = language == .chinese ? "zh" : language.localizationCode ?? "en"
        return URL(string: root + route + "/")!
    }
}

/// Updates the app with Sparkle. A version found in the background is announced
/// in the viewer windows, the Help menu and Settings instead of a window popping up.
@MainActor
final class UpdateChecker: NSObject, ObservableObject, SPUStandardUserDriverDelegate {
    @Published private(set) var availableVersion: String?
    @Published private var dismissedVersion: String?

    private var controller: SPUStandardUpdaterController?

    var hasUpdate: Bool { availableVersion != nil }
    var showsUpdateBanner: Bool { hasUpdate && availableVersion != dismissedVersion }

    /// Sparkle alone checks once a day; GlimView also checks at every launch.
    func start() {
        let controller = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: self)
        self.controller = controller
        if controller.updater.automaticallyChecksForUpdates { controller.updater.checkForUpdatesInBackground() }
    }

    /// Shows the update that was found, or checks for one and reports the result.
    func checkForUpdates() {
        controller?.checkForUpdates(nil)
    }

    func announce(_ version: String?) {
        availableVersion = version
    }

    func dismissBanner() {
        dismissedVersion = availableVersion
    }

    nonisolated var supportsGentleScheduledUpdateReminders: Bool { true }

    nonisolated func standardUserDriverShouldHandleShowingScheduledUpdate(_: SUAppcastItem, andInImmediateFocus _: Bool) -> Bool {
        false
    }

    nonisolated func standardUserDriverWillHandleShowingUpdate(_ handleShowingUpdate: Bool, forUpdate update: SUAppcastItem, state _: SPUUserUpdateState) {
        let version = update.displayVersionString
        MainActor.assumeIsolated { announce(handleShowingUpdate ? nil : version) }
    }

    nonisolated func standardUserDriverDidReceiveUserAttention(forUpdate _: SUAppcastItem) {
        MainActor.assumeIsolated { announce(nil) }
    }

    nonisolated func standardUserDriverWillFinishUpdateSession() {
        MainActor.assumeIsolated { announce(nil) }
    }
}

struct UpdateAvailableBanner: View {
    @ObservedObject var checker: UpdateChecker
    let l: L10n

    var body: some View {
        if checker.showsUpdateBanner, let version = checker.availableVersion {
            HStack(spacing: 10) {
                LumaMark(size: 18)
                Text(l.text("update.available", version))
                    .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                Spacer(minLength: 12)
                Button(l.text("update.viewVersion")) { checker.checkForUpdates() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                Button(l.text("update.later")) { checker.dismissBanner() }
                    .buttonStyle(.borderless).controlSize(.small)
            }
            .padding(.horizontal, 16)
            .frame(height: 42)
            .background(Color.accentColor.opacity(0.09))
            .overlay(alignment: .bottom) { Divider().opacity(0.55) }
            .accessibilityElement(children: .contain)
        }
    }
}
