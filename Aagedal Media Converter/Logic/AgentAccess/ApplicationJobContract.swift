// Aagedal Media Converter
// Copyright 2026 Truls Aagedal
// SPDX-License-Identifier: GPL-3.0-or-later

import Foundation
import SwiftMediaMetadata

/// Versioned identifiers exposed at the application boundary. These values stay
/// independent of localized preset names and mutable user-facing labels.
enum ApplicationPresetID: String, CaseIterable, Codable, Sendable {
    case videoLoop = "video_loop"
    case videoLoopWithSound = "video_loop_with_sound"
    case animatedStill = "animated_still"
    case h264 = "h264"
    case hevc = "hevc"
    case av1 = "av1"
    case av2 = "av2"
    case tvHEVC = "tv_hevc"
    case tvAVCIntra = "tv_avc_intra"
    case proRes = "prores"
    case proxy = "proxy"
    case audioOnly = "audio_only"
    case streamCopy = "stream_copy"
    case imageSequence = "image_sequence"
    case dcp = "dcp"
    case imfJ2K = "imf_app_2e"
    case imfProRes = "imf_rdd_45"
    case xdcamHD422 = "xdcam_hd422"
    case dnxhr = "dnxhr"
    case cineform = "cineform"
    case vp9 = "vp9"

    var isRunnable: Bool { true }
    var usesExistingManualSharedBridge: Bool {
        switch self {
        case .h264, .hevc, .proRes, .proxy, .audioOnly, .streamCopy: true
        default: false
        }
    }

    /// These presets already have fully captured settings in the executor.
    /// Package metadata and generated-source requests still need typed capture.
    var supportsManualSharedExecution: Bool {
        switch self {
        case .dcp, .imfJ2K, .imfProRes, .imageSequence: false
        default: true
        }
    }

    var exportPreset: ExportPreset {
        switch self {
        case .videoLoop: .videoLoop
        case .videoLoopWithSound: .videoLoopWithSound
        case .animatedStill: .animatedStill
        case .h264: .h264
        case .hevc: .h265
        case .av1: .av1
        case .av2: .av2
        case .tvHEVC: .tvHEVC
        case .tvAVCIntra: .tvAVCIntra
        case .proRes: .prores
        case .proxy: .proxy
        case .audioOnly: .audioOnly
        case .streamCopy: .streamCopy
        case .imageSequence: .imageSequence
        case .dcp: .dcp
        case .imfJ2K: .imfJ2K
        case .imfProRes: .imfProRes
        case .xdcamHD422: .xdcamHD422
        case .dnxhr: .dnxhr
        case .cineform: .cineform
        case .vp9: .vp9
        }
    }

    init?(exportPreset: ExportPreset) {
        switch exportPreset {
        case .videoLoop: self = .videoLoop
        case .videoLoopWithSound: self = .videoLoopWithSound
        case .animatedStill: self = .animatedStill
        case .h264: self = .h264
        case .h265: self = .hevc
        case .av1: self = .av1
        case .av2: self = .av2
        case .tvHEVC: self = .tvHEVC
        case .tvAVCIntra: self = .tvAVCIntra
        case .prores: self = .proRes
        case .proxy: self = .proxy
        case .audioOnly: self = .audioOnly
        case .streamCopy: self = .streamCopy
        case .imageSequence: self = .imageSequence
        case .dcp: self = .dcp
        case .imfJ2K: self = .imfJ2K
        case .imfProRes: self = .imfProRes
        case .xdcamHD422: self = .xdcamHD422
        case .dnxhr: self = .dnxhr
        case .cineform: self = .cineform
        case .vp9: self = .vp9
        default: return nil
        }
    }
}

enum ApplicationJobOrigin: String, Codable, Sendable {
    case manual
    case appIntent = "app_intent"
    case localAgent = "local_agent"

    var displayName: String {
        switch self {
        case .manual: String(localized: "Manual")
        case .appIntent: String(localized: "Shortcut")
        case .localAgent: String(localized: "Agent")
        }
    }
}

/// Stable, transport-facing identifiers for the resolved settings that affect an
/// accepted conversion. They deliberately do not reuse localized UI raw values.
enum ApplicationContainerID: String, Codable, Sendable {
    case source
    case mp4
    case mov
    case mkv
    case mxf
    case webm
    case wav
    case m4a
    case flac
    case other
}

enum ApplicationVideoEncoderID: String, Codable, Sendable {
    case libx264
    case libx265
    case h264VideoToolbox = "h264_videotoolbox"
    case hevcVideoToolbox = "hevc_videotoolbox"
    case proResVideoToolbox = "prores_videotoolbox"
    case dnxhd
    case streamCopy = "stream_copy"
}

enum ApplicationVideoProfileID: String, Codable, Sendable {
    case h264High = "h264_high"
    case hevcMain10 = "hevc_main10"
    case proResProxy = "prores_proxy"
    case proResLT = "prores_lt"
    case proRes422 = "prores_422"
    case proResHQ = "prores_hq"
    case proRes4444 = "prores_4444"
    case proRes4444XQ = "prores_4444_xq"
    case dnxhrLB = "dnxhr_lb"
}

enum ApplicationAudioCodecID: String, Codable, Sendable {
    case aac
    case opus
    case pcm16 = "pcm_s16le"
    case pcm24 = "pcm_s24le"
    case pcm32 = "pcm_s32le"
    case flac
    case streamCopy = "stream_copy"
}

enum ApplicationSpecialCharacterRemovalModeID: String, Codable, Sendable {
    case off
    case loose
    case strict
}

struct ApplicationVideoSettings: Codable, Equatable, Sendable {
    let encoderID: ApplicationVideoEncoderID
    let profileID: ApplicationVideoProfileID?
    let quality: Int?
    let bitrate: String?
    let speed: String?
    let maximumHeight: Int?
}

struct ApplicationAudioSettings: Codable, Equatable, Sendable {
    let codecID: ApplicationAudioCodecID
    let bitrate: String?
}

struct ApplicationFileNameSettings: Codable, Equatable, Sendable {
    let processingEnabled: Bool
    let replaceSpaces: Bool
    let replaceScandinavianCharacters: Bool
    let specialCharacterRemovalMode: ApplicationSpecialCharacterRemovalModeID
    let includePresetSuffix: Bool
    let customTemplateEnabled: Bool
    let template: String
    let dateFormat: String
    let counterPadding: Int
    let counterStart: Int
    let presetSuffix: String

    private enum CodingKeys: String, CodingKey {
        case processingEnabled
        case replaceSpaces
        case replaceScandinavianCharacters
        case specialCharacterRemovalMode
        case includePresetSuffix
        case customTemplateEnabled
        case template
        case dateFormat
        case counterPadding
        case counterStart
        case presetSuffix
    }

    init(preset: ExportPreset, defaults: UserDefaults, counterStartOverride: Int? = nil) {
        let settings = FileNameSettings(defaults: defaults).snapshot
        let context = FileNameTemplateContext(preset: preset, defaults: defaults)
        processingEnabled = settings.isEnabled
        replaceSpaces = settings.replaceSpaces
        replaceScandinavianCharacters = settings.replaceScandinavianCharacters
        specialCharacterRemovalMode = switch settings.specialCharacterRemovalMode {
        case .off: .off
        case .loose: .loose
        case .strict: .strict
        }
        includePresetSuffix = settings.includePresetSuffix
        customTemplateEnabled = settings.customTemplateEnabled
        template = settings.template
        dateFormat = settings.dateFormat
        counterPadding = settings.counterPadding
        counterStart = counterStartOverride
            ?? defaults.object(forKey: AppConstants.customFileNameCounterValueKey) as? Int
            ?? AppConstants.defaultCustomFileNameCounterValue
        presetSuffix = context.presetSuffix
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        processingEnabled = try values.decode(Bool.self, forKey: .processingEnabled)
        replaceSpaces = try values.decode(Bool.self, forKey: .replaceSpaces)
        replaceScandinavianCharacters = try values.decode(Bool.self, forKey: .replaceScandinavianCharacters)
        specialCharacterRemovalMode = try values.decode(
            ApplicationSpecialCharacterRemovalModeID.self,
            forKey: .specialCharacterRemovalMode
        )
        includePresetSuffix = try values.decode(Bool.self, forKey: .includePresetSuffix)
        customTemplateEnabled = try values.decode(Bool.self, forKey: .customTemplateEnabled)
        template = try values.decode(String.self, forKey: .template)
        dateFormat = try values.decode(String.self, forKey: .dateFormat)
        counterPadding = try values.decode(Int.self, forKey: .counterPadding)
        counterStart = try values.decodeIfPresent(Int.self, forKey: .counterStart)
            ?? AppConstants.defaultCustomFileNameCounterValue
        presetSuffix = try values.decode(String.self, forKey: .presetSuffix)
    }

    var fileNamePreferences: FileNamePreferences {
        let removalMode: SpecialCharacterRemovalMode = switch specialCharacterRemovalMode {
        case .off: .off
        case .loose: .loose
        case .strict: .strict
        }
        return FileNamePreferences(
            isEnabled: processingEnabled,
            replaceSpaces: replaceSpaces,
            replaceScandinavianCharacters: replaceScandinavianCharacters,
            specialCharacterRemovalMode: removalMode,
            includePresetSuffix: includePresetSuffix,
            customTemplateEnabled: customTemplateEnabled,
            template: template,
            dateFormat: dateFormat,
            counterPadding: counterPadding
        )
    }
}

enum ApplicationTimecodeModeID: String, Codable, Sendable {
    case disabled
    case preserveSource = "preserve_source"
    case manual
}

struct ApplicationCommentSettings: Codable, Equatable, Sendable {
    let prefix: String
    let suffix: String
    let separator: String
    let dateFormat: String
    let dateTagPrefix: String

    init(defaults: UserDefaults) {
        let settings = CommentSettings(defaults: defaults)
        prefix = settings.prefix
        suffix = settings.suffix
        separator = settings.separator
        dateFormat = settings.dateFormat
        dateTagPrefix = settings.dateTagPrefix
    }

    fileprivate var value: CommentSettings {
        CommentSettings(
            prefix: prefix,
            suffix: suffix,
            separator: separator,
            dateFormat: dateFormat,
            dateTagPrefix: dateTagPrefix
        )
    }
}

/// Optional first-party execution defaults that are not meaningful to an MCP
/// caller but must survive a Shortcut handoff unchanged. Absence decodes as the
/// original agent behavior (no date tag and no configured timecode), preserving
/// compatibility with existing persisted schema-v1 requests.
struct ApplicationRequestExecutionSettings: Codable, Equatable, Sendable {
    let includeDateTag: Bool
    let timecodeMode: ApplicationTimecodeModeID
    let manualTimecode: String?
    let comment: ApplicationCommentSettings

    init(appIntentDefaults defaults: UserDefaults) {
        let importSettings = VideoImportSettings(defaults: defaults)
        includeDateTag = importSettings.includeDateTag
        switch importSettings.timecode?.mode {
        case .preserveSource?:
            timecodeMode = .preserveSource
            manualTimecode = nil
        case .manual(let value)?:
            timecodeMode = .manual
            manualTimecode = value
        case nil:
            timecodeMode = .disabled
            manualTimecode = nil
        }
        comment = ApplicationCommentSettings(defaults: defaults)
    }

    init(
        includeDateTag: Bool,
        timecodeConfig: TimecodeConfig?,
        defaults: UserDefaults = .standard
    ) {
        self.includeDateTag = includeDateTag
        switch timecodeConfig?.mode {
        case .preserveSource?:
            timecodeMode = .preserveSource
            manualTimecode = nil
        case .manual(let value)?:
            timecodeMode = .manual
            manualTimecode = value
        case nil:
            timecodeMode = .disabled
            manualTimecode = nil
        }
        comment = ApplicationCommentSettings(defaults: defaults)
    }

    var timecodeConfig: TimecodeConfig? {
        switch timecodeMode {
        case .disabled:
            nil
        case .preserveSource:
            TimecodeConfig(mode: .preserveSource)
        case .manual:
            manualTimecode.map { TimecodeConfig(mode: .manual($0)) }
        }
    }
}

/// Immutable per-source choices captured by first-party queue entry points.
/// This remains optional so schema-v1 agent requests and persisted jobs created
/// before per-file handoff support continue to decode with their original
/// batch-wide behavior.
struct ApplicationSourceExecutionSettings: Codable, Equatable, Sendable {
    let sourceURL: URL
    let destinationFolderURL: URL?
    let comment: String
    let metadataEditorSettings: MetadataEditorSettings?
    let includeDateTag: Bool
    let timecodeMode: ApplicationTimecodeModeID
    let manualTimecode: String?
    let trimStart: Double?
    let trimEnd: Double?
    let cropConfig: CropConfig?
    let isMuted: Bool
    let audioRoutingConfig: AudioRoutingConfig?
    let outputBaseNameOverride: String?

    init(
        sourceURL: URL,
        destinationFolderURL: URL? = nil,
        comment: String = "",
        metadataEditorSettings: MetadataEditorSettings? = nil,
        includeDateTag: Bool,
        timecodeConfig: TimecodeConfig?,
        trimStart: Double? = nil,
        trimEnd: Double? = nil,
        cropConfig: CropConfig? = nil,
        isMuted: Bool = false,
        audioRoutingConfig: AudioRoutingConfig? = nil,
        outputBaseNameOverride: String? = nil
    ) {
        self.sourceURL = sourceURL
        self.destinationFolderURL = destinationFolderURL
        self.comment = comment
        self.metadataEditorSettings = metadataEditorSettings
        self.includeDateTag = includeDateTag
        switch timecodeConfig?.mode {
        case .preserveSource?:
            timecodeMode = .preserveSource
            manualTimecode = nil
        case .manual(let value)?:
            timecodeMode = .manual
            manualTimecode = value
        case nil:
            timecodeMode = .disabled
            manualTimecode = nil
        }
        self.trimStart = trimStart
        self.trimEnd = trimEnd
        self.cropConfig = cropConfig
        self.isMuted = isMuted
        self.audioRoutingConfig = audioRoutingConfig
        self.outputBaseNameOverride = outputBaseNameOverride
    }

    fileprivate var timecodeConfig: TimecodeConfig? {
        switch timecodeMode {
        case .disabled:
            nil
        case .preserveSource:
            TimecodeConfig(mode: .preserveSource)
        case .manual:
            manualTimecode.map { TimecodeConfig(mode: .manual($0)) }
        }
    }

    fileprivate var hasVisibleAdjustment: Bool {
        !comment.isEmpty || trimStart != nil || trimEnd != nil || cropConfig?.isActive == true
            || isMuted || audioRoutingConfig != nil || outputBaseNameOverride != nil
            || destinationFolderURL != nil
    }
}

/// An immutable semantic snapshot of the mutable preferences behind a supported
/// preset. A request keeps this value through planning and execution, so a later
/// Settings change cannot silently alter already accepted work.
struct ApplicationPresetSettings: Codable, Equatable, Sendable {
    let presetID: ApplicationPresetID
    let containerID: ApplicationContainerID
    let video: ApplicationVideoSettings?
    let audio: ApplicationAudioSettings?
    let preserveMetadata: Bool
    let keepSubtitles: Bool
    let fileName: ApplicationFileNameSettings
    /// Exact immutable arguments/settings for built-in presets added after the
    /// original six-preset wire contract. Nil keeps older persisted jobs valid.
    let capturedCodec: CodecExportSettings?
    let capturedAV2: AV2Settings?
    let capturedDCP: DCPSettings?
    let capturedIMF: IMFSettings?
    let capturedImageSequence: ImageSequenceSettings?
    let fileNameContext: FileNameTemplateContext?
    let outputExtension: String?
    let outputIsDirectory: Bool?

    init(
        presetID: ApplicationPresetID,
        containerID: ApplicationContainerID,
        video: ApplicationVideoSettings?,
        audio: ApplicationAudioSettings?,
        preserveMetadata: Bool,
        keepSubtitles: Bool,
        fileName: ApplicationFileNameSettings
    ) {
        self.presetID = presetID
        self.containerID = containerID
        self.video = video
        self.audio = audio
        self.preserveMetadata = preserveMetadata
        self.keepSubtitles = keepSubtitles
        self.fileName = fileName
        capturedCodec = nil
        capturedAV2 = nil
        capturedDCP = nil
        capturedIMF = nil
        capturedImageSequence = nil
        fileNameContext = nil
        outputExtension = nil
        outputIsDirectory = nil
    }

    init(
        presetID: ApplicationPresetID,
        defaults: UserDefaults = .standard,
        counterStartOverride: Int? = nil
    ) {
        let preset = presetID.exportPreset
        self.presetID = presetID
        preserveMetadata = preset.preservesOriginalMetadata(defaults: defaults)
        keepSubtitles = preset != .streamCopy
            && preset != .audioOnly
            && defaults.bool(forKey: AppConstants.keepSubtitlesKey)
        fileName = ApplicationFileNameSettings(
            preset: preset,
            defaults: defaults,
            counterStartOverride: counterStartOverride
        )
        capturedCodec = CodecExportSettings(preset: preset, defaults: defaults)
        capturedAV2 = preset == .av2 ? AV2Settings(defaults: defaults) : nil
        capturedDCP = preset == .dcp ? DCPSettings(defaults: defaults) : nil
        capturedIMF = (preset == .imfJ2K || preset == .imfProRes)
            ? IMFSettings(defaults: defaults) : nil
        capturedImageSequence = preset == .imageSequence
            ? ImageSequenceSettings(defaults: defaults) : nil
        fileNameContext = capturedCodec?.fileNameContext ?? FileNameTemplateContext(
            preset: preset, defaults: defaults,
            av2Settings: capturedAV2, dcpSettings: capturedDCP
        )
        outputExtension = switch presetID {
        case .videoLoop, .videoLoopWithSound, .animatedStill, .av1,
             .av2, .tvHEVC, .tvAVCIntra, .xdcamHD422, .dnxhr, .cineform, .vp9:
            capturedAV2?.container.fileExtension ?? capturedCodec?.fileExtension
        case .imageSequence, .dcp, .imfJ2K, .imfProRes:
            ""
        default:
            nil
        }
        outputIsDirectory = preset == .imageSequence || preset == .dcp
            || preset == .imfJ2K || preset == .imfProRes

        switch presetID {
        case .videoLoop, .videoLoopWithSound, .animatedStill, .av1,
             .tvHEVC, .tvAVCIntra, .xdcamHD422, .dnxhr, .cineform, .vp9:
            let ext = capturedCodec?.fileExtension ?? preset.fileExtension
            containerID = ApplicationContainerID(rawValue: ext) ?? .other
            video = nil
            audio = nil
        case .av2:
            containerID = capturedAV2?.container == .mkv ? .mkv : .other
            video = nil
            audio = nil
        case .imageSequence, .dcp, .imfJ2K, .imfProRes:
            containerID = .other
            video = nil
            audio = nil
        case .h264:
            let container = Self.codecContainer(
                defaults.string(forKey: AppConstants.h264ContainerKey),
                fallback: AppConstants.defaultH264Container
            )
            let encoder = H264Encoder(
                rawValue: defaults.string(forKey: AppConstants.h264EncoderKey)
                    ?? AppConstants.defaultH264Encoder
            ) ?? .software
            let resolution = CodecResolutionLimit(
                rawValue: defaults.string(forKey: AppConstants.h264ResolutionLimitKey)
                    ?? AppConstants.defaultH264ResolutionLimit
            ) ?? .unlimited
            let audio = Self.codecAudio(
                formatRaw: defaults.string(forKey: AppConstants.h264AudioFormatKey),
                fallbackFormat: AppConstants.defaultH264AudioFormat,
                bitrateRaw: defaults.string(forKey: AppConstants.h264AudioBitrateKey),
                fallbackBitrate: AppConstants.defaultH264AudioBitrate,
                container: container
            )
            containerID = Self.containerID(container)
            video = ApplicationVideoSettings(
                encoderID: encoder == .hardware ? .h264VideoToolbox : .libx264,
                profileID: .h264High,
                quality: encoder == .software ? Self.codecQuality(
                    defaults.string(forKey: AppConstants.h264QualityKey),
                    fallback: AppConstants.defaultH264Quality
                ).crfValue : nil,
                bitrate: encoder == .hardware
                    ? defaults.string(forKey: AppConstants.h264BitrateKey) ?? AppConstants.defaultH264Bitrate
                    : nil,
                speed: encoder == .software
                    ? Self.encodingSpeed(
                        defaults.string(forKey: AppConstants.h264SpeedKey),
                        fallback: AppConstants.defaultH264Speed
                    ).ffmpegPreset
                    : nil,
                maximumHeight: resolution.maxHeight
            )
            self.audio = audio
        case .hevc:
            let container = Self.codecContainer(
                defaults.string(forKey: AppConstants.h265ContainerKey),
                fallback: AppConstants.defaultH265Container
            )
            let encoder = H265Encoder(
                rawValue: defaults.string(forKey: AppConstants.h265EncoderKey)
                    ?? AppConstants.defaultH265Encoder
            ) ?? .software
            let resolution = CodecResolutionLimit(
                rawValue: defaults.string(forKey: AppConstants.h265ResolutionLimitKey)
                    ?? AppConstants.defaultH265ResolutionLimit
            ) ?? .unlimited
            let audio = Self.codecAudio(
                formatRaw: defaults.string(forKey: AppConstants.h265AudioFormatKey),
                fallbackFormat: AppConstants.defaultH265AudioFormat,
                bitrateRaw: defaults.string(forKey: AppConstants.h265AudioBitrateKey),
                fallbackBitrate: AppConstants.defaultH265AudioBitrate,
                container: container
            )
            containerID = Self.containerID(container)
            video = ApplicationVideoSettings(
                encoderID: encoder == .hardware ? .hevcVideoToolbox : .libx265,
                profileID: .hevcMain10,
                quality: encoder == .software ? Self.codecQuality(
                    defaults.string(forKey: AppConstants.h265QualityKey),
                    fallback: AppConstants.defaultH265Quality
                ).crfValue : nil,
                bitrate: encoder == .hardware
                    ? defaults.string(forKey: AppConstants.h265BitrateKey) ?? AppConstants.defaultH265Bitrate
                    : nil,
                speed: encoder == .software
                    ? Self.encodingSpeed(
                        defaults.string(forKey: AppConstants.h265SpeedKey),
                        fallback: AppConstants.defaultH265Speed
                    ).ffmpegPreset
                    : nil,
                maximumHeight: resolution.maxHeight
            )
            self.audio = audio
        case .proRes:
            let profile = ProResProfile(
                rawValue: defaults.string(forKey: AppConstants.proResProfileKey)
                    ?? ProResProfile.standard.rawValue
            ) ?? .standard
            containerID = .mov
            video = ApplicationVideoSettings(
                encoderID: .proResVideoToolbox,
                profileID: Self.proResProfileID(profile),
                quality: nil,
                bitrate: nil,
                speed: nil,
                maximumHeight: nil
            )
            audio = ApplicationAudioSettings(codecID: .pcm24, bitrate: nil)
        case .proxy:
            let codec = ProxyCodec(
                rawValue: defaults.string(forKey: AppConstants.proxyCodecKey)
                    ?? AppConstants.defaultProxyCodec
            ) ?? .hevc
            let resolution = ProxyResolutionLimit(
                rawValue: defaults.string(forKey: AppConstants.proxyResolutionLimitKey)
                    ?? AppConstants.defaultProxyResolutionLimit
            ) ?? .r1080
            containerID = codec == .dnxhd ? .mxf : .mov
            video = ApplicationVideoSettings(
                encoderID: Self.proxyEncoderID(codec),
                profileID: Self.proxyProfileID(codec),
                quality: nil,
                bitrate: codec == .hevc ? resolution.bitrate : nil,
                speed: nil,
                maximumHeight: resolution.maxHeight
            )
            audio = ApplicationAudioSettings(codecID: .pcm24, bitrate: nil)
        case .audioOnly:
            let settings = AudioOnlySettings(defaults: defaults)
            containerID = Self.audioContainerID(settings.format)
            video = nil
            audio = Self.audioOnlySettings(settings)
        case .streamCopy:
            let container = StreamCopyContainer(
                rawValue: defaults.string(forKey: AppConstants.streamCopyContainerKey)
                    ?? AppConstants.defaultStreamCopyContainer
            ) ?? .keepCurrent
            containerID = Self.streamCopyContainerID(container)
            video = ApplicationVideoSettings(
                encoderID: .streamCopy,
                profileID: nil,
                quality: nil,
                bitrate: nil,
                speed: nil,
                maximumHeight: nil
            )
            audio = ApplicationAudioSettings(codecID: .streamCopy, bitrate: nil)
        }
    }

    private static func codecContainer(_ raw: String?, fallback: String) -> CodecContainer {
        CodecContainer(rawValue: raw ?? fallback) ?? .mp4
    }

    private static func containerID(_ container: CodecContainer) -> ApplicationContainerID {
        switch container {
        case .mp4: .mp4
        case .mov: .mov
        case .mkv: .mkv
        }
    }

    private static func codecQuality(_ raw: String?, fallback: String) -> CodecQualityLevel {
        CodecQualityLevel(rawValue: raw ?? fallback)
            ?? CodecQualityLevel(rawValue: fallback)
            ?? .good
    }

    private static func encodingSpeed(_ raw: String?, fallback: String) -> EncodingSpeed {
        EncodingSpeed(rawValue: raw ?? fallback) ?? .medium
    }

    private static func codecAudio(
        formatRaw: String?,
        fallbackFormat: String,
        bitrateRaw: String?,
        fallbackBitrate: String,
        container: CodecContainer
    ) -> ApplicationAudioSettings {
        var format = CodecAudioFormat(rawValue: formatRaw ?? fallbackFormat) ?? .aac
        if format == .opus && container != .mkv { format = .aac }
        let bitrate = AudioBitrate(rawValue: bitrateRaw ?? fallbackBitrate) ?? .k192
        return ApplicationAudioSettings(
            codecID: audioCodecID(format),
            bitrate: format.requiresBitrate ? bitrate.ffmpegValue : nil
        )
    }

    private static func audioCodecID(_ format: CodecAudioFormat) -> ApplicationAudioCodecID {
        switch format {
        case .aac: .aac
        case .opus: .opus
        case .pcm16: .pcm16
        case .pcm24: .pcm24
        case .pcm32: .pcm32
        }
    }

    private static func proResProfileID(_ profile: ProResProfile) -> ApplicationVideoProfileID {
        switch profile {
        case .proxy: .proResProxy
        case .lt: .proResLT
        case .standard: .proRes422
        case .hq: .proResHQ
        case .fourFourFourFour: .proRes4444
        case .fourFourFourFourXQ: .proRes4444XQ
        }
    }

    private static func proxyEncoderID(_ codec: ProxyCodec) -> ApplicationVideoEncoderID {
        switch codec {
        case .hevc: .hevcVideoToolbox
        case .prores: .proResVideoToolbox
        case .dnxhd: .dnxhd
        }
    }

    private static func proxyProfileID(_ codec: ProxyCodec) -> ApplicationVideoProfileID {
        switch codec {
        case .hevc: .hevcMain10
        case .prores: .proResProxy
        case .dnxhd: .dnxhrLB
        }
    }

    private static func audioContainerID(_ format: AudioOnlyFormat) -> ApplicationContainerID {
        switch format {
        case .wav: .wav
        case .aac: .m4a
        case .mp4: .mp4
        case .flac: .flac
        }
    }

    private static func audioOnlySettings(_ settings: AudioOnlySettings) -> ApplicationAudioSettings {
        switch settings.format {
        case .wav:
            let codec: ApplicationAudioCodecID = switch settings.bitDepth {
            case .pcm16: .pcm16
            case .pcm24: .pcm24
            case .pcm32: .pcm32
            }
            return ApplicationAudioSettings(codecID: codec, bitrate: nil)
        case .aac:
            return ApplicationAudioSettings(codecID: .aac, bitrate: settings.aacBitrate.ffmpegValue)
        case .mp4:
            let codec: ApplicationAudioCodecID = switch settings.mp4Codec {
            case .aac: .aac
            case .pcm16: .pcm16
            case .pcm24: .pcm24
            case .pcm32: .pcm32
            }
            return ApplicationAudioSettings(
                codecID: codec,
                bitrate: settings.mp4Codec.requiresBitrate ? settings.mp4Bitrate.ffmpegValue : nil
            )
        case .flac:
            return ApplicationAudioSettings(codecID: .flac, bitrate: nil)
        }
    }

    private static func streamCopyContainerID(_ container: StreamCopyContainer) -> ApplicationContainerID {
        switch container {
        case .keepCurrent: .source
        case .mov: .mov
        case .mp4: .mp4
        case .mkv: .mkv
        }
    }
}

struct ApplicationJobID: Hashable, Codable, Sendable, CustomStringConvertible {
    let rawValue: UUID

    init(_ rawValue: UUID = UUID()) {
        self.rawValue = rawValue
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        guard let value = UUID(uuidString: try container.decode(String.self)) else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Expected a UUID job identifier."
            )
        }
        self.init(value)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue.uuidString.lowercased())
    }

    var description: String { rawValue.uuidString.lowercased() }
}

/// A transport-neutral request accepted by the shared application job boundary.
/// More conversion overrides will be added only after the feasibility matrix has
/// established which settings can be represented and validated reliably.
struct ApplicationConversionRequest: Codable, Equatable, Sendable {
    static let currentSchemaVersion = 1

    let schemaVersion: Int
    let requestID: UUID
    let origin: ApplicationJobOrigin
    let requesterID: String
    let sourceURLs: [URL]
    let destinationFolderURL: URL
    let presetID: ApplicationPresetID
    let presetSettings: ApplicationPresetSettings
    let executionSettings: ApplicationRequestExecutionSettings?
    let sourceSettings: [ApplicationSourceExecutionSettings]?
    let idempotencyKey: String?
    let capturedAt: Date

    init(
        schemaVersion: Int = currentSchemaVersion,
        requestID: UUID = UUID(),
        origin: ApplicationJobOrigin,
        requesterID: String,
        sourceURLs: [URL],
        destinationFolderURL: URL,
        presetID: ApplicationPresetID,
        presetSettings: ApplicationPresetSettings? = nil,
        executionSettings: ApplicationRequestExecutionSettings? = nil,
        sourceSettings: [ApplicationSourceExecutionSettings]? = nil,
        idempotencyKey: String? = nil,
        capturedAt: Date = Date(),
        defaults: UserDefaults = .standard
    ) {
        self.schemaVersion = schemaVersion
        self.requestID = requestID
        self.origin = origin
        self.requesterID = requesterID
        self.sourceURLs = sourceURLs
        self.destinationFolderURL = destinationFolderURL
        self.presetID = presetID
        self.presetSettings = presetSettings
            ?? ApplicationPresetSettings(presetID: presetID, defaults: defaults)
        self.executionSettings = executionSettings
        self.sourceSettings = sourceSettings
        self.idempotencyKey = idempotencyKey
        self.capturedAt = capturedAt
    }

    fileprivate func hasSamePayload(as other: Self) -> Bool {
        schemaVersion == other.schemaVersion
            && origin == other.origin
            && requesterID == other.requesterID
            && sourceURLs == other.sourceURLs
            && destinationFolderURL == other.destinationFolderURL
            && presetID == other.presetID
            && presetSettings == other.presetSettings
            && executionSettings == other.executionSettings
            && sourceSettings == other.sourceSettings
    }

    /// Human-readable projection of the immutable settings stored with an
    /// accepted job. The queue uses this snapshot instead of current defaults.
    var acceptedSettingsSummary: String {
        acceptedSettingsSummary(sourceIndex: nil)
    }

    func acceptedSettingsSummary(
        sourceIndex: Int?,
        locale: Locale = .current
    ) -> String {
        let settings = presetSettings
        let on = String(localized: "On", locale: locale)
        let off = String(localized: "Off", locale: locale)
        let yes = String(localized: "Yes", locale: locale)
        let no = String(localized: "No", locale: locale)
        var lines = [
            String(localized: "Preset: \(presetID.exportPreset.displayName)", locale: locale,
                   comment: "Accepted conversion settings summary: selected preset."),
            String(localized: "Container: \(settings.containerID.rawValue.uppercased())", locale: locale,
                   comment: "Accepted conversion settings summary: output container.")
        ]
        if let video = settings.video {
            lines.append(String(localized: "Video encoder: \(video.encoderID.rawValue)", locale: locale,
                                comment: "Accepted conversion settings summary: video encoder."))
            if let profile = video.profileID {
                lines.append(String(localized: "Video profile: \(profile.rawValue)", locale: locale,
                                    comment: "Accepted conversion settings summary: video profile."))
            }
            if let quality = video.quality {
                lines.append(String(localized: "Quality: \(String(quality))", locale: locale,
                                    comment: "Accepted conversion settings summary: numeric quality."))
            }
            if let bitrate = video.bitrate {
                lines.append(String(localized: "Video bitrate: \(bitrate)", locale: locale,
                                    comment: "Accepted conversion settings summary: video bitrate."))
            }
            if let speed = video.speed {
                lines.append(String(localized: "Encoding speed: \(speed)", locale: locale,
                                    comment: "Accepted conversion settings summary: encoding speed."))
            }
            if let maximumHeight = video.maximumHeight {
                lines.append(String(localized: "Maximum height: \(String(maximumHeight))p", locale: locale,
                                    comment: "Accepted conversion settings summary: maximum video height in pixels."))
            }
        }
        if let audio = settings.audio {
            var value = audio.codecID.rawValue
            if let bitrate = audio.bitrate { value += " · \(bitrate)" }
            lines.append(String(localized: "Audio: \(value)", locale: locale,
                                comment: "Accepted conversion settings summary: audio codec and bitrate."))
        }
        lines.append(String(localized: "Preserve metadata: \(settings.preserveMetadata ? yes : no)", locale: locale,
                            comment: "Accepted conversion settings summary: metadata preservation."))
        lines.append(String(localized: "Keep subtitles: \(settings.keepSubtitles ? yes : no)", locale: locale,
                            comment: "Accepted conversion settings summary: subtitle preservation."))
        let sourceExecutionSettings = sourceIndex.flatMap { index in
            sourceSettings?.indices.contains(index) == true ? sourceSettings?[index] : nil
        }
        let hasPerSourceDestination = sourceSettings?.contains {
            $0.destinationFolderURL != nil
        } == true
        if sourceIndex == nil,
           sourceSettings?.contains(where: \ApplicationSourceExecutionSettings.hasVisibleAdjustment) == true {
            lines.append(String(localized: "Per-file adjustments: \(on)", locale: locale,
                                comment: "Accepted conversion settings summary: per-file adjustments are enabled."))
        }
        let includeDateTag = sourceExecutionSettings?.includeDateTag
            ?? executionSettings?.includeDateTag
            ?? false
        lines.append(String(localized: "Date tag: \(includeDateTag ? yes : no)", locale: locale,
                            comment: "Accepted conversion settings summary: filename date tag."))
        let timecodeMode = sourceExecutionSettings?.timecodeMode
            ?? executionSettings?.timecodeMode
            ?? .disabled
        let manualTimecode = sourceExecutionSettings?.manualTimecode
            ?? executionSettings?.manualTimecode
        let timecode = switch timecodeMode {
        case .disabled: String(localized: "Disabled", locale: locale)
        case .preserveSource: String(localized: "Preserve source", locale: locale)
        case .manual: manualTimecode ?? String(localized: "Manual", locale: locale)
        }
        lines.append(String(localized: "Timecode: \(timecode)", locale: locale,
                            comment: "Accepted conversion settings summary: timecode behavior or value."))
        if sourceExecutionSettings != nil || executionSettings != nil {
            if let sourceExecutionSettings, !sourceExecutionSettings.comment.isEmpty,
               sourceExecutionSettings.metadataEditorSettings?.writesComment != false {
                lines.append(String(localized: "Comment: \(sourceExecutionSettings.comment)", locale: locale,
                                    comment: "Accepted conversion settings summary: embedded comment."))
            }
            if let editor = sourceExecutionSettings?.metadataEditorSettings, editor.isActive {
                for (label, field) in [("Description", editor.description), ("Title", editor.title), ("Artist", editor.artist)] where field.isEnabled {
                    lines.append("\(label): \(field.value)")
                }
                if let sourceURL = editor.sourceURL { lines.append("Source URL: \(sourceURL)") }
            }
            if let trimStart = sourceExecutionSettings?.trimStart {
                let value = trimStart.formatted(.number.locale(locale))
                lines.append(String(localized: "Trim start: \(value) s", locale: locale,
                                    comment: "Accepted conversion settings summary: trim start in seconds."))
            }
            if let trimEnd = sourceExecutionSettings?.trimEnd {
                let value = trimEnd.formatted(.number.locale(locale))
                lines.append(String(localized: "Trim end: \(value) s", locale: locale,
                                    comment: "Accepted conversion settings summary: trim end in seconds."))
            }
            if sourceExecutionSettings?.cropConfig?.isActive == true {
                lines.append(String(localized: "Crop: \(on)", locale: locale,
                                    comment: "Accepted conversion settings summary: crop is enabled."))
            }
            if sourceExecutionSettings?.isMuted == true {
                lines.append(String(localized: "Audio: Muted", locale: locale,
                                    comment: "Accepted conversion settings summary: audio is muted."))
            } else if let routing = sourceExecutionSettings?.audioRoutingConfig {
                let routingValue = switch routing.channelOperation {
                case .mergeToStereo?:
                    String(localized: "Merge to Stereo", locale: locale)
                case .splitToMono?:
                    String(localized: "Split to Mono", locale: locale)
                case .swapChannels?:
                    String(localized: "Swap L/R", locale: locale)
                case .extractChannel(_, _, let channelName)?:
                    String(localized: "Extract \(channelName)", locale: locale,
                           comment: "Accepted conversion settings summary: extract the named audio channel.")
                case nil:
                    String(localized: "Custom tracks", locale: locale)
                }
                lines.append(String(localized: "Audio routing: \(routingValue)", locale: locale,
                                    comment: "Accepted conversion settings summary: audio routing operation."))
            }
            if let outputBaseNameOverride = sourceExecutionSettings?.outputBaseNameOverride {
                lines.append(String(localized: "Output name: \(outputBaseNameOverride)", locale: locale,
                                    comment: "Accepted conversion settings summary: custom output name."))
            }
            if let destinationFolderURL = sourceExecutionSettings?.destinationFolderURL {
                lines.append(String(localized: "Destination: \(destinationFolderURL.path)", locale: locale,
                                    comment: "Accepted conversion settings summary: output folder."))
            }
        }
        let filename = settings.fileName
        lines.append(String(localized: "Filename processing: \(filename.processingEnabled ? on : off)", locale: locale,
                            comment: "Accepted conversion settings summary: filename processing."))
        if filename.customTemplateEnabled {
            lines.append(String(localized: "Filename template: \(filename.template)", locale: locale,
                                comment: "Accepted conversion settings summary: filename template."))
        }
        if sourceIndex == nil, hasPerSourceDestination {
            lines.append(String(localized: "Destination: Per source", locale: locale,
                                comment: "Accepted conversion settings summary: each source has its own output folder."))
        } else if sourceExecutionSettings?.destinationFolderURL == nil {
            lines.append(String(localized: "Destination: \(destinationFolderURL.path)", locale: locale,
                                comment: "Accepted conversion settings summary: output folder."))
        }
        let captured = capturedAt.formatted(
            Date.FormatStyle(date: .abbreviated, time: .standard).locale(locale)
        )
        lines.append(String(localized: "Captured: \(captured)", locale: locale,
                            comment: "Accepted conversion settings summary: time the immutable settings were captured."))
        return lines.joined(separator: "\n")
    }
}

enum ApplicationJobState: String, CaseIterable, Codable, Sendable {
    case queued
    case running
    case cancelling
    case succeeded
    case failed
    case cancelled
    case interrupted

    var isTerminal: Bool {
        switch self {
        case .succeeded, .failed, .cancelled, .interrupted: true
        case .queued, .running, .cancelling: false
        }
    }
}

struct ApplicationJobRecord: Codable, Equatable, Sendable {
    let schemaVersion: Int
    let id: ApplicationJobID
    let request: ApplicationConversionRequest
    let createdAt: Date
    var updatedAt: Date
    var state: ApplicationJobState
    var stage: String?
    var progress: Double?
    var activeSourceIndex: Int? = nil
    var activeSourceProgress: Double? = nil
    var outputURLs: [URL]
    var diagnostic: String?
}

/// A bounded, path-free description of work visible in the app. Legacy manual
/// queue entries use their existing row/group UUID while service jobs retain
/// their durable job ID. Legacy IDs are valid for get_job while the row remains
/// in the current app session; only service jobs support cancel_job.
struct ApplicationAgentJobSummary: Codable, Equatable, Sendable {
    let id: ApplicationJobID
    let kind: String
    let origin: ApplicationJobOrigin
    let state: ApplicationJobState
    let name: String
    let sourceNames: [String]
    let preset: String?
    let progress: Double?
    let canCancel: Bool
    let isDurable: Bool
}

struct ApplicationAgentJobList: Codable, Equatable, Sendable {
    let jobs: [ApplicationAgentJobSummary]
    let total: Int
    let offset: Int
    let hasMore: Bool
}

struct ApplicationAgentJobWaitResult: Codable, Equatable, Sendable {
    let job: ApplicationAgentJSONValue
    let changed: Bool
    let timedOut: Bool
    let isTerminal: Bool
}

struct ApplicationAgentAppStatus: Codable, Equatable, Sendable {
    let appVersion: String
    let buildNumber: String
    let ipcSchemaVersion: Int
    let manualQueueCount: Int
    let serviceJobCount: Int
    let activeJobCount: Int
    let terminalJobCount: Int
}

@MainActor
final class ApplicationVisibleQueueRegistry {
    static let shared = ApplicationVisibleQueueRegistry()

    private(set) var jobs: [ApplicationAgentJobSummary] = []

    func replace(
        files: [VideoItem],
        groups: [EncodingGroup],
        order: [UUID],
        selectedPreset: ExportPreset
    ) {
        let filesByID = Dictionary(uniqueKeysWithValues: files.map { ($0.id, $0) })
        let groupsByID = Dictionary(uniqueKeysWithValues: groups.map { ($0.id, $0) })
        var result: [ApplicationAgentJobSummary] = []
        var seen = Set<UUID>()
        for id in order where seen.insert(id).inserted {
            if let file = filesByID[id] {
                // Service-owned rows are represented once by their authoritative
                // record, even when one batch has several visible source rows.
                if file.applicationJobID != nil { continue }
                result.append(Self.summary(
                    id: id, name: file.name, items: [file],
                    preset: file.status == .waiting ? selectedPreset.rawValue : nil,
                    kind: "manual_file"
                ))
            } else if let group = groupsByID[id] {
                let legacyItems = group.items.filter { $0.applicationJobID == nil }
                guard !legacyItems.isEmpty else { continue }
                result.append(Self.summary(
                    id: id, name: group.name, items: legacyItems,
                    preset: group.status == .waiting
                        ? (group.preset ?? selectedPreset).rawValue
                        : group.preset?.rawValue,
                    kind: "manual_group"
                ))
            }
        }
        jobs = result
    }

    func clear() { jobs = [] }

    private static func summary(
        id: UUID, name: String, items: [VideoItem], preset: String?, kind: String
    ) -> ApplicationAgentJobSummary {
        let status = items.map(\.status)
        let state: ApplicationJobState
        if status.contains(where: { $0 == .converting }) {
            state = .running
        } else if !status.isEmpty && status.allSatisfy({ $0 == .done }) {
            state = .succeeded
        } else if status.contains(where: { $0 == .failed }) {
            state = .failed
        } else if status.contains(where: { $0 == .cancelled }) {
            state = .cancelled
        } else {
            state = .queued
        }
        return ApplicationAgentJobSummary(
            id: ApplicationJobID(id), kind: kind, origin: .manual, state: state,
            name: name, sourceNames: items.map { $0.url.lastPathComponent }, preset: preset,
            progress: items.isEmpty ? nil : items.map(\.progress).reduce(0, +) / Double(items.count),
            canCancel: false, isDurable: false
        )
    }
}

struct ApplicationJobAcceptance: Codable, Equatable, Sendable {
    let record: ApplicationJobRecord
    let wasAlreadyAccepted: Bool
}

enum ApplicationJobError: Error, Equatable, Sendable {
    case unsupportedSchema(Int)
    case invalidRequesterID
    case noSources
    case duplicateSource(URL)
    case nonFileURL(URL)
    case invalidIdempotencyKey
    case presetSettingsMismatch
    case unavailablePreset(ApplicationPresetID)
    case invalidSourceSettings(URL)
    case idempotencyConflict
    case unknownJob(ApplicationJobID)
    case invalidTransition(from: ApplicationJobState, to: ApplicationJobState)
    case invalidProgress(Double)
    case unknownPlan(ApplicationPlanID)
    case expiredPlan(ApplicationPlanID)
    case sourceUnavailable(URL)
    case sourceAccessDenied(URL)
    case sourceChanged(URL)
    case destinationUnavailable(URL)
    case destinationAccessDenied(URL)
    case unsupportedSourceExtension(URL)
    case duplicateOutput(URL)
    case outputCollision(URL)
    case mediaInspectionFailed(URL)

    var code: ApplicationJobErrorCode {
        switch self {
        case .unsupportedSchema: .unsupportedSchema
        case .invalidRequesterID: .invalidRequesterID
        case .noSources: .noSources
        case .duplicateSource: .duplicateSource
        case .nonFileURL: .nonFileURL
        case .invalidIdempotencyKey: .invalidIdempotencyKey
        case .presetSettingsMismatch: .presetSettingsMismatch
        case .unavailablePreset: .unavailablePreset
        case .invalidSourceSettings: .invalidSourceSettings
        case .idempotencyConflict: .idempotencyConflict
        case .unknownJob: .unknownJob
        case .invalidTransition: .invalidTransition
        case .invalidProgress: .invalidProgress
        case .unknownPlan: .unknownPlan
        case .expiredPlan: .expiredPlan
        case .sourceUnavailable: .sourceUnavailable
        case .sourceAccessDenied: .sourceAccessDenied
        case .sourceChanged: .sourceChanged
        case .destinationUnavailable: .destinationUnavailable
        case .destinationAccessDenied: .destinationAccessDenied
        case .unsupportedSourceExtension: .unsupportedSourceExtension
        case .duplicateOutput: .duplicateOutput
        case .outputCollision: .outputCollision
        case .mediaInspectionFailed: .mediaInspectionFailed
        }
    }
}

/// Stable machine-readable error identifiers. Human-readable and localized
/// recovery text belongs at the UI or protocol adapter layer.
enum ApplicationJobErrorCode: String, Codable, Sendable {
    case unsupportedSchema = "unsupported_schema"
    case invalidRequesterID = "invalid_requester_id"
    case noSources = "no_sources"
    case duplicateSource = "duplicate_source"
    case nonFileURL = "non_file_url"
    case invalidIdempotencyKey = "invalid_idempotency_key"
    case presetSettingsMismatch = "preset_settings_mismatch"
    case unavailablePreset = "unavailable_preset"
    case invalidSourceSettings = "invalid_source_settings"
    case idempotencyConflict = "idempotency_conflict"
    case unknownJob = "unknown_job"
    case invalidTransition = "invalid_transition"
    case invalidProgress = "invalid_progress"
    case unknownPlan = "unknown_plan"
    case expiredPlan = "expired_plan"
    case sourceUnavailable = "source_unavailable"
    case sourceAccessDenied = "source_access_denied"
    case sourceChanged = "source_changed"
    case destinationUnavailable = "destination_unavailable"
    case destinationAccessDenied = "destination_access_denied"
    case unsupportedSourceExtension = "unsupported_source_extension"
    case duplicateOutput = "duplicate_output"
    case outputCollision = "output_collision"
    case mediaInspectionFailed = "media_inspection_failed"
    case invalidArguments = "invalid_arguments"
    case cancelled
    case internalError = "internal_error"
}

enum ApplicationJobPersistenceError: Error, Equatable, Sendable {
    case unsupportedSchema(Int)
    case duplicateJobID(ApplicationJobID)
    case duplicatePlanID(ApplicationPlanID)
    case duplicateIdempotencyIdentity
    case duplicateSubmittedPlan(ApplicationPlanID)
    case missingSubmittedPlan(ApplicationPlanID)
    case missingSubmittedJob(ApplicationJobID)
    case mismatchedSubmittedRequest(ApplicationPlanID)
    case invalidPlanContents(ApplicationPlanID)
    case invalidJobOutputs(ApplicationJobID)
}

private struct ApplicationSubmittedPlan: Codable, Equatable, Sendable {
    let planID: ApplicationPlanID
    let jobID: ApplicationJobID
}

private struct ApplicationJobPersistenceSnapshot: Codable, Equatable, Sendable {
    static let currentSchemaVersion = 1

    let schemaVersion: Int
    let records: [ApplicationJobRecord]
    let plans: [ApplicationConversionPlan]
    let submittedPlans: [ApplicationSubmittedPlan]
}

/// A single versioned file is used so plan/job/idempotency state is published
/// atomically. A damaged file is surfaced to the caller and is never replaced
/// implicitly during startup recovery.
struct ApplicationJobStore: Sendable {
    let fileURL: URL

    static let live = ApplicationJobStore(fileURL: {
#if DEBUG
        if let identifier = ProcessInfo.processInfo.environment["AMC_UI_TEST_APPLICATION_JOB_STORE_ID"],
           UUID(uuidString: identifier) != nil {
            return FileManager.default.temporaryDirectory
                .appendingPathComponent("AagedalMediaConverterUITestFixtures", isDirectory: true)
                .appendingPathComponent("application-jobs-\(identifier).json")
        }
#endif
        let supportDirectory = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first ?? FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support", isDirectory: true)
        return supportDirectory
            .appendingPathComponent("AagedalMediaConverter", isDirectory: true)
            .appendingPathComponent("AgentAccess", isDirectory: true)
            .appendingPathComponent("application-jobs.json")
    }())

    fileprivate func load() throws -> ApplicationJobPersistenceSnapshot? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        return try JSONDecoder().decode(
            ApplicationJobPersistenceSnapshot.self,
            from: Data(contentsOf: fileURL)
        )
    }

    fileprivate func save(_ snapshot: ApplicationJobPersistenceSnapshot) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(snapshot).write(to: fileURL, options: .atomic)
    }
}

/// Owns stable identities and lifecycle state before work is attached to a view.
/// Persistence and conversion execution are deliberately separate follow-up
/// layers; the registry can therefore be tested without starting helper tools.
actor ApplicationJobRegistry {
    private struct IdempotencyIdentity: Hashable, Sendable {
        let requesterID: String
        let key: String
    }

    private struct AcceptedRequest: Sendable {
        let jobID: ApplicationJobID
        let request: ApplicationConversionRequest
    }

    private var records: [ApplicationJobID: ApplicationJobRecord] = [:]
    private var orderedIDs: [ApplicationJobID] = []
    private var acceptedRequests: [IdempotencyIdentity: AcceptedRequest] = [:]

    func accept(
        _ request: ApplicationConversionRequest,
        now: Date = Date()
    ) throws -> ApplicationJobAcceptance {
        try Self.validate(request)

        if let record = try acceptedRecord(for: request) {
            return ApplicationJobAcceptance(record: record, wasAlreadyAccepted: true)
        }

        let jobID = ApplicationJobID()
        let record = ApplicationJobRecord(
            schemaVersion: ApplicationConversionRequest.currentSchemaVersion,
            id: jobID,
            request: request,
            createdAt: now,
            updatedAt: now,
            state: .queued,
            stage: nil,
            progress: nil,
            outputURLs: [],
            diagnostic: nil
        )
        records[jobID] = record
        orderedIDs.append(jobID)
        if let key = request.idempotencyKey {
            acceptedRequests[IdempotencyIdentity(requesterID: request.requesterID, key: key)] =
                AcceptedRequest(jobID: jobID, request: request)
        }
        return ApplicationJobAcceptance(record: record, wasAlreadyAccepted: false)
    }

    func acceptedRecord(for request: ApplicationConversionRequest) throws -> ApplicationJobRecord? {
        try Self.validate(request)
        guard let key = request.idempotencyKey else { return nil }
        let identity = IdempotencyIdentity(requesterID: request.requesterID, key: key)
        guard let accepted = acceptedRequests[identity] else { return nil }
        guard accepted.request.hasSamePayload(as: request) else {
            throw ApplicationJobError.idempotencyConflict
        }
        guard let record = records[accepted.jobID] else {
            preconditionFailure("An idempotency record must reference an accepted job.")
        }
        return record
    }

    func record(for jobID: ApplicationJobID) -> ApplicationJobRecord? {
        records[jobID]
    }

    func allRecords() -> [ApplicationJobRecord] {
        orderedIDs.compactMap { records[$0] }
    }

    /// Restores the authoritative ordering and requester-scoped idempotency
    /// identities. Validation happens before replacing live state so a damaged
    /// snapshot cannot partially restore.
    func restore(_ restoredRecords: [ApplicationJobRecord]) throws {
        var restoredByID: [ApplicationJobID: ApplicationJobRecord] = [:]
        var restoredIDs: [ApplicationJobID] = []
        var restoredRequests: [IdempotencyIdentity: AcceptedRequest] = [:]

        for record in restoredRecords {
            guard record.schemaVersion == ApplicationConversionRequest.currentSchemaVersion else {
                throw ApplicationJobPersistenceError.unsupportedSchema(record.schemaVersion)
            }
            try Self.validate(record.request)
            guard restoredByID[record.id] == nil else {
                throw ApplicationJobPersistenceError.duplicateJobID(record.id)
            }
            restoredByID[record.id] = record
            restoredIDs.append(record.id)
            if let key = record.request.idempotencyKey {
                let identity = IdempotencyIdentity(requesterID: record.request.requesterID, key: key)
                guard restoredRequests[identity] == nil else {
                    throw ApplicationJobPersistenceError.duplicateIdempotencyIdentity
                }
                restoredRequests[identity] = AcceptedRequest(jobID: record.id, request: record.request)
            }
        }

        records = restoredByID
        orderedIDs = restoredIDs
        acceptedRequests = restoredRequests
    }

    /// Idempotency identities have the same lifetime as their retained record.
    /// Active work is never removed by retention cleanup.
    func removeTerminalRecords(updatedBefore cutoff: Date) -> Set<ApplicationJobID> {
        let removedIDs = Set(orderedIDs.filter { jobID in
            guard let record = records[jobID] else { return false }
            return record.state.isTerminal && record.updatedAt < cutoff
        })
        guard !removedIDs.isEmpty else { return [] }
        orderedIDs.removeAll { removedIDs.contains($0) }
        for jobID in removedIDs {
            records.removeValue(forKey: jobID)
        }
        acceptedRequests = acceptedRequests.filter { !removedIDs.contains($0.value.jobID) }
        return removedIDs
    }

    @discardableResult
    func transition(
        _ jobID: ApplicationJobID,
        to newState: ApplicationJobState,
        outputURLs: [URL] = [],
        diagnostic: String? = nil,
        now: Date = Date()
    ) throws -> ApplicationJobRecord {
        guard var record = records[jobID] else {
            throw ApplicationJobError.unknownJob(jobID)
        }
        guard Self.canTransition(from: record.state, to: newState) else {
            throw ApplicationJobError.invalidTransition(from: record.state, to: newState)
        }
        record.state = newState
        record.updatedAt = now
        record.outputURLs = outputURLs
        record.diagnostic = diagnostic
        if newState == .succeeded { record.progress = 1 }
        if newState.isTerminal {
            record.activeSourceIndex = nil
            record.activeSourceProgress = nil
        }
        records[jobID] = record
        return record
    }

    /// Queued jobs have no helper to drain, so cancellation is immediately
    /// terminal. Running jobs first become cancelling and remain observable there
    /// until their execution owner confirms that helpers have drained.
    @discardableResult
    func requestCancellation(
        _ jobID: ApplicationJobID,
        now: Date = Date()
    ) throws -> ApplicationJobRecord {
        guard let record = records[jobID] else {
            throw ApplicationJobError.unknownJob(jobID)
        }
        switch record.state {
        case .queued:
            return try transition(jobID, to: .cancelled, now: now)
        case .running:
            return try transition(jobID, to: .cancelling, outputURLs: record.outputURLs, now: now)
        case .cancelling:
            return record
        case .succeeded, .failed, .cancelled, .interrupted:
            throw ApplicationJobError.invalidTransition(from: record.state, to: .cancelling)
        }
    }

    @discardableResult
    func updateProgress(
        _ jobID: ApplicationJobID,
        progress: Double?,
        stage: String?,
        activeSourceIndex: Int? = nil,
        activeSourceProgress: Double? = nil,
        now: Date = Date()
    ) throws -> ApplicationJobRecord {
        if let progress, !(0...1).contains(progress) {
            throw ApplicationJobError.invalidProgress(progress)
        }
        if let activeSourceProgress, !(0...1).contains(activeSourceProgress) {
            throw ApplicationJobError.invalidProgress(activeSourceProgress)
        }
        guard var record = records[jobID] else {
            throw ApplicationJobError.unknownJob(jobID)
        }
        guard record.state == .running || record.state == .cancelling else {
            throw ApplicationJobError.invalidTransition(from: record.state, to: record.state)
        }
        // Ignore late progress callbacks from a source whose output was already checkpointed.
        if let activeSourceIndex, activeSourceIndex < record.outputURLs.count {
            return record
        }
        // Keep per-source progress monotonic while the same source is running.
        let effectiveSourceProgress: Double?
        if let activeSourceIndex,
           let incomingSourceProgress = activeSourceProgress,
           record.activeSourceIndex == activeSourceIndex,
           let existingSourceProgress = record.activeSourceProgress {
            effectiveSourceProgress = max(existingSourceProgress, incomingSourceProgress)
        } else {
            effectiveSourceProgress = activeSourceProgress
        }
        let effectiveBatchProgress: Double?
        if let activeSourceIndex,
           let existingSourceIndex = record.activeSourceIndex,
           activeSourceIndex == existingSourceIndex,
           let incomingProgress = progress,
           let existingProgress = record.progress {
            effectiveBatchProgress = max(existingProgress, incomingProgress)
        } else {
            effectiveBatchProgress = progress
        }
        record.progress = effectiveBatchProgress
        record.stage = stage
        record.activeSourceIndex = activeSourceIndex
        record.activeSourceProgress = effectiveSourceProgress
        record.updatedAt = now
        records[jobID] = record
        return record
    }

    /// Checkpoints only a growing prefix of the accepted sequential batch.
    func checkpointOutputs(
        _ jobID: ApplicationJobID,
        outputURLs: [URL],
        expectedOutputs: [URL],
        now: Date = Date()
    ) throws {
        guard var record = records[jobID] else {
            throw ApplicationJobError.unknownJob(jobID)
        }
        guard record.state == .running || record.state == .cancelling else {
            throw ApplicationJobError.invalidTransition(from: record.state, to: record.state)
        }
        let actual = outputURLs.map(\.standardizedFileURL)
        let expected = expectedOutputs.map(\.standardizedFileURL)
        guard actual.count >= record.outputURLs.count,
              actual.count <= expected.count,
              actual == Array(expected.prefix(actual.count)) else {
            throw ApplicationJobCheckpointError.invalidOutputs
        }
        record.outputURLs = outputURLs
        if let active = record.activeSourceIndex, active < outputURLs.count {
            record.activeSourceIndex = nil
            record.activeSourceProgress = nil
        }
        record.updatedAt = now
        records[jobID] = record
    }

    /// Called after restoring persisted records. Incomplete work is made terminal
    /// and visible instead of being restarted without user intent.
    @discardableResult
    func interruptInFlightJobs(
        diagnostic: String,
        now: Date = Date()
    ) -> [ApplicationJobRecord] {
        var interrupted: [ApplicationJobRecord] = []
        for jobID in orderedIDs {
            guard var record = records[jobID], !record.state.isTerminal else { continue }
            record.state = .interrupted
            record.activeSourceIndex = nil
            record.activeSourceProgress = nil
            record.updatedAt = now
            record.diagnostic = diagnostic
            records[jobID] = record
            interrupted.append(record)
        }
        return interrupted
    }

    static func validate(_ request: ApplicationConversionRequest) throws {
        guard request.schemaVersion == ApplicationConversionRequest.currentSchemaVersion else {
            throw ApplicationJobError.unsupportedSchema(request.schemaVersion)
        }
        let requesterID = request.requesterID.trimmingCharacters(in: .whitespacesAndNewlines)
        let allowedRequesterCharacters = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "._-"))
        guard requesterID == request.requesterID,
              !requesterID.isEmpty,
              requesterID.count <= 64,
              requesterID.unicodeScalars.allSatisfy(allowedRequesterCharacters.contains) else {
            throw ApplicationJobError.invalidRequesterID
        }
        guard !request.sourceURLs.isEmpty else { throw ApplicationJobError.noSources }
        var sources = Set<URL>()
        for sourceURL in request.sourceURLs {
            guard sourceURL.isFileURL else { throw ApplicationJobError.nonFileURL(sourceURL) }
            guard sources.insert(sourceURL.standardizedFileURL).inserted else {
                throw ApplicationJobError.duplicateSource(sourceURL)
            }
        }
        guard request.destinationFolderURL.isFileURL else {
            throw ApplicationJobError.nonFileURL(request.destinationFolderURL)
        }
        guard request.presetID == request.presetSettings.presetID else {
            throw ApplicationJobError.presetSettingsMismatch
        }
        guard request.presetID.isRunnable else {
            throw ApplicationJobError.unavailablePreset(request.presetID)
        }
        if let sourceSettings = request.sourceSettings {
            guard sourceSettings.count == request.sourceURLs.count else {
                throw ApplicationJobError.invalidSourceSettings(
                    sourceSettings.first?.sourceURL ?? request.sourceURLs[0]
                )
            }
            for (sourceURL, settings) in zip(request.sourceURLs, sourceSettings) {
                guard settings.sourceURL == sourceURL,
                      settings.destinationFolderURL?.isFileURL != false,
                      Self.validTrim(start: settings.trimStart, end: settings.trimEnd),
                      Self.validCrop(settings.cropConfig),
                      Self.validAudioRouting(
                          settings.audioRoutingConfig,
                          for: request.presetID.exportPreset
                      ),
                      Self.validOutputBaseNameOverride(settings.outputBaseNameOverride),
                      settings.timecodeMode != .manual
                        || settings.manualTimecode?.isEmpty == false else {
                    throw ApplicationJobError.invalidSourceSettings(sourceURL)
                }
            }
        }
        if let key = request.idempotencyKey {
            let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
            guard key == trimmed,
                  !key.isEmpty,
                  key.count <= 128,
                  key.unicodeScalars.allSatisfy({ !CharacterSet.controlCharacters.contains($0) }) else {
                throw ApplicationJobError.invalidIdempotencyKey
            }
        }
    }

    private static func validTrim(start: Double?, end: Double?) -> Bool {
        guard start?.isFinite != false, end?.isFinite != false,
              start.map({ $0 >= 0 }) != false,
              end.map({ $0 >= 0 }) != false else {
            return false
        }
        if let start, let end {
            return end > start
        }
        return true
    }

    private static func validCrop(_ config: CropConfig?) -> Bool {
        guard let config else { return true }
        let rect = config.normalizedRect
        return rect.x.isFinite && rect.y.isFinite
            && rect.width.isFinite && rect.height.isFinite
            && rect.x >= 0 && rect.y >= 0
            && rect.width > 0 && rect.height > 0
            && rect.x + rect.width <= 1.000_001
            && rect.y + rect.height <= 1.000_001
    }

    private static func validOutputBaseNameOverride(_ value: String?) -> Bool {
        guard let value else { return true }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard value == trimmed, !value.isEmpty, value.count <= 240 else { return false }
        let unsafe = CharacterSet(charactersIn: "/\\:").union(.controlCharacters)
        return value.unicodeScalars.allSatisfy { !unsafe.contains($0) }
    }

    private static func validAudioRouting(
        _ config: AudioRoutingConfig?,
        for preset: ExportPreset
    ) -> Bool {
        guard let config else { return true }
        guard preset.outputsAudioTrack, preset.appliesAudioRouting else { return false }

        let inputIndices = config.inputTracks.map(\.streamIndex)
        let inputIndexSet = Set(inputIndices)
        guard inputIndices.allSatisfy({ $0 >= 0 }), inputIndexSet.count == inputIndices.count,
              Set(config.outputTracks.map(\.id)).count == config.outputTracks.count,
              config.outputTracks.allSatisfy({
                  inputIndexSet.contains($0.streamIndex) && $0.mcaOverride == nil
              }) else {
            return false
        }

        guard let operation = config.channelOperation else { return true }
        switch operation {
        case .mergeToStereo(let trackIndices):
            return trackIndices.count >= 2
                && Set(trackIndices).count == trackIndices.count
                && trackIndices.allSatisfy(inputIndexSet.contains)
        case .splitToMono(let trackIndex), .swapChannels(let trackIndex):
            return inputIndexSet.contains(trackIndex)
                && (config.trackInfo(for: trackIndex)?.channels ?? 0) >= 2
        case .extractChannel(let trackIndex, let channelIndex, let channelName):
            return inputIndexSet.contains(trackIndex)
                && channelIndex >= 0
                && channelIndex < (config.trackInfo(for: trackIndex)?.channels ?? 0)
                && !channelName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }

    private static func canTransition(
        from current: ApplicationJobState,
        to next: ApplicationJobState
    ) -> Bool {
        switch (current, next) {
        case (.queued, .running), (.queued, .cancelled), (.queued, .failed), (.queued, .interrupted),
             (.running, .cancelling), (.running, .succeeded), (.running, .failed),
             (.running, .cancelled), (.running, .interrupted),
             (.cancelling, .cancelled), (.cancelling, .failed), (.cancelling, .interrupted):
            true
        default:
            false
        }
    }
}

struct ApplicationPlanID: Hashable, Codable, Sendable, CustomStringConvertible {
    let rawValue: UUID

    init(_ rawValue: UUID = UUID()) {
        self.rawValue = rawValue
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        guard let value = UUID(uuidString: try container.decode(String.self)) else {
            throw DecodingError.dataCorruptedError(
                in: container,
                debugDescription: "Expected a UUID plan identifier."
            )
        }
        self.init(value)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue.uuidString.lowercased())
    }

    var description: String { rawValue.uuidString.lowercased() }
}

struct ApplicationSourceIdentity: Codable, Equatable, Sendable {
    let url: URL
    let fileSize: Int64
    let modificationDate: Date?
    let fileIdentifier: String?
}

struct ApplicationPlannedOutput: Codable, Equatable, Sendable {
    let sourceURL: URL
    let outputURL: URL
}

enum ApplicationPlanWarningCode: String, Codable, Sendable {
    case outputAlreadyExists = "output_already_exists"
}

struct ApplicationPlanWarning: Codable, Equatable, Sendable {
    let code: ApplicationPlanWarningCode
    let url: URL
}

struct ApplicationConversionPlan: Codable, Equatable, Sendable {
    static let currentSchemaVersion = 1

    let schemaVersion: Int
    let id: ApplicationPlanID
    let request: ApplicationConversionRequest
    let createdAt: Date
    let expiresAt: Date
    let sources: [ApplicationSourceIdentity]
    let outputs: [ApplicationPlannedOutput]
    let warnings: [ApplicationPlanWarning]
}

struct ApplicationJobProgressUpdate: Equatable, Sendable {
    let progress: Double?
    let stage: String?
    let activeSourceIndex: Int?
    let activeSourceProgress: Double?

    init(
        progress: Double?,
        stage: String?,
        activeSourceIndex: Int? = nil,
        activeSourceProgress: Double? = nil
    ) {
        self.progress = progress
        self.stage = stage
        self.activeSourceIndex = activeSourceIndex
        self.activeSourceProgress = activeSourceProgress
    }
}

enum ApplicationJobExecutionResult: Equatable, Sendable {
    case succeeded(outputURLs: [URL])
    case failed(diagnostic: String, outputURLs: [URL] = [])
    case cancelled(diagnostic: String?, outputURLs: [URL] = [])

    /// Successfully completed outputs, in accepted source order. Failed and
    /// cancelled sequential batches may report only a prefix of the plan.
    var outputURLs: [URL] {
        switch self {
        case .succeeded(let urls), .failed(_, let urls), .cancelled(_, let urls): urls
        }
    }
}

/// The shared job service owns ordering and lifecycle state; an adapter owns the
/// concrete conversion implementation. Keeping this boundary free of SwiftUI
/// bindings lets manual, App Intent, and local-agent work use the same queue.
struct ApplicationJobExecutor: Sendable {
    typealias ProgressHandler = @Sendable (ApplicationJobProgressUpdate) async -> Void
    typealias Execute = @Sendable (
        ApplicationJobID,
        ApplicationConversionPlan,
        ApplicationJobProgressReporter
    ) async -> ApplicationJobExecutionResult
    typealias Cancel = @Sendable (ApplicationJobID) async -> Void

    let execute: Execute
    let cancel: Cancel
}

enum ApplicationJobCheckpointError: Error {
    case invalidOutputs
}

final class ApplicationJobProgressReporter: @unchecked Sendable {
    private let handler: ApplicationJobExecutor.ProgressHandler

    private let checkpointHandler: @Sendable ([URL]) async throws -> Void

    init(
        checkpoint: @escaping @Sendable ([URL]) async throws -> Void = { _ in },
        handler: @escaping ApplicationJobExecutor.ProgressHandler
    ) {
        self.checkpointHandler = checkpoint
        self.handler = handler
    }

    func checkpoint(outputURLs: [URL]) async throws {
        try await checkpointHandler(outputURLs)
    }

    func report(_ update: ApplicationJobProgressUpdate) async {
        await handler(update)
    }
}

/// A single planned source/output conversion with every mutable preference
/// resolved into the existing immutable execution settings.
struct ApplicationFFmpegConversion: Sendable {
    let request: ConversionRequest
    let av2Settings: AV2Settings?
    let dcpSettings: DCPSettings?
    let imfSettings: IMFSettings?
    let imageSequenceSettings: ImageSequenceSettings?
    let audioOnlySettings: AudioOnlySettings?
    let codecSettings: CodecExportSettings?
    let subtitleSettings: SubtitleExportSettings
    let commentSettings: CommentSettings?
}

/// Injectable wrapper around the concrete FFmpeg actor. Tests can exercise the
/// application adapter without launching a bundled helper process.
struct ApplicationFFmpegRunner: Sendable {
    typealias ProgressHandler = @Sendable (Double, String?) -> Void
    typealias Run = @Sendable (
        ApplicationFFmpegConversion,
        ApplicationFFmpegProgressSink
    ) async -> ApplicationFFmpegRunResult

    let run: Run
    let cancel: @Sendable () async -> Void
    let validatesPlannedOutput: Bool

    init(
        run: @escaping Run,
        cancel: @escaping @Sendable () async -> Void,
        validatesPlannedOutput: Bool = false
    ) {
        self.run = run
        self.cancel = cancel
        self.validatesPlannedOutput = validatesPlannedOutput
    }

    static func live(converter: FFMPEGConverter = FFMPEGConverter()) -> Self {
        Self(
            run: { conversion, progress in
                let completion = ApplicationFFmpegCompletion()
                await converter.convert(
                    request: conversion.request,
                    av2Settings: conversion.av2Settings,
                    dcpSettings: conversion.dcpSettings,
                    imfSettings: conversion.imfSettings,
                    audioOnlySettings: conversion.audioOnlySettings,
                    imageSequenceSettings: conversion.imageSequenceSettings,
                    codecSettings: conversion.codecSettings,
                    subtitleSettings: conversion.subtitleSettings,
                    commentSettings: conversion.commentSettings,
                    progressUpdate: { value, status in
                        progress.send(value, status: status)
                    }
                ) { success, diagnostic in
                    completion.resolve(success: success, diagnostic: diagnostic)
                }
                // `FFMPEGConverter.convert` starts a joinable subprocess task and
                // returns before its completion callback fires. Keep the shared
                // job running until that callback reports the authoritative
                // outcome instead of turning every real encode into a false
                // terminal failure immediately after launch.
                return await completion.waitForResult()
            },
            cancel: {
                await converter.cancelConversion()
            },
            validatesPlannedOutput: true
        )
    }
}

final class ApplicationFFmpegProgressSink: @unchecked Sendable {
    private let handler: ApplicationFFmpegRunner.ProgressHandler

    init(handler: @escaping ApplicationFFmpegRunner.ProgressHandler) {
        self.handler = handler
    }

    func send(_ progress: Double, status: String?) {
        handler(progress, status)
    }
}

enum ApplicationFFmpegRunResult: Equatable, Sendable {
    case succeeded
    case failed(String)
}

private final class ApplicationFFmpegCompletion: @unchecked Sendable {
    private let lock = NSLock()
    private var storedResult: ApplicationFFmpegRunResult?
    private var continuation: CheckedContinuation<ApplicationFFmpegRunResult, Never>?

    func resolve(success: Bool, diagnostic: String?) {
        let result: ApplicationFFmpegRunResult = success
            ? .succeeded
            : .failed(diagnostic ?? "FFmpeg conversion failed without a diagnostic.")
        var waitingContinuation: CheckedContinuation<ApplicationFFmpegRunResult, Never>?
        lock.withLock {
            guard storedResult == nil else { return }
            storedResult = result
            waitingContinuation = continuation
            continuation = nil
        }
        waitingContinuation?.resume(returning: result)
    }

    func waitForResult() async -> ApplicationFFmpegRunResult {
        await withCheckedContinuation { newContinuation in
            var immediateResult: ApplicationFFmpegRunResult?
            lock.withLock {
                if let storedResult {
                    immediateResult = storedResult
                } else {
                    continuation = newContinuation
                }
            }
            if let immediateResult {
                newContinuation.resume(returning: immediateResult)
            }
        }
    }
}

/// Converts accepted application plans with the existing bundled FFmpeg engine.
/// The job service owns inter-job ordering; this actor owns the active engine
/// call and prevents a cancellation for one job from reaching another job.
actor ApplicationFFmpegJobExecutor {
    static let shared = ApplicationFFmpegJobExecutor(runner: .live())

    private let runner: ApplicationFFmpegRunner
    private var activeJobID: ApplicationJobID?
    private var cancellationRequested: Set<ApplicationJobID> = []

    init(runner: ApplicationFFmpegRunner) {
        self.runner = runner
    }

    nonisolated var jobExecutor: ApplicationJobExecutor {
        ApplicationJobExecutor(
            execute: { [self] jobID, plan, progress in
                await execute(jobID: jobID, plan: plan, progress: progress)
            },
            cancel: { [self] jobID in
                await cancel(jobID: jobID)
            }
        )
    }

    private func execute(
        jobID: ApplicationJobID,
        plan: ApplicationConversionPlan,
        progress: ApplicationJobProgressReporter
    ) async -> ApplicationJobExecutionResult {
        guard activeJobID == nil else {
            return .failed(diagnostic: "The FFmpeg execution adapter was already busy.")
        }
        activeJobID = jobID
        defer {
            if activeJobID == jobID { activeJobID = nil }
            cancellationRequested.remove(jobID)
        }

        guard !plan.outputs.isEmpty else {
            return .failed(diagnostic: "The accepted conversion plan had no outputs.")
        }

        var completedOutputs: [URL] = []
        let outputCount = Double(plan.outputs.count)
        for (index, output) in plan.outputs.enumerated() {
            guard activeJobID == jobID, !cancellationRequested.contains(jobID) else {
                return .cancelled(diagnostic: "Conversion cancelled.", outputURLs: completedOutputs)
            }

            let conversion: ApplicationFFmpegConversion
            do {
                conversion = try Self.makeConversion(plan: plan, output: output)
            } catch {
                return .failed(diagnostic: error.localizedDescription, outputURLs: completedOutputs)
            }

            let itemIndex = Double(index)
            let fallbackStage = plan.outputs.count == 1
                ? "Converting"
                : "Converting file \(index + 1) of \(plan.outputs.count)"
            await progress.report(ApplicationJobProgressUpdate(
                progress: itemIndex / outputCount,
                stage: fallbackStage,
                activeSourceIndex: index,
                activeSourceProgress: 0
            ))
            guard !cancellationRequested.contains(jobID) else {
                return .cancelled(diagnostic: "Conversion cancelled.", outputURLs: completedOutputs)
            }
            let (progressStream, progressContinuation) = AsyncStream.makeStream(
                of: (Double, String?).self,
                bufferingPolicy: .bufferingNewest(1)
            )
            let progressForwarder = Task {
                var maxItemProgress = 0.0
                for await (boundedProgress, status) in progressStream {
                    maxItemProgress = max(maxItemProgress, boundedProgress)
                    await progress.report(ApplicationJobProgressUpdate(
                        progress: (itemIndex + maxItemProgress) / outputCount,
                        stage: status ?? fallbackStage,
                        activeSourceIndex: index,
                        activeSourceProgress: maxItemProgress
                    ))
                }
            }
            let progressSink = ApplicationFFmpegProgressSink { itemProgress, status in
                let boundedProgress = min(max(itemProgress, 0), 1)
                progressContinuation.yield((boundedProgress, status))
            }
            let result = await runner.run(conversion, progressSink)
            progressContinuation.finish()
            await progressForwarder.value

            switch result {
            case .succeeded:
                if runner.validatesPlannedOutput,
                   !FileManager.default.fileExists(atPath: output.outputURL.path) {
                    return .failed(diagnostic: "FFmpeg completed without creating the planned output.", outputURLs: completedOutputs)
                }
                completedOutputs.append(output.outputURL)
                do {
                    try await progress.checkpoint(outputURLs: completedOutputs)
                } catch {
                    return .failed(
                        diagnostic: "Unable to save completed conversion outputs: \(error.localizedDescription)",
                        outputURLs: completedOutputs
                    )
                }
            case .failed(let diagnostic):
                if cancellationRequested.contains(jobID) {
                    return .cancelled(diagnostic: "Conversion cancelled.", outputURLs: completedOutputs)
                }
                return .failed(diagnostic: diagnostic, outputURLs: completedOutputs)
            }
            // A successful runner result is authoritative even if cancellation
            // arrived after publication. Retain that output, then stop the batch.
            if cancellationRequested.contains(jobID) {
                return .cancelled(diagnostic: "Conversion cancelled.", outputURLs: completedOutputs)
            }
        }

        return .succeeded(outputURLs: completedOutputs)
    }

    private func cancel(jobID: ApplicationJobID) async {
        guard activeJobID == nil || activeJobID == jobID else { return }
        guard !cancellationRequested.contains(jobID) else { return }
        cancellationRequested.insert(jobID)
        if activeJobID == jobID {
            await runner.cancel()
        }
    }

    private static func makeConversion(
        plan: ApplicationConversionPlan,
        output: ApplicationPlannedOutput
    ) throws -> ApplicationFFmpegConversion {
        let settings = plan.request.presetSettings
        let executionSettings = plan.request.executionSettings
        let sourceSettings = plan.request.sourceSettings?.first {
            $0.sourceURL == output.sourceURL
        }
        let defaults = try ApplicationExecutionDefaults(settings: settings)
        let directoryOutput = settings.outputIsDirectory == true
        var conversionRequest = ConversionRequest(
            inputURL: output.sourceURL,
            // FFMPEGConverter takes an output base name and appends the captured
            // container extension itself. The plan already names the final file.
            outputURL: directoryOutput ? output.outputURL : output.outputURL.deletingPathExtension(),
            preset: plan.request.presetID.exportPreset,
            requiredOutputURL: output.outputURL,
            comment: sourceSettings?.comment ?? "",
            metadataEditorSettings: sourceSettings?.metadataEditorSettings,
            includeDateTag: sourceSettings?.includeDateTag
                ?? executionSettings?.includeDateTag
                ?? false,
            trimStart: sourceSettings?.trimStart,
            trimEnd: sourceSettings?.trimEnd,
            audioRoutingConfig: sourceSettings?.audioRoutingConfig,
            cropConfig: sourceSettings?.cropConfig,
            timecodeConfig: sourceSettings.map(\.timecodeConfig)
                ?? executionSettings?.timecodeConfig,
            isMuted: sourceSettings?.isMuted ?? false
        )
#if DEBUG
        // Keep the shared-service cancellation UI test on a real subprocess
        // while preventing its small generated fixture from completing before
        // automation can issue the cancellation request.
        if ProcessInfo.processInfo.environment["AMC_UI_TEST_REALTIME_INPUT"] == "1" {
            conversionRequest.customInputArguments = ["-re", "-i", output.sourceURL.path]
        }
#endif
        return ApplicationFFmpegConversion(
            request: conversionRequest,
            av2Settings: settings.capturedAV2,
            dcpSettings: settings.capturedDCP,
            imfSettings: settings.capturedIMF,
            imageSequenceSettings: settings.capturedImageSequence,
            audioOnlySettings: plan.request.presetID == .audioOnly
                ? AudioOnlySettings(defaults: defaults.value) : nil,
            codecSettings: settings.capturedCodec ?? CodecExportSettings(
                preset: plan.request.presetID.exportPreset,
                defaults: defaults.value
            ),
            subtitleSettings: SubtitleExportSettings(defaults: defaults.value),
            commentSettings: executionSettings?.comment.value
        )
    }
}

private final class ApplicationExecutionDefaults {
    let value: UserDefaults
    private let suiteName: String

    init(settings: ApplicationPresetSettings) throws {
        let suiteName = "ApplicationFFmpegJobExecutor.\(UUID().uuidString)"
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            throw ApplicationExecutionSettingsError.defaultsUnavailable
        }
        defaults.removePersistentDomain(forName: suiteName)
        self.suiteName = suiteName

        defaults.set(settings.preserveMetadata, forKey: AppConstants.preserveMetadataPreferenceKey)
        defaults.set(settings.keepSubtitles, forKey: AppConstants.keepSubtitlesKey)
        try Self.populatePresetSettings(settings, defaults: defaults)
        value = defaults
    }

    deinit {
        value.removePersistentDomain(forName: suiteName)
    }

    private static func populatePresetSettings(
        _ settings: ApplicationPresetSettings,
        defaults: UserDefaults
    ) throws {
        switch settings.presetID {
        case .videoLoop, .videoLoopWithSound, .animatedStill, .av1,
             .tvHEVC, .tvAVCIntra, .xdcamHD422, .dnxhr, .cineform, .vp9:
            guard settings.capturedCodec != nil else {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
        case .av2:
            guard settings.capturedAV2 != nil else {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
        case .imageSequence:
            guard settings.capturedImageSequence != nil else {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
        case .dcp:
            guard settings.capturedDCP != nil else {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
        case .imfJ2K, .imfProRes:
            guard settings.capturedIMF != nil else {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
        case .h264:
            try populateCodecSettings(
                settings, defaults: defaults,
                containerKey: AppConstants.h264ContainerKey,
                encoderKey: AppConstants.h264EncoderKey,
                qualityKey: AppConstants.h264QualityKey,
                bitrateKey: AppConstants.h264BitrateKey,
                speedKey: AppConstants.h264SpeedKey,
                resolutionKey: AppConstants.h264ResolutionLimitKey,
                audioFormatKey: AppConstants.h264AudioFormatKey,
                audioBitrateKey: AppConstants.h264AudioBitrateKey
            )
        case .hevc:
            try populateCodecSettings(
                settings, defaults: defaults,
                containerKey: AppConstants.h265ContainerKey,
                encoderKey: AppConstants.h265EncoderKey,
                qualityKey: AppConstants.h265QualityKey,
                bitrateKey: AppConstants.h265BitrateKey,
                speedKey: AppConstants.h265SpeedKey,
                resolutionKey: AppConstants.h265ResolutionLimitKey,
                audioFormatKey: AppConstants.h265AudioFormatKey,
                audioBitrateKey: AppConstants.h265AudioBitrateKey
            )
        case .proRes:
            guard let video = settings.video,
                  video.encoderID == .proResVideoToolbox,
                  video.quality == nil,
                  video.bitrate == nil,
                  video.speed == nil,
                  video.maximumHeight == nil,
                  let profileID = video.profileID,
                  let profile = proResProfile(for: profileID),
                  settings.containerID == .mov,
                  settings.audio?.codecID == .pcm24,
                  settings.audio?.bitrate == nil else {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
            defaults.set(profile.rawValue, forKey: AppConstants.proResProfileKey)
        case .proxy:
            guard let video = settings.video,
                  let codec = proxyCodec(for: video.encoderID),
                  let resolution = proxyResolution(maximumHeight: video.maximumHeight),
                  settings.containerID == (codec == .dnxhd ? .mxf : .mov),
                  video.profileID == proxyProfile(for: codec),
                  video.quality == nil,
                  video.speed == nil,
                  video.bitrate == (codec == .hevc ? resolution.bitrate : nil),
                  settings.audio?.codecID == .pcm24,
                  settings.audio?.bitrate == nil else {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
            defaults.set(codec.rawValue, forKey: AppConstants.proxyCodecKey)
            defaults.set(resolution.rawValue, forKey: AppConstants.proxyResolutionLimitKey)
        case .audioOnly:
            try populateAudioOnlySettings(settings, defaults: defaults)
        case .streamCopy:
            guard settings.video?.encoderID == .streamCopy,
                  settings.video?.profileID == nil,
                  settings.video?.quality == nil,
                  settings.video?.bitrate == nil,
                  settings.video?.speed == nil,
                  settings.video?.maximumHeight == nil,
                  settings.audio?.codecID == .streamCopy,
                  settings.audio?.bitrate == nil,
                  let container = streamCopyContainer(for: settings.containerID) else {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
            defaults.set(container.rawValue, forKey: AppConstants.streamCopyContainerKey)
        }
    }

    private static func populateCodecSettings(
        _ settings: ApplicationPresetSettings,
        defaults: UserDefaults,
        containerKey: String,
        encoderKey: String,
        qualityKey: String,
        bitrateKey: String,
        speedKey: String,
        resolutionKey: String,
        audioFormatKey: String,
        audioBitrateKey: String
    ) throws {
        guard let video = settings.video,
              let audio = settings.audio,
              let container = codecContainer(for: settings.containerID),
              let resolution = CodecResolutionLimit.allCases.first(where: {
                  $0.maxHeight == video.maximumHeight
              }),
              let audioFormat = codecAudioFormat(for: audio.codecID),
              video.profileID == (settings.presetID == .h264 ? .h264High : .hevcMain10),
              audioFormat != .opus || container == .mkv else {
            throw ApplicationExecutionSettingsError.invalidPresetSettings
        }
        defaults.set(container.rawValue, forKey: containerKey)
        defaults.set(resolution.rawValue, forKey: resolutionKey)
        defaults.set(audioFormat.rawValue, forKey: audioFormatKey)

        if audioFormat.requiresBitrate {
            guard let bitrate = audio.bitrate,
                  let resolvedBitrate = audioBitrate(for: bitrate) else {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
            defaults.set(resolvedBitrate.rawValue, forKey: audioBitrateKey)
        } else if audio.bitrate != nil {
            throw ApplicationExecutionSettingsError.invalidPresetSettings
        }

        switch video.encoderID {
        case .libx264, .libx265:
            let expectedEncoder: ApplicationVideoEncoderID = settings.presetID == .h264
                ? .libx264 : .libx265
            guard video.encoderID == expectedEncoder,
                  let quality = video.quality,
                  let resolvedQuality = CodecQualityLevel.allCases.first(where: {
                      $0.crfValue == quality
                  }),
                  let speed = video.speed,
                  let resolvedSpeed = EncodingSpeed.allCases.first(where: {
                      $0.ffmpegPreset == speed
                  }),
                  video.bitrate == nil else {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
            defaults.set(
                settings.presetID == .h264 ? H264Encoder.software.rawValue : H265Encoder.software.rawValue,
                forKey: encoderKey
            )
            defaults.set(resolvedQuality.rawValue, forKey: qualityKey)
            defaults.set(resolvedSpeed.rawValue, forKey: speedKey)
        case .h264VideoToolbox, .hevcVideoToolbox:
            let expectedEncoder: ApplicationVideoEncoderID = settings.presetID == .h264
                ? .h264VideoToolbox : .hevcVideoToolbox
            guard video.encoderID == expectedEncoder,
                  let bitrate = video.bitrate,
                  video.quality == nil,
                  video.speed == nil else {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
            defaults.set(
                settings.presetID == .h264 ? H264Encoder.hardware.rawValue : H265Encoder.hardware.rawValue,
                forKey: encoderKey
            )
            defaults.set(bitrate, forKey: bitrateKey)
        default:
            throw ApplicationExecutionSettingsError.invalidPresetSettings
        }
    }

    private static func populateAudioOnlySettings(
        _ settings: ApplicationPresetSettings,
        defaults: UserDefaults
    ) throws {
        guard settings.video == nil, let audio = settings.audio else {
            throw ApplicationExecutionSettingsError.invalidPresetSettings
        }
        let format: AudioOnlyFormat
        switch settings.containerID {
        case .wav:
            format = .wav
            guard let depth = audioBitDepth(for: audio.codecID), audio.bitrate == nil else {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
            defaults.set(depth.rawValue, forKey: AppConstants.audioOnlyBitDepthKey)
        case .m4a:
            format = .aac
            guard audio.codecID == .aac,
                  let bitrate = audio.bitrate.flatMap(audioBitrate(for:)) else {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
            defaults.set(bitrate.rawValue, forKey: AppConstants.audioOnlyAACBitrateKey)
        case .mp4:
            format = .mp4
            guard let codec = audioOnlyMP4Codec(for: audio.codecID) else {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
            defaults.set(codec.rawValue, forKey: AppConstants.audioOnlyMP4CodecKey)
            if codec.requiresBitrate {
                guard let bitrate = audio.bitrate.flatMap(audioBitrate(for:)) else {
                    throw ApplicationExecutionSettingsError.invalidPresetSettings
                }
                defaults.set(bitrate.rawValue, forKey: AppConstants.audioOnlyMP4BitrateKey)
            } else if audio.bitrate != nil {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
        case .flac:
            format = .flac
            guard audio.codecID == .flac, audio.bitrate == nil else {
                throw ApplicationExecutionSettingsError.invalidPresetSettings
            }
        default:
            throw ApplicationExecutionSettingsError.invalidPresetSettings
        }
        defaults.set(format.rawValue, forKey: AppConstants.audioOnlyFormatKey)
    }

    private static func codecContainer(for id: ApplicationContainerID) -> CodecContainer? {
        switch id {
        case .mp4: .mp4
        case .mov: .mov
        case .mkv: .mkv
        default: nil
        }
    }

    private static func codecAudioFormat(for id: ApplicationAudioCodecID) -> CodecAudioFormat? {
        switch id {
        case .aac: .aac
        case .opus: .opus
        case .pcm16: .pcm16
        case .pcm24: .pcm24
        case .pcm32: .pcm32
        default: nil
        }
    }

    private static func audioBitrate(for ffmpegValue: String) -> AudioBitrate? {
        AudioBitrate.allCases.first { $0.ffmpegValue == ffmpegValue }
    }

    private static func audioBitDepth(for id: ApplicationAudioCodecID) -> AudioOnlyBitDepth? {
        switch id {
        case .pcm16: .pcm16
        case .pcm24: .pcm24
        case .pcm32: .pcm32
        default: nil
        }
    }

    private static func audioOnlyMP4Codec(for id: ApplicationAudioCodecID) -> AudioOnlyMP4Codec? {
        switch id {
        case .aac: .aac
        case .pcm16: .pcm16
        case .pcm24: .pcm24
        case .pcm32: .pcm32
        default: nil
        }
    }

    private static func proResProfile(for id: ApplicationVideoProfileID) -> ProResProfile? {
        switch id {
        case .proResProxy: .proxy
        case .proResLT: .lt
        case .proRes422: .standard
        case .proResHQ: .hq
        case .proRes4444: .fourFourFourFour
        case .proRes4444XQ: .fourFourFourFourXQ
        default: nil
        }
    }

    private static func proxyCodec(for id: ApplicationVideoEncoderID) -> ProxyCodec? {
        switch id {
        case .hevcVideoToolbox: .hevc
        case .proResVideoToolbox: .prores
        case .dnxhd: .dnxhd
        default: nil
        }
    }

    private static func proxyProfile(for codec: ProxyCodec) -> ApplicationVideoProfileID {
        switch codec {
        case .hevc: .hevcMain10
        case .prores: .proResProxy
        case .dnxhd: .dnxhrLB
        }
    }

    private static func proxyResolution(maximumHeight: Int?) -> ProxyResolutionLimit? {
        ProxyResolutionLimit.allCases.first { $0.maxHeight == maximumHeight }
    }

    private static func streamCopyContainer(for id: ApplicationContainerID) -> StreamCopyContainer? {
        switch id {
        case .source: .keepCurrent
        case .mov: .mov
        case .mp4: .mp4
        case .mkv: .mkv
        default: nil
        }
    }
}

private enum ApplicationExecutionSettingsError: LocalizedError {
    case defaultsUnavailable
    case invalidPresetSettings

    var errorDescription: String? {
        switch self {
        case .defaultsUnavailable:
            "Unable to create isolated conversion settings."
        case .invalidPresetSettings:
            "The accepted preset settings cannot be represented by the conversion engine."
        }
    }
}

enum ApplicationFileAccessMode: Equatable, Sendable {
    case read
    case write
}

enum ApplicationDefaultOutputFolder {
    static func currentURL(defaults: UserDefaults = .standard) -> URL {
        let savedPath = defaults.string(forKey: "outputFolder")
        let path = savedPath.flatMap { NSString(string: $0).isAbsolutePath ? $0 : nil }
            ?? AppConstants.defaultOutputDirectory.path
        return URL(fileURLWithPath: path, isDirectory: true).standardizedFileURL
    }
}

/// A balanced security-scope lease. Planning and submission retain all source
/// and destination grants for the full filesystem validation operation.
final class ApplicationFileAccessLease: @unchecked Sendable {
    private let lock = NSLock()
    private var releaseAction: (@Sendable () -> Void)?

    init(release: @escaping @Sendable () -> Void) {
        releaseAction = release
    }

    func release() {
        lock.lock()
        let action = releaseAction
        releaseAction = nil
        lock.unlock()
        action?()
    }

    deinit {
        release()
    }
}

struct ApplicationFileAccessAuthorizer: Sendable {
    typealias Acquire = @Sendable (URL, ApplicationFileAccessMode) -> ApplicationFileAccessLease?

    let acquire: Acquire

    static let live = storedBookmarks(
        using: .shared,
        additionalReadFolders: .agentSourceFolders,
        defaultOutputFolder: { ApplicationDefaultOutputFolder.currentURL() }
    )

    static func storedBookmarks(
        using manager: SecurityScopedBookmarkManager,
        additionalReadFolders: SecurityScopedBookmarkManager? = nil,
        defaultOutputFolder: (@Sendable () -> URL?)? = nil
    ) -> Self {
        ApplicationFileAccessAuthorizer { url, mode in
            let access = manager.startAccessingStoredBookmark(
                containing: url,
                requiresWriteAccess: mode == .write
            )
            guard case .none = access else {
                return ApplicationFileAccessLease {
                    manager.stopAccessing(access)
                }
            }
            if mode == .read, let additionalReadFolders {
                let folderAccess = additionalReadFolders.startAccessingStoredBookmark(
                    containing: url,
                    requiresWriteAccess: false
                )
                guard case .none = folderAccess else {
                    return ApplicationFileAccessLease {
                        additionalReadFolders.stopAccessing(folderAccess)
                    }
                }
            }
            // The app's configured output folder is already its intended write
            // destination. Older installs may have this preference without a
            // saved bookmark; filesystem validation still checks writability.
            if mode == .write,
               let defaultOutputFolder = defaultOutputFolder?(),
               url.standardizedFileURL.resolvingSymlinksInPath()
                   == defaultOutputFolder.standardizedFileURL.resolvingSymlinksInPath() {
                return ApplicationFileAccessLease {}
            }
            return nil
        }
    }

    /// Explicit opt-out for isolated tests whose temporary paths do not carry
    /// stored security-scoped bookmarks.
    static let unrestricted = ApplicationFileAccessAuthorizer { _, _ in
        ApplicationFileAccessLease {}
    }
}

/// Serializes conversion engines shared by application jobs and legacy manual
/// work. Admission is FIFO; a waiter owns the gate only after it is resumed.
actor ApplicationConversionExecutionGate {
    static let shared = ApplicationConversionExecutionGate()

    private var owner: UUID?
    private var waiters: [(id: UUID, continuation: CheckedContinuation<UUID, Never>)] = []

    func acquire() async -> UUID {
        let id = UUID()
        if owner == nil {
            owner = id
            return id
        }
        return await withCheckedContinuation { continuation in
            waiters.append((id, continuation))
        }
    }

    func release(_ id: UUID) {
        guard owner == id else { return }
        if waiters.isEmpty {
            owner = nil
        } else {
            let next = waiters.removeFirst()
            owner = next.id
            next.continuation.resume(returning: next.id)
        }
    }

    func waitingCount() -> Int {
        waiters.count
    }
}

/// Owns transport-neutral plans, submit-time validation, output reservations,
/// serialized execution handoff, and job lifecycle state. The injected executor
/// keeps this boundary testable without SwiftUI bindings or helper processes.
actor ApplicationJobService {
    typealias SourceIdentityProvider = @Sendable (URL) throws -> ApplicationSourceIdentity
    typealias ItemExistsProvider = @Sendable (URL) -> Bool

    static let shared = ApplicationJobService(
        store: .live,
        executor: ApplicationFFmpegJobExecutor.shared.jobExecutor,
        executionGate: .shared
    )

    private let registry: ApplicationJobRegistry
    private let sourceIdentityProvider: SourceIdentityProvider
    private let itemExists: ItemExistsProvider
    private let fileAccessAuthorizer: ApplicationFileAccessAuthorizer
    private let executor: ApplicationJobExecutor?
    private let executionGate: ApplicationConversionExecutionGate
    // Registry calls suspend this actor. Keep validation, reservation, persistence,
    // and enqueueing together so competing submissions cannot both claim a path.
    private let submissionGate = ApplicationConversionExecutionGate()
    // Startup also suspends on the registry. Every entry point must wait until
    // recovery finishes before reading or mutating the restored state.
    private let restorationGate = ApplicationConversionExecutionGate()
    private let planLifetime: TimeInterval
    private let recordRetentionLifetime: TimeInterval
    private let store: ApplicationJobStore?
    private var didRestore = false
    private var recoveryNeedsPersistence = false
    private var plans: [ApplicationPlanID: ApplicationConversionPlan] = [:]
    private var submittedPlans: [ApplicationPlanID: ApplicationJobAcceptance] = [:]
    private var reservedOutputs: [URL: ApplicationJobID] = [:]
    private var outputsByJob: [ApplicationJobID: Set<URL>] = [:]
    private var pendingExecutions: [(jobID: ApplicationJobID, plan: ApplicationConversionPlan)] = []
    // Preserve the execution handoff when acceptance succeeds but saving fails.
    // A submission retry must durably save the job before enqueueing it once.
    private var pendingSubmissionHandoffs: [ApplicationJobID: ApplicationConversionPlan] = [:]
    private var isExecutionDraining = false
    private var activeExecutionJobID: ApplicationJobID?
    private var cancellationSignals: Set<ApplicationJobID> = []
    private var recordObservers: [UUID: AsyncStream<[ApplicationJobRecord]>.Continuation] = [:]

    init(
        registry: ApplicationJobRegistry = ApplicationJobRegistry(),
        planLifetime: TimeInterval = 15 * 60,
        recordRetentionLifetime: TimeInterval = 30 * 24 * 60 * 60,
        store: ApplicationJobStore? = nil,
        fileAccessAuthorizer: ApplicationFileAccessAuthorizer = .live,
        executor: ApplicationJobExecutor? = nil,
        executionGate: ApplicationConversionExecutionGate = ApplicationConversionExecutionGate(),
        sourceIdentityProvider: SourceIdentityProvider? = nil,
        itemExists: @escaping ItemExistsProvider = {
            // fileExists follows symlinks, so a dangling link needs a separate check.
            FileManager.default.fileExists(atPath: $0.path)
                || (try? FileManager.default.destinationOfSymbolicLink(atPath: $0.path)) != nil
        }
    ) {
        self.registry = registry
        self.planLifetime = planLifetime
        self.recordRetentionLifetime = recordRetentionLifetime
        self.store = store
        self.fileAccessAuthorizer = fileAccessAuthorizer
        self.executor = executor
        self.executionGate = executionGate
        self.sourceIdentityProvider = sourceIdentityProvider ?? Self.liveSourceIdentity
        self.itemExists = itemExists
    }

    /// Loads the last atomically published snapshot once per service lifetime.
    /// Accepted work is not restarted: every queued/running/cancelling record is
    /// made terminal and remains available to reconnecting clients.
    @discardableResult
    func restorePersistedState(
        now: Date = Date(),
        interruptionDiagnostic: String = "Application restarted before the conversion completed."
    ) async throws -> [ApplicationJobRecord] {
        let gateID = await restorationGate.acquire()
        do {
            let records = try await restoreHoldingGate(
                now: now, interruptionDiagnostic: interruptionDiagnostic
            )
            await restorationGate.release(gateID)
            return records
        } catch {
            await restorationGate.release(gateID)
            throw error
        }
    }

    /// Request validation tightens between builds (and other builds share this
    /// file). One stale entry must not block every new submission, so entries
    /// whose requests no longer validate are dropped together with their
    /// submission links; structural damage still fails the whole restore.
    private static func droppingRequestsThatNoLongerValidate(
        _ snapshot: ApplicationJobPersistenceSnapshot
    ) -> ApplicationJobPersistenceSnapshot {
        func isValid(_ request: ApplicationConversionRequest) -> Bool {
            (try? ApplicationJobRegistry.validate(request)) != nil
        }
        let invalidPlanIDs = Set(snapshot.plans.filter { !isValid($0.request) }.map(\.id))
        let invalidJobIDs = Set(snapshot.records.filter { !isValid($0.request) }.map(\.id))
        guard !invalidPlanIDs.isEmpty || !invalidJobIDs.isEmpty else { return snapshot }
        // A plan linked to a dropped record (or vice versa) cannot restore alone.
        let droppedLinks = snapshot.submittedPlans.filter {
            invalidPlanIDs.contains($0.planID) || invalidJobIDs.contains($0.jobID)
        }
        let droppedPlanIDs = invalidPlanIDs.union(droppedLinks.map(\.planID))
        let droppedJobIDs = invalidJobIDs.union(droppedLinks.map(\.jobID))
        return ApplicationJobPersistenceSnapshot(
            schemaVersion: snapshot.schemaVersion,
            records: snapshot.records.filter { !droppedJobIDs.contains($0.id) },
            plans: snapshot.plans.filter { !droppedPlanIDs.contains($0.id) },
            submittedPlans: snapshot.submittedPlans.filter {
                !droppedPlanIDs.contains($0.planID) && !droppedJobIDs.contains($0.jobID)
            }
        )
    }

    private func restoreHoldingGate(
        now: Date,
        interruptionDiagnostic: String
    ) async throws -> [ApplicationJobRecord] {
        guard !didRestore else {
            if recoveryNeedsPersistence {
                try await persistAndPublishRecords()
                recoveryNeedsPersistence = false
            }
            return []
        }
        guard let store, let loaded = try store.load() else {
            didRestore = true
            return []
        }
        guard loaded.schemaVersion == ApplicationJobPersistenceSnapshot.currentSchemaVersion else {
            throw ApplicationJobPersistenceError.unsupportedSchema(loaded.schemaVersion)
        }
        let snapshot = Self.droppingRequestsThatNoLongerValidate(loaded)

        // Validate the complete snapshot before replacing any live state. Queue
        // observers can read the registry even when recovery reports an error.
        var restoredPlans: [ApplicationPlanID: ApplicationConversionPlan] = [:]
        for plan in snapshot.plans {
            guard plan.schemaVersion == ApplicationConversionPlan.currentSchemaVersion else {
                throw ApplicationJobPersistenceError.unsupportedSchema(plan.schemaVersion)
            }
            try ApplicationJobRegistry.validate(plan.request)
            guard restoredPlans[plan.id] == nil else {
                throw ApplicationJobPersistenceError.duplicatePlanID(plan.id)
            }
            restoredPlans[plan.id] = plan
        }
        let restoredRecords = snapshot.records.reduce(into: [ApplicationJobID: ApplicationJobRecord]()) {
            $0[$1.id] = $1
        }
        var restoredSubmissions: [ApplicationPlanID: ApplicationJobAcceptance] = [:]
        for submitted in snapshot.submittedPlans {
            guard let plan = restoredPlans[submitted.planID] else {
                throw ApplicationJobPersistenceError.missingSubmittedPlan(submitted.planID)
            }
            guard restoredSubmissions[submitted.planID] == nil else {
                throw ApplicationJobPersistenceError.duplicateSubmittedPlan(submitted.planID)
            }
            guard let record = restoredRecords[submitted.jobID] else {
                throw ApplicationJobPersistenceError.missingSubmittedJob(submitted.jobID)
            }
            // A link can refer to the original request or an equivalent retry
            // accepted under the same requester-scoped idempotency key.
            let isEquivalentRetry = plan.request.idempotencyKey != nil
                && plan.request.idempotencyKey == record.request.idempotencyKey
                && plan.request.hasSamePayload(as: record.request)
            guard plan.request == record.request || isEquivalentRetry else {
                throw ApplicationJobPersistenceError.mismatchedSubmittedRequest(submitted.planID)
            }
            restoredSubmissions[submitted.planID] = ApplicationJobAcceptance(
                record: record,
                wasAlreadyAccepted: false
            )
        }

        for plan in snapshot.plans {
            let sourceURLs = plan.request.sourceURLs.map(\.standardizedFileURL)
            guard plan.sources.map(\.url) == sourceURLs,
                  plan.outputs.map(\.sourceURL) == plan.request.sourceURLs,
                  plan.outputs.count == sourceURLs.count else {
                throw ApplicationJobPersistenceError.invalidPlanContents(plan.id)
            }
            var uniqueOutputs = Set<URL>()
            for (index, output) in plan.outputs.enumerated() {
                let destination = Self.destinationFolderURL(for: plan.request, sourceIndex: index)
                    .standardizedFileURL
                let outputURL = output.outputURL.standardizedFileURL
                // Preserve the accepted filename: date templates may have been
                // resolved in a different timezone before the app restarted.
                guard output.outputURL.isFileURL,
                      outputURL.deletingLastPathComponent().path == destination.path,
                      uniqueOutputs.insert(outputURL).inserted else {
                    throw ApplicationJobPersistenceError.invalidPlanContents(plan.id)
                }
            }
        }

        for record in snapshot.records {
            // Older snapshots can lack retained plans. Validate against frozen
            // names only when the original accepted plan is still available;
            // equivalent retry plans may have different date-based filenames.
            let originalPlans = snapshot.plans.filter {
                restoredSubmissions[$0.id]?.record.id == record.id && $0.request == record.request
            }
            guard let originalPlan = originalPlans.min(by: {
                if $0.createdAt != $1.createdAt { return $0.createdAt < $1.createdAt }
                return $0.id.description < $1.id.description
            }) else { continue }
            let expected = originalPlan.outputs.map { $0.outputURL.standardizedFileURL }
            let actual = record.outputURLs.map(\.standardizedFileURL)
            guard record.outputURLs.allSatisfy(\.isFileURL),
                  actual.count <= expected.count,
                  actual == Array(expected.prefix(actual.count)),
                  record.state != .succeeded || actual == expected,
                  record.state != .queued || actual.isEmpty else {
                throw ApplicationJobPersistenceError.invalidJobOutputs(record.id)
            }
        }

        // The registry validates records and idempotency identities atomically.
        // No throwing validation remains after it commits the restored records.
        try await registry.restore(snapshot.records)
        plans = restoredPlans
        submittedPlans = restoredSubmissions
        didRestore = true
        let interrupted = await registry.interruptInFlightJobs(
            diagnostic: interruptionDiagnostic,
            now: now
        )
        await removeExpiredState(now: now)
        // Keep recovered results visible even if saving fails, and require the
        // next caller to retry that save without loading or interrupting again.
        recoveryNeedsPersistence = true
        try await persistAndPublishRecords()
        recoveryNeedsPersistence = false
        return interrupted
    }

    /// Publishes the authoritative application queue to UI observers. A newest-only
    /// buffer keeps progress updates from building an unbounded backlog when the UI
    /// is temporarily busy or no window is visible.
    func recordUpdates() async -> AsyncStream<[ApplicationJobRecord]> {
        let observerID = UUID()
        let (stream, continuation) = AsyncStream.makeStream(
            of: [ApplicationJobRecord].self,
            bufferingPolicy: .bufferingNewest(1)
        )
        recordObservers[observerID] = continuation
        continuation.onTermination = { @Sendable [weak self] _ in
            Task { await self?.removeRecordObserver(observerID) }
        }
        continuation.yield(await registry.allRecords())
        return stream
    }

    func plan(
        _ request: ApplicationConversionRequest,
        now: Date = Date()
    ) async throws -> ApplicationConversionPlan {
        try await ensureRestored(now: now)
        try ApplicationJobRegistry.validate(request)
        let accessLeases = try acquireAccess(for: request)
        defer { accessLeases.forEach { $0.release() } }
        for destinationURL in Self.destinationFolderURLs(for: request) {
            try Self.validateDestination(destinationURL)
        }
        let sources = try request.sourceURLs.map { sourceURL in
            let normalized = sourceURL.standardizedFileURL
            do {
                return try sourceIdentityProvider(normalized)
            } catch {
                throw ApplicationJobError.sourceUnavailable(normalized)
            }
        }
        let outputs = try Self.plannedOutputs(for: request)

        var uniqueOutputs = Set<URL>()
        for output in outputs {
            let normalized = Self.outputReservationIdentity(output.outputURL)
            guard uniqueOutputs.insert(normalized).inserted else {
                throw ApplicationJobError.duplicateOutput(output.outputURL)
            }
        }

        let warnings = outputs.compactMap { output in
            itemExists(output.outputURL)
                ? ApplicationPlanWarning(code: .outputAlreadyExists, url: output.outputURL)
                : nil
        }
        let plan = ApplicationConversionPlan(
            schemaVersion: ApplicationConversionPlan.currentSchemaVersion,
            id: ApplicationPlanID(),
            request: request,
            createdAt: now,
            expiresAt: now.addingTimeInterval(planLifetime),
            sources: sources,
            outputs: outputs,
            warnings: warnings
        )
        plans[plan.id] = plan
        if await removeExpiredState(now: now) > 0 {
            // Retention can remove visible jobs as well as plans. Publish the
            // authoritative queue even when saving the cleanup fails.
            try await persistAndPublishRecords()
        } else {
            try await persist()
        }
        return plan
    }

    /// Rechecks source identity and output ownership immediately before accepting
    /// work. Retrying a plan that was already submitted returns its original job.
    func submit(
        planID: ApplicationPlanID,
        now: Date = Date()
    ) async throws -> ApplicationJobAcceptance {
        let admissionID = await submissionGate.acquire()
        do {
            let acceptance = try await submitHoldingGate(planID: planID, now: now)
            await submissionGate.release(admissionID)
            return acceptance
        } catch {
            await submissionGate.release(admissionID)
            throw error
        }
    }

    private func submitHoldingGate(
        planID: ApplicationPlanID,
        now: Date
    ) async throws -> ApplicationJobAcceptance {
        try await ensureRestored(now: now)
        if let accepted = submittedPlans[planID] {
            let currentRecord = await registry.record(for: accepted.record.id) ?? accepted.record
            try await persistAndPublishRecords()
            finishSubmissionHandoff(jobID: currentRecord.id)
            return ApplicationJobAcceptance(record: currentRecord, wasAlreadyAccepted: true)
        }
        guard let plan = plans[planID] else {
            throw ApplicationJobError.unknownPlan(planID)
        }
        if let record = try await registry.acceptedRecord(for: plan.request) {
            let accepted = ApplicationJobAcceptance(record: record, wasAlreadyAccepted: true)
            submittedPlans[planID] = accepted
            try await persistAndPublishRecords()
            finishSubmissionHandoff(jobID: record.id)
            return accepted
        }
        guard now <= plan.expiresAt else {
            throw ApplicationJobError.expiredPlan(planID)
        }

        let accessLeases = try acquireAccess(for: plan.request)
        defer { accessLeases.forEach { $0.release() } }
        for destinationURL in Self.destinationFolderURLs(for: plan.request) {
            try Self.validateDestination(destinationURL)
        }

        for captured in plan.sources {
            let current: ApplicationSourceIdentity
            do {
                current = try sourceIdentityProvider(captured.url)
            } catch {
                throw ApplicationJobError.sourceUnavailable(captured.url)
            }
            guard current == captured else {
                throw ApplicationJobError.sourceChanged(captured.url)
            }
        }

        var normalizedOutputs = Set<URL>()
        for output in plan.outputs {
            let normalized = Self.outputReservationIdentity(output.outputURL)
            guard normalizedOutputs.insert(normalized).inserted else {
                throw ApplicationJobError.duplicateOutput(output.outputURL)
            }
            guard !itemExists(output.outputURL), reservedOutputs[normalized] == nil else {
                throw ApplicationJobError.outputCollision(output.outputURL)
            }
        }

        let accepted = try await registry.accept(plan.request, now: now)
        for output in normalizedOutputs {
            reservedOutputs[output] = accepted.record.id
        }
        outputsByJob[accepted.record.id, default: []].formUnion(normalizedOutputs)
        submittedPlans[planID] = accepted
        pendingSubmissionHandoffs[accepted.record.id] = plan
        // Acceptance already owns the output reservation, even if saving fails.
        // Publish it so the user can inspect or cancel the pending job, but only
        // hand it to the executor after the persistence boundary succeeds.
        try await persistAndPublishRecords()
        finishSubmissionHandoff(jobID: accepted.record.id)
        return accepted
    }

    /// Plans and accepts a first-party request through the same validation and
    /// persistence boundary used by MCP. Keeping this operation on the actor
    /// prevents UI and App Intent adapters from reimplementing plan ownership.
    func planAndSubmit(
        _ request: ApplicationConversionRequest,
        now: Date = Date()
    ) async throws -> ApplicationJobAcceptance {
        let plan = try await plan(request, now: now)
        return try await submit(planID: plan.id, now: now)
    }

    func plan(
        for planID: ApplicationPlanID,
        now: Date = Date()
    ) async throws -> ApplicationConversionPlan? {
        try await ensureRestored(now: now)
        return plans[planID]
    }

    func record(
        for jobID: ApplicationJobID,
        now: Date = Date()
    ) async throws -> ApplicationJobRecord? {
        try await ensureRestored(now: now)
        return await registry.record(for: jobID)
    }

    func allRecords(now: Date = Date()) async throws -> [ApplicationJobRecord] {
        try await ensureRestored(now: now)
        return await registry.allRecords()
    }

    /// Resolves the accepted output list for queue presentation without exposing a
    /// mutable plan or consulting current preferences. Accepted plans are retained
    /// with their jobs; older snapshots may require reconstruction from the request.
    func plannedOutputURLs(
        for jobID: ApplicationJobID,
        now: Date = Date()
    ) async throws -> [URL] {
        try await ensureRestored(now: now)
        guard let record = await registry.record(for: jobID) else { return [] }
        // Equivalent retries can capture a different date and therefore propose
        // different filenames. Only the original request describes accepted work.
        let originalPlans = submittedPlans.compactMap { planID, acceptance in
            guard acceptance.record.id == jobID,
                  let plan = plans[planID],
                  plan.request == record.request else { return nil as ApplicationConversionPlan? }
            return plan
        }
        if let plan = originalPlans.min(by: {
            if $0.createdAt != $1.createdAt { return $0.createdAt < $1.createdAt }
            return $0.id.description < $1.id.description
        }) {
            return plan.outputs.map(\.outputURL)
        }
        return try Self.plannedOutputs(for: record.request).map(\.outputURL)
    }

    @discardableResult
    func transition(
        _ jobID: ApplicationJobID,
        to state: ApplicationJobState,
        outputURLs: [URL] = [],
        diagnostic: String? = nil,
        now: Date = Date()
    ) async throws -> ApplicationJobRecord {
        try await ensureRestored(now: now)
        let record = try await registry.transition(
            jobID, to: state, outputURLs: outputURLs, diagnostic: diagnostic, now: now
        )
        if state.isTerminal {
            releaseOutputReservations(for: jobID)
        }
        try await persistAndPublishRecords()
        return record
    }

    @discardableResult
    func requestCancellation(
        _ jobID: ApplicationJobID,
        now: Date = Date()
    ) async throws -> ApplicationJobRecord {
        try await ensureRestored(now: now)
        let record = try await registry.requestCancellation(jobID, now: now)
        if record.state.isTerminal {
            releaseOutputReservations(for: jobID)
        } else if record.state == .cancelling,
                  activeExecutionJobID == jobID,
                  !cancellationSignals.contains(jobID),
                  let executor {
            cancellationSignals.insert(jobID)
            Task {
                await executor.cancel(jobID)
            }
        }
        try await persistAndPublishRecords()
        return record
    }

    /// Cancels multiple jobs together, cancelling queued jobs before any
    /// currently executing job so queued work never starts while the active
    /// job is tearing down.
    @discardableResult
    func requestCancellation(
        _ jobIDs: some Collection<ApplicationJobID>,
        now: Date = Date()
    ) async throws -> [ApplicationJobRecord] {
        guard !jobIDs.isEmpty else { return [] }
        try await ensureRestored(now: now)
        let uniqueIDs = Array(Set(jobIDs))
        let activeID = activeExecutionJobID
        let ordered = uniqueIDs.sorted { lhs, rhs in
            (lhs == activeID ? 1 : 0) < (rhs == activeID ? 1 : 0)
        }
        var records: [ApplicationJobRecord] = []
        var jobsToSignal: [ApplicationJobID] = []
        for jobID in ordered {
            guard let record = try? await registry.requestCancellation(jobID, now: now) else {
                continue
            }
            records.append(record)
            if record.state.isTerminal {
                releaseOutputReservations(for: jobID)
            } else if record.state == .cancelling,
                      activeExecutionJobID == jobID,
                      !cancellationSignals.contains(jobID) {
                cancellationSignals.insert(jobID)
                jobsToSignal.append(jobID)
            }
        }
        if let executor {
            for jobID in jobsToSignal {
                Task {
                    await executor.cancel(jobID)
                }
            }
        }
        if !records.isEmpty {
            try await persistAndPublishRecords()
        }
        return records
    }

    @discardableResult
    func updateProgress(
        _ jobID: ApplicationJobID,
        progress: Double?,
        stage: String?,
        activeSourceIndex: Int? = nil,
        activeSourceProgress: Double? = nil,
        now: Date = Date()
    ) async throws -> ApplicationJobRecord {
        try await ensureRestored(now: now)
        let record = try await registry.updateProgress(
            jobID,
            progress: progress,
            stage: stage,
            activeSourceIndex: activeSourceIndex,
            activeSourceProgress: activeSourceProgress,
            now: now
        )
        await publishRecords()
        return record
    }

    @discardableResult
    func interruptInFlightJobs(
        diagnostic: String,
        now: Date = Date()
    ) async throws -> [ApplicationJobRecord] {
        try await ensureRestored(now: now)
        let interrupted = await registry.interruptInFlightJobs(diagnostic: diagnostic, now: now)
        for record in interrupted {
            releaseOutputReservations(for: record.id)
        }
        try await persistAndPublishRecords()
        return interrupted
    }

    private func removeRecordObserver(_ observerID: UUID) {
        recordObservers.removeValue(forKey: observerID)
    }

    private func publishRecords() async {
        guard !recordObservers.isEmpty else { return }
        let records = await registry.allRecords()
        for continuation in recordObservers.values {
            continuation.yield(records)
        }
    }

    /// Unsubmitted plans expire after the planning window. Accepted plans retain
    /// their frozen output names and retry links for the lifetime of their job.
    @discardableResult
    private func removeExpiredState(now: Date) async -> Int {
        let cutoff = now.addingTimeInterval(-recordRetentionLifetime)
        let removedJobIDs = await registry.removeTerminalRecords(updatedBefore: cutoff)
        let removedPlanIDs = Set(plans.compactMap { planID, plan in
            if let accepted = submittedPlans[planID] {
                return removedJobIDs.contains(accepted.record.id) ? planID : nil
            }
            return plan.expiresAt < now ? planID : nil
        })
        for planID in removedPlanIDs {
            plans.removeValue(forKey: planID)
            submittedPlans.removeValue(forKey: planID)
        }
        for jobID in removedJobIDs {
            releaseOutputReservations(for: jobID)
        }
        return removedPlanIDs.count + removedJobIDs.count
    }

    /// Registry mutations remain authoritative in memory if the store fails.
    /// Keep queue observers current while still reporting the durability failure
    /// to callers; an idempotent submission retry can save the record later.
    private func persistAndPublishRecords() async throws {
        do {
            try await persist()
        } catch {
            await publishRecords()
            throw error
        }
        await publishRecords()
    }

    private func persist() async throws {
        guard let store else { return }
        let records = await registry.allRecords()
        let snapshot = ApplicationJobPersistenceSnapshot(
            schemaVersion: ApplicationJobPersistenceSnapshot.currentSchemaVersion,
            records: records,
            plans: plans.values.sorted { $0.createdAt < $1.createdAt },
            submittedPlans: submittedPlans.map { planID, acceptance in
                ApplicationSubmittedPlan(planID: planID, jobID: acceptance.record.id)
            }.sorted { $0.planID.description < $1.planID.description }
        )
        try store.save(snapshot)
    }

    private func ensureRestored(now: Date) async throws {
        guard store != nil else { return }
        _ = try await restorePersistedState(now: now)
    }

    private func releaseOutputReservations(for jobID: ApplicationJobID) {
        pendingSubmissionHandoffs.removeValue(forKey: jobID)
        guard let outputs = outputsByJob.removeValue(forKey: jobID) else { return }
        for output in outputs where reservedOutputs[output] == jobID {
            reservedOutputs.removeValue(forKey: output)
        }
    }

    private func finishSubmissionHandoff(jobID: ApplicationJobID) {
        guard let plan = pendingSubmissionHandoffs.removeValue(forKey: jobID) else { return }
        enqueueExecution(jobID: jobID, plan: plan)
    }

    private func enqueueExecution(
        jobID: ApplicationJobID,
        plan: ApplicationConversionPlan
    ) {
        guard executor != nil else { return }
        pendingExecutions.append((jobID, plan))
        guard !isExecutionDraining else { return }
        isExecutionDraining = true
        Task {
            await self.drainExecutionQueue()
        }
    }

    private func drainExecutionQueue() async {
        while !pendingExecutions.isEmpty {
            let pending = pendingExecutions.removeFirst()
            await execute(pending)
        }
        isExecutionDraining = false
    }

    private func execute(
        _ pending: (jobID: ApplicationJobID, plan: ApplicationConversionPlan)
    ) async {
        let gateID = await executionGate.acquire()
        await executeHoldingGate(pending)
        await executionGate.release(gateID)
    }

    private func executeHoldingGate(
        _ pending: (jobID: ApplicationJobID, plan: ApplicationConversionPlan)
    ) async {
        guard let executor,
              let queuedRecord = await registry.record(for: pending.jobID),
              queuedRecord.state == .queued else { return }

        let accessLeases: [ApplicationFileAccessLease]
        do {
            accessLeases = try acquireAccess(for: pending.plan.request)
            for destinationURL in Self.destinationFolderURLs(for: pending.plan.request) {
                try Self.validateDestination(destinationURL)
            }
            for capturedSource in pending.plan.sources {
                let currentSource: ApplicationSourceIdentity
                do {
                    currentSource = try sourceIdentityProvider(capturedSource.url)
                } catch {
                    throw ApplicationJobError.sourceUnavailable(capturedSource.url)
                }
                guard currentSource == capturedSource else {
                    throw ApplicationJobError.sourceChanged(capturedSource.url)
                }
            }
            for output in pending.plan.outputs where itemExists(output.outputURL) {
                throw ApplicationJobError.outputCollision(output.outputURL)
            }
        } catch {
            let diagnostic = Self.executionDiagnostic(for: error)
            _ = try? await transition(pending.jobID, to: .failed, diagnostic: diagnostic)
            return
        }
        defer { accessLeases.forEach { $0.release() } }

        do {
            _ = try await transition(pending.jobID, to: .running)
        } catch {
            // The registry may already be running even though saving failed.
            // No executor owns this job yet, so leave a terminal, visible result
            // instead of stranding it as running with its outputs reserved.
            if let record = await registry.record(for: pending.jobID),
               record.state == .running || record.state == .cancelling {
                _ = try? await transition(
                    pending.jobID,
                    to: record.state == .cancelling ? .cancelled : .failed,
                    diagnostic: "Could not save the job before starting conversion."
                )
            }
            return
        }
        // Cancellation can be recorded while the running transition persists.
        // Recheck before handing the job to an executor that has not started yet.
        guard let handoffRecord = await registry.record(for: pending.jobID) else { return }
        if handoffRecord.state == .cancelling {
            _ = try? await transition(pending.jobID, to: .cancelled)
            return
        }
        guard handoffRecord.state == .running else { return }
        activeExecutionJobID = pending.jobID

        let progressReporter = ApplicationJobProgressReporter(checkpoint: { outputs in
            try await self.checkpointOutputs(
                pending.jobID, outputURLs: outputs,
                expectedOutputs: pending.plan.outputs.map(\.outputURL)
            )
        }) { update in
            _ = try? await self.updateProgress(
                pending.jobID,
                progress: update.progress,
                stage: update.stage,
                activeSourceIndex: update.activeSourceIndex,
                activeSourceProgress: update.activeSourceProgress
            )
        }
        let result = await executor.execute(pending.jobID, pending.plan, progressReporter)

        activeExecutionJobID = nil
        cancellationSignals.remove(pending.jobID)
        guard let currentRecord = await registry.record(for: pending.jobID) else { return }

        do {
            guard currentRecord.state == .running || currentRecord.state == .cancelling else { return }
            let expected = pending.plan.outputs.map { $0.outputURL.standardizedFileURL }
            let actual = result.outputURLs.map(\.standardizedFileURL)
            let outputsMatch: Bool
            if case .succeeded = result {
                outputsMatch = actual == expected
            } else {
                outputsMatch = actual.count <= expected.count
                    && actual == Array(expected.prefix(actual.count))
            }
            guard outputsMatch, actual.count >= currentRecord.outputURLs.count else {
                _ = try await transition(
                    pending.jobID,
                    to: .failed,
                    outputURLs: currentRecord.outputURLs,
                    diagnostic: "Executor outputs did not match the accepted conversion plan."
                )
                return
            }
            if currentRecord.state == .cancelling {
                let diagnostic: String?
                if case .cancelled(let executorDiagnostic, _) = result {
                    diagnostic = executorDiagnostic
                } else {
                    diagnostic = nil
                }
                _ = try await transition(
                    pending.jobID,
                    to: .cancelled,
                    outputURLs: result.outputURLs,
                    diagnostic: diagnostic
                )
                return
            }
            guard currentRecord.state == .running else { return }

            switch result {
            case .succeeded(let outputURLs):
                _ = try await transition(
                    pending.jobID,
                    to: .succeeded,
                    outputURLs: outputURLs
                )
            case .failed(let diagnostic, let outputURLs):
                _ = try await transition(
                    pending.jobID,
                    to: .failed,
                    outputURLs: outputURLs,
                    diagnostic: diagnostic
                )
            case .cancelled(let diagnostic, let outputURLs):
                _ = try await transition(
                    pending.jobID,
                    to: .cancelled,
                    outputURLs: outputURLs,
                    diagnostic: diagnostic
                )
            }
        } catch {
            // Persistence or a competing terminal transition is authoritative;
            // never revive or rewrite a record from a late executor callback.
        }
    }

    private func checkpointOutputs(
        _ jobID: ApplicationJobID,
        outputURLs: [URL],
        expectedOutputs: [URL]
    ) async throws {
        try await registry.checkpointOutputs(
            jobID, outputURLs: outputURLs, expectedOutputs: expectedOutputs
        )
        try await persistAndPublishRecords()
    }

    private static func executionDiagnostic(for error: Error) -> String {
        if let error = error as? ApplicationJobError {
            return error.code.rawValue
        }
        return error.localizedDescription
    }

    private func acquireAccess(
        for request: ApplicationConversionRequest
    ) throws -> [ApplicationFileAccessLease] {
        var leases: [ApplicationFileAccessLease] = []
        do {
            for sourceURL in request.sourceURLs {
                guard let lease = fileAccessAuthorizer.acquire(sourceURL, .read) else {
                    throw ApplicationJobError.sourceAccessDenied(sourceURL)
                }
                leases.append(lease)
            }
            for destinationURL in Self.destinationFolderURLs(for: request) {
                guard let destinationLease = fileAccessAuthorizer.acquire(
                    destinationURL,
                    .write
                ) else {
                    throw ApplicationJobError.destinationAccessDenied(destinationURL)
                }
                leases.append(destinationLease)
            }
            return leases
        } catch {
            leases.forEach { $0.release() }
            throw error
        }
    }

    private static func validateDestination(_ url: URL) throws {
        do {
            let values = try url.resourceValues(forKeys: [.isDirectoryKey])
            guard values.isDirectory == true,
                  FileManager.default.isWritableFile(atPath: url.path) else {
                throw ApplicationJobError.destinationUnavailable(url)
            }
        } catch let error as ApplicationJobError {
            throw error
        } catch {
            throw ApplicationJobError.destinationUnavailable(url)
        }
    }

    private static func plannedOutputs(
        for request: ApplicationConversionRequest
    ) throws -> [ApplicationPlannedOutput] {
        let naming = request.presetSettings.fileName
        let preferences = naming.fileNamePreferences
        let context = request.presetSettings.fileNameContext ?? FileNameTemplateContext(
            presetSuffix: naming.presetSuffix,
            resolution: request.presetSettings.video?.maximumHeight.map { "\($0)p" } ?? "",
            framerate: ""
        )

        return try request.sourceURLs.enumerated().map { index, sourceURL in
            let counterResult = naming.counterStart.addingReportingOverflow(index)
            let counter = counterResult.overflow ? Int.max : counterResult.partialValue
            let baseName = FileNameProcessor.outputBaseName(
                inputURL: sourceURL,
                override: request.sourceSettings?[index].outputBaseNameOverride,
                counter: counter,
                preset: request.presetID.exportPreset,
                settings: preferences,
                context: context,
                date: request.capturedAt
            )
            let fileExtension = try request.presetSettings.outputExtension ?? outputExtension(
                for: request.presetSettings.containerID,
                sourceURL: sourceURL
            )
            let fileName = fileExtension.isEmpty ? baseName : "\(baseName).\(fileExtension)"
            return ApplicationPlannedOutput(
                sourceURL: sourceURL,
                outputURL: destinationFolderURL(
                    for: request,
                    sourceIndex: index
                ).appendingPathComponent(
                    fileName, isDirectory: request.presetSettings.outputIsDirectory == true
                )
            )
        }
    }

    /// Output files need not exist yet. Resolve the authorized parent and honor
    /// its volume's case sensitivity so differently cased names cannot reserve
    /// the same file on the usual case-insensitive macOS volumes. Unknown volume
    /// capabilities conservatively use case-insensitive identity.
    /// Public paths remain unchanged. Capture while access leases are held and
    /// retain that identity for release even if the filesystem later changes.
    private static func outputReservationIdentity(_ outputURL: URL) -> URL {
        let parent = outputURL.deletingLastPathComponent().resolvingSymlinksInPath()
        let values = try? parent.resourceValues(forKeys: [.volumeSupportsCaseSensitiveNamesKey])
        let path = parent.appendingPathComponent(outputURL.lastPathComponent).standardizedFileURL.path
        let identity = values?.volumeSupportsCaseSensitiveNames == true
            ? path
            : path.folding(options: .caseInsensitive, locale: Locale(identifier: "en_US_POSIX"))
        return URL(fileURLWithPath: identity)
    }

    private static func destinationFolderURL(
        for request: ApplicationConversionRequest,
        sourceIndex: Int
    ) -> URL {
        guard let sourceSettings = request.sourceSettings,
              sourceSettings.indices.contains(sourceIndex) else {
            return request.destinationFolderURL
        }
        return sourceSettings[sourceIndex].destinationFolderURL ?? request.destinationFolderURL
    }

    private static func destinationFolderURLs(
        for request: ApplicationConversionRequest
    ) -> [URL] {
        var seen = Set<URL>()
        return request.sourceURLs.indices.compactMap { index in
            let destination = destinationFolderURL(for: request, sourceIndex: index)
                .standardizedFileURL
            return seen.insert(destination).inserted ? destination : nil
        }
    }

    private static func outputExtension(
        for containerID: ApplicationContainerID,
        sourceURL: URL
    ) throws -> String {
        guard containerID == .source else { return containerID.rawValue }
        let sourceExtension = sourceURL.pathExtension.lowercased()
        guard !sourceExtension.isEmpty else {
            throw ApplicationJobError.unsupportedSourceExtension(sourceURL)
        }
        return sourceExtension
    }

    private static func liveSourceIdentity(for url: URL) throws -> ApplicationSourceIdentity {
        do {
            let values = try url.resourceValues(forKeys: [
                .isRegularFileKey, .fileSizeKey, .contentModificationDateKey,
                .fileResourceIdentifierKey
            ])
            guard values.isRegularFile == true, let fileSize = values.fileSize else {
                throw ApplicationJobError.sourceUnavailable(url)
            }
            return ApplicationSourceIdentity(
                url: url.standardizedFileURL,
                fileSize: Int64(fileSize),
                modificationDate: values.contentModificationDate,
                fileIdentifier: values.fileResourceIdentifier.map { String(describing: $0) }
            )
        } catch let error as ApplicationJobError {
            throw error
        } catch {
            throw ApplicationJobError.sourceUnavailable(url)
        }
    }
}

// MARK: - Local agent tool workflow

/// Stable wire representation of a rational value reported by the media probe.
struct ApplicationMediaRational: Codable, Equatable, Sendable {
    let numerator: Int
    let denominator: Int
    let value: Double
}

struct ApplicationMediaVideoStream: Codable, Equatable, Sendable {
    let index: Int
    let codec: String?
    let profile: String?
    let width: Int?
    let height: Int?
    let pixelFormat: String?
    let hasAlpha: Bool
    let pixelAspectRatio: ApplicationMediaRational?
    let displayAspectRatio: ApplicationMediaRational?
    let frameRate: ApplicationMediaRational?
    let bitDepth: Int?
    let bitRate: Int64?
    let durationSeconds: Double?
    let chromaSubsampling: String?
    let colorPrimaries: String?
    let colorTransfer: String?
    let colorSpace: String?
    let colorRange: String?
    let fieldOrder: String?
    let isInterlaced: Bool?
    let title: String?
    let isDefault: Bool
    let isForced: Bool
}

struct ApplicationMediaAudioStream: Codable, Equatable, Sendable {
    let index: Int?
    let languageCode: String?
    let title: String?
    let codec: String?
    let profile: String?
    let sampleRate: Int?
    let channels: Int?
    let channelLayout: String?
    let bitDepth: Int?
    let bitRate: Int64?
    let isDefault: Bool
}

struct ApplicationMediaSubtitleStream: Codable, Equatable, Sendable {
    let index: Int?
    let languageCode: String?
    let title: String?
    let codec: String?
    let isDefault: Bool
    let isForced: Bool
    let isHearingImpaired: Bool
    let durationSeconds: Double?
}

struct ApplicationMediaListEntry: Codable, Equatable, Sendable {
    let name: String
    let path: String
    let isDirectory: Bool
    let sizeBytes: Int64?
    let modifiedAt: Date?
}

struct ApplicationMediaList: Codable, Equatable, Sendable {
    let entries: [ApplicationMediaListEntry]
    let total: Int
    let offset: Int
    let hasMore: Bool
    /// Nil means the response lists the approved source folders themselves.
    let folderPath: String?
}

/// Structured result returned by `inspect_media`. It intentionally exposes
/// factual source metadata rather than the app's display-formatted strings.
struct ApplicationMediaInspection: Codable, Equatable, Sendable {
    static let currentSchemaVersion = 1

    let schemaVersion: Int
    let sourceURL: URL
    let durationSeconds: Double?
    let formatName: String?
    let containerName: String?
    let sizeBytes: Int64?
    let bitRate: Int64?
    let timecode: String?
    let timecodes: [TimecodeEntry]
    let frameCount: Int?
    let warnings: [String]
    let videoStreams: [ApplicationMediaVideoStream]
    let audioStreams: [ApplicationMediaAudioStream]
    let subtitleStreams: [ApplicationMediaSubtitleStream]

    init(
        schemaVersion: Int = currentSchemaVersion,
        sourceURL: URL,
        durationSeconds: Double?,
        formatName: String?,
        containerName: String?,
        sizeBytes: Int64?,
        bitRate: Int64?,
        timecode: String?,
        timecodes: [TimecodeEntry],
        frameCount: Int?,
        warnings: [String],
        videoStreams: [ApplicationMediaVideoStream],
        audioStreams: [ApplicationMediaAudioStream],
        subtitleStreams: [ApplicationMediaSubtitleStream]
    ) {
        self.schemaVersion = schemaVersion
        self.sourceURL = sourceURL
        self.durationSeconds = durationSeconds
        self.formatName = formatName
        self.containerName = containerName
        self.sizeBytes = sizeBytes
        self.bitRate = bitRate
        self.timecode = timecode
        self.timecodes = timecodes
        self.frameCount = frameCount
        self.warnings = warnings
        self.videoStreams = videoStreams
        self.audioStreams = audioStreams
        self.subtitleStreams = subtitleStreams
    }

    init(sourceURL: URL, metadata: VideoMetadata) {
        self.init(
            sourceURL: sourceURL.standardizedFileURL,
            durationSeconds: metadata.duration,
            formatName: metadata.formatName,
            containerName: metadata.containerLongName,
            sizeBytes: metadata.sizeBytes,
            bitRate: metadata.bitRate,
            timecode: metadata.timecode,
            timecodes: metadata.timecodes,
            frameCount: metadata.frameCount,
            warnings: metadata.warnings,
            videoStreams: metadata.videoStreams.enumerated().map { index, stream in
                ApplicationMediaVideoStream(
                    index: index,
                    codec: stream.codec,
                    profile: stream.profile,
                    width: stream.width,
                    height: stream.height,
                    pixelFormat: stream.pixelFormat,
                    hasAlpha: stream.hasAlpha,
                    pixelAspectRatio: stream.pixelAspectRatio.map(ApplicationMediaRational.init),
                    displayAspectRatio: stream.displayAspectRatio.map(ApplicationMediaRational.init),
                    frameRate: stream.frameRate.map(ApplicationMediaRational.init),
                    bitDepth: stream.bitDepth,
                    bitRate: stream.bitRate,
                    durationSeconds: stream.duration,
                    chromaSubsampling: stream.chromaSubsampling,
                    colorPrimaries: stream.colorPrimaries,
                    colorTransfer: stream.colorTransfer,
                    colorSpace: stream.colorSpace,
                    colorRange: stream.colorRange,
                    fieldOrder: stream.fieldOrder,
                    isInterlaced: stream.isInterlaced,
                    title: stream.title,
                    isDefault: stream.isDefault,
                    isForced: stream.isForced
                )
            },
            audioStreams: metadata.audioStreams.map { stream in
                ApplicationMediaAudioStream(
                    index: stream.index,
                    languageCode: stream.languageCode,
                    title: stream.title,
                    codec: stream.codec,
                    profile: stream.profile,
                    sampleRate: stream.sampleRate,
                    channels: stream.channels,
                    channelLayout: stream.channelLayout,
                    bitDepth: stream.bitDepth,
                    bitRate: stream.bitRate,
                    isDefault: stream.isDefault
                )
            },
            subtitleStreams: metadata.subtitleStreams.map { stream in
                ApplicationMediaSubtitleStream(
                    index: stream.index,
                    languageCode: stream.languageCode,
                    title: stream.title,
                    codec: stream.codec,
                    isDefault: stream.isDefault,
                    isForced: stream.isForced,
                    isHearingImpaired: stream.isHearingImpaired,
                    durationSeconds: stream.duration
                )
            }
        )
    }

    init(sourceURL: URL, audioMetadata: SwiftMediaMetadata.AudioMetadata) {
        let fileSize = try? sourceURL.resourceValues(forKeys: [.fileSizeKey]).fileSize
        self.init(
            sourceURL: sourceURL.standardizedFileURL,
            durationSeconds: audioMetadata.duration,
            formatName: audioMetadata.format.rawValue,
            containerName: audioMetadata.format.rawValue,
            sizeBytes: fileSize.map(Int64.init),
            bitRate: audioMetadata.bitrate.map(Int64.init),
            timecode: nil,
            timecodes: [],
            frameCount: nil,
            warnings: audioMetadata.warnings,
            videoStreams: [],
            audioStreams: [ApplicationMediaAudioStream(
                index: 0,
                languageCode: nil,
                title: audioMetadata.title,
                codec: audioMetadata.codec,
                profile: audioMetadata.codecName,
                sampleRate: audioMetadata.sampleRate,
                channels: audioMetadata.channels,
                channelLayout: audioMetadata.channelLayout,
                bitDepth: audioMetadata.bitDepth,
                bitRate: audioMetadata.bitrate.map(Int64.init),
                isDefault: true
            )],
            subtitleStreams: []
        )
    }
}

private extension ApplicationMediaRational {
    init(_ ratio: VideoMetadata.Ratio) {
        self.init(
            numerator: ratio.numerator,
            denominator: ratio.denominator,
            value: ratio.doubleValue ?? 0
        )
    }

    init(_ frameRate: VideoMetadata.FrameRate) {
        self.init(
            numerator: frameRate.numerator,
            denominator: frameRate.denominator,
            value: frameRate.value ?? 0
        )
    }
}

struct ApplicationMediaInspector: Sendable {
    typealias Inspect = @Sendable (URL) async throws -> ApplicationMediaInspection

    let inspect: Inspect

    static let live = ApplicationMediaInspector { url in
        do {
            let metadata = try await BoundedVideoMetadataProbe.metadata(for: url)
            return ApplicationMediaInspection(sourceURL: url, metadata: metadata)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            var audioMetadata = try await SwiftExifMediaProbe.readAudio(url)
            // Standalone audio parsers can expose stream details without duration
            // (for example, WAV). Match the essential-info path's bounded fallback.
            if audioMetadata.duration == nil {
                audioMetadata.duration = await SwiftExifMediaProbe.duration(for: url)
            }
            try Task.checkCancellation()
            return ApplicationMediaInspection(sourceURL: url, audioMetadata: audioMetadata)
        }
    }
}

/// Stable identifiers reserved for the first per-file overrides. Preset
/// descriptors advertise none until the immutable request contract can execute
/// them faithfully.
enum ApplicationConversionOverrideID: String, Codable, Sendable {
    case trimStartSeconds = "trim_start_seconds"
    case trimEndSeconds = "trim_end_seconds"
    case muted
    case outputBaseName = "output_base_name"
}

struct ApplicationPresetDescriptor: Codable, Equatable, Sendable {
    let id: ApplicationPresetID
    let displayName: String
    let isAvailable: Bool
    let unavailableReason: String?
    let settings: ApplicationPresetSettings
    let supportedOverrides: [ApplicationConversionOverrideID]
}

struct ApplicationPlanConversionInput: Codable, Equatable, Sendable {
    static let currentSchemaVersion = 1

    let schemaVersion: Int
    let requestID: UUID
    let requesterID: String
    let sourceURLs: [URL]
    let destinationFolderURL: URL?
    let presetID: ApplicationPresetID
    let idempotencyKey: String?

    init(
        schemaVersion: Int = currentSchemaVersion,
        requestID: UUID = UUID(),
        requesterID: String,
        sourceURLs: [URL],
        destinationFolderURL: URL? = nil,
        presetID: ApplicationPresetID,
        idempotencyKey: String? = nil
    ) {
        self.schemaVersion = schemaVersion
        self.requestID = requestID
        self.requesterID = requesterID
        self.sourceURLs = sourceURLs
        self.destinationFolderURL = destinationFolderURL
        self.presetID = presetID
        self.idempotencyKey = idempotencyKey
    }
}

/// Transport-ready error payload. Unknown implementation errors deliberately do
/// not expose paths, command lines, or other potentially sensitive diagnostics.
struct ApplicationAgentToolFailure: Codable, Equatable, Sendable {
    let code: ApplicationJobErrorCode
    let message: String

    init(code: ApplicationJobErrorCode, message: String) {
        self.code = code
        self.message = message
    }

    init(error: Error) {
        if let jobError = error as? ApplicationJobError {
            code = jobError.code
            message = jobError.agentMessage
        } else if error is CancellationError {
            code = .cancelled
            message = "The operation was cancelled."
        } else {
            code = .internalError
            message = "The operation failed inside Aagedal Media Converter."
        }
    }
}

private extension ApplicationJobError {
    var agentMessage: String {
        switch self {
        case .unsupportedSchema(let version):
            "Schema version \(version) is not supported."
        case .invalidRequesterID:
            "The requester identifier is empty or invalid."
        case .noSources:
            "At least one source file is required."
        case .duplicateSource(let url):
            "The source file appears more than once: \(url.lastPathComponent)."
        case .nonFileURL:
            "Only local file URLs are supported."
        case .invalidIdempotencyKey:
            "The idempotency key is empty or invalid."
        case .presetSettingsMismatch:
            "The captured settings do not match the requested preset."
        case .unavailablePreset:
            "The selected preset is unavailable."
        case .invalidSourceSettings(let url):
            "The per-file settings are invalid for \(url.lastPathComponent)."
        case .idempotencyConflict:
            "The idempotency key is already associated with a different request."
        case .unknownJob(let id):
            "No job exists with identifier \(id)."
        case .invalidTransition(let current, let requested):
            "The job cannot move from \(current.rawValue) to \(requested.rawValue)."
        case .invalidProgress:
            "Job progress must be between zero and one."
        case .unknownPlan(let id):
            "No conversion plan exists with identifier \(id)."
        case .expiredPlan:
            "The conversion plan expired. Create a new plan before submitting."
        case .sourceUnavailable(let url):
            "The source file is unavailable: \(url.lastPathComponent)."
        case .sourceAccessDenied(let url):
            "Access to the source has not been approved in the app: \(url.lastPathComponent). Add its folder in Agent Access settings or import the file, then retry."
        case .sourceChanged(let url):
            "The source changed after planning: \(url.lastPathComponent)."
        case .destinationUnavailable:
            "The destination folder is unavailable or not writable."
        case .destinationAccessDenied:
            "Writable access to the destination has not been approved in the app. Choose the output folder in Aagedal Media Converter, then retry."
        case .unsupportedSourceExtension(let url):
            "The source has no usable extension for stream copy: \(url.lastPathComponent)."
        case .duplicateOutput(let url):
            "The plan would create the same output more than once: \(url.lastPathComponent)."
        case .outputCollision(let url):
            "The output already exists or is reserved: \(url.lastPathComponent)."
        case .mediaInspectionFailed(let url):
            "Media inspection failed for \(url.lastPathComponent)."
        }
    }
}

/// Implements the local-agent tool contract without assuming MCP, XPC, or any
/// other transport. A future helper only decodes input, calls these methods, and
/// encodes either the returned Codable value or `ApplicationAgentToolFailure`.
struct ApplicationAgentTools: Sendable {
    typealias PresetSettingsProvider = @Sendable (ApplicationPresetID) -> ApplicationPresetSettings
    typealias NowProvider = @Sendable () -> Date

    static let shared = ApplicationAgentTools(jobService: .shared)

    private let jobService: ApplicationJobService
    private let fileAccessAuthorizer: ApplicationFileAccessAuthorizer
    private let mediaInspector: ApplicationMediaInspector
    private let presetSettingsProvider: PresetSettingsProvider
    private let approvedSourceFolders: @Sendable () -> [URL]
    private let defaultOutputFolder: @Sendable () -> URL
    private let now: NowProvider

    init(
        jobService: ApplicationJobService,
        fileAccessAuthorizer: ApplicationFileAccessAuthorizer = .live,
        mediaInspector: ApplicationMediaInspector = .live,
        presetSettingsProvider: @escaping PresetSettingsProvider = {
            ApplicationPresetSettings(presetID: $0, defaults: .standard)
        },
        approvedSourceFolders: @escaping @Sendable () -> [URL] = {
            SecurityScopedBookmarkManager.agentSourceFolders.storedFolderURLs()
        },
        defaultOutputFolder: @escaping @Sendable () -> URL = {
            ApplicationDefaultOutputFolder.currentURL()
        },
        now: @escaping NowProvider = Date.init
    ) {
        self.jobService = jobService
        self.fileAccessAuthorizer = fileAccessAuthorizer
        self.mediaInspector = mediaInspector
        self.presetSettingsProvider = presetSettingsProvider
        self.approvedSourceFolders = approvedSourceFolders
        self.defaultOutputFolder = defaultOutputFolder
        self.now = now
    }

    func listMedia(
        folderURL: URL? = nil,
        nameContains: String? = nil,
        extensions: [String]? = nil,
        offset: Int = 0,
        limit: Int = 100
    ) throws -> ApplicationMediaList {
        guard offset >= 0, (1...100).contains(limit),
              (nameContains?.count ?? 0) <= 128,
              (extensions?.count ?? 0) <= 20,
              (extensions ?? []).allSatisfy({ !$0.isEmpty && $0.count <= 16 && $0.allSatisfy { $0.isLetter || $0.isNumber } }) else {
            throw ApplicationAgentTransportError.invalidArguments(
                "offset must be non-negative, limit 1–100, name_contains at most 128 characters, and extensions at most 20 short alphanumeric values."
            )
        }

        let roots = approvedSourceFolders()
            .map { $0.standardizedFileURL.resolvingSymlinksInPath() }
            .filter(\.isFileURL)
        let entries: [ApplicationMediaListEntry]
        if let folderURL {
            guard folderURL.isFileURL else { throw ApplicationJobError.nonFileURL(folderURL) }
            let folder = folderURL.standardizedFileURL.resolvingSymlinksInPath()
            guard roots.contains(where: { Self.contains(folder, in: $0) }),
                  let lease = fileAccessAuthorizer.acquire(folder, .read) else {
                throw ApplicationJobError.sourceAccessDenied(folderURL)
            }
            defer { lease.release() }
            let values = try folder.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey])
            guard values.isDirectory == true, values.isSymbolicLink != true else {
                throw ApplicationAgentTransportError.invalidArguments("folder_path must name an approved directory.")
            }
            let contents = try FileManager.default.contentsOfDirectory(
                at: folder,
                includingPropertiesForKeys: [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey, .contentModificationDateKey],
                options: [.skipsHiddenFiles]
            )
            let allowedExtensions = Set((extensions ?? []).map { $0.lowercased() })
            entries = try contents.compactMap { child in
                let values = try child.resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey, .isSymbolicLinkKey, .fileSizeKey, .contentModificationDateKey])
                guard values.isSymbolicLink != true else { return nil }
                let directory = values.isDirectory == true
                guard directory || (values.isRegularFile == true && AppConstants.supportedVideoExtensions.contains(child.pathExtension.lowercased())) else { return nil }
                if !directory && !allowedExtensions.isEmpty && !allowedExtensions.contains(child.pathExtension.lowercased()) { return nil }
                guard nameContains.map({ child.lastPathComponent.localizedCaseInsensitiveContains($0) }) ?? true else { return nil }
                return ApplicationMediaListEntry(
                    name: child.lastPathComponent,
                    path: child.path,
                    isDirectory: directory,
                    sizeBytes: directory ? nil : values.fileSize.map(Int64.init),
                    modifiedAt: values.contentModificationDate
                )
            }
        } else {
            entries = roots.compactMap { root in
                guard let lease = fileAccessAuthorizer.acquire(root, .read) else { return nil }
                defer { lease.release() }
                guard (try? root.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]))?.isDirectory == true else { return nil }
                guard nameContains.map({ root.lastPathComponent.localizedCaseInsensitiveContains($0) }) ?? true else { return nil }
                return ApplicationMediaListEntry(name: root.lastPathComponent, path: root.path, isDirectory: true, sizeBytes: nil, modifiedAt: nil)
            }
        }
        let sorted = entries.sorted {
            if $0.isDirectory != $1.isDirectory { return $0.isDirectory }
            return $0.path.localizedStandardCompare($1.path) == .orderedAscending
        }
        let page = offset < sorted.count ? Array(sorted.dropFirst(offset).prefix(limit)) : []
        return ApplicationMediaList(entries: page, total: sorted.count, offset: offset,
                                    hasMore: offset + page.count < sorted.count,
                                    folderPath: folderURL?.standardizedFileURL.path)
    }

    private static func contains(_ target: URL, in root: URL) -> Bool {
        let targetParts = target.pathComponents
        let rootParts = root.pathComponents
        return targetParts.count >= rootParts.count && Array(targetParts.prefix(rootParts.count)) == rootParts
    }

    func inspectMedia(at sourceURL: URL) async throws -> ApplicationMediaInspection {
        guard sourceURL.isFileURL else { throw ApplicationJobError.nonFileURL(sourceURL) }
        guard let lease = fileAccessAuthorizer.acquire(sourceURL, .read) else {
            throw ApplicationJobError.sourceAccessDenied(sourceURL)
        }
        defer { lease.release() }
        guard Self.isAvailableSource(sourceURL) else {
            throw ApplicationJobError.sourceUnavailable(sourceURL)
        }
        do {
            return try await mediaInspector.inspect(sourceURL)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as ApplicationJobError {
            throw error
        } catch {
            if !Self.isAvailableSource(sourceURL) {
                throw ApplicationJobError.sourceUnavailable(sourceURL)
            }
            throw ApplicationJobError.mediaInspectionFailed(sourceURL)
        }
    }

    private static func isAvailableSource(_ url: URL) -> Bool {
        let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
        return attributes?[.type] as? FileAttributeType == .typeRegular
    }

    func listPresets() -> [ApplicationPresetDescriptor] {
        ApplicationPresetID.allCases.map { presetID in
            ApplicationPresetDescriptor(
                id: presetID,
                displayName: presetID.exportPreset.displayName,
                isAvailable: presetID.isRunnable,
                unavailableReason: presetID.isRunnable ? nil : "The selected preset is unavailable.",
                settings: presetSettingsProvider(presetID),
                supportedOverrides: []
            )
        }
    }

    func listJobs(offset: Int = 0, limit: Int = 100) async throws -> ApplicationAgentJobList {
        guard offset >= 0, (1...100).contains(limit) else {
            throw ApplicationAgentTransportError.invalidArguments(
                "offset must be non-negative and limit must be between 1 and 100."
            )
        }
        let visible = await ApplicationVisibleQueueRegistry.shared.jobs
        let records = try await jobService.allRecords(now: now())
        let durable = records.sorted {
            if $0.state.isTerminal != $1.state.isTerminal { return !$0.state.isTerminal }
            if $0.createdAt != $1.createdAt { return $0.createdAt > $1.createdAt }
            return $0.id.description < $1.id.description
        }.map { record in
            ApplicationAgentJobSummary(
                id: record.id, kind: "conversion", origin: record.request.origin,
                state: record.state,
                name: record.request.sourceURLs.count == 1
                    ? record.request.sourceURLs[0].lastPathComponent
                    : "\(record.request.sourceURLs.count) files",
                sourceNames: record.request.sourceURLs.map(\.lastPathComponent),
                preset: record.request.presetID.rawValue,
                progress: record.progress,
                canCancel: !record.state.isTerminal,
                isDurable: true
            )
        }
        let all = visible + durable
        let page = offset < all.count ? Array(all.dropFirst(offset).prefix(limit)) : []
        return ApplicationAgentJobList(
            jobs: page, total: all.count, offset: offset,
            hasMore: offset + page.count < all.count
        )
    }

    func getAppStatus() async throws -> ApplicationAgentAppStatus {
        let manualJobs = await ApplicationVisibleQueueRegistry.shared.jobs
        let serviceJobs = try await jobService.allRecords(now: now())
        let states = manualJobs.map(\.state) + serviceJobs.map(\.state)
        return ApplicationAgentAppStatus(
            appVersion: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown",
            buildNumber: Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "unknown",
            ipcSchemaVersion: ApplicationAgentIPCRequest.currentSchemaVersion,
            manualQueueCount: manualJobs.count,
            serviceJobCount: serviceJobs.count,
            activeJobCount: states.filter { !$0.isTerminal }.count,
            terminalJobCount: states.filter(\.isTerminal).count
        )
    }

    func getJobForAgent(jobID: ApplicationJobID) async throws -> ApplicationAgentJSONValue {
        if let record = try await jobService.record(for: jobID, now: now()) {
            return try ApplicationAgentJSONValue(encoding: record)
        }
        if let visible = await ApplicationVisibleQueueRegistry.shared.jobs.first(where: { $0.id == jobID }) {
            return try ApplicationAgentJSONValue(encoding: visible)
        }
        throw ApplicationJobError.unknownJob(jobID)
    }

    /// Waits for a state transition or terminal result without holding an app
    /// actor or blocking conversion work. A client may pass its last observed
    /// state so a transition between calls is returned immediately.
    func waitForJob(
        jobID: ApplicationJobID,
        knownState: ApplicationJobState? = nil,
        timeoutSeconds: Int = 30
    ) async throws -> ApplicationAgentJobWaitResult {
        guard (1...30).contains(timeoutSeconds) else {
            throw ApplicationAgentTransportError.invalidArguments(
                "timeout_seconds must be between 1 and 30."
            )
        }
        let deadline = ContinuousClock.now.advanced(by: .seconds(timeoutSeconds))
        var initialState = knownState
        while true {
            let snapshot = try await jobSnapshotForAgent(jobID: jobID)
            if initialState == nil { initialState = snapshot.state }
            let changed = snapshot.state != initialState
            if changed || snapshot.state.isTerminal {
                return ApplicationAgentJobWaitResult(
                    job: snapshot.value, changed: changed,
                    timedOut: false, isTerminal: snapshot.state.isTerminal
                )
            }
            let remaining = ContinuousClock.now.duration(to: deadline)
            if remaining <= .zero {
                return ApplicationAgentJobWaitResult(
                    job: snapshot.value, changed: false,
                    timedOut: true, isTerminal: false
                )
            }
            try await Task.sleep(for: min(remaining, .milliseconds(250)))
        }
    }

    private func jobSnapshotForAgent(
        jobID: ApplicationJobID
    ) async throws -> (state: ApplicationJobState, value: ApplicationAgentJSONValue) {
        if let record = try await jobService.record(for: jobID, now: now()) {
            return (record.state, try ApplicationAgentJSONValue(encoding: record))
        }
        if let visible = await ApplicationVisibleQueueRegistry.shared.jobs.first(where: { $0.id == jobID }) {
            return (visible.state, try ApplicationAgentJSONValue(encoding: visible))
        }
        throw ApplicationJobError.unknownJob(jobID)
    }

    func planConversion(
        _ input: ApplicationPlanConversionInput
    ) async throws -> ApplicationConversionPlan {
        guard input.presetID.isRunnable else {
            throw ApplicationJobError.unavailablePreset(input.presetID)
        }
        let capturedAt = now()
        let request = ApplicationConversionRequest(
            schemaVersion: input.schemaVersion,
            requestID: input.requestID,
            origin: .localAgent,
            requesterID: input.requesterID,
            sourceURLs: input.sourceURLs,
            destinationFolderURL: input.destinationFolderURL ?? defaultOutputFolder(),
            presetID: input.presetID,
            presetSettings: presetSettingsProvider(input.presetID),
            idempotencyKey: input.idempotencyKey,
            capturedAt: capturedAt
        )
        return try await jobService.plan(request, now: capturedAt)
    }

    func getPlan(planID: ApplicationPlanID) async throws -> ApplicationConversionPlan {
        let currentTime = now()
        guard let plan = try await jobService.plan(for: planID, now: currentTime) else {
            throw ApplicationJobError.unknownPlan(planID)
        }
        guard plan.expiresAt > currentTime else {
            throw ApplicationJobError.expiredPlan(planID)
        }
        return plan
    }

    func submitConversion(
        planID: ApplicationPlanID
    ) async throws -> ApplicationJobAcceptance {
        try await jobService.submit(planID: planID, now: now())
    }

    func getJob(jobID: ApplicationJobID) async throws -> ApplicationJobRecord {
        guard let record = try await jobService.record(for: jobID, now: now()) else {
            throw ApplicationJobError.unknownJob(jobID)
        }
        return record
    }

    func cancelJob(jobID: ApplicationJobID) async throws -> ApplicationJobRecord {
        try await jobService.requestCancellation(jobID, now: now())
    }
}
