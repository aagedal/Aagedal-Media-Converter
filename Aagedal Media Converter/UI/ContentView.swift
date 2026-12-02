// Aagedal Media Converter
// Copyright © 2025 Truls Aagedal
// SPDX-License-Identifier: GPL-3.0-or-later
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.

import SwiftUI
import AVFoundation
import AppKit
import Carbon.HIToolbox
import OSLog

private final class MergeCompatibilityScheduler: ObservableObject {
    var task: Task<Void, Never>?

    deinit {
        task?.cancel()
    }

    func cancel() {
        task?.cancel()
        task = nil
    }

    func schedule(after delayNanoseconds: UInt64 = 200_000_000, action: @escaping @MainActor () async -> Void) {
        task?.cancel()
        task = Task { @MainActor in
            do {
                try await Task.sleep(nanoseconds: delayNanoseconds)
            } catch {
                return
            }

            guard !Task.isCancelled else { return }
            await action()
        }
    }
}

@MainActor
final class FileImportTaskCoordinator: ObservableObject {
    private var tasks: [UUID: Task<Void, Never>] = [:]

    func start(_ operation: @escaping @MainActor () async -> Void) {
        let id = UUID()
        let task = Task { @MainActor [weak self] in
            await operation()
            self?.tasks.removeValue(forKey: id)
        }
        tasks[id] = task
    }

    func cancelAll() {
        let activeTasks = Array(tasks.values)
        tasks.removeAll()
        for task in activeTasks {
            task.cancel()
        }
    }
}

private enum ApplicationQueueLocation {
    case file(Int)
    case group(Int, Int)
}

struct ContentView: View {
    private static let logger = Logger(subsystem: "com.aagedal.MediaConverter", category: "ContentView")
    @Environment(\.openSettings) private var openSettings
    @State private var droppedFiles: [VideoItem] = []
    @State private var showScheduleStorageResetConfirmation = false
    @AppStorage("outputFolder") private var outputFolder = AppConstants.defaultOutputDirectory.path {
        didSet {
            // Update the currentOutputFolder when outputFolder changes
            currentOutputFolder = URL(fileURLWithPath: outputFolder)
        }
    }
    @State private var currentOutputFolder: URL = AppConstants.defaultOutputDirectory {
        didSet {
            // Update the stored path when currentOutputFolder changes programmatically
            if currentOutputFolder.path != outputFolder {
                outputFolder = currentOutputFolder.path
            }
            refreshExpectedOutputURLs(for: selectedPreset)
        }
    }
    @AppStorage(AppConstants.downloadFolderKey) private var downloadFolder = AppConstants.defaultDownloadDirectory.path

    @State private var isConverting: Bool = false
    @State private var overallProgress: Double = 0.0
    @State private var isFileImporterPresented = false
#if DEBUG
    @State private var hasHandledUITestFixtureLaunch = false
#endif
    /// Set when a convert App Intent opened the file importer with no file input
    /// (Spotlight/Siri phrase). After the user picks files, conversion starts.
    @State private var pendingConvertAfterImport = false
    @AppStorage(AppConstants.defaultPresetKey) private var storedDefaultPresetRawValue = ExportPreset.videoLoop.rawValue
    @AppStorage(AppConstants.animatedStillFormatKey) private var animatedStillFormat = AppConstants.defaultAnimatedStillFormat
    @AppStorage(AppConstants.audioOnlyFormatKey) private var audioOnlyFormat = AppConstants.defaultAudioOnlyFormat
    @State private var selectedPreset: ExportPreset = .videoLoop
    @State private var hasInitializedPreset = false
    @State private var hasUserChangedPreset = false
    @State private var dockProgressUpdater = DockProgressUpdater()
    @State private var progressTask: Task<Void, Never>?
    @StateObject private var fileImportTaskCoordinator = FileImportTaskCoordinator()
    private let presetManager = PresetManager.shared
    @AppStorage(AppConstants.videoLoopDefaultMutedKey) private var videoLoopDefaultMuted = AppConstants.defaultVideoLoopMuted
    @AppStorage(AppConstants.watchFolderModeKey) private var watchFolderModeEnabled = false
    @AppStorage(AppConstants.watchFolderPathKey) private var watchFolderPath = ""
    @AppStorage(AppConstants.watchFolderAutoActivateOnLaunchKey) private var watchFolderAutoActivateOnLaunch = false
    @State private var hasAppliedWatchFolderLaunchActivation = false
    @StateObject private var watchFolderCoordinator = WatchFolderCoordinator(
        manager: WatchFolderManager(historyStore: .applicationDefault)
    )
    @State private var watchFolderToggleID = UUID()
    @State private var mergeClipsEnabled = false
    @State private var mergeClipsAvailable = false
    @State private var mergeClipsTooltip = "Add at least two compatible clips to enable merging."
    @StateObject private var mergeCompatibilityScheduler = MergeCompatibilityScheduler()
    
    @State private var encodingGroups: [EncodingGroup] = []
    @State private var queueOrder: [UUID] = []
    @State private var dismissedApplicationJobSources = Set<ApplicationJobSourceID>()
    @State private var dismissedApplicationJobIDs = Set<ApplicationJobID>()
    @State private var applicationJobVisibilityStart = Date().addingTimeInterval(-60)
    @State private var manualSubmissionGeneration = 0
    @State private var pendingManualApplicationJobItems: [UUID: [UUID]] = [:]
    @State private var synchronizedApplicationJobs: [ApplicationJobID: ApplicationJobRecord] = [:]
    @State private var applicationJobPlannedOutputs: [ApplicationJobID: [URL]] = [:]
    @State private var activeApplicationJobIDs = Set<ApplicationJobID>()
    @State private var activeApplicationJobSourceURLs = Set<URL>()

    @StateObject private var updateChecker = UpdateChecker.shared
    @State private var showUpdateNotification = false
    @State private var updateNotificationTask: Task<Void, Never>?
    @State private var settingsSyncNotice: String?
    @State private var settingsSyncNoticeTask: Task<Void, Never>?
    @State private var settingsImportAlertMessage: String?
    @State private var showSettingsImportAlert = false
    @State private var showURLInputOverlay = false
    @State private var showEncodeHistory = false
    @State private var showLastSession = false
    @State private var historyStore = EncodeHistoryStore.shared
    @State private var lastSessionStore = LastSessionStore.shared
    @AppStorage(AppConstants.encodeHistoryEnabledKey) private var encodeHistoryEnabled = AppConstants.defaultEncodeHistoryEnabled
    @State private var showPresetQuickSelect = false
    @State private var showYTDLPNotConfiguredAlert = false
    // showCaptureSheet removed — capture mode now uses CaptureOverlayWindowController

    // Keyboard shortcut sheet states - using optional UUID directly for item-based sheet presentation
    // When non-nil, the corresponding sheet is presented. Set to nil to dismiss.
    @State private var trimSheetItemID: UUID?
    @State private var trimWithCropSheetItemID: UUID?
    @State private var timecodeSheetItemID: UUID?
    @State private var audioConfigSheetItemID: UUID?
    @State private var adjustmentsSheetItemID: UUID?
    @State private var dcpMetadataSheetItemID: UUID?
    @State private var imfMetadataSheetItemID: UUID?
    
    // Using shared AppConstants for supported file types
    private var supportedVideoTypes: [UTType] {
        var types = AppConstants.supportedVideoTypes.compactMap { UTType($0) }
        // Allow folder selection for image sequence imports
        types.append(.folder)
        // Allow image file selection for image sequence imports
        if let pngType = UTType("public.png") { types.append(pngType) }
        if let jpegType = UTType("public.jpeg") { types.append(jpegType) }
        if let tiffType = UTType("public.tiff") { types.append(tiffType) }
        types.append(.image)
        return types
    }
    
    // Only allow starting conversion when at least one item is still waiting
    private var canStartConversion: Bool {
        droppedFiles.contains { $0.status == .waiting && $0.applicationJobID == nil && !$0.hasPendingDownload }
        || encodingGroups.contains { $0.items.contains { $0.status == .waiting } }
    }

    /// The legacy manager and the application job service publish activity
    /// independently. Present them as one conversion owner to the toolbar so a
    /// handed-off manual, Shortcut, or agent job remains cancellable.
    private var isAnyConversionActive: Bool {
        isConverting || !activeApplicationJobIDs.isEmpty || !pendingManualApplicationJobItems.isEmpty
    }

    private var hasResettableItems: Bool {
        droppedFiles.contains { $0.status != .waiting }
        || encodingGroups.contains { $0.items.contains { $0.status != .waiting } }
    }

    private var allConversionItems: [VideoItem] {
        droppedFiles + encodingGroups.flatMap { $0.items }
    }

    /// Whether a VideoItem with the given ID exists in either the ungrouped queue or any encoding group.
    private func itemExists(id: UUID) -> Bool {
        droppedFiles.contains(where: { $0.id == id }) ||
            encodingGroups.contains(where: { $0.items.contains(where: { $0.id == id }) })
    }

    /// Opens the fullscreen player with the item's own list as the navigation queue:
    /// the ungrouped queue, or the encoding group the item belongs to.
    private func openFullscreenPlayer(for itemID: UUID) {
        guard !FullscreenPlayerWindowController.shared.isCurrentlyPlaying(itemID: itemID) else { return }
        let queue: [VideoItem]
        if droppedFiles.contains(where: { $0.id == itemID }) {
            queue = droppedFiles
        } else if let group = encodingGroups.first(where: { $0.items.contains(where: { $0.id == itemID }) }) {
            queue = group.items
        } else {
            return
        }
        guard let item = queue.first(where: { $0.id == itemID }) else { return }
        FullscreenPlayerWindowController.shared.openFullscreenPlayer(
            for: item,
            in: queue,
            onItemTrimChanged: { [self] changedID, trimStart, trimEnd in
                applyTrim(itemID: changedID, trimStart: trimStart, trimEnd: trimEnd)
            }
        )
    }

    /// Writes trim points back to the item wherever it lives (ungrouped queue or a group).
    private func applyTrim(itemID: UUID, trimStart: Double?, trimEnd: Double?) {
        if let idx = droppedFiles.firstIndex(where: { $0.id == itemID }) {
            droppedFiles[idx].trimStart = trimStart
            droppedFiles[idx].trimEnd = trimEnd
            return
        }
        for groupIndex in encodingGroups.indices {
            if let idx = encodingGroups[groupIndex].items.firstIndex(where: { $0.id == itemID }) {
                encodingGroups[groupIndex].items[idx].trimStart = trimStart
                encodingGroups[groupIndex].items[idx].trimEnd = trimEnd
                return
            }
        }
    }

    /// Brings the main app window to the front so a SwiftUI `.sheet` attached to
    /// ContentView is actually visible when triggered from a secondary window
    /// (e.g. the Group Editor). The Group Editor uses `setFrameAutosaveName`
    /// "GroupEditorWindow" so we exclude it explicitly; any other titled,
    /// canBecomeMain window is treated as the host.
    private func bringMainWindowForward() {
        if MainWindowCoordinator.shared.showMainWindow() { return }
        let main = NSApp.windows.first { window in
            guard window.canBecomeMain, window.isVisible else { return false }
            if window.frameAutosaveName == "GroupEditorWindow" { return false }
            return window.styleMask.contains(.titled)
        }
        main?.makeKeyAndOrderFront(nil)
    }

    /// Whether any modal sheet or overlay is currently presented.
    private var anySheetOrOverlayOpen: Bool {
        trimSheetItemID != nil ||
            trimWithCropSheetItemID != nil ||
            timecodeSheetItemID != nil ||
            audioConfigSheetItemID != nil ||
            adjustmentsSheetItemID != nil ||
            dcpMetadataSheetItemID != nil ||
            imfMetadataSheetItemID != nil ||
            CaptureOverlayWindowController.shared.isShowing ||
            showURLInputOverlay ||
            showEncodeHistory ||
            showLastSession ||
            showPresetQuickSelect
    }

    /// Applies a preset change with all associated side effects (output URL refresh, merge evaluation, auto-mute).
    private func applyPresetChange(_ preset: ExportPreset) {
        let oldValue = selectedPreset
        hasUserChangedPreset = true
        selectedPreset = preset
        refreshExpectedOutputURLs(for: preset)
        Task { @MainActor in
            await Task.yield()
            self.scheduleMergeCompatibilityEvaluation()
        }
        applyQueuePresetAutoMute(from: oldValue, to: preset)
    }

    private var currentConvertingItem: VideoItem? {
        allConversionItems.first { $0.status == .converting && !$0.isQueuedInApplicationJob }
            ?? allConversionItems.first { $0.status == .converting }
    }

    private var completedFileCount: Int {
        allConversionItems.filter { $0.status == .done }.count
    }

    private var totalActiveFileCount: Int {
        allConversionItems.filter { $0.status != .cancelled && $0.status != .failed }.count
    }

    private var computedOverallProgress: Double {
        let activeItems = allConversionItems.filter { $0.status != .cancelled && $0.status != .failed }
        guard !activeItems.isEmpty else { return 0.0 }
        let totalDuration = activeItems.reduce(0.0) { $0 + $1.trimmedDuration }
        guard totalDuration > 0 else { return 0.0 }
        let completedDuration = activeItems.reduce(0.0) { sum, file in
            switch file.status {
            case .done: return sum + file.trimmedDuration
            case .converting: return sum + file.trimmedDuration * file.progress
            default: return sum
            }
        }
        return min(max(completedDuration / totalDuration, 0.0), 1.0)
    }

    /// Ensures queueOrder is in sync with droppedFiles and encodingGroups.
    /// Removes stale IDs and appends any missing ones.
    private func sanitizeQueueOrder() {
        let validIDs = Set(droppedFiles.map(\.id)).union(encodingGroups.map(\.id))
        queueOrder.removeAll { !validIDs.contains($0) }
        let ordered = Set(queueOrder)
        for item in droppedFiles where !ordered.contains(item.id) {
            queueOrder.append(item.id)
        }
        for group in encodingGroups where !ordered.contains(group.id) {
            queueOrder.append(group.id)
        }
    }

    private func publishVisibleQueue() {
        ApplicationVisibleQueueRegistry.shared.replace(
            files: droppedFiles, groups: encodingGroups,
            order: queueOrder, selectedPreset: selectedPreset
        )
        observeQueueForHistory()
    }

    // MARK: - Encode History & Last Session

    /// Feeds row statuses to the encode history and keeps the last-session
    /// snapshot fresh. Runs on every queue change, so only IDs and statuses
    /// are collected up front.
    private func observeQueueForHistory() {
        var statuses: [(id: UUID, status: ConversionManager.ConversionStatus)] = droppedFiles.map {
            ($0.id, $0.isQueuedInApplicationJob ? .waiting : $0.status)
        }
        for group in encodingGroups {
            statuses.append(contentsOf: group.items.map {
                ($0.id, $0.isQueuedInApplicationJob ? .waiting : $0.status)
            })
        }
        EncodeHistoryStore.shared.observe(statuses) { id in historyRow(for: id) }
        LastSessionStore.shared.scheduleUpdate()
    }

    private func historyRow(for id: UUID) -> HistoryObservedRow? {
        if let item = droppedFiles.first(where: { $0.id == id }) {
            return HistoryObservedRow(
                item: item,
                preset: item.applicationPresetID?.exportPreset ?? effectivePreset(for: item),
                groupName: nil,
                merged: isMergingUngroupedItems && item.applicationJobID == nil
            )
        }
        for group in encodingGroups {
            guard let item = group.items.first(where: { $0.id == id }) else { continue }
            return HistoryObservedRow(
                item: item,
                preset: item.applicationPresetID?.exportPreset ?? group.preset ?? selectedPreset,
                groupName: group.name,
                merged: group.concatEnabled && group.items.count > 1
            )
        }
        return nil
    }

    /// The preset a queued item (grouped or not) encodes with.
    private func encodingPreset(forItemID id: UUID) -> ExportPreset {
        if let item = droppedFiles.first(where: { $0.id == id }) {
            return item.applicationPresetID?.exportPreset ?? effectivePreset(for: item)
        }
        for group in encodingGroups {
            guard let item = group.items.first(where: { $0.id == id }) else { continue }
            return item.applicationPresetID?.exportPreset ?? group.preset ?? selectedPreset
        }
        return selectedPreset
    }

    private func currentLastSessionSnapshot() -> LastSessionSnapshot {
        LastSessionStore.makeSnapshot(
            files: droppedFiles, groups: encodingGroups,
            order: queueOrder, preset: selectedPreset
        )
    }

    private var isQueueEmpty: Bool {
        droppedFiles.isEmpty && encodingGroups.allSatisfy(\.items.isEmpty)
    }

    private func restoreLastSession(selectedIDs: Set<UUID>, resolved: [UUID: URL]) {
        guard let snapshot = lastSessionStore.pending else { return }
        let request = QueueRestoreRequest.fromSnapshot(snapshot, selectedIDs: selectedIDs, resolved: resolved)
        restoreQueue(request)
        lastSessionStore.consume(itemIDs: selectedIDs)
    }

    private func requeueHistoryRecords(_ records: [EncodeRecord], resolved: [UUID: URL]) {
        let request = QueueRestoreRequest.fromRecords(records, resolved: resolved)
        restoreQueue(request)
    }

    /// Adds restored rows with their saved per-item settings. Sources already
    /// in the queue are skipped.
    @MainActor
    private func restoreQueue(_ request: QueueRestoreRequest) {
        guard !request.isEmpty else { return }
        var existingURLs = Set(droppedFiles.map(\.url))
        for group in encodingGroups { existingURLs.formUnion(group.items.map(\.url)) }

        if isQueueEmpty, let preset = request.preset, preset != selectedPreset, !request.items.isEmpty {
            applyPresetChange(preset)
        }

        func makeRows(_ items: [QueueRestoreRequest.Item], context: VideoGroupImportContext, grouped: Bool) -> [VideoItem] {
            items.compactMap { entry in
                guard existingURLs.insert(entry.url).inserted,
                      var row = context.makePlaceholder(from: entry.url) else { return nil }
                entry.recipe.apply(to: &row)
                if grouped {
                    // The group's preset applies to its rows.
                    row.presetOverride = nil
                    if row.outputFileNameOverride != nil { row.outputURL = context.outputURL(for: row) }
                } else {
                    row.presetOverride = entry.preset.flatMap { $0 == selectedPreset ? nil : $0 }
                    if row.outputFileNameOverride != nil || row.presetOverride != nil {
                        row.outputURL = expectedOutputURL(for: row, preset: selectedPreset)
                    }
                }
                return row
            }
        }

        let context = VideoGroupImportContext(preset: selectedPreset, outputFolder: outputFolder)
        let rows = makeRows(request.items, context: context, grouped: false)
        droppedFiles.append(contentsOf: rows)
        queueOrder.append(contentsOf: rows.map(\.id))
        if !rows.isEmpty {
            let ids = rows.map(\.id)
            Task { await loadRestoredItemDetails(itemIDs: ids, context: context) }
        }

        for restored in request.groups {
            let groupContext = VideoGroupImportContext(preset: restored.preset ?? selectedPreset, outputFolder: outputFolder)
            let groupRows = makeRows(restored.items, context: groupContext, grouped: true)
            guard !groupRows.isEmpty else { continue }
            var group = EncodingGroup(
                name: restored.name,
                items: groupRows,
                isExpanded: true,
                preset: restored.preset,
                concatEnabled: restored.concatEnabled,
                uploadEnabled: restored.uploadEnabled,
                transcriptionEnabled: restored.transcriptionEnabled,
                analyticsEnabled: restored.analyticsEnabled,
                sequentialNamingEnabled: restored.sequentialNamingEnabled
            )
            if group.sequentialNamingEnabled { group.normalizeSequentialNaming() }
            encodingGroups.append(group)
            queueOrder.append(group.id)
            let ids = groupRows.map(\.id)
            Task { await loadGroupItemDetails(groupID: group.id, itemIDs: ids, context: groupContext) }
        }
    }

    @MainActor
    private func loadRestoredItemDetails(itemIDs: [UUID], context: VideoGroupImportContext) async {
        for itemID in itemIDs {
            guard let item = droppedFiles.first(where: { $0.id == itemID }) else { continue }
            let details = await context.loadDetails(for: item)
            if let index = droppedFiles.firstIndex(where: { $0.id == itemID }) {
                droppedFiles[index].apply(details: details)
                droppedFiles[index].detailsLoaded = true
            }
        }
    }

    /// Presets that are currently visible in the picker
    private var visiblePresets: [ExportPreset] {
        presetManager.visiblePresets
    }

    private var downloadFolderURL: URL {
        let url = URL(fileURLWithPath: downloadFolder)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private var fileListView: some View {
        VideoFileListView(
            droppedFiles: $droppedFiles,
            encodingGroups: $encodingGroups,
            currentProgress: $overallProgress,
            onFileImport: { isFileImporterPresented = true },
            onDoubleClick: { isFileImporterPresented = true },
            onDelete: handleFileDeletion,
            onReset: handleFileReset,
            onResetGroupItem: handleGroupItemReset,
            onCancelApplicationJob: { jobID in
                Task { _ = try? await ApplicationJobService.shared.requestCancellation(jobID) }
            },
            onDismissApplicationJobSource: dismissApplicationJobSource,
            preset: selectedPreset,
            mergeClipsEnabled: mergeClipsEnabled,
            mergeClipsAvailable: mergeClipsAvailable,
            onOpenTrim: { [self] id in
                guard itemExists(id: id) else { return }
                trimSheetItemID = id
            },
            onOpenTrimWithCrop: { [self] id in
                guard itemExists(id: id) else { return }
                trimWithCropSheetItemID = id
            },
            onOpenTimecode: { [self] id in
                guard itemExists(id: id) else { return }
                timecodeSheetItemID = id
            },
            onOpenAudioConfig: { [self] id in
                guard itemExists(id: id) else { return }
                audioConfigSheetItemID = id
            },
            onOpenAdjustments: { [self] id in
                guard itemExists(id: id) else { return }
                adjustmentsSheetItemID = id
            },
            onOpenMetadata: { [self] ids in
                // Gather all items from both ungrouped queue and encoding groups
                let allItems = droppedFiles + encodingGroups.flatMap { $0.items }
                let validIDs = ids.filter { id in allItems.contains(where: { $0.id == id }) }
                guard !validIDs.isEmpty else { return }
                MetadataWindowState.shared.selectedItemIDs = Set(validIDs)
                MetadataWindowState.shared.allItems = allItems
                MetadataWindowController.shared.showWindow()
            },
            onOpenDCPMetadata: { [self] id in
                guard itemExists(id: id) else { return }
                dcpMetadataSheetItemID = id
            },
            onOpenIMFMetadata: { [self] id in
                guard itemExists(id: id) else { return }
                imfMetadataSheetItemID = id
            },
            onToggleDateTag: { index in
                droppedFiles[index].includeDateTag.toggle()
            },
            onPlayFullscreen: { [self] id in
                openFullscreenPlayer(for: id)
            },
            onURLDrop: { urlString in
                handleURLDownload(urlString, liveFromStart: false, audioOnly: false)
            },
            onRenameOutputFileName: { id, newName in
                handleOutputFileNameOverride(itemID: id, newName: newName)
            },
            onSetPresetOverride: { id, preset in
                setPresetOverride(itemID: id, preset: preset)
            },
            encodeOnly: { itemID in
                await encodeOnlyItem(itemID: itemID)
            },
            encodeOnlyGroup: { groupID in
                await encodeOnlyGroup(groupID: groupID)
            },
            onDeleteGroup: { groupID in
                // Cancel any in-flight uploads for items in this group before
                // removing the group. Without this, rclone keeps running and its
                // progress callback fires into an items array that no longer
                // contains the uploading item (caused index-out-of-range crash).
                if let group = encodingGroups.first(where: { $0.id == groupID }) {
                    let groupJobIDs = Set(group.items.compactMap(\.applicationJobID))
                    dismissedApplicationJobIDs.formUnion(groupJobIDs)
                    if !groupJobIDs.isEmpty {
                        Task { _ = try? await ApplicationJobService.shared.requestCancellation(groupJobIDs) }
                    }
                    for item in group.items {
                        if item.uploadStatus.isActive {
                            Task { await UploadManager.shared.cancelUpload(itemID: item.id) }
                        }
                        if let operationID = item.analyticsOperationID {
                            Task { await AnalyticsService.shared.cancelAnalysis(operationID: operationID) }
                        }
                    }
                }
                encodingGroups.removeAll { $0.id == groupID }
                queueOrder.removeAll { $0 == groupID }
            },
            onCancelGroupUpload: { groupID in
                guard let group = encodingGroups.first(where: { $0.id == groupID }) else { return }
                for item in group.items where item.uploadStatus.isActive {
                    Task { await UploadManager.shared.cancelUpload(itemID: item.id) }
                }
            },
            onAddFilesToGroup: { groupID in
                Task { await addFilesToGroup(groupID: groupID) }
            },
            onResetGroup: { groupID in
                guard let gi = encodingGroups.firstIndex(where: { $0.id == groupID }),
                      encodingGroups[gi].status != .converting else { return }
                for ii in encodingGroups[gi].items.indices
                    where encodingGroups[gi].items[ii].status != .waiting
                        && encodingGroups[gi].items[ii].status != .converting {
                    if let operationID = encodingGroups[gi].items[ii].analyticsOperationID {
                        Task { await AnalyticsService.shared.cancelAnalysis(operationID: operationID) }
                    }
                    if let source = ApplicationJobRowProjection.releaseTerminalOwnership(of: &encodingGroups[gi].items[ii]) {
                        dismissedApplicationJobSources.insert(source)
                    }
                    encodingGroups[gi].items[ii].resetConversionState()
                }
            },
            onFileDropToGroup: { groupID, urls in
                Task { await addURLsToGroup(groupID: groupID, urls: urls) }
            },
            queueOrder: $queueOrder,
            onReorder: { movedIDs, destIndex in
                // Remove moved IDs from current position
                queueOrder.removeAll { movedIDs.contains($0) }
                // Insert at destination (clamped)
                let insertAt = max(0, min(destIndex, queueOrder.count))
                queueOrder.insert(contentsOf: movedIDs, at: insertAt)
            },
            onQueueSync: { sanitizeQueueOrder() },
            onOpenGroupEditor: { groupID in
                GroupEditorWindowController.shared.open(
                    groupID: groupID,
                    groups: $encodingGroups,
                    droppedFiles: $droppedFiles,
                    queueOrder: $queueOrder,
                    globalPreset: selectedPreset,
                    onAddFiles: { id in
                        Task { await addFilesToGroup(groupID: id) }
                    },
                    onOpenTrim: { itemID in
                        guard itemExists(id: itemID) else { return }
                        // Trim is presented as a SwiftUI .sheet on ContentView
                        // (the main window). When invoked from the editor window
                        // the sheet would open behind it — bring the main window
                        // forward so the sheet is actually visible.
                        bringMainWindowForward()
                        trimSheetItemID = itemID
                    },
                    onPlayFullscreen: { itemID in
                        openFullscreenPlayer(for: itemID)
                    },
                    onOpenMetadata: { ids in
                        let allItems = droppedFiles + encodingGroups.flatMap { $0.items }
                        let validIDs = ids.filter { id in allItems.contains(where: { $0.id == id }) }
                        guard !validIDs.isEmpty else { return }
                        MetadataWindowState.shared.selectedItemIDs = Set(validIDs)
                        MetadataWindowState.shared.allItems = allItems
                        MetadataWindowController.shared.showWindow()
                    },
                    onDismissApplicationJobSource: dismissApplicationJobSource
                )
            },
            onOpenSettingsTab: { tab in
                UserDefaults.standard.set(tab, forKey: AppConstants.settingsTabToOpenKey)
                openSettings()
            },
            disableKeyboardNavigation: anySheetOrOverlayOpen
        )
    }

    private func dismissApplicationJobSource(_ jobID: ApplicationJobID, sourceIndex: Int) {
        dismissedApplicationJobSources.insert(ApplicationJobSourceID(jobID: jobID, sourceIndex: sourceIndex))
        Task { _ = try? await ApplicationJobService.shared.requestCancellation(jobID) }
    }

    private func handleFileDeletion(_ indexSet: IndexSet) {
        let itemsToRemove = indexSet.compactMap { index -> VideoItem? in
            guard index < droppedFiles.count else { return nil }
            return droppedFiles[index]
        }

        for item in itemsToRemove {
            if let jobID = item.applicationJobID {
                if let source = item.applicationJobSourceIndex {
                    dismissApplicationJobSource(jobID, sourceIndex: source)
                }
            }
            if item.isDownloading {
                DownloadManager.shared.cancelDownload(itemID: item.id)
            } else if let _ = item.scheduledDownloadTime {
                DownloadManager.shared.cancelScheduledDownload(itemID: item.id)
            }
            if item.subtitleStatus.isInProgress {
                cancelSubtitleGeneration(for: item)
            }
            // Cancel in-progress preview generation (thumbnails/waveforms) to free CPU
            Task { await PreviewAssetGenerator.shared.cancelGeneration(for: item.url) }
            if let operationID = item.analyticsOperationID {
                Task { await AnalyticsService.shared.cancelAnalysis(operationID: operationID) }
            }
            if item.uploadStatus == .uploading {
                Task { await UploadManager.shared.cancelUpload(itemID: item.id) }
            }
        }

        // Note: Cache cleanup is handled by the user's cleanup policy (on app launch or manually)
        // We don't delete cache immediately when files are removed, allowing re-import to reuse cached assets
        let removedIDs = Set(itemsToRemove.map(\.id))
        queueOrder.removeAll { removedIDs.contains($0) }
        droppedFiles.remove(atOffsets: indexSet)
    }

    private func handleFileReset(_ index: Int, optionKeyPressed: Bool = false) {
        if index < droppedFiles.count {
            guard droppedFiles[index].status != .waiting,
                  droppedFiles[index].status != .converting else { return }
            if let source = ApplicationJobRowProjection.releaseTerminalOwnership(of: &droppedFiles[index]) {
                dismissedApplicationJobSources.insert(source)
            }
            if let operationID = droppedFiles[index].analyticsOperationID {
                Task { await AnalyticsService.shared.cancelAnalysis(operationID: operationID) }
            }
            droppedFiles[index].resetConversionState()
            droppedFiles[index].outputURL = expectedOutputURL(for: droppedFiles[index], preset: selectedPreset)

            // Determine whether to clear settings based on preference and Option key
            let resetClearsSettings = UserDefaults.standard.bool(forKey: AppConstants.resetClearsSettingsKey)
            let shouldClearSettings = optionKeyPressed ? !resetClearsSettings : resetClearsSettings

            if shouldClearSettings {
                droppedFiles[index].clearUserSettings(resetNameOverride: true)
                droppedFiles[index].outputURL = expectedOutputURL(for: droppedFiles[index], preset: selectedPreset)
            }
        }
    }

    private func handleGroupItemReset(_ itemID: UUID, optionKeyPressed: Bool = false) {
        guard let gi = encodingGroups.firstIndex(where: { $0.items.contains(where: { $0.id == itemID }) }),
              let ii = encodingGroups[gi].items.firstIndex(where: { $0.id == itemID }) else { return }
        guard encodingGroups[gi].items[ii].status != .waiting,
              encodingGroups[gi].items[ii].status != .converting else { return }
        if let source = ApplicationJobRowProjection.releaseTerminalOwnership(of: &encodingGroups[gi].items[ii]) {
            dismissedApplicationJobSources.insert(source)
        }
        if let operationID = encodingGroups[gi].items[ii].analyticsOperationID {
            Task { await AnalyticsService.shared.cancelAnalysis(operationID: operationID) }
        }
        encodingGroups[gi].items[ii].resetConversionState()

        let resetClearsSettings = UserDefaults.standard.bool(forKey: AppConstants.resetClearsSettingsKey)
        let shouldClearSettings = optionKeyPressed ? !resetClearsSettings : resetClearsSettings

        if shouldClearSettings {
            encodingGroups[gi].items[ii].clearUserSettings(resetNameOverride: true)
        }
    }

    var body: some View {
        mainContentView
            .overlay(alignment: .bottom) {
                // Stacked so P2 import progress and the update notice don't cover each other.
                VStack(spacing: 0) {
                    P2ImportProgressOverlay()
                    updateNotificationOverlay
                }
            }
            .overlay(alignment: .top) { settingsSyncNoticeOverlay }
            .frame(minWidth: 860)
            .modifier(ContentViewSheets(
                droppedFiles: $droppedFiles,
                encodingGroups: $encodingGroups,
                trimSheetItemID: $trimSheetItemID,
                trimWithCropSheetItemID: $trimWithCropSheetItemID,
                timecodeSheetItemID: $timecodeSheetItemID,
                audioConfigSheetItemID: $audioConfigSheetItemID,
                adjustmentsSheetItemID: $adjustmentsSheetItemID,
                dcpMetadataSheetItemID: $dcpMetadataSheetItemID,
                imfMetadataSheetItemID: $imfMetadataSheetItemID,
                selectedPreset: selectedPreset,
                presetForItem: encodingPreset(forItemID:),
                showCaptureSheet: .constant(false)
            ))
            .background(keyboardShortcutHandler)
            .background(MainWindowAttachmentView())
            .modifier(ContentViewLifecycle(
                hasInitializedPreset: $hasInitializedPreset,
                hasUserChangedPreset: $hasUserChangedPreset,
                selectedPreset: $selectedPreset,
                currentOutputFolder: $currentOutputFolder,
                isConverting: $isConverting,
                storedDefaultPresetRawValue: storedDefaultPresetRawValue,
                outputFolder: outputFolder,
                scheduleMergeCompatibilityEvaluation: scheduleMergeCompatibilityEvaluation,
                refreshExpectedOutputURLs: refreshExpectedOutputURLs,
                updateChecker: updateChecker
            ))
            .modifier(ContentViewChangeHandlers(
                showUpdateNotification: $showUpdateNotification,
                updateNotificationTask: $updateNotificationTask,
                selectedPreset: $selectedPreset,
                hasUserChangedPreset: $hasUserChangedPreset,
                currentOutputFolder: $currentOutputFolder,
                isFileImporterPresented: $isFileImporterPresented,
                mergeClipsEnabled: mergeClipsEnabled,
                watchFolderModeEnabled: watchFolderModeEnabled,
                isConverting: isAnyConversionActive,
                droppedFilesCount: droppedFiles.count,
                updateChecker: updateChecker,
                outputFolder: outputFolder,
                storedDefaultPresetRawValue: storedDefaultPresetRawValue,
                refreshExpectedOutputURLs: refreshExpectedOutputURLs,
                scheduleMergeCompatibilityEvaluation: scheduleMergeCompatibilityEvaluation,
                handleWatchFolderToggle: handleWatchFolderToggle,
                scheduleAutoEncode: scheduleAutoEncode
            ))
            .task {
                publishVisibleQueue()
                let updates = await ApplicationJobService.shared.recordUpdates()
                for await records in updates {
                    guard !Task.isCancelled else { return }
                    await synchronizeApplicationJobs(records)
                }
            }
            .onChange(of: droppedFiles) { _, _ in
                // Keep the display-order array in sync with the source list.
                // Without this, items appended outside the drag-drop path (e.g.
                // downloads started by DownloadManager) never become visible
                // because VideoQueueTableView only renders IDs present in queueOrder.
                sanitizeQueueOrder()
                if mergeClipsEnabled {
                    refreshExpectedOutputURLs(for: selectedPreset)
                }
                scheduleMergeCompatibilityEvaluation()
                publishVisibleQueue()
            }
            .onChange(of: encodingGroups) { _, _ in publishVisibleQueue() }
            .onChange(of: queueOrder) { _, _ in publishVisibleQueue() }
            .onChange(of: selectedPreset) { _, _ in publishVisibleQueue() }
            .onDisappear {
                ApplicationVisibleQueueRegistry.shared.clear()
                // Closing the window drops the queue; offer it again in the next window.
                LastSessionStore.shared.windowClosed()
            }
            .onChange(of: animatedStillFormat) { _, _ in
                if selectedPreset == .animatedStill {
                    refreshExpectedOutputURLs(for: selectedPreset)
                }
            }
            .onChange(of: audioOnlyFormat) { _, _ in
                if selectedPreset == .audioOnly {
                    refreshExpectedOutputURLs(for: selectedPreset)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: .showCameraCardImporter)) { _ in
                Task { await handleCameraCardFolderSelection() }
            }
            .onReceive(NotificationCenter.default.publisher(for: .createEncodingGroup)) { notification in
                let defaultMerge = UserDefaults.standard.object(forKey: AppConstants.defaultGroupMergeEnabledKey) as? Bool
                    ?? AppConstants.defaultGroupMergeEnabled
                let defaultSequential = UserDefaults.standard.object(forKey: AppConstants.defaultGroupSequentialNamingEnabledKey) as? Bool
                    ?? AppConstants.defaultGroupSequentialNamingEnabled
                let defaultPresetRaw = UserDefaults.standard.string(forKey: AppConstants.defaultGroupPresetKey)
                    ?? AppConstants.defaultGroupPreset
                let defaultPreset = ExportPreset(rawValue: defaultPresetRaw)
                // Mutual exclusion: if both flags somehow ended up true (e.g. from
                // an older defaults plist), prefer merge — matches the historical
                // behavior where new groups were merge-on by default.
                let mergeEnabled = defaultMerge && !(defaultMerge && defaultSequential)
                let sequentialEnabled = defaultSequential && !mergeEnabled
                var group = EncodingGroup(
                    name: "New Group",
                    preset: defaultPreset,
                    concatEnabled: mergeEnabled,
                    sequentialNamingEnabled: sequentialEnabled
                )
                if sequentialEnabled { group.normalizeSequentialNaming() }
                if let ids = notification.userInfo?["itemIDs"] as? Set<UUID> {
                    guard QueueGrouping.move(ids, into: &group, files: &droppedFiles,
                                             groups: &encodingGroups, order: &queueOrder) else { return }
                } else {
                    encodingGroups.append(group)
                    queueOrder.append(group.id)
                }
                // Let the list view show a "group created" toast + scroll affordance,
                // since Cmd+N appends at the end where the user may not see it.
                NotificationCenter.default.post(
                    name: .encodingGroupCreated,
                    object: nil,
                    userInfo: ["groupID": group.id]
                )
            }
            .onReceive(NotificationCenter.default.publisher(for: .settingsSyncedFromRemote)) { note in
                let device = note.userInfo?["deviceName"] as? String ?? "another Mac"
                showSettingsSyncNotice("Settings updated from \(device)")
            }
            .onReceive(NotificationCenter.default.publisher(for: .exportSettingsRequested)) { _ in
                exportSettingsFromMenu()
            }
            .onReceive(NotificationCenter.default.publisher(for: .importSettingsRequested)) { _ in
                importSettingsFromMenu()
            }
            .alert("Settings", isPresented: $showSettingsImportAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(settingsImportAlertMessage ?? "")
            }
            .alert("Watch Folder", isPresented: Binding(
                get: { watchFolderCoordinator.errorMessage != nil },
                set: { if !$0 { watchFolderCoordinator.errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) { watchFolderCoordinator.errorMessage = nil }
            } message: {
                Text(watchFolderCoordinator.errorMessage ?? "")
            }
            .sheet(item: $cameraCardImportState) { state in
                CameraCardImportView(
                    clipCount: state.videoURLs.count,
                    sampleClipURL: state.videoURLs.first,
                    folderName: state.folderURL.lastPathComponent,
                    hasRemovableSources: state.hasRemovableSources,
                    masterName: $cameraCardMasterName,
                    selectedPreset: cameraCardPresetBinding,
                    concatEnabled: $cameraCardConcatEnabled,
                    uploadEnabled: $cameraCardUploadEnabled,
                    autoEncodeEnabled: $cameraCardAutoEncodeEnabled,
                    mergeCompatibilityResult: cardMergeCompatibilityResult,
                    isCheckingCompatibility: isCheckingCardCompatibility,
                    onImport: {
                        cancelCardMergeCompatibilityCheck()
                        Task { await performCameraCardImport() }
                    },
                    onCancel: {
                        cancelCardMergeCompatibilityCheck()
                        cardDateSplitPreparationTask?.cancel()
                        cameraCardImportState = nil
                    },
                    onAutoSplit: {
                        cancelCardMergeCompatibilityCheck()
                        Task { await performCameraCardAutoSplit() }
                    },
                    onForceMerge: {
                        showCardConformanceMergeDialog = true
                    },
                    isPreparingDateSplit: isPreparingCardDateSplit,
                    onReviewDateSplit: {
                        cardDateSplitPreparationTask = Task {
                            await prepareCameraCardDateSplitReview()
                        }
                    }
                )
                .onAppear { checkCardMergeCompatibility() }
                .onDisappear {
                    cancelCardMergeCompatibilityCheck()
                    cardDateSplitPreparationTask?.cancel()
                }
                .onChange(of: cameraCardPresetRaw) { _, _ in checkCardMergeCompatibility() }
                .sheet(item: $cardDateSplitReview) { review in
                    CameraCardRecordingReviewView(
                        urls: review.urls,
                        metadata: review.metadata,
                        cameraMetadata: review.cameraMetadata,
                        timeZone: review.timeZone,
                        onImport: { groups in
                            cardDateSplitReview = nil
                            Task { await performCameraCardDateSplit(groups: groups) }
                        },
                        onCancel: { cardDateSplitReview = nil }
                    )
                }
                .sheet(isPresented: $showCardConformanceMergeDialog) {
                    if cameraCardImportState != nil {
                        ConformanceMergeDialog(
                            items: cardConformanceItems,
                            metadata: cardConformanceMetadata,
                            onConfirm: { referenceID in
                                showCardConformanceMergeDialog = false
                                Task { await performCameraCardForceMerge(referenceItemID: referenceID) }
                            },
                            onCancel: {
                                showCardConformanceMergeDialog = false
                            }
                        )
                    }
                }
            }
            .modifier(ContentViewNotificationHandlers(
                droppedFiles: $droppedFiles,
                queueOrder: $queueOrder,
                currentOutputFolder: $currentOutputFolder,
                outputFolder: $outputFolder,
                isFileImporterPresented: $isFileImporterPresented,
                pendingConvertAfterImport: $pendingConvertAfterImport,
                selectedPreset: selectedPreset,
                videoLoopDefaultMuted: videoLoopDefaultMuted,
                startConversion: startConversion,
                applyPreset: applyPresetChange
            ))
    }

    // MARK: - Body Subviews

    private var scheduledDownloadStorageWarning: some View {
        HStack(alignment: .top) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 4) {
                Text("Saved download schedules could not be read.")
                    .font(.headline)
                    .accessibilityIdentifier("scheduledDownloadStorageWarning")
                Text("The saved data has been kept. New schedules work while the app stays open, but cannot be saved until you reset schedule storage.")
                    .font(.caption)
            }
            Spacer()
            Button("Reset Saved Schedules…") {
                showScheduleStorageResetConfirmation = true
            }
            .accessibilityIdentifier("scheduledDownloadStorageResetButton")
        }
        .padding()
        .background(.orange.opacity(0.1))
        .alert("Reset saved download schedules?", isPresented: $showScheduleStorageResetConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Reset Saved Schedules", role: .destructive) {
                DownloadManager.shared.resetScheduledDownloadStorage()
            }
            .accessibilityIdentifier("scheduledDownloadStorageResetConfirmButton")
        } message: {
            Text("This permanently replaces the unreadable saved data with the schedules currently in your queue. Previously saved schedules that could not be loaded will be lost.")
        }
    }

    private var mainContentView: some View {
        VStack {
            if DownloadManager.shared.hasScheduledDownloadStorageError {
                scheduledDownloadStorageWarning
            }
            fileListView
                .fileImporter(
                    isPresented: $isFileImporterPresented,
                    allowedContentTypes: supportedVideoTypes,
                    allowsMultipleSelection: true
                ) { result in
                    fileImportTaskCoordinator.start {
                        await handleFileSelection(result: result)
                    }
                }
                .task {
                    await startProgressUpdates()
#if DEBUG
                    await importUITestFixtureIfRequested()
#endif
                }
#if DEBUG
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                    guard ProcessInfo.processInfo.environment["AMC_UI_TEST_SESSION"] == "1" else { return }
                    try? FileManager.default.removeItem(at: UITestFixtureConfiguration.directory)
                }
#endif
                .onDisappear {
                    fileImportTaskCoordinator.cancelAll()
                }
                .onAppear {
                    LastSessionStore.shared.snapshotProvider = { currentLastSessionSnapshot() }
                    setupScheduledDownloads()
                    applyWatchFolderLaunchActivationIfNeeded()
                    // Replay any App Intent request that arrived before this
                    // window's notification receivers were ready (cold launch).
                    PendingAppIntentRequests.shared.drain()
                }
                .toolbar {
                    conversionToolbar
                }
                .background(LiquidGlassToolbarConfigurator())
                .overlay(alignment: .bottomLeading) {
                    HistoryCornerButtons(
                        showHistoryButton: encodeHistoryEnabled || !historyStore.allRecords.isEmpty,
                        lastSessionCount: lastSessionStore.pending?.itemCount ?? 0,
                        onShowHistory: { showEncodeHistory = true },
                        onShowLastSession: { showLastSession = true }
                    )
                    .padding(.leading, 12)
                    .padding(.bottom, 12)
                }

            if isAnyConversionActive {
                OverallProgressView(
                    progress: computedOverallProgress,
                    currentFileName: currentConvertingItem?.name,
                    completedCount: completedFileCount,
                    totalCount: totalActiveFileCount,
                    currentFileETA: currentConvertingItem?.eta
                )
                // The Dock badge mirrors this bar so the two never disagree,
                // and it goes away together with the bar.
                .onChange(of: computedOverallProgress, initial: true) { _, progress in
                    dockProgressUpdater.updateProgress(progress)
                }
                .onDisappear { dockProgressUpdater.reset() }
            }
        }
        .overlay {
            if showURLInputOverlay {
                URLInputOverlay(
                    isPresented: $showURLInputOverlay,
                    onSubmit: { urlString, liveFromStart, audioOnly, section in
                        handleURLDownload(urlString, liveFromStart: liveFromStart, audioOnly: audioOnly, section: section)
                    },
                    onSchedule: { urlString, scheduledDate, liveFromStart, audioOnly, section in
                        // Scheduling for playlists isn't supported yet — submit() in
                        // URLInputOverlay routes the playlist case through onSubmitPlaylist instead.
                        handleScheduledDownload(urlString, at: scheduledDate, liveFromStart: liveFromStart, audioOnly: audioOnly, section: section)
                    },
                    onSubmitPlaylist: { entries, audioOnly in
                        handlePlaylistDownload(entries, audioOnly: audioOnly)
                    }
                )
            }
        }
        .overlay {
            if showLastSession, let snapshot = lastSessionStore.pending {
                LastSessionOverlay(
                    isPresented: $showLastSession,
                    snapshot: snapshot,
                    onRestore: { ids, resolved in restoreLastSession(selectedIDs: ids, resolved: resolved) },
                    onDiscard: { lastSessionStore.discardPending() }
                )
            }
        }
        .overlay {
            if showEncodeHistory {
                EncodeHistoryOverlay(isPresented: $showEncodeHistory) { records, resolved in
                    requeueHistoryRecords(records, resolved: resolved)
                }
            }
        }
        .sheet(isPresented: $showPresetQuickSelect) {
            PresetQuickSelectOverlay(
                isPresented: $showPresetQuickSelect,
                presets: visiblePresets,
                currentPreset: selectedPreset,
                displayName: { displayName(for: $0) },
                onSelect: { preset in
                    applyPresetChange(preset)
                }
            )
        }
        .alert("yt-dlp Not Available", isPresented: $showYTDLPNotConfiguredAlert) {
            Button("Open Settings") {
                openSettings()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("To download videos from URLs, you need yt-dlp. Install with Homebrew (brew install yt-dlp) or configure a custom path in Settings > Downloads.")
        }
    }

    /// Opens the URL download overlay, but only if yt-dlp is configured.
    /// If not, shows the not-available alert instead — avoids the dead-end
    /// where a user types a URL into the overlay and only then learns yt-dlp
    /// isn't installed.
    private func openURLInputOverlay() {
        Task {
            if await DownloadManager.shared.isYTDLPConfigured() {
                showURLInputOverlay = true
            } else {
                showYTDLPNotConfiguredAlert = true
            }
        }
    }

    /// Handles URL download from the overlay
    private func handleURLDownload(_ urlString: String, liveFromStart: Bool, audioOnly: Bool, section: DownloadSection? = nil) {
        Task {
            // Check if yt-dlp is configured
            guard await DownloadManager.shared.isYTDLPConfigured() else {
                showYTDLPNotConfiguredAlert = true
                return
            }

            await DownloadManager.shared.startDownload(
                url: urlString,
                items: $droppedFiles,
                outputFolder: downloadFolderURL,
                liveFromStart: liveFromStart,
                audioOnly: audioOnly,
                section: section
            )
        }
    }

    /// Handles the playlist entries picked in the URL overlay
    private func handlePlaylistDownload(_ entries: [YTDLPPlaylistEntry], audioOnly: Bool) {
        Task {
            guard await DownloadManager.shared.isYTDLPConfigured() else {
                showYTDLPNotConfiguredAlert = true
                return
            }

            // The manager owns the sequential batch so rows can cancel it.
            DownloadManager.shared.startPlaylistDownload(
                entries: entries,
                items: $droppedFiles,
                outputFolder: downloadFolderURL,
                audioOnly: audioOnly
            )
        }
    }

    /// Handles scheduling a download for later
    private func handleScheduledDownload(_ urlString: String, at date: Date, liveFromStart: Bool, audioOnly: Bool, section: DownloadSection? = nil) {
        Task {
            await DownloadManager.shared.scheduleDownload(
                url: urlString,
                at: date,
                items: $droppedFiles,
                outputFolder: downloadFolderURL,
                liveFromStart: liveFromStart,
                audioOnly: audioOnly,
                section: section
            )
        }
    }

    /// Sets up the download manager references for scheduled downloads
    private func setupScheduledDownloads() {
        // Store references in DownloadManager so scheduled downloads can access them
        DownloadManager.shared.videoItems = $droppedFiles
        DownloadManager.shared.outputFolder = downloadFolderURL

        // Store references in UploadManager for upload functionality
        UploadManager.shared.videoItems = $droppedFiles

        // Set up auto-encode callback for downloads
        DownloadManager.shared.onAutoEncode = { [self] _ in
            Task { @MainActor in
                // Only start if not already converting
                if !isAnyConversionActive {
                    await startConversion()
                }
            }
        }

        // Re-add any scheduled downloads that were persisted from a previous launch.
        DownloadManager.shared.restoreScheduledDownloads(
            items: $droppedFiles,
            outputFolder: downloadFolderURL
        )
    }

    @ViewBuilder
    private var updateNotificationOverlay: some View {
        if showUpdateNotification {
            UpdateNotificationView(
                latestVersion: updateChecker.latestVersion,
                installSource: InstallSource.current,
                onReleaseNotes: {
                    updateChecker.openReleaseNotes()
                    withAnimation {
                        showUpdateNotification = false
                    }
                },
                onDownload: {
                    updateChecker.openDownloadAsset()
                    withAnimation {
                        showUpdateNotification = false
                    }
                },
                onDismiss: {
                    withAnimation {
                        showUpdateNotification = false
                    }
                }
            )
            .transition(.move(edge: .bottom).combined(with: .opacity))
            .padding(.bottom, 20)
        }
    }

    @ViewBuilder
    private var settingsSyncNoticeOverlay: some View {
        if let notice = settingsSyncNotice {
            HStack(spacing: 8) {
                Image(systemName: "arrow.clockwise.icloud")
                Text(notice)
                    .font(.callout)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(.regularMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(.separator))
            .shadow(radius: 4, y: 2)
            .padding(.top, 12)
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    private func showSettingsSyncNotice(_ message: String) {
        settingsSyncNoticeTask?.cancel()
        withAnimation { settingsSyncNotice = message }
        settingsSyncNoticeTask = Task {
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            await MainActor.run { withAnimation { settingsSyncNotice = nil } }
        }
    }

    private func exportSettingsFromMenu() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "Aagedal Media Converter Settings.json"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try SettingsSyncService.shared.exportSnapshot(to: url)
        } catch {
            settingsImportAlertMessage = error.localizedDescription
            showSettingsImportAlert = true
        }
    }

    private func importSettingsFromMenu() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let snapshot = try SettingsSyncService.shared.importSnapshot(from: url, notify: false)
            settingsImportAlertMessage = "Imported settings from \(snapshot.deviceName) (\(snapshot.modifiedAt.formatted(date: .abbreviated, time: .shortened)))."
        } catch {
            settingsImportAlertMessage = error.localizedDescription
        }
        showSettingsImportAlert = true
    }

    private var keyboardShortcutHandler: some View {
        GlobalKeyboardShortcutHandler(
            isDisabled: anySheetOrOverlayOpen,
            onToggleWatchFolder: { watchFolderModeEnabled.toggle() },
            onSelectOutputFolder: {
                Task {
                    if let folder = await selectOutputFolder() {
                        currentOutputFolder = folder
                    }
                }
            },
            onToggleMerge: {
                if mergeClipsAvailable {
                    mergeClipsEnabled.toggle()
                }
            },
            onResetAll: {
                resetAllFiles()
            },
            onToggleConversion: handleConversionToggle,
            onShowURLInput: {
                openURLInputOverlay()
            },
            onShowCapture: {
                CaptureOverlayWindowController.shared.showCaptureOverlay()
            },
            onShowPresetQuickSelect: {
                showPresetQuickSelect = true
            },
            onSelectPresetByIndex: { index in
                guard !anySheetOrOverlayOpen else { return false }
                guard index < visiblePresets.count else { return false }
                applyPresetChange(visiblePresets[index])
                return true
            },
            onShowShortcuts: {
                // Set the tab to open before opening Settings
                UserDefaults.standard.set("shortcuts", forKey: AppConstants.settingsTabToOpenKey)
                openSettings()
            }
        )
    }

    // Helper function for folder selection
    @MainActor
    private func selectOutputFolder() async -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        
        // Set the starting directory to the current output folder if it exists
        if FileManager.default.fileExists(atPath: currentOutputFolder.path) {
            panel.directoryURL = currentOutputFolder
        }
        
        let response = await withCheckedContinuation { continuation in
            panel.begin { response in
                continuation.resume(returning: response)
            }
        }
        
        if response == .OK, let url = panel.url {
            // Ensure the directory exists
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            // Persist a writable bookmark so the folder survives across launches.
            _ = SecurityScopedBookmarkManager.shared.saveWritableBookmark(for: url)
            return url
        }
        return nil
    }

    @AppStorage("cameraCardUploadEnabled") private var cameraCardUploadEnabled = false
    @AppStorage("cameraCardConcatEnabled") private var cameraCardConcatEnabled = true
    @AppStorage("cameraCardMasterName") private var cameraCardMasterName = ""
    @AppStorage("cameraCardPreset") private var cameraCardPresetRaw = ExportPreset.streamCopy.rawValue
    @AppStorage("cameraCardAutoEncodeEnabled") private var cameraCardAutoEncodeEnabled = false

    private var cameraCardPresetBinding: Binding<ExportPreset> {
        Binding(
            get: { ExportPreset(rawValue: cameraCardPresetRaw) ?? .streamCopy },
            set: { cameraCardPresetRaw = $0.rawValue }
        )
    }
    @State private var cameraCardImportState: CameraCardImportState?
    @State private var cardMergeCompatibilityResult: ConversionManager.MergeCompatibilityResult?
    @State private var isCheckingCardCompatibility = false
    @State private var cardCompatibilityCheckTask: Task<Void, Never>?
    @State private var cardCompatibilityCheckID: UUID?
    @State private var showCardConformanceMergeDialog = false
    @State private var cardConformanceItems: [VideoItem] = []
    @State private var cardConformanceImportContext: VideoGroupImportContext?
    @State private var cardConformanceMetadata: [UUID: VideoMetadata] = [:]
    @State private var isPreparingCardDateSplit = false
    @State private var cardDateSplitPreparationTask: Task<Void, Never>?
    @State private var cardDateSplitReview: CameraCardDateSplitReviewState?

    private struct CameraCardImportState: Identifiable {
        let id = UUID()
        let folderURL: URL
        let videoURLs: [URL]
        let hasRemovableSources: Bool
    }

    private struct CameraCardDateSplitReviewState: Identifiable {
        let id = UUID()
        let urls: [URL]
        let metadata: [URL: VideoMetadata]
        let cameraMetadata: [URL: CameraMetadata]
        let timeZone: TimeZone
    }

    @MainActor
    private func handleCameraCardFolderSelection() async {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.title = "Select Camera Card or Folder"
        panel.prompt = "Select"
        panel.directoryURL = URL(fileURLWithPath: "/Volumes")

        let response = await withCheckedContinuation { continuation in
            panel.begin { response in
                continuation.resume(returning: response)
            }
        }

        guard response == .OK, let folderURL = panel.url else { return }

        let hasAccess = folderURL.startAccessingSecurityScopedResource()
        _ = SecurityScopedBookmarkManager.shared.saveBookmark(for: folderURL)

        // Scan off the main actor: the picker opens at /Volumes and lets the user
        // choose any directory (including a large external drive or deep tree), so the
        // recursive FileManager walk can take seconds. Keeping it on @MainActor would
        // freeze the UI for the duration.
        let scan = await Task.detached(priority: .userInitiated) {
            let urls = CameraCardScanner.scanForVideoFiles(in: folderURL)
            // Query actual clips while the selected folder's access is retained.
            // A copied card directory on local storage should not show an advisory.
            let hasRemovableSources = urls.contains { url in
                (try? url.resourceValues(forKeys: [.volumeIsRemovableKey]))?.volumeIsRemovable == true
            }
            return (urls: urls, hasRemovableSources: hasRemovableSources)
        }.value
        // P2 cards keep video and each audio channel in separate files; each shot
        // becomes one rewrapped file before review.
        let clipURLs = await P2CardImporter.resolveCards(in: scan.urls)

        if hasAccess { folderURL.stopAccessingSecurityScopedResource() }

        guard !clipURLs.isEmpty else { return }

        cameraCardImportState = CameraCardImportState(
            folderURL: folderURL,
            videoURLs: clipURLs,
            hasRemovableSources: scan.hasRemovableSources
        )
    }

    @MainActor
    private func performCameraCardImport() async {
        guard let state = cameraCardImportState else { return }
        cameraCardImportState = nil

        let concatEnabled = cameraCardConcatEnabled
        let uploadEnabled = cameraCardUploadEnabled
        let masterName = cameraCardMasterName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cardPreset = ExportPreset(rawValue: cameraCardPresetRaw) ?? .streamCopy
        let importContext = VideoGroupImportContext(preset: cardPreset, outputFolder: outputFolder)

        let hasAccess = state.folderURL.startAccessingSecurityScopedResource()
        defer {
            if hasAccess { state.folderURL.stopAccessingSecurityScopedResource() }
        }

        for url in state.videoURLs {
            _ = SecurityScopedBookmarkManager.shared.saveBookmark(for: url)
        }

        // Build VideoItems for the group
        var groupItems: [VideoItem] = []
        for url in state.videoURLs {
            if var item = importContext.makePlaceholder(from: url) {
                if uploadEnabled {
                    item.uploadEnabled = true
                }
                if !masterName.isEmpty {
                    let processedName = FileNameProcessor.processFileName(masterName, settings: importContext.naming.fileName)
                    if concatEnabled {
                        // For concat, only the first item needs the master name override
                        if groupItems.isEmpty {
                            item.outputFileNameOverride = processedName
                            item.outputURL = importContext.outputURL(for: item)
                        }
                    } else {
                        let sequenceName = String(format: "%@_%03d", processedName, groupItems.count + 1)
                        item.outputFileNameOverride = sequenceName
                        item.outputURL = importContext.outputURL(for: item)
                    }
                }
                groupItems.append(item)
            }
        }

        guard !groupItems.isEmpty else { return }

        let groupName = masterName.isEmpty ? state.folderURL.lastPathComponent : masterName

        var group = EncodingGroup(
            name: groupName,
            items: groupItems,
            preset: cardPreset,
            concatEnabled: concatEnabled,
            uploadEnabled: uploadEnabled
        )
        // Clips on different cards can share a name.
        group.separateClipOutputNames(preset: cardPreset)

        encodingGroups.append(group)
        queueOrder.append(group.id)

        // Load details (thumbnails, duration, metadata) in background
        let itemIDs = groupItems.map { $0.id }
        Task {
            await loadGroupItemDetails(groupID: group.id, itemIDs: itemIDs, context: importContext)
        }

        if cameraCardAutoEncodeEnabled {
            let createdGroupID = group.id
            Task { await encodeOnlyGroup(groupID: createdGroupID) }
        }
    }

    /// Runs merge compatibility check for the card import dialog in background.
    private func checkCardMergeCompatibility() {
        cancelCardMergeCompatibilityCheck()
        cardMergeCompatibilityResult = nil

        guard let state = cameraCardImportState, state.videoURLs.count >= 2 else {
            cardMergeCompatibilityResult = .insufficientItems(cameraCardImportState?.videoURLs.count ?? 0)
            return
        }

        isCheckingCardCompatibility = true
        let urls = state.videoURLs
        let folderURL = state.folderURL
        let preset = ExportPreset(rawValue: cameraCardPresetRaw) ?? .streamCopy
        let importContext = VideoGroupImportContext(preset: preset, outputFolder: outputFolder)
        let checkID = UUID()
        cardCompatibilityCheckID = checkID

        cardCompatibilityCheckTask = Task {
            let hasAccess = folderURL.startAccessingSecurityScopedResource()
            defer { if hasAccess { folderURL.stopAccessingSecurityScopedResource() } }

            var tempItems = urls.compactMap {
                importContext.makePlaceholder(from: $0)
            }
            var metadataMap: [UUID: VideoMetadata] = [:]

            do {
                let metadataByURL = try await BoundedVideoMetadataProbe.availableMetadata(for: tempItems.map(\.url))
                for index in tempItems.indices {
                    if let metadata = metadataByURL[tempItems[index].url] {
                        tempItems[index].metadata = metadata
                        metadataMap[tempItems[index].id] = metadata
                    }
                }
            } catch is CancellationError {
                return
            } catch {
                // Per-file failures are omitted by availableMetadata; no other error is expected.
            }

            guard !Task.isCancelled else { return }

            let result = ConversionManager.checkMergeCompatibility(items: tempItems, metadata: metadataMap)
            await MainActor.run {
                guard cardCompatibilityCheckID == checkID else { return }
                cardMergeCompatibilityResult = result
                isCheckingCardCompatibility = false
                cardCompatibilityCheckTask = nil
                cardCompatibilityCheckID = nil
                // Store for conformance merge dialog
                cardConformanceItems = tempItems
                cardConformanceImportContext = importContext
                cardConformanceMetadata = metadataMap
            }
        }
    }

    private func cancelCardMergeCompatibilityCheck() {
        cardCompatibilityCheckTask?.cancel()
        cardCompatibilityCheckTask = nil
        cardCompatibilityCheckID = nil
        isCheckingCardCompatibility = false
    }

    @MainActor
    private func prepareCameraCardDateSplitReview() async {
        guard let state = cameraCardImportState, !isPreparingCardDateSplit else { return }
        isPreparingCardDateSplit = true
        defer { isPreparingCardDateSplit = false }

        let hasAccess = state.folderURL.startAccessingSecurityScopedResource()
        defer { if hasAccess { state.folderURL.stopAccessingSecurityScopedResource() } }

        let metadata: [URL: VideoMetadata]
        do {
            metadata = try await BoundedVideoMetadataProbe.availableMetadata(for: state.videoURLs)
        } catch {
            // Missing probes are displayed as unknown and never approved for merge.
            metadata = [:]
        }

        var cameraMetadata: [URL: CameraMetadata] = [:]
        for url in state.videoURLs {
            guard !Task.isCancelled else { return }
            if let camera = await VideoFileUtils.fetchCameraMetadata(for: url) {
                cameraMetadata[url] = camera
            }
            // A P2 shot's recording date is in its clip metadata on the card, not in the rewrap.
            if cameraMetadata[url]?.creationDate == nil, let recorded = P2ClipRewrapper.recordingDate(forRewrap: url) {
                let camera = cameraMetadata[url] ?? .empty
                cameraMetadata[url] = CameraMetadata(
                    deviceManufacturer: camera.deviceManufacturer,
                    deviceModelName: camera.deviceModelName,
                    deviceSerialNumber: camera.deviceSerialNumber,
                    lensModelName: camera.lensModelName,
                    timeZone: camera.timeZone,
                    captureGammaEquation: camera.captureGammaEquation,
                    recordingModeType: camera.recordingModeType,
                    captureFps: camera.captureFps,
                    creationDate: recorded,
                    userDescriptiveMetadata: camera.userDescriptiveMetadata
                )
            }
        }
        guard !Task.isCancelled, cameraCardImportState?.id == state.id else { return }
        cardDateSplitReview = CameraCardDateSplitReviewState(
            urls: state.videoURLs,
            metadata: metadata,
            cameraMetadata: cameraMetadata,
            timeZone: .current
        )
    }

    @MainActor
    private func performCameraCardDateSplit(
        groups: [CameraCardRecordingGrouping.ProposedGroup]
    ) async {
        guard let state = cameraCardImportState, !groups.isEmpty,
              groups.flatMap(\.urls) == state.videoURLs else { return }
        let baseName = cameraCardMasterName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !baseName.isEmpty,
              baseName.rangeOfCharacter(from: CharacterSet(charactersIn: "/:\0")) == nil else { return }
        let preset = ExportPreset(rawValue: cameraCardPresetRaw) ?? .streamCopy
        let context = VideoGroupImportContext(preset: preset, outputFolder: outputFolder)
        let hasAccess = state.folderURL.startAccessingSecurityScopedResource()
        defer { if hasAccess { state.folderURL.stopAccessingSecurityScopedResource() } }
        let preparedItems = groups.map { $0.urls.compactMap { context.makePlaceholder(from: $0) } }
        guard groups.indices.allSatisfy({ groups[$0].urls.count == preparedItems[$0].count }) else { return }
        cameraCardImportState = nil
        cancelCardMergeCompatibilityCheck()
        for url in state.videoURLs {
            _ = SecurityScopedBookmarkManager.shared.saveBookmark(for: url)
        }

        var createdIDs: [UUID] = []

        for (index, proposed) in groups.enumerated() {
            let name = groups.count == 1 ? baseName : String(format: "%@_group%02d", baseName, index + 1)
            let canConcatenate = proposed.compatibility == .compatible && proposed.urls.count > 1
            var items = preparedItems[index]
            for itemIndex in items.indices {
                if cameraCardUploadEnabled { items[itemIndex].uploadEnabled = true }
                if !canConcatenate || itemIndex == 0 {
                    let itemName = canConcatenate ? name : String(format: "%@_%03d", name, itemIndex + 1)
                    items[itemIndex].outputFileNameOverride = FileNameProcessor.processFileName(
                        itemName, settings: context.naming.fileName
                    )
                    items[itemIndex].outputURL = context.outputURL(for: items[itemIndex])
                }
            }
            let group = EncodingGroup(
                name: name, items: items, preset: preset,
                concatEnabled: canConcatenate, uploadEnabled: cameraCardUploadEnabled
            )
            encodingGroups.append(group)
            queueOrder.append(group.id)
            createdIDs.append(group.id)
            let itemIDs = items.map(\.id)
            Task { await loadGroupItemDetails(groupID: group.id, itemIDs: itemIDs, context: context) }
        }
        if cameraCardAutoEncodeEnabled {
            Task {
                for id in createdIDs { await encodeOnlyGroup(groupID: id) }
            }
        }
    }

    @MainActor
    private func performCameraCardAutoSplit() async {
        guard let state = cameraCardImportState else { return }
        cameraCardImportState = nil

        let uploadEnabled = cameraCardUploadEnabled
        let masterName = cameraCardMasterName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cardPreset = ExportPreset(rawValue: cameraCardPresetRaw) ?? .streamCopy
        let importContext = VideoGroupImportContext(preset: cardPreset, outputFolder: outputFolder)

        let hasAccess = state.folderURL.startAccessingSecurityScopedResource()
        defer { if hasAccess { state.folderURL.stopAccessingSecurityScopedResource() } }

        for url in state.videoURLs {
            _ = SecurityScopedBookmarkManager.shared.saveBookmark(for: url)
        }

        // Build items and gather their independent metadata probes concurrently so the
        // operation has at most two 15-second probe windows regardless of card size.
        var allItems = state.videoURLs.compactMap {
            importContext.makePlaceholder(from: $0)
        }
        if uploadEnabled {
            for index in allItems.indices {
                allItems[index].uploadEnabled = true
            }
        }
        var metadataMap: [UUID: VideoMetadata] = [:]

        do {
            let metadataByURL = try await BoundedVideoMetadataProbe.availableMetadata(for: allItems.map(\.url))
            for index in allItems.indices {
                if let metadata = metadataByURL[allItems[index].url] {
                    allItems[index].metadata = metadata
                    metadataMap[allItems[index].id] = metadata
                }
            }
        } catch is CancellationError {
            return
        } catch {
            // Per-file failures are omitted by availableMetadata; no other error is expected.
        }

        guard !allItems.isEmpty else { return }

        let compatibleGroups = ConversionManager.groupByCompatibility(items: allItems, metadata: metadataMap)
        let baseName = masterName.isEmpty ? state.folderURL.lastPathComponent : masterName

        // First pass: compute a tentative name for each group from its format signature.
        // Includes height + scan type + frame rate + audio channels + video codec, since
        // codec is one of the criteria that splits clips into different groups (see
        // ConversionManager.checkMergeCompatibility) but isn't reflected in res/fps/ch.
        var tentativeNames: [String] = compatibleGroups.map { groupItems in
            guard compatibleGroups.count > 1,
                  let first = groupItems.first,
                  let meta = metadataMap[first.id] else { return baseName }
            var parts: [String] = []
            if let video = meta.primaryVideoStream, let h = video.height {
                let scanType = (video.isInterlaced == true) ? "i" : "p"
                let fr = video.frameRate?.value.map { String(Int($0.rounded())) } ?? ""
                parts.append("\(h)\(scanType)\(fr)")
            }
            if let audio = meta.audioStreams.first, let ch = audio.channels {
                parts.append("\(ch)ch")
            }
            if let codec = meta.primaryVideoStream?.codec?.lowercased(), !codec.isEmpty {
                parts.append(codec)
            }
            let suffix = parts.isEmpty ? "" : "_" + parts.joined(separator: "_")
            return "\(baseName)\(suffix)"
        }

        // Tie-breaker pass: any tentative name that appears more than once gets
        // `_g2`, `_g3`, … appended in creation order (the first occurrence keeps the
        // clean name). Catches the metadata-missing case (empty suffix collapses two
        // groups to bare baseName) and any future splitting criterion that doesn't
        // make it into the suffix above.
        let totalOccurrences = tentativeNames.reduce(into: [String: Int]()) { $0[$1, default: 0] += 1 }
        var occurrenceIndex: [String: Int] = [:]
        for idx in tentativeNames.indices {
            let name = tentativeNames[idx]
            guard (totalOccurrences[name] ?? 0) > 1 else { continue }
            let occurrence = (occurrenceIndex[name] ?? 0) + 1
            occurrenceIndex[name] = occurrence
            if occurrence > 1 {
                tentativeNames[idx] = "\(name)_g\(occurrence)"
            }
        }

        var createdGroupIDs: [UUID] = []
        for (groupIdx, groupItems) in compatibleGroups.enumerated() {
            let groupName = tentativeNames[groupIdx]

            // Apply sequential naming within each group
            var namedItems = groupItems
            for i in namedItems.indices {
                if !masterName.isEmpty {
                    let processedName = FileNameProcessor.processFileName(groupName, settings: importContext.naming.fileName)
                    if namedItems.count > 1 {
                        // Concat group — only first item gets the name override
                        if i == 0 {
                            namedItems[i].outputFileNameOverride = processedName
                            namedItems[i].outputURL = importContext.outputURL(for: namedItems[i])
                        }
                    } else {
                        namedItems[i].outputFileNameOverride = processedName
                        namedItems[i].outputURL = importContext.outputURL(for: namedItems[i])
                    }
                }
            }

            let group = EncodingGroup(
                name: groupName,
                items: namedItems,
                preset: cardPreset,
                concatEnabled: namedItems.count >= 2,
                uploadEnabled: uploadEnabled
            )

            encodingGroups.append(group)
            queueOrder.append(group.id)
            createdGroupIDs.append(group.id)

            let itemIDs = namedItems.map { $0.id }
            Task {
                await loadGroupItemDetails(groupID: group.id, itemIDs: itemIDs, context: importContext)
            }
        }

        if cameraCardAutoEncodeEnabled {
            Task {
                for gid in createdGroupIDs {
                    await encodeOnlyGroup(groupID: gid)
                }
            }
        }
    }

    @MainActor
    private func performCameraCardForceMerge(referenceItemID: UUID) async {
        guard let state = cameraCardImportState,
              let importContext = cardConformanceImportContext else { return }
        cameraCardImportState = nil

        let uploadEnabled = cameraCardUploadEnabled
        let masterName = cameraCardMasterName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cardPreset = importContext.preset

        let hasAccess = state.folderURL.startAccessingSecurityScopedResource()
        defer { if hasAccess { state.folderURL.stopAccessingSecurityScopedResource() } }

        for url in state.videoURLs {
            _ = SecurityScopedBookmarkManager.shared.saveBookmark(for: url)
        }

        // Use the items and metadata from the compatibility check
        var groupItems = cardConformanceItems
        for i in groupItems.indices {
            if uploadEnabled { groupItems[i].uploadEnabled = true }
            if !masterName.isEmpty {
                let processedName = FileNameProcessor.processFileName(masterName, settings: importContext.naming.fileName)
                if i == 0 {
                    groupItems[i].outputFileNameOverride = processedName
                    groupItems[i].outputURL = importContext.outputURL(for: groupItems[i])
                }
            }
        }

        guard !groupItems.isEmpty else { return }

        let groupName = masterName.isEmpty ? state.folderURL.lastPathComponent : masterName

        // Find the reference item ID in our items (it may have a different UUID from the temp items)
        let group = EncodingGroup(
            name: groupName,
            items: groupItems,
            preset: cardPreset,
            concatEnabled: true,
            uploadEnabled: uploadEnabled,
            conformanceMergeEnabled: true,
            conformanceReferenceItemID: referenceItemID
        )

        encodingGroups.append(group)
        queueOrder.append(group.id)

        let itemIDs = groupItems.map { $0.id }
        Task {
            await loadGroupItemDetails(groupID: group.id, itemIDs: itemIDs, context: importContext)
        }

        if cameraCardAutoEncodeEnabled {
            let createdGroupID = group.id
            Task { await encodeOnlyGroup(groupID: createdGroupID) }
        }
    }

    @MainActor
    private func addFilesToGroup(groupID: UUID) async {
        guard encodingGroups.contains(where: { $0.id == groupID }) else { return }

        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = true
        panel.allowedContentTypes = AppConstants.supportedVideoTypes.compactMap { UTType($0) }
        panel.title = "Add Files to Group"

        let response = await withCheckedContinuation { continuation in
            panel.begin { response in
                continuation.resume(returning: response)
            }
        }

        guard response == .OK, !panel.urls.isEmpty else { return }
        // P2 card files become one rewrapped file per shot. Look the group up after
        // this await: the index must not cross it.
        let urls = await P2CardImporter.resolveCards(in: panel.urls)
        guard let groupIndex = encodingGroups.firstIndex(where: { $0.id == groupID }) else { return }

        let groupPreset = encodingGroups[groupIndex].preset ?? selectedPreset
        let importContext = VideoGroupImportContext(preset: groupPreset, outputFolder: outputFolder)
        var newItemIDs: [UUID] = []

        for url in urls {
            let hasAccess = url.startAccessingSecurityScopedResource()
            _ = SecurityScopedBookmarkManager.shared.saveBookmark(for: url)
            if hasAccess { url.stopAccessingSecurityScopedResource() }

            if let item = importContext.makePlaceholder(from: url) {
                newItemIDs.append(item.id)
                encodingGroups[groupIndex].items.append(item)
            }
        }

        // Load details asynchronously for added items
        await loadGroupItemDetails(groupID: groupID, itemIDs: newItemIDs, context: importContext)
    }

    /// Appends files dropped from Finder directly onto a group header.
    /// Mirrors `addFilesToGroup(groupID:)` but skips the NSOpenPanel since the URLs
    /// are already provided by the drag session. Handles security-scoped access
    /// and skips files already present in the group or in the ungrouped queue.
    @MainActor
    private func addURLsToGroup(groupID: UUID, urls: [URL]) async {
        // Folders add the media files inside them (image sequences only go to
        // the main queue). Scan first: the group index below must not cross an await.
        let fileURLs = await FolderImportScanner.expandResolvingCards(urls).fileURLs
        guard let groupIndex = encodingGroups.firstIndex(where: { $0.id == groupID }) else { return }

        let supported = AppConstants.supportedVideoExtensions
        let groupPreset = encodingGroups[groupIndex].preset ?? selectedPreset
        let importContext = VideoGroupImportContext(preset: groupPreset, outputFolder: outputFolder)
        var newItemIDs: [UUID] = []

        // Union of everything already in the queue — drag-drop should be idempotent.
        let existingURLs: Set<URL> = {
            var urls = Set(droppedFiles.map(\.url))
            for group in encodingGroups {
                for item in group.items { urls.insert(item.url) }
            }
            return urls
        }()

        for url in fileURLs {
            guard supported.contains(url.pathExtension.lowercased()) else { continue }
            guard !existingURLs.contains(url) else { continue }

            let hadAccess = url.startAccessingSecurityScopedResource()
            _ = SecurityScopedBookmarkManager.shared.saveBookmark(for: url)
            if hadAccess { url.stopAccessingSecurityScopedResource() }

            if let item = importContext.makePlaceholder(from: url) {
                newItemIDs.append(item.id)
                // Re-lookup each iteration: earlier loads above are awaited but the
                // array is only mutated on the main actor, so the index stays valid
                // within this loop.
                encodingGroups[groupIndex].items.append(item)
            }
        }

        guard !newItemIDs.isEmpty else { return }

        if encodingGroups[groupIndex].sequentialNamingEnabled {
            encodingGroups[groupIndex].normalizeSequentialNaming()
        }

        await loadGroupItemDetails(groupID: groupID, itemIDs: newItemIDs, context: importContext)
    }

    @MainActor
    private func loadGroupItemDetails(groupID: UUID, itemIDs: [UUID], context: VideoGroupImportContext) async {
        for itemID in itemIDs {
            guard let gi = encodingGroups.firstIndex(where: { $0.id == groupID }),
                  let ii = encodingGroups[gi].items.firstIndex(where: { $0.id == itemID }) else { continue }

            let details = await context.loadDetails(for: encodingGroups[gi].items[ii])
            if let gi2 = encodingGroups.firstIndex(where: { $0.id == groupID }),
               let ii2 = encodingGroups[gi2].items.firstIndex(where: { $0.id == itemID }) {
                encodingGroups[gi2].items[ii2].apply(details: details)
                encodingGroups[gi2].items[ii2].detailsLoaded = true
            }
        }
    }

    // Handle file selection from file picker
    private func handleFileSelection(result: Result<[URL], Error>) async {
        switch result {
        case .success(let selectedURLs):
            let importPreset = selectedPreset
            let importFolder = outputFolder
            let importSettings = VideoImportSettings()
            let naming = VideoImportNamingSettings(preset: importPreset)

            // Chosen folders are searched, including subfolders, for media files
            // and image sequences; files pass through unchanged.
            for url in selectedURLs where FolderImportScanner.isImportableFolder(url) {
                _ = SecurityScopedBookmarkManager.shared.saveBookmark(for: url)
            }
            let (urls, folderSequences) = await FolderImportScanner.expandWithImageSequences(selectedURLs)
            guard !Task.isCancelled else { return }
            for config in folderSequences {
                guard !containsImageSequence(config) else { continue }
                let item = VideoFileUtils.makePlaceholderItem(
                    fromImageSequence: config,
                    outputFolder: importFolder,
                    preset: importPreset, settings: importSettings, namingSettings: naming
                )
                droppedFiles.append(item)
                queueOrder.append(item.id)
            }

            for url in urls {
                // Check for duplicates before creating placeholder
                guard !droppedFiles.contains(where: { $0.url == url }) else {
                    continue
                }

                // Check if it's a single image file that could be part of a sequence
                let ext = url.pathExtension.lowercased()
                if AppConstants.supportedImageSequenceExtensions.contains(ext) {
                    let hasAccess = url.startAccessingSecurityScopedResource()
                    defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
                    let parentDir = url.deletingLastPathComponent()
                    let parentAccess = SecurityScopedBookmarkManager.shared.startAccessing(url: parentDir)
                    defer { SecurityScopedBookmarkManager.shared.stopAccessing(parentAccess) }
                    let parentScopedURL: URL?
                    switch parentAccess {
                    case .direct(let scopedURL):
                        parentScopedURL = scopedURL
                    case .bookmark(let bookmarkedURL):
                        parentScopedURL = SecurityScopedBookmarkManager.shared.resolveBookmark(for: bookmarkedURL)
                    case .none:
                        parentScopedURL = nil
                    }
                    if let config = await ImageSequenceDetector.detectSequence(
                        fromFile: url,
                        securityScopedAccessURL: parentScopedURL,
                        detectsAssociatedAudio: parentScopedURL != nil
                    ) {
                        guard !Task.isCancelled else { return }
                        _ = SecurityScopedBookmarkManager.shared.saveBookmark(for: parentDir)
                        guard !containsImageSequence(config) else { continue }
                        let item = VideoFileUtils.makePlaceholderItem(
                            fromImageSequence: config,
                            outputFolder: importFolder,
                            preset: importPreset, settings: importSettings, namingSettings: naming
                        )
                        droppedFiles.append(item)
                        queueOrder.append(item.id)
                        continue
                    }
                    continue // Single image without sequence, skip
                }

                guard let placeholder = VideoFileUtils.makePlaceholderItem(
                    from: url,
                    outputFolder: importFolder,
                    preset: importPreset, settings: importSettings, namingSettings: naming
                ) else {
                    Self.logger.info("Skipping unsupported file: \(url.lastPathComponent, privacy: .public)")
                    continue
                }

                droppedFiles.append(placeholder)
                queueOrder.append(placeholder.id)
                // Auto-mute if VideoLoop preset is selected and setting is enabled
                if selectedPreset == .videoLoop && videoLoopDefaultMuted {
                    droppedFiles[droppedFiles.count - 1].isMuted = true
                }
                let placeholderID = placeholder.id

                // Load details asynchronously in background
                Task(priority: .utility) {
                    let details = await VideoFileUtils.loadDetails(for: url, outputFolder: importFolder, preset: importPreset, counter: placeholder.customCounterValue, namingSettings: naming)
                    await MainActor.run {
                        if let index = self.droppedFiles.firstIndex(where: { $0.id == placeholderID }) {
                            self.droppedFiles[index].apply(details: details)
                            self.droppedFiles[index].detailsLoaded = true
                        }
                    }
                }
            }

            // A convert App Intent (Spotlight/Siri phrase) opened this importer
            // with no file input; now that the user has picked files, start
            // converting. Guard on a non-empty selection so cancelling is a no-op.
            if pendingConvertAfterImport {
                pendingConvertAfterImport = false
                if !selectedURLs.isEmpty {
                    Task { await startConversionWithValidation() }
                }
            }
        case .failure(let error):
            pendingConvertAfterImport = false
            Self.logger.error("Error selecting files: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func containsImageSequence(_ config: ImageSequenceConfig) -> Bool {
        droppedFiles.contains { item in
            guard let existing = item.imageSequenceConfig else { return false }
            return existing.pattern == config.pattern
                && existing.directory.standardizedFileURL == config.directory.standardizedFileURL
        }
    }

#if DEBUG
    @MainActor
    private func importUITestFixtureIfRequested() async {
        let environment = ProcessInfo.processInfo.environment
        guard !hasHandledUITestFixtureLaunch,
              environment["AMC_UI_TEST_SESSION"] == "1" else {
            return
        }
        hasHandledUITestFixtureLaunch = true
        if environment["AMC_UI_TEST_DAMAGED_HISTORY"] == "1" {
            showURLInputOverlay = true
        }

        do {
            let directory = UITestFixtureConfiguration.directory
            // Also recover artifacts after force termination, which may bypass
            // willTerminateNotification. Ordinary app launches never touch this folder.
            if FileManager.default.fileExists(atPath: directory.path) {
                try FileManager.default.removeItem(at: directory)
            }
            if environment["AMC_UI_TEST_INSTAGRAM_PICKER"] == "1" || environment["AMC_UI_TEST_TWITTER_PICKER"] == "1"
                || environment["AMC_UI_TEST_PLAYLIST_PICKER"] == "1" {
                let tools = AppConstants.ytdlpToolsDirectory
                try FileManager.default.createDirectory(at: tools, withIntermediateDirectories: true)
                let isTwitter = environment["AMC_UI_TEST_TWITTER_PICKER"] == "1"
                let entries: [[String: Any]]
                if environment["AMC_UI_TEST_PLAYLIST_PICKER"] == "1" {
                    entries = (1...3).map { index in
                        ["title": "Playlist video \(index)", "url": "https://www.youtube.com/watch?v=video\(index)",
                         "duration": 60 + index]
                    }
                } else {
                    entries = (1...(isTwitter ? 2 : 12)).map { index in
                        ["title": "Carousel video", "playlist_index": index,
                         "formats": (isTwitter || [4, 6, 8, 10, 11].contains(index)) ? [["url": "https://example.test/video.mp4"]] : []]
                    }
                }
                let data = try JSONSerialization.data(withJSONObject: ["entries": entries])
                let json = String(decoding: data, as: UTF8.self)
                let script = "#!/bin/sh\ncase \"$*\" in\n*-J*) cat <<'JSON'\n\(json)\nJSON\n;;\n*) echo 2026.09.01;;\nesac\n"
                for (name, contents) in [("yt-dlp", script), ("deno", "#!/bin/sh\necho 'deno 2.5.0'\n")] {
                    let tool = tools.appendingPathComponent(name)
                    try contents.write(to: tool, atomically: true, encoding: .utf8)
                    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: tool.path)
                }
                showURLInputOverlay = true
                return
            }
            guard environment["AMC_UI_TEST_GENERATED_FIXTURE"] == "1" else { return }

            currentOutputFolder = directory

            let fixtureURL = try await Self.generateUITestFixture(in: directory)
            if environment["AMC_UI_TEST_CAMERA_CARD"] == "1" {
                let cardURL = directory.appendingPathComponent("Generated Camera Card", isDirectory: true)
                try FileManager.default.createDirectory(at: cardURL, withIntermediateDirectories: true)
                for name in ["C0001", "C0002"] {
                    try FileManager.default.copyItem(
                        at: fixtureURL,
                        to: cardURL.appendingPathComponent("\(name).\(fixtureURL.pathExtension)")
                    )
                }
                let scannedURLs = CameraCardScanner.scanForVideoFiles(in: cardURL)
                guard scannedURLs.count == 2 else { throw UITestFixtureError.cardScanFailed }
                cameraCardMasterName = "UI Test Card"
                cameraCardConcatEnabled = true
                cameraCardAutoEncodeEnabled = false
                cameraCardUploadEnabled = false
                cameraCardPresetRaw = ExportPreset.h264.rawValue
                cameraCardImportState = CameraCardImportState(
                    folderURL: cardURL, videoURLs: scannedURLs, hasRemovableSources: false
                )
            } else if environment["AMC_UI_TEST_STITCHING"] == "1" {
                let secondURL = directory.appendingPathComponent("ui-test-second.\(fixtureURL.pathExtension)")
                try FileManager.default.copyItem(at: fixtureURL, to: secondURL)
                let fixturePreset = ExportPreset(rawValue: environment["AMC_UI_TEST_STITCHING_PRESET"] ?? "") ?? .h264
                let context = VideoGroupImportContext(preset: fixturePreset, outputFolder: directory.path)
                var items: [VideoItem] = []
                for url in [fixtureURL, secondURL] {
                    guard var item = context.makePlaceholder(from: url) else { continue }
                    item.apply(details: await context.loadDetails(for: item))
                    item.detailsLoaded = true
                    // Different nonzero in-points exercise source changes and replay.
                    item.trimStart = items.isEmpty ? 1 : 2
                    item.trimEnd = items.isEmpty ? 3 : 4
                    items.append(item)
                }
                if environment["AMC_UI_TEST_MISSING_STITCHING_SOURCE"] == "1" {
                    // Retain imported metadata, then exercise a real decoder
                    // failure when the sequence reaches its unavailable source.
                    try FileManager.default.removeItem(at: secondURL)
                }
                let sharedGroup = environment["AMC_UI_TEST_SHARED_GROUP"] == "1"
                if sharedGroup {
                    for index in items.indices {
                        items[index].trimStart = nil
                        items[index].trimEnd = nil
                    }
                }
                let group = EncodingGroup(name: "UI Test Sequence", items: items, isExpanded: sharedGroup,
                                          preset: fixturePreset, concatEnabled: !sharedGroup)
                encodingGroups.append(group)
                queueOrder.append(group.id)
            } else {
                await handleFileSelection(result: .success([fixtureURL]))
                if environment["AMC_UI_TEST_YTDLP_FAILURE"] == "1",
                   let index = droppedFiles.firstIndex(where: { $0.url == fixtureURL }) {
                    // Keep updater UI tests local and independent of personal tools.
                    let tools = AppConstants.ytdlpToolsDirectory
                    try FileManager.default.createDirectory(at: tools, withIntermediateDirectories: true)
                    let tool = tools.appendingPathComponent("yt-dlp")
                    try "#!/bin/sh\necho 2026.09.01\n".write(to: tool, atomically: true, encoding: .utf8)
                    try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: tool.path)
                    droppedFiles[index].sourceURL = "https://example.test/video"
                    droppedFiles[index].downloadError = "Download failed: Unable to extract video data"
                    droppedFiles[index].status = .failed
                }
            }
            if environment["AMC_UI_TEST_REMOVE_FIXTURE_AFTER_IMPORT"] == "1" {
                try FileManager.default.removeItem(at: fixtureURL)
            }
        } catch {
            Self.logger.error("Unable to prepare UI test fixture: \(error.localizedDescription, privacy: .public)")
        }
    }

    nonisolated private static func generateUITestFixture(in directory: URL) async throws -> URL {
        guard let ffmpegPath = BinaryPathResolver.ffmpegPath else {
            throw UITestFixtureError.missingFFmpeg
        }

        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let container = ProcessInfo.processInfo.environment["AMC_UI_TEST_PREVIEW_CONTAINER"] == "mkv" ? "mkv" : "mp4"
        let fixtureURL = directory.appendingPathComponent("ui-test-fixture.\(container)")
        let meterTiming = ProcessInfo.processInfo.environment["AMC_UI_TEST_METER_TIMING"] == "1"
        let fixtureDuration = meterTiming || ProcessInfo.processInfo.environment["AMC_UI_TEST_REALTIME_INPUT"] == "1"
            ? 15
            : (ProcessInfo.processInfo.environment["AMC_UI_TEST_PREVIEW_CONTAINER"] != nil ? 6 : 2)
        var metadataArguments: [String] = []
        if UserDefaults.standard.bool(forKey: "AMC_UI_TEST_TEXT_METADATA") {
            metadataArguments = ["-metadata", "title=Source title", "-metadata", "artist=Source artist",
                                 "-metadata", "description=Source description\nSecond line 日本語 🎬",
                                 "-metadata", "comment=Source comment", "-metadata", "purl=https://example.com/source"]
            if container == "mp4" { metadataArguments += ["-movflags", "use_metadata_tags"] }
        }

        var fixtureAudio = UserDefaults.standard.bool(forKey: "AMC_UI_TEST_SILENCE")
            ? "aevalsrc=if(between(t\\,2\\,4)\\,0\\,0.1*sin(2*PI*440*t)):s=48000:d=\(fixtureDuration)"
            : "sine=frequency=440:sample_rate=48000:duration=\(fixtureDuration)"
        if UserDefaults.standard.bool(forKey: "AMC_UI_TEST_PEAKS") {
            fixtureAudio = "aevalsrc=if(between(t\\,1\\,2)\\,0.8\\,0.01)*sin(2*PI*440*t)|if(between(t\\,1\\,2)\\,0.08\\,0.001)*sin(2*PI*440*t):s=48000:d=\(fixtureDuration)"
        }
        if meterTiming {
            // Known independent level edges at 4, 7 and 10 seconds. Keep both
            // channels distinct so a stale/downmixed channel cannot pass.
            fixtureAudio = "aevalsrc=if(between(t\\,4\\,7)+gte(t\\,10)\\,0.4\\,0.025)*sin(2*PI*440*t)|if(between(t\\,4\\,7)+gte(t\\,10)\\,0.1\\,0.00625)*sin(2*PI*880*t):s=48000:d=\(fixtureDuration)"
        }
        let stereoPhase = !meterTiming && UserDefaults.standard.bool(forKey: "AMC_UI_TEST_PHASE")
        if stereoPhase {
            fixtureAudio = "aevalsrc=0.25*sin(2*PI*440*t)|if(lt(t\\,1)\\,1\\,-1)*0.25*sin(2*PI*440*t):s=48000:d=\(fixtureDuration)"
        }
        let groupedSilence = !meterTiming && UserDefaults.standard.bool(forKey: "AMC_UI_TEST_GROUPED_SILENCE")
        let groupedPeaks = !meterTiming && UserDefaults.standard.bool(forKey: "AMC_UI_TEST_GROUPED_PEAKS")
        if groupedPeaks {
            fixtureAudio = "aevalsrc=if(between(t\\,1\\,2)\\,0.8\\,0.01)*sin(2*PI*440*t):s=48000:d=\(fixtureDuration)"
        }
        var extraAudioInputs: [String] = []
        var extraAudioMaps: [String] = []
        if stereoPhase {
            for index in 0..<2 {
                let signal = index == 0 ? "0.25*sin(2*PI*440*t)" : "if(lt(t\\,1)\\,1\\,-1)*0.25*sin(2*PI*440*t)"
                extraAudioInputs += ["-f", "lavfi", "-i", "aevalsrc=\(signal):s=48000:d=\(fixtureDuration)"]
                extraAudioMaps += ["-map", "\(index + 2):a:0"]
            }
        } else if groupedPeaks {
            let amplitudes = [0.08, 0.04, 0.02, 0.01, 0.005]
            for (offset, amplitude) in amplitudes.enumerated() {
                let index = offset + 1
                extraAudioInputs += ["-f", "lavfi", "-i",
                    "aevalsrc=if(between(t\\,1\\,2)\\,\(amplitude)\\,0.001)*sin(2*PI*\(440 + index * 100)*t):s=48000:d=\(fixtureDuration)"]
                extraAudioMaps += ["-map", "\(index + 1):a:0"]
            }
        } else if groupedSilence {
            for index in 1..<6 {
                let start = index == 1 ? 3 : 2
                let end = index == 1 ? 5 : 4
                extraAudioInputs += ["-f", "lavfi", "-i",
                    "aevalsrc=if(between(t\\,\(start)\\,\(end))\\,0\\,0.1*sin(2*PI*\(440 + index * 100)*t)):s=48000:d=\(fixtureDuration)"]
                extraAudioMaps += ["-map", "\(index + 1):a:0"]
            }
        }
        // Camera-card review needs a pixel format to call clips compatible, and
        // the metadata reader reports none for MPEG-4 Part 2.
        let videoCodec = ProcessInfo.processInfo.environment["AMC_UI_TEST_CAMERA_CARD"] == "1"
            ? ["-c:v", "libx264", "-preset", "ultrafast"]
            : ["-c:v", "mpeg4", "-q:v", "5"]
        let fixtureVideo = "testsrc2=size=320x180:rate=24:duration=\(fixtureDuration)"
            + (meterTiming ? ",drawbox=x=0:y=0:w=80:h=60:color=white:t=fill:enable='between(t,4,7)+gte(t,10)'" : "")
        let request = SubprocessRequest(
            executableURL: URL(fileURLWithPath: ffmpegPath),
            arguments: [
                "-nostdin", "-hide_banner", "-loglevel", "error", "-y",
                "-f", "lavfi", "-i", fixtureVideo,
                "-f", "lavfi", "-i", fixtureAudio,
            ] + extraAudioInputs + [
                "-map", "0:v:0", "-map", "1:a:0",
            ] + extraAudioMaps + [
            ] + videoCodec + [
                "-g", "12", "-pix_fmt", "yuv420p",
                "-c:a", (groupedSilence || groupedPeaks || stereoPhase) ? "flac" : "aac", "-shortest",
            ] + metadataArguments + [fixtureURL.path],
            timeout: .seconds(30),
            standardOutputCaptureLimit: 0,
            standardErrorCaptureLimit: 8 * 1024,
            sensitiveValues: [directory.path, fixtureURL.path]
        )
        let result = try await SubprocessRunner().run(request)
        guard result.succeeded,
              FileManager.default.fileExists(atPath: fixtureURL.path) else {
            Logger(subsystem: "com.aagedal.MediaConverter", category: "UITestFixture").error("UI test fixture FFmpeg diagnostic: \(request.redactedDiagnostic(result.standardErrorText), privacy: .public)")
            throw UITestFixtureError.generationFailed(result.terminationStatus)
        }
        return fixtureURL
    }

    private enum UITestFixtureError: LocalizedError {
        case missingFFmpeg
        case generationFailed(Int32)
        case cardScanFailed

        var errorDescription: String? {
            switch self {
            case .missingFFmpeg:
                return "The bundled FFmpeg executable could not be resolved."
            case .generationFailed(let status):
                return "FFmpeg exited with status \(status)."
            case .cardScanFailed:
                return "The generated camera card did not contain two scanned clips."
            }
        }
    }
#endif

    private func startProgressUpdates() async {
        progressTask?.cancel()
        progressTask = Task {
            for await progress in await ConversionManager.shared.progressUpdates() {
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    overallProgress = progress
                }
            }
        }
    }

    /// Mirrors shared-service work into the existing visible queue. The service
    /// remains authoritative: rows only project its state and cancellation is
    /// routed back by stable job identity.
    @MainActor
    private func synchronizeApplicationJobs(_ records: [ApplicationJobRecord]) async {
        activeApplicationJobIDs = Set(records.lazy.filter { !$0.state.isTerminal }.map(\.id))
        activeApplicationJobSourceURLs = Set(records.filter { !$0.state.isTerminal }.flatMap { $0.request.sourceURLs })
        let visibleRecords = records.filter { record in
            guard !dismissedApplicationJobIDs.contains(record.id) else { return false }
            return !record.state.isTerminal || record.updatedAt >= applicationJobVisibilityStart
        }

        let visibleIDs = Set(visibleRecords.map(\.id))
        synchronizedApplicationJobs = synchronizedApplicationJobs.filter { visibleIDs.contains($0.key) }
        applicationJobPlannedOutputs = applicationJobPlannedOutputs.filter { visibleIDs.contains($0.key) }

        // Resolve missing immutable plans before indexing rows. No row index
        // survives a suspension or concurrent user edit.
        for record in visibleRecords where applicationJobPlannedOutputs[record.id] == nil {
            if let outputs = try? await ApplicationJobService.shared.plannedOutputURLs(for: record.id) {
                applicationJobPlannedOutputs[record.id] = outputs
            }
        }
        guard !Task.isCancelled else { return }
        let rowsByID = applicationQueueLocations()
        var rowsByJob: [ApplicationJobID: [Int: ApplicationQueueLocation]] = [:]
        for location in rowsByID.values {
            let item = applicationQueueItem(at: location)
            if let jobID = item.applicationJobID, let sourceIndex = item.applicationJobSourceIndex {
                rowsByJob[jobID, default: [:]][sourceIndex] = location
            }
        }
        for record in visibleRecords {
            // Dismissal can occur while a missing plan is being resolved.
            guard !dismissedApplicationJobIDs.contains(record.id) else { continue }
            let plannedOutputs = applicationJobPlannedOutputs[record.id] ?? []
            let rowsBySource = rowsByJob[record.id] ?? [:]
            if synchronizedApplicationJobs[record.id] == record,
               rowsBySource.count == record.request.sourceURLs.count { continue }
            synchronizedApplicationJobs[record.id] = record
            for (sourceIndex, sourceURL) in record.request.sourceURLs.enumerated() {
                guard !dismissedApplicationJobSources.contains(ApplicationJobSourceID(jobID: record.id, sourceIndex: sourceIndex)) else { continue }
                let outputURL = record.outputURLs.indices.contains(sourceIndex)
                    ? record.outputURLs[sourceIndex]
                    : (plannedOutputs.indices.contains(sourceIndex) ? plannedOutputs[sourceIndex] : nil)

                if let itemIndex = rowsBySource[sourceIndex] {
                    applyApplicationJob(
                        record,
                        sourceIndex: sourceIndex,
                        outputURL: outputURL,
                        at: itemIndex
                    )
                    continue
                }

                // Pending submissions reserve exact row identities. Removal
                // during admission must cancel that source, never recreate it.
                if record.request.origin == .manual,
                   let itemIDs = pendingManualApplicationJobItems[record.request.requestID],
                   itemIDs.indices.contains(sourceIndex) {
                    guard let itemIndex = rowsByID[itemIDs[sourceIndex]] else {
                        dismissApplicationJobSource(record.id, sourceIndex: sourceIndex)
                        continue
                    }
                    if applicationQueueItem(at: itemIndex).applicationJobID == nil || applicationQueueItem(at: itemIndex).applicationJobID == record.id {
                        applyApplicationJob(record, sourceIndex: sourceIndex, outputURL: outputURL, at: itemIndex)
                    }
                    continue
                }

                let preset = record.request.presetID.exportPreset
                var item = VideoFileUtils.makePlaceholderItem(
                    from: sourceURL,
                    outputFolder: record.request.destinationFolderURL.path,
                    preset: preset
                ) ?? VideoItem(
                    url: sourceURL,
                    name: sourceURL.lastPathComponent,
                    size: 0,
                    duration: "--:--",
                    status: .waiting,
                    progress: 0,
                    eta: nil
                )
                applyApplicationJob(record, sourceIndex: sourceIndex, outputURL: outputURL, to: &item)
                droppedFiles.append(item)
                queueOrder.append(item.id)
                let itemID = item.id

                Task(priority: .utility) {
                    guard let sourceAccess = ApplicationFileAccessAuthorizer.live.acquire(
                        sourceURL, .read
                    ) else { return }
                    defer { sourceAccess.release() }
                    let details = await VideoFileUtils.loadDetails(
                        for: sourceURL,
                        outputFolder: record.request.destinationFolderURL.path,
                        preset: preset,
                        generateRowThumbnailIfMissing: true
                    )
                    await MainActor.run {
                        guard let index = droppedFiles.firstIndex(where: { $0.id == itemID }),
                              droppedFiles[index].applicationJobID == record.id else { return }
                        droppedFiles[index].apply(details: details)
                        droppedFiles[index].detailsLoaded = true
                        droppedFiles[index].outputURL = outputURL
                        if droppedFiles[index].status == .done {
                            droppedFiles[index].refreshOutputFileCache()
                        }
                    }
                }
            }
        }
    }

    @MainActor
    private func applicationQueueLocations() -> [UUID: ApplicationQueueLocation] {
        var result: [UUID: ApplicationQueueLocation] = [:]
        for (index, item) in droppedFiles.enumerated() { result[item.id] = .file(index) }
        for (groupIndex, group) in encodingGroups.enumerated() {
            for (itemIndex, item) in group.items.enumerated() { result[item.id] = .group(groupIndex, itemIndex) }
        }
        return result
    }

    @MainActor
    private func applicationQueueItem(at location: ApplicationQueueLocation) -> VideoItem {
        switch location {
        case .file(let index): droppedFiles[index]
        case .group(let group, let index): encodingGroups[group].items[index]
        }
    }

    @MainActor
    private func applyApplicationJob(_ record: ApplicationJobRecord, sourceIndex: Int, outputURL: URL?, at location: ApplicationQueueLocation) {
        switch location {
        case .file(let index):
            applyApplicationJob(record, sourceIndex: sourceIndex, outputURL: outputURL, to: &droppedFiles[index])
        case .group(let group, let index):
            applyApplicationJob(record, sourceIndex: sourceIndex, outputURL: outputURL, to: &encodingGroups[group].items[index])
        }
    }

    @MainActor
    private func applyApplicationJob(
        _ record: ApplicationJobRecord,
        sourceIndex: Int,
        outputURL: URL?,
        to item: inout VideoItem
    ) {
        ApplicationJobRowProjection.apply(record, sourceIndex: sourceIndex, outputURL: outputURL, to: &item)
    }
    
    /// Splits ungrouped items into consecutive runs that share an effective preset.
    private func presetRuns(_ items: [VideoItem]) -> [(preset: ExportPreset, items: [VideoItem])] {
        var runs: [(preset: ExportPreset, items: [VideoItem])] = []
        for item in items {
            let preset = effectivePreset(for: item)
            if let last = runs.indices.last, runs[last].preset == preset {
                runs[last].items.append(item)
            } else {
                runs.append((preset, [item]))
            }
        }
        return runs
    }

    @MainActor
    private func startConversion() async {
        isConverting = true
        // Initialize dock progress with 0% to show it immediately
        dockProgressUpdater.updateProgress(0.0)
        sanitizeQueueOrder()

        // Submit a representable ungrouped batch as one durable job. Mixed
        // queues admit each batch in order below, retaining the established path
        // for settings that the immutable shared contract cannot yet capture.
        let hasWaitingGroup = encodingGroups.contains {
            $0.items.contains { $0.status == .waiting }
        }
        // Rows whose source is still downloading (or queued in a playlist) have
        // placeholder URLs and are skipped; they can be encoded once downloaded.
        let orderedWaitingItems = queueOrder.compactMap { id in
            droppedFiles.first { item in
                item.id == id && item.status == .waiting && item.applicationJobID == nil
                    && !item.hasPendingDownload
            }
        }
        let waitingRuns = presetRuns(orderedWaitingItems)
        if !hasWaitingGroup,
           waitingRuns.count <= 1,
           orderedWaitingItems.count == droppedFiles.filter({
               $0.status == .waiting && $0.applicationJobID == nil && !$0.hasPendingDownload
           }).count,
           await submitManualApplicationJobIfSupported(
               items: orderedWaitingItems,
               mergeClipsEnabled: mergeClipsEnabled,
               preset: waitingRuns.first?.preset
           ) {
            isConverting = false
            return
        }

        // Convert in queue order: batch consecutive ungrouped items, then groups
        var i = 0
        while i < queueOrder.count {
            guard isConverting else { break }
            let id = queueOrder[i]

            if let groupIndex = encodingGroups.firstIndex(where: { $0.id == id }) {
                // Encoding group entry
                let group = encodingGroups[groupIndex]
                if group.items.contains(where: { $0.status == .waiting }) {
                    encodingGroups[groupIndex].separateClipOutputNames(preset: group.preset ?? selectedPreset)
                    if await submitApplicationGroupIfSupported(groupID: id, waitForCompletion: true) {
                        i += 1
                        continue
                    }
                    // Apply sequential naming if enabled
                    if group.sequentialNamingEnabled {
                        let processedName = FileNameProcessor.processFileName(group.name)
                        for itemIndex in encodingGroups[groupIndex].items.indices {
                            let sequenceName = String(format: "%@_%03d", processedName, itemIndex + 1)
                            encodingGroups[groupIndex].items[itemIndex].outputFileNameOverride = sequenceName
                        }
                    }
                    let groupPreset = group.preset ?? selectedPreset
                    // Build conformance metadata if needed
                    var conformanceMeta: [UUID: VideoMetadata]?
                    if group.conformanceMergeEnabled, group.conformanceReferenceItemID != nil {
                        var metaMap: [UUID: VideoMetadata] = [:]
                        for item in encodingGroups[groupIndex].items {
                            if let m = item.metadata { metaMap[item.id] = m }
                        }
                        conformanceMeta = metaMap
                    }

                    await ConversionManager.shared.convertGroup(
                        items: $encodingGroups[groupIndex].items,
                        outputFolder: currentOutputFolder.path,
                        preset: groupPreset,
                        concatEnabled: group.concatEnabled,
                        groupName: group.name,
                        transcriptionEnabled: group.transcriptionEnabled,
                        uploadEnabled: group.uploadEnabled,
                        analyticsEnabled: group.analyticsEnabled,
                        conformanceMergeEnabled: group.conformanceMergeEnabled,
                        conformanceReferenceItemID: group.conformanceReferenceItemID,
                        conformanceMetadata: conformanceMeta
                    )
                }
                i += 1
            } else {
                // Consecutive ungrouped items — collect IDs for this batch
                var batchIDs = Set<UUID>()
                var orderedBatchIDs: [UUID] = []
                while i < queueOrder.count && !encodingGroups.contains(where: { $0.id == queueOrder[i] }) {
                    let itemID = queueOrder[i]
                    if droppedFiles.first(where: { $0.id == itemID })?.applicationJobID == nil {
                        batchIDs.insert(itemID)
                        orderedBatchIDs.append(itemID)
                    }
                    i += 1
                }
                if droppedFiles.contains(where: { $0.status == .waiting && batchIDs.contains($0.id) }) {
                    let itemsByID = Dictionary(uniqueKeysWithValues: droppedFiles.map { ($0.id, $0) })
                    let items = orderedBatchIDs.compactMap { itemsByID[$0] }
                        .filter { $0.status == .waiting && !$0.hasPendingDownload }
                    // Items with a preset override split the batch into runs
                    // that share a preset, keeping queue order.
                    for run in presetRuns(items) {
                        guard isConverting else { break }
                        if await submitManualApplicationJobIfSupported(
                            items: run.items, mergeClipsEnabled: mergeClipsEnabled,
                            preset: run.preset, waitForCompletion: true
                        ) { continue }
                        await ConversionManager.shared.startConversion(
                            droppedFiles: $droppedFiles,
                            outputFolder: currentOutputFolder.path,
                            preset: run.preset,
                            mergeClipsEnabled: mergeClipsEnabled,
                            limitToIDs: Set(run.items.map(\.id))
                        )
                    }
                }
            }
        }

        isConverting = false
        SoundManager.shared.playSuccess()
        watchFolderCoordinator.startConversion()
    }

    /// Encodes a single item immediately (the row's encode button).
    @MainActor
    private func encodeOnlyItem(itemID: UUID) async {
        guard !isAnyConversionActive else { return }
        guard droppedFiles.contains(where: {
            $0.id == itemID && $0.status == .waiting && $0.applicationJobID == nil && !$0.hasPendingDownload
        }) else { return }
        isConverting = true
        dockProgressUpdater.updateProgress(0.0)
        let preset = droppedFiles.first(where: { $0.id == itemID })?.presetOverride ?? selectedPreset
        if let item = droppedFiles.first(where: { $0.id == itemID }),
           await submitManualApplicationJobIfSupported(items: [item], mergeClipsEnabled: false, preset: preset) {
            isConverting = false
            return
        }
        await ConversionManager.shared.startConversion(
            droppedFiles: $droppedFiles,
            outputFolder: currentOutputFolder.path,
            preset: preset,
            mergeClipsEnabled: false,
            limitToIDs: [itemID]
        )
        isConverting = false
        SoundManager.shared.playSuccess()
    }

    /// Returns true once the work was either accepted by the shared service or
    /// rejected there and made visibly failed. False means the v1 contract could
    /// not represent the rows and the caller should use the established path.
    ///
    /// Each manual queue item is submitted as its own single-source job so the
    /// per-row cancel button cancels only that item while the toolbar cancel
    /// cancels every active job in the queue.
    @MainActor
    private func submitManualApplicationJobIfSupported(
        items: [VideoItem],
        mergeClipsEnabled: Bool,
        preset: ExportPreset? = nil,
        waitForCompletion: Bool = false
    ) async -> Bool {
        let effectivePreset = preset ?? selectedPreset
        guard let requests = ManualApplicationJobBridge.makeRequests(
            items: items,
            destinationFolderURL: currentOutputFolder,
            preset: effectivePreset,
            mergeClipsEnabled: mergeClipsEnabled
        ) else {
            return false
        }

        let submissionGeneration = manualSubmissionGeneration
        for (item, request) in zip(items, requests) {
            ManualApplicationJobBridge.persistFileAccess(for: request)
            pendingManualApplicationJobItems[request.requestID] = [item.id]
        }

        var submittedJobIDs: [ApplicationJobID] = []
        for (item, request) in zip(items, requests) {
            if submissionGeneration != manualSubmissionGeneration {
                pendingManualApplicationJobItems.removeValue(forKey: request.requestID)
                if let location = applicationQueueLocations()[item.id] {
                    var cancelled = applicationQueueItem(at: location)
                    if cancelled.status == .waiting, cancelled.applicationJobID == nil {
                        cancelled.status = .cancelled
                        cancelled.progress = 0
                        switch location {
                        case .file(let index): droppedFiles[index] = cancelled
                        case .group(let group, let index): encodingGroups[group].items[index] = cancelled
                        }
                    }
                }
                continue
            }

            do {
                let acceptance = try await ApplicationJobService.shared.planAndSubmit(request)
                if submissionGeneration != manualSubmissionGeneration {
                    _ = try? await ApplicationJobService.shared.requestCancellation(acceptance.record.id)
                }
                let record = try await ApplicationJobService.shared.record(for: acceptance.record.id)
                    ?? acceptance.record
                if !record.state.isTerminal {
                    activeApplicationJobIDs.insert(record.id)
                    submittedJobIDs.append(record.id)
                }
                let outputs = try await ApplicationJobService.shared.plannedOutputURLs(for: record.id)
                let locations = applicationQueueLocations()
                if let index = locations[item.id] {
                    applyApplicationJob(
                        record,
                        sourceIndex: 0,
                        outputURL: outputs.first,
                        at: index
                    )
                } else {
                    dismissApplicationJobSource(record.id, sourceIndex: 0)
                }
                pendingManualApplicationJobItems.removeValue(forKey: request.requestID)
            } catch {
                let message = ApplicationAgentToolFailure(error: error).message
                if let location = applicationQueueLocations()[item.id] {
                    var failed = applicationQueueItem(at: location)
                    if failed.status == .waiting, failed.applicationJobID == nil {
                        failed.status = .failed
                        failed.progress = 0
                        failed.statusMessage = "Shared job submission failed"
                        failed.conversionError = message
                        failed.applicationJobOrigin = .manual
                        failed.applicationPresetID = ApplicationPresetID(exportPreset: effectivePreset)
                        switch location {
                        case .file(let index): droppedFiles[index] = failed
                        case .group(let group, let index): encodingGroups[group].items[index] = failed
                        }
                    }
                }
                pendingManualApplicationJobItems.removeValue(forKey: request.requestID)
                Self.logger.error("Shared manual submission failed: \(error.localizedDescription, privacy: .public)")
            }
        }

        if waitForCompletion, !submittedJobIDs.isEmpty {
            let pendingIDs = Set(submittedJobIDs)
            for await records in await ApplicationJobService.shared.recordUpdates() {
                let allDone = pendingIDs.allSatisfy { id in
                    records.first(where: { $0.id == id })?.state.isTerminal ?? true
                }
                if allDone { break }
            }
        }
        return true
    }

    @MainActor
    private func submitApplicationGroupIfSupported(groupID: UUID, waitForCompletion: Bool) async -> Bool {
        guard let index = encodingGroups.firstIndex(where: { $0.id == groupID }) else { return false }
        let group = encodingGroups[index]
        guard let items = ManualApplicationJobBridge.representableGroupItems(group) else { return false }
        return await submitManualApplicationJobIfSupported(
            items: items, mergeClipsEnabled: false,
            preset: group.preset ?? selectedPreset, waitForCompletion: waitForCompletion
        )
    }

    /// Encodes all waiting items in a single group immediately (the
    /// group's encode button). Mirrors `encodeOnlyItem` but routes through
    /// `convertGroup` so concat/sequential-naming/conformance settings are honoured.
    @MainActor
    private func encodeOnlyGroup(groupID: UUID) async {
        guard !isAnyConversionActive else { return }
        guard let groupIndex = encodingGroups.firstIndex(where: { $0.id == groupID }) else { return }
        guard encodingGroups[groupIndex].items.contains(where: { $0.status == .waiting }) else { return }

        isConverting = true
        dockProgressUpdater.updateProgress(0.0)

        // Two clips must not write the same file, however the group was built.
        encodingGroups[groupIndex].separateClipOutputNames(
            preset: encodingGroups[groupIndex].preset ?? selectedPreset
        )
        if await submitApplicationGroupIfSupported(groupID: groupID, waitForCompletion: false) {
            isConverting = false
            return
        }
        let group = encodingGroups[groupIndex]
        if group.sequentialNamingEnabled {
            let processedName = FileNameProcessor.processFileName(group.name)
            for itemIndex in encodingGroups[groupIndex].items.indices {
                let sequenceName = String(format: "%@_%03d", processedName, itemIndex + 1)
                encodingGroups[groupIndex].items[itemIndex].outputFileNameOverride = sequenceName
            }
        }
        let groupPreset = group.preset ?? selectedPreset
        var conformanceMeta: [UUID: VideoMetadata]?
        if group.conformanceMergeEnabled, group.conformanceReferenceItemID != nil {
            var metaMap: [UUID: VideoMetadata] = [:]
            for item in encodingGroups[groupIndex].items {
                if let m = item.metadata { metaMap[item.id] = m }
            }
            conformanceMeta = metaMap
        }

        await ConversionManager.shared.convertGroup(
            items: $encodingGroups[groupIndex].items,
            outputFolder: currentOutputFolder.path,
            preset: groupPreset,
            concatEnabled: group.concatEnabled,
            groupName: group.name,
            transcriptionEnabled: group.transcriptionEnabled,
            uploadEnabled: group.uploadEnabled,
            analyticsEnabled: group.analyticsEnabled,
            conformanceMergeEnabled: group.conformanceMergeEnabled,
            conformanceReferenceItemID: group.conformanceReferenceItemID,
            conformanceMetadata: conformanceMeta
        )

        isConverting = false
        SoundManager.shared.playSuccess()
    }

    @MainActor
    private func cancelConversion() async {
        manualSubmissionGeneration &+= 1
        let applicationJobIDs = activeApplicationJobIDs
        _ = try? await ApplicationJobService.shared.requestCancellation(applicationJobIDs)
        await ConversionManager.shared.cancelAllConversions()

        // Cancel waiting group items too (they won't be reached since isConverting is cleared)
        for gi in encodingGroups.indices {
            for ii in encodingGroups[gi].items.indices {
                if encodingGroups[gi].items[ii].status == .converting {
                    encodingGroups[gi].items[ii].status = .cancelled
                    encodingGroups[gi].items[ii].progress = 0
                }
            }
        }

        isConverting = false
        dockProgressUpdater.reset()
        watchFolderCoordinator.cancelConversion()
    }
    
    private func setPresetOverride(itemID: UUID, preset: ExportPreset?) {
        guard let index = droppedFiles.firstIndex(where: { $0.id == itemID }),
              droppedFiles[index].status == .waiting,
              droppedFiles[index].applicationJobID == nil else { return }
        let oldEffective = effectivePreset(for: droppedFiles[index])
        // Choosing the queue's own preset is the same as no override.
        droppedFiles[index].presetOverride = preset == selectedPreset ? nil : preset
        PresetManager.applyAutoMuteTransition(
            to: &droppedFiles[index], from: oldEffective, to: effectivePreset(for: droppedFiles[index]),
            videoLoopDefaultMuted: videoLoopDefaultMuted
        )
        droppedFiles[index].outputURL = expectedOutputURL(for: droppedFiles[index], preset: selectedPreset)
    }

    /// Video Loop auto-mute for a queue preset change: ungrouped rows following
    /// the queue preset (all rows while merging, which ignores overrides) and
    /// groups without their own preset.
    private func applyQueuePresetAutoMute(from oldPreset: ExportPreset, to newPreset: ExportPreset) {
        presetManager.applyAutoMuteSettings(
            to: &droppedFiles,
            oldPreset: oldPreset,
            newPreset: newPreset,
            videoLoopDefaultMuted: videoLoopDefaultMuted,
            respectingPresetOverrides: !isMergingUngroupedItems
        )
        for groupIndex in encodingGroups.indices where encodingGroups[groupIndex].preset == nil {
            presetManager.applyAutoMuteSettings(
                to: &encodingGroups[groupIndex].items,
                oldPreset: oldPreset,
                newPreset: newPreset,
                videoLoopDefaultMuted: videoLoopDefaultMuted,
                respectingPresetOverrides: false
            )
        }
    }

    private func refreshExpectedOutputURLs(for preset: ExportPreset) {
        for index in droppedFiles.indices
            where droppedFiles[index].status == .waiting && droppedFiles[index].applicationJobID == nil {
            droppedFiles[index].outputURL = expectedOutputURL(for: droppedFiles[index], preset: preset)
        }
    }

    private func displayName(for preset: ExportPreset) -> String {
        presetManager.displayName(for: preset)
    }

    /// Creates a Binding<Bool> from a Binding<UUID?> for sheet presentation.
    /// The sheet is presented when the UUID is non-nil, and dismissing sets it to nil.
    private func sheetBinding(for itemID: Binding<UUID?>) -> Binding<Bool> {
        Binding(
            get: { itemID.wrappedValue != nil },
            set: { isPresented in
                if !isPresented {
                    itemID.wrappedValue = nil
                }
            }
        )
    }

    private var isMergingUngroupedItems: Bool { mergeClipsEnabled && mergeClipsAvailable }

    /// The preset an ungrouped item encodes with. Merging needs one shared
    /// preset, so per-item overrides only apply when merge is off.
    private func effectivePreset(for item: VideoItem) -> ExportPreset {
        isMergingUngroupedItems ? selectedPreset : (item.presetOverride ?? selectedPreset)
    }

    private func expectedOutputURL(for item: VideoItem, preset queuePreset: ExportPreset) -> URL? {
        if isMergingUngroupedItems, let mergedURL = mergedOutputURL(for: queuePreset) {
            return mergedURL
        }
        let preset = item.presetOverride ?? queuePreset

        let resolvedExtension = preset.outputExtension(for: item.url)
        let outputBaseName = outputBaseName(for: item, preset: preset)
        let outputFileName = outputBaseName + "." + resolvedExtension
        return currentOutputFolder.appendingPathComponent(outputFileName)
    }

    private func mergedOutputURL(for preset: ExportPreset) -> URL? {
        guard let referenceItem = droppedFiles.first(where: { $0.status == .waiting && !$0.hasPendingDownload }) else {
            return nil
        }

        let sanitizedBaseName = FileNameProcessor.processFileName(referenceItem.url.deletingPathExtension().lastPathComponent)
        let resolvedExtension = preset.outputExtension(for: referenceItem.url)
        let suffixPart = FileNameProcessor.includePresetSuffix ? preset.fileSuffix : ""
        let outputFileName = sanitizedBaseName + suffixPart + "_merge" + "." + resolvedExtension
        return currentOutputFolder.appendingPathComponent(outputFileName)
    }

    private func outputBaseName(for item: VideoItem, preset: ExportPreset) -> String {
        FileNameProcessor.outputBaseName(
            inputURL: item.url, override: item.outputFileNameOverride,
            counter: item.customCounterValue, preset: preset,
            context: FileNameTemplateContext(
                preset: preset,
                imageSequenceFrameRate: FileNameTemplateContext.imageSequenceFrameRate(
                    for: item,
                    waveformFrameRate: preset == .imageSequence ? AudioWaveformPreferences.loadConfig().frameRate : nil
                )
            ),
            index: item.outputNameIndex
        )
    }

    private func handleOutputFileNameOverride(itemID: UUID, newName: String?) {
        let trimmed = newName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let outputFileNameOverride: String? = if trimmed.isEmpty {
            nil
        } else {
            FileNameProcessor.processFileName((trimmed as NSString).deletingPathExtension)
        }

        if let index = droppedFiles.firstIndex(where: { $0.id == itemID }) {
            droppedFiles[index].outputFileNameOverride = outputFileNameOverride
            droppedFiles[index].outputURL = expectedOutputURL(for: droppedFiles[index], preset: selectedPreset)
            return
        }

        for groupIndex in encodingGroups.indices {
            guard let itemIndex = encodingGroups[groupIndex].items.firstIndex(where: { $0.id == itemID }) else {
                continue
            }
            let groupPreset = encodingGroups[groupIndex].preset ?? selectedPreset
            encodingGroups[groupIndex].items[itemIndex].outputFileNameOverride = outputFileNameOverride
            let importContext = VideoGroupImportContext(
                preset: groupPreset,
                outputFolder: currentOutputFolder.path
            )
            encodingGroups[groupIndex].items[itemIndex].outputURL = importContext.outputURL(
                for: encodingGroups[groupIndex].items[itemIndex]
            )
            return
        }
    }

    private var toolbarPresetBinding: Binding<ExportPreset> {
        Binding(
            get: { selectedPreset },
            set: { newValue in
                let oldValue = selectedPreset
                hasUserChangedPreset = true
                selectedPreset = newValue
                refreshExpectedOutputURLs(for: newValue)

                // Defer merge evaluation to avoid modifying state during view update
                Task { @MainActor in
                    await Task.yield()
                    self.scheduleMergeCompatibilityEvaluation()
                }

                // Apply auto-mute settings via PresetManager
                applyQueuePresetAutoMute(from: oldValue, to: newValue)
            }
        )
    }

    private var conversionToolbar: some ToolbarContent {
        ConversionToolbarView(
            isConverting: isAnyConversionActive,
            canStartConversion: canStartConversion,
            hasFiles: !droppedFiles.isEmpty || !encodingGroups.isEmpty,
            watchFolderModeEnabled: $watchFolderModeEnabled,
            watchFolderPath: watchFolderPath,
            watchFolderPendingFiles: watchFolderCoordinator.pendingFiles,
            selectedPreset: toolbarPresetBinding,
            presets: visiblePresets,
            displayName: { displayName(for: $0) },
            mergeClipsEnabled: $mergeClipsEnabled,
            mergeClipsAvailable: mergeClipsAvailable,
            onToggleConversion: handleConversionToggle,
            onImport: { isFileImporterPresented = true },
            onShowDownload: { openURLInputOverlay() },
            onShowCapture: { CaptureOverlayWindowController.shared.showCaptureOverlay() },
            onResetAll: resetAllFiles,
            hasResettableItems: hasResettableItems,
            onClear: clearAllFiles,
            onShowSettings: { openSettings() }
        )
    }
    
    // MARK: - Watch Folder Management

    @MainActor
    private func addFilesFromWatchFolder(_ urls: [URL]) async {
        let importPreset = selectedPreset
        let importFolder = outputFolder
        let importSettings = VideoImportSettings()
        let naming = VideoImportNamingSettings(preset: importPreset)
        for url in urls {
            // Check if file already exists in the list
            guard !droppedFiles.contains(where: { $0.url == url }) else {
                continue
            }

            guard let placeholder = VideoFileUtils.makePlaceholderItem(
                from: url,
                outputFolder: importFolder,
                preset: importPreset, settings: importSettings, namingSettings: naming
            ) else {
                Self.logger.info("Skipping unsupported file from watch folder: \(url.lastPathComponent, privacy: .public)")
                continue
            }

            droppedFiles.append(placeholder)
            queueOrder.append(placeholder.id)
            // Auto-mute if VideoLoop preset is selected and setting is enabled
            if selectedPreset == .videoLoop && videoLoopDefaultMuted {
                droppedFiles[droppedFiles.count - 1].isMuted = true
            }
            let placeholderID = placeholder.id

            // Load details asynchronously in background
            Task(priority: .utility) {
                let details = await VideoFileUtils.loadDetails(for: url, outputFolder: importFolder, preset: importPreset, counter: placeholder.customCounterValue, namingSettings: naming)
                await MainActor.run {
                    if let index = self.droppedFiles.firstIndex(where: { $0.id == placeholderID }) {
                        self.droppedFiles[index].apply(details: details)
                        self.droppedFiles[index].detailsLoaded = true
                    }
                }
            }
        }
    }

    private func scheduleAutoEncode() {
        Task { @MainActor in
            watchFolderCoordinator.scheduleAutoEncode {
                let shouldStart = await MainActor.run { !isAnyConversionActive && canStartConversion }
                if shouldStart {
                    await evaluateMergeClipsState()
                    await startConversion()
                }
            }
        }
    }

    private func scheduleMergeCompatibilityEvaluation() {
        mergeCompatibilityScheduler.schedule {
            await evaluateMergeClipsState()
        }
    }

    @MainActor
    private func evaluateMergeClipsState() async {
        await Task.yield()

        if isAnyConversionActive {
            mergeClipsAvailable = false
            mergeClipsEnabled = false
            mergeClipsTooltip = "Cannot toggle merging while conversion is running."
            return
        }

        let result = await ConversionManager.shared.evaluateMergeCompatibility(for: droppedFiles, preset: selectedPreset)

        guard !Task.isCancelled else { return }

        switch result {
        case .compatible:
            let waitingCount = droppedFiles.filter { $0.status == .waiting }.count
            mergeClipsAvailable = true
            mergeClipsTooltip = mergeClipsEnabled ? "Clips will be merged into a single export." : "Enable to merge \(waitingCount) compatible clips into one export."
        case .cancelled:
            return
        default:
            mergeClipsAvailable = false
            mergeClipsEnabled = false
            mergeClipsTooltip = result.tooltip
        }
    }

    @MainActor
    private func promptForWatchFolderSelection() -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.prompt = "Select Watch Folder"
        panel.message = "Choose a folder to watch for new video files"
        if !watchFolderPath.isEmpty {
            panel.directoryURL = URL(fileURLWithPath: watchFolderPath)
        }
        return panel.runModal() == .OK ? panel.url : nil
    }

    private func handleConversionToggle(_ optionKeyPressed: Bool) {
        Task { @MainActor in
            if isAnyConversionActive {
                await cancelConversion()
                return
            }

            // If Option key is pressed, let user select output folder first
            if optionKeyPressed {
                if let folder = await selectOutputFolder() {
                    currentOutputFolder = folder
                }
                // Start conversion after folder selection (even if cancelled, use current folder)
                await startConversionWithValidation()
            } else {
                await startConversionWithValidation()
            }
        }
    }

    /// Validates output folder and starts conversion, prompting for folder if needed
    @MainActor
    private func startConversionWithValidation() async {
        // Check if "save next to original" is enabled
        let saveNextToOriginal = UserDefaults.standard.bool(forKey: AppConstants.saveNextToOriginalKey)

        if saveNextToOriginal {
            // For "save next to original" mode, validate access to each unique output directory
            let accessGranted = await validateSaveNextToOriginalAccess()
            if !accessGranted {
                return
            }
        } else {
            // Validate the current output folder is writable
            let isWritable = isOutputFolderWritable(currentOutputFolder)

            if !isWritable {
                // Prompt user to select a valid folder
                if let folder = await selectOutputFolder() {
                    currentOutputFolder = folder
                } else {
                    // User cancelled, don't start conversion
                    return
                }

                // Verify the newly selected folder is writable
                if !isOutputFolderWritable(currentOutputFolder) {
                    return
                }
            }
        }

        await startConversion()
    }

    /// Validates that we have write access to all output directories when "save next to original" is enabled.
    /// Prompts the user to grant access to directories we cannot write to.
    /// - Returns: true if all directories are accessible, false if user cancelled
    @MainActor
    private func validateSaveNextToOriginalAccess() async -> Bool {
        let waitingItems = droppedFiles.filter { $0.status == .waiting }
        guard !waitingItems.isEmpty else { return true }

        // Collect unique output directories
        var uniqueDirectories = Set<URL>()
        for item in waitingItems {
            if let outputFolder = VideoFileUtils.resolveOutputFolder(
                for: item.url,
                defaultOutputFolder: currentOutputFolder.path,
                preset: selectedPreset
            ) {
                uniqueDirectories.insert(URL(fileURLWithPath: outputFolder))
            }
        }

        // Check each directory for write access
        var directoriesNeedingAccess: [URL] = []
        for directory in uniqueDirectories {
            // First try: check if writable directly
            if isOutputFolderWritable(directory) {
                continue
            }

            // Second try: try to access via existing bookmark
            if SecurityScopedBookmarkManager.shared.startAccessingSecurityScopedResource(for: directory) {
                defer { SecurityScopedBookmarkManager.shared.stopAccessingSecurityScopedResource(for: directory) }
                if isOutputFolderWritable(directory) {
                    // Conversion acquires its own scope after this preflight returns.
                    continue
                }
            }

            // Third try: try parent directory bookmark (for new subdirectories)
            let parentDirectory = directory.deletingLastPathComponent()
            if SecurityScopedBookmarkManager.shared.startAccessingSecurityScopedResource(for: parentDirectory) {
                defer { SecurityScopedBookmarkManager.shared.stopAccessingSecurityScopedResource(for: parentDirectory) }
                // Try to create the directory now that we have parent access.
                do {
                    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                } catch {
                    Self.logger.error("Unable to prepare output directory: \(error.localizedDescription, privacy: .public)")
                }
                if isOutputFolderWritable(directory) {
                    // Save a bookmark for this directory too
                    _ = SecurityScopedBookmarkManager.shared.saveWritableBookmark(for: directory)
                    continue
                }
            }

            // Directory needs user access
            directoriesNeedingAccess.append(directory)
        }

        // Prompt user for access to inaccessible directories
        for directory in directoriesNeedingAccess {
            let granted = await promptForDirectoryAccess(directory)
            if !granted {
                return false
            }
        }

        return true
    }

    /// Prompts the user to grant access to a directory via NSOpenPanel
    /// - Returns: true if access was granted, false if user cancelled
    @MainActor
    private func promptForDirectoryAccess(_ directory: URL) async -> Bool {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Grant Access"
        panel.message = "Please grant access to save files in:\n\(directory.path)"

        // Try to start at the directory or its parent if it doesn't exist
        if FileManager.default.fileExists(atPath: directory.path) {
            panel.directoryURL = directory
        } else {
            panel.directoryURL = directory.deletingLastPathComponent()
        }

        let response = await withCheckedContinuation { continuation in
            panel.begin { response in
                continuation.resume(returning: response)
            }
        }

        if response == .OK, let url = panel.url {
            // User selected a folder - save a writable bookmark
            _ = SecurityScopedBookmarkManager.shared.saveWritableBookmark(for: url)

            // If user selected a parent folder, also save bookmark for the target directory
            if url != directory && directory.path.hasPrefix(url.path) {
                // Start accessing the parent, then create and bookmark the target
                if url.startAccessingSecurityScopedResource() {
                    try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                    _ = SecurityScopedBookmarkManager.shared.saveWritableBookmark(for: directory)
                    url.stopAccessingSecurityScopedResource()
                }
            }
            return true
        }
        return false
    }

    /// Checks if a folder exists and is writable
    private func isOutputFolderWritable(_ folder: URL) -> Bool {
        let fileManager = FileManager.default
        let path = folder.path

        // Check if folder exists, if not try to create it
        if !fileManager.fileExists(atPath: path) {
            do {
                try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
            } catch {
                return false
            }
        }

        // Check if writable
        return fileManager.isWritableFile(atPath: path)
    }

    @MainActor
    private func clearAllFiles() {
        guard !isAnyConversionActive else { return }

        Task { @MainActor in
            // Invalidate manager-owned mux attempts before removing their rows so a
            // completed-but-not-yet-published subtitle embed cannot replace a file late.
            await ConversionManager.shared.cancelAllSubtitleEmbeddings()
            guard !isAnyConversionActive else { return }
            clearAllFilesAfterEmbeddingCancellation()
        }
    }

    @MainActor
    private func clearAllFilesAfterEmbeddingCancellation() {
        let allItems = droppedFiles + encodingGroups.flatMap(\.items)
        dismissedApplicationJobIDs.formUnion(allItems.compactMap(\.applicationJobID))

        for item in allItems {
            if item.isDownloading {
                DownloadManager.shared.cancelDownload(itemID: item.id)
            } else if let _ = item.scheduledDownloadTime {
                DownloadManager.shared.cancelScheduledDownload(itemID: item.id)
            }
            if item.subtitleStatus.isInProgress {
                cancelSubtitleGeneration(for: item)
            }
            // Cancel in-progress preview generation (thumbnails/waveforms) to free CPU
            Task { await PreviewAssetGenerator.shared.cancelGeneration(for: item.url) }
            if let operationID = item.analyticsOperationID {
                Task { await AnalyticsService.shared.cancelAnalysis(operationID: operationID) }
            }
            if item.uploadStatus == .uploading {
                Task { await UploadManager.shared.cancelUpload(itemID: item.id) }
            }
        }

        // Note: Cache cleanup is handled by the user's cleanup policy (on app launch or manually)
        // We don't delete cache immediately when files are removed, allowing re-import to reuse cached assets
        droppedFiles.removeAll()
        encodingGroups.removeAll()
        queueOrder.removeAll()
        overallProgress = 0.0
        dockProgressUpdater.reset()
    }

    private func cancelSubtitleGeneration(for item: VideoItem) {
        switch item.subtitleMethod {
        case .ocr:
            if let operationID = item.subtitleOperationID {
                Task { await TesseractService.shared.cancelGeneration(operationID: operationID) }
            }
        case .whisper:
            if let operationID = item.subtitleOperationID {
                Task { await WhisperService.shared.cancelGeneration(operationID: operationID) }
            }
        case .nemotron:
            if let operationID = item.subtitleOperationID {
                Task { await NemotronService.shared.cancelGeneration(operationID: operationID) }
            }
        case .parakeet:
            if let operationID = item.subtitleOperationID {
                Task { await ParakeetService.shared.cancelGeneration(operationID: operationID) }
            }
        }
    }

    private func resetAllFiles(optionKeyPressed: Bool = false) {
        guard !isAnyConversionActive else { return }

        // Determine whether to clear settings based on preference and Option key
        let resetClearsSettings = UserDefaults.standard.bool(forKey: AppConstants.resetClearsSettingsKey)
        let shouldClearSettings = optionKeyPressed ? !resetClearsSettings : resetClearsSettings

        var didReset = false
        for index in droppedFiles.indices
            where droppedFiles[index].status != .waiting {
            if let operationID = droppedFiles[index].analyticsOperationID {
                Task { await AnalyticsService.shared.cancelAnalysis(operationID: operationID) }
            }
            if let source = ApplicationJobRowProjection.releaseTerminalOwnership(of: &droppedFiles[index]) {
                dismissedApplicationJobSources.insert(source)
            }
            droppedFiles[index].resetConversionState()
            droppedFiles[index].outputURL = expectedOutputURL(for: droppedFiles[index], preset: selectedPreset)
            if shouldClearSettings {
                droppedFiles[index].clearUserSettings()
                droppedFiles[index].outputURL = expectedOutputURL(for: droppedFiles[index], preset: selectedPreset)
            }
            didReset = true
        }

        // Reset group items too
        for gi in encodingGroups.indices {
            for ii in encodingGroups[gi].items.indices where encodingGroups[gi].items[ii].status != .waiting {
                if let operationID = encodingGroups[gi].items[ii].analyticsOperationID {
                    Task { await AnalyticsService.shared.cancelAnalysis(operationID: operationID) }
                }
                if let source = ApplicationJobRowProjection.releaseTerminalOwnership(of: &encodingGroups[gi].items[ii]) {
                    dismissedApplicationJobSources.insert(source)
                }
                encodingGroups[gi].items[ii].resetConversionState()
                didReset = true
            }
        }

        if didReset {
            overallProgress = 0.0
            dockProgressUpdater.reset()
            // Defer merge evaluation to be safe
            Task { @MainActor in
                await Task.yield()
                self.scheduleMergeCompatibilityEvaluation()
            }
        }
    }

    private func applyWatchFolderLaunchActivationIfNeeded() {
        guard !hasAppliedWatchFolderLaunchActivation else { return }
        hasAppliedWatchFolderLaunchActivation = true

        let shouldActivate = watchFolderAutoActivateOnLaunch && !watchFolderPath.isEmpty

        if shouldActivate {
            if watchFolderModeEnabled {
                // State persisted as on, but the coordinator hasn't started monitoring
                // yet this launch. onChange won't fire for an unchanged value, so kick
                // the coordinator directly.
                handleWatchFolderToggle(true)
            } else {
                watchFolderModeEnabled = true
            }
        } else if watchFolderModeEnabled {
            // Auto-activate is off (or folder is gone) — don't carry stale "on" state
            // from a previous session into this launch.
            watchFolderModeEnabled = false
        }
    }

    private func handleWatchFolderToggle(_ enabled: Bool) {
        let toggleID = UUID()
        watchFolderToggleID = toggleID
        Task { @MainActor in
            guard watchFolderToggleID == toggleID else { return }
            if enabled {
                let success = await watchFolderCoordinator.enableWatchMode(
                    currentPath: watchFolderPath,
                    promptForFolder: { await promptForWatchFolderSelection() },
                    updatePath: { newPath in
                        await MainActor.run {
                            watchFolderPath = newPath
                        }
                    },
                    onNewFiles: { urls in await addFilesFromWatchFolder(urls) },
                    protectedFiles: {
                        Set(allConversionItems.map(\.url))
                            .union(allConversionItems.compactMap { $0.imageSequenceConfig?.associatedAudioURL })
                            // Outputs written into the watch folder must not be imported or trashed.
                            .union(allConversionItems.compactMap(\.outputURL))
                            .union(activeApplicationJobSourceURLs)
                    },
                    excludedFolders: {
                        // With subfolders watched, never descend into where outputs are written.
                        // An output saved next to its source shares that folder with clips still
                        // being copied (e.g. a camera card), so it is only protected per file above.
                        Set(allConversionItems.compactMap { item -> URL? in
                            guard let outputFolder = item.outputURL?.deletingLastPathComponent() else { return nil }
                            let sourceFolder = item.url.deletingLastPathComponent()
                            return outputFolder.standardizedFileURL.path == sourceFolder.standardizedFileURL.path
                                ? nil : outputFolder
                        })
                            .union(outputFolder.isEmpty ? [] : [URL(fileURLWithPath: outputFolder)])
                    }
                )

                if watchFolderToggleID == toggleID, !success {
                    watchFolderModeEnabled = false
                }
            } else {
                await watchFolderCoordinator.disableWatchMode()
            }
        }
    }
    

}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .frame(minWidth: 800, minHeight: 400)
    }
}

// MARK: - Global Keyboard Shortcut Handler

private struct GlobalKeyboardShortcutHandler: NSViewRepresentable {
    var isDisabled: Bool
    var onToggleWatchFolder: () -> Void
    var onSelectOutputFolder: () -> Void
    var onToggleMerge: () -> Void
    var onResetAll: () -> Void
    var onToggleConversion: (_ optionKeyPressed: Bool) -> Void
    var onShowURLInput: () -> Void
    var onShowCapture: () -> Void
    var onShowPresetQuickSelect: () -> Void
    var onSelectPresetByIndex: (Int) -> Bool
    var onShowShortcuts: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(
            isDisabled: isDisabled,
            onToggleWatchFolder: onToggleWatchFolder,
            onSelectOutputFolder: onSelectOutputFolder,
            onToggleMerge: onToggleMerge,
            onResetAll: onResetAll,
            onToggleConversion: onToggleConversion,
            onShowURLInput: onShowURLInput,
            onShowCapture: onShowCapture,
            onShowPresetQuickSelect: onShowPresetQuickSelect,
            onSelectPresetByIndex: onSelectPresetByIndex,
            onShowShortcuts: onShowShortcuts
        )
    }
    
    func makeNSView(context: Context) -> NSView {
        context.coordinator.install()
        let view = NSView(frame: .zero)
        view.isHidden = true
        context.coordinator.hostView = view
        return view
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.isDisabled = isDisabled
        context.coordinator.onToggleWatchFolder = onToggleWatchFolder
        context.coordinator.onSelectOutputFolder = onSelectOutputFolder
        context.coordinator.onToggleMerge = onToggleMerge
        context.coordinator.onResetAll = onResetAll
        context.coordinator.onToggleConversion = onToggleConversion
        context.coordinator.onShowURLInput = onShowURLInput
        context.coordinator.onShowCapture = onShowCapture
        context.coordinator.onShowPresetQuickSelect = onShowPresetQuickSelect
        context.coordinator.onSelectPresetByIndex = onSelectPresetByIndex
        context.coordinator.onShowShortcuts = onShowShortcuts
    }
    
    static func dismantleNSView(_ nsView: NSView, coordinator: Coordinator) {
        coordinator.teardown()
    }
    
    final class Coordinator {
        var isDisabled: Bool
        var onToggleWatchFolder: () -> Void
        var onSelectOutputFolder: () -> Void
        var onToggleMerge: () -> Void
        var onResetAll: () -> Void
        var onToggleConversion: (_ optionKeyPressed: Bool) -> Void
        var onShowURLInput: () -> Void
        var onShowCapture: () -> Void
        var onShowPresetQuickSelect: () -> Void
        var onSelectPresetByIndex: (Int) -> Bool
        var onShowShortcuts: () -> Void
        weak var hostView: NSView?
        private var monitor: Any?

        init(
            isDisabled: Bool,
            onToggleWatchFolder: @escaping () -> Void,
            onSelectOutputFolder: @escaping () -> Void,
            onToggleMerge: @escaping () -> Void,
            onResetAll: @escaping () -> Void,
            onToggleConversion: @escaping (_ optionKeyPressed: Bool) -> Void,
            onShowURLInput: @escaping () -> Void,
            onShowCapture: @escaping () -> Void,
            onShowPresetQuickSelect: @escaping () -> Void,
            onSelectPresetByIndex: @escaping (Int) -> Bool,
            onShowShortcuts: @escaping () -> Void
        ) {
            self.isDisabled = isDisabled
            self.onToggleWatchFolder = onToggleWatchFolder
            self.onSelectOutputFolder = onSelectOutputFolder
            self.onToggleMerge = onToggleMerge
            self.onResetAll = onResetAll
            self.onToggleConversion = onToggleConversion
            self.onShowURLInput = onShowURLInput
            self.onShowCapture = onShowCapture
            self.onShowPresetQuickSelect = onShowPresetQuickSelect
            self.onSelectPresetByIndex = onSelectPresetByIndex
            self.onShowShortcuts = onShowShortcuts
        }
        
        func install() {
            guard monitor == nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self else { return event }

                // Do not route main-window commands into Settings, players, sheets, or overlays.
                // Queue commands are left to the queue's own monitor, which stands aside
                // while overlays are open. Local event monitors are delivered on the main thread.
                let eventWindowNumber = event.windowNumber
                guard !self.isDisabled, let hostView = self.hostView else { return event }
                let candidates = ShortcutBinding.candidates(for: event)
                let match = MainActor.assumeIsolated { () -> ShortcutCommand? in
                    guard let window = hostView.window,
                          window.windowNumber == eventWindowNumber, window.isKeyWindow, window.attachedSheet == nil,
                          let found = ShortcutRegistry.shared.match(candidates, in: .main),
                          !found.command.isQueueCommand else { return nil }
                    // Focused text keeps the keys that type or edit it.
                    if window.firstResponder is NSText && !found.command.runsWhileEditingText(found.binding) { return nil }
                    return found.command
                }
                guard let command = match else { return event }

                if let index = command.presetIndex {
                    // Only consume the key when a preset was selected, so sheets still receive it.
                    return self.onSelectPresetByIndex(index) ? nil : event
                }
                guard !event.isARepeat else { return nil }
                switch command {
                case .newEncodingGroup: NotificationCenter.default.post(name: .createEncodingGroup, object: nil)
                case .importFiles: NotificationCenter.default.post(name: .showFileImporter, object: nil)
                case .importCameraCard: NotificationCenter.default.post(name: .showCameraCardImporter, object: nil)
                case .toggleWatchFolder: self.onToggleWatchFolder()
                case .selectOutputFolder: self.onSelectOutputFolder()
                case .toggleMerge: self.onToggleMerge()
                case .resetAll: self.onResetAll()
                case .toggleConversion: self.onToggleConversion(false)
                case .showURLInput: self.onShowURLInput()
                case .openCapture: self.onShowCapture()
                case .showPresetQuickSelect: self.onShowPresetQuickSelect()
                case .showShortcuts: self.onShowShortcuts()
                default: return event
                }
                return nil
            }
        }
        
        func teardown() {
            if let monitor {
                NSEvent.removeMonitor(monitor)
                self.monitor = nil
            }
        }
    }
}

// MARK: - Content View Modifiers

/// ViewModifier for all sheet presentations
private struct ContentViewSheets: ViewModifier {
    @Binding var droppedFiles: [VideoItem]
    @Binding var encodingGroups: [EncodingGroup]
    @Binding var trimSheetItemID: UUID?
    @Binding var trimWithCropSheetItemID: UUID?
    @Binding var timecodeSheetItemID: UUID?
    @Binding var audioConfigSheetItemID: UUID?
    @Binding var adjustmentsSheetItemID: UUID?
    @Binding var dcpMetadataSheetItemID: UUID?
    @Binding var imfMetadataSheetItemID: UUID?
    let selectedPreset: ExportPreset
    /// Preset a queued item encodes with (group, per-item override or queue preset).
    let presetForItem: (UUID) -> ExportPreset
    @Binding var showCaptureSheet: Bool

    func body(content: Content) -> some View {
        content
            .sheet(isPresented: sheetBinding(for: $trimSheetItemID)) {
                trimSheetContent
            }
            .sheet(isPresented: sheetBinding(for: $trimWithCropSheetItemID)) {
                trimWithCropSheetContent
            }
            .sheet(isPresented: sheetBinding(for: $timecodeSheetItemID)) {
                timecodeSheetContent
            }
            .sheet(isPresented: sheetBinding(for: $audioConfigSheetItemID)) {
                audioConfigSheetContent
            }
            .sheet(isPresented: sheetBinding(for: $adjustmentsSheetItemID)) {
                adjustmentsSheetContent
            }
            .sheet(isPresented: sheetBinding(for: $dcpMetadataSheetItemID)) {
                dcpMetadataSheetContent
            }
            .sheet(isPresented: sheetBinding(for: $imfMetadataSheetItemID)) {
                imfMetadataSheetContent
            }
            // Capture mode now uses CaptureOverlayWindowController instead of a sheet
    }

    /// Returns a SwiftUI binding into `droppedFiles` or any `encodingGroups[*].items`
    /// for the given ID. Sheets opened from the Group Editor window can target items
    /// that live inside a group, not only ungrouped singles — without this lookup the
    /// sheet renders blank because the original `droppedFiles.firstIndex` returns nil.
    private func itemBinding(id: UUID) -> Binding<VideoItem>? {
        if let idx = droppedFiles.firstIndex(where: { $0.id == id }) {
            return $droppedFiles[idx]
        }
        for gIdx in encodingGroups.indices {
            if let iIdx = encodingGroups[gIdx].items.firstIndex(where: { $0.id == id }) {
                return $encodingGroups[gIdx].items[iIdx]
            }
        }
        return nil
    }

    @ViewBuilder
    private var trimSheetContent: some View {
        if let id = trimSheetItemID, let binding = itemBinding(id: id) {
            PreviewPlayerView(item: binding)
        }
    }

    @ViewBuilder
    private var trimWithCropSheetContent: some View {
        if let id = trimWithCropSheetItemID, let binding = itemBinding(id: id) {
            PreviewPlayerView(item: binding, initialCropExpanded: true)
        }
    }

    @ViewBuilder
    private var timecodeSheetContent: some View {
        if let id = timecodeSheetItemID, let binding = itemBinding(id: id) {
            TimecodeView(item: binding)
        }
    }

    @ViewBuilder
    private var audioConfigSheetContent: some View {
        if let id = audioConfigSheetItemID, let binding = itemBinding(id: id) {
            AudioRoutingView(item: binding, preset: presetForItem(id))
        }
    }

    @ViewBuilder
    private var adjustmentsSheetContent: some View {
        if let id = adjustmentsSheetItemID, let binding = itemBinding(id: id) {
            MediaAdjustmentsView(item: binding, preset: presetForItem(id))
        }
    }

    @ViewBuilder
    private var dcpMetadataSheetContent: some View {
        if let id = dcpMetadataSheetItemID, let binding = itemBinding(id: id) {
            DCPMetadataView(item: binding)
        }
    }

    @ViewBuilder
    private var imfMetadataSheetContent: some View {
        if let id = imfMetadataSheetItemID, let binding = itemBinding(id: id) {
            IMFMetadataView(item: binding)
        }
    }

    private func sheetBinding(for itemID: Binding<UUID?>) -> Binding<Bool> {
        Binding(
            get: { itemID.wrappedValue != nil },
            set: { isPresented in
                if !isPresented {
                    itemID.wrappedValue = nil
                }
            }
        )
    }
}

/// ViewModifier for onAppear lifecycle
private struct ContentViewLifecycle: ViewModifier {
    @Binding var hasInitializedPreset: Bool
    @Binding var hasUserChangedPreset: Bool
    @Binding var selectedPreset: ExportPreset
    @Binding var currentOutputFolder: URL
    @Binding var isConverting: Bool
    let storedDefaultPresetRawValue: String
    let outputFolder: String
    let scheduleMergeCompatibilityEvaluation: () -> Void
    let refreshExpectedOutputURLs: (ExportPreset) -> Void
    let updateChecker: UpdateChecker

    func body(content: Content) -> some View {
        content
            .onAppear {
                if !hasInitializedPreset {
                    selectedPreset = ExportPreset(rawValue: storedDefaultPresetRawValue) ?? .videoLoop
                    hasInitializedPreset = true
                    hasUserChangedPreset = false
                }
                let storedFolderURL = URL(fileURLWithPath: outputFolder)
                if storedFolderURL.path != currentOutputFolder.path {
                    currentOutputFolder = storedFolderURL
                } else {
                    refreshExpectedOutputURLs(selectedPreset)
                }
                Task {
                    if !isConverting {
                        isConverting = await ConversionManager.shared.isConvertingStatus()
                    }
                }
                scheduleMergeCompatibilityEvaluation()
                updateChecker.checkForUpdatesIfNeeded()
                // One-time policy notice on first launch under Sparkle. No-op
                // afterwards; no-op for Homebrew installs.
                DispatchQueue.main.async {
                    SparkleUpdater.shared.presentFirstLaunchNoticeIfNeeded()
                }
            }
    }
}

/// ViewModifier for onChange handlers
private struct ContentViewChangeHandlers: ViewModifier {
    @Binding var showUpdateNotification: Bool
    @Binding var updateNotificationTask: Task<Void, Never>?
    @Binding var selectedPreset: ExportPreset
    @Binding var hasUserChangedPreset: Bool
    @Binding var currentOutputFolder: URL
    @Binding var isFileImporterPresented: Bool
    let mergeClipsEnabled: Bool
    let watchFolderModeEnabled: Bool
    let isConverting: Bool
    let droppedFilesCount: Int
    let updateChecker: UpdateChecker
    let outputFolder: String
    let storedDefaultPresetRawValue: String
    let refreshExpectedOutputURLs: (ExportPreset) -> Void
    let scheduleMergeCompatibilityEvaluation: () -> Void
    let handleWatchFolderToggle: (Bool) -> Void
    let scheduleAutoEncode: () -> Void

    func body(content: Content) -> some View {
        content
            .onChange(of: updateChecker.updateAvailable) { _, available in
                handleUpdateAvailable(available)
            }
            .onChange(of: storedDefaultPresetRawValue) { _, newValue in
                selectedPreset = ExportPreset(rawValue: newValue) ?? .videoLoop
                hasUserChangedPreset = false
            }
            .onChange(of: outputFolder) { _, newValue in
                handleOutputFolderChange(newValue)
            }
            .onReceive(NotificationCenter.default.publisher(for: .showFileImporter)) { _ in
                isFileImporterPresented = true
            }
            .onChange(of: watchFolderModeEnabled) { _, newValue in
                handleWatchFolderToggle(newValue)
            }
            .onChange(of: mergeClipsEnabled) { _, _ in
                refreshExpectedOutputURLs(selectedPreset)
            }
            .onChange(of: isConverting) { _, _ in
                scheduleMergeCompatibilityEvaluation()
            }
            .onChange(of: droppedFilesCount) { oldCount, newCount in
                if watchFolderModeEnabled && newCount > oldCount {
                    scheduleAutoEncode()
                }
            }
    }

    private func handleUpdateAvailable(_ available: Bool) {
        if available {
            withAnimation {
                showUpdateNotification = true
            }
            updateNotificationTask?.cancel()
            updateNotificationTask = Task {
                try? await Task.sleep(nanoseconds: 10 * 1_000_000_000)
                guard !Task.isCancelled else { return }
                withAnimation {
                    showUpdateNotification = false
                }
            }
        }
    }

    private func handleOutputFolderChange(_ newValue: String) {
        let updatedFolderURL = URL(fileURLWithPath: newValue)
        if updatedFolderURL.path != currentOutputFolder.path {
            currentOutputFolder = updatedFolderURL
        } else {
            refreshExpectedOutputURLs(selectedPreset)
        }
    }
}


#if DEBUG
/// The app owns all fixture filesystem operations; the UI runner's temporary
/// directory is private to its sandbox and cannot be shared with bundled FFmpeg.
enum UITestFixtureConfiguration {
    static var directory: URL {
        FileManager.default.temporaryDirectory
            .appendingPathComponent("AagedalMediaConverterUITestFixtures", isDirectory: true)
    }

    static func configureLaunchDefaults() {
        let environment = ProcessInfo.processInfo.environment
        guard environment["AMC_UI_TEST_SESSION"] == "1" else { return }
        // Settings audits must not inspect personal upload destinations or
        // touch their Keychain credentials. A volatile fixture also prevents
        // the Upload pane's first-run path from persisting a default profile.
        let profile = UploadProfile(
            id: UUID(uuidString: "84A6535B-CE10-4DE4-AE11-ED740CA1A420")!,
            name: "UI Test Upload"
        )
        var arguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
        arguments[AppConstants.uploadProfilesKey] = try? JSONEncoder().encode([profile])
        arguments[AppConstants.uploadSelectedProfileIDKey] = profile.id.uuidString
        arguments[AppConstants.uploadProfileMigrationV2Key] = true
        if environment["AMC_UI_TEST_RESET_AGENT_ACCESS"] == "1" {
            UserDefaults.standard.set(false, forKey: AppConstants.localAgentAccessEnabledKey)
        }
        UserDefaults.standard.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain)
        if environment["AMC_UI_TEST_CLEANUP_FIXTURES"] == "1" {
            // Runs in App.init, before XCUIApplication.launch() returns.
            if FileManager.default.fileExists(atPath: directory.path) {
                do {
                    try FileManager.default.removeItem(at: directory)
                } catch {
                    Logger(subsystem: "com.aagedal.MediaConverter", category: "UITestFixture")
                        .error("Unable to clean UI test fixtures: \(error.localizedDescription, privacy: .public)")
                }
            }
            return
        }
        guard environment["AMC_UI_TEST_GENERATED_FIXTURE"] == "1" else { return }
        // Configure before any @AppStorage is constructed, so syncing the view's
        // current folder cannot write the fixture path into the saved preferences.
        arguments["outputFolder"] = directory.path
        arguments[AppConstants.screenshotDirectoryKey] = directory.path
        arguments[AppConstants.screenshot8BitFormatKey] = ScreenshotFormat.png.rawValue
        arguments[AppConstants.preferredTimecodeDisplayModeKey] = "relative"
        UserDefaults.standard.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain)
    }
}
#endif
