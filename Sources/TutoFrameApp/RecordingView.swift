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
                    VStack(spacing: 18) { captureCard; audioCard }
                        .frame(minWidth: 0, maxWidth: .infinity)
                    VStack(spacing: 18) { cameraCard; outputCard; storageCard }
                        .frame(minWidth: 0, maxWidth: .infinity)
                }.padding(20)
            }.background(Color(nsColor: .windowBackgroundColor))
            Divider()
            footer
        }.background(Color(nsColor: .windowBackgroundColor))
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
        HStack(spacing: 12) {
            Image(systemName: "record.circle").font(.system(size: 34, weight: .medium)).foregroundStyle(.teal)
            VStack(alignment: .leading, spacing: 2) {
                Text(L("TutoFrame")).font(.system(size: 25, weight: .bold))
                Text(L("Your screen. Your story.")).font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Label(L("Local & Offline"), systemImage: "lock.shield").font(.caption.weight(.medium)).foregroundStyle(.secondary)
            if model.liveCameraVisible { statusPill(L("Camera Live"), color: .green) }
        }.padding(.horizontal, 24).padding(.vertical, 18)
    }
    private var captureCard: some View {
        RecordingCard(L("Capture"), icon: "display") {
            Picker(L("Capture mode"), selection: $model.captureMode) {
                ForEach(CaptureMode.allCases, id: \.self) { Text(L($0.rawValue)).tag($0) }
            }.pickerStyle(.segmented).labelsHidden().accessibilityLabel(L("Capture mode"))
                .onChange(of: model.captureMode) { _, _ in model.changeMode() }
            HStack {
                Text(L(model.captureMode == .window ? "Choose a window" : "Choose a display")).font(.subheadline.weight(.medium))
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
                    if let region = model.region { Text("\(Int(region.width)) × \(Int(region.height)) pt").font(.caption).monospacedDigit().foregroundStyle(.secondary) }
                }
                Text(L("Drag an area, press Return to confirm. Esc cancels.")).font(.caption).foregroundStyle(.secondary)
            } else {
                Text(L(model.captureMode == .window ? "Capture only the window you select." : "Capture the entire selected display.")).font(.caption).foregroundStyle(.secondary)
            }
            Divider()
            switchRow(L("Show cursor"), icon: "cursorarrow", value: $model.settings.showCursor).controlSize(.small).help(L(RecordingHelp.cursor))
            HStack {
                Label(L(model.screenAllowed ? "Screen access allowed" : "Screen access needed"), systemImage: model.screenAllowed ? "checkmark.shield" : "exclamationmark.shield")
                    .font(.caption).foregroundStyle(model.screenAllowed ? Color.secondary : Color.orange)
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
                    Text("\(L("Access")): \(L(model.microphonePermissionText))").font(.caption).foregroundStyle(model.microphoneStatus == .authorized ? Color.secondary : Color.orange)
                    Spacer()
                    if model.microphoneStatus != .authorized { Button(L("Allow Microphone…")) { Task { await model.requestMicrophone() } }.controlSize(.small) }
                }
                if model.microphoneStatus != .authorized { Button(L("Open Microphone Settings")) { model.openMicrophonePrivacy() }.font(.caption) }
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
                    Text(L("Size")).font(.subheadline)
                    Slider(value: $model.webcamSettings.widthFraction, in: 0.15...0.4, step: 0.05)
                    Text("\(Int((model.webcamSettings.widthFraction * 100).rounded()))%").font(.caption).monospacedDigit().frame(width: 34, alignment: .trailing)
                }
                switchRow(L("Mirror camera"), icon: "arrow.left.and.right.righttriangle.left.righttriangle.right", value: $model.webcamSettings.mirrored).controlSize(.small)
                Text(L("A floating live camera appears when recording starts. Original camera and screen tracks stay separate.")).font(.caption).foregroundStyle(.secondary)
                if model.cameraStatus != .authorized { Button(L("Camera Privacy Settings")) { model.openCameraPrivacy() }.font(.caption) }
            } else { Text(L("Add a live face bubble to your tutorial.")).font(.caption).foregroundStyle(.secondary) }
        }.disabled(model.busy)
    }
    private var outputCard: some View {
        RecordingCard(L("Recording"), icon: "slider.horizontal.3") {
            Picker(L("Codec"), selection: $model.settings.codec) { ForEach(model.codecs, id: \.self) { Text(L($0.rawValue)).tag($0) } }.help(L(RecordingHelp.codec)).accessibilityHint(L(RecordingHelp.codec))
            HStack(spacing: 18) {
                Picker(L("FPS"), selection: $model.settings.framesPerSecond) { ForEach([24, 30, 60], id: \.self) { Text("\($0)").tag($0) } }.help(L(RecordingHelp.frameRate)).accessibilityHint(L(RecordingHelp.frameRate))
                Picker(L("Countdown"), selection: $model.settings.countdown) { ForEach([0, 3, 5, 10], id: \.self) { Text(L($0 == 0 ? "Off" : "\($0)s")).tag($0) } }.help(L(RecordingHelp.countdown)).accessibilityHint(L(RecordingHelp.countdown))
            }
            Text(L("MP4 · Up to 1080p · Automatic quality")).font(.caption).foregroundStyle(.secondary).help(L(RecordingHelp.output))
            DisclosureGroup(L("Recording settings explained")) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L(RecordingHelp.codec))
                    Text(L(RecordingHelp.frameRate))
                    Text(L(RecordingHelp.countdown))
                    Text(L(RecordingHelp.output))
                }.font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }.font(.caption)
        }.disabled(model.busy)
    }
    private var storageCard: some View {
        RecordingCard(L("Save to"), icon: "folder") {
            HStack {
                Text(model.destination.path).font(.subheadline).lineLimit(1).truncationMode(.middle).help(model.destination.path)
                Spacer()
                Button(L("Choose…")) { model.chooseDestination() }
            }
        }.disabled(model.busy)
    }
    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !model.busy, let reason = model.startDisabledReason {
                Label(L(reason), systemImage: "exclamationmark.circle.fill").font(.subheadline).foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let message = model.message { Text(L(message)).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true).textSelection(.enabled) }
            HStack(spacing: 12) {
                Circle().fill(model.isRecording ? Color.red : (model.setupIssue == nil && !["Finalization failed", "Recording failed"].contains(model.status) ? Color.teal : Color.orange)).frame(width: 8, height: 8)
                VStack(alignment: .leading, spacing: 3) {
                    Text(L(model.footerStatus == "Recording" ? "Recording active" : model.footerStatus)).font(.headline).lineLimit(2)
                    if model.busy || model.lastOutput != nil { Text("\(Int(model.seconds) / 60):\(String(format: "%02d", Int(model.seconds) % 60)) · \(ByteCountFormatter.string(fromByteCount: Int64(model.bytes), countStyle: .file))").font(.caption).monospacedDigit().foregroundStyle(.secondary) }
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
    private func statusPill(_ text: String, color: Color) -> some View {
        HStack(spacing: 5) { Circle().fill(color).frame(width: 6, height: 6); Text(text).font(.caption.weight(.semibold)) }
            .padding(.horizontal, 10).padding(.vertical, 6).background(color.opacity(0.1), in: Capsule())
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
            Label(title, systemImage: icon).font(.headline).foregroundStyle(.primary)
            content
        }.frame(maxWidth: .infinity, alignment: .leading).padding(17)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 13))
            .overlay(RoundedRectangle(cornerRadius: 13).stroke(Color.primary.opacity(0.07), lineWidth: 1))
    }
}
