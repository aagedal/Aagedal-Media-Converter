import os
import SwiftUI
import XCTest
@testable import Aagedal_Media_Converter

final class StitchingTimelineTests: XCTestCase {
    func testOutPointReferenceRequiresContinuousCoverageThroughFollowingKeyframe() {
        XCTAssertEqual(StitchingTimeline.followingKeyframeReference(3.2, times: [0, 2, 4], scannedRanges: [0...6]), 4)
        XCTAssertEqual(StitchingTimeline.followingKeyframeReference(4, times: [0, 2, 4], scannedRanges: [0...6]), 4)
        XCTAssertNil(StitchingTimeline.followingKeyframeReference(3.2, times: [0, 2, 40], scannedRanges: [0...6, 35...45]))
        XCTAssertNil(StitchingTimeline.followingKeyframeReference(6, times: [0, 2, 4], scannedRanges: [0...6]))
        // A half-open reader range must not establish knowledge at its excluded end.
        XCTAssertNil(StitchingTimeline.followingKeyframeReference(4, times: [0, 4], scannedRanges: [0...Double(4).nextDown]))
        XCTAssertNil(StitchingTimeline.followingKeyframeReference(.nan, times: [0, 4], scannedRanges: [0...6]))
        XCTAssertNil(StitchingTimeline.followingKeyframeReference(.infinity, times: [0, 4], scannedRanges: [0...6]))
        XCTAssertNil(StitchingTimeline.followingKeyframeReference(-1, times: [0, 4], scannedRanges: [0...6]))
        XCTAssertNil(StitchingTimeline.followingKeyframeReference(3, times: [.nan, .infinity], scannedRanges: [0...6]))
    }

    func testSeekCandidateRequiresContinuousScannedCoverageThroughCut() {
        XCTAssertEqual(StitchingTimeline.precedingSeekCandidate(3.2, times: [0, 2, 4], scannedRanges: [0...6]), 2)
        XCTAssertEqual(StitchingTimeline.precedingSeekCandidate(4, times: [0, 2, 4], scannedRanges: [0...6]), 4)
        XCTAssertNil(StitchingTimeline.precedingSeekCandidate(30, times: [0, 2, 40], scannedRanges: [0...6, 35...45]))
        XCTAssertNil(StitchingTimeline.precedingSeekCandidate(1, times: [2, 4], scannedRanges: [0...6]))
        XCTAssertNil(StitchingTimeline.precedingSeekCandidate(.nan, times: [0], scannedRanges: [0...6]))
        XCTAssertNil(StitchingTimeline.precedingSeekCandidate(-1, times: [0], scannedRanges: [0...6]))
    }

    func testPerChannelWaveformPreservesIndependentPeaksAndSilence() {
        let samples: [Float] = [0, 0.8, 0, -0.7, 0.00001, 0, -0.00002, 0]
        let data = samples.withUnsafeBytes { Data($0) }
        let left = WaveformEnvelope(pcmData: data, channelCount: 2, sampleRate: 4,
                                    minimumFramesPerBin: 1, channel: 0)
        let right = WaveformEnvelope(pcmData: data, channelCount: 2, sampleRate: 4,
                                     minimumFramesPerBin: 1, channel: 1)
        XCTAssertEqual(left.peak(from: 0, to: 0.5, level: 0), .init(minimum: 0, maximum: 0))
        XCTAssertEqual(right.peak(from: 0, to: 0.5, level: 0), .init(minimum: -0.7, maximum: 0.8))
        XCTAssertEqual(left.peak(from: 0.5, to: 1, level: 0), .init(minimum: -0.00002, maximum: 0.00001))
        XCTAssertEqual(right.peak(from: 0.5, to: 1, level: 0), .init(minimum: 0, maximum: 0))
        XCTAssertEqual(right.peak(from: 0, to: 1, level: 2), .init(minimum: -0.7, maximum: 0.8))
        XCTAssertEqual(left.duration, 1)
    }

    func testRangeDeletionRetainsSourceGapAndSettings() {
        var source = clip(duration: 60, start: 10, end: 50)
        source.comment = "Keep me"
        var items = [source]
        StitchingTimeline.deleteRange(&items, id: source.id, range: 20...30)
        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items.map(\.effectiveTrimStart), [10, 30])
        XCTAssertEqual(items.map(\.effectiveTrimEnd), [20, 50])
        XCTAssertEqual(items[0].id, source.id)
        XCTAssertNotEqual(items[0].id, items[1].id)
        XCTAssertEqual(items[1].comment, "Keep me")
        XCTAssertEqual(items.reduce(0) { $0 + StitchingTimeline.duration($1) }, 30)
        var history = StitchingEditHistory()
        history.record(from: [source], to: items)
        history.restore(&items)
        XCTAssertEqual(items, [source])
        history.restore(&items, redo: true)
        XCTAssertEqual(items.count, 2)
    }

    func testRangeDeletionAtEdgesWholeClipAndEmptyRange() {
        let source = clip(duration: 20, start: 2, end: 18)
        for (range, start, end) in [(2.0...8.0, 8.0, 18.0), (12.0...18.0, 2.0, 12.0)] {
            var items = [source]
            StitchingTimeline.deleteRange(&items, id: source.id, range: range)
            XCTAssertEqual(items.count, 1)
            XCTAssertEqual(items[0].id, source.id)
            XCTAssertEqual(items[0].effectiveTrimStart, start)
            XCTAssertEqual(items[0].effectiveTrimEnd, end)
        }
        var items = [source]
        StitchingTimeline.deleteRange(&items, id: source.id, range: 5...5)
        XCTAssertEqual(items, [source])
        StitchingTimeline.deleteRange(&items, id: source.id, range: 0...20)
        XCTAssertTrue(items.isEmpty)
    }

    func testRangeDeletionRejectsBusyClip() {
        var source = clip(duration: 20)
        source.status = .converting
        var items = [source]
        StitchingTimeline.deleteRange(&items, id: source.id, range: 5...10)
        XCTAssertEqual(items, [source])
    }

    func testSelectedClipDeletionCanBeUndoneAndRedone() {
        let original = [clip(duration: 10), clip(duration: 20), clip(duration: 30)]
        var items = original
        var history = StitchingEditHistory()
        StitchingTimeline.removeSelected(&items, ids: [original[0].id, original[2].id])
        history.record(from: original, to: items)
        XCTAssertEqual(items.map(\.id), [original[1].id])
        XCTAssertTrue(history.canUndo)
        history.restore(&items)
        XCTAssertEqual(items, original)
        history.restore(&items, redo: true)
        XCTAssertEqual(items.map(\.id), [original[1].id])

        let beforeRemovingLast = items
        StitchingTimeline.removeSelected(&items, ids: [original[1].id])
        history.record(from: beforeRemovingLast, to: items)
        XCTAssertTrue(items.isEmpty)
        history.restore(&items)
        XCTAssertEqual(items, beforeRemovingLast)
    }

    func testKeyframeSnappingStaysWithinAllowedTrimBounds() {
        XCTAssertEqual(StitchingTimeline.nearestKeyframe(3.8, in: [0, 2, 4, 6], bounds: 0...3.9), 2)
        XCTAssertEqual(StitchingTimeline.nearestKeyframe(3.8, in: [0, 2, 4, 6], bounds: 0...6), 4)
        XCTAssertNil(StitchingTimeline.nearestKeyframe(3, in: [0, 6], bounds: 2...4))
        XCTAssertNil(StitchingTimeline.nearestKeyframe(3, in: [], bounds: 0...6))
    }

    func testKeyframeTicksFollowTrimAndVisibleSourceRange() {
        let times = [0.0, 2, 4, 6, 8, 10, 12]
        XCTAssertEqual(StitchingTimeline.keyframeTickOffsets(
            in: times, sourceStart: 3, duration: 5, scale: 20, visibleRange: 30...100
        ), [60, 100])
        XCTAssertTrue(StitchingTimeline.keyframeTickOffsets(
            in: times, sourceStart: 3, duration: 5, scale: 20, visibleRange: 120...150
        ).isEmpty)
        XCTAssertTrue(StitchingTimeline.keyframeTickOffsets(
            in: times, sourceStart: 3, duration: 5, scale: 20, visibleRange: 0...0
        ).isEmpty)
    }

    func testAllIntraKeyframeTicksRequireReadableZoomIncludingViewportEdges() {
        let times = (0...250).map { Double($0) / 25 }
        XCTAssertTrue(StitchingTimeline.keyframeTickOffsets(
            in: times, sourceStart: 0, duration: 10, scale: 20, visibleRange: 0...200
        ).isEmpty)
        // A tiny visible slice must still consider neighbors outside the viewport.
        XCTAssertTrue(StitchingTimeline.keyframeTickOffsets(
            in: times, sourceStart: 0, duration: 10, scale: 20, visibleRange: 99.9...100.1
        ).isEmpty)
        let offsets = StitchingTimeline.keyframeTickOffsets(
            in: times, sourceStart: 0, duration: 10, scale: 250, visibleRange: 100...130
        )
        XCTAssertEqual(offsets.count, 4)
        for (offset, expected) in zip(offsets, [100.0, 110, 120, 130]) {
            XCTAssertEqual(offset, expected, accuracy: 0.000001)
        }
    }

    func testKeyframeTicksHideDenseClustersWithoutThinningCandidates() {
        XCTAssertEqual(StitchingTimeline.keyframeTickOffsets(
            in: [0, 2, 2.1, 4, 6], sourceStart: 0, duration: 6,
            scale: 20, visibleRange: 0...120
        ), [0, 80, 120])
        XCTAssertTrue(StitchingTimeline.keyframeTickOffsets(
            in: [0, 2], sourceStart: 0, duration: 2, scale: .nan, visibleRange: 0...100
        ).isEmpty)
        XCTAssertTrue(StitchingTimeline.keyframeTickOffsets(
            in: [], sourceStart: 0, duration: 2, scale: 20, visibleRange: 0...100
        ).isEmpty)
    }

    func testUndoRedoSplitAndTrimPreservesCurrentMetadata() {
        let source = clip(duration: 60, start: 10, end: 50)
        var items = [source]
        var history = StitchingEditHistory()
        let original = items
        StitchingTimeline.split(&items, at: 20)
        let split = items
        history.record(from: original, to: items)
        items[0].comment = "Updated metadata"
        history.restore(&items)
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items[0].trimEnd, 50)
        XCTAssertEqual(items[0].comment, "Updated metadata")
        history.record(from: split, to: items) // SwiftUI observes the undo itself.
        XCTAssertFalse(history.canUndo)
        XCTAssertTrue(history.canRedo)
        history.restore(&items, redo: true)
        XCTAssertEqual(items.map(\.id), split.map(\.id))
        XCTAssertEqual(items[0].comment, "Updated metadata")
        let beforeTrim = items
        StitchingTimeline.trim(&items[1], start: true, to: 35)
        history.record(from: beforeTrim, to: items)
        history.restore(&items)
        XCTAssertEqual(items[1].trimStart, 30)
        XCTAssertEqual(items[0].trimEnd, 30)
        history.restore(&items)
        XCTAssertEqual(items.count, 1)
    }

    func testRemovingBusyClipDoesNotCreateRestorableJobState() {
        var source = clip(duration: 20)
        source.status = .converting
        var history = StitchingEditHistory()
        history.record(from: [source], to: [])
        XCTAssertFalse(history.canUndo)
    }

    func testUndoRemovalOfLastClipAndRedo() {
        let original = [clip(duration: 20, start: 2, end: 15)]
        var items: [VideoItem] = []
        var history = StitchingEditHistory()
        history.record(from: original, to: items)
        history.restore(&items)
        XCTAssertEqual(items.map(\.id), original.map(\.id))
        XCTAssertEqual(items[0].trimStart, 2)
        XCTAssertEqual(items[0].trimEnd, 15)
        history.restore(&items, redo: true)
        XCTAssertTrue(items.isEmpty)
    }

    func testNewEditClearsRedoAndNonTimelineChangesAreIgnored() {
        var items = [clip(duration: 20)]
        var history = StitchingEditHistory()
        let original = items
        items[0].comment = "Metadata only"
        history.record(from: original, to: items)
        XCTAssertFalse(history.canUndo)
        items[0].trimEnd = 10
        history.record(from: original, to: items)
        history.restore(&items)
        XCTAssertTrue(history.canRedo)
        let before = items
        items[0].trimStart = 5
        history.record(from: before, to: items)
        XCTAssertFalse(history.canRedo)
        history.restore(&items)
        XCTAssertNil(items[0].trimStart)
        XCTAssertEqual(items[0].comment, "Metadata only")
    }

    func testSplitPreservesSourceRangesAndIndependentIdentity() {
        var source = clip(duration: 60, start: 10, end: 50)
        source.comment = "Keep settings"
        source.timelineMarkers = [StitchTimelineMarker(sourceTime: 35, text: "Note")]
        var items = [source]
        let id = StitchingTimeline.split(&items, at: 20)
        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items[0].id, source.id)
        XCTAssertEqual(items[1].id, id)
        XCTAssertNotEqual(items[0].id, items[1].id)
        XCTAssertEqual(items[0].url, items[1].url)
        XCTAssertEqual(items[0].effectiveTrimStart, 10)
        XCTAssertEqual(items[0].effectiveTrimEnd, 30)
        XCTAssertEqual(items[1].effectiveTrimStart, 30)
        XCTAssertEqual(items[1].effectiveTrimEnd, 50)
        XCTAssertEqual(items[1].comment, source.comment)
        XCTAssertNotEqual(items[0].timelineMarkers[0].id, items[1].timelineMarkers[0].id)
        StitchingTimeline.trim(&items[1], start: true, to: 35)
        XCTAssertEqual(items[0].effectiveTrimEnd, 30)
        XCTAssertEqual(items.reduce(0) { $0 + StitchingTimeline.duration($1) }, 35)
    }

    func testSplitClipsGetTheirOwnOutputNamesOnlyWithoutAMerge() {
        var source = clip(duration: 60)
        source.outputFileNameOverride = "Card_001"
        var group = EncodingGroup(name: "Card", items: [source], concatEnabled: false)
        StitchingTimeline.split(&group.items, at: 30)
        group.separateClipOutputNames(preset: .streamCopy)
        XCTAssertEqual(group.items.map(\.outputFileNameOverride), ["Card_001", "Card_001"])
        XCTAssertEqual(group.items.map(\.outputNameIndex), [nil, 2])
        XCTAssertEqual(outputNames(group, preset: .streamCopy), ["Card_001", "Card_001_2"])

        // A later split of the first part skips the name already in use.
        StitchingTimeline.split(&group.items, at: 10)
        group.separateClipOutputNames(preset: .streamCopy)
        XCTAssertEqual(outputNames(group, preset: .streamCopy), ["Card_001", "Card_001_3", "Card_001_2"])

        // Names differing only in case are the same file on macOS.
        var other = clip(duration: 10)
        other.outputFileNameOverride = "card_001"
        group.items.append(other)
        group.separateClipOutputNames(preset: .streamCopy)
        XCTAssertEqual(outputNames(group, preset: .streamCopy).last, "card_001_4")

        // A merge writes one file, so its parts keep the shared name.
        var merged = EncodingGroup(name: "Card", items: [source], concatEnabled: true)
        StitchingTimeline.split(&merged.items, at: 30)
        merged.separateClipOutputNames(preset: .streamCopy)
        XCTAssertEqual(merged.items.map(\.outputNameIndex), [nil, nil])
        XCTAssertEqual(outputNames(merged, preset: .streamCopy), ["Card_001", "Card_001"])
    }

    func testSplitClipOutputIndexFollowsThePresetAndIsDroppedWhenFree() {
        var group = EncodingGroup(name: "Card", items: [clip(duration: 60)], concatEnabled: false)
        StitchingTimeline.split(&group.items, at: 30)
        group.separateClipOutputNames(preset: .prores)
        XCTAssertNil(group.items[1].outputFileNameOverride)

        // The index sits after whatever suffix the current preset gives.
        for preset in [ExportPreset.prores, .h264] {
            let suffix = FileNameTemplateContext(preset: preset).presetSuffix
            XCTAssertEqual(outputNames(group, preset: preset, settings: namingPreferences),
                           ["stitching-test\(suffix)", "stitching-test\(suffix)_2"])
        }

        // Once the other clip is gone the name is free again.
        group.items.removeFirst()
        group.separateClipOutputNames(preset: .h264)
        XCTAssertEqual(group.items.map(\.outputNameIndex), [nil])
        // Sequential names are unique already.
        StitchingTimeline.split(&group.items, at: 15)
        group.separateClipOutputNames(preset: .h264)
        XCTAssertEqual(group.items.map(\.outputNameIndex), [nil, 2])
        group.sequentialNamingEnabled = true
        group.separateClipOutputNames(preset: .h264)
        XCTAssertEqual(group.items.map(\.outputNameIndex), [nil, nil])
        XCTAssertEqual(group.items.map(\.outputFileNameOverride), ["Card_001", "Card_002"])
    }

    func testSeparatingNamesLeavesConvertedClipsAndTheirOutputsAlone() {
        func card(_ letter: String, status: ConversionManager.ConversionStatus, output: String?) -> VideoItem {
            VideoItem(url: URL(fileURLWithPath: "/Volumes/\(letter)/CLIPS/C0001.MP4"), name: "C0001.MP4",
                      size: 0, duration: "", status: status, progress: 0, eta: nil,
                      outputURL: output.map { URL(fileURLWithPath: "/out/\($0).mp4") })
        }
        // The converter gave the second card's clip `_1` when its name was taken.
        var group = EncodingGroup(name: "Cards", items: [
            card("A", status: .done, output: "C0001"),
            card("B", status: .done, output: "C0001_1"),
            card("C", status: .waiting, output: "C0001")
        ], concatEnabled: false)
        group.separateClipOutputNames(preset: .streamCopy)
        XCTAssertEqual(group.items.map(\.outputNameIndex), [nil, nil, 2])
        XCTAssertEqual(group.items.map { $0.outputURL?.lastPathComponent },
                       ["C0001.mp4", "C0001_1.mp4", "C0001_2.mp4"])
        XCTAssertNil(group.items[2].outputFileNameOverride)

        // Removing the index again restores the plain expected output.
        group.items[2].setOutputNameIndex(nil)
        XCTAssertEqual(group.items[2].outputURL?.lastPathComponent, "C0001.mp4")
    }

    func testSplitRejectsBoundariesInvalidTimesAndBusyItems() {
        var items = [clip(duration: 20), clip(duration: 10)]
        for time in [0.0, 20, 30, -1, Double.nan, Double.infinity] {
            XCTAssertNil(StitchingTimeline.split(&items, at: time))
        }
        items[0].status = .converting
        XCTAssertNil(StitchingTimeline.split(&items, at: 5))
        XCTAssertEqual(items.count, 2)
    }

    func testZoomKeepsPointerTimeFixedAndClampsAtEdges() {
        let offset = StitchingTimeline.zoomOffset(time: 12, scale: 40, anchorX: 210,
                                                  contentWidth: 2000, viewportWidth: 600)
        XCTAssertEqual(offset, 280)
        XCTAssertEqual((offset + 210 - 10) / 40, 12)
        XCTAssertEqual(StitchingTimeline.zoomOffset(time: 0, scale: 40, anchorX: 210,
                                                    contentWidth: 2000, viewportWidth: 600), 0)
        XCTAssertEqual(StitchingTimeline.zoomOffset(time: 99, scale: 40, anchorX: 210,
                                                    contentWidth: 2000, viewportWidth: 600), 1400)
    }

    func testStreamingWaveformHandlesSplitSamplesAndPreservesChannelPeaks() {
        var samples = [Float](repeating: 0, count: 2048)
        samples[511] = -0.9
        samples[512] = 0.7
        samples[1500] = .nan
        samples[1501] = 0.00002
        let data = samples.withUnsafeBytes { Data($0) }
        let builder = StreamingWaveformEnvelope(channelCount: 2, sampleRate: 48000, duration: 1)
        // Deliberately split both floats and interleaved channel frames.
        for start in stride(from: 0, to: data.count, by: 13) {
            builder.append(data.subdata(in: start..<min(data.count, start + 13)))
        }
        let streamed = builder.envelope()
        let reference = WaveformEnvelope(pcmData: data, channelCount: 2, sampleRate: 48000)
        XCTAssertEqual(streamed.frameCount, reference.frameCount)
        XCTAssertEqual(streamed.duration, reference.duration)
        XCTAssertEqual(streamed.levels, reference.levels)
    }

    func testStreamingWaveformKeepsChannelsApartAndMeasuresRMS() {
        // Left is a full-scale square wave, right a constant quarter level.
        let frames = 1_024
        var samples = [Float]()
        for frame in 0..<frames { samples += [frame.isMultiple(of: 2) ? 1 : -1, 0.25] }
        let builder = StreamingWaveformEnvelope(channelCount: 2, sampleRate: 48000, duration: 0)
        builder.append(samples.withUnsafeBytes { Data($0) })
        let channels = builder.channelEnvelopes()
        XCTAssertEqual(channels.count, 2)
        let end = channels[0].duration
        XCTAssertEqual(channels[0].peak(from: 0, to: end, level: 0), .init(minimum: -1, maximum: 1))
        XCTAssertEqual(channels[1].peak(from: 0, to: end, level: 0), .init(minimum: 0, maximum: 0.25))
        XCTAssertEqual(try XCTUnwrap(channels[0].rms(from: 0, to: end, level: 0)), 1, accuracy: 0.0001)
        XCTAssertEqual(try XCTUnwrap(channels[1].rms(from: 0, to: end, level: 2)), 0.25, accuracy: 0.0001)
        let combined = builder.envelope()
        XCTAssertEqual(combined.peak(from: 0, to: end, level: 0), .init(minimum: -1, maximum: 1))
        // Combined power is the channel average: (1 + 0.0625) / 2.
        XCTAssertEqual(try XCTUnwrap(combined.rms(from: 0, to: end, level: 0)),
                       Float(0.53125).squareRoot(), accuracy: 0.0001)
        let reference = WaveformEnvelope(pcmData: samples.withUnsafeBytes { Data($0) },
                                         channelCount: 2, sampleRate: 48000)
        XCTAssertEqual(combined.levels, reference.levels)
        XCTAssertEqual(combined.powerLevels.count, reference.powerLevels.count)
        for (merged, direct) in zip(combined.powerLevels[0], reference.powerLevels[0]) {
            XCTAssertEqual(merged, direct, accuracy: 0.0001)
        }
    }

    func testWaveformInterpolatesWithinBinsAndRejectsMismatchedMerges() throws {
        let samples: [Float] = [0.2, 0.2, 0.6, 0.6]
        let envelope = WaveformEnvelope(pcmData: samples.withUnsafeBytes { Data($0) },
                                        channelCount: 1, sampleRate: 4, minimumFramesPerBin: 2)
        XCTAssertEqual(envelope.secondsPerBin(level: 0), 0.5)
        // Bin centres sit at 0.25 s and 0.75 s; halfway between them blends both.
        let middle = envelope.interpolated(at: 0.5)
        XCTAssertEqual(middle.peak.maximum, 0.4, accuracy: 0.0001)
        XCTAssertEqual(middle.peak.minimum, 0)
        XCTAssertEqual(try XCTUnwrap(middle.rms), Float(0.2).squareRoot(), accuracy: 0.0001)
        XCTAssertEqual(envelope.interpolated(at: 0.1).peak.maximum, 0.2, accuracy: 0.0001)
        XCTAssertEqual(envelope.interpolated(at: 2).peak, .init(minimum: 0, maximum: 0))
        let shorter = WaveformEnvelope(pcmData: samples.prefix(2).withUnsafeBytes { Data($0) },
                                       channelCount: 1, sampleRate: 4, minimumFramesPerBin: 2)
        XCTAssertNil(WaveformEnvelope.merging([envelope, shorter]))
        XCTAssertNil(WaveformEnvelope.merging([]))
        XCTAssertEqual(WaveformEnvelope.merging([envelope]), envelope)
    }

    func testVectorAndScalarEnvelopePathsAgree() {
        // Aligned whole chunks take the vDSP path; a NaN or an over forces the scalar path.
        var samples = (0..<4_096).map { Float(sin(Double($0) * 0.37)) * 0.8 }
        samples[1_001] = .nan
        samples[3_000] = 1.5
        samples[3_001] = -1.25
        let data = samples.withUnsafeBytes { Data($0) }
        let builder = StreamingWaveformEnvelope(channelCount: 2, sampleRate: 48000, duration: 0)
        builder.append(data)
        let streamed = builder.channelEnvelopes()
        for channel in 0..<2 {
            let reference = WaveformEnvelope(pcmData: data, channelCount: 2, sampleRate: 48000, channel: channel)
            XCTAssertEqual(streamed[channel].levels, reference.levels, "channel \(channel)")
            for (fast, exact) in zip(streamed[channel].powerLevels[0], reference.powerLevels[0]) {
                XCTAssertEqual(fast, exact, accuracy: 0.00001, "channel \(channel)")
            }
        }
    }

    func testStreamingWaveformSnapshotsWhileDecoding() throws {
        let builder = StreamingWaveformEnvelope(channelCount: 1, sampleRate: 48000, duration: 1)
        builder.append([Float](repeating: 0.5, count: 512).withUnsafeBytes { Data($0) })
        XCTAssertNil(builder.snapshotIfDue(), "snapshots wait for the interval")
        Thread.sleep(forTimeInterval: 0.3)
        let partial = try XCTUnwrap(builder.snapshotIfDue())
        XCTAssertEqual(partial.first?.frameCount, 512)
        XCTAssertNil(builder.snapshotIfDue())
    }

    func testWaveformLogScaleFollowsDecibelsAndGain() {
        let log = WaveformAmplitudeScale.logarithmic
        XCTAssertEqual(log.height(1, gain: 1), 1)
        XCTAssertEqual(log.height(0.1, gain: 1), 2.0 / 3, accuracy: 0.0001)
        XCTAssertEqual(log.height(-0.1, gain: 1), 2.0 / 3, accuracy: 0.0001)
        XCTAssertEqual(log.height(0.0001, gain: 1), 0)
        XCTAssertEqual(log.height(0, gain: 4), 0)
        // +20 dB of gain lifts −20 dBFS to full scale.
        XCTAssertEqual(log.height(0.1, gain: 10), 1, accuracy: 0.0001)
        XCTAssertEqual(WaveformAmplitudeScale.linear.height(0.5, gain: 4), 1)
        XCTAssertEqual(WaveformAmplitudeScale.linear.height(0.5, gain: 0.5), 0.25)
    }

    func testVolumeLineMapsItsAxisInHalfDecibelSteps() {
        XCTAssertEqual(WaveformVolumeLine.fraction(for: 24), 0)
        XCTAssertEqual(WaveformVolumeLine.fraction(for: -30), 1)
        XCTAssertEqual(WaveformVolumeLine.fraction(for: 99), 0)
        let export = WaveformVolumeLine(decibels: 0, range: MediaAdjustments.audioGainRange, appliesToExport: true)
        XCTAssertEqual(export.decibels(atFraction: WaveformVolumeLine.fraction(for: 6.2)), 6)
        XCTAssertEqual(export.decibels(atFraction: 1.5), -30)
        XCTAssertEqual(export.label, "0 dB")
        // Display-only scaling never shrinks the waveform below its true size.
        let display = WaveformVolumeLine(decibels: 12, range: WaveformVolumeLine.displayRange, appliesToExport: false)
        XCTAssertEqual(display.decibels(atFraction: 0.9), 0)
        XCTAssertEqual(display.label, "4×")
        XCTAssertEqual(WaveformVolumeLine.decibels(forGain: 4), 12.04, accuracy: 0.01)
        XCTAssertEqual(WaveformVolumeLine.gain(for: -20), 0.1, accuracy: 0.0001)
    }

    func testStreamingWaveformBoundsMemoryWhenDurationIsUnderestimated() {
        var samples = [Float](repeating: 0, count: 4097)
        samples[0] = -0.75
        samples[4096] = 0.9
        let builder = StreamingWaveformEnvelope(channelCount: 1, sampleRate: 48000,
                                                duration: 0, maximumBins: 4)
        builder.append(samples.withUnsafeBytes { Data($0) })
        let envelope = builder.envelope()
        XCTAssertLessThanOrEqual(envelope.levels[0].count, 4)
        XCTAssertEqual(envelope.frameCount, samples.count)
        XCTAssertEqual(envelope.peak(from: 0, to: envelope.duration, level: envelope.levels.count - 1),
                       .init(minimum: -0.75, maximum: 0.9))
    }

    func testWaveformCacheRoundTripPreservesPeaksAndRejectsDamage() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: url) }
        let samples: [Float] = [0.00001, -0.00002, 0.8, -0.7, 0]
        let original = WaveformEnvelope(pcmData: samples.withUnsafeBytes { Data($0) },
                                       channelCount: 1, sampleRate: 48000, minimumFramesPerBin: 1)
        try WaveformEnvelopeCache.write(original, to: url)
        let restored = try XCTUnwrap(WaveformEnvelopeCache.read(from: url))
        XCTAssertEqual(restored.levels, original.levels)
        XCTAssertEqual(restored.powerLevels, original.powerLevels)
        XCTAssertEqual(restored.frameCount, original.frameCount)
        XCTAssertEqual(restored.framesPerBin, original.framesPerBin)
        XCTAssertEqual(restored.duration, original.duration, accuracy: 0.000000001)
        let complete = try Data(contentsOf: url)
        try complete.dropLast().write(to: url)
        XCTAssertNil(WaveformEnvelopeCache.read(from: url))
        var invalidVersion = complete
        invalidVersion[0] = 0
        try invalidVersion.write(to: url)
        XCTAssertNil(WaveformEnvelopeCache.read(from: url))
        var invalidPeak = complete
        var nan = Float.nan.bitPattern.littleEndian
        withUnsafeBytes(of: &nan) { invalidPeak.replaceSubrange(40..<44, with: $0) }
        try invalidPeak.write(to: url)
        XCTAssertNil(WaveformEnvelopeCache.read(from: url))
    }

    func testCachedChannelWaveformsSkipDecoder() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let samples: [Float] = [0.8, -0.7, 0, 0]
        let envelope = WaveformEnvelope(pcmData: samples.withUnsafeBytes { Data($0) },
                                       channelCount: 1, sampleRate: 4, minimumFramesPerBin: 1)
        try WaveformEnvelopeCache.write(envelope, to: directory.appendingPathComponent("waveform_a0_c0_of1_peaks_v2.bin"))
        // An invalid decoder path proves a cache hit doesn't start a subprocess.
        let cached = try await NativeWaveformRenderer.generateChannelWaveforms(
            url: URL(fileURLWithPath: "/unused.mov"), ffmpegPath: "/unused-ffmpeg", streamIndex: 0,
            channelCount: 1, channelLayout: "mono", duration: 1, envelopeCacheDirectory: directory)
        XCTAssertEqual(cached.channelLabels, ["Mono"])
        XCTAssertEqual(cached.channelEnvelopes.map(\.levels), [envelope.levels])
        XCTAssertEqual(cached.channelEnvelopes.map(\.powerLevels), [envelope.powerLevels])
    }

    func testWaveformLODPreservesQuietPeaksAndTransients() {
        let samples: [Float] = [0, 0.00001, -0.00002, 0, 0.8, -0.7, 0, 0]
        let data = samples.withUnsafeBytes { Data($0) }
        let envelope = WaveformEnvelope(pcmData: data, channelCount: 1, sampleRate: 8,
                                        minimumFramesPerBin: 1)
        let quiet = envelope.peak(from: 0.125, to: 0.375, level: 0)
        XCTAssertEqual(quiet.maximum, 0.00001, accuracy: 0.000001)
        XCTAssertEqual(quiet.minimum, -0.00002, accuracy: 0.000001)
        let overview = envelope.peak(from: 0, to: 1, level: 3)
        XCTAssertEqual(overview.maximum, 0.8)
        XCTAssertEqual(overview.minimum, -0.7)
        XCTAssertEqual(envelope.level(secondsPerPixel: 0.125), 0)
        XCTAssertEqual(envelope.level(secondsPerPixel: 1), 3)
    }

    func testWaveformDoesNotCancelOppositePhaseChannelsOrAmplifySilence() {
        let samples: [Float] = [0.5, -0.5, 0, 0]
        let envelope = WaveformEnvelope(pcmData: samples.withUnsafeBytes { Data($0) },
                                        channelCount: 2, sampleRate: 2, minimumFramesPerBin: 1)
        XCTAssertEqual(envelope.peak(from: 0, to: 0.5, level: 0),
                       WaveformEnvelope.Peak(minimum: -0.5, maximum: 0.5))
        XCTAssertEqual(envelope.peak(from: 0.5, to: 1, level: 0),
                       WaveformEnvelope.Peak(minimum: 0, maximum: 0))
    }

    private let namingPreferences = FileNamePreferences(
        isEnabled: true, replaceSpaces: true, replaceScandinavianCharacters: true,
        specialCharacterRemovalMode: .loose, includePresetSuffix: true, customTemplateEnabled: false,
        template: "", dateFormat: "yyyyMMdd", counterPadding: 3
    )

    private func outputNames(
        _ group: EncodingGroup, preset: ExportPreset, settings: FileNamePreferences? = nil
    ) -> [String] {
        group.items.map { item in
            FileNameProcessor.outputBaseName(
                inputURL: item.url, override: item.outputFileNameOverride, counter: item.customCounterValue,
                preset: preset, settings: settings ?? namingPreferences, index: item.outputNameIndex
            )
        }
    }

    private func clip(duration: Double, start: Double? = nil, end: Double? = nil) -> VideoItem {
        var item = VideoItem(url: URL(fileURLWithPath: "/tmp/stitching-test.mov"), name: "Test",
                             size: 0, duration: "", status: .waiting, progress: 0, eta: nil, outputURL: nil)
        item.durationSeconds = duration
        item.trimStart = start
        item.trimEnd = end
        return item
    }

    func testRippleTrimTargetsPlayheadAndClosesGap() {
        let first = clip(duration: 20, start: 4, end: 10)
        let second = clip(duration: 30, start: 12, end: 18)
        var items = [first, second]
        XCTAssertEqual(StitchingTimeline.rippleTrim(&items, at: 8, start: true), second.id)
        XCTAssertEqual(items[1].effectiveTrimStart, 14)
        XCTAssertEqual(items[0], first)
        XCTAssertEqual(items.reduce(0) { $0 + StitchingTimeline.duration($1) }, 10)
        XCTAssertEqual(StitchingTimeline.rippleTrim(&items, at: 3, start: false), first.id)
        XCTAssertEqual(items[0].effectiveTrimEnd, 7)
        XCTAssertEqual(StitchingTimeline.location(at: 3, in: items)?.id, second.id)
        XCTAssertEqual(items.reduce(0) { $0 + StitchingTimeline.duration($1) }, 7)
    }

    func testRippleTrimAtBoundaryKeepsNonemptyClip() {
        var items = [clip(duration: 5), clip(duration: 5, start: 1, end: 4)]
        let secondID = items[1].id
        XCTAssertEqual(StitchingTimeline.rippleTrim(&items, at: 5, start: false), secondID)
        XCTAssertGreaterThan(StitchingTimeline.duration(items[1]), 0)
        XCTAssertEqual(items[0].effectiveTrimEnd, 5)
    }

    func testResetTrimAppliesToEntireSelectionOnlyAndKeepsMarkers() {
        var items = [clip(duration: 10, start: 1, end: 4),
                     clip(duration: 10, start: 2, end: 5),
                     clip(duration: 10, start: 3, end: 6)]
        items[0].timelineMarkers = [StitchTimelineMarker(sourceTime: 2, text: "Note")]
        let markers = items[0].timelineMarkers
        let third = items[2]
        StitchingTimeline.resetTrims(&items, selection: Set(items.prefix(2).map(\.id)))
        XCTAssertEqual(items.prefix(2).map(\.effectiveTrimStart), [0, 0])
        XCTAssertEqual(items.prefix(2).map(\.effectiveTrimEnd), [10, 10])
        XCTAssertEqual(items[2], third)
        XCTAssertEqual(items[0].timelineMarkers, markers)
    }

    func testSequenceBoundaryMapsToNextTrimmedSource() {
        let first = clip(duration: 20, start: 4, end: 10)
        let second = clip(duration: 30, start: 12, end: 18)
        let before = StitchingTimeline.location(at: 5.5, in: [first, second])
        XCTAssertEqual(before?.id, first.id)
        XCTAssertEqual(before?.sourceTime, 9.5)
        let boundary = StitchingTimeline.location(at: 6, in: [first, second])
        XCTAssertEqual(boundary?.id, second.id)
        XCTAssertEqual(boundary?.sourceTime, 12)
        XCTAssertEqual(StitchingTimeline.location(at: 8, in: [first, second])?.sourceTime, 14)
    }

    func testScrubbingClampsAndSkipsZeroLengthClips() {
        let empty = clip(duration: 0)
        let valid = clip(duration: 20, start: 5, end: 15)
        XCTAssertEqual(StitchingTimeline.location(at: -4, in: [empty, valid])?.sourceTime, 5)
        XCTAssertEqual(StitchingTimeline.location(at: 100, in: [empty, valid])?.sourceTime, 15)
        XCTAssertNil(StitchingTimeline.location(at: .nan, in: [valid]))
        XCTAssertNil(StitchingTimeline.location(at: 0, in: [empty]))
    }

    func testReorderingChangesTimelineMappingWithoutChangingSourceTrims() {
        let first = clip(duration: 20, start: 4, end: 10)
        let second = clip(duration: 30, start: 12, end: 18)
        XCTAssertEqual(StitchingTimeline.location(at: 0, in: [second, first])?.id, second.id)
        XCTAssertEqual(StitchingTimeline.location(at: 6, in: [second, first])?.sourceTime, 4)
        XCTAssertEqual(first.trimStart, 4)
        XCTAssertEqual(second.trimEnd, 18)
    }

    func testPlaybackSkipsEmptySourcesAndAdvancesAtTrimOut() {
        let empty = clip(duration: 0)
        let first = clip(duration: 20, start: 4, end: 10)
        let second = clip(duration: 30, start: 12, end: 18)
        let items = [empty, first, empty, second]
        let start = StitchingTimeline.playbackLocation(at: 0, in: items)
        XCTAssertEqual(start?.id, first.id)
        XCTAssertEqual(start?.sourceTime, 4)
        let boundary = StitchingTimeline.playbackLocation(at: 6, in: items)
        XCTAssertEqual(boundary?.id, second.id)
        XCTAssertEqual(boundary?.sourceTime, 12)
    }

    func testPlaybackAtSequenceEndRestartsAtFirstTrimInAfterReorder() {
        let first = clip(duration: 20, start: 4, end: 10)
        let second = clip(duration: 30, start: 12, end: 18)
        let replay = StitchingTimeline.playbackLocation(at: 12, in: [second, first])
        XCTAssertEqual(replay?.id, second.id)
        XCTAssertEqual(replay?.sourceTime, 12)
        let singleReplay = StitchingTimeline.playbackLocation(at: 6, in: [first])
        XCTAssertEqual(singleReplay?.id, first.id)
        XCTAssertEqual(singleReplay?.sourceTime, 4)
    }

    func testPlaybackPreservesLastSubframeInsteadOfRestartingEarly() {
        let item = clip(duration: 10, start: 2, end: 8)
        XCTAssertEqual(StitchingTimeline.playbackLocation(at: 5.999, in: [item])?.sourceTime ?? 0,
                       7.999, accuracy: 0.000001)
        XCTAssertNil(StitchingTimeline.playbackLocation(at: .nan, in: [item]))
        XCTAssertNil(StitchingTimeline.playbackLocation(at: 0, in: [clip(duration: 0)]))
    }

    func testTrimCannotCrossOppositeEdgeOrSourceBounds() {
        var item = clip(duration: 10, start: 2, end: 8)
        StitchingTimeline.trim(&item, start: true, to: 50)
        XCTAssertEqual(item.effectiveTrimStart, 7.9, accuracy: 0.0001)
        StitchingTimeline.trim(&item, start: false, to: -50)
        XCTAssertEqual(item.effectiveTrimEnd, 8, accuracy: 0.0001)
        StitchingTimeline.trim(&item, start: true, to: -1)
        XCTAssertNil(item.trimStart)
        StitchingTimeline.trim(&item, start: false, to: 100)
        XCTAssertNil(item.trimEnd)
    }

    func testInvalidTrimInputDoesNotMutateClip() {
        var item = clip(duration: 10, start: 2, end: 8)
        StitchingTimeline.trim(&item, start: true, to: .nan)
        StitchingTimeline.trim(&item, start: false, to: .infinity)
        XCTAssertEqual(item.trimStart, 2)
        XCTAssertEqual(item.trimEnd, 8)
    }

    func testSequenceTimecodeFollowsFirstClipAfterReordering() {
        var first = clip(duration: 20, start: 5)
        first.timecodeConfig = TimecodeConfig(mode: .manual("01:00:00:00"))
        var second = clip(duration: 20)
        second.timecodeConfig = TimecodeConfig(mode: .manual("02:00:00:00"))
        XCTAssertEqual(StitchingTimeline.outputStartTimecode(for: [first, second]), "01:00:00:00")
        XCTAssertEqual(StitchingTimeline.outputStartTimecode(for: [second, first]), "02:00:00:00")
        XCTAssertEqual(StitchingTimeline.sequenceTimeDisplay(6.08, frameRate: 25,
            startTimecode: StitchingTimeline.outputStartTimecode(for: [first, second])), "01:00:06:02")
        XCTAssertNil(StitchingTimeline.outputStartTimecode(for: []))
        XCTAssertNil(StitchingTimeline.outputStartTimecode(for: [clip(duration: 10)]))
    }

    func testSequenceTimecodeDropFrameRolloverAndRelativeFallback() {
        XCTAssertEqual(StitchingTimeline.sequenceTimeDisplay(1 / (30_000.0 / 1001),
            frameRate: 30_000.0 / 1001, startTimecode: "00:00:59;29"), "00:01:00;02")
        XCTAssertEqual(StitchingTimeline.sequenceTimeDisplay(1 / (60_000.0 / 1001),
            frameRate: 60_000.0 / 1001, startTimecode: "00:00:59;59"), "00:01:00;04")
        XCTAssertEqual(StitchingTimeline.sequenceTimeDisplay(1, frameRate: 25,
            startTimecode: "23:59:59:00"), "00:00:00:00")
        XCTAssertEqual(StitchingTimeline.sequenceTimeDisplay(6.08, frameRate: 25,
            startTimecode: nil), "00:00:06:02")
        XCTAssertEqual(StitchingTimeline.sequenceTimeDisplay(6.08, frameRate: nil,
            startTimecode: "01:00:00:00"), "00:00:06")
        XCTAssertEqual(StitchingTimeline.sequenceTimeDisplay(.nan, frameRate: 25,
            startTimecode: nil), "—")
    }

    func testFrameTimecodeAndTrimCountsAt25FPS() {
        XCTAssertEqual(StitchingTimeline.timeDisplay(6.08, frameRate: 25), "00:00:06:02")
        XCTAssertEqual(StitchingTimeline.timeDisplay(6.08, frameRate: 25, compact: true), "00:06:02")
        XCTAssertEqual(StitchingTimeline.frameCount(0.48, rate: 25), 12)
        XCTAssertEqual(StitchingTimeline.timeDisplay(6.08, frameRate: nil), "00:00:06")
    }

    func testFractionalFrameRateUsesActualFrameCount() {
        let rate = 30_000.0 / 1001
        XCTAssertEqual(StitchingTimeline.timeDisplay(60 / rate, frameRate: rate), "00:00:02:00")
        XCTAssertEqual(StitchingTimeline.frameCount(60 / rate, rate: rate), 60)
    }

    func testTrimSnapsToFramesAndKeepsAtLeastOneFrame() {
        var item = clip(duration: 10, start: 2, end: 8)
        item.imageSequenceConfig = ImageSequenceConfig(
            pattern: "frame_%04d.png", directory: URL(fileURLWithPath: "/tmp/sequence"),
            startNumber: 1, endNumber: 250, frameRate: 25, imageFormat: .png
        )
        StitchingTimeline.trim(&item, start: true, to: 2.071)
        XCTAssertEqual(item.effectiveTrimStart, 2.08, accuracy: 0.000001)
        StitchingTimeline.trim(&item, start: true, to: 50)
        XCTAssertEqual(item.effectiveTrimStart, 7.96, accuracy: 0.000001)
        StitchingTimeline.trim(&item, start: false, to: 0)
        XCTAssertEqual(item.effectiveTrimEnd, 8, accuracy: 0.000001)
        StitchingTimeline.trim(&item, start: false, to: 20)
        XCTAssertNil(item.trimEnd)
    }

    func testMovingMultipleClipsForwardPreservesOrderTrimsAndGaplessMapping() {
        let original = (0..<5).map { _ in clip(duration: 20, start: 4, end: 10) }
        var items = original
        StitchingTimeline.move(&items, selection: [original[1].id, original[2].id], to: 5)
        XCTAssertEqual(items.map(\.id), [original[0], original[3], original[4], original[1], original[2]].map(\.id))
        XCTAssertEqual(items.reduce(0) { $0 + StitchingTimeline.duration($1) }, 30)
        for (index, item) in items.enumerated() {
            XCTAssertEqual(item.trimStart, 4)
            XCTAssertEqual(item.trimEnd, 10)
            XCTAssertEqual(StitchingTimeline.location(at: Double(index * 6), in: items)?.id, item.id)
        }
    }

    func testMovingDiscontiguousClipsToBeginningPreservesSequenceOrder() {
        let original = (0..<5).map { _ in clip(duration: 10) }
        var items = original
        StitchingTimeline.move(&items, selection: [original[1].id, original[3].id], to: 0)
        XCTAssertEqual(items.map(\.id), [original[1], original[3], original[0], original[2], original[4]].map(\.id))
    }

    func testDroppingWithinSelectionOrMovingAllClipsDoesNotChangeOrder() {
        let original = (0..<4).map { _ in clip(duration: 10) }
        for boundary in 1...3 {
            var items = original
            StitchingTimeline.move(&items, selection: [original[1].id, original[2].id], to: boundary)
            XCTAssertEqual(items.map(\.id), original.map(\.id))
        }
        var items = original
        StitchingTimeline.move(&items, selection: Set(original.map(\.id)), to: 4)
        XCTAssertEqual(items.map(\.id), original.map(\.id))
    }

    func testShiftSelectionExtendsInBothDirectionsFromAnchor() {
        let ids = (0..<5).map { _ in UUID() }
        XCTAssertEqual(StitchingTimeline.selectionRange(from: ids[1], through: ids[4], in: ids), Set(ids[1...4]))
        XCTAssertEqual(StitchingTimeline.selectionRange(from: ids[3], through: ids[0], in: ids), Set(ids[0...3]))
        XCTAssertEqual(StitchingTimeline.selectionRange(from: UUID(), through: ids[2], in: ids), [ids[2]])
    }

    func testDropTargetsSnapAtClipMidpointsIncludingTimelineEnds() {
        let widths = [100.0, 20, 200]
        XCTAssertEqual(StitchingTimeline.insertionBoundary(at: -20, widths: widths), 0)
        XCTAssertEqual(StitchingTimeline.insertionBoundary(at: 49, widths: widths), 0)
        XCTAssertEqual(StitchingTimeline.insertionBoundary(at: 50, widths: widths), 1)
        XCTAssertEqual(StitchingTimeline.insertionBoundary(at: 110, widths: widths), 2)
        XCTAssertEqual(StitchingTimeline.insertionBoundary(at: 219, widths: widths), 2)
        XCTAssertEqual(StitchingTimeline.insertionBoundary(at: 220, widths: widths), 3)
        XCTAssertEqual(StitchingTimeline.insertionBoundary(at: 500, widths: widths), 3)
    }

}

final class GroupEditorWindowLayoutTests: XCTestCase {
    func testOversizedSavedWindowFitsUsableScreen() {
        let screen = CGRect(x: 0, y: 40, width: 1440, height: 838)
        let saved = CGRect(x: 0, y: -900, width: 1440, height: 1800)
        XCTAssertEqual(GroupEditorWindowLayout.fittedFrame(saved, within: screen), screen)
    }

    func testValidSavedFrameIsPreserved() {
        let screen = CGRect(x: 0, y: 40, width: 1920, height: 1018)
        let saved = CGRect(x: 100, y: 100, width: 1120, height: 822)
        XCTAssertEqual(GroupEditorWindowLayout.fittedFrame(saved, within: screen), saved)
    }

    func testOffscreenWindowMovesInsideSecondaryDisplayWithoutResizing() {
        let screen = CGRect(x: -1920, y: 40, width: 1920, height: 1018)
        let saved = CGRect(x: 100, y: -400, width: 1120, height: 822)
        let expected = CGRect(x: -1120, y: 40, width: 1120, height: 822)
        XCTAssertEqual(GroupEditorWindowLayout.fittedFrame(saved, within: screen), expected)
    }

    func testDefaultWindowFitsSmallDisplay() {
        let screen = CGRect(x: 0, y: 40, width: 1024, height: 638)
        let initial = CGRect(x: 0, y: 0, width: 1120, height: 822)
        XCTAssertEqual(GroupEditorWindowLayout.fittedFrame(initial, within: screen), screen)
    }
}

final class SourceAudioMeterTests: XCTestCase {
    func testMonoTracksShareOneBankWhileStereoAndSurroundStaySeparate() {
        let groups = SourceAudioMeterGroup.groups(channelCounts: [1, 2, 1, 6, 1])
        XCTAssertEqual(groups.map(\.tracks), [[0, 2, 4], [1], [3]])
        XCTAssertEqual(groups.map(\.isMultiMono), [true, false, false])
        XCTAssertEqual(SourceAudioMeterGroup.groups(channelCounts: [1, 1]).map(\.tracks), [[0, 1]])
        XCTAssertEqual(SourceAudioMeterGroup.groups(channelCounts: [2, 2]).map(\.tracks), [[0], [1]])
        XCTAssertEqual(SourceAudioMeterGroup.groups(channelCounts: [nil, 1, 1]).map(\.tracks), [[0], [1, 2]])
        XCTAssertTrue(SourceAudioMeterGroup.groups(channelCounts: []).isEmpty)
    }

    func testEightChannelPeaksAreIndependentAndUseDBFS() {
        let request = SourceAudioMeterRequest(url: URL(fileURLWithPath: "/tmp/meter.wav"),
                                             track: 1, channels: 8, window: 0)
        let channelSamples: [Float] = [1, 0.5, 0.25, 0.125, 0, -0.5, .nan, .infinity]
        let samples = (0..<480).flatMap { _ in channelSamples }
        let chunk = SourceAudioMeterChunk(request: request, pcm: samples.withUnsafeBytes { Data($0) })
        let levels = chunk.levels(at: 0)
        XCTAssertEqual(levels.count, 8)
        XCTAssertEqual(levels[0], 0, accuracy: 0.001)
        XCTAssertEqual(levels[1], -6.0206, accuracy: 0.001)
        XCTAssertEqual(levels[2], -12.0412, accuracy: 0.001)
        XCTAssertEqual(levels[3], -18.0618, accuracy: 0.001)
        XCTAssertEqual(levels[4], -60)
        XCTAssertEqual(levels[5], -6.0206, accuracy: 0.001)
        XCTAssertEqual(levels[6], -60)
        XCTAssertEqual(levels[7], -60)
    }

    func testSeekingOutsideDecodedWindowReturnsSilence() {
        let request = SourceAudioMeterRequest(url: URL(fileURLWithPath: "/tmp/meter.wav"),
                                             track: 0, channels: 1, window: 1)
        let samples = Array(repeating: Float(1), count: 480)
        let chunk = SourceAudioMeterChunk(request: request, pcm: samples.withUnsafeBytes { Data($0) })
        XCTAssertEqual(chunk.levels(at: 8), [0])
        for time in [0.0, 7.99, 8.5, 16, .nan, .infinity] {
            XCTAssertEqual(chunk.levels(at: time), [-60])
        }
    }

    func testDecoderSelectsAudioOrdinalWithoutDownmixing() {
        let request = SourceAudioMeterRequest(url: URL(fileURLWithPath: "/tmp/meter.mkv"),
                                             track: 2, channels: 6, window: 2)
        let arguments = SourceAudioMeterDecoder.arguments(for: request)
        XCTAssertEqual(arguments[arguments.firstIndex(of: "-map")! + 1], "0:a:2")
        XCTAssertEqual(arguments[arguments.firstIndex(of: "-ss")! + 1], "16.0")
        XCTAssertFalse(arguments.contains("-ac"))
        XCTAssertTrue(arguments.joined().contains("pan=6c|c0=c0|c1=c1|c2=c2|c3=c3|c4=c4|c5=c5,"))
        let many = SourceAudioMeterRequest(url: request.url, track: 1, channels: 16, window: 0)
        XCTAssertEqual(many.displayedChannels, 8)
        XCTAssertTrue(SourceAudioMeterDecoder.arguments(for: many).joined().contains("pan=8c|c0=c0|c1=c1"))
    }

    func testDecodedMultitrackFixtureHasSeparateSourceLevels() async throws {
        let path = try XCTUnwrap(BinaryPathResolver.ffmpegPath)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("meter.mkv")
        let result = try await SubprocessRunner().run(SubprocessRequest(
            executableURL: URL(fileURLWithPath: path),
            arguments: ["-hide_banner", "-loglevel", "error", "-nostdin",
                        "-f", "lavfi", "-i", "aevalsrc=0.5|0.25:s=48000:d=10:c=stereo",
                        "-itsoffset", "0.5", "-f", "lavfi", "-i", "aevalsrc=0.1|0.2|0.3|0.4|0.5|0.6|0.7|0.8:s=48000:d=10:c=7.1",
                        "-map", "0:a", "-map", "1:a", "-c:a", "pcm_f32le", "-y", url.path],
            timeout: .seconds(20)
        ))
        XCTAssertTrue(result.succeeded, result.standardErrorText)
        let stereo = try await SourceAudioMeterDecoder.decode(.init(url: url, track: 0, channels: 2, window: 0))
        XCTAssertEqual(stereo.levels(at: 1)[0], -6.0206, accuracy: 0.01)
        XCTAssertEqual(stereo.levels(at: 1)[1], -12.0412, accuracy: 0.01)
        let delayed = try await SourceAudioMeterDecoder.decode(.init(url: url, track: 1, channels: 8, window: 0))
        XCTAssertEqual(delayed.levels(at: 0.1), Array(repeating: -60, count: 8))
        XCTAssertEqual(delayed.levels(at: 0.75)[0], -20, accuracy: 0.01)
        // Channel and combined waveforms must keep the same source-time origin as playback and metering.
        let channelEnvelopes = try await NativeWaveformRenderer.generateChannelWaveforms(
            url: url, ffmpegPath: path, streamIndex: 1, channelCount: 8,
            channelLayout: "7.1", duration: 10.5, envelopeCacheDirectory: directory
        ).channelEnvelopes
        let envelope = try XCTUnwrap(WaveformEnvelope.merging(channelEnvelopes))
        XCTAssertEqual(envelope.duration, 10.5, accuracy: 0.01)
        XCTAssertEqual(envelope.peak(from: 0.1, to: 0.2, level: 0), .init(minimum: 0, maximum: 0))
        XCTAssertEqual(envelope.peak(from: 0.75, to: 0.8, level: 0).maximum, 0.8, accuracy: 0.001)
        let cachedChannels = try await NativeWaveformRenderer.generateChannelWaveforms(
            url: url, ffmpegPath: "/unused-ffmpeg", streamIndex: 1, channelCount: 8,
            channelLayout: "7.1", duration: 10.5, envelopeCacheDirectory: directory
        ).channelEnvelopes
        XCTAssertEqual(cachedChannels.map(\.levels), channelEnvelopes.map(\.levels))
        XCTAssertEqual(channelEnvelopes.count, 8)
        for (index, channel) in channelEnvelopes.enumerated() {
            XCTAssertEqual(channel.duration, 10.5, accuracy: 0.01)
            XCTAssertEqual(channel.peak(from: 0.1, to: 0.2, level: 0), .init(minimum: 0, maximum: 0))
            XCTAssertEqual(channel.peak(from: 0.75, to: 0.8, level: 0).maximum,
                           Float(index + 1) / 10, accuracy: 0.001)
            XCTAssertEqual(try XCTUnwrap(channel.rms(from: 0.75, to: 0.8, level: 0)),
                           Float(index + 1) / 10, accuracy: 0.001)
        }
        let surround = try await SourceAudioMeterDecoder.decode(.init(url: url, track: 1, channels: 8, window: 1))
        let levels = surround.levels(at: 9)
        XCTAssertEqual(levels.count, 8)
        for index in 0..<8 {
            XCTAssertEqual(levels[index], 20 * log10(Float(index + 1) / 10), accuracy: 0.01)
        }
    }

    /// A probed channel count that differs from the decoded stream must neither mix
    /// channels together nor stretch the waveform's time axis.
    func testChannelWaveformKeepsChannelsAndTimelineWhenProbedCountIsWrong() async throws {
        let path = try XCTUnwrap(BinaryPathResolver.ffmpegPath)
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appendingPathComponent("channels.mkv")
        let result = try await SubprocessRunner().run(SubprocessRequest(
            executableURL: URL(fileURLWithPath: path),
            arguments: ["-hide_banner", "-loglevel", "error", "-nostdin",
                        "-f", "lavfi", "-i", "aevalsrc=0.5|0.25:s=48000:d=2:c=stereo",
                        "-f", "lavfi", "-i", "aevalsrc=0.1|0.2|0.3|0.4|0.5|0.6|0.7|0.8:s=48000:d=2:c=7.1",
                        "-map", "0:a", "-map", "1:a", "-c:a", "pcm_f32le", "-y", url.path],
            timeout: .seconds(20)
        ))
        XCTAssertTrue(result.succeeded, result.standardErrorText)

        // Stereo described as 5.1: the real channels keep their place, the rest are silent.
        let wide = try await NativeWaveformRenderer.generateChannelWaveforms(
            url: url, ffmpegPath: path, streamIndex: 0, channelCount: 6, channelLayout: "5.1", duration: 2
        ).channelEnvelopes
        XCTAssertEqual(wide.count, 6)
        for (index, channel) in wide.enumerated() {
            XCTAssertEqual(channel.duration, 2, accuracy: 0.01)
            let expected: Float = index == 0 ? 0.5 : index == 1 ? 0.25 : 0
            XCTAssertEqual(channel.peak(from: 0, to: 2, level: 0).maximum, expected, accuracy: 0.001)
        }

        // 7.1 described as stereo: the first two channels, unmixed.
        let narrow = try await NativeWaveformRenderer.generateChannelWaveforms(
            url: url, ffmpegPath: path, streamIndex: 1, channelCount: 2, channelLayout: "stereo", duration: 2
        ).channelEnvelopes
        XCTAssertEqual(narrow.count, 2)
        for (index, channel) in narrow.enumerated() {
            XCTAssertEqual(channel.duration, 2, accuracy: 0.01)
            XCTAssertEqual(channel.peak(from: 0, to: 2, level: 0).maximum, Float(index + 1) / 10, accuracy: 0.001)
        }
    }
}

final class TrimmedStreamCopyMergeTests: XCTestCase {
    /// A trimmed Stream Copy merge keeps every audio track, and trimming an open GOP
    /// leaves no backwards timestamps in an FFmpeg-written MPEG-2 MXF. Frames and
    /// samples at the joins must match the sources.
    func testTrimmedStreamCopyMXFMergeKeepsAudioTracksAndMonotonicTimestamps() async throws {
        guard let ffmpeg = BinaryPathResolver.ffmpegPath else { throw XCTSkip("FFmpeg is not bundled") }
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("TrimmedStreamCopyMerge-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }

        // XDCAM HD422-style MPEG-2, open GOP of 12 with two B-frames, 3 s at 25 fps,
        // and two mono tracks of distinct seeded noise so every sample run is unique.
        let clips = try (0..<3).map { index in
            let url = folder.appendingPathComponent("C00\(index).mxf")
            let result = try Self.run(ffmpeg, [
                "-f", "lavfi", "-i", "testsrc2=size=1920x1080:rate=25",
                "-f", "lavfi", "-i", "anoisesrc=sample_rate=48000:seed=\(index * 2 + 1)",
                "-f", "lavfi", "-i", "anoisesrc=sample_rate=48000:seed=\(index * 2 + 2)",
                "-map", "0:v", "-map", "1:a", "-map", "2:a", "-t", "3",
                "-c:v", "mpeg2video", "-pix_fmt", "yuv422p", "-b:v", "50M", "-minrate", "50M", "-maxrate", "50M",
                "-bufsize", "17825792", "-g", "12", "-bf", "2",
                "-c:a", "pcm_s24le", "-y", url.path,
            ])
            XCTAssertEqual(result.status, 0, result.errors)
            return url
        }
        // Both start trims fall between keyframes, so their GOPs begin with leading B-frames.
        let merged = try await Self.merge(clips, in: folder, trims: [(17.0 / 25, 63.0 / 25), nil, (41.0 / 25, nil)])

        let decode = try Self.run(ffmpeg, ["-i", merged.path, "-map", "0:v", "-map", "0:a", "-f", "null", "-"])
        XCTAssertEqual(decode.status, 0)
        XCTAssertEqual(decode.errors, "", "Decoding the merge must not report non-monotonic timestamps")
        let probe = try Self.run(ffmpeg, ["-v", "info", "-i", merged.path])
        XCTAssertEqual(probe.errors.components(separatedBy: "Audio: pcm_s24le").count - 1, 2, probe.errors)

        // Each clip contributes one contiguous run of its own frames and samples; the
        // untrimmed middle clip contributes all of them.
        let frames = try Self.frameHashes(ffmpeg, merged)
        let sourceFrames = try clips.map { try Self.frameHashes(ffmpeg, $0) }
        let frameRuns = Self.contiguousRuns(of: frames, in: sourceFrames, window: 1)
        XCTAssertEqual(frameRuns.map(\.count).reduce(0, +), frames.count, "\(frameRuns)")
        XCTAssertEqual(frameRuns.count, 3)
        XCTAssertEqual(frameRuns.dropFirst().first?.start, 0)
        XCTAssertEqual(frameRuns.dropFirst().first?.count, sourceFrames[1].count)
        for track in 0..<2 {
            let samples = try Self.samples(ffmpeg, merged, track: track)
            let sourceSamples = try clips.map { try Self.samples(ffmpeg, $0, track: track) }
            let runs = Self.contiguousRuns(of: samples, in: sourceSamples, window: 16)
            XCTAssertEqual(runs.map(\.count).reduce(0, +), samples.count, "track \(track): \(runs)")
            XCTAssertEqual(runs.count, 3, "track \(track)")
            XCTAssertEqual(runs.dropFirst().first?.count, sourceSamples[1].count, "track \(track)")
        }
    }

    func testRenumberingLeavesNonMPEG2AndClosedGOPMXFUntouched() throws {
        guard let ffmpeg = BinaryPathResolver.ffmpegPath else { throw XCTSkip("FFmpeg is not bundled") }
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("MXFRenumbering-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
        for (name, codec) in [("dnx.mxf", ["-c:v", "dnxhd", "-profile:v", "dnxhr_sq", "-pix_fmt", "yuv422p"]),
                              ("mpeg2.mxf", ["-c:v", "mpeg2video", "-pix_fmt", "yuv422p", "-b:v", "50M", "-g", "12", "-bf", "2"])] {
            let url = folder.appendingPathComponent(name)
            let result = try Self.run(ffmpeg, ["-f", "lavfi", "-i", "testsrc2=size=1920x1080:rate=25", "-t", "1"] + codec + ["-y", url.path])
            XCTAssertEqual(result.status, 0, result.errors)
            let before = try Data(contentsOf: url)
            XCTAssertFalse(try MXFMPEG2LeadingGOPRenumbering.renumberFirstGOP(at: url), name)
            XCTAssertEqual(try Data(contentsOf: url), before, name)
        }
    }

    /// FFmpeg can't index Long GOP H.264 in MXF, so its Stream Copy output decoded with
    /// backwards timestamps and lost frames. Trimmed clips and the merge are rewrapped by bmx.
    func testTrimmedStreamCopyH264MXFMergeKeepsEveryFrame() async throws {
        guard let ffmpeg = BinaryPathResolver.ffmpegPath, let bmx = BinaryPathResolver.bmxtranswrapPath else {
            throw XCTSkip("FFmpeg or bmxtranswrap is not bundled")
        }
        let folder = try Self.temporaryFolder("TrimmedH264MXFMerge")
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }

        // XAVC Long-style 4:2:2 10-bit H.264 with B-frames, wrapped by bmx like a camera file.
        let clips = try (0..<3).map { index in
            let ffmpegURL = folder.appendingPathComponent("ffmpeg\(index).mxf")
            let result = try Self.run(ffmpeg, [
                "-f", "lavfi", "-i", "testsrc2=size=1280x720:rate=25",
                "-f", "lavfi", "-i", "anoisesrc=sample_rate=48000:seed=\(index * 2 + 1)",
                "-f", "lavfi", "-i", "anoisesrc=sample_rate=48000:seed=\(index * 2 + 2)",
                "-map", "0:v", "-map", "1:a", "-map", "2:a", "-t", "3",
                "-c:v", "libx264", "-pix_fmt", "yuv422p10le", "-g", "12", "-bf", "3", "-x264-params", "b-pyramid=normal",
                "-c:a", "pcm_s24le", "-y", ffmpegURL.path,
            ])
            XCTAssertEqual(result.status, 0, result.errors)
            let url = folder.appendingPathComponent("C00\(index).mxf")
            let wrap = try Self.run(bmx, ["-t", "op1a", "-o", url.path, ffmpegURL.path], tool: true)
            XCTAssertEqual(wrap.status, 0, wrap.errors)
            return url
        }
        let merged = try await Self.merge(clips, in: folder, trims: [(17.0 / 25, 63.0 / 25), nil, (41.0 / 25, 70.0 / 25)])

        let decode = try Self.run(ffmpeg, ["-i", merged.path, "-map", "0:v", "-map", "0:a", "-f", "null", "-"])
        XCTAssertEqual(decode.status, 0)
        XCTAssertEqual(decode.errors, "", "Decoding the merge must not report non-monotonic timestamps")
        let probe = try Self.run(ffmpeg, ["-v", "info", "-i", merged.path])
        XCTAssertEqual(probe.errors.components(separatedBy: "Audio: pcm_s24le").count - 1, 2, probe.errors)

        let frames = try Self.frameHashes(ffmpeg, merged)
        let sourceFrames = try clips.map { try Self.frameHashes(ffmpeg, $0) }
        let runs = Self.contiguousRuns(of: frames, in: sourceFrames, window: 1)
        XCTAssertEqual(runs.map(\.count).reduce(0, +), frames.count, "\(runs)")
        XCTAssertEqual(runs.count, 3, "\(runs)")
        XCTAssertEqual(runs.dropFirst().first?.count, sourceFrames[1].count)
        Self.assertRun(runs.first, covers: 17..<63)
        Self.assertRun(runs.last, covers: 41..<70)
    }

    /// FFmpeg's `-t` ends a Stream Copy by decode time, which kept a reference picture
    /// from past an HEVC end trim and dropped the B-frames before it.
    func testStreamCopyEndTrimOfHEVCMOVEndsOnContiguousSourceFrames() async throws {
        guard let ffmpeg = BinaryPathResolver.ffmpegPath else { throw XCTSkip("FFmpeg is not bundled") }
        let folder = try Self.temporaryFolder("TrimmedHEVCMerge")
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
        let clips = try (0..<2).map { index in
            let url = folder.appendingPathComponent("C00\(index).mov")
            let result = try Self.run(ffmpeg, [
                "-f", "lavfi", "-i", "testsrc2=size=640x360:rate=25",
                "-f", "lavfi", "-i", "anoisesrc=sample_rate=48000:seed=\(index + 1)", "-t", "4",
                "-c:v", "libx265", "-x265-params", "keyint=50:bframes=4:b-pyramid=1:log-level=error", "-tag:v", "hvc1",
                "-c:a", "pcm_s24le", "-y", url.path,
            ])
            XCTAssertEqual(result.status, 0, result.errors)
            return url
        }
        // Ends between the clean points of a four-B-frame pyramid.
        let merged = try await Self.merge(clips, in: folder, trims: [(nil, 50.0 / 25), (10.0 / 25, 62.0 / 25)])

        let frames = try Self.frameHashes(ffmpeg, merged)
        let sourceFrames = try clips.map { try Self.frameHashes(ffmpeg, $0) }
        let runs = Self.contiguousRuns(of: frames, in: sourceFrames, window: 1)
        XCTAssertEqual(runs.map(\.count).reduce(0, +), frames.count, "\(runs)")
        XCTAssertEqual(runs.count, 2, "\(runs)")
        Self.assertRun(runs.first, covers: 0..<50)
        Self.assertRun(runs.last, covers: 10..<62)
    }

    /// Single-file Stream Copy exports end the same clean way as merged clips.
    func testStreamCopyExportEndTrimOfHEVCMOVEndsOnContiguousSourceFrames() async throws {
        guard let ffmpeg = BinaryPathResolver.ffmpegPath else { throw XCTSkip("FFmpeg is not bundled") }
        let folder = try Self.temporaryFolder("TrimmedHEVCExport")
        addTeardownBlock { try? FileManager.default.removeItem(at: folder) }
        let source = folder.appendingPathComponent("C000.mov")
        let result = try Self.run(ffmpeg, [
            "-f", "lavfi", "-i", "testsrc2=size=640x360:rate=25",
            "-f", "lavfi", "-i", "anoisesrc=sample_rate=48000:seed=1", "-t", "4",
            "-c:v", "libx265", "-x265-params", "keyint=50:bframes=4:b-pyramid=1:log-level=error", "-tag:v", "hvc1",
            "-c:a", "pcm_s24le", "-y", source.path,
        ])
        XCTAssertEqual(result.status, 0, result.errors)
        let sourceFrames = try Self.frameHashes(ffmpeg, source)
        // Ends between the clean points of a four-B-frame pyramid, with and without a start trim.
        for (start, end) in [(nil, 50.0 / 25), (10.0 / 25, 62.0 / 25)] as [(Double?, Double)] {
            let output = folder.appendingPathComponent(UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
            let suite = "StreamCopyExport.\(UUID().uuidString)"
            let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
            defer { defaults.removePersistentDomain(forName: suite) }
            defaults.set(false, forKey: AppConstants.saveNextToOriginalKey)
            let settings = ConversionPreparationSettings(preset: .streamCopy, defaults: defaults)
            let manager = ConversionManager(preparationSettingsProvider: { _ in settings })
            var item = VideoItem(url: source, name: source.lastPathComponent, size: 0, duration: "--:--",
                                 status: .waiting, progress: 0, eta: nil, outputURL: nil)
            item.includeDateTag = false
            item.trimStart = start
            item.trimEnd = end
            let storage = OSAllocatedUnfairLock(initialState: [item])
            await manager.convertGroup(
                items: Self.binding(storage), outputFolder: output.path, preset: .streamCopy, concatEnabled: false,
                transcriptionEnabled: false, uploadEnabled: false, analyticsEnabled: false
            )
            for _ in 0..<600 where storage.withLock({ $0.contains { $0.status == .converting || $0.status == .waiting } }) {
                try await Task.sleep(for: .milliseconds(200))
            }
            let finished = try XCTUnwrap(storage.withLock { $0.first })
            XCTAssertEqual(finished.status, .done, finished.conversionError ?? "")
            let frames = try Self.frameHashes(ffmpeg, try XCTUnwrap(finished.outputURL))
            let runs = Self.contiguousRuns(of: frames, in: [sourceFrames], window: 1)
            XCTAssertEqual(runs.map(\.count).reduce(0, +), frames.count, "\(runs)")
            Self.assertRun(runs.first, covers: Int(((start ?? 0) * 25).rounded())..<Int((end * 25).rounded()))
        }
    }

    func testStreamCopyEndCutWaitsForEveryPictureShownBeforeIt() throws {
        // I0 P4 B2 B1 B3 P8 B6 B5 B7: every picture before 5 and 9 is decoded first.
        let order: [Int64] = [0, 4, 2, 1, 3, 8, 6, 5, 7, 12, 10, 9, 11]
        let packets = order.enumerated().map { FrameCRC.Packet(dts: Int64($0.offset) - 1, pts: $0.element) }
        XCTAssertEqual(StreamCopyEndCut.cleanEnd(packets: packets, timeBase: 1, requestedEnd: 2), 5)
        XCTAssertEqual(StreamCopyEndCut.cleanEnd(packets: packets, timeBase: 1, requestedEnd: 5), 5)
        XCTAssertEqual(StreamCopyEndCut.cleanEnd(packets: packets, timeBase: 1, requestedEnd: 5.5), 9)
        XCTAssertNil(StreamCopyEndCut.cleanEnd(packets: packets, timeBase: 1, requestedEnd: 10))

        let text = "#tb 0: 1/12800\n#media_type 0: video\n0,      -1024,          0,      512,    97488, 0xad06a3f8\n0,       -512,       2048,      512,    77251, 0xec7b2872, F=0x0\n"
        let parsed = try XCTUnwrap(FrameCRC.packets(from: text))
        XCTAssertEqual(parsed.timeBase, 1.0 / 12800)
        XCTAssertEqual(parsed.packets, [.init(dts: -1024, pts: 0), .init(dts: -512, pts: 2048)])
    }

    func testStreamCopyEndCutKeepsTheRequestedEndWhenVideoStopsBeforeIt() {
        // Cover art: one picture at 0.
        let coverArt = "#tb 0: 1/90000\n0,          0,          0,        1,    41230, 0x1d2c3b4a\n"
        XCTAssertEqual(StreamCopyEndCut.cut(fromListing: coverArt, end: 30), .unknown)
        XCTAssertEqual(StreamCopyEndCut.Cut.unknown.duration(requested: 30), 30)

        // A video track ending at 9 s, before a 30 s end.
        let shortVideo = "#tb 0: 1/1\n" + (0..<10).map { "0, \($0), \($0), 1, 100, 0x0\n" }.joined()
        XCTAssertEqual(StreamCopyEndCut.cut(fromListing: shortVideo, end: 30), .unknown)

        // Video reaching the end with no clean point before it stops keeps the rest.
        let order: [Int64] = [0, 4, 2, 1, 3]
        let tail = "#tb 0: 1/1\n" + order.enumerated().map { "0, \($0.offset - 1), \($0.element), 1, 100, 0x0\n" }.joined()
        XCTAssertEqual(StreamCopyEndCut.cut(fromListing: tail, end: 3.5), .endOfFile)
    }

    func testAVCMXFStreamCopyUsesExactEditRates() {
        XCTAssertEqual(AVCMXFStreamCopy.exactFrameRate(25), "25")
        XCTAssertEqual(AVCMXFStreamCopy.exactFrameRate(29.97), "30000/1001")
        XCTAssertEqual(AVCMXFStreamCopy.exactFrameRate(59.94), "60000/1001")
        XCTAssertEqual(AVCMXFStreamCopy.exactFrameRate(23.976), "24000/1001")
        XCTAssertEqual(AVCMXFStreamCopy.exactFrameRate(12.5), "25/2")
        XCTAssertNil(AVCMXFStreamCopy.exactFrameRate(17.3))
    }

    /// The run starts at or before `frames` and ends at or after it, within one mini-GOP.
    private static func assertRun(_ run: Run?, covers frames: Range<Int>, file: StaticString = #filePath, line: UInt = #line) {
        guard let run else { return XCTFail("missing run", file: file, line: line) }
        XCTAssertLessThanOrEqual(run.start, frames.lowerBound, "\(run)", file: file, line: line)
        XCTAssertGreaterThanOrEqual(run.start + run.count, frames.upperBound, "\(run)", file: file, line: line)
        XCTAssertLessThan(run.start + run.count, frames.upperBound + 8, "\(run)", file: file, line: line)
    }

    private static func temporaryFolder(_ name: String) throws -> URL {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(name)-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// Runs a Stream Copy merge of `clips` with the given (start, end) trims and returns its output.
    private static func merge(_ clips: [URL], in folder: URL, trims: [(Double?, Double?)?]) async throws -> URL {
        let output = folder.appendingPathComponent("out", isDirectory: true)
        try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
        let suite = "TrimmedStreamCopyMerge.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(false, forKey: AppConstants.exportStitchMarkersKey)
        defaults.set(false, forKey: AppConstants.saveNextToOriginalKey)
        let settings = ConversionPreparationSettings(preset: .streamCopy, defaults: defaults)
        let manager = ConversionManager(preparationSettingsProvider: { _ in settings })
        var items = clips.map { url in
            VideoItem(url: url, name: url.lastPathComponent, size: 0, duration: "--:--", status: .waiting,
                      progress: 0, eta: nil, outputURL: nil)
        }
        for (index, trim) in trims.enumerated() {
            items[index].includeDateTag = false
            items[index].trimStart = trim?.0
            items[index].trimEnd = trim?.1
        }
        let storage = OSAllocatedUnfairLock(initialState: items)

        await manager.convertGroup(
            items: binding(storage), outputFolder: output.path, preset: .streamCopy,
            concatEnabled: true, groupName: "trimmed",
            transcriptionEnabled: false, uploadEnabled: false, analyticsEnabled: false
        )
        for _ in 0..<600 where storage.withLock({ $0.contains { $0.status == .converting || $0.status == .waiting } }) {
            try await Task.sleep(for: .milliseconds(200))
        }
        let finished = storage.withLock { $0 }
        XCTAssertEqual(finished.map(\.status), Array(repeating: .done, count: clips.count),
                       finished.compactMap(\.conversionError).joined(separator: "; "))
        return try XCTUnwrap(finished.first?.outputURL)
    }

    private struct Run: CustomStringConvertible {
        let source: Int
        let start: Int
        let count: Int
        var description: String { "source \(source) from \(start) × \(count)" }
    }

    /// Splits `merged` into maximal runs that each continue one source in order. A run
    /// starts where the source matches the next `window` values, which must not be
    /// longer than the shortest run.
    private static func contiguousRuns<T: Equatable>(of merged: [T], in sources: [[T]], window: Int) -> [Run] {
        var runs: [Run] = []
        var position = 0
        for (index, source) in sources.enumerated() where position < merged.count {
            let window = merged[position..<min(position + window, merged.count)]
            guard let start = source.indices.first(where: { source[$0...].starts(with: window) }) else { break }
            var count = 0
            while position + count < merged.count, start + count < source.count,
                  merged[position + count] == source[start + count] {
                count += 1
            }
            runs.append(Run(source: index, start: start, count: count))
            position += count
        }
        return runs
    }

    private static func frameHashes(_ ffmpeg: String, _ url: URL) throws -> [String] {
        let result = try run(ffmpeg, ["-i", url.path, "-map", "0:v:0", "-f", "framemd5", "-"])
        return String(decoding: result.output, as: UTF8.self).split(separator: "\n")
            .filter { !$0.hasPrefix("#") }
            .compactMap { $0.split(separator: ",").last.map { $0.trimmingCharacters(in: .whitespaces) } }
    }

    private static func samples(_ ffmpeg: String, _ url: URL, track: Int) throws -> [Int32] {
        let data = try run(ffmpeg, ["-i", url.path, "-map", "0:a:\(track)", "-f", "s32le", "-"]).output
        return data.withUnsafeBytes { Array($0.bindMemory(to: Int32.self)) }
    }

    private static func run(_ executable: String, _ arguments: [String], tool: Bool = false) throws -> (status: Int32, output: Data, errors: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = tool ? arguments : ["-nostdin", "-v", "error"] + arguments
        let output = Pipe(), errors = Pipe()
        process.standardOutput = output
        process.standardError = errors
        try process.run()
        // Drain stderr concurrently so neither pipe can fill and stall FFmpeg.
        let errorData = OSAllocatedUnfairLock(initialState: Data())
        let drained = DispatchSemaphore(value: 0)
        DispatchQueue.global().async {
            let data = errors.fileHandleForReading.readDataToEndOfFile()
            errorData.withLock { $0 = data }
            drained.signal()
        }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        drained.wait()
        return (process.terminationStatus, data, String(decoding: errorData.withLock { $0 }, as: UTF8.self))
    }

    func testStreamCopyEditFallsBackToFrameSnappingWhenKeyframesUnavailable() {
        // Formats AVFoundation can scan keep snapping to verified keyframes.
        XCTAssertEqual(
            StitchingTimeline.resolveStreamCopyEdit(
                2.3,
                bounds: 0...10,
                keyframeTimes: [0, 2, 4, 6],
                scannedRanges: [0...10],
                keyframesUnavailable: false
            ),
            .keyframe(2)
        )
        // Before a scan has completed, request a scan rather than silently moving.
        XCTAssertEqual(
            StitchingTimeline.resolveStreamCopyEdit(
                2.3,
                bounds: 0...10,
                keyframeTimes: [],
                scannedRanges: [],
                keyframesUnavailable: false
            ),
            .needsScan
        )
        // Formats AVFoundation cannot inspect (such as MXF / P2 cards and MKV)
        // fall back to frame snapping so timeline handles, Q/W, split, and range edits work.
        XCTAssertEqual(
            StitchingTimeline.resolveStreamCopyEdit(
                2.3,
                bounds: 0...10,
                keyframeTimes: [],
                scannedRanges: [],
                keyframesUnavailable: true
            ),
            .frameFallback
        )
    }

    @MainActor
    func testMainWindowCoordinatorHidesInsteadOfDestroyingUntilTermination() {
        let coordinator = MainWindowCoordinator()
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 300),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        coordinator.attach(to: window)
        XCTAssertFalse(window.isReleasedWhenClosed)
        XCTAssertFalse(coordinator.windowShouldClose(window), "Closing the main window interactively must hide it rather than destroy ContentView state")

        coordinator.allowCloseForTermination = true
        XCTAssertTrue(coordinator.windowShouldClose(window), "Quitting the app must allow the main window to close")
    }

    private nonisolated static func binding(_ storage: OSAllocatedUnfairLock<[VideoItem]>) -> Binding<[VideoItem]> {
        Binding(get: { storage.withLock { $0 } }, set: { value in storage.withLock { $0 = value } })
    }
}
