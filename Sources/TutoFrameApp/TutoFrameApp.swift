import SwiftUI
import AppKit
import TutoFrameCore

@MainActor final class ApplicationDelegate: NSObject, NSApplicationDelegate {
    weak var model: AppModel?
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let model, model.busy else { return .terminateNow }
        let alert = NSAlert()
        alert.messageText = model.exportingCamera ? "Cancel overlay export and quit?" : "Stop recording before quitting?"
        alert.informativeText = "Original screen and camera tracks will be preserved. Active capture must stop before quitting."
        alert.addButton(withTitle: model.exportingCamera ? "Cancel Export and Quit" : "Stop and Quit"); alert.addButton(withTitle: "Keep TutoFrame Open")
        guard alert.runModal() == .alertFirstButtonReturn else { return .terminateCancel }
        Task {
            if model.exportingCamera { await model.cancelOverlay() }
            else { await model.stop() }
            for _ in 0..<60 where model.busy {
                do { try await Task.sleep(for: .seconds(1)) } catch { break }
            }
            sender.reply(toApplicationShouldTerminate: !model.busy)
        }
        return .terminateLater
    }
}

@main struct TutoFrameApp: App {
    @StateObject private var model = AppModel()
    @Environment(\.scenePhase) private var scenePhase
    @NSApplicationDelegateAdaptor(ApplicationDelegate.self) private var delegate
    var body: some Scene {
        WindowGroup {
            RecordingView(model: model)
                .frame(minWidth: 700, minHeight: 720)
                .onAppear {
                    delegate.model = model
                    NSApplication.shared.setActivationPolicy(.regular)
                    NSApplication.shared.activate(ignoringOtherApps: true)
                }
                .task { await model.applicationBecameActive() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active { Task { await model.applicationBecameActive() } }
                }
        }.defaultSize(width: 760, height: 860)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About TutoFrame") { NSApplication.shared.orderFrontStandardAboutPanel(options: [.credits: NSAttributedString(string: "By KhanhPham · Offline, local-only recording")]) }
            }
        }
        MenuBarExtra {
            Text(model.status)
            if model.busy {
                if model.exportingCamera { Button("Cancel Overlay Export") { Task { await model.cancelOverlay() } } }
                else {
                    Button(model.countdownRemaining == nil ? "Stop Recording" : "Cancel Countdown") { Task { await model.stop() } }
                        .disabled(model.status == "Finalizing…")
                }
            }
            Button("Show TutoFrame") {
                NSApplication.shared.activate(ignoringOtherApps: true)
                NSApplication.shared.windows.first(where: { $0.canBecomeMain })?.makeKeyAndOrderFront(nil)
            }
            if model.lastOutput != nil { Button("Reveal Last Recording") { model.revealOutput() } }
            Divider()
            Button("Quit TutoFrame") { NSApplication.shared.terminate(nil) }
        } label: {
            Label(model.busy ? "TutoFrame — \(model.status)" : "TutoFrame", systemImage: model.busy ? "record.circle.fill" : "record.circle")
        }
    }
}

struct RecordingView: View {
    @ObservedObject var model: AppModel
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: model.isRecording ? "record.circle.fill" : "record.circle").font(.largeTitle).foregroundStyle(model.isRecording ? .red : .teal)
                VStack(alignment: .leading) { Text("TutoFrame").font(.largeTitle.bold()); Text("Record. Teach. Inspire. · KhanhPham").foregroundStyle(.secondary) }
                Spacer()
                Text("Direct recording preview").font(.caption).padding(8).background(.quaternary, in: Capsule())
            }
            Form {
                Section("Privacy & Permissions") {
                    LabeledContent("Screen Recording", value: model.screenAllowed ? "Allowed" : "Not granted")
                    HStack {
                        Button("Allow Screen Recording…") { model.requestScreen() }
                        Button("System Settings") { model.openPrivacy() }
                        Button("Retry / Refresh Sources") { Task { await model.refreshSources() } }
                    }.disabled(model.busy || model.loading)
                    Text("Recording starts only when you press Start Recording. Review your screen for sensitive data first.").font(.caption).foregroundStyle(.secondary)
                }
                Section("Capture Mode") {
                    Picker("Record", selection: $model.captureMode) {
                        ForEach(CaptureMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.segmented)
                        .onChange(of: model.captureMode) { _, _ in model.changeMode() }
                    HStack {
                        Text(model.captureMode == .window ? "Record one selected window." : (model.captureMode == .selection ? "Drag a rectangular area on the selected display." : "Record the entire selected display."))
                            .font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        if model.loading { ProgressView().controlSize(.small) }
                        else { Button("Refresh Sources") { Task { await model.refreshSources() } } }
                    }
                    Picker(model.captureMode == .window ? "Window" : "Display", selection: $model.selectedSource) {
                        Text(model.captureMode == .window ? "Choose a window…" : "Choose a display…").tag(Optional<CaptureSource>.none)
                        ForEach(model.availableSources) { source in Text(source.title).tag(Optional(source.id)) }
                    }.onChange(of: model.selectedSource) { _, _ in model.region = nil }
                    if model.captureMode == .selection {
                        HStack {
                            Button(model.region == nil ? "Select Region…" : "Change Region…") { Task { await model.chooseRegion() } }
                                .disabled(model.selectedSource == nil)
                            if let region = model.region {
                                Text("Selected: \(Int(region.width)) × \(Int(region.height)) pt").foregroundStyle(.secondary)
                            } else { Text("Drag to select · Return confirms · Esc cancels").font(.caption).foregroundStyle(.secondary) }
                        }
                    }
                    if let reason = model.startDisabledReason { Text(reason).font(.caption).foregroundStyle(.secondary) }
                }.disabled(model.busy || model.loading || model.selectingRegion)
                Section("Webcam") {
                    Toggle("Record screen + webcam", isOn: $model.webcamEnabled)
                        .onChange(of: model.webcamEnabled) { _, enabled in if enabled { Task { await model.requestCamera() } } }
                    if model.webcamEnabled {
                        Picker("Camera", selection: $model.webcamSettings.deviceID) {
                            Text("Choose a camera…").tag("")
                            ForEach(model.cameras) { Text($0.title).tag($0.id) }
                        }
                        HStack {
                            Button("Refresh Cameras") { Task { await model.requestCamera() } }
                            Button("Camera Privacy Settings") { model.openCameraPrivacy() }
                        }
                        Picker("Face position", selection: $model.webcamSettings.corner) {
                            ForEach(OverlayCorner.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                        HStack {
                            Text("Face size")
                            Slider(value: $model.webcamSettings.widthFraction, in: 0.15...0.4, step: 0.05)
                            Text("\(Int((model.webcamSettings.widthFraction * 100).rounded()))%").monospacedDigit()
                        }
                        Toggle("Mirror face in overlay", isOn: $model.webcamSettings.mirrored)
                        Text("Camera starts after Start Recording. Screen and camera are saved separately; the overlay MP4 is rendered after Stop. Camera framing is reviewed in the finished video.").font(.caption).foregroundStyle(.secondary)
                    }
                }.disabled(model.busy)
                Section("Recording") {
                    Picker("Codec", selection: $model.settings.codec) { ForEach(model.codecs, id: \.self) { Text($0.rawValue).tag($0) } }
                    Picker("Frame rate", selection: $model.settings.framesPerSecond) { ForEach([24, 30, 60], id: \.self) { Text("\($0) fps").tag($0) } }
                    Toggle("Show cursor", isOn: $model.settings.showCursor)
                    Toggle("System audio", isOn: $model.settings.systemAudio)
                    Toggle("Microphone", isOn: $model.settings.microphone)
                        .onChange(of: model.settings.microphone) { _, enabled in if enabled { Task { await model.requestMicrophone() } } }
                    if model.settings.microphone {
                        Picker("Microphone device", selection: $model.selectedMicrophone) {
                            Text("System default").tag("")
                            ForEach(model.microphones) { Text($0.title).tag($0.id) }
                        }
                    }
                    Picker("Countdown", selection: $model.settings.countdown) { ForEach([0, 3, 5, 10], id: \.self) { Text("\($0) seconds").tag($0) } }
                    Text("Fit within 1920×1080 · SDR · MP4 · Native automatic quality. Hardware encoding, bitrate and audio mixing require device verification. Pause is unavailable in direct mode.").font(.caption).foregroundStyle(.secondary)
                }.disabled(model.busy)
                Section("Local Storage") {
                    HStack { Text(model.destination.path).lineLimit(1).truncationMode(.middle); Spacer(); Button("Choose…") { model.chooseDestination() }.disabled(model.busy) }
                }
            }.formStyle(.grouped)
            if let message = model.message {
                Text(message).font(.callout).textSelection(.enabled).lineLimit(5).frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10).background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
            }
            HStack {
                VStack(alignment: .leading) {
                    Text(model.status).fontWeight(.semibold)
                    if model.busy || model.lastOutput != nil { Text("\(Int(model.seconds) / 60):\(String(format: "%02d", Int(model.seconds) % 60)) · \(ByteCountFormatter.string(fromByteCount: Int64(model.bytes), countStyle: .file))").monospacedDigit().foregroundStyle(.secondary) }
                }.accessibilityElement(children: .combine)
                Spacer()
                if model.lastSourcesFolder != nil { Button("Source Tracks") { model.revealSources() } }
                if model.lastOutput != nil {
                    Button("Play") { model.playOutput() }
                    Button("Reveal in Finder") { model.revealOutput() }
                }
                if model.busy {
                    if model.exportingCamera {
                        ProgressView(value: Double(model.overlayProgress)).frame(width: 90)
                        Button("Cancel Overlay") { Task { await model.cancelOverlay() } }
                    } else {
                        Button(model.countdownRemaining == nil ? "Stop Recording" : "Cancel Countdown") { Task { await model.stop() } }
                            .disabled(model.status == "Finalizing…").tint(.red)
                    }
                } else {
                    Button("Start Recording") { model.start() }.buttonStyle(.borderedProminent)
                        .disabled(model.startDisabledReason != nil)
                }
            }
        }.padding(20)
    }
}
