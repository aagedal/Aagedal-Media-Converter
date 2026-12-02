# v.4.8.0

### Adjustments

- New Adjustments… window for each queued file (right-click a file): rotate 90° or 180° and flip, change speed from 0.25× to 4× with pitch-preserved audio, fade the picture from or to black, fade audio in and out, offset the audio, and replace the audio or add tracks from another file. Added audio follows the trim and is fitted to the video's length.
- Burn in subtitles from a text track or an SRT, ASS or VTT file, with font size, outline or box, and position. Picture subtitles (PGS, DVD) can't be burned in; convert them with subtitle OCR first.
- Adjustments need a re-encoding preset. Stream Copy, DCP, IMF, AV2, merges and generated waveform video refuse files with adjustments before encoding starts. Image Sequence takes picture adjustments only, since its WAV file is written without them. Recursive encoding applies adjustments to the first generation only. Speed changes leave out soft subtitles and chapters.

### Loudness normalization

- New Loudness Normalization setting in Settings › Presets: EBU R128, ATSC A/85, −14 LUFS, −16 LUFS or a custom target, with a per-file override.
- Each audio track is measured first, then the encode brings it to the target, with a plain gain change wherever the audio allows it. Presets that don't set a sample rate keep the source's. Presets with mono tracks (AVC-Intra, XDCAM, split-to-mono routing) are measured before the split, so the balance between channels is kept.
- The setting is skipped for outputs it can't apply to. Shortcuts and agent jobs don't use it.

### New presets

- DNxHR LB, SQ, HQ, HQX and 444, in MOV or MXF.
- XDCAM HD422: 50 Mbps MPEG-2 4:2:2 in MXF, 1080i, 1080p and 720p, with 4 or 8 mono PCM tracks.
- VP9 / WebM with a quality (CRF) setting, 8 or 10-bit, and Opus audio.
- CineForm: 10-bit 4:2:2, 12-bit RGB or RGB with alpha, quality from Low to Film Scan 3+.
- Agent access lists the new presets too.

### Trim waveform

- The waveform is much sharper. Each audio track is read at full rate, so short sounds show up as separate peaks, and a lighter core shows the average level. Waveforms load faster, draw in from left to right while they load, and other audio tracks are only read when you select them.
- A line across the waveform replaces the Waveform height menu. Drag it to enlarge the waveform (up to +24 dB); double-click resets it.
- Turn on Apply volume to export to use the same line as the file's export volume, from −30 to +24 dB. The waveform shows the new level, peaks that would clip are marked in yellow, and playback in the Trim view follows the volume. While loudness normalization applies to the file, the line is disabled, since normalization would undo it.
- New Log scale option draws the waveform in dB down to −60 dB, so quiet passages stay readable.

### Analysis

- Media Analysis › Video can detect black frames and scene cuts. Click a result to jump to it; scene cuts show a thumbnail. Results can be exported as JSON or as markers in a DaVinci Resolve EDL.

### Keyboard shortcuts

- Settings › Shortcuts is now a shortcut editor. An on-screen keyboard, labelled for your keyboard layout, colours each key by the command it runs; click or hold ⌘ ⌥ ⌃ ⇧ to see the other combinations, and click a key to list everything it does.
- Shortcuts in the main window, the trim view and the fullscreen player can all be changed, separately, so a key can do different things in each. Each command can have two shortcuts. Record one in the command list or drag a command onto a key; reserved keys are explained, and a key that is taken can be reassigned.
- Save sets of shortcuts as presets, switch between them, and share them as .amckeys files to import on another Mac.
- Menu items show the shortcuts you choose. Option shortcuts no longer fire while you type in a comment field, so ⌥ characters can be typed there, and neither do Control keys that edit text, such as ⌃D and ⌃K. Shortcuts customised in earlier versions are kept.
- On keyboard layouts that don't type Latin letters, such as Russian or Greek, and on French layouts for digits, a letter or digit shortcut also works from the key in that position on a U.S. keyboard, in the trim view too. Shortcuts recorded on such a layout keep working after a switch to another layout.

### Whisper transcription

- Whisper now hears only the speech. The built-in Silero voice detector finds where people talk, and silence and music are left out, so Whisper no longer invents text in them and its timestamps no longer drift after long pauses.
- Word timing can be refined with a wav2vec2 aligner for the language, so subtitles start and end with the speech. Aligners for Norwegian (Bokmål and Nynorsk), Swedish, English, German, Spanish, French, Italian and Portuguese are downloaded per language in Settings › Transcription, as 8-bit models (about half the size, same timing to within 20 ms) or the 16-bit originals.
- Subtitle cues are laid out by the app: the Max line length setting now works, cues keep to two lines, break at sentence and clause ends and stay on screen long enough to read.
- Speaker changes: a question and a short reply share a subtitle with "– " dialogue dashes, or subtitles can name the speakers (Speaker 1, Speaker 2). Up to eight speakers are told apart by NVIDIA's Nemotron 3 Diarization model, run by NeMo Speech (a 107 MB download on first use).
- Faster transcription now switches between 30- and 20-second chunks; the old 3-second chunks are gone, which improves recognition.
- New Names and terms field: Whisper reads them before each part of the audio, which nudges it toward your spelling of names and places.
- With Language set to Auto, word timing uses the language Whisper detected.
- Japanese, Chinese and Korean subtitles: Japanese and Chinese are no longer one long "word" per phrase. They are split into words, joined without spaces, and lines break between words, not before particles. Lines are shorter (13 characters for Japanese and 16 for Chinese and Korean at the default line length), reading times follow those languages, sentences and clauses end at 。！？、，, and Whisper's ASCII commas in Chinese and Japanese become full-width.
- The bundled FFmpeg has an updated whisper filter: correctly escaped output, an initial prompt, and word confidence and language in its word list. A failed transcription now stops with an error instead of leaving partial subtitles.

### Encode history and statistics

- Encode history can be synced between Macs (Settings › History, off by default) through the settings-sync folder. Each Mac writes only its own file, so syncing never conflicts. The history shows which Mac encoded each file, Statistics can show one Mac or all of them, and Macs you no longer use can be removed. Clear History affects only this Mac.
- Statistics open in their own resizable window with a larger chart, and export the selected period and Mac as a PDF report, a summary CSV or a CSV with one row per encode.
- The Settings window can be resized and opens taller.

### MPV preview

- Updated MPV to 0.42.0 in a new build of MPVKit with FFmpeg 9.0.2 and libplacebo 7.387.0. HTTPS streams previewed through MPV, such as clip previews from downloads, now have their certificates checked.
- The Playback audio meter (β) shows each reading when the playhead reaches the measured audio. It used to run several seconds ahead of what you heard.

### Downloads

- yt-dlp-rs is on by default for supported sites, with yt-dlp as the fallback. If you turned the setting off, it stays off.
- Updated yt-dlp-rs to 1.0.1 (tracking yt-dlp 2026.11.23). It now also handles Instagram posts with photos and video, the start time of scheduled live streams, and audio-only downloads. Stopping a live stream recorded from its start keeps the picture and sound the same length; before, the video could stop minutes before the audio. Timecoded clip downloads also align cleanly to the first frame in DaVinci Resolve.
- Live streams recorded as growing files keep their length and timecode in a DaVinci Resolve timeline when the recording stops. Before, the title and other metadata were added by rewriting the finished file, and a clip already edited into a timeline could end at the wrong time. A recording from the start of a stream that has been live for more than five days now gets the timecode of its first frame.
- A stopped growing-file recording now shows its full length in the queue, not about one second. Updated SwiftMediaMetadata to 3.1.4, which counts every fragment of a fragmented MP4 or MOV file, so these files also get the right frame count, frame rate and bitrate.
- Downloading a video that is already in the output folder shows File already exists with a Redownload button again, instead of adding the existing file as a new download.
- Cancelling a live stream recorded from its start with yt-dlp-rs gives it up to 10 seconds to finish the file, instead of 2.

### P2 cards

- P2 clips are now rewrapped into one OP1a MXF file per recording instead of Matroska, so Stream Copy keeps them as MXF by default, ready for Avid, Premiere and Resolve. The AVC-Intra class, field order, timecode and every audio channel are kept, and merging clips from a card gives one MXF too.
- Import Camera Card shows a Container menu when Stream Copy is selected, so the clips can be written as MOV, MP4 or MKV instead. It is the same setting as in Settings › Presets.
- A clip that can't be rewrapped into MXF is still copied into Matroska as before. Cards imported with an earlier version are rewrapped again the next time they are imported.
- The recording-date review uses the date in each clip's P2 metadata.

### Group editor

- The timeline editor now also opens for groups without Merge, such as a camera card imported as separate clips. Trim, split, reorder and cut ranges the same way; each clip is still saved as its own file. The timecode shows the selected clip's output timecode, and markers, which only merged files carry, can't be added.
- Clips split from one source in a group without Merge get their own output names (`_2`, `_3`, …), so they no longer save over each other.
- Timeline handle trimming, Q/W ripple trims, splits and range selections now work on Stream Copy clips whose container AVFoundation cannot scan for keyframes (such as P2 MXF and MKV), falling back to frame snapping. Opening a clip's Trim window from the group editor attaches the sheet to the group editor window instead of pulling the main window in front, and closing the main window hides it instead of clearing the queue.

### Screen recording

- Recordings keep their exact frame rate. 25 fps used to come out at about 24 fps and 29.97 at about 29.3, and Auto now records a 59.94 Hz display at 59.94 rather than 60. Growing recordings no longer lose frames, and every file of a multi-screen recording ends when you press Stop.
- The display stays awake while recording and while waiting for a scheduled recording. An idle display used to lock the screen, and the recording then captured nothing.
- Schedule several recordings in a row, and edit them before they start. Recordings can't overlap. Record mode stays open between and after scheduled recordings, and the saved files are offered together when it closes. An Escape typed in another app no longer cancels the schedule.
- The recording overlay can extend or cancel the auto-stop, like the menu-bar item. The total recording time no longer flickers between two values.
- The saved-files dialog lists only the recordings from that session, not every one since the app started.
- Fixed a square outline around the recording overlay, a virtual display showing no preview after a recording, and the overlay ignoring clicks after Cmd-Ctrl-F made an app full screen.

### Other fixes

- Multi-file batches now show progress only on the file currently encoding instead of advancing every queued row together, and high-frame-rate clips (50/60 fps) no longer jump to 100% and back down before finishing.
- Cancelling a single file from its row in a multi-file queue now cancels only that file and continues encoding the rest; the toolbar Cancel button still cancels the whole queue.
- Resetting a single finished, failed or cancelled item from its row button, right-click menu or ⌘R works again, including for items run through the shared job engine and items inside encoding groups.
- TV (HEVC 10-bit 4:2:2) and TV (AVC-Intra MXF) exports set to 50i or 59.94i have 25 or 29.97 frames per second, each holding two fields. They used to have twice as many frames, every one repeated, at 50 or 59.94 frames per second.
- Exports with Export matte sidecar turned on always write the `_matte` file. Some ordinary queue conversions went through the shared job engine, which left it out.
- Interlaced H.264 and AVC-Intra copied or encoded to MOV keep their field order. FFmpeg left out the QuickTime field-order atom for H.264, so editing apps could treat these files as progressive. MP4 is unchanged.
- Corrected about 2,750 translations in all nine languages, Norwegian included: wrong word senses (a crop as in farming, a share as in stocks), leftover English and inconsistent terms.
- Updated the bundled FFmpeg to 9.1, with the same libraries and the app's own changes (the whisper filter, JPEG 2000 size limits for DCP and IMF, and the MOV field order for H.264).
- Updated Sparkle, the app updater, to 2.10.1. Its installer now runs its progress helper from inside the app instead of copying it to a cache folder.

# v.4.7.0

### Crop

- Cropping portrait phone videos and other rotated clips works. The crop box, pixel fields and output now follow the picture as it is shown; previously FFmpeg rejected the crop, or cut the wrong area and squeezed the result. AV2 encodes of rotated clips also keep their portrait shape.
- Dragging an edge or corner past the frame, or past the opposite edge, no longer moves the rest of the box. With an aspect ratio locked, corners follow vertical drags too and stop at the frame instead of sliding.
- Holding Shift before you start dragging keeps the box's shape, and no longer switches off a locked aspect ratio.
- Choosing an aspect ratio from the menu or with ⌘1–⌘9 gives the same box. Center now centers the current box instead of replacing it with an 80% box, and both respect the locked ratio.
- The pixel fields follow the box while you drag, apply when you leave a field as well as on Return, stay inside the frame, and keep a locked aspect ratio by adjusting the other dimension. The crop panel shows the output size, including the square-pixel size for anamorphic sources.
- Edges can be grabbed along their whole length, and the pointer shows the standard macOS resize cursors.

### Trim

- Trim handles, range drags and the I and O keys snap to frames instead of a fixed 0.1-second grid, so any frame can be an in or out point. Points within half a frame of the start or end count as untrimmed.
- Setting an in-point after the out-point (I), or an out-point before the in-point (O), now clears the other point instead of leaving an empty range.
- Shift-dragging the range keeps its length exactly, and Option-dragging a handle stays centered when one side reaches the start or end of the file.
- Dragging trim handles sends fewer seeks to the player, which keeps MPV previews responsive. The drag mode (scrub, ⌘ range select, ⇧ slide) is chosen when you press the mouse button and no longer changes if you press or release a key mid-drag; ⇧-dragging outside the range now scrubs.
- I and O (and the other playback shortcuts) work while you drag the playhead, so you can set in and out points mid-scrub. Previously key presses were dropped until the mouse button was released.

### Fullscreen player

- Keyboard shortcuts only apply while the fullscreen player is the active window. Switching back to the main window no longer sends Space, J/K/L, arrows, digits or Esc to the hidden player, and the queue's own shortcuts work again while it is open.
- Typing a timecode works properly: Space, arrows and Return go to the field, and Esc cancels the edit instead of closing the player.
- The cursor hides along with the controls during playback. Controls hide after 3 seconds only while playing, come back when you pause, and stay up while an audio or subtitle menu is open or Tab moves through them.
- The right-edge cursor-hide zone no longer leaves the cursor hidden after switching items, leaving fullscreen or switching apps.
- Trim points set in fullscreen stay with the item when you move back and forth through the queue, and items inside encoding groups keep their trims and navigate within their group.
- Auto Next no longer risks skipping an item when the end of a clip is reported twice.
- Added a volume slider and mute button. M toggles mute and ⌘↑/⌘↓ change the volume by 10%; the setting is remembered. MPV volume now follows the same linear scale as AVPlayer, so 50% is half as loud rather than barely audible.
- The display no longer dims or sleeps during fullscreen playback of files played through MPV.
- Typing a timecode for a file whose metadata is still loading no longer jumps to the start, and in and out points set in fullscreen apply to loop playback straight away.

### Metadata window

- Search fields and values with the new search field (⌘F). Matches are highlighted, and a matching stream keeps its header so you can tell which track a hit belongs to. Esc clears the search.
- When comparing several files, Differences shows only the fields whose values differ.
- Redesigned for readability: General, Video and Audio now come first, sections can be collapsed (remembered between launches), rows are striped, and value columns use the window's width instead of a fixed 200-point column. Files with several streams get a summary line per stream, such as "AAC · 2 ch · NOR". The window remembers its size and position.
- Added fields that were read but never shown: dynamic range (SDR, HDR10, PQ, HLG, Dolby Vision), mastering display, content light level and Dolby Vision profile, rotation, embedded closed captions, audio track titles, default tracks, MXF channel labels, audio and subtitle durations, chapters, data tracks (timecode, metadata), attachments, MPEG-TS service names and Live Photo IDs. A Tracks row sums up the streams in each file.
- Files with Content Credentials or HDR video show a badge under the file name.
- Copy all metadata as text, or copy a single row from its context menu. Export JSON and Export PDF are back in the window's menu; they had been unreachable since metadata moved to its own window.
- Camera metadata only appears for files that carry it.
- Content Credentials (C2PA) are read in much more detail: who signed them (from the signing certificate, with issuer, algorithm, signing time and certificate expiry), the app or camera that made the claim, every action with the tool that performed it, the source type in plain words (e.g. "Digital Capture", "Created Using Generative AI"), ingredients, author and copyright, AI training and mining preferences, CAWG identity assertions, redactions, and the full edit history when a file passed through several apps. The signed thumbnail is shown too, and files that declare generative AI get a badge. Signatures are still not verified; the window links to verification services. JSON and PDF exports include the new fields.

### Watch folder

- Files removed from the queue are no longer imported again a few seconds later. The watch folder remembers what it has imported, across relaunches and turning Watch Mode off and on, for as long as a file stays in the folder and for a set time after it leaves (a week by default, adjustable in Settings). A file that is replaced or rewritten is imported again, and Forget Imported Files in Settings starts over.
- New files are picked up as soon as they finish copying instead of on a fixed 5-second poll. The folder is watched with file-system events; folders on network drives, which don't report changes made from other computers, are still checked every 5 seconds.
- Include subfolders imports files from folders inside the watch folder, such as copied camera cards. The output folder is skipped when it sits inside the watch folder.
- A Waiting button appears next to Watch Mode while files are still copying. It lists each file with its size and whether it's copying, settling (with a countdown), being checked, or can't be read yet.
- Files you add to the queue by hand from the watch folder, and outputs saved into the watch folder, are no longer picked up when they leave the queue, and automatic cleanup never moves a queued item's output to the Trash.

### Live streams

- Scheduled live streams and premieres no longer fail. The download waits for the stream to start, and the row shows that it's waiting, the announced start time, the title and the thumbnail. Stopping a row that is still waiting cancels it. The Mac stays awake while waiting; turn off Keep Mac awake while waiting for scheduled streams in Settings › Downloads to let it sleep until an hour before the announced start.
- Stopping a recording lets yt-dlp finish cleanly, so recordings from the start of the stream are merged into one playable file with metadata. Stopping again forces it. If a recording is cut off anyway, the recovered file gets a `.ts` extension when it is an MPEG transport stream.
- New setting: Record live streams as growing files. The stream is written to one QuickTime `.mov` that DaVinci Resolve and Premiere Pro can import while it is still recording. It needs yt-dlp-rs turned on. The queue row's Finder, copy-path and drag buttons point at the growing file during the recording.
- A recording that stalls or fails keeps what it has recorded instead of starting over, so footage isn't lost once a stream's rewind window has passed.
- Recording from the start of a stream uses yt-dlp-rs when yt-dlp-rs is turned on. Recorded duration and size are shown while recording.
- yt-dlp-rs is now off by default while it is in beta, so downloads use yt-dlp. Turn on Use yt-dlp-rs for supported sites in Settings › Downloads to use it. If you already changed the setting, your choice is kept.
- Updated yt-dlp-rs to 0.9.0-beta.1. Stopping a yt-dlp-rs recording no longer waits up to 20 seconds when the server has stopped sending data.
- yt-dlp-rs now also downloads from Dailymotion, in the same top quality as yt-dlp. Earlier versions often got only 480p there, so Dailymotion keeps using yt-dlp with a pinned older yt-dlp-rs.
- Download progress, speed and the file being written are read from structured output that yt-dlp and yt-dlp-rs print the same way, instead of from their on-screen progress text.
- Stopping an ordinary download with yt-dlp-rs keeps a playable file of what was downloaded, with sound. Previously a video downloaded as separate picture and sound streams kept only the picture.
- Cancelling a download removes the partial files it left in the output folder, for both yt-dlp and yt-dlp-rs. Cancelling a live recording still keeps what was recorded.
- If yt-dlp-rs rejects the app's options, for example an older pinned version, downloads use yt-dlp until the app is relaunched.
- Stopping a download before its first piece has arrived no longer adds an empty file to the queue.

### DCP

- New DCP validator (File › Validate DCP…). It checks the package's ASSETMAP, packing list and composition playlist against each other, file sizes and checksums, durations and frame rates, the MXF files, picture and sound rules, the 250 Mbps limit and JPEG 2000 headers. It also runs after every DCP export, and an export with errors is reported as failed; the package is kept so you can inspect it.
- Colour is converted to DCI X′Y′Z′ the way DCP-o-matic does it. White was about 8% too bright before; mid-tones now look slightly darker than in earlier versions.
- The bitrate setting now works; previously it had no effect. The chosen bitrate (at most 250 Mbps) caps every frame, so 25 and 30 fps and 4K exports stay within the DCI limit. 4K at 48 fps is blocked.
- Asset IDs in the MXF files match the CPL, packing list and ASSETMAP, and the CPL's duration counts the frames actually encoded.
- Audio is always a 5.1 track with channel labels and a language: mono goes to the centre channel, stereo to left and right, and 7.1 is folded down. It runs exactly as long as the picture, and files without audio get a silent track.
- The CPL includes the Bv2.1 composition metadata, and folder names follow the ISDCF naming convention more closely.
- DCP and IMF export need the bundled FFmpeg; a custom FFmpeg without its JPEG 2000 patches can't produce them.

### P2 cards

- Panasonic P2 cards can be imported with Import Camera Card, by opening the card folder, or by dropping the card (or individual clips from it) on the queue or on a group. Each clip becomes one queue item with its video and every audio channel. Before, a P2 card gave silent video clips, a separate item for each audio channel, and the low-resolution proxies.
- Recordings that the camera split across several clips, including across cards imported together, are joined into one item. If some of a recording's cards weren't imported, the parts that were are still joined, with a notice.
- Clips are stream-copied into Matroska files in Application Support (about the size of the card, at disk speed) with their timecode, recording date and field order, so interlaced AVC-Intra is still deinterlaced. Progress shows at the bottom of the window with a Cancel button. Re-importing a card reuses the files, and files not imported for 7 days are removed at launch. An import that wouldn't fit on the disk stops before copying anything.
- With Save next to original, encodes of P2 clips are saved in the card folder (next to `CONTENTS`), or in the output folder when the card is no longer connected.
- Other media in the folder holding a card is imported as usual, and clips whose metadata can't be read are added as they are, with a notice.

### IMF

- Audio tracks are labelled as mono, stereo, 5.1 or 7.1 with the item's language and title, both in the MXF and in the CPL.
- Audio is padded or cut to exactly the picture length. A longer audio tail used to make the audio run past the picture. Export now fails with an error if the audio can't be fitted.
- JPEG 2000 (App 2e) frames are encoded at the chosen bitrate and declare an IMF profile. Before, every frame was lossless, at about 960 Mbps for 1080p24.

### Waveforms and alpha

- New waveform styles: Halo, Orb, Ridgeline and LED Meter, with gradient palettes and a style preview in Settings.
- In Settings › Audio Waveform, the Engine and Style pickers sit directly under the preview, followed by Bands, Distribution and Opacity, so you can compare styles without scrolling.
- Video with an alpha channel, such as transparent ProRes 4444 waveform exports, plays over a checkerboard in the Trim view and the fullscreen player instead of black. In fullscreen the checkerboard covers only the picture, so letterbox bars stay black.
- New per-preset option, Export matte sidecar when alpha would be lost (off by default). When a source with transparency is exported to a format that can't keep it, a black-and-white `_matte` file is written next to the export, with the same trim, crop and size. Transparent waveforms get one too.
- ProRes 4444 and 4444 XQ keep transparency in the file itself, including from PNG, TIFF and other image sequences with alpha. Opaque ProRes 4444 sources are no longer treated as transparent, so they don't gain an empty alpha channel or a white matte, and the metadata window no longer lists them with an alpha channel.

### MKV

- MKV exports that keep subtitles now also keep the fonts attached to the source, so styled ASS subtitles and karaoke no longer shift when a player falls back to another font. This works with metadata stripped too (#64).
- Updated SwiftMediaMetadata to 3.1.3, which reads Matroska font attachments, tells opaque ProRes 4444 apart from ProRes 4444 with alpha, and reads the video and audio codec of more MXF files.

### Timecode

- Choosing Disable in the timecode window now sticks. Reopening the window no longer switches the item back to the default timecode mode.
- Drop-frame timecode (`;`) is only accepted for 29.97 and 59.94 fps sources, so a manual timecode no longer makes the conversion fail at other frame rates. Frame numbers that drop-frame skips are flagged and corrected instead of being written as a timecode two frames earlier.
- The ±1 and ±10 frame buttons count drop-frame timecode correctly and stop at 23:59:59 instead of wrapping to midnight.
- Fixed a crash when stepping frames on a file whose frame rate couldn't be read.

### Screen capture

- Escape, Return and the Shift, Option and Space drag modifiers work in the region selector opened from Capture Mode. Previously they went to the app underneath, and the overlay couldn't be closed before drawing a region.
- A saved recording region is kept inside the screen after switching to a smaller display, and resizing a region below the minimum size snaps back instead of producing an invalid recording size.
- The region selector closes if its display is disconnected or changes resolution.
- Escape and Return work normally in the main window after the record overlay closes, and the crosshair cursor no longer lingers.

### Progress

- The Dock icon shows the same overall progress as the main window, including Shortcuts and agent jobs, and no longer flickers between files.
- The progress bar shows an estimate for the whole queue next to the overall percentage, and labels the per-file estimate as This file.

### MXF merges

- Stream Copy merges of MXF clips into MXF keep the camera metadata. They are joined with bmxtranswrap instead of FFmpeg, which rewrote the picture descriptor and dropped the ANC track, so Resolve lost the S-Log3/S-Gamut3 colour space, the XAVC codec name and the camera fields. The merged file keeps the first clip's start timecode and maker name, and Sony clips get a merged `<name>M01.XML` beside the output with camera model, serial and lens, the total duration and a timecode entry per clip. If bmx can't join the clips, or would drop a track, the merge falls back to FFmpeg as before, and the row says that camera metadata was not kept.
- Trimmed MXF merges can keep camera metadata too, with “Keep camera metadata in trimmed MXF merges” in Encoding Groups settings (off by default). Each clip is first copied to a temporary MXF, so it needs about as much free space as the merged output. Trimmed Long GOP clips (XAVC Long GOP, XDCAM MPEG-2), video formats bmx can't copy (such as DNxHR) and merges without enough free space use FFmpeg instead, and the row says why.
- The camera card import dialog shows the real output extension for Stream Copy.
- XAVC Long, XDCAM HD/HD422, D-10, DVCPRO HD, ProRes, DNxHD/DNxHR and JPEG 2000 MXF files report the right video codec in the metadata window and to camera card grouping. XAVC Long and XDCAM HD clips used to show no codec, so card recordings split across several files couldn't be checked for compatibility, and D-10 and DVCPRO HD video was reported as PCM.

### Analysis

- New Bitrate tab in Media Analysis: the source and the encoded file on one chart, with keyframes, an adjustable averaging window, and the average, peak, lowest, keyframe interval and size of each file. Packet sizes are read from the file without decoding it.
- Video quality results show the encoded bitrate under the quality chart, and at each of the lowest-scoring points, so you can see whether a quality drop follows a bitrate drop.
- Export Report… replaces the separate PDF buttons and writes one PDF with the quality metrics, bitrate and loudness reports you choose. A file whose bitrate can't be read, such as an audio-only encode of a video, is left out instead of stopping the export, and Cancel stops a report that is still reading large files. PDFs exported automatically after a conversion include the encoded bitrate.

### Uploads

- Uploads can send sidecar files beside the main file, with one switch per format in Upload settings: Sony `M01.XML` camera metadata, subtitles (.srt) and the clip-marker EDL from merges. All are off by default.
- When subtitles are uploaded or embedded, the upload waits until they are written. Previously it could read the output while subtitle embedding was replacing it.

### Other fixes

- Updated FFmpeg with SVT-AV1 4.3.0 and libaom 3.15.3. AV1 encodes are about 5–9% faster at speeds 4–8 (the default is 6), with the same size and quality.
- The AV1 tune Default (VQ) now actually tunes for visual quality. It used to get SVT-AV1's own default, PSNR.
- Removed the AV1 tune Subjective Quality, which made every AV1 video encode fail with the current SVT-AV1. If you had it selected, it is now Default (VQ).
- Folders can be imported by dropping them on the queue or a group, or choosing them with Import. The media files inside are added, including from subfolders, and image sequences are found in any subfolder; the Import panel used to find only image sequences, and dropped folders were ignored. Hidden files and packages such as apps and libraries are skipped, and a sequence's soundtrack isn't added again as a separate file. A few files are inspected at a time, so a large folder no longer starts a metadata probe for every file at once.
- Files dropped together are added in the order they were dropped.
- Video without colour tags no longer changes colour when it's scaled between SD and HD sizes (for example a 640×360 clip exported as 1080p, or an HD clip exported as a 540p proxy). Players read untagged SD and HD video with different colour standards, so the same picture came out with shifted yellows, cyans and skin tones. Such exports are now converted where needed and tagged as BT.709.
- Dragging only unsupported files onto the empty queue shows the "can't drop" cursor instead of highlighting the queue and then doing nothing.
- The Force Merge dialog shows exact frame rates (29.97 fps instead of 30 fps), so you can tell which clips need frame-rate conversion.
- Double-clicking a preset in Select Preset (⌘P) applies it.
- Stream Copy merges with trimmed clips keep every audio track. Each trimmed clip used to keep only its first audio track, so merging clips with two or more tracks gave a file with one.
- Stream Copy merges of trimmed XDCAM and other Long GOP MPEG-2 MXF files no longer have timestamps running backwards at the start of a trimmed clip. Decoders could show frames out of order or skip frames there.
- Stream Copy merges of XAVC Long and other H.264 MXF files play every frame in order. FFmpeg wrote these files without the frame-order information that Long GOP H.264 needs, so a merge decoded with timestamps running backwards and about a third of its frames missing. Stream Copy exports of single H.264 MXF files are fixed the same way.
- Interlaced XAVC Long (50i, 59.94i) MXF files can be trimmed and merged with Stream Copy. Preparing a trimmed clip failed with "Unsupported frame rate 25/2".
- An end trim with Stream Copy ends on the matching source frame, in merges and single-file exports. With B-frames (HEVC, H.264, MPEG-2), the trimmed clip used to skip frames just before the end and then show a frame from after it. The clip now runs to the first frame where it can end cleanly, which can be a few frames after the trim point.
- Settings › Shortcuts and KeyboardShortcuts.md list the new fullscreen trim, mute and volume keys, metadata search, slow J/L playback, clearing both trim points (⌥X) and Shift-dragging in crop mode.
- Text added in this release, including the metadata window, watch folder, DCP validator, waveform and live-recording options, is translated into all supported languages, as are the timecode window and the update banner. VoiceOver labels the remaining icon-only buttons in Select Preset, the update banner and the Force Merge dialog.

# v.4.6.0

### Downloads

- Download only part of a video with the new Clip option. Type start and end times, or pick them in an inline player: the video streams in the download sheet with the fullscreen player's timeline, and Set In/Set Out (or I and O) fill in the times. Space plays, ⌥I/⌥O clear a point and the arrow keys step through the video. The app downloads 5 seconds extra on each side and sets the exact in and out points as trim points in the queue. Clips also work with scheduled downloads and retries.
- Playlist and channel links open a video picker with every video selected. Choose the ones you want; they download one after another as separate queue items. Waiting entries can be skipped, the rest of a playlist can be cancelled from the context menu or with Shift-Command-click on a cancel button, and private, deleted or members-only videos are shown but can't be selected.
- Added yt-dlp-rs 0.4.0-beta.1, a native Rust port of yt-dlp included with the app. It downloads from YouTube, Instagram, TikTok, X/Twitter, Facebook, Reddit, Vimeo, Twitch, Bluesky, SoundCloud and Bandcamp, starts faster, and fetches only the segments a YouTube clip needs. If it fails, the download falls back to yt-dlp automatically; queue rows show which downloader was used and why. Turn it off in Settings → Downloads. With an `ffprobe` next to a custom FFmpeg, clips also carry the timecode they have in the full video.
- yt-dlp and deno now update automatically by default and keep the three newest versions. Roll back to an earlier version (pinning pauses its updates) or turn automatic updates off. yt-dlp installs the faster-starting onedir build.
- Added download cookies from Helium, Helium Neo and Zen, with Zen profile selection.

### Queue and encoding

- Added encode history. Every encode is recorded with its source, preset, settings and result, grouped by session and kept for 90 days by default. Open it from the queue's lower-left corner to search, view details, re-queue single items or whole sessions, and relink moved files. Settings → Statistics charts your encodes by month.
- Last Session restores unfinished items with their settings after the app quits. Settings → History can ask before quitting while encoding.
- Set a preset for a single queue item from its row. Consecutive items with the same preset encode together, and items with their own preset are no longer muted when the queue preset changes. The row's encode button now starts the item without holding Option.
- Stream Copy now honours audio routing, so extra audio tracks can be removed or reordered while everything else is copied. Each output track has its own codec: the preset's, the original (copied), or AAC at 96–320 kbps. Downmixed tracks use AAC 192 kbps, since FFmpeg can't copy filtered audio. Select several tracks to change, move or remove them together.
- Accelerated experimental AV2 encoding with the AVM encoder branch combined with all fixes from the October 12 reference build, including Apple Silicon optimizations and correctness fixes. Existing AV2 settings and container/audio support are unchanged.
- AV2 encodes recover better: completed chunks are reused when retrying after cancellation or a failure, new workers pause under critical memory pressure, and Matroska output is written as it goes instead of held in memory.
- Agent Access: a job that is still running no longer blocks later requests on the same connection, and more presets run through the shared queue.

### Analysis

- Added silence detection, with configurable thresholds and minimum durations, timeline markers and paused preview navigation for each interval.
- Added source sample-peak intervals, estimated true-peak (4× oversampled dBTP) markers and per-channel RMS balance checks, with configurable thresholds and complete-track channel levels.
- Added stereo phase/correlation analysis, mono fold-down checks and a mid/side phase display.
- Silence, peak and phase analysis work on single tracks, custom mono pairs and 5.1 multi-mono groups, with grouped preview routing. Duplicate channels and unequal track start times are rejected.
- Export complete JSON reports for silence, peaks, channel balance, phase and loudness, and PDF reports for loudness and video quality, with timelines, component scores and comparison warnings.
- Video quality analysis supports AV2 and shows an interactive quality timeline beside the preview: jump to low-scoring sections and switch between source and encoded playback. Corrected video quality scores and their guidance.
- Previews can show source peak/RMS and momentary/short-term LUFS at the playhead without screen-recording permission. MPV previews also offer an experimental Playback meter for the decoded track.

### Playback

- Previews no longer turn on macOS's automatically generated "Transcribed" captions, and AV1 files open in the MPV preview for smoother playback.
- Updated MPVKit to 1.1.0 (mpv 0.41.0, FFmpeg 9.0.2). Long sessions keep less waveform data in memory.
- MPV video follows its view when a window is resized, including while paused; previously the frame could stay at its old size in a corner.

### Settings

- Record your own keyboard shortcuts for nine main-window actions in Settings → Shortcuts, with conflict checks and per-shortcut reset. Main-window shortcuts no longer fire in Settings, players or sheets.
- Settings panes share a consistent layout, and H.264/HEVC encoder choices are labelled Hardware and Software, with help explaining the speed/quality trade-off.

### Fixes

- File sizes use decimal units like Finder; a 25 GB file previously showed as 23.3 GB.
- One outdated saved job could make every new encode fail with another file's settings error.
- Metadata probes that time out are retried once. Fixed conformance encoding for FourCC codec names and 10-bit 4:2:2 H.264.
- Updated SwiftMediaMetadata to 3.0.3. MXF metadata reads now skip media essence using partition indexes, and XAVC clips report their displayed 1080-line picture size.

# v.4.5.6

- Added VMAF v1.0.16 models for standard, phone, and 4K viewing, including 50/60 fps variants. New installations use the standard v1 model by default; saved model selections are preserved, and v0 models remain available for comparison with earlier scores.
- VMAF v1 analysis processes both inputs at 10-bit precision for banding and chroma assessment. Uses the models already included in the bundled FFmpeg; no bundled binaries or licenses changed.

# v.4.5.5

- Added source-prefilled metadata editing, with a master metadata switch and per-preset preservation settings. Improved access to files on offline volumes so unavailable bookmarks do not freeze imports.
- Updated bundled FFmpeg to the signed and notarized corrected full 9.0.2 build, restoring Metal-backed `yadif_videotoolbox` deinterlacing with the teardown fix. Refreshed dependency notices and corresponding-source records.

- Watch-folder imports and cleanup now wait for unchanged file size and modification time. Choose a settling time of 5–60 seconds in Settings; the default is 10 seconds. Unreadable files are retried automatically, and queued sources are protected from cleanup.
- Added Settings search for section and setting names, with Command-F access, and made the Settings window resizable.
- Localized the conversion button’s accessibility labels and tooltips in all supported languages.
- Improved Agent Access connection diagnostics with shared subprocess timeout, cancellation, and output handling.
- Fixed a recursive encoding crash in optimized Release builds by preserving converter actor isolation through cancellation handling.

# v.4.5.3

- New website downloads embed the available post text or video description and the source page link in the file's metadata, including audio-only downloads. Metadata support and visibility depend on the source website, file format, and player. Existing downloads are not updated automatically.

# v.4.5.2

- Added a video picker for Instagram carousel and Twitter/X post links. Choose
  one, several, or all videos using thumbnails and original Instagram slide numbers.
- Fixed Instagram downloads failing on photo slides, ignoring the selected slide,
  or processing multiple videos as one download. Videos with shared titles now
  have distinct filenames.
- Video selections are preserved for retries and scheduled downloads. Links to
  a specific Instagram slide or Twitter/X video still download directly.
- Fixed a trim timeline crash while network files are loading.

# v.4.5.1

This release adds recursive encoding, a lossless reference preset, and Nemotron
transcription, with improvements to analysis, waveforms, and preview scrubbing.

## Encoding and transcription

- Added **Recursive Encoding** for supported presets. Enable it from a queue
  item’s context menu and choose 2–100 total generations. Each generation encodes
  the previous output. All generations are kept together in a separate folder
  for each run. Source trims and other source edits apply only to the first
  generation.
- Added a **Lossless** preset with FFV1 video and 64-bit floating-point PCM audio
  in Matroska, preserving source resolution and frame rate. It can serve as a
  reference when comparing generation loss.
- Added Nemotron transcription with the bundled NeMo Speech runtime and model
  download from transcription settings.
- Added optional faster Whisper transcription using 30-second chunks. It may
  reduce subtitle timing precision and is disabled by default.

## Analysis and interface

- Added audio loudness analysis alongside video quality analysis, and bundled
  SSIMULACRA2 so no separate installation is required.
- Quality analysis now compares trimmed outputs with the corresponding source
  range and handles perfect scores and repeated report exports more reliably.
- Audio conversion and loudness analysis now discover audio tracks in WAV, AIFF,
  and other AVFoundation-readable files when the metadata parser cannot read them.
- Added German, Spanish, French, Italian, Japanese, Korean, Brazilian Portuguese,
  and Simplified Chinese interface translations, with refreshed queue tips.
- Failed website downloads now offer guidance for updating the app-managed
  yt-dlp tools.

## Waveforms and preview

- Waveform generation streams audio directly into compact peaks, avoiding large
  temporary PCM files. Saved waveform caches are reused after reopening the app,
  including per-channel waveforms in Trim and the stitching timeline.
- Long timelines skip offscreen ruler ticks, and multitrack previews avoid
  decoding the first audio track twice. Damaged waveform caches are regenerated.
- MPV previews use keyframe seeks while dragging trim handles or scrubbing in
  Trim, full-screen playback, and the stitching editor, then seek precisely to
  the final position on release. Pending seeks keep only the latest target.
- MPV file loading and property updates run asynchronously, with loading feedback
  until the source is ready and protection against delayed failures from a
  replaced or stopped source.

## Reliability

- OCR subtitles for trimmed exports are clipped to the retained source interval
  and shifted to the output timeline, including cues crossing trim boundaries.
- Disabling cleanup or changing its folder or retention period stops an active
  pass before further files are moved to Trash.
- Cancelling a recursive conversion task stops its active generation and prevents
  later generations from starting. Recursive progress now keeps the generation
  label separate from the estimated remaining time for the whole chain.
- Automatic cleanup moves completed app outputs to Trash instead of permanently
  deleting files. Unrelated files and older outputs without an app ownership
  marker are preserved. Cleanup age starts when conversion finishes.
- Output-folder cleanup runs in the background, keeping the interface responsive
  while scanning large folders or slow volumes. Concurrent cleanup requests share
  one pass.
- Switching settings-sync destinations creates a snapshot even when settings
  have not changed. Sync Now also recreates a missing snapshot.
- Updating upload passwords and S3 secrets preserves existing Keychain entries
  if saving the replacement fails.

# v.4.5.0

Local MCP access lets agents inspect media and run conversions through the app's
queue. This release also adds a stitching timeline, camera-card import review,
and more reliable MPV audio-device switching.

## Local agent access

- Opt-in **Settings → Agent Access** with a connection test and copyable setup
  for Claude Desktop, Claude Code, Codex, and OpenCode. The bundled helper can
  launch the app; no separate FFmpeg or helper runtime is required.
- Eleven tools cover approved-folder browsing, media inspection, preset discovery,
  conversion planning and submission, plan retrieval, job listing/status/waiting,
  cancellation, and app status. All 17 built-in presets are available, including
  experimental IMF App 2e and RDD 45. Custom FFmpeg slots are excluded.
- Source-folder approvals persist across launches and cover subfolders. Output
  locations require separate write approval. Planning previews filenames and
  warnings; submission rechecks access, source identity, and output collisions.
- Accepted jobs keep their captured settings, appear in the queue with Agent
  labels and stable IDs, and continue after a client disconnects. Repeated
  submissions return the original job. Results remain available for 30 days;
  unfinished work becomes interrupted after an app restart.
- Ordinary manual and Shortcut conversions for H.264, HEVC, ProRes, Proxy,
  Audio Only, and Stream Copy share the persisted planner and serialized executor.
  Their configured trims, crop, audio routing, names, destinations, comments,
  and timecode remain attached to each accepted job.
- Added an accepted-settings inspector and Norwegian translations for Agent
  Access, connection states, and shared-job details. Agent conversions disable
  output timecode; manual and Shortcut jobs keep their configured behavior.

See the [setup and workflow guide](https://github.com/aagedal/Aagedal-Media-Converter/blob/main/Documentation/LOCAL_AGENT_ACCESS.md).

## Stitching and import

- Added a stitching timeline with filmstrips, audio waveforms, sequence playback,
  output timecode, zoom and Fit, ripple trimming, clip reordering, splitting,
  range deletion, and undo.
- Added keyframe guidance for trimming. Stream Copy cuts remain approximate;
  a keyframe-aligned selection does not guarantee an exact exported out-point.
- Stitched exports support Resolve EDL clip markers and embedded chapters in
  MOV, MP4, M4V, and MKV, with a Keep/Replace choice for existing chapters.
- Added camera-card recording-date review, explicit continuation marks for
  spanned recordings, optional splitting after gaps over two hours, and
  compatibility checks. Clips stay grouped by card folder during review.

## Preview and interface

- Improved preview audio-device switching and recovery from audio initialization
  failures with the updated MPVKit CoreAudio package.
- Restored inline output filename renaming from double-click and the queue
  context menu, including grouped items.
- Moved Agent Access and Tool Diagnostics to the bottom of the Settings sidebar.
- Expanded Norwegian interface translations and added README translations in
  Norwegian, Spanish, French, Italian, Simplified Chinese, German, Japanese,
  Brazilian Portuguese, and Korean.

## Export and dependencies

- Enabled experimental IMF App 2e and RDD 45 exports with corrected CPL links to
  MXF track IDs and essence descriptors. The initial scope is one image track
  and one PCM audio track; packaged subtitles and multiple audio tracks are
  unsupported. Validate packages in the target mastering or delivery tool.
- Updated SwiftMediaMetadata to 3.0.1, including bounded-memory Sony RTMD track
  discovery, and refreshed dependency source and license records.
- Deferred the anonymous usage indicator; its prompt and Settings control are
  removed and reporting is disabled.

# v.4.4.0

This release focuses on conversion correctness, reliable cancellation, saved-state recovery, and recording improvements.

## Conversion

- **Trim and crop validation catches invalid requests before encoding.** Anamorphic sources, odd dimensions, image sequences with companion audio, and custom filter ordering receive corrected geometry and timing.
- **Export settings stay consistent throughout each job**, including filenames, destinations, track routing, codecs, subtitles, metadata, timecode, and generated video.
- **Ambiguous numeric custom filters fail with guidance before automatic cropping or stream remapping**, preventing the app from silently overriding the wrong filter.
- **Matroska metadata shows channel counts without guessing speaker layouts**, and AVC-Intra mono splitting preserves channels by position.
- **Audio routing preserves track order and intentional duplication**, with fixes for channel operations, subtitle-container compatibility, and Stream Copy track metadata.
- **AV2 Matroska exports preserve audio timing and padding**, including delayed tracks, trims, AAC preroll, and Opus codec delay. Additional AAC channel layouts are supported.
- **AV2 assembly rejects damaged or incompatible segments.** Invalid trims and unsupported generated-video combinations report errors instead of producing incomplete output.
- **DCP frame preparation reports damaged frames and write failures** before wrapping a package.
- **IMF App 2e and RDD 45 exports are experimental.** Packages now link CPL resources to wrapped MXF track IDs and essence descriptors. Validate each package in the target mastering or delivery tool; multi-track audio and packaged subtitles remain outside this initial export scope.
- **Failed and cancelled conversions clean up their partial outputs**, while existing files and source media remain protected from replacement.

## Cancellation and recovery

- **External helpers share bounded execution and process-tree cancellation.** Conversion, downloads, uploads, transcription, analytics, and metadata probes report launch failures, timeouts, and tool errors.
- **Deno and yt-dlp update retries wait for the previous update to drain**, including extraction and checksum work.
- **Stopped live downloads recover only their reported destination**, preventing an unrelated recent recording in the same folder from being adopted or renamed.
- **Download retries wait for the cancelled attempt to finish**, including rapid retries and forced re-downloads. Cancelling a waiting playlist entry skips just that entry; Shift-Command-click a playlist row's cancel button, or choose **Cancel Remaining Playlist Downloads** from its context menu, to stop the current download and every entry after it. Entries still waiting to download are skipped when encoding starts, and private, deleted or members-only playlist entries are listed but can't be selected.
- **Retries wait for cancelled helpers to finish**, with stale callbacks prevented from changing newer jobs. Conversion cancellation also drains native waveform and package preparation.
- **Subtitle jobs stage their results before publishing**, reserve separate names, and preserve unrelated or edited subtitle files when retrying. Publication is coordinated across app processes.
- **Uploads to the same remote destination run in queue order within the app.** Overlapping uploads from another app process on the same Mac report a retryable error. Retries wait for cancelled transfers, and file access remains open until each transfer finishes.
- **Transcription captures settings once per run**, and Parakeet rejects invalid chunk durations or overlap settings that cannot advance through the source.

## Saved settings and file access

- **Damaged download history and schedules are preserved**, with recovery guidance and an explicit reset action.
- **Unreadable upload profiles and saved-access records are preserved.** Opening Upload Settings cannot replace damaged profiles with an empty default, and a malformed bookmark entry no longer prevents other saved locations from resolving.
- **Malformed settings imports and audio routes are rejected** instead of silently changing saved preferences. Legacy audio presets and upload-profile upgrades preserve newer choices.
- **Watch-folder access can be renewed from Settings.** Scan, access, and Trash failures provide recovery guidance; cleanup pauses when access is insufficient.
- **Automatic output cleanup supports folders selected through symbolic links**, retaining the selected location and its saved access.
- **SSH keys selected with Browse retain sandbox access across launches**, with guidance when access must be granted again.
- **Imports retain their filename and destination settings while metadata loads**, including camera-card groups and image sequences.

## Recording and preview

- **Growing recordings support Auto, 25, 29.97, 50, 59.94, and 60 fps**, with rational timing and drop-frame timecode at the two NTSC rates. Non-growing recording presets retain variable frame rate.
- **Stopping growing recordings drains final frames and timecode**, including immediate-stop recordings, and reports writer failures.
- **Screen, window, microphone, and audio-meter setup can time out or be cancelled**, preventing late callbacks from restarting stopped work.
- **Preview and thumbnail operations have bounded waits**, and replaced players ignore stale setup and seek callbacks.
- **Screenshots use consistent format and transparency settings**, including recovery from an invalid saved alpha preference.

## Shortcuts

- **Cold-launch requests remain available until a window accepts them**, and a submission is handled by only one receiving window.
- **File-bearing Shortcuts conversions run in submission order**, retaining each request’s preset and destination while importing and converting.

## Interface and diagnostics

- **Tool Diagnostics in Settings checks bundled helpers and selected transcription models**, with paths, architecture, executable status, and recovery guidance.
- **Norwegian translations cover more Settings, downloads, recording, and Shortcuts controls**, including all previously untranslated App Intent strings.
- **Accessibility names and keyboard access are improved** for Settings, crop and trim controls, folder actions, and screenshots.
- **The conversion toolbar stays disabled when no files are waiting.**

## Dependencies and release checks

- **Bundled FFmpeg updated to 9.0.1**, MPVKit updated for preview playback, and SwiftMediaMetadata updated to 3.0.0.
- **Release checks verify bundled dependency inventories and packaged notice contents**, and block publication while attribution or source review is incomplete, or FFmpeg’s reported license disagrees with its attribution or notice.

# v.4.3.0

A smaller, focused release built around **Shortcuts & Spotlight**. Instead of a single "convert with whatever's selected" action, there's now **one Convert action per export preset**, a **Convert with Default Preset** action that follows your configured default — so it can drive any of your *custom* presets — and the most common presets are surfaced as zero-setup **Spotlight / Siri shortcuts**. All of them now **launch the app automatically** when it isn't already running. Under the hood, the bundled **FFmpeg moves to 8.1.1**. Rounding it out: the queue's **drag-to-share handle now works on every drag** (not just the first after launch), and **importing from a camera card no longer freezes the window**.

## Shortcuts & App Intents

- **One "Convert Immediately" action per built-in preset.** Every built-in export preset — VideoLoop, VideoLoop with Sound, Animated Still, H.264, H.265, AV1, AV2, TV (HEVC and AVC-Intra), ProRes, Proxy, Stream Copy, Audio Only, Image Sequence, DCP, and both IMF flavours — is now its own Shortcuts action (e.g. *Convert to ProRes*, *Extract Audio*, *Remux (Stream Copy)*). Each adds the files, sets the output folder to the source folder, switches the app to that preset, and starts conversion. Actions use your saved settings for that preset (encoder, resolution, container, quality, audio), so a one-tap shortcut behaves exactly like picking the preset in the app.
- **New "Convert with Default Preset" action.** Converts using whatever you've set as the default preset in Settings, resolved at the moment it runs. Because the default can be *any* preset — including one of the ten user-defined **Custom** slots — this is the way to drive a custom preset from Shortcuts or Spotlight, which can't expose each custom slot as its own static action (their names are user-defined).
- **Spotlight & Siri shortcuts.** The ten most common presets — led by **Convert (Default Preset)** — are exposed as zero-setup App Shortcuts, so you can run them from Spotlight or by voice (e.g. *"Convert with Aagedal Media Converter"*) without first building a shortcut. Because a Spotlight/Siri phrase can't carry files, running one this way opens the app, switches to that preset, and presents a file picker — convert actions then start as soon as you choose your files. Apple caps this surface at ten per app; the niche presets (AV2, TV, Image Sequence, DCP, IMF) stay available as full actions inside the Shortcuts app.
- **The app now opens automatically.** Every convert action and "Add to Encode Queue" now launches the app if it isn't already running and reliably hands off its files, instead of silently doing nothing when the app was closed. A small launch-time buffer replays a request that arrives before the window's receivers are ready, so nothing is lost to the cold-launch race — and never runs twice.

## Encoding

- **Bundled FFmpeg updated to 8.1.1.** Replaces the previous build that dynamically linked Homebrew's `libvorbis.dylib` — and crashed on launch — with a self-contained, statically-linked GPL build. Non-free components are dropped: `libfdk_aac` gives way to the native `aac` / `aac_at` encoders.

## Fixes

- **Drag-to-share works on every drag, not just the first.** The drag handle on a finished queue row (the four-arrows icon) lets you drag the exported file straight into another app or Finder. It used to work only on the first drag after launch and then go dead — or start reordering the queue instead — because the drag was started from the wrong place and an unfinished drag session blocked all the ones after it. It now begins a proper file drag every time. The drag image is the row's own thumbnail (rounded, with a soft drop shadow) instead of a generic black document icon, and dropping the file back onto the queue re-adds it so you can compare the export against the original.
- **Importing from a camera card no longer freezes the window.** Scanning a camera/SD card ran on the main thread, locking up the UI until it finished. The scan now runs off the main actor, so the window stays responsive.

# v.4.2.0

The headline is experimental **AV2 encoding** via the bundled AOM AVM reference encoder — full round-trip (encode, decode, thumbnails, preview-not-available messaging), parallel chunked encoding that actually uses your cores, and Matroska muxing so the bitstream lands in a real container. Also new: **growing-file screen recording** — record straight into DaVinci Resolve (and Premiere) and edit the clip while it's still being captured — now across **several displays at once** in a tiled live overlay, plus a redesigned recording menu-bar menu, an expandable capture overlay, and a new **virtual display** you can record a window onto off-screen, without it cluttering your real monitors. Alongside: opt-in **settings & custom-preset sync** across Macs, a much faster queue sort, and a handful of crash and correctness fixes.

## Screen recording — growing files

- **Three growing presets, now the default for screen recording:** *Growing HEVC 10-bit 4:2:2 (Resolve/Premiere)* (the default), *Growing H.264 (Compatibility)*, and *Growing ProRes 4444 (Visually Lossless)*. Each writes a fragmented `.mov` in-process via AVAssetWriter (hardware HEVC 10-bit 4:2:2, H.264 for maximum compatibility, or visually-lossless ProRes 4444), so the file is editable the moment recording starts and survives an interruption. Non-growing HEVC 10-bit 4:2:2 and ProRes 4444 presets remain for when you'd rather import after recording; the Settings preset picker now spells out the trade-off (constant frame rate / edit-while-recording vs variable frame rate / smaller files). Note ProRes can't compress duplicate frames, so growing ProRes on a mostly-static screen makes large files.
- **Recognised as a true growing file by DaVinci Resolve** — the recording is tagged with the Blackmagic `com.blackmagicdesign.metadata:recording` extended attribute while capturing (reverse-engineered; see `docs/growing-file-research`), so Resolve shows the red REC overlay and fast-refreshes the clip (~5 s) instead of its generic ~1-min media rescan. The attribute is removed automatically on stop — and on a write error, or swept on next launch if a crash or quit interrupted a recording — so a finished or abandoned clip never carries a stale REC overlay.
- **Constant frame rate + timecode.** ScreenCaptureKit delivers frames only on change; a CFR pump re-emits the latest frame on a fixed clock so the file has a clean constant frame rate (important for NLEs), and a per-frame timecode track is written starting at wall-clock time-of-day.
- **Removed the broken growing-`.ts` path.** The experimental FFmpeg-pipe `.ts` presets (which deadlocked — HEVC produced a 0 KB file, H.264 froze after one frame) are gone, along with their dead pipe writer. Stored defaults pointing at them fall back to a working preset automatically.

## Screen recording — overlay controls

- **One menu-bar menu instead of two icons.** While recording, the menu bar previously showed two separate icons — a red stop button and a rectangle to re-open the hidden preview. They're now a single red icon whose dropdown holds everything: **Stop Recording**, **Show / Hide Preview**, an **Extend Auto-Stop** submenu (**+1 / +5 / +10 / +30 min**, plus **Cancel Auto-Stop**), and a live status section showing how long you've recorded and — when an auto-stop is set — how long is left and the exact stop time. Extending when no auto-stop is active simply starts one from now.
- **Expandable capture overlay.** The floating preview panel toggles between a compact size and an expanded view via the button in its top-right corner. Expanded fills ~90% of its display, sized to the captured area's aspect ratio so the preview fills edge-to-edge with no letterboxing — useful for keeping an eye on the capture from across the room, on an external display, or while navigating a virtual screen. The audio meters keep their width (only their height grows with the video preview), the panel stays clamped on-screen, and your choice is remembered across launches. The live preview's capture resolution scales up with the panel so it stays sharp.

## Screen recording — multiple displays

- **Record several screens at once, each to its own file.** The display picker in the floating overlay is now multi-select (with a **Record All Displays** shortcut), and every selected screen records in parallel to its own `.mov` named `ScreenCapture_<timestamp>_<DisplayName>.mov` so files never collide. Each file is fully self-contained — it gets the system-audio and (when enabled) microphone tracks plus the growing-file treatment (Blackmagic REC attribute, constant frame rate, per-frame timecode) — so every screen is independently importable as its own multicam angle, all sharing one start timestamp.
- **A single tiled overlay, not one panel per screen.** The preview shows a live tile per selected display, laid out side-by-side for two and wrapping into a grid for three or more, with the audio meters flanking the whole grid. The panel sizes itself to the tiles and still toggles between compact and expanded.
- **Per-screen controls on hover.** Hovering a tile reveals three buttons: **expand** that screen to a ~90% focus view (and collapse back to the grid), **start / stop recording** for that screen alone, and **remove** it from the recording. Recording is fully independent — you can start one screen, add another mid-session, stop or remove a screen while the rest keep rolling; a red **REC** badge marks the tiles that are live. Stopping the last active screen ends the session and offers all the saved files at once (reveal-all in Finder, or add them all to the encoding queue).
- **Region capture stays single-display.** Drawing a capture region still targets one screen; switching to Region mode collapses a multi-screen selection down to the primary display.

## Screen recording — virtual display

- **Record a window off-screen on a virtual display.** A new ＋ menu beside the display picker — in both the floating control panel and the capture window — spins up a headless **virtual display** (a real macOS display backed by no hardware) at **720p, 1080p, 1440p, or 4K**. Drag any window or live feed onto it and record it like any monitor, without it taking up space on your physical screens. The new display appears in the display picker automatically and is selected for capture straight away; a **Remove** entry in the same menu tears it down, and any virtual displays are cleaned up on quit so none linger.
- **Created as an extended desktop, not a mirror.** macOS drops a freshly created virtual display into a mirror set, pinned on top of your main screen. Each one is immediately detached into the extended desktop — session-scoped, so it never touches your saved display arrangement — so what you record is its own independent space rather than a copy of your main monitor.
- **Pixel-perfect capture.** The display is a plain SDR panel at exactly the chosen resolution, so the recording is those precise pixels with no scaling.
- **Built from scratch, GPL-clean.** Virtual displays use Apple's private `CGVirtualDisplay` API — the same mechanism apps like BetterDisplay rely on, since there's no public API for this. The interface is hand-declared in this project (no third-party code), so it stays fully open-source and GPL-3.0, adds no dependencies, and is isolated behind a runtime availability check that degrades to "unavailable" if the private API ever changes — leaving normal display capture unaffected. As a private API it isn't App-Store-compatible, which doesn't affect this direct-download build.

## AV2 encoding (experimental)

> ⚠️ **Experimental.** AV2 isn't in FFmpeg yet, so encoding goes through the AOM AVM reference encoder, which is inherently very slow (tens of seconds per frame at HD even at the fastest preset). Output is a young, evolving bitstream — treat it as a preview, not a delivery format.

- **New `.av2` export preset.** Encoded by the bundled `avmenc` over a two-process pipe: FFmpeg decodes / trims / scales to Y4M, piped into `avmenc`. Supports Constant-Quality (`--qp`) and VBR (`--target-bitrate`) modes, 8/10-bit, speed, and tiling, with an **EXPERIMENTAL** badge and a video-only warning in the AV2 settings card.
- **Parallel chunked encoding.** The clip is split into one frame-range chunk per core and a separate `avmenc` runs per chunk, then the segment `.ivf` files are joined in Swift. This scales far better than AVM's tile threading and compresses better (no tile boundaries). Auto-on, with a single-process escape hatch; Constant-Quality only (VBR can't span chunk boundaries). A configurable chunk count lives in AV2 settings.
- **Auto-tiling for single-process encodes.** AVM only parallelizes across tiles, so an untiled encode runs effectively single-threaded. When tiling is left on **Auto (0)**, tile columns/rows are now derived from the frame size (keeping each tile ≥ ~256px) — measured ~30% faster on an 18-core machine. Explicit tile values are still respected. Default speed is now the fastest `avmenc` setting (cpu-used 9).
- **Matroska muxing.** FFmpeg can't write AV2, so a new in-app muxer writes a `.mkv` with a `V_AV2` video track plus audio (AAC in ADTS, or Opus in Ogg with proper `OpusHead` / CodecDelay / SeekPreRoll). The AV2 CodecPrivate is harvested from a one-frame `avmenc --webm` probe; video frames are copied verbatim from the IVF. New AV2 settings choose the container (IVF / Matroska) and audio codec + bitrate.
- **Full decode round-trip.** `.ivf` and AV2-in-Matroska (`.mkv` / `.webm`) sources now decode through `avmdec` → FFmpeg, so AV2 is a real input, not encode-only. Decoding goes via self-describing **Y4M**, so 4:2:0 / 4:2:2 / 4:4:4 and 8/10-bit are all preserved instead of being silently downsampled to 4:2:0. Verified: AV2 `.mkv` → HEVC and ProRes 422 with audio intact.
- **Queue rows and thumbnails for AV2.** `.ivf` files are classified as video (dimensions and duration read from the IVF header in pure Swift, since FFmpeg/SwiftExif can't probe AV2), so they show a real duration and a decoded thumbnail and route correctly when transcoded to another video preset. The interactive trim player shows a clear "Preview not available for this format" message — there's no AV2 decoder in AVFoundation / VLCKit / MPV yet.
- **Accurate encode progress.** Progress is now driven by `avmenc`'s per-frame `POC:` output rather than FFmpeg (which only decodes the source and finishes in seconds), so the bar tracks the real encode instead of pinning at 100% while `avmenc` is still working.
- **`avmenc` / `avmdec` are codesigned** with the Developer ID Application identity, hardened runtime, and a secure timestamp — matching the other bundled CLI tools so notarization passes.

## Settings & custom-preset sync

- **Sync an allowlisted slice of settings across Macs** — your 10 custom presets, codec settings, file-naming, waveform, and general preferences — as a single versioned JSON snapshot. Off by default.
- Because this is a non-App-Store build with no iCloud entitlement, **"iCloud sync" writes the snapshot into the iCloud Drive folder on disk** (CloudDocs), which the OS syncs automatically. The same format also powers a **custom folder** target and manual **Export / Import** from the File menu.
- Machine-specific data (folder paths, bookmarks, binary install state, upload credentials) is deliberately excluded from the allowlist. A rolling local backup is taken before every apply, with newest-wins-and-notify, loop guards, and graceful handling when iCloud Drive is off. New **Sync** settings tab; an "updated from <Mac>" toast confirms an incoming change.

## Performance

- **Much faster queue sort with many items.** Sorting resolved each item's sort key lazily inside the comparator, so every one of the O(n log n) comparisons did an O(n) scan *and* a synchronous disk stat for the creation date — one keypress fired thousands of blocking `stat` calls on the main thread (part of the "lagging with many queued items" symptom). Keys are now resolved once up front (each file stat'd at most once, and only when the sort mode needs dates), then sorted on cached keys. The group-editor sort got the same decorate-sort-undecorate treatment.
- **Row-thumbnail generation is decoupled from encode start.** Starting an encode used to block on metadata probing *and* row-thumbnail generation together; for non-native card formats (MKV/MXF/MTS) the thumbnail is an FFmpeg seek+decode that can take several seconds, stalling conversion even though the encode never uses the thumbnail. Encode start now waits only for the metadata it needs; the thumbnail is generated independently on the import task.

## Uploads

- **Force-retry failed group uploads with Option-click.** Plain-clicking a group header's upload icon still toggles upload on/off; **Option-clicking** now restarts every item in the group whose upload failed or was cancelled, mirroring the existing per-item modifier-click.

## Stability

- **No more crash on Macs with zero active displays.** Four screen-capture sites used `NSScreen.main ?? NSScreen.screens[0]`, which traps when no display is active (`NSScreen.main` can be nil *and* `screens` can be empty). They now use `.screens.first` with a guard.
- **Custom-command parsing no longer drops an empty quoted argument.** An explicitly empty quoted arg (e.g. `-vf ""`) used to vanish, shifting every following token onto the wrong flag. It's now emitted correctly as `""`.

## Housekeeping

- **SwiftExif now resolves from Codeberg** (`taagedal/SwiftExif`, 1.9.1). The GitHub mirror is frozen at 1.6.0, so "Update to Latest Package Versions" kept re-resolving the stale URL and finding nothing newer. Both consumers compile unchanged.
- **Release zips strip AppleDouble metadata** (`--norsrc --noextattr --noacl --noqtn`). Without this, `ditto` encodes xattrs / ACLs / creation dates as `._<name>` companions inside the zip, which macOS Sequoia no longer merges back on extract — they surface as visible files inside the `.app`, break the codesignature seal, and trip Gatekeeper's "app is damaged". The 4.1.2 release zip was re-packaged retroactively with the same fix.
- Removed the stale `GEMINI.md` project-context file (recoverable from git history).

# v.4.1.3

A focused follow-up to 4.1.2. The recording-region picker now feels native — aspect-ratio lock plus macOS-style Shift / Option / Space modifiers during a drag — camera-card imports gained an opt-in "start encoding after import" toggle and finally do the right thing on multi-format cards, deleting an encoding group mid-upload no longer crashes, and new installs are opted in to automatic updates with a friendly first-launch opt-out notice.

## Recording region

- **Aspect-ratio lock for the capture region.** A new menu in the floating control panel offers **16:9**, **9:16**, **1:1**, **3:2**, **2:3**, **4:3**, and **3:4** (persisted per app launch). When a ratio is locked, the rectangle snaps to it while you draw and resize, so you don't have to eyeball the proportions.
- **macOS-native modifier keys during a region drag.** Hold **Space** to move the rectangle rigidly while drawing, then release to resume drawing from the new anchor. Hold **Shift** to lock the non-dominant axis (aspect-ratio takes precedence when both apply). Hold **Option** to scale symmetrically from the start point when drawing, or from the rect center when resizing. Modifier transitions replay the last drag value, so the region updates the moment you press or release a key — no extra mouse motion required.
- **Shift mid-drag now preserves the size you already drew** instead of collapsing the locked axis to a 1pt line. Holding Shift *before* the drag starts still produces the perfectly horizontal or vertical guide as before.
- **The capture overlay now holds keyboard focus** while the app is hidden, so Shift / Option / Space actually reach the drag pipeline. The previous build's `nonactivatingPanel` + `NSApp.hide` combo sent keystrokes to whichever app was previously frontmost, which is why modifiers silently did nothing during a drag. Space is now swallowed by the overlay too, instead of leaking through to whatever's playing underneath.

## Camera-card imports

- **"Start encoding after import" toggle in the camera-card sheet** (persisted across launches). Honoured by the regular, auto-split, and force-merge import paths — so multi-clip imports start encoding the moment they hit the queue when the option is on.
- **Multi-format card imports now honour the concat + upload intent.** When clips on the same card can't merge into one file (e.g. the operator switched to 4K or slow-mo mid-shoot), plain **Import** is no longer the primary action — **Auto-split** takes over with a tooltip pointing at the concat toggle, so Return picks the safe path that actually preserves your intent. Per-group filenames now include codec in the suffix, with `_g2`/`_g3`/… tie-breakers if any names still collide. Previously, H.264 1080p25 + H.265 1080p25 on the same card produced two outputs with the same base name.

## Stability

- **Deleting an encoding group while it's uploading no longer crashes.** Removing a group with an active rclone upload used to crash with "Index out of range" — the deletion handler tore down the group's array slot while the upload kept running and its progress callback fired into a binding whose backing array had just shrunk. The handler now cancels every in-flight upload in the group via `UploadManager.cancelUpload(itemID:)` first, and the upload-progress callback bounds-checks against a snapshot of the binding so any late-arriving rclone tick for a removed item is dropped silently.
- **New per-group Cancel upload button** on the group header's upload row gives you a non-destructive way to stop an upload — you no longer have to delete the whole group to abort. Visible only while the group is actively uploading or pending upload; hidden once the upload settles.

## Auto-update

- **New installs are opted in to automatic updates** by default. Sparkle's update dialog doesn't surface the auto-install preference, so users would otherwise have to dig into Settings to enable it. A one-time first-launch notice ("Automatic updates are on … turn off in Settings → Updates") with an **Open Settings…** shortcut lets you flip it back if you'd rather review each update by hand.
- **The first-launch notice is suppressed on Homebrew installs** (brew owns the bundle there), and is hardened against drift: the "have I shown this yet" flag survives across app updates via `UserDefaults.standard`, and the notice only fires when Sparkle is actually configured to install updates automatically — so a user who explicitly turned the preference off doesn't see a notice claiming otherwise.

## Localization

- **Norwegian translations caught up** across recent additions: Settings sidebar tabs (the labels were plain `String`s, so `Label.init` bypassed catalog lookup), FileZilla import, IMF / DCP wrap errors, MCA default labels, custom-filename template, capture overlay, the Sparkle / Homebrew update flow, and various settings and help text.
- **Typo and half-translation fixes** — "Vesjon" → "Versjon", "S3-kompatibel Storage" → "S3-kompatibel lagring", and positional placeholder fixes for the plural `%lld clip%@` forms.

## Housekeeping

- Drops the `com.apple.security.network.client` entitlement from both Debug and Release builds. It's a sandbox-only restriction; under the hardened runtime without the sandbox, it does nothing. The `com.apple.security.cs.disable-library-validation` entitlement stays — still required to load the bundled FFmpeg / MPV / VLCKit dylibs. No behavioural change for users.

# v.4.1.2

The headline is auto-update support for direct-download installs and a move of the project repository from GitHub to Codeberg. Also rolls up the small fixes that landed since 4.1.0 was tagged.

## Auto-update

- **Direct-download installs now auto-update.** A new updater (built on the Sparkle framework) checks for new releases on a configurable schedule, downloads them in the background, and — if you've opted in — installs the update on next launch. Daily / weekly / monthly cadence and an **Install updates automatically** toggle live under **Settings → Updates**, alongside a **Check for Updates…** item that's also reachable from the app menu. Update binaries are EdDSA-signed against a key embedded in this release; tampered or downgrade attempts are rejected before install.
- **Homebrew installs are detected and routed through `brew upgrade` instead.** The auto-updater never replaces a bundle that brew manages — that would create a checksum mismatch on the next `brew upgrade --cask`. When the in-app check finds an update on a brew install, the notification offers a one-click **Copy brew Command** button (`brew upgrade --cask aagedal-media-converter`) in place of the Download button, and Settings → Updates shows the same command with a copy-to-clipboard helper.

## Moved to Codeberg

- **Source code is now at [codeberg.org/taagedal/Aagedal-Media-Converter](https://codeberg.org/taagedal/Aagedal-Media-Converter).** All in-app links — the About window and the Settings → Updates source-code link — point at Codeberg now. The GitHub mirror is no longer the source of truth.
- **Homebrew tap moved to [codeberg.org/taagedal/homebrew-tap](https://codeberg.org/taagedal/homebrew-tap).** If you installed via brew, switch taps once: `brew untap aagedal/tap && brew tap taagedal/tap https://codeberg.org/taagedal/homebrew-tap`. After that, `brew upgrade --cask aagedal-media-converter` works as before.
- **The in-app update check now polls Codeberg's releases API**, so existing 4.1.1 installs surface this release in the update banner and can manually download it. After installing 4.1.2, Sparkle takes over for direct-download users; brew users continue to get notified by the in-app check and routed to brew.

## Bug fixes (rolled up from 4.1.1 and 4.1.2)

- **Capture region overlay can now be set to pass mouse clicks through** to the windows underneath, so the recording region selector doesn't block interaction with whatever's behind it while you frame a shot.
- **Upload settings now persist the full password.** A truncation bug was storing a shortened version, which broke authentication after relaunch. Existing entries continue to work — just re-enter the password if upload fails.
- **Tab key in the Upload and General settings panes** is no longer captured by the queue's table view. Settings now tracks its own NSWindow via `viewDidMoveToWindow`, so Tab cycles between fields the way it should.
- **Merged-group upload counter** showed "1/N" instead of "1/1" when uploading a merged group — fixed.
- **README screenshots scale correctly on Codeberg.** The inline `width`/`height` attributes that GitHub respects were being mis-applied by Codeberg's renderer, leaving the images either huge or tiny. Letting them flow at their natural size fixes the layout.

# v.4.1.0

A broadcast and cinema-leaning release: full IMF package export, per-item DCP/IMF metadata, MCA labels carried through audio routing, and a second OCR engine for bitmap subtitles.

## IMF & DCP

> ⚠️ **Experimental.** The IMF and DCP paths have not yet been validated against a professional mastering or QC workflow. Output may not pass strict compliance checks (Photon, Clairmeta, etc.) and the package layout, metadata fields, and MCA label derivation are likely to change. Treat as a preview — don't rely on it for delivery yet, and please report any issues you run into.

- **IMF export** — two new presets, **IMF (App #2e — JPEG 2000)** and **IMF (App #5 — ProRes)**, producing a complete IMF package folder (CPL, PKL, ASSETMAP.xml) with editable metadata. Audio is rewrapped as 24‑bit 48 kHz PCM with MCA labels (preserved from the source MXF when available, otherwise standard SMPTE layouts for mono / stereo / 5.1). Resolution and frame‑rate selections are persisted per preset.
- **Per‑item DCP/IMF metadata editor** — a film‑stack icon appears next to the comment button on each queue row when a DCP or IMF preset is active. Opens a sheet to edit **ContentTitle**, **ContentKind** (feature, trailer, etc.), **Annotation**, and **AudioLanguage** per item. The title auto‑populates from the filename. The sheet width was bumped to 640pt so the title/annotation fields and the Content Kind / Rating / Audio Language row fit comfortably in non‑English locales too.
- **Wrap failures now surface in the queue.** Missing `asdcp-wrap`, non‑zero exits, JP2/manifest assembly errors, and audio extraction failures populate the row's error capsule and tooltip instead of silently completing with an audio‑less or partial package.
- **Live progress through the wrap and packaging stages.** Audio extraction, `asdcp-wrap`, and manifest writes now report progress to the queue card instead of pegging at the FFmpeg hand-off, and a deadlock around `asdcp-wrap`'s stdout pipe is fixed so long IMF audio essences no longer hang the wrap step.
- **Quality Analytics runs on the inner MXF** for DCP and IMF exports, so VMAF / PSNR / SSIMULACRA2 compare the actual mastered essence instead of stopping at the package boundary.

## Audio Routing — MCA Labels

- **Imported from MXF and IMF inputs** — SMPTE ST 377‑4 MCA descriptors are now parsed from MXF files (and IMF packages dropped onto the queue), and the routing inspector surfaces them inline, e.g. `Track 1 • DX • 5.1 • L R C LFE Ls Rs`.
- **Injected into TV (AVC‑Intra MXF) output** — when routing audio through the mono‑split AVC‑Intra workflow, the encoder now emits a matching `bmx --track-mca-labels` file. Source labels are preferred; standard SMPTE labels are derived for mono / stereo / 5.1 layouts when the source has none.
- **Per‑track manual override** — each output track in the routing inspector now has a tag‑icon menu for picking the **Soundfield** (Mono, Stereo, Dual Mono, 5.1, 7.1, Lt‑Rt) and the **Audio Element** (Main, Music & Effects, Dialog, …). Overrides take precedence over auto‑derived labels. (Applies to AVC‑Intra TV output today; IMF and DCP continue to derive from the source.)

## Subtitles

- **Apple Vision OCR engine** for PGS/VOBSUB bitmap subtitles, alongside the existing Tesseract engine. Vision is noticeably more accurate than Tesseract — especially on stylised or anti‑aliased subtitle bitmaps where Tesseract tends to mis‑read glyphs like `I` vs. `|` or `rn` vs. `m` — and needs no extra binaries or language packs. New picker in **Settings → Subtitles → OCR Engine**; Vision is the default for new installs, while existing users keep their current Tesseract setup.
- **Real progress during PGS extraction.** Subtitle dumps now stream FFmpeg's demux progress into the queue card (mapped onto the 0–15% extract slice), and the status label shows what the engine is actually doing — "Extracting subtitle stream", "Recognizing text", "Transcribing (Whisper)" — instead of a bare percentage that left feature-length rips looking frozen.

## Metadata

- **SwiftExif updated to 1.6.0** (from 1.3.1) — enables the MXF MCA descriptor parsing used by the routing inspector, and includes upstream parsing fixes.
- **Faster imports** — concurrent SwiftExif reads of the same file are now coalesced into a single parse, so the parallel async‑let import flow no longer probes every file twice.

## UI & polish

- Queue cards now adapt correctly to **Light mode** — backgrounds, the idle encode (play) button, and the group‑child cool tint were all stuck on the dark palette. Reset/Delete row buttons were reordered (reset before delete) to match the toolbar, and reset is now hidden entirely when not applicable instead of greying out.
- **Idle queue cards now carry a thin, theme-aware outline** so cards read as distinct cards in both light and dark mode without being shouty.
- **Click a queue row's error capsule to copy the full message** to the clipboard, with a brief "Copied to clipboard" confirmation. Long `bmxtranswrap` / `asdcp-wrap` stderr lines (and any other truncated failure text) are now reachable instead of being hidden by row truncation.
- **Wider Settings sidebar** so longer non-English row labels stop wrapping, and **new encoding groups now adopt a configurable default format** instead of always falling back to the global preset.
- The metadata row's hover and click hit‑area now ends at the rightmost visible label instead of stretching across the empty trailing space, so that area is free for normal row selection.
- Queue rows now apply **resolution / codec / FPS as soon as the metadata probe returns**, instead of waiting on the thumbnail+duration step. Imported queues feel like they fill in faster.
- Queue card thumbnails **re‑rasterize when the window moves between displays** with different backing scales, so dragging the window to or from an external non‑Retina display no longer leaves blurry artwork.
- App Intent display names (**Add to Encode Queue**, **Convert Immediately**) are now tracked in the string catalog so they can be localized.

## Bug fixes

- **Running two subtitle engines on the same source overwrote the first engine's SRT.** Tesseract → Whisper (and any other combination) shared the hard-coded `<base>.srt` destination, so the second run silently replaced the first. The first run for a given basename now writes the canonical `<base>.srt`; subsequent runs from a different engine write `<base>.<method>.srt` so both outputs sit side-by-side. Wired through Tesseract, Whisper, and Parakeet.
- **MKV PGS / VOBSUB subtitles were silently rejected by OCR.** SwiftExif's Matroska reader returns the container‑native codec IDs (`S_HDMV/PGS`, `S_VOBSUB`), but the four bitmap‑codec gates in the OCR launch path only knew FFprobe's vocabulary, so the OCR button stayed hidden on MKVs and any OCR run aborted with "No bitmap subtitle stream found". All gates now recognize both naming styles.
- **Tesseract OCR mapped the wrong stream on MKV inputs.** The extract step used absolute stream indexing (`0:N`); SwiftExif reports `index` relative to subtitle streams, so on a typical \[video, audio, subtitle\] MKV the muxer tried to ingest the video stream and rejected the run with "sup muxer does not support any stream of type video". Now uses the type‑relative `0:s:N` selector.
- **Tesseract pipeline hardened.** A misconfigured `tessdata` path now surfaces as a real error instead of silently producing an empty SRT, cancellations land mid‑extract instead of queueing behind the actor (and translate to *cancelled* rather than the misleading "FFmpeg exited 15"), and 60 s extraction / 10 s per‑frame timeouts prevent a wedged subprocess from pinning the queue forever. Orphan `/tmp/TesseractOCR-*` directories are also swept at launch.

# v.4.0.1

A follow-up release focused on the download/upload pipeline: a bundled rclone, whole-playlist downloads, audio-only downloads, and a round of security hardening across both yt-dlp and rclone.

## Downloads

- **Whole-playlist download toggle** — paste a playlist, channel, or album URL and every entry is queued up front so you can see the full size of the job. Downloads run sequentially through the existing pipeline; per-item retry/cancel still works. The toggle only appears for URLs that look like a playlist (YouTube `list=` / `/playlist` / `/channel` / `/@handle`, Vimeo `/album` / `/channels` / `/showcase`, SoundCloud `/sets`).
- **Audio-only toggle** in the URL dialogue — pulls the best audio-only stream and extracts it without re-encoding when possible. Persisted on the queue item and on scheduled downloads.
- **File controls on the queue row** for downloaded sources — reveal-in-Finder, copy-path, and drag-out, tinted to match the DOWNLOADING status capsule.
- Update banner now offers **Release Notes** and **Download** buttons that go straight to the GitHub release page and the `.zip` asset, instead of the generic releases landing page. Notifications now fire when the GitHub release is published rather than waiting on the Homebrew cask schedule.

## Uploads (rclone)

- **Bundled minimal rclone binary** so uploads work out of the box, with an **App / Homebrew / Custom** picker in Upload Settings mirroring the yt-dlp pattern. Custom binaries are validated against an `rclone v…` version string with a per-file fingerprint cache.

## Security & hardening

- **Block downloads to private networks by default** — rejects URLs whose host is a private/loopback/link-local IP (10/8, 172.16/12, 192.168/16, 127/8, 169.254/16, IPv6 `::1` / `fc00::/7` / `fe80::/10`) or `localhost` / `*.local`. New **Allow private network downloads** toggle in Settings → Download lifts the restriction for LAN media servers (Jellyfin, Plex).
- **rclone credential leak hardening** — passwords and S3 secrets are passed via `RCLONE_CONFIG_<NAME>_*` environment variables and stdin, never on argv where `ps` could see them. Error messages bubbled to the UI have embedded credentials stripped and length-bounded; subprocess output is logged at `.private` privacy.
- **rclone install verification** — downloaded rclone binaries must match the SHA-256 entry in the release's `SHA256SUMS` and carry a valid Apple code signature before the quarantine xattr is cleared. GitHub fetches send a User-Agent and refuse cross-host redirects. Subprocesses run with timeouts and a watchdog instead of blocking forever.
- **yt-dlp output path confined to the chosen folder** — the post-download path emitted by yt-dlp is validated against the output directory before any filesystem touch, defending against `%(title)s` template escapes. A security-scoped bookmark is held for the lifetime of the subprocess so non-default folders survive across relaunch.
- yt-dlp updates **refuse to install when the SHA2-256SUMS manifest is missing** instead of silently skipping verification.

## Bug fixes

- Fixed the toolbar preset label and queue row filenames going stale when switching the nested format under **Animated Still** (AVIF↔GIF↔APNG) or **Audio Only** (WAV↔AAC↔MP4↔FLAC).
- Fixed the yt-dlp output filename label staying frozen on the "Fetching info…" placeholder until the download completed, instead of updating when the real title arrived.
- Widened the URL download overlay (620pt) and history list (220pt) so the four toggles no longer feel cramped, and arrow-key navigation now keeps the selected history entry inside the visible scroll area.
- Disabled the **Schedule** checkbox when **Whole playlist** is on (the persistence model doesn't support that combination); turning the playlist toggle on clears any pending schedule.
- The **Whole playlist** toggle (and any value carried over from a prior session) is now gated by the playlist-URL heuristic so a single-video URL can no longer accidentally kick off a playlist run.

# v.4.0.0

This is the biggest release yet, rolling up everything from the 3.9 beta plus a lot of polish since. Highlights up top; bug fixes at the bottom.

## Encoding Groups & Camera Card Import

### Encoding Groups
A new item type in the encoding queue. An Encoding Group can have its own encoding settings, separate from the rest of the queue. This was primarily built to work together with the new Card Import dialogue, but you can also create a group on its own with **⌘N** and drag items from the queue into it.

Groups can be placed anywhere in the queue, and you can now edit a group in a dedicated editor window.

### Camera Card Import
A new memory-card import dialogue (**⌘⇧I**) lets you select a camera folder and automatically extract videos from subfolders into an Encoding Group. You can name the card, and output files will be numbered sequentially after the card name.

Combined with Encoding Groups, you can now import and queue media from multiple cameras in one batch while still using the Stream Copy preset per-group.

## Redesigned Queue (much faster scrolling)

The queue rows have been rebuilt from SwiftUI to AppKit. Scrolling stays smooth even with hundreds of items, thumbnails decode off the main thread, and progress updates no longer thrash the UI.

While we were in there we also redesigned the cell layout for 4.0:

- New liquid-glass circular thumbnail badges with a blurred toolbar overlay.
- Filmstrip thumbnails and waveforms generate on demand as you scroll into view.
- Expanded row metadata, larger badges, and a persistent timecode badge.
- Status text moved below the progress bar so nothing shifts around during encoding.
- Hover actions and **Shift+⌘** modifier shortcuts directly on queue rows.
- Right-click context menu for quick actions (Show in Finder, Preview, Trim, Metadata, Audio Routing, Attach Subtitle, Rename, Reset, Remove).
- Drag encoded files out to any app, and drag them back into the queue to re-encode.

## Region-based Screen Recording

Record a specific area of your screen instead of the full display. An interactive full-screen overlay lets you draw and resize a selection rectangle, then captures only that region at native resolution with a floating control panel.

You can also **schedule a recording** from the same overlay, and hover the audio meters in the preview for level tooltips.

## Subtitles & Transcription

### Parakeet transcription engine
Added Parakeet (NeMo ASR via MLX) as a second speech-to-text engine alongside Whisper, optimized for Apple Silicon — potentially much faster transcription. Requires Python and `parakeet-mlx` to be installed manually.

### Tesseract OCR
New OCR engine for turning PGS/VOBSUB subtitle image files (common in DVD/Blu-ray) into SRT by reading text from image frames. Generally faster and better timed than re-transcribing, with the caveat that characters can occasionally be misread (e.g. `I` vs. `|`).

### Subtitle embedding
Automatically embed generated SRT subtitles into the output video after transcription or OCR.

### Attach subtitle files
Attach external SRT/ASS/SSA files to queue items and optionally mux them into an already-encoded output.

## Video Quality Analytics

Run analytics to compare the quality of an encode against its source, view the results in a new UI overlay, and manually or automatically export the report to JSON or PDF.

Supported metrics:

- **VMAF**
- **PSNR**
- **XPSNR**
- **SSIMULACRA2** (requires `cargo install`; flagged with a performance warning in settings)

## Metadata & C2PA

Metadata reading has been migrated from ExifTool to a bundled SwiftExif, which is much faster and means one less external dependency.

- Expanded metadata window with a source ↔ output comparison view.
- Export full metadata reports as JSON or PDF.
- C2PA content credentials support, with correct handling when credentials aren't present.
- Chapter data now read directly via SwiftExif.
- Faster imports overall, thanks to deduped probes and a cap on concurrent probing.

## Unified Audio Only preset

The three separate audio presets (WAV, AAC, MP4) have been consolidated into a single **Audio Only** preset with configurable format, codec, bit depth, and bitrate.

## Encoding options

- **More CRF options** for finer quality control.
- **AV1 tune modes** with new tuning options, including SVT-AV1-PSY "Subjective Quality" tuning.
- Updated FFMPEG binary with **SVT-AV1 4.1.0** for faster, higher-quality AV1 and AVIF encoding.
- **Subtitle preservation toggle** — choose whether to keep existing subtitles in the output.
- Improved help descriptions throughout the preset settings.

## Crop & Preview

- Redesigned crop handles: L-shaped corner brackets and rectangular edge handles for a more professional look.
- Crop corner cursors now have a white outline so they're visible on dark backgrounds.
- Throttled trim drag seeks and added cursor affordances for the different trim modes.
- HDR thumbnails are now correctly tone-mapped for SDR display.
- Filmstrip thumbnails use AVFoundation (with an FFMPEG fallback) for faster generation and instant tooltips.
- Fullscreen player adopts the cleaner design from Aagedal Media Player.

## Settings & UI

- **New Settings layout** — redesigned from a tab bar to a collapsible sidebar with an icon-only mode. The per-tab pages have also been reorganized for a more consistent layout.
- **Searchable keyboard shortcuts** — filter shortcuts by key combo, description, or group name.
- **Auto-delete old encodes** — optional setting to automatically clean up encoded files older than a configurable number of days from the default output folder.
- **Confirmation dialogs** for destructive actions (removing items, resetting, etc.).
- **Norwegian Bokmål translations**.
- Expanded About page with links and licenses for bundled dependencies.

## Downloads (yt-dlp)

- Surfaces the first real yt-dlp error when a download fails, with a stall watchdog to catch frozen downloads.
- SHA256 verification for downloaded yt-dlp and deno binaries.
- Hardened argument handling and tighter output-path parsing.
- Cancel button and polished status UI for yt-dlp and deno downloads.
- Download overlay now only appears when yt-dlp is actually configured, with cleaner URL validation and Tab focus handling.

## Watch Folder

- Watch Folder auto-activates on launch if it was enabled when you quit.
- Unified Upload and folder layouts.

## Bug fixes

- Fixed merge/concat stripping audio across all presets.
- Fixed Stream Copy dropping audio in certain cases.
- Fixed concat merge using the sequential file name instead of the encoding group name.
- Fixed encoding group item actions, metadata view, and single-file card import.
- Fixed missing metadata for encoding group items and stale merge temp files.
- Fixed the encoding queue not updating when files were added via drag-and-drop.
- Fixed batch conversion ordering when encoding groups are interleaved with regular items.
- Fixed subtitle cancellation showing a spurious error.
- Fixed missing and incorrect entries in the Keyboard settings view, and made the shortcut search match group titles.
- Fixed analytics cancellation and routed the button to the results view.
- Fixed black frames when combining trim with the Stream Copy preset (particularly nasty when also merging).
- Fixed the ETA calculation to use FFMPEG's `speed=` field instead of a broken formula.
- Surfaced FFMPEG error reasons in the UI when conversion fails, with better error pattern matching.
- Fixed long filenames breaking queue row layout and yt-dlp status strings.
- Fixed layout shifts in the toggle buttons and status area during encoding.
- Fixed the fullscreen player's Space key being swallowed by the queue's keyboard monitor.
- Fixed several crash risks: replaced `fatalError` and force-casts with safe error handling, and closed security-scoped resource leaks in the conversion pipeline and preview generator.
- Fixed C2PA false positives and hid C2PA UI when credentials aren't available.
- Mitigated the MPV Metal validation crash when toggling crop mode during a seek.
- Guarded the update-notification against cancellation errors.
