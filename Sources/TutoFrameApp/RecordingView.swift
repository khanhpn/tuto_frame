import SwiftUI
import AppKit
import TutoFrameCore

struct RecordingView: View {
    @ObservedObject var model: AppModel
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
        .alert("Recording setup incomplete", isPresented: $model.showSetupAlert) {
            if model.setupAlertIssue == .microphonePermission {
                Button("Allow Microphone…") { Task { await model.requestMicrophone() } }
                Button("Open Microphone Settings") { model.openMicrophonePrivacy() }
            }
            if model.setupAlertIssue == .cameraPermission { Button("Allow Camera…") { Task { await model.requestCamera() } } }
            if model.setupAlertIssue == .screenPermission { Button("Allow Screen Recording…") { model.requestScreen() } }
            Button("OK", role: .cancel) {}
        } message: { Text(model.setupAlertMessage) }
    }
    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "record.circle").font(.system(size: 34, weight: .medium)).foregroundStyle(.teal)
            VStack(alignment: .leading, spacing: 2) {
                Text("TutoFrame").font(.system(size: 25, weight: .bold))
                Text("Your screen. Your story.").font(.subheadline).foregroundStyle(.secondary)
            }
            Spacer()
            Label("Local & Offline", systemImage: "lock.shield").font(.caption.weight(.medium)).foregroundStyle(.secondary)
            if model.liveCameraVisible { statusPill("Camera Live", color: .green) }
        }.padding(.horizontal, 24).padding(.vertical, 18)
    }
    private var captureCard: some View {
        RecordingCard("Capture", icon: "display") {
            Picker("Capture mode", selection: $model.captureMode) {
                ForEach(CaptureMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }.pickerStyle(.segmented).labelsHidden().accessibilityLabel("Capture mode")
                .onChange(of: model.captureMode) { _, _ in model.changeMode() }
            HStack {
                Text(model.captureMode == .window ? "Choose a window" : "Choose a display").font(.subheadline.weight(.medium))
                Spacer()
                Button { Task { await model.refreshSources() } } label: { Image(systemName: "arrow.clockwise") }
                    .help("Refresh displays and windows").accessibilityLabel("Refresh Sources")
            }
            Picker("Source", selection: $model.selectedSource) {
                Text(model.captureMode == .window ? "Select a window…" : "Select a display…").tag(Optional<CaptureSource>.none)
                ForEach(model.availableSources) { source in Text(source.title).lineLimit(1).tag(Optional(source.id)) }
            }.labelsHidden().frame(maxWidth: .infinity, alignment: .leading).controlSize(.large)
                .onChange(of: model.selectedSource) { _, _ in model.region = nil }
            if model.loading { ProgressView("Loading sources…").controlSize(.small) }
            if model.captureMode == .selection {
                HStack {
                    Button(model.region == nil ? "Select Region…" : "Change Region…") { Task { await model.chooseRegion() } }.disabled(model.selectedSource == nil)
                    Spacer()
                    if let region = model.region { Text("\(Int(region.width)) × \(Int(region.height)) pt").font(.caption).monospacedDigit().foregroundStyle(.secondary) }
                }
                Text("Drag an area, press Return to confirm. Esc cancels.").font(.caption).foregroundStyle(.secondary)
            } else {
                Text(model.captureMode == .window ? "Capture only the window you select." : "Capture the entire selected display.").font(.caption).foregroundStyle(.secondary)
            }
            Divider()
            switchRow("Show cursor", icon: "cursorarrow", value: $model.settings.showCursor).controlSize(.small)
            HStack {
                Label(model.screenAllowed ? "Screen access allowed" : "Screen access needed", systemImage: model.screenAllowed ? "checkmark.shield" : "exclamationmark.shield")
                    .font(.caption).foregroundStyle(model.screenAllowed ? Color.secondary : Color.orange)
                Spacer()
                if !model.screenAllowed { Button("Allow…") { model.requestScreen() }.controlSize(.small) }
                Button("Privacy…") { model.openPrivacy() }.controlSize(.small)
            }
        }.disabled(model.busy || model.loading || model.selectingRegion)
    }
    private var audioCard: some View {
        RecordingCard("Audio", icon: "waveform") {
            switchRow("System audio", icon: "speaker.wave.2", value: $model.settings.systemAudio)
            Divider()
            switchRow("Microphone", icon: "mic", value: $model.settings.microphone)
                .onChange(of: model.settings.microphone) { _, enabled in if enabled { Task { await model.requestMicrophone() } } }
            if model.settings.microphone {
                Picker("Input", selection: $model.selectedMicrophone) {
                    Text("System default").tag("")
                    ForEach(model.microphones) { Text($0.title).tag($0.id) }
                }
                HStack {
                    Text("Access: \(model.microphonePermissionText)").font(.caption).foregroundStyle(model.microphoneStatus == .authorized ? Color.secondary : Color.orange)
                    Spacer()
                    if model.microphoneStatus != .authorized { Button("Allow Microphone…") { Task { await model.requestMicrophone() } }.controlSize(.small) }
                }
                if model.microphoneStatus != .authorized { Button("Open Microphone Settings") { model.openMicrophonePrivacy() }.font(.caption) }
            }
        }.disabled(model.busy)
    }
    private var cameraCard: some View {
        RecordingCard("Webcam", icon: "person.crop.circle") {
            switchRow("Record with webcam", icon: "video", value: $model.webcamEnabled)
                .onChange(of: model.webcamEnabled) { _, enabled in if enabled { Task { await model.requestCamera() } } }
            if model.webcamEnabled {
                HStack {
                    Picker("Camera", selection: $model.webcamSettings.deviceID) {
                        Text("Select a camera…").tag("")
                        ForEach(model.cameras) { Text($0.title).tag($0.id) }
                    }
                    Button { Task { await model.requestCamera() } } label: { Image(systemName: "arrow.clockwise") }
                        .help("Refresh cameras").accessibilityLabel("Refresh Cameras")
                }
                Picker("Shape", selection: $model.webcamSettings.shape) {
                    ForEach(WebcamShape.allCases, id: \.self) { Text($0.rawValue).tag(Optional($0)) }
                }.pickerStyle(.segmented).labelsHidden().accessibilityLabel("Camera shape")
                Picker("Position", selection: $model.webcamSettings.corner) {
                    ForEach(OverlayCorner.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                HStack {
                    Text("Size").font(.subheadline)
                    Slider(value: $model.webcamSettings.widthFraction, in: 0.15...0.4, step: 0.05)
                    Text("\(Int((model.webcamSettings.widthFraction * 100).rounded()))%").font(.caption).monospacedDigit().frame(width: 34, alignment: .trailing)
                }
                switchRow("Mirror camera", icon: "arrow.left.and.right.righttriangle.left.righttriangle.right", value: $model.webcamSettings.mirrored).controlSize(.small)
                Text("A floating live camera appears when recording starts. Original camera and screen tracks stay separate.").font(.caption).foregroundStyle(.secondary)
                if model.cameraStatus != .authorized { Button("Camera Privacy Settings") { model.openCameraPrivacy() }.font(.caption) }
            } else { Text("Add a live face bubble to your tutorial.").font(.caption).foregroundStyle(.secondary) }
        }.disabled(model.busy)
    }
    private var outputCard: some View {
        RecordingCard("Recording", icon: "slider.horizontal.3") {
            Picker("Codec", selection: $model.settings.codec) { ForEach(model.codecs, id: \.self) { Text($0.rawValue).tag($0) } }
            HStack(spacing: 18) {
                Picker("FPS", selection: $model.settings.framesPerSecond) { ForEach([24, 30, 60], id: \.self) { Text("\($0)").tag($0) } }
                Picker("Countdown", selection: $model.settings.countdown) { ForEach([0, 3, 5, 10], id: \.self) { Text($0 == 0 ? "Off" : "\($0)s").tag($0) } }
            }
            Text("MP4 · Up to 1080p · Automatic quality").font(.caption).foregroundStyle(.secondary)
        }.disabled(model.busy)
    }
    private var storageCard: some View {
        RecordingCard("Save to", icon: "folder") {
            HStack {
                Text(model.destination.path).font(.subheadline).lineLimit(1).truncationMode(.middle).help(model.destination.path)
                Spacer()
                Button("Choose…") { model.chooseDestination() }
            }
        }.disabled(model.busy)
    }
    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !model.busy, let reason = model.startDisabledReason {
                Label(reason, systemImage: "exclamationmark.circle.fill").font(.subheadline).foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let message = model.message { Text(message).font(.caption).foregroundStyle(.secondary).lineLimit(3).textSelection(.enabled) }
            HStack(spacing: 12) {
                Circle().fill(model.isRecording ? Color.red : (model.setupIssue == nil ? Color.teal : Color.orange)).frame(width: 8, height: 8)
                VStack(alignment: .leading, spacing: 3) {
                    Text(model.footerStatus).font(.headline).lineLimit(2)
                    if model.busy || model.lastOutput != nil { Text("\(Int(model.seconds) / 60):\(String(format: "%02d", Int(model.seconds) % 60)) · \(ByteCountFormatter.string(fromByteCount: Int64(model.bytes), countStyle: .file))").font(.caption).monospacedDigit().foregroundStyle(.secondary) }
                }
                Spacer()
                if model.lastSourcesFolder != nil { Button("Sources") { model.revealSources() }.help("Open independent screen and camera tracks") }
                if model.lastOutput != nil {
                    Button { model.revealOutput() } label: { Image(systemName: "folder") }.help("Reveal saved recording")
                    Button("Play") { model.playOutput() }
                }
                if model.busy {
                    if model.exportingCamera {
                        ProgressView(value: Double(model.overlayProgress)).frame(width: 80)
                        Button("Cancel Export") { Task { await model.cancelOverlay() } }.controlSize(.large)
                    } else {
                        Button { Task { await model.stop() } } label: { Label(model.countdownRemaining == nil ? "Stop Recording" : "Cancel Countdown", systemImage: "stop.fill") }
                            .buttonStyle(.borderedProminent).tint(.red).controlSize(.large).disabled(model.status == "Finalizing…")
                            .keyboardShortcut("r", modifiers: [.command, .shift])
                    }
                } else {
                    Button { model.start() } label: { Label("Start Recording", systemImage: "record.circle") }
                        .buttonStyle(.borderedProminent).tint(.teal).controlSize(.large)
                        .disabled(model.loading || model.selectingRegion)
                        .keyboardShortcut("r", modifiers: [.command, .shift])
                        .help(model.startDisabledReason ?? "Start recording the selected sources")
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
