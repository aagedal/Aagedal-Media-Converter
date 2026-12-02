// Aagedal Media Converter
// Copyright © 2025 Truls Aagedal
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.

import SwiftUI
import SwiftData
import AppKit
import OSLog
import Sparkle

@main
struct Aagedal_Media_Converter_App: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    /// Construct Sparkle eagerly so the updater attaches to the run loop
    /// before the first window appears. Inert for Homebrew installs and when
    /// SUFeedURL is unset — see `SparkleUpdater.isActive`.
    private let sparkleUpdater = SparkleUpdater.shared

    init() {
#if DEBUG
        UITestFixtureConfiguration.configureLaunchDefaults()
#endif
        // Suppress MoltenVK info logs (level 2 = warnings only, no info spam)
        setenv("MVK_CONFIG_LOG_LEVEL", "2", 1)

        // Show tooltips instantly (default is ~1s delay)
        UserDefaults.standard.register(defaults: ["NSInitialToolTipDelay": 200])

        UserDefaults.standard.register(defaults: [
            AppConstants.watchFolderIgnoreOlderThan24hKey: false,
            AppConstants.watchFolderAutoDeleteOlderThanWeekKey: false,
            AppConstants.watchFolderIncludeSubfoldersKey: false,
            AppConstants.watchFolderImportMemoryDaysKey: AppConstants.defaultWatchFolderImportMemoryDays,
            AppConstants.watchFolderIgnoreDurationValueKey: AppConstants.defaultWatchFolderIgnoreDurationValue,
            AppConstants.watchFolderIgnoreDurationUnitKey: AppConstants.defaultWatchFolderIgnoreDurationUnitRaw,
            AppConstants.watchFolderDeleteDurationValueKey: AppConstants.defaultWatchFolderDeleteDurationValue,
            AppConstants.watchFolderDeleteDurationUnitKey: AppConstants.defaultWatchFolderDeleteDurationUnitRaw,
            AppConstants.previewCacheCleanupPolicyKey: AppConstants.defaultPreviewCacheCleanupPolicyRaw,
            AppConstants.audioWaveformVideoDefaultEnabledKey: true,
            AppConstants.audioWaveformResolutionKey: "1280x720",
            AppConstants.audioWaveformBackgroundColorKey: "#000000",
            AppConstants.audioWaveformForegroundColorKey: "#FFFFFF",
            AppConstants.audioWaveformNormalizeKey: false,
            AppConstants.audioWaveformStyleKey: AppConstants.defaultAudioWaveformStyleRaw,
            AppConstants.audioWaveformLineThicknessKey: AppConstants.defaultAudioWaveformLineThickness,
            AppConstants.audioWaveformDetailLevelKey: AppConstants.defaultAudioWaveformDetailLevel,
            AppConstants.captureDisplayIDKey: 0,
            AppConstants.captureDisplayIDsKey: "",
            AppConstants.captureHideCursorKey: AppConstants.defaultCaptureHideCursor,
            AppConstants.captureExcludeCurrentAppKey: AppConstants.defaultCaptureExcludeCurrentApp,
            AppConstants.captureFrameRateKey: AppConstants.defaultCaptureFrameRate,
            AppConstants.captureDynamicRangeKey: AppConstants.defaultCaptureDynamicRange,
            AppConstants.captureIncludeMicrophoneKey: AppConstants.defaultCaptureIncludeMicrophone,
            AppConstants.captureMicrophoneDeviceIDKey: AppConstants.defaultCaptureMicrophoneDeviceID,
            AppConstants.autoDeleteOldEncodesKey: AppConstants.defaultAutoDeleteOldEncodes,
            AppConstants.autoDeleteOldEncodesDaysKey: AppConstants.defaultAutoDeleteOldEncodesDays
        ])

        let settingsMigration = StartupSettingsMigration()
        settingsMigration.migrateCaptureDisplaySelection()
        settingsMigration.migrateAudioPresets()
        settingsMigration.migrateLegacyAV1Tune()
        UploadProfileStore.migrateLegacyProfilesIfNeeded()
        applyPreviewCacheCleanupPolicy()
        Task.detached(priority: .utility) { await P2ClipRewrapper.shared.removeStale() }
        TesseractService.purgeOrphanTempDirs()
        OutputFolderCleanupService.shared.start()
        // Clear the Blackmagic "recording" xattr from any growing-file recording (screen
        // capture or yt-dlp-rs download) that a prior crash/quit left tagged, so DaVinci
        // Resolve doesn't show a phantom REC overlay.
        GrowingRecordingTag.sweepStale()
        // Bring the settings-sync singleton (and its file/UserDefaults observers)
        // online at launch so a snapshot that arrived while closed is pulled in.
        SettingsSyncService.shared.activate()
        // Settle the previous run's history (interrupted encodes, unclean exit)
        // and turn its unfinished queue into a one-shot restore offer.
        EncodeHistoryStore.shared.bootstrap()
        LastSessionStore.shared.bootstrap()
        // Daily automatic updates for app-managed yt-dlp, deno and yt-dlp-rs.
        ManagedToolUpdateScheduler.shared.start()

        // Restore local-agent history before the transport layer is connected.
        // A damaged snapshot is reported and retained rather than overwritten.
        Task {
            do {
                _ = try await ApplicationJobService.shared.restorePersistedState()
            } catch {
                Logger(
                    subsystem: Bundle.main.bundleIdentifier ?? "AagedalMediaConverter",
                    category: "AgentAccess"
                ).error("Failed to restore application jobs: \(error.localizedDescription, privacy: .public)")
            }

            do {
                try await ApplicationAgentAccessLifecycle.shared.reconcile()
            } catch {
                Logger(
                    subsystem: Bundle.main.bundleIdentifier ?? "AagedalMediaConverter",
                    category: "AgentAccess"
                ).error("Failed to start local agent access: \(error.localizedDescription, privacy: .public)")
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            VStack {
                ContentView()
            }
        }
        .handlesExternalEvents(matching: []) // Prevent automatic window creation for opened files
        .windowStyle(.automatic)
        .windowToolbarStyle(.automatic)
        .windowResizability(.contentMinSize)
        .commands {
            MainAppCommands(sparkleUpdater: sparkleUpdater, shortcuts: ShortcutRegistry.shared)
        }
        Settings {
            SettingsView().keyboardShortcut(",",modifiers: .command)
        }
        .defaultSize(width: 900, height: 720)
        .windowResizability(.contentMinSize)
        Window("Encode Statistics", id: EncodeStatisticsWindow.id) {
            EncodeStatisticsWindow()
        }
        .defaultSize(width: 720, height: 860)
        Window("DCP Validator", id: "dcpValidator") {
            DCPValidatorView()
        }
        .handlesExternalEvents(matching: ["dcpValidator"])
        .defaultSize(width: 760, height: 560)
        Window("About Aagedal Media Converter", id: "about") {
            AboutView()
        }
        .handlesExternalEvents(matching: ["about"])
        .windowResizability(.contentSize)
    }
}

struct MainAppCommands: Commands {
    @Environment(\.openWindow) private var openWindow
    let sparkleUpdater: SparkleUpdater
    /// Menu items show the shortcuts chosen in Settings → Shortcuts.
    @ObservedObject var shortcuts: ShortcutRegistry

    var body: some Commands {
        // Disable "New Window" — replaced by "New Encoding Group"
        CommandGroup(replacing: .newItem) {
            Button("New Encoding Group") {
                NotificationCenter.default.post(name: .createEncodingGroup, object: nil)
            }
            .keyboardShortcut(shortcuts.menuShortcut(for: .newEncodingGroup))
        }

        // "Check for Updates…" for direct-download installs. Hidden for
        // Homebrew installs — those users get the brew-upgrade hint instead.
        if sparkleUpdater.isActive {
            CommandGroup(after: .appInfo) {
                Button("Check for Updates…") {
                    sparkleUpdater.controller.checkForUpdates(nil)
                }
            }
        }

        CommandGroup(after: .importExport) {
            Button("Import…") {
                NotificationCenter.default.post(name: .showFileImporter, object: nil)
            }
            .keyboardShortcut(shortcuts.menuShortcut(for: .importFiles))

            Button("Import Camera Card…") {
                NotificationCenter.default.post(name: .showCameraCardImporter, object: nil)
            }
            .keyboardShortcut(shortcuts.menuShortcut(for: .importCameraCard))

            Divider()

            Button("Validate DCP…") {
                openWindow(id: "dcpValidator")
            }

            Divider()

            Button("Export Settings…") {
                NotificationCenter.default.post(name: .exportSettingsRequested, object: nil)
            }
            Button("Import Settings…") {
                NotificationCenter.default.post(name: .importSettingsRequested, object: nil)
            }
        }
        CommandGroup(after: .windowArrangement) {
            Button("Show Metadata") {
                MetadataWindowController.shared.showWindow()
            }
            .keyboardShortcut(shortcuts.menuShortcut(for: .openMetadata))
        }
        CommandGroup(replacing: .appInfo) {
            Button("About Aagedal Media Converter") {
                openWindow(id: "about")
            }
        }
    }
}

private extension Aagedal_Media_Converter_App {
    func applyPreviewCacheCleanupPolicy() {
        let defaults = UserDefaults.standard
        let storedPolicyRaw = defaults.string(forKey: AppConstants.previewCacheCleanupPolicyKey) ?? AppConstants.defaultPreviewCacheCleanupPolicyRaw
        let policy = PreviewCacheCleanupPolicy(rawValue: storedPolicyRaw) ?? .purgeOnLaunch

        Task {
            await PreviewAssetGenerator.shared.applyCleanupPolicy(policy)
        }
    }
}

@MainActor
final class ApplicationTerminationGate {
    private let cleanup: @Sendable () async -> Void
    private let timeout: Duration
    private var pendingTask: Task<Void, Never>?

    init(
        timeout: Duration,
        cleanup: @escaping @Sendable () async -> Void
    ) {
        self.timeout = timeout
        self.cleanup = cleanup
    }

    /// Starts cleanup once and tells AppKit to keep the process alive until `reply` runs.
    /// The non-joining deadline prevents a blocked actor or library call from pinning quit.
    func requestTermination(
        reply: @escaping @MainActor @Sendable () -> Void
    ) -> NSApplication.TerminateReply {
        guard pendingTask == nil else { return .terminateLater }

        let cleanup = cleanup
        let timeout = timeout
        pendingTask = Task {
            do {
                try await NonJoiningTaskDeadline.run(timeout: timeout) {
                    await cleanup()
                }
            } catch {
                // Quitting must proceed if cleanup reaches its deadline. The losing task is
                // cancelled without being joined, matching the previous bounded behavior.
            }
            reply()
        }
        return .terminateLater
    }
}

/// Keeps the single main queue window alive when the user clicks its red close
/// button so the queue, encoding groups, active conversions, and any open Group
/// Editor bindings are never wiped. Clicking the Dock icon or closing the Group
/// Editor brings the same window back; quitting the app still closes normally.
@MainActor
final class MainWindowCoordinator: NSObject, NSWindowDelegate {
    static let shared = MainWindowCoordinator()

    private weak var mainWindow: NSWindow?
    // Only mutated on @MainActor in attach(to:) and only read on the main thread
    // from AppKit's NSWindowDelegate forwarding hooks.
    nonisolated(unsafe) private weak var originalDelegate: (any NSWindowDelegate)?
    var allowCloseForTermination = false

    override init() {
        super.init()
    }

    func attach(to window: NSWindow) {
        guard mainWindow !== window else { return }
        mainWindow = window
        window.isReleasedWhenClosed = false
        if window.delegate !== self {
            originalDelegate = window.delegate
            window.delegate = self
        }
    }

    @discardableResult
    func showMainWindow() -> Bool {
        guard let window = mainWindow else { return false }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        return true
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard sender === mainWindow else {
            return originalDelegate?.windowShouldClose?(sender) ?? true
        }
        if allowCloseForTermination {
            return originalDelegate?.windowShouldClose?(sender) ?? true
        }
        sender.orderOut(nil)
        return false
    }

    nonisolated override func responds(to aSelector: Selector!) -> Bool {
        if super.responds(to: aSelector) { return true }
        guard Thread.isMainThread else { return false }
        return originalDelegate?.responds(to: aSelector) ?? false
    }

    nonisolated override func forwardingTarget(for aSelector: Selector!) -> Any? {
        if super.responds(to: aSelector) { return nil }
        guard Thread.isMainThread else { return nil }
        if let originalDelegate, originalDelegate.responds(to: aSelector) {
            return originalDelegate
        }
        return nil
    }
}

struct MainWindowAttachmentView: NSViewRepresentable {
    func makeNSView(context: Context) -> WindowObserverNSView {
        WindowObserverNSView()
    }

    func updateNSView(_ nsView: WindowObserverNSView, context: Context) {
        nsView.attachIfNeeded()
    }

    final class WindowObserverNSView: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            attachIfNeeded()
        }

        func attachIfNeeded() {
            guard let window else { return }
            MainWindowCoordinator.shared.attach(to: window)
        }
    }
}

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {
    private var isFirstActivation = true
    private lazy var terminationGate = ApplicationTerminationGate(
        timeout: .seconds(2),
        cleanup: Self.terminatePreviewProcesses
    )

    private nonisolated static func terminatePreviewProcesses() async {
        await PreviewAssetGenerator.shared.terminateAllProcesses()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Menu shortcuts such as ⌥I must not take typing keys from focused text.
        ShortcutRegistry.shared.installTextEditingGuard()
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        let runningCount = EncodeHistoryStore.shared.runningItemCount
        if runningCount > 0, Self.shouldConfirmQuitWhileEncoding, !Self.confirmQuitWhileEncoding(runningCount: runningCount) {
            return .terminateCancel
        }
        MainWindowCoordinator.shared.allowCloseForTermination = true
        // Snapshot the queue before the session ends so running rows are offered again.
        LastSessionStore.shared.flush()
        EncodeHistoryStore.shared.endSession()
        return terminationGate.requestTermination {
            sender.reply(toApplicationShouldTerminate: true)
        }
    }

    private static var shouldConfirmQuitWhileEncoding: Bool {
        UserDefaults.standard.object(forKey: AppConstants.confirmQuitWhileEncodingKey) as? Bool
            ?? AppConstants.defaultConfirmQuitWhileEncoding
    }

    private static func confirmQuitWhileEncoding(runningCount: Int) -> Bool {
        let alert = NSAlert()
        alert.messageText = String(localized: "\(runningCount) encodes are still running",
                                   comment: "Quit confirmation title while encoding.")
        alert.informativeText = String(localized: "Quitting stops the encode. Unfinished items can be restored from Last Session the next time you open the app.")
        alert.addButton(withTitle: String(localized: "Quit"))
        alert.addButton(withTitle: String(localized: "Cancel"))
        alert.showsSuppressionButton = true
        alert.suppressionButton?.title = String(localized: "Don’t ask again")
        let response = alert.runModal()
        if alert.suppressionButton?.state == .on, response == .alertFirstButtonReturn {
            UserDefaults.standard.set(false, forKey: AppConstants.confirmQuitWhileEncodingKey)
        }
        return response == .alertFirstButtonReturn
    }

    func applicationWillTerminate(_ notification: Notification) {
        // Tear down any virtual displays so none linger after the app quits.
        MainActor.assumeIsolated {
            VirtualDisplayManager.shared.destroyAll()
        }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        // Ignore the first activation (app launch) to avoid conflict with default SwiftUI window creation
        if isFirstActivation {
            isFirstActivation = false
            return
        }

        // Don't create a main window while the capture overlay is active
        Task { @MainActor in
            guard !CaptureOverlayWindowController.shared.isShowing else { return }
            let visibleWindows = NSApp.windows.filter { $0.isVisible && $0.canBecomeKey }
            if visibleWindows.isEmpty {
                ensureMainWindowIsVisible()
            }
        }
    }
    
    // MARK: - Handle files dropped on dock icon
    func application(_ application: NSApplication, open urls: [URL]) {
        // Filter for supported video files only
        let videoURLs = urls.filter { VideoFileUtils.isVideoFile(url: $0) }
        
        guard !videoURLs.isEmpty else { return }
        
        // Check if there are any visible windows
        let visibleWindows = NSApp.windows.filter { $0.isVisible && $0.canBecomeKey }
        
        if visibleWindows.isEmpty {
            // No windows open - let SwiftUI create a new window and add files there
            Task { @MainActor in
                ensureMainWindowIsVisible()
            }
            // We need to delay posting notifications until the new window is created
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                for url in videoURLs {
                    NotificationCenter.default.post(name: .enqueueFileURL, object: url)
                }
            }
        } else {
            // Windows exist - bring the frontmost one forward and add files there
            if let frontWindow = visibleWindows.first {
                frontWindow.makeKeyAndOrderFront(nil)
            }
            
            // Post notifications for the existing window(s)
            for url in videoURLs {
                NotificationCenter.default.post(name: .enqueueFileURL, object: url)
            }
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        guard !CaptureOverlayWindowController.shared.isShowing else { return false }
        if !flag, MainWindowCoordinator.shared.showMainWindow() {
            return false
        }
        return true
    }

    @MainActor
    private func ensureMainWindowIsVisible() {
        let visibleWindows = NSApp.windows.filter { $0.isVisible && $0.canBecomeKey }
        guard visibleWindows.isEmpty else { return }
        if MainWindowCoordinator.shared.showMainWindow() {
            return
        }
        openNewMainWindow()
    }

    @MainActor
    private func openNewMainWindow() {
        guard let menuItem = findNewWindowMenuItem(), let action = menuItem.action else { return }
        // IMPORTANT: Pass 'menuItem' as sender so SwiftUI knows which command to trigger
        NSApp.sendAction(action, to: menuItem.target, from: menuItem)
    }

    @MainActor
    private func findNewWindowMenuItem() -> NSMenuItem? {
        guard let mainMenu = NSApp.mainMenu else { return nil }
        for item in mainMenu.items {
            guard let submenu = item.submenu else { continue }
            for subitem in submenu.items {
                if subitem.keyEquivalent == "n" && subitem.keyEquivalentModifierMask.contains(.command) {
                    return subitem
                }
            }
        }
        return nil
    }
}
