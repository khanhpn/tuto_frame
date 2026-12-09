import SwiftUI
import AppKit
import AVFoundation
import TutoFrameCore
import TutoFrameMedia

@MainActor final class AppModel: ObservableObject {
    let localization: AppLocalization
    let updates = UpdateController()
    private var checkedUpdatesThisLaunch = false
    @Published var settings: RecordingSettings
    @Published var screenAllowed = CGPreflightScreenCaptureAccess()
    @Published var microphoneStatus = AVCaptureDevice.authorizationStatus(for: .audio)
    @Published var destination: URL
    @Published var sources: [SourceDescriptor] = []
    @Published var microphones: [MicrophoneDescriptor] = []
    @Published var captureMode: CaptureMode = .fullScreen
    @Published var selectedSource: CaptureSource?
    @Published var selectedMicrophone = ""
    @Published var region: CaptureRegion?
    @Published var loading = false
    @Published var selectingRegion = false
    @Published var status = "Ready"
    @Published var message: String?
    @Published var busy = false
    @Published var countdownRemaining: Int?
    @Published var seconds: Double = 0
    @Published var bytes = 0
    @Published var lastOutput: URL?
    @Published var isRecording = false
    @Published var isPaused = false
    @Published var pauseTransition = false
    @Published var showSetupAlert = false
    @Published var setupAlertMessage = ""
    @Published var setupAlertIssue: RecordingSetupIssue?
    @Published var webcamEnabled = false
    @Published var webcamSettings = WebcamSettings()
    @Published var cameras: [CameraDescriptor] = []
    @Published var cameraStatus = AVCaptureDevice.authorizationStatus(for: .video)
    @Published var exportingCamera = false
    @Published var overlayProgress: Float = 0
    @Published var lastSourcesFolder: URL?
    @Published var liveCameraVisible = false
    private let catalog = SourceCatalog()
    private let recorder: PausableRecorder
    private let coordinator: RecordingCoordinator
    private let regionSelector = RegionSelector()
    private let cameraPreview = CameraPreviewController()
    private var previewMonitor: Task<Void, Never>?
    private var operation: Task<Void, Never>?
    private var telemetry: Task<Void, Never>?
    private var finalizationMonitor: Task<Void, Never>?
    private var stopRequested = false
    private var pauseCommand: Task<Void, Never>?
    private var activeSessionToken: UUID?
    let codecs = DirectRecorder.capabilities.codecs
    init(localization: AppLocalization = AppLocalization()) {
        self.localization = localization
        let recorder = PausableRecorder(); self.recorder = recorder
        coordinator = RecordingCoordinator(backend: recorder)
        var loadWarning: String?
        if let data = UserDefaults.standard.data(forKey: "recordingSettings") {
            do {
                let saved = try JSONDecoder().decode(RecordingSettings.self, from: data)
                try saved.validate()
                settings = saved
            } catch {
                settings = RecordingSettings()
                loadWarning = "Stored recording settings were invalid. Defaults were restored: \(error.localizedDescription)"
            }
        } else { settings = RecordingSettings() }
        if let path = UserDefaults.standard.string(forKey: "recordingDirectory") { destination = URL(fileURLWithPath: path, isDirectory: true) }
        else { destination = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Movies/TutoFrame", isDirectory: true) }
        // Camera capture is always opt-in for the current launch.
        settings.webcam = nil
        if !codecs.contains(settings.codec) { loadWarning = "Selected codec is unavailable on this Mac. Choose a supported codec explicitly before starting." }
        message = loadWarning
    }
    var availableSources: [SourceDescriptor] { sources.filter { captureMode.accepts($0.id) } }
    var setupIssue: RecordingSetupIssue? {
        var setup = RecordingSetup()
        setup.screenAllowed = screenAllowed; setup.loading = loading; setup.selectingRegion = selectingRegion
        setup.hasSources = !availableSources.isEmpty; setup.mode = captureMode; setup.source = selectedSource
        setup.regionSelected = region != nil; setup.codecSupported = codecs.contains(settings.codec)
        setup.microphoneEnabled = settings.microphone; setup.microphoneAllowed = microphoneStatus == .authorized
        setup.webcamEnabled = webcamEnabled; setup.cameraAllowed = cameraStatus == .authorized
        setup.cameraSelected = cameras.contains(where: { $0.id == webcamSettings.deviceID })
        if #unavailable(macOS 15.2) { setup.webcamSupported = false }
        return setup.issue
    }
    var startDisabledReason: String? { setupIssue?.message }
    var footerStatus: String {
        if !busy, setupIssue != nil { return "Setup required" }
        return !busy && status == "Setup required" ? "Ready" : status
    }
    func changeMode() {
        if let selectedSource, !captureMode.accepts(selectedSource) { self.selectedSource = nil }
        region = nil
    }
    func applicationBecameActive() async {
        let wasAllowed = screenAllowed
        refreshPermissions()
        if screenAllowed, !busy, !loading, sources.isEmpty || !wasAllowed { await refreshSources() }
        else if webcamEnabled, !busy, cameraStatus == .authorized { cameras = await catalog.cameras() }
        if localization.automaticUpdates, !checkedUpdatesThisLaunch, !busy {
            checkedUpdatesThisLaunch = true
            await updates.check(busy: busy)
        }
    }
    func refreshPermissions() {
        screenAllowed = CGPreflightScreenCaptureAccess()
        microphoneStatus = AVCaptureDevice.authorizationStatus(for: .audio)
        cameraStatus = AVCaptureDevice.authorizationStatus(for: .video)
    }
    func requestScreen() {
        screenAllowed = CGRequestScreenCaptureAccess()
        if screenAllowed { Task { await refreshSources() } }
    }
    func requestMicrophone() async {
        _ = await AVCaptureDevice.requestAccess(for: .audio)
        refreshPermissions()
        if microphoneStatus != .authorized { message = "Microphone access is denied. Allow it in System Settings or turn Microphone off." }
        microphones = await catalog.microphones()
    }
    var microphonePermissionText: String {
        switch microphoneStatus {
        case .authorized: "Allowed"
        case .notDetermined: "Not requested yet"
        case .denied: "Denied"
        case .restricted: "Restricted by macOS"
        @unknown default: "Unknown"
        }
    }
    func openMicrophonePrivacy() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone") else { return }
        NSWorkspace.shared.open(url)
    }
    func requestCamera() async {
        guard webcamEnabled else { return }
        _ = await AVCaptureDevice.requestAccess(for: .video)
        refreshPermissions()
        guard webcamEnabled else { return }
        if cameraStatus == .authorized { cameras = await catalog.cameras() }
        else { message = "Camera access is denied. Allow TutoFrame in System Settings → Privacy & Security → Camera, or turn Webcam off." }
    }
    func openCameraPrivacy() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera") else { return }
        NSWorkspace.shared.open(url)
    }
    func openPrivacy() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") else { return }
        NSWorkspace.shared.open(url)
    }
    func chooseDestination() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false; panel.canChooseDirectories = true; panel.canCreateDirectories = true
        panel.prompt = localization.text("Choose Recording Folder")
        if panel.runModal() == .OK, let url = panel.url { destination = url; UserDefaults.standard.set(url.path, forKey: "recordingDirectory") }
    }
    func refreshSources() async {
        guard !busy, !loading else { return }
        refreshPermissions()
        guard screenAllowed else { message = "Allow Screen Recording in System Settings, then Retry. macOS may require quitting and reopening the app."; return }
        loading = true; defer { loading = false }
        do {
            let refreshed = try await catalog.sources()
            sources = refreshed
            message = refreshed.isEmpty ? "macOS returned no displays or windows. Quit and reopen TutoFrame, then refresh." : nil
            if let selectedSource, !refreshed.contains(where: { $0.id == selectedSource }) { self.selectedSource = nil; region = nil; message = "Selected source disappeared. Choose another source explicitly." }
            microphones = await catalog.microphones()
            if webcamEnabled, cameraStatus == .authorized { cameras = await catalog.cameras() }
        } catch { message = error.localizedDescription }
    }
    func chooseRegion() async {
        guard !busy, !selectingRegion, captureMode == .selection,
              case .display(let id) = selectedSource else { return }
        selectingRegion = true
        defer { selectingRegion = false }
        do {
            let selected = try await regionSelector.select(displayID: id, prompt: localization.text("Drag a region · Return to confirm · Esc to cancel"))
            guard captureMode == .selection, selectedSource == .display(id), !busy else {
                message = "The capture source changed. Select a region again for the current display."
                return
            }
            if let selected { region = selected }
        } catch { message = error.localizedDescription }
    }
    func start() {
        guard !updates.updating else { message = "Wait for the update to finish or cancel it before recording."; return }
        guard !busy else { return }
        refreshPermissions()
        if let issue = setupIssue {
            setupAlertIssue = issue
            setupAlertMessage = issue.message
            status = "Setup required"; showSetupAlert = true
            return
        }
        guard let source = selectedSource else { return }
        do { try settings.validate() }
        catch { message = error.localizedDescription; return }
        var snapshot = settings
        snapshot.webcam = webcamEnabled ? webcamSettings : nil
        do { try snapshot.validate() }
        catch { message = error.localizedDescription; return }
        let target: CaptureSource
        do { target = try captureMode.target(source: source, region: region) }
        catch { message = error.localizedDescription; return }
        let destination = destination
        let microphone = selectedMicrophone.isEmpty ? nil : selectedMicrophone
        let token = UUID(); activeSessionToken = token
        busy = true; isPaused = false; pauseTransition = false; stopRequested = false; message = nil; lastOutput = nil; seconds = 0; bytes = 0
        exportingCamera = false; overlayProgress = 0; lastSourcesFolder = nil
        do { UserDefaults.standard.set(try JSONEncoder().encode(snapshot), forKey: "recordingSettings") }
        catch { message = "Settings could not be saved: \(error.localizedDescription)" }
        operation = Task {
            do {
                for remaining in stride(from: snapshot.countdown, through: 1, by: -1) {
                    try Task.checkCancellation()
                    countdownRemaining = remaining; status = "Starting in \(remaining)…"
                    try await Task.sleep(for: .seconds(1))
                }
                try Task.checkCancellation()
                if stopRequested { throw CancellationError() }
                countdownRemaining = nil; status = "Starting capture…"
                if let camera = snapshot.webcam { monitorPreview(token: token, settings: camera, source: source) }
                await recorder.setMicrophone(microphone)
                try await coordinator.start(settings: snapshot, source: target, destination: destination)
                guard activeSessionToken == token else { return }
                let state = await coordinator.lifecycle.state
                guard activeSessionToken == token else { return }
                if state == .stopping { return }
                if state == .completed { await displayCompletion(token: token); return }
                if stopRequested, state == .recording {
                    try await coordinator.stop()
                    await displayCompletion(token: token)
                    return
                }
                guard state == .recording else { throw RecordingError.invalid("The recording did not start.") }
                isRecording = true; status = "Recording"
                startTelemetry(token: token)
            } catch is CancellationError {
                guard activeSessionToken == token else { return }
                countdownRemaining = nil; busy = false; activeSessionToken = nil; status = "Cancelled"
            } catch {
                guard activeSessionToken == token else { return }
                countdownRemaining = nil
                await reportFailure(error, status: "Recording failed", token: token)
            }
            if activeSessionToken == token || activeSessionToken == nil { operation = nil }
        }
    }
    private func startTelemetry(token: UUID) {
        telemetry?.cancel()
        telemetry = Task {
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                guard !Task.isCancelled, activeSessionToken == token else { return }
                let progress = await recorder.progress()
                guard !Task.isCancelled, activeSessionToken == token else { return }
                seconds = progress.seconds; bytes = progress.bytes
                if let error = progress.error { stopForTelemetry(error, token: token); return }
                if Int(seconds) % 5 == 0 {
                    do {
                        try await recorder.checkHealth()
                        guard !Task.isCancelled, activeSessionToken == token else { return }
                    } catch {
                        guard !Task.isCancelled, activeSessionToken == token else { return }
                        stopForTelemetry(error.localizedDescription, token: token)
                        return
                    }
                }
            }
        }
    }
    func pause() async { await setPaused(true) }
    func resume() async { await setPaused(false) }
    private func setPaused(_ paused: Bool) async {
        guard busy, !stopRequested, !pauseTransition, countdownRemaining == nil,
              let token = activeSessionToken, isPaused != paused, !exportingCamera else { return }
        pauseTransition = true
        telemetry?.cancel(); telemetry = nil
        status = paused ? "Pausing…" : "Resuming…"
        if paused { monitorFinalization(token: token) }
        let command = Task { [weak self] in
            guard let self else { return }
            defer {
                self.pauseTransition = false; self.pauseCommand = nil
                self.finalizationMonitor?.cancel(); self.finalizationMonitor = nil; self.exportingCamera = false
            }
            do {
                if paused {
                    try await self.recorder.pause()
                    guard self.activeSessionToken == token else { return }
                    self.isPaused = true; self.isRecording = false
                    self.cameraPreview.hide(); self.liveCameraVisible = false
                    self.previewMonitor?.cancel(); self.previewMonitor = nil
                    let progress = await self.recorder.progress()
                    self.seconds = progress.seconds; self.bytes = progress.bytes
                    self.lastSourcesFolder = await self.recorder.sourcesFolder
                    self.status = "Paused"
                } else {
                    if self.webcamEnabled, let source = self.selectedSource { self.monitorPreview(token: token, settings: self.webcamSettings, source: source) }
                    try await self.recorder.resume()
                    guard self.activeSessionToken == token else { return }
                    self.isPaused = false; self.isRecording = true; self.status = "Recording"
                    self.startTelemetry(token: token)
                }
            } catch {
                self.message = error.localizedDescription
                let backendPaused = await self.recorder.isPaused
                let session = await self.coordinator.lifecycle.sessionID
                let captureActive: Bool
                if let session { captureActive = await self.recorder.requiresCleanup(sessionID: session) }
                else { captureActive = false }
                self.isPaused = backendPaused && !captureActive
                self.isRecording = captureActive
                if !captureActive { self.cameraPreview.hide(); self.liveCameraVisible = false }
                self.status = "Pause or resume failed — stop to preserve sources"
            }
        }
        pauseCommand = command
        await command.value
        // Finish failed transitions through the normal Stop path outside their task,
        // avoiding self-await and preserving both live cleanup and retained sources.
        if !stopRequested, status == "Pause or resume failed — stop to preserve sources" {
            let transitionMessage = message
            await stop()
            if lastOutput != nil, let transitionMessage { message = transitionMessage + "\n" + (message ?? "") }
        }
    }
    func cancelCountdown() { guard countdownRemaining != nil else { return }; operation?.cancel() }
    func stop() async {
        guard busy, !stopRequested, let token = activeSessionToken else { return }
        if countdownRemaining != nil { cancelCountdown(); return }
        stopRequested = true
        if let command = pauseCommand { await command.value }
        guard busy, activeSessionToken == token else { return }
        status = "Finalizing…"
        telemetry?.cancel(); telemetry = nil
        monitorFinalization(token: token)
        do {
            try await coordinator.stop()
            if await coordinator.lifecycle.state == .completed { await displayCompletion(token: token) }
        } catch {
            await reportFailure(error, status: "Finalization failed", token: token)
        }
    }
    private func displayCompletion(token: UUID) async {
        let output = await coordinator.output
        let state = await coordinator.lifecycle.state
        let metadata = await recorder.metadata
        let warning = await recorder.cleanupWarning
        let sourceFolder = await recorder.sourcesFolder
        guard activeSessionToken == token, state == .completed,
              let output, let metadata else { return }
        lastOutput = output
        lastSourcesFolder = sourceFolder
        seconds = metadata.duration
        bytes = Int(metadata.bytes)
        activeSessionToken = nil
        previewMonitor?.cancel(); previewMonitor = nil; cameraPreview.hide(); liveCameraVisible = false
        finalizationMonitor?.cancel(); finalizationMonitor = nil; exportingCamera = false
        isRecording = false; isPaused = false; pauseTransition = false; busy = false; status = "Saved and validated"
        message = "\(Int(metadata.width))×\(Int(metadata.height)) · \(String(format: "%.1f", metadata.duration)) s · \(metadata.audioTracks) audio track(s) · \(ByteCountFormatter.string(fromByteCount: metadata.bytes, countStyle: .file))"
        if let warning { message = (message ?? "") + "\n" + warning }
    }
    private func stopForTelemetry(_ error: String, token: UUID) {
        guard activeSessionToken == token else { return }
        message = error
        Task { [weak self] in
            guard let self, self.activeSessionToken == token else { return }
            await self.stop()
        }
    }
    private func reportFailure(_ error: any Error, status failureStatus: String, token: UUID) async {
        let state = await coordinator.lifecycle.state
        let sourceFolder = await recorder.sourcesFolder
        let finalizedSources = await recorder.hasFinalizedSourceTracks
        guard activeSessionToken == token else { return }
        if state == .completed { await displayCompletion(token: token); return }
        if state == .stopping { status = "Finalizing…"; return }
        let needsCleanup = state == .cleanupRequired || state == .recording || state == .starting
        busy = needsCleanup
        lastSourcesFolder = sourceFolder
        finalizationMonitor?.cancel(); finalizationMonitor = nil; exportingCamera = false
        isRecording = needsCleanup
        stopRequested = false
        let cancelledOverlay = error is CancellationError && finalizedSources && !needsCleanup
        status = needsCleanup ? "Capture stop unconfirmed — retry Stop" : (cancelledOverlay ? "Overlay cancelled — source tracks saved" : failureStatus)
        message = cancelledOverlay ? "Screen and camera files are preserved. Use Source Tracks to open them." : error.localizedDescription
        if needsCleanup {
            message = (message ?? "") + "\nCapture may still be active. Retry Stop; a new recording is blocked until capture is confirmed stopped."
        } else {
            isPaused = false
            activeSessionToken = nil
            previewMonitor?.cancel(); previewMonitor = nil; cameraPreview.hide(); liveCameraVisible = false
        }
    }
    private func monitorPreview(token: UUID, settings: WebcamSettings, source: CaptureSource) {
        previewMonitor?.cancel()
        let displayID: UInt32?
        switch source { case .display(let id), .region(let id, _): displayID = id; case .window: displayID = nil }
        previewMonitor = Task {
            while !Task.isCancelled {
                let liveSource = await recorder.previewSource()
                guard !Task.isCancelled, activeSessionToken == token, busy else { return }
                if let liveSource {
                    do { liveCameraVisible = try cameraPreview.show(liveSource, settings: settings, displayID: displayID, language: localization) }
                    catch {
                        liveCameraVisible = false
                        message = "Live camera preview could not be displayed: \(error.localizedDescription)"
                        return
                    }
                } else { cameraPreview.hide(); liveCameraVisible = false }
                do { try await Task.sleep(for: .milliseconds(250)) } catch { return }
            }
        }
    }
    private func monitorFinalization(token: UUID) {
        finalizationMonitor?.cancel()
        finalizationMonitor = Task {
            while !Task.isCancelled {
                let exporting = await recorder.isExporting
                let progress = await recorder.exportProgress()
                let folder = await recorder.sourcesFolder
                guard !Task.isCancelled, activeSessionToken == token, busy else { return }
                exportingCamera = exporting; overlayProgress = progress; lastSourcesFolder = folder
                if exporting { status = "Rendering webcam overlay…"; isRecording = false }
                do { try await Task.sleep(for: .milliseconds(500)) } catch { return }
            }
        }
    }
    func cancelOverlay() async { await recorder.cancelOverlay() }
    func revealSources() {
        if let lastSourcesFolder { NSWorkspace.shared.activateFileViewerSelecting([lastSourcesFolder.appendingPathComponent("media")]) }
    }
    func revealOutput() { if let lastOutput { NSWorkspace.shared.activateFileViewerSelecting([lastOutput]) } }
    func playOutput() { if let lastOutput { NSWorkspace.shared.open(lastOutput) } }
}
