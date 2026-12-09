import SwiftUI
import AppKit
import TutoFrameCore

struct RecordingView: View {
    @ObservedObject var model: AppModel
    @ObservedObject var language: AppLocalization
    @ObservedObject var updates: UpdateController
    init(model: AppModel) { self.model = model; self.language = model.localization; self.updates = model.updates }
    private func L(_ text: String) -> String { language.text(text) }
    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                HStack(alignment: .top, spacing: 18) {
                    VStack(spacing: 18) { captureCard; outputCard }
                        .frame(minWidth: 0, maxWidth: .infinity)
                    VStack(spacing: 18) { audioCard; cameraCard }
                        .frame(minWidth: 0, maxWidth: .infinity)
                }.padding(24)
            }.background(Color(nsColor: .windowBackgroundColor))
            Divider()
            footer
        }.background(Color(nsColor: .windowBackgroundColor))
        .font(.system(size: 13))
        .alert(L("Recording setup incomplete"), isPresented: $model.showSetupAlert) {
            if model.setupAlertIssue == .microphonePermission {
                Button(L("Allow Microphone…")) { Task { await model.requestMicrophone() } }
                Button(L("Open Microphone Settings")) { model.openMicrophonePrivacy() }
            }
            if model.setupAlertIssue == .cameraPermission { Button(L("Allow Camera…")) { Task { await model.requestCamera() } } }
            if model.setupAlertIssue == .screenPermission { Button(L("Allow Screen Recording…")) { model.requestScreen() } }
            Button(L("OK"), role: .cancel) {}
        } message: { Text(L(model.setupAlertMessage)) }
    }
    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Text(L(model.isPaused ? "Recording paused" : model.isRecording ? "Recording active" : "New recording")).font(.system(size: 24, weight: .semibold))
                Text(L(model.busy ? "Recording controls are also available in the menu bar." : "Choose what to capture, then make it yours.")).font(.system(size: 13)).foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 5) {
                Label(L("Saved on your Mac"), systemImage: "lock.shield").font(.system(size: 13, weight: .medium))
                Text(L("No account. No automatic upload.")).font(.system(size: 11)).foregroundStyle(.secondary)
            }
        }.padding(.horizontal, 26).padding(.vertical, 20)
    }
    private var captureCard: some View {
        RecordingCard(L("Capture source"), icon: "display") {
            Picker(L("Capture mode"), selection: $model.captureMode) {
                ForEach(CaptureMode.allCases, id: \.self) { Text(L($0.rawValue)).tag($0) }
            }.pickerStyle(.segmented).labelsHidden().accessibilityLabel(L("Capture mode"))
                .onChange(of: model.captureMode) { _, _ in model.changeMode() }
            HStack {
                Text(L(model.captureMode == .window ? "Choose a window" : "Choose a display")).font(.system(size: 13, weight: .medium))
                Spacer()
                Button { Task { await model.refreshSources() } } label: { Image(systemName: "arrow.clockwise") }
                    .help(L("Refresh displays and windows")).accessibilityLabel(L("Refresh Sources"))
            }
            Picker(L("Source"), selection: $model.selectedSource) {
                Text(L(model.captureMode == .window ? "Select a window…" : "Select a display…")).tag(Optional<CaptureSource>.none)
                ForEach(model.availableSources) { source in Text(source.title).lineLimit(1).tag(Optional(source.id)) }
            }.labelsHidden().frame(maxWidth: .infinity, alignment: .leading).controlSize(.large)
                .onChange(of: model.selectedSource) { _, _ in model.region = nil }
            if model.loading { ProgressView(L("Loading sources…")).controlSize(.small) }
            if model.captureMode == .selection {
                HStack {
                    Button(L(model.region == nil ? "Select Region…" : "Change Region…")) { Task { await model.chooseRegion() } }.disabled(model.selectedSource == nil)
                    Spacer()
                    if let region = model.region { Text("\(Int(region.width)) × \(Int(region.height)) pt").font(.system(size: 11)).monospacedDigit().foregroundStyle(.secondary) }
                }
                Text(L("Drag an area, press Return to confirm. Esc cancels.")).font(.system(size: 11)).foregroundStyle(.secondary)
            } else {
                Text(L(model.captureMode == .window ? "Capture only the window you select." : "Capture the entire selected display.")).font(.system(size: 11)).foregroundStyle(.secondary)
            }
            if model.selectedSource != nil {
                Label(L("Capture begins only after Start Recording."), systemImage: "checkmark.circle")
                    .font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Divider()
            switchRow(L("Show cursor"), icon: "cursorarrow", value: $model.settings.showCursor).controlSize(.small).help(L(RecordingHelp.cursor))
            HStack {
                Label(L(model.screenAllowed ? "Screen access allowed" : "Screen access needed"), systemImage: model.screenAllowed ? "checkmark.shield" : "exclamationmark.shield")
                    .font(.system(size: 11)).foregroundStyle(model.screenAllowed ? Color.secondary : Color.orange)
                Spacer()
                if !model.screenAllowed { Button(L("Allow…")) { model.requestScreen() }.controlSize(.small) }
                Button(L("Privacy…")) { model.openPrivacy() }.controlSize(.small)
            }
        }.disabled(model.busy || model.loading || model.selectingRegion)
    }
    private var audioCard: some View {
        RecordingCard(L("Audio"), icon: "waveform") {
            switchRow(L("System audio"), icon: "speaker.wave.2", value: $model.settings.systemAudio).help(L(RecordingHelp.systemAudio))
            Divider()
            switchRow(L("Microphone"), icon: "mic", value: $model.settings.microphone).help(L(RecordingHelp.microphone))
                .onChange(of: model.settings.microphone) { _, enabled in if enabled { Task { await model.requestMicrophone() } } }
            if model.settings.microphone {
                Picker(L("Input"), selection: $model.selectedMicrophone) {
                    Text(L("System default")).tag("")
                    ForEach(model.microphones) { Text($0.title).tag($0.id) }
                }
                HStack {
                    Text("\(L("Access")): \(L(model.microphonePermissionText))").font(.system(size: 11)).foregroundStyle(model.microphoneStatus == .authorized ? Color.secondary : Color.orange)
                    Spacer()
                    if model.microphoneStatus != .authorized { Button(L("Allow Microphone…")) { Task { await model.requestMicrophone() } }.controlSize(.small) }
                }
                if model.microphoneStatus != .authorized { Button(L("Open Microphone Settings")) { model.openMicrophonePrivacy() }.font(.system(size: 11)) }
            }
        }.disabled(model.busy)
    }
    private var cameraCard: some View {
        RecordingCard(L("Webcam"), icon: "person.crop.circle") {
            switchRow(L("Record with webcam"), icon: "video", value: $model.webcamEnabled)
                .onChange(of: model.webcamEnabled) { _, enabled in if enabled { Task { await model.requestCamera() } } }
            if model.webcamEnabled {
                HStack {
                    Picker(L("Camera"), selection: $model.webcamSettings.deviceID) {
                        Text(L("Select a camera…")).tag("")
                        ForEach(model.cameras) { Text($0.title).tag($0.id) }
                    }
                    Button { Task { await model.requestCamera() } } label: { Image(systemName: "arrow.clockwise") }
                        .help(L("Refresh cameras")).accessibilityLabel(L("Refresh Cameras"))
                }
                Picker(L("Shape"), selection: $model.webcamSettings.shape) {
                    ForEach(WebcamShape.allCases, id: \.self) { Text(L($0.rawValue)).tag(Optional($0)) }
                }.pickerStyle(.segmented).labelsHidden().accessibilityLabel(L("Camera shape"))
                Picker(L("Position"), selection: $model.webcamSettings.corner) {
                    ForEach(OverlayCorner.allCases, id: \.self) { Text(L($0.rawValue)).tag($0) }
                }.help(L(RecordingHelp.position))
                HStack {
                    Text(L("Size")).font(.system(size: 13))
                    Slider(value: $model.webcamSettings.widthFraction, in: 0.15...0.4, step: 0.05)
                    Text("\(Int((model.webcamSettings.widthFraction * 100).rounded()))%").font(.system(size: 11)).monospacedDigit().frame(width: 34, alignment: .trailing)
                }
                switchRow(L("Mirror camera"), icon: "arrow.left.and.right.righttriangle.left.righttriangle.right", value: $model.webcamSettings.mirrored).controlSize(.small)
                Text(L("A floating live camera appears when recording starts. Original camera and screen tracks stay separate.")).font(.system(size: 11)).foregroundStyle(.secondary)
                if model.cameraStatus != .authorized { Button(L("Camera Privacy Settings")) { model.openCameraPrivacy() }.font(.system(size: 11)) }
            } else { Text(L("Add your face when it helps explain the tutorial. Camera stays off until recording starts.")).font(.system(size: 11)).foregroundStyle(.secondary) }
        }.disabled(model.busy)
    }
    private var outputCard: some View {
        RecordingCard(L("Video quality"), icon: "slider.horizontal.3") {
            Picker(L("Resolution"), selection: $model.settings.quality) {
                Text(L("Native / Retina")).tag(RecordingQuality.native)
                Text("4K").tag(RecordingQuality.fourK)
                Text("1080p").tag(RecordingQuality.fullHD)
            }.help(L("Native / Retina preserves source detail up to 8K. 4K and 1080p fit within the selected limit without enlarging the source."))
            Text(L(model.settings.quality == .native ? "Keep small text sharp at the source resolution. Native / Retina may need more storage and processing." : "A lower resolution can reduce file size. Check that your tutorial text remains readable.")).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Picker(L("Codec"), selection: $model.settings.codec) { ForEach(model.codecs, id: \.self) { Text(L($0.rawValue)).tag($0) } }.help(L(RecordingHelp.codec)).accessibilityHint(L(RecordingHelp.codec))
            HStack(spacing: 18) {
                Picker(L("FPS"), selection: $model.settings.framesPerSecond) { ForEach([24, 30, 60], id: \.self) { Text("\($0)").tag($0) } }.help(L(RecordingHelp.frameRate)).accessibilityHint(L(RecordingHelp.frameRate))
                Picker(L("Countdown"), selection: $model.settings.countdown) { ForEach([0, 3, 5, 10], id: \.self) { Text(L($0 == 0 ? "Off" : "\($0)s")).tag($0) } }.help(L(RecordingHelp.countdown)).accessibilityHint(L(RecordingHelp.countdown))
            }
            Text(L("MP4 · Original aspect ratio · Automatic bitrate")).font(.system(size: 11)).foregroundStyle(.secondary).help(L(RecordingHelp.output))
            DisclosureGroup(L("Recording settings explained")) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L(RecordingHelp.codec))
                    Text(L(RecordingHelp.frameRate))
                    Text(L(RecordingHelp.countdown))
                    Text(L(RecordingHelp.output))
                }.font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }.font(.system(size: 11))
        }.disabled(model.busy)
    }
    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Label(L("Save to"), systemImage: "folder").font(.system(size: 11, weight: .medium))
                Text(model.destination.path).font(.system(size: 11)).foregroundStyle(.secondary)
                    .lineLimit(1).truncationMode(.middle).help(model.destination.path)
                Spacer(minLength: 8)
                Button(L("Choose…")) { model.chooseDestination() }.controlSize(.small).disabled(model.busy)
            }
            Divider()
            if !model.busy, let reason = model.startDisabledReason {
                Label(L(reason), systemImage: "exclamationmark.circle.fill").font(.system(size: 13)).foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let message = model.message { Text(L(message)).font(.system(size: 11)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true).textSelection(.enabled) }
            HStack(spacing: 12) {
                Circle().fill(model.isPaused ? Color.orange : model.isRecording ? Color.red : (model.setupIssue == nil && !["Finalization failed", "Recording failed"].contains(model.status) ? Color.teal : Color.orange)).frame(width: 8, height: 8)
                VStack(alignment: .leading, spacing: 3) {
                    Text(L(model.isPaused ? "Recording paused" : model.footerStatus == "Recording" ? "Recording active" : model.footerStatus)).font(.system(size: 13, weight: .semibold)).lineLimit(2)
                    if model.busy || model.lastOutput != nil { Text("\(Int(model.seconds) / 60):\(String(format: "%02d", Int(model.seconds) % 60)) · \(ByteCountFormatter.string(fromByteCount: Int64(model.bytes), countStyle: .file))").font(.system(size: 11)).monospacedDigit().foregroundStyle(.secondary) }
                }
                Spacer()
                if model.lastSourcesFolder != nil { Button(L("Sources")) { model.revealSources() }.help(L("Open independent screen and camera tracks")) }
                if model.lastOutput != nil {
                    Button { model.revealOutput() } label: { Image(systemName: "folder") }.help(L("Reveal saved recording"))
                    Button(L("Play")) { model.playOutput() }
                }
                if model.busy {
                    if model.exportingCamera {
                        ProgressView(value: Double(model.overlayProgress)).frame(width: 80)
                        Button(L("Cancel Export")) { Task { await model.cancelOverlay() } }.controlSize(.large)
                    } else {
                        if model.isRecording || model.isPaused {
                            Button { Task { if model.isPaused { await model.resume() } else { await model.pause() } } } label: {
                                Label(L(model.isPaused ? "Resume Recording" : "Pause Recording"), systemImage: model.isPaused ? "play.fill" : "pause.fill")
                            }.controlSize(.large).disabled(model.pauseTransition)
                                .keyboardShortcut("p", modifiers: [.command, .shift])
                                .help(L(model.isPaused ? "Continue the same recording without the paused interval." : "Temporarily pause capture. Resume continues the same recording."))
                        }
                        Button { Task { await model.stop() } } label: { Label(L(model.countdownRemaining == nil ? "Stop Recording" : "Cancel Countdown"), systemImage: "stop.fill") }
                            .buttonStyle(.borderedProminent).tint(.red).controlSize(.large).disabled(model.status == "Finalizing…")
                            .keyboardShortcut("r", modifiers: [.command, .shift])
                    }
                } else {
                    Button { model.start() } label: { Label(L("Start Recording"), systemImage: "record.circle") }
                        .buttonStyle(.borderedProminent).tint(.teal).controlSize(.large)
                        .disabled(model.loading || model.selectingRegion || updates.updating)
                        .keyboardShortcut("r", modifiers: [.command, .shift])
                        .help(L(model.startDisabledReason ?? "Start recording the selected sources"))
                }
            }
        }.padding(.horizontal, 22).padding(.vertical, 16).background(Color(nsColor: .controlBackgroundColor))
    }
    private func switchRow(_ title: String, icon: String, value: Binding<Bool>) -> some View {
        HStack {
            Label(title, systemImage: icon)
            Spacer()
            Toggle(title, isOn: value).labelsHidden().toggleStyle(.switch)
        }
    }
}

private struct RecordingCard<Content: View>: View {
    let title: String
    let icon: String
    @ViewBuilder var content: Content
    init(_ title: String, icon: String, @ViewBuilder content: () -> Content) { self.title = title; self.icon = icon; self.content = content() }
    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            Label(title, systemImage: icon).font(.system(size: 13, weight: .semibold)).foregroundStyle(.primary)
            content
        }.frame(maxWidth: .infinity, alignment: .leading).padding(18)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.07), lineWidth: 1))
    }
}
