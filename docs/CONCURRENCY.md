# Concurrency and ownership

- UI/settings/permission prompts and AppKit region panels are MainActor owned.
- RecordingCoordinator and DirectRecorder are independent actors. The coordinator serializes session transitions and uses UUIDs to reject stale lifecycle results.
- DirectRecorder creates/owns SCStream, SCRecordingOutput, filter and configuration within its actor. No CMSampleBuffer callback is installed. The native SCRecordingOutput path owns samples and encoder queues; capture queueDepth is 3.
- RecordingDelegate is an immutable Sendable NSObject with one @Sendable closure. Its callbacks copy only a small enum/error description into a Task to the recorder actor. SCRecordingOutput/SCStream callback parameters never leave the callback. No blanket unchecked Sendable or unsafe buffer transfer is used.
- The UI polls coarse native duration/bytes once per second. Source/disk checks run every five seconds. No per-frame SwiftUI updates or decoded-frame RAM buffer.
- Native direct encoding hardware selection, audio mix and sample timing are not inferred from compilation. They need device validation. The recorder is not yet the controlled bitrate/pause writer required by M2.
- Temporary output remains on the destination volume. Delegate finish and AVURLAsset playability/video/duration validation precede moveItem to a unique final path. Error staging is preserved; it may not be playable after a writer failure.

## Camera slice
- CameraRecorder owns AVCaptureSession/movie output on its actor. The session never crosses to MainActor. There is no live preview layer/session sharing or unchecked Sendable bridge.
- CameraDelegate sends only native CMTime/error values. startPTS is converted through session.synchronizationClock to host time. The movie file output receives an explicit video-only connection.
- Screen timing installs one SCStreamOutput only when webcam is enabled. The callback checks complete metadata, copies the first scalar PTS through a Mutex-gated event and retains no buffer after return. Native direct recording still performs encoding; there is no second screen encoder.
- ScreenCameraRecorder issues both Stop operations, awaits both results and uses native track-start offsets before export. Metadata is published only after exporter completion/validation and manifest commit. Capture cleanup uncertainty keeps the existing busy/indicator guard.
- OverlayExporter is actor-owned, reserves the operation before async preparation and reports AVAssetExportSession states progress. Cancel removes only its temporary export; source movie files are immutable.

## Live preview boundary (supersedes the earlier no-preview note)
`CameraPreviewSource` is the one narrowly reviewed unchecked Sendable SDK handle. It contains a native AVCaptureVideoPreviewLayer, constructed offscreen and connected/configured entirely by CameraRecorder before publication. It exposes no AVCaptureSession/connection mutation API; hosting, frame/mirror transform and detach are MainActor-only. The actor retains capture lifecycle ownership. No sample or pixel buffer crosses into UI. The layer may internally refer to its native session, as required by AVFoundation's designed preview pipeline; this is not a blanket Sendable extension on SDK capture types. Code reviewer found no P1/P2 in this ownership boundary; actual native lifecycle still requires owner validation.

Custom video composition handles buffers synchronously inside AVFoundation callbacks, with CIContext (thread-safe) and a Mutex-protected render context. No Task captures a request/buffer. There is no app-owned pending frame queue. containsTweening is true because active camera ranges change the rendered result over time; this preserves static-video duration.
