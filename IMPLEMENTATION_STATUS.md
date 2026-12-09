# Trạng thái triển khai TutoFrame

Cập nhật: 2026-12-10. Tác giả: KhanhPham. **Chưa hoàn tất A–Z; M1 đang chờ nghiệm thu native từ owner.**

## Môi trường và tài liệu
Đã đọc toàn bộ 14 Markdown ban đầu, gồm AGENTS.md/CODEX_START.md/BUILD_RELEASE.md/PERFORMANCE.md/EDITOR_SPEC.md. macOS 27.2.1 (26B131), arm64; Apple Swift 6.4.2, swift-driver 1.168.6; SDK 27.2; `/Library/Developer/CommandLineTools`. Có đầy đủ make/swift/codesign/hdiutil/plutil/ditto/file. Không cài thêm công cụ, không dependency ngoài. Thư mục ban đầu không có Git repository; không tạo branch/worktree/commit hay ghi đè user source.

## M0 — nền tảng và pipeline
Đã tạo:
- Package.swift: executable TutoFrame, Core/Media library và hai test target, Swift 6, macOS 15.
- Makefile; scripts preflight/build/test/verify/release/clean; Resources/Info.plist; icon gốc tạo bằng AppKit/sips/iconutil.
- Settings validation, CaptureSource, BackendCapabilities, RecordingLifecycle, RecordingBackend và RecordingCoordinator có DI.
- Native SwiftUI/AppKit settings, permission status, lưu settings/destination cục bộ; không có nút tính năng giả.

Bằng chứng:
- `make setup`: exit 0; có dòng `Native framework imports verified` cho SwiftUI/AppKit/ScreenCaptureKit/AVFoundation/VideoToolbox/Metal, target arm64 macOS 15.
- `make build`: nhiều lần exit 0, tạo `dist/TutoFrame.app`; codesign `valid on disk` và `satisfies its Designated Requirement`; vtool minos=15.0, sdk=27.2.
- `make test`: 12 tests passed; gồm settings, geometry, callback cũ, double start/stop, cancel, stop khi starting, backend error, no-overwrite, video hỏng và video tổng hợp được writer native tạo/validator xác nhận.
- `TUTOFRAME_TEST_PACKAGING_FAILURE=1 make build`: exit 70 ở packaging (make exit 2); SHA-256 executable cũ giữ nguyên. Artifact thành công trước đó không bị mất.
- `make release`: exit 0; app ký ad-hoc; DMG checksum VALID, mount read-only, kiểm tra app bên trong và Applications symlink, detach thành công, publish `dist/TutoFrame-arm64.dmg`.
- `make run`: lệnh open exit 0. Công cụ CUA kiểm tra UI bị treo/hết hạn phiên; không dùng lỗi công cụ này để tuyên bố đã quan sát UI.

Gate M0: phần build/test/DMG có bằng chứng. Visual UI/keyboard/relocation và macOS 15 thực còn cần kiểm tra; không gộp các pending thành pass.

## M1 — backend trực tiếp đã triển khai, chưa qua gate
Nguồn: SourceCatalog.swift, DirectRecorder.swift, MediaValidation.swift, Region.swift, AppModel.swift, RegionSelector.swift và TutoFrameApp.swift.

Đã nối mã thực:
- Discovery display/window theo identity; chọn region bằng overlay AppKit với Esc/Return; test chuyển hệ tọa độ origin âm và fit even pixels.
- SCStream + SCRecordingOutput, codec capability native, MP4, SDR, queueDepth=3, fit trong 1920×1080, FPS/cursor settings.
- Mic permission/device selection và system audio; macOS 27 dùng mixesAudioWithMicrophone; OS cũ cần kiểm tra behavior thực.
- Start chỉ khi nhấn rõ ràng; countdown/cancel; chờ didStart mới báo Recording; Stop trong UI/menu bar; hỏi trước Quit khi active.
- UUID session và token command; timeout cho start/stop callback. Không dùng CMSampleBuffer hoặc unchecked Sendable.
- Actor off-main giữ lifecycle/media; UI chỉ poll duration/bytes native 1 Hz. Kiểm tra nguồn/disk khi đang quay, giữ staging lỗi.
- Temporary trên volume đích, validate playable/video/duration/dimensions rồi move không overwrite; metadata và Play/Reveal chỉ sau hoàn tất.
- RecordingFileSystem và MediaValidating có DI; không đưa fake recorder vào app.

Pending bắt buộc:
- Owner cấp quyền bằng thao tác macOS và quan sát UI; test deny/grant/retry.
- Quay 1/10/30 phút thật; display/window/region/Retina/monitor phụ; bốn tổ hợp âm thanh; nghe và xem QuickTime; màn hình tĩnh; lỗi nguồn/device/sleep/disk/writer thực.
- Runtime performance/CPU/RAM/bitrate/độ nét/A-V sync/hardware encoder chưa có số đo.
- Timer callback đã bounded; source discovery/AVURLAsset validation phụ thuộc completion của framework, chưa có fault-injection cho mọi điểm I/O.
- Thiếu DI riêng cho permission/source clock; các seam backend/filesystem/validator hiện có chưa bao phủ mọi đường SDK trong tests.
- Settings copy codec không tự fallback; owner phải chọn codec hỗ trợ.

Owner đã đồng ý kiểm thử khi build mới sẵn sàng. Bước cụ thể: docs/MANUAL_ACCEPTANCE.md. Chưa có kết quả owner được nhận.

## Ma trận milestone
| Milestone | Kết quả hiện tại |
|---|---|
| M0 | Build/test/sign/DMG có bằng chứng; native visual/manual còn pending |
| M1 | Recorder trực tiếp có mã và compile; nghiệm thu capture thực pending |
| M2 | Chưa bắt đầu controlled writer/bitrate/hardware telemetry/pause/endurance |
| M3 | Chưa có studio tracks/webcam/cursor metadata/project recovery/library |
| M4 | Chưa có editor/zoom/effects/masks/composition export |
| M5 | Chưa có offline audio cleanup/transcript/subtitles; không tải model |
| M6 | Có installer local để test pipeline; chưa release-ready/accessibility/regression/clean-Mac |

## Lỗi công cụ đã xử lý và giới hạn phát hành
- Sandbox ban đầu chặn cache SwiftShims; build được thực hiện bằng quyền toolchain tiêu chuẩn.
- CLT 6.4.2 engine swiftbuild mặc định gặp plugin macro thiếu. Dùng engine native có sẵn và framework/plugin Testing đi kèm CLT, không cài Xcode. Có warning native engine deprecated.
- hdiutil trên SDK/OS mới báo deprecated; theo BUILD_RELEASE.md vẫn chạy create/verify/attach/detach thành công.
- Ad-hoc local signing không phải Developer ID hay notarization. Không xác nhận phân phối công khai, clean Mac hay minimum-OS runtime.
- Không đo performance bằng synthetic video. Không source recording nào được đưa vào artifact.

## Công việc kế tiếp
1. Nhận video thử/kết quả owner và sửa lỗi M1 nếu có; hoàn tất ma trận TEST_PLAN.md.
2. Chỉ sau gate M1 mới chuyển TF-201–207 theo TASKS.md. Quy định TF-107 và ROADMAP.md không cho bỏ qua gate bằng unit tests.
3. Sau gate M2 tiếp tục M3 → M4 → M5 → M6; giữ báo cáo pending trung thực.

## Xác minh handoff cuối
- `make release` lần cuối: exit 0; build tests 2.42 s, 12 tests passed 0.222 s; release build 2.13 s; DMG verify/mount/app codesign/detach đều thành công.
- `swiftc -parse-as-library scripts/smoke.swift` và chạy với bản copy trong `/tmp/TutoFrame relocation.…/TutoFrame.app`: exit 0; `Native launch: PASS; finishedLaunching=true; on-screen windows=1`. App nhận yêu cầu quit bình thường. Không cấp quyền hoặc capture trong test này. Visual layout vẫn pending.
- `bash -n scripts/*.sh`: exit 0.
- Bundle dùng 1492 KiB trên disk; executable 1,023,024 bytes; DMG 732,210 bytes. Đây là kích thước build thực, không phải số đo RAM/video.
- SHA-256 DMG: `467936023fef01e78e1031569c95d51c45c97f2c8567f95ac87ddb6001e35f69`.

## Bản sửa sau code review — kết quả có hiệu lực hiện tại
- Reviewer đọc lại các đường đã sửa, không còn P1/P2 trong phạm vi race Start/Stop, token/completion guard, telemetry cũ, timeout cleanup và lỗi trước Start. Đây là code review, không thay thế integration test.
- Thêm cleanupRequired: Stop chưa xác nhận thì giữ stream/delegate/session, indicator và khóa phiên mới; cho Retry Stop. Không coi timeout là bằng chứng capture đã dừng.
- Start/reportFailure/completion/telemetry có token guard; trạng thái stopping giữ Finalizing. Saved chỉ khi completed và có output/metadata.
- Lỗi cấu hình trước phát lệnh Start không bị giữ nhầm thành capture active. Build dùng so sánh URL literal và kiểm tra lại ngay trước publication.
- `make release` cuối sau sửa: exit 0; build tests 2.58 s; **14 tests passed 0.219 s**; release build 7.34 s; codesign/DMG verify/mount/Applications symlink/detach đều pass.
- Smoke test bản sửa ở đường dẫn có khoảng trắng: exit 0; finishedLaunching=true; on-screen windows=1; normal quit. Guard phát hiện đúng app đang chạy tại URL literal, exit 73 như thiết kế. Một lệnh harness trước đó lỗi do biến `status` của zsh là read-only; đã chạy lại bằng biến riêng, không phải lỗi build/app.
- Artifact hiện tại: app 1532 KiB trên disk; executable 1,060,880 bytes; **DMG 970,153 bytes**.
- SHA-256 DMG hiện tại: `2cb3561af03c05560296c6f0b5e2a34b4f1963093772bec5cfd821a2dcce862c`.
- Các con số/kết quả 12 tests và SHA ở mục handoff trước là bản trước code review, được mục này thay thế. **Quay thật, audio, quyền, visual UI và gate M1 vẫn pending.**

## Sửa UX nguồn quay — 2026-12-08
Phản hồi owner: Allowed nhưng source trống/nút Start khóa, không tìm thấy quay toàn màn hình/vùng chọn và webcam.

Đã sửa source: CaptureMode.swift, AppModel.swift, TutoFrameApp.swift; thêm CaptureModeTests.swift. Có segmented Full Screen/Window/Selection, auto-refresh khi mở/kích hoạt app với quyền đã có và danh sách trống, giải thích Start bị khóa, region bắt buộc trong Selection; không đổi nguồn tự động. Code review phát hiện stale region giữa display A/B: đã khóa mode/source khi chọn vùng và xác minh lại identity trước gán.

Webcam quay mặt chưa triển khai; giao diện nói rõ. Không đánh dấu TF-303/305 hay gate M3 hoàn tất. Nghiệm thu source thực vẫn pending, chưa nhận video owner xác nhận.

Tests trước patch có lỗi thiếu CaptureMode như kỳ vọng; sau đó sửa một lỗi xuống dòng trong section SwiftUI. `make test` đã đạt 16 tests; kiểm thử full-screen/window filtering và selection không thể âm thầm dùng cả display. Visual/native permission/source test của bản UX mới vẫn pending. Cần cập nhật lại app/DMG sau khi bản đang chạy đã thoát; kết quả artifact phía trên thuộc bản trước UX nếu chưa có mục xác minh mới bên dưới.

### Xác minh artifact UI modes mới
- `make release`: exit 0; 16 tests passed 0.213 s; release compile 4.42 s; app codesign valid; DMG checksum VALID, mount read-only, verify app và detach thành công.
- Native smoke trên app mới tại `dist/TutoFrame.app`: xác nhận finishedLaunching và window qua helper; không tự Start Recording hoặc cấp camera.
- `make run` mở app mới để owner kiểm tra Full Screen/Window/Selection. Kết quả source/crop/audio thực và webcam vẫn không được suy ra từ test hay build.

## Screen + webcam — bản triển khai mới theo yêu cầu owner 2026-12-08
Owner yêu cầu làm ngay screen + webcam, overlay khuôn mặt và track camera độc lập. Yêu cầu mới ưu tiên slice camera/overlay; không dùng việc này để tuyên bố các gate M1/M2/M3/M4 đã qua.

### Đã triển khai
- Core: WebcamSettings, OverlayCorner, WebcamLayout, CameraAlignment; RecordingSettings có webcam optional, tương thích JSON cũ. Camera tắt mỗi lần mở app.
- CameraRecorder.swift: AVCaptureSession/MovieFileOutput off-main actor, chọn thiết bị thật, video-only connection explicit, native didStart(startPTS)/didFinish, timeout/failure và validation. Không tự nối microphone của camera.
- DirectRecorder.swift: khi bật webcam mới nhận thêm screen sample callback để chép timestamp của frame complete đầu tiên; Mutex chặn phát lặp, CMSampleBuffer chỉ nằm trong callback, không gửi qua actor/không CPU readback.
- ScreenCameraRecorder.swift: camera pre-roll và màn hình độc lập; khi Stop phát cả hai lệnh Stop, đợi/validate cả hai, tính file origin từ host timestamps + track start rồi ghép. Không bỏ qua lỗi một recorder.
- CameraSessionStore.swift: thư mục TutoFrame-UUID.tutoframe, media screen/camera độc lập, exports/tutorial.mp4, manifest.json schema 1 atomic. Từ chối overwrite, traversal, symlinks bên trong media paths, schema lạ.
- OverlayExporter.swift: native AVMutableComposition/video composition; giữ tỷ lệ, bốn góc, size, mirror, audio mix về một track; validate duration/dimensions/audio trước publish. Cancel chỉ xóa temporary export của phiên, giữ source.
- UI: Record screen + webcam, chọn camera, Camera permission/settings, Face position/size/mirror; tiến độ ghép/hủy sau Stop; Play/Reveal output và Source Tracks. Quit khi export cho Cancel Export and Quit, chỉ thoát khi capture đã dừng.

### Bằng chứng đã có trước đóng gói
`make test`: 22 tests passed (bao gồm test tham số bốn góc). Có export native từ hai video tổng hợp, kiểm tra pixel đỏ/xanh/green, camera mirror/corners, audio tone track còn trong MP4, source bytes không đổi, cancel sau render không publish, manifest reopen/path/schema/no-overwrite. Một test đã phát hiện Foundation không resolve symlink intermediate khi leaf chưa tồn tại; đã sửa bằng kiểm tra từng path component và test pass.
Code reviewer đọc lại các đường lifecycle/privacy/cancel liên quan: không còn P1/P2 trong phạm vi đã review. Review không thay thế hardware test.

### Pending/giới hạn
- Camera thật, permission deny/grant, LED tắt sau Stop/Cancel/Quit, disconnect, camera + mic/system audio và lip-sync/clock drift dài hạn chưa chạy; cần owner. Không có test camera giả trong UI.
- Webcam sync dùng native startPTS cần macOS 15.2+. Screen-only vẫn target macOS 15. Host clock conversion và native file-origin mapping đã triển khai nhưng target sync <40 ms chưa được đo.
- Overlay là hình chữ nhật, ghép sau Stop; chưa live webcam preview/floating face bubble, circle mask, editor/reposition sau quay, library hay segmented crash recovery. Không coi entire M3/M4 hoàn tất.
- Native AVCaptureSession.startRunning/stopRunning chạy off-main nhưng là lời gọi đồng bộ của OS; chưa có fault injection phần cứng để chứng minh deadline cho chính các lời gọi đó.
- Mic/system audio vẫn theo đường direct recorder; camera video độc lập không đồng nghĩa đã có tất cả studio audio tracks độc lập.
- Những đoạn phía trên ghi webcam chưa triển khai thuộc các bản cũ và được mục hiện tại thay thế.

### Artifact screen + webcam đã xác minh
- `make release` exit 0: **22 tests passed 1.064 s**, release build 0.28 s (incremental); staging app codesign valid; DMG checksum VALID, mount read-only, kiểm tra app/Applications symlink và detach pass.
- Native launch smoke exit 0: finishedLaunching=true, on-screen windows=1, quit bình thường; Camera tắt mặc định, không cấp permission/capture trong smoke.
- `make run` exit 0, mở app chính tại dist/TutoFrame.app cho owner kiểm thử Camera thật.
- Bundle 2304 KiB trên disk; executable 1,854,704 bytes; DMG **1,190,450 bytes**.
- SHA-256 DMG: `d86b0c427ecceb75d184064e29d57c73700b925f8d00c13f3fd339c02b71e55b`.
- Chưa coi synthetic export/smoke là bằng chứng camera phần cứng, audio thực hoặc drift. Quy trình owner ở docs/MANUAL_ACCEPTANCE.md mục Screen + webcam mới.

## Bug Start Recording bị khóa — 2026-12-08
Owner đã chọn Display + Camera. Phép thử tắt Microphone làm Start sáng, xác định chính điều kiện microphone authorization (cached status khác authorized) đang khóa Start. Toggle mic On là setting mong muốn, chưa bảo đảm TCC đã grant. UI cũ giấu lý do trong Capture Mode phía trên vùng cuộn nhưng footer lại báo Ready.

Đã sửa RecordingSetup.swift + RecordingSetupTests.swift, AppModel.swift và TutoFrameApp.swift: policy issue chung cho footer/action; lý do persistent cạnh Start; Setup required thay Ready; Start idle bấm được để nhận hướng dẫn/Allow action nhưng backend vẫn gated đủ quyền/source/region/camera. Thêm trạng thái quyền mic và nút Allow/Privacy Settings, camera refresh khi quay lại app. Không tự ghi chỉ vì được cấp quyền. Camera/screen consent không bị bỏ qua.

`make test` sau sửa: 25 tests passed, có ba regression test tách thiếu Display, Camera permission/device, Mic permission, Selection region và sai source mode. Reviewer đọc policy/start/footer: không phát hiện P1/P2 hay consent bypass; không dùng review thay hardware test. Bản app đang chạy chưa được thay cho đến khi owner Quit theo BUILD_RELEASE.md; kết quả artifact mới sẽ được ghi ở mục sau.

## Webcam nổi bo tròn + dashboard — 2026-12-08
Owner xác nhận nút đã hoạt động và yêu cầu thấy mặt trực tiếp ở góc phải khi quay, bo tròn, UI chuyên nghiệp hơn.

Đã triển khai:
- CameraPreviewSource.swift: một boundary SDK cụ thể `@unchecked Sendable` cho handle immutable của native preview layer chưa gắn UI. CameraRecorder cấu hình layer/connection trước publish; chỉ MainActor attach/layout/detach; không lộ session hoặc gửi sample buffer. Reviewer đã đọc boundary và không phát hiện P1/P2 trong phạm vi được yêu cầu.
- CameraRecorder có preview connection video-only được nối/config trên actor; giữ capture/movie lifecycle off-main. PreviewSource được bỏ ngay sau khi session dừng, trước chờ writer/file validation.
- CameraPreviewController.swift: NSPanel borderless/nonactivating/floating, bo tròn, ảnh native aspect-fill và badge camera; không lấy focus khi chuyển app; kéo được vị trí preview. Export vẫn dùng corner snapshot đã chọn (drag chỉ đổi preview).
- AppModel monitor preview bằng token 250 ms, không update SwiftUI theo frame; hide khi camera dừng/completion/failed cleanup đã xác nhận; nếu capture còn chưa xác nhận dừng thì indicator/lifecycle vẫn active.
- WebcamShape/Circle/Rounded/Rectangle; optional shape key để manifest cũ đọc thành Rectangle. Camera gốc không crop/mirror phá hủy.
- WebcamVideoCompositor.swift: Core Image/Metal trực tiếp từ source/output pixel buffers trong callback AVFoundation; không queue frame của app, không CPU readback/CMSampleBuffer actor transfer. Mask/crop/mirror/shape trong MP4 parity bằng pixel tests.
- RecordingView.swift tách khỏi entrypoint, bố cục hai cột native và footer cố định, source mode/permissions/audio/camera/output/storage thật. Package.swift thêm TutoFrameAppTests.

Bằng chứng trước packaging: `make test` 30 tests passed, gồm 3 shape cases, 4 corner/mirror cases, video/audio/cancel/source integrity, native UI footer Mic denied không báo Ready, NSHostingView render ở 1000×780 sáng/tối. Đã đọc ảnh render layout; ảnh chỉ dùng UI fixture metadata, không có camera giả trong app và không mở capture trong test. Camera hardware live/LED/drag chưa được coi là pass.

Lỗi đã tìm/sửa thật: custom compositor ban đầu containsTweening=false làm output video-only bị cắt từ 2s còn 1.533s; validation chặn publish, tests fail. Đổi containsTweening=true vì compositor phụ thuộc camera active time range, tests đủ duration pass. Không sửa tolerance để qua test.

Các ghi chú cũ “chưa live preview/circle mask” được mục hiện tại thay thế. Chưa đánh dấu toàn bộ M3/M4 hoặc hardware acceptance hoàn tất. App đang chạy cần Stop/Quit trước khi thay bundle theo BUILD_RELEASE.md.

### Artifact webcam live/dashboard đã xác minh
- Thêm regression `liveBubbleHasVisibleRoundHostBeforeFirstFrame`: native preview layer không nối thiết bị/session không start; host có frame 240×240, radius 120 và mask trước frame đầu. Đã bảo đảm content layout được chạy trước orderFront, tránh host frame rỗng.
- `make release` cuối exit 0: **31 tests passed 1.389 s**, release compile 2.95 s; app codesign valid, DMG checksum VALID, mount read-only, verify app/Applications symlink/detach pass.
- Native launch smoke exit 0: finishedLaunching=true, on-screen windows=1, quit bình thường; `make run` exit 0 mở bản mới tại dist/TutoFrame.app. Không mở camera trong smoke.
- Bundle 2416 KiB trên disk; executable 1,968,688 bytes; DMG **1,301,754 bytes**.
- SHA-256 DMG: `a03c97e4d42de3d2dcbaef0de4cc1f32290f72bdf7c05bba635ddb63e708ddef`.
- Native UI ảnh render sáng/tối đã được xem để kiểm tra bố cục; test dùng metadata fixture, không dùng camera giả trong app. Live frame/LED/drag trên thiết bị thật vẫn cần owner.

## English/Việt, Help và GitHub delivery — 2026-12-08

### Thay đổi
- AppLocalization.swift + Resources/Vietnamese.json/Guide-en.md/Guide-vi.md: chọn ngôn ngữ persist, đổi ngay UI; canonical settings/status vẫn giữ English để không đổi schema/lifecycle. Tên thiết bị/path/lỗi framework gốc được giữ nguyên khi không có bản dịch.
- SupportViews.swift/TutoFrameApp.swift: Settings, Help offline native, About/version, menu kiểm tra cập nhật. UpdateController.swift + Core/Updates.swift: version so sánh số, chỉ chấp nhận URL GitHub đúng repository/tag/installer. Chỉ lấy metadata; không upload video. Auto-check mặc định tắt; updater hướng dẫn tải từ official release và thay app thủ công sau Quit, không tự cài đè bundle.
- build/verify scripts: inject version/build vào staged plist trước sign, copy SwiftPM bundle và InfoPlist.strings, diagnostic --verify-resources kiểm tra không fallback .build. release tạo SHA256SUMS và manifest version/build/hash từ app đã mount trong DMG.
- README có screenshot native fixture sáng/tối, CONTRIBUTING, USER_GUIDE, DELIVERY, issue/PR templates. Không dùng screenshot nội dung desktop/video riêng tư.
- site/: website responsive song ngữ, không dependency build/analytics/font từ ngoài; version.json ràng buộc installer. .github/workflows/: PR read-only; main push test/build/sign/DMG → tag/release preview immutable → Pages. Có chặn retry cũ rollback website.

### Bằng chứng hiện tại
- Swift tests mới được chạy RED trước các type AppVersion/AppLocalization tồn tại, sau triển khai **36 tests pass** (lần xác minh gần nhất 2.495s). Gồm version numerical ordering, reject URL lạ/draft, ngôn ngữ persist/unknown content, mặc định auto-update OFF và không gọi service khi busy.
- scripts/test-delivery.sh PASS: metadata, malformed version, app version mismatch, DMG checksum thay đổi, missing installer và bảo vệ source directory. Fixture text chỉ dùng kiểm thử generator, không giả là DMG build thật.
- scripts/test-publication.sh PASS với gh stub chỉ trong test: asset public immutable, tag khác SHA bị chặn, draft repair, retry version cũ không rollback Pages. Không gọi mutation GitHub thật trong tests này.
- bash -n, git diff --check và parse YAML bằng Ruby có sẵn PASS; không cài runtime.
- WebKit native render site local: 1200px và 390px, switch en→vi PASS, không overflow ngang; đã xem ảnh render desktop/mobile. Native dashboard/Settings/Help tiếng Việt đã render và xem; bản Help render đầu offscreen không lên nội dung, sửa background/visibility của test rồi xác minh ảnh thực.
- Debug app riêng dist/dev build/sign/verify PASS trước vòng diagnostic cuối. `make release` chạy tests PASS rồi bị guard exit73 vì owner đang chạy dist/TutoFrame.app; app/DMG release cũ được giữ nguyên. Đã yêu cầu owner Stop/Cmd+Q, tiếp tục kiểm tra độc lập.

### Pending và quyết định
- GitHub connector xác nhận repo public khanhpn/tuto_frame, default main, có quyền admin; GET releases trả [] (chưa có release). Chưa push/commit/phát hành public. Cần owner cho phép push concrete diff sau xác minh; AGENTS.md yêu cầu không push khi chưa có permission.
- Cần bật Settings → Pages → Source: GitHub Actions nếu chưa bật. Connector hiện có không hỗ trợ mutation Pages settings. Remote Actions/Pages deployment, update available end-to-end và notarization chưa được coi là pass.
- SECURITY.md ban đầu không network auto-update; yêu cầu owner mới cho phép cập nhật. Giữ offline mặc định, auto-check opt-in, chỉ metadata và manual installer replacement. Không thay đổi recording consent.
- Các gate M0–M6/phần cứng/editor/performance phía trước vẫn pending như đã ghi; không đánh dấu milestone hoàn tất vì thêm docs/workflow.

### Xác minh artifact riêng và review pipeline
- Review độc lập tìm hai P2: retry Pages cũ có thể rollback; metadata có thể gắn nhầm DMG. Đã sửa bằng guard highest numeric published version và manifest đọc version/build từ app trong DMG mount, gắn SHA-256 chính DMG. Regression tests PASS; public assets không bị thay.
- `./scripts/release.sh debug` exit0: **36 tests pass**, app arm64 minos15.0/sdk27.2 ký valid, diagnostic resource packaged PASS; DMG checksum VALID/mount readonly/verify app + Applications symlink/detach PASS. Artifact riêng `dist/dev/TutoFrame-arm64.dmg`; không thay app đang chạy tại dist/TutoFrame.app.
- Site mới `dist/dev/site` sinh từ chính DMG 0.2.0/build1 với hash kiểm tra khớp. Bản site cũ dist/site dùng 0.1.0 chỉ để render bố cục trước đó, không coi là site 0.2 đã phát hành.

- Bản debug DMG cuối sau đồng bộ nội dung Help cũng đã qua cùng pipeline 36 tests + mount/resource diagnostic. Relocated app copy tại đường dẫn có khoảng trắng chạy --verify-resources PASS và codesign verify PASS, không dùng fallback .build. Không chạy capture hoặc tự cấp quyền.
- Chưa thay dist/TutoFrame.app và DMG release vì câu hỏi Stop/Quit vẫn pending. Đã gửi yêu cầu riêng cho phép commit/push main để kích hoạt phát hành công khai; chưa coi im lặng là đồng ý. Website live/remote jobs vẫn pending.
- Artifact debug mới nhất: version0.2.0 build1, DMG **1,777,984 bytes**, SHA-256 `0d941c3c651b1a058aeb1e34d7dab8182ae11df66f84ffa863532917f1c128e6`; checksum PASS. Lần suite trong pipeline cuối: **36 tests pass 3.000s**. Metadata/site cuối sinh từ đúng artifact này. Đây là debug artifact, không báo nhầm là release chính đã cập nhật.

### App release 0.2.0 đã cập nhật — 2026-12-08

- Owner nhắc lại yêu cầu Anh/Việt, Help và cập nhật. Đã kiểm tra mã có đủ trong commit db1a2d3, chạy lại `make release` thực: exit0, **36 tests pass 1.801s**; release app arm64/minos15.0/sdk27.2 ký valid, resource diagnostic không fallback .build PASS; DMG verify/mount readonly/Applications symlink/detach PASS.
- Đã cập nhật thật `dist/TutoFrame.app` version **0.2.0**, build1 và `dist/TutoFrame-arm64.dmg` **1,404,881 bytes**; SHA256SUMS verify PASS. Guard không báo app đang chạy trong lần này; không cần thay bundle active.
- Native launch smoke exit0: finishedLaunching=true, on-screen windows=1, quit bình thường. `make run` exit0, đã mở bản chính mới cho owner. Không tự Start/cấp quyền/capture trong smoke.
- Menu TutoFrame → Settings… (Cmd+,): English/Tiếng Việt; Help → TutoFrame User Guide: tài liệu offline; TutoFrame → Check for Updates…: metadata GitHub và link release chính thức, auto-check mặc định OFF, thay installer vẫn thủ công sau Quit.
- Các ghi chú trước nói release chính chờ Quit đã được mục này thay thế. Không suy ra camera/audio/performance hoặc update-available remote end-to-end từ việc build/launch thành công; các kiểm thử đó vẫn pending.

## Thiết kế lại GitHub Pages — 2026-12-08

- Owner yêu cầu thiết kế chuyên nghiệp hơn. Đã thay site/index.html, guide.html, styles.css, language.js; thêm mark.svg. Nền sáng ấm/xanh forest, hero hai cột với screenshot app thật, showcase tối có chuyển Light/Dark, feature cards bất đối xứng, quy trình ba bước, privacy/storage, FAQ và download/version rõ ràng. Guide có mục lục sticky và anchors. Không claim editor/autozoom/performance đã có.
- Giữ English/Tiếng Việt, local preference, release/version/hash bindings và pipeline hiện có. Không thêm font/network dependency/analytics. Không thay app bundle hay media.
- scripts/test-site.swift + test-site.sh dùng WebKit/AppKit có sẵn: 2 pages × 6 widths (1440/1024/768/600/390/320) × 2 languages, overflow, ảnh/local links, version tokens, mobile menu, Escape/focus, appearance và FAQ state. Đã render/xem ảnh hero desktop/mobile, feature/showcase/FAQ/guide. Không suy ra screen-reader/touch trên thiết bị thật từ DOM tests.
- Kiểm thử tìm lỗi thực: feature image bị kéo giãn do height attribute; regression fail rồi sửa height:auto + explicit cover crop. Review độc lập tìm P2 menu mobile focus bỏ qua nav; regression fail rồi chuyển focus tới link đầu khi mở, Escape trả về nút. Suite cuối được ghi theo output thực, không sửa tolerance để che lỗi.
- Bản xem thử sinh tại dist/site từ app/DMG 0.2.0 hiện có; chưa push/deploy bản thiết kế mới. Giữ thay đổi status/changelog release trước đó. AGENTS.md yêu cầu permission trước push; remote deployment pending owner.
- Xác minh cuối: WebKit acceptance PASS cho đủ 24 tổ hợp trang/width/ngôn ngữ, delivery metadata regression PASS, bash syntax và git diff --check PASS. App tests không chạy lại vì không đổi app. PNG review ở $TMPDIR/tutoframe-pages-review, bản hero copy dist/pages-redesign-preview.png.

## Chẩn đoán GitHub hosted runner — 2026-12-08

- Run 48070993135 (publish #1, commit db1a2d3): API cho biết package created 13:31:02Z, completed/cancelled 13:46:02Z; runner_name rỗng, steps=[]; release/pages skipped. Chưa có evidence build/test code chạy hoặc fail trên CI.
- GitHub Docs hiện liệt kê macos-26 là runner arm64 hợp lệ; GitHub Status summary tại lúc kiểm tra báo Actions operational, không có active incident. Không đủ bằng chứng kết luận nguyên nhân nội bộ provisioning/capacity hay nhãn sai.
- Đã thử rerun failed jobs qua connector: GitHub trả 403 Resource not accessible by integration. Không có run mới được tạo qua thao tác này; owner cần Actions → run → Re-run failed jobs. Đây là quyền Actions của integration, không phải bằng chứng lỗi billing/quyền code của owner. Không sửa nhãn runner hoặc tuyên bố CI pass.

## Sửa lỗi SDK macos-26 trên GitHub Actions — 2026-12-08

- Lần chạy mới đã nhận runner và compile thật; lỗi ở DirectRecorder.swift:137 là thuộc tính mixesAudioWithMicrophone không được SDK runner khai báo. `#available(macOS27)` chỉ guard runtime, không ngăn Swift type-check tên thuộc tính dưới SDK26.
- Đã kiểm tra header SCRecordingOutput.h trong SDK27.2: thuộc tính introduced27, mặc định YES; header SDK26.5 không có thuộc tính. Tài liệu Apple xác nhận default true. Loại phép gán thừa; fresh config vẫn dùng mặc định native mixing. Không dùng compiler-version phỏng đoán hoặc runtime setter/KVC trong production.
- Tái hiện thật bằng swiftc + SDK26.5 có sẵn: exit1 với đúng lỗi “has no member mixesAudioWithMicrophone”. Không cài Xcode/SDK/compiler mới hoặc đổi xcode-select.
- `make test` sau sửa: **37 tests pass 1.856s**, gồm regression runtime default mixing trên OS27. Test dùng lookup getter chỉ trong tests để compile với SDK cũ; OS trước27 đánh dấu disabled, không giả là đã test getter không tồn tại.
- Build toàn app với SDK26.5 vào scratch /tmp đang được xác minh; remote Actions với source mới chưa chạy. Không thay bundle app đang mở, không tự capture hoặc đổi permission. Các gate audio thật/performance/SDK26 runtime vẫn pending.
- Xác minh cuối SDK26.5: full `swift build --build-system native --sdk …/MacOSX26.5.sdk --scratch-path /tmp/tutoframe-sdk26-compatibility --arch arm64 --product TutoFrame` **exit0, 42.52s**; Core/Media/App đều compile và link thành công. Đây là kết quả SDK26 thật, không chỉ một snippet probe. Còn warning upstream native build engine deprecated; không có compile error. `git diff --check` PASS. Chưa push; GitHub run của commit cũ không tự nhận sửa local.

## Đổi hosted runner theo yêu cầu owner — 2026-12-08

- Owner đồng ý thử macos-15 sau ảnh billing cho thấy compute/storage hiển thị chưa cạn. Đổi jobs.native trong ci.yml và jobs.package trong publish.yml từ macos-26 sang macos-15 ARM64. Đồng bộ docs/DELIVERY.md.
- Parse YAML bằng Ruby có sẵn và assertions runner mapping: PASS cả hai workflows; xác nhận release/pages vẫn ubuntu-latest. git diff --check PASS. Không đổi code app và không chạy lại suite app cho thay đổi YAML hai dòng.
- Không khẳng định macos-15 sẽ hết queue hoặc CI đã pass; runtime/compiler của hosted image cần run mới xác minh. Run đã queued giữ workflow từ commit cũ; cần push bản thay đổi rồi xem Requested labels: macos-15. Chưa commit/push hoặc hủy run từ lượt này.

## Runner macos-15: chọn đúng toolchain — 2026-12-08

- Đọc log owner: đã nhận runner; make release fail khi compile với /Applications/Xcode_16.4.app + SDK15.5. Các lỗi chính: actor async trả AVAssetTrack/SCShareableContent non-Sendable và CIContext thiếu Sendable annotation. Đây là lỗi compatibility toolchain/SDK, không phải queue/quota trong run này.
- Đối chiếu inventory chính thức actions/runner-images: macos-15 ARM64 default Xcode16.4 nhưng có sẵn Xcode26.3 (SDK26.2). Ghim DEVELOPER_DIR=/Applications/Xcode_26.3.app/Contents/Developer cho cả native PR và package release. Có guard directory tồn tại. Không cài Xcode, không xcode-select global, không xcodebuild, không đổi compiler máy owner.
- Preflight thêm probe actor loadTracks/SCShareableContent và yêu cầu CIContext Sendable trong Swift6. Probe đầu yêu cầu cả AVAssetTrack/SCShareableContent conform Sendable quá chặt, đã fail trên SDK27 thực; sửa thành kiểm tra đúng lời gọi/isolation app dùng. Không gán conformance không có hoặc thêm @unchecked Sendable/@preconcurrency production.
- make setup local PASS (Swift6.4.2/SDK27.2); make test **37 tests PASS 2.036s**. YAML assertions cả hai workflows PASS: runner macos-15, job-scoped toolchain26.3, missing-directory guard. bash syntax/git diff --check PASS. Kiểm tra thêm probe trên SDK26.5 có sẵn, kết quả được ghi sau completion.
- Exact hosted Xcode26.3/SDK26.2 compile/test/package còn pending run mới sau push; không coi test trên Swift6.4/SDK26.5 là bằng chứng exact CI compiler pass. Chưa commit/push trong lượt này. Source capture/lifecycle không đổi.
- Probe Swift6 với SDK26.5: compile và chạy exit0, “Native framework imports and Swift 6 SDK isolation compatibility verified”. Không capture, không đọc media của owner. Đã hoàn tất kiểm tra local; hosted run mới vẫn pending.

## SIGBUS trong test runner CI — 2026-12-09

- Đọc full log qua GitHub connector của run48090045106/job147872571552: hostmacOS15.8.2/Swift6.2.4/SDK26.2 preflight PASS; Core/Media/App và tests compile/link PASS17.20s. SwiftPM báo `Exited with unexpected signal code 10` trước khi có test summary cuối. Có warning AppleM2ScalerParavirtDriver và các test media/UI chạy đồng thời; không có crash backtrace trong log để quy kết chính xác encoder/GPU/AppKit/test cụ thể.
- Không coi các dòng test PASS riêng lẻ là cả suite pass. Không coi lỗi này do quota, compile hay Sendable nữa. Không thay code capture/encoder để né lỗi chưa rõ nguyên nhân.
- scripts/test.sh chạy lần lượt Core/Media/App qua các swift test process riêng, explicit --no-parallel; cùng các test hiện có, không bỏ assertion hay thêm skip CI. Ghi mỗi target một log và giữ cả lỗi swift/tee. Dừng ngay nếu target fail/crash; không phát hành partial output.
- Bật SWIFT_BACKTRACE=enable=yes,interactive=no trong hai native jobs; thêm collect-test-diagnostics.sh và upload artifact nếu failure. Chỉ copy TutoFramePackageTests*.ips/*.crash mới hơn run-start; không copy report app khác, raw media hay user input. Stale report copies trong generated dist bị xóa trước run mới; report gốc OS không bị xóa.
- Regression harness dùng CLI stubs chỉ kiểm thử process-driver: RED trước implementation (không isolate targets); GREEN sau sửa; review tìm P2 stale reports, test tái hiện FAIL rồi sửa cleanup có scope, harness PASS. Không coi stub output là native tests.
- Native `SWIFT_BACKTRACE=enable=yes,interactive=no make test` local **exit0**: Core21 PASS0.003s + Media10 PASS1.907s + App6 PASS2.360s = đủ **37 tests**. Logs xác nhận App test start/pass tuần tự; parameter cases vẫn giữ assertions. YAML diagnostics assertions, bash syntax/git diff --check PASS.
- Exact hosted SIGBUS root cause và kết quả run mới vẫn pending push/CI. Nếu còn crash, artifact test-diagnostics-<run_number> chứa target bị lỗi và crash report khi OS tạo. Chưa commit/push trong lượt này; không tuyên bố CI đã xanh chỉ từ local success.

## Thiết kế Pages và README theo Gemini Frontend Design — 2026-12-09
- Đổi `site/index.html`, `styles.css`, `guide.html`, `language.js`, `mark.svg`: hướng marine/cyan/silver; hero toàn chiều rộng, ảnh native, sơ đồ capture SVG gốc, nội dung về lưu trữ, hướng dẫn, FAQ và tải xuống. Header có bề mặt riêng khi cuộn; giữ reduced motion và focus bàn phím.
- `README.md`, `README.vi.md`, `docs/assets/readme-cover.svg`: cover đồng bộ, ảnh app thật có chú thích metadata test, hướng dẫn build/quay, tính năng hiện có và roadmap phân biệt rõ. Không dùng badge pass hoặc số liệu hiệu năng chưa đo.
- Generator `scripts/site.sh`: exit 0, tạo `dist/site` từ app/DMG đã xác minh, version 0.2.0 build 1; SHA-256 817cc74bc36e8277276dfbff9893c91dc1ce705f778bdd1cb2cc749627050d7c. Không rebuild/thay app đang dùng.
- `scripts/test-site.sh http://127.0.0.1:8765 /tmp/tutoframe-gemini-review`: WebKit native qua 2 trang × 6 chiều rộng × 2 ngôn ngữ; menu/focus/Escape, ảnh light/dark, FAQ, anchor, asset HTTP, token/version, không tràn ngang và tương phản chữ AA. Viewport mobile thật 390×844, desktop 1440×900. Ảnh kiểm tra nằm trong thư mục trên; đã xem opening và các phần phía dưới, sửa header trong suốt khi cuộn.
- `scripts/test-delivery.sh`: PASS kiểm tra metadata/version, asset thiếu và bảo vệ source. Link tài liệu và ảnh nội bộ hai README: PASS. Review độc lập không phát hiện P1/P2 trong phạm vi redesign.
- Chỉ kiểm tra website/tài liệu cho thay đổi này. Test camera/audio, nghiệm thu phần cứng và crash CI remote trước đó không được coi là đã sửa nhờ thay đổi giao diện. Chưa push/deploy bản thiết kế mới lên GitHub.

## CI hosted: bỏ nhóm encode/render theo yêu cầu owner — 2026-12-09
- Log mới cho thấy build thành công nhưng tiến trình test SIGSEGV (signal 11) tại `nativeSyntheticMoviePassesValidation`, kèm cảnh báo scaler paravirtual driver. Chưa có bằng chứng đủ để kết luận nguyên nhân gốc driver/encoder.
- Owner cho phép bỏ kiểm tra không cần thiết để bỏ chặn pipeline: `scripts/test.sh` thêm profile full/hosted, chỉ hosted thêm `--skip` với đúng 5 function encode/render trong Media target. Hai workflows đặt hosted rõ ràng. Không bỏ cả target, không `continue-on-error`, không thay production media, không biến failed thành pass. Release notes ghi rõ exclusion; BUILD_RELEASE/DELIVERY cập nhật ngoại lệ.
- Regression harness: trước thay đổi FAIL vì thiếu exclusion; sau thay đổi PASS process isolation, serialization, failure propagation, full không skip, hosted chỉ skip Media và profile sai fail closed. Harness dùng CLI stubs, không phải kết quả native.
- Native local `TUTOFRAME_TEST_PROFILE=hosted make test`: exit 0, Core 21 + Media 5 + App 6 = 32 tests PASS. Native local `make test`: exit 0, Core 21 + Media 10 + App 6 = 37 tests PASS; Media full 1.961s. Không rebuild/thay bundle đang dùng.
- Review độc lập không thấy P1/P2. GitHub remote run mới vẫn pending; thay đổi này không chứng nhận test encode/render trên runner hay nghiệm thu quay thật. Chưa push.

## Sửa gate Pages `should-deploy.sh` — 2026-12-09
- Root cause rõ từ log: GitHub CLI không cho kết hợp `--slurp` và `--jq`. Stub trước đây chỉ trả version, không kiểm tra cờ, nên không phát hiện lỗi này.
- Đổi sang `gh api --paginate --jq` xuất các version hợp lệ không phải draft; sort numeric ba thành phần trên toàn bộ các trang. Giữ `pipefail` để lỗi API không thành kết quả deploy thành công, từ chối danh sách trống và chống rollback release cũ.
- `scripts/test-publication.sh`: regression mới FAIL với script cũ do `--slurp`; sau sửa PASS immutable assets/tag/draft retry, rollback, version 0.2.9/0.2.100/0.10.1/1.0.0, empty result và API failure. Đây là CLI fixture, không phải deployment thực. `bash -n` và `git diff --check` PASS.
- Không thay app/media và không chạy lại native suite cho sửa script này. Chưa push hoặc xác nhận Pages remote.

## Tự dọn download của release cũ — 2026-12-09
- Owner yêu cầu xóa asset cũ khi deploy version mới. Triển khai `scripts/cleanup-release-assets.sh`, job cleanup trong publish workflow chỉ sau `pages.outputs.deployed == true`; quyền contents write chỉ ở cleanup job riêng. Job PR/release chạy harness trước packaging.
- Chỉ xóa ba asset do pipeline quản lý (DMG/SHA256SUMS/version.json) của published numeric versions cũ hơn. Giữ current/future, draft, tag, notes và custom assets. Xác nhận latest + đủ asset hiện tại; fetch toàn bộ kế hoạch trước mutation; lỗi không bị nuốt. Download lịch sử sẽ không còn, documented trong DELIVERY.
- `scripts/test-release-cleanup.sh`: PASS bằng CLI fixtures cho numeric ordering (0.2.9/0.2.100), current/future/custom bảo vệ, empty retry, stale version, payload thiếu và API lỗi trước xóa. `bash -n`/`git diff --check` PASS. Không phải remote integration; chưa push/chưa thực hiện xóa asset GitHub.

## Link download Pages theo release mới — 2026-12-09
- Cơ chế hiện có trong site.swift đã tạo download URL từ version release và thay toàn bộ token ở index/guide; workflow deploy Pages đó thành công trước khi job cleanup xóa payload cũ.
- Bổ sung regression thực thi generator hai lần vào cùng output, nâng 0.2.123 → 0.2.124 với app/delivery fixture khớp. Kiểm tra mọi installer href trên index/guide chỉ còn URL version mới, text version cũ biến mất và version.json đổi theo. `scripts/test-delivery.sh` exit 0; fixture kiểm tra generator, không phải build/release thực.
- Không cần thay HTML/JS hoặc thêm network update lúc tải trang. Chưa push/deploy remote.

## So sánh recorder và định vị lightweight — 2026-12-09
- User yêu cầu so sánh các phần mềm quay hiện có, nhấn mạnh light, dùng Gemini Frontend Design. Thêm lightweight editorial section và comparison table song ngữ vào site/index.html/styles.css, mục Compare trong nav; giữ hero không chia đôi, body 32/16/14 và màu marine/cyan/silver.
- Đã đối chiếu nguồn chính thức obsproject.com, screen.studio (không dùng screenstudio.dev là sản phẩm khác), loom.com/screen-recorder. Tập trung workflow: OBS scene/stream/mixer, Screen Studio zoom/editing, Loom link/feedback, TutoFrame native/local tutorial preview. Nêu rõ thiếu editor/auto zoom và chưa có benchmark CPU/RAM đối chiếu. README.md/README.vi.md và docs/COMPARISON.md đồng bộ, có nguồn/ngày kiểm tra/phương pháp đo.
- site.swift thay DOWNLOAD_SIZE theo metadata.bytes từ DMG đã xác minh, format decimal MB; không hardcode dung lượng. Artifact local 1.404.881 byte, 1.4 MB. Chú thích rõ download size không phải installed size hay RAM.
- Đã đọc Modern Web Guidance; không chạy npx tải package vì owner cấm cài công cụ/runtime. Dùng tài liệu MDN table accessibility làm đối chiếu: caption, scope col/row, role tường minh khi mobile đổi display, nhãn mobile song ngữ. Không cài thêm dependency.
- `scripts/site.sh`: exit 0, dist/site từ app/DMG local 0.2.0 build1. `scripts/test-site.sh http://127.0.0.1:8765 /tmp/tutoframe-comparison-review`: PASS hai trang × sáu chiều rộng × hai ngôn ngữ, assets HTTP, tương phản AA, menu/focus, không overflow; thêm snapshot lightweight/compare desktop 1440×900/mobile390×844. Đã xem hero, section mới và sửa bảng mobile để tên TutoFrame không vỡ dòng.
- `scripts/test-delivery.sh`: PASS, gồm version upgrade/link/checksum/source protection và metadata bytes khớp artifact, token size đã thay. Link Markdown nội bộ và git diff checks được kiểm tra. Review độc lập không có P1/P2. Không chạy native suite vì không đổi app; không đo hiệu năng runtime, không claim artifact local là release remote. Chưa push/deploy.

## Finalization camera và hướng dẫn Recording — 2026-12-09
- Ảnh owner: Finalization failed/Recording Stopped. Chỉ đọc metadata chẩn đoán phiên đã chỉ định (không đọc/xuất nội dung video): manifest failed, error Recording Stopped, screen đã finalized, camera chưa finalized. Phiên cũ không bị sửa/xóa.
- Phát hiện hai vấn đề trong CameraRecorder: stopRunning ngay sau stopRecording trước delegate didFinish; delegate loại bỏ NSError userInfo và coi mọi error là fatal. Đối chiếu SDK AVCaptureFileOutput.h và tài liệu Apple AVFoundation: chờ drain file, kiểm tra AVErrorRecordingSuccessfullyFinishedKey.
- Sửa chờ callback trước teardown, defer cleanup khi lỗi/timeout; chỉ AVFoundation success flag true cho tiếp tục validation media thực. Kết thúc bất ngờ vẫn là lỗi. Giữ domain/code cho failure; ScreenCameraRecorder ghi rõ nhánh Screen/Camera. Không bỏ validator, không tự ghi đè nguồn.
- RecordingHelp.swift/RecordingView/Vietnamese.json: tooltip codec/FPS/countdown/output/system audio/mic/cursor/corner; native DisclosureGroup đọc giải thích không cần hover; thêm accessibility hints và Help offline song ngữ. Footer lỗi không cắt message và không dùng chấm teal Ready.
- Regression trước sửa FAIL do chưa có classification helper; sau sửa `make test` PASS Core21 + Media11 + App7 =39 tests, có kiểm tra nil/native playable/native failed/unknown/foreign error và bản dịch help. Native UI fixture render đã xem ở /tmp/tutoframe-dashboard-light.png; không dùng camera/desktop riêng tư.
- Review độc lập không P1/P2; chưa kiểm chứng thứ tự stop trên camera thật. Owner cần kiểm thử mục Camera finalization regression trong MANUAL_ACCEPTANCE; không tuyên bố mọi Finalization failed đã hết.
- `make release` bản cuối exit0: full39 tests PASS, dist/TutoFrame.app ký ad-hoc valid on disk/designated requirement; minOS15/SDK27.2; guides/localization đóng gói PASS. DMG verify/mount read-only/app trong mount/detach PASS, dist/TutoFrame-arm64.dmg SHA-256 a605628300ac8ea70869117a1f2caa6283ef238a18812b9fed7d5c81f0942992. Đã kiểm tra guide mới có trong bundle. Check native xác nhận bundle đích không chạy trước khi thay; không tự mở camera hoặc thay TCC. Chưa push.

## Updater và bảng so sánh được giữ trong dòng 0.3 — 2026-12-10
- UpdatePackage/UpdateBundle, UpdateDownload/UpdateController, TutoFrameUpdater target, build/verify helper đã triển khai: tải streamed 64 KiB, byte progress throttled, SHA-256/size, HTTPS/CDN allowlist, DMG read-only, bundle/version/minOS/arm64/signature; helper chờ app thoát, backup/restore và relaunch. Không quyền quản trị, không cài runtime/package, không thay TCC/quarantine. Xem docs/UPDATING.md.
- Kiểm thử public installer v0.2.9 thật trong thư mục tạm PASS: tải/size/hash/mount/verify/staging, không cài hoặc chạy bản tải về. Native helper fixture PASS bàn giao/chờ thoát/thay app/backup/mở lại; test không chạm app/video owner. Đã sửa các lỗi readiness alias /var vs /private/var, Quit trong lúc download và orphan helper từ review.
- Bảng so sánh đã có giá/download/installed footprint/CPU-RAM/startup/export/output. Download metadata chính thức ngày9/12: OBS33.0.3 arm64 209,590,030byte; Screen Studio4.2.1-5116 AppleSilicon665,848,767byte; Loom Mac DMG54,120,690byte (không công bố variant/version). Tuto size lấy động từ artifact; không so tốc độ/CPU/output size khi chưa đo matched workload. Nguồn/caveat trong docs/COMPARISON.md.

## Native quality, pause, menu bar và UI — 2026-12-10
- Xác nhận nguyên nhân giảm nét trong geometry cũ: Retina3024×1964 bị fit1662×1080. Mặc định mới Native/Retina giữ3024×1964 (giới hạn7680×4320, không upscale), tùy chọn4K/1080p. Settings decode có version để upgrade cap legacy chưa từng chọn, giữ lựa chọn explicit mới. SCStream best/BGRA/scalesToFit=false, API đối chiếu SDK.
- PausableRecorder bọc segment ScreenCameraRecorder, dừng cả screen/audio/camera để pause; Resume tạo đoạn đồng bộ mới, NativeSegmentJoiner ghép MP4 passthrough, giữ transform/audio và nguồn. Schema2 manifest tổng hợp cùng media/segment-N; mỗi phiên webcam giữ manifest nguồn riêng. Không giả pause bằng UI hoặc giữ đoạn đen vào timeline.
- Đã sửa các vấn đề từ review: báo exporting trong pause/cancel; clear failed resume khi native cleanup confirmed; reconcile actual capture khi journal lỗi; giữ CancellationError/source classification; lỗi Stop còn capture phải tạo native Stop mới khi retry, có UUID chống xóa task của command mới.
- UI theo Gemini native utility: nguồn→quality, audio/webcam riêng, footer cố định thư mục lưu và controls; REC+duration đỏ, paused cam, Pause/Resume/Stop trong menu bar. Nút tắt/thông báo phản ánh trạng thái thật. Tooltip/DisclosureGroup song ngữ giữ lại. Native fixture renders đã xem light/dark/Vi và recording/paused920×660; hai khóa dịch mới đã merge.
- `make test` cuối trước packaging exit0: Core26, Media21, App12 listed tests (public-network opt-in skipped). Có tests pixel trước/sau camera range, màn xoay, nối4giây red/blue+audio phủ boundary2giây, source bytes unchanged, pause/resume/stop/journal/resume-failure/cancellation và RetryStop. Test fixtures không phải kết quả quay phần cứng thật. Review cuối không còn blocker đã biết trong nhánh pause.
- Lỗi đen: không có clip/path mới để kiểm tra; metadata glob ở Desktop/Movies không tìm được phiên thích hợp. Owner trả lời chưa kiểm tra raw track; đã hỏi đường dẫn để phân biệt raw vs merged. Regression tổng hợp đều pass, không sửa compositor theo phỏng đoán hoặc coi incident đã hết. Pending quy trình trong MANUAL_ACCEPTANCE.
- VERSION tăng0.3.0 để dòng có updater/pause mới không tự coi các preview0.2.x cũ là nâng cấp. Chưa push/đánh dấu M0–M6 hoàn tất; nghiệm thu hardware/performance/black incident vẫn pending.
- Packaging cuối `make release` exit0, v0.3.0 build1: 58 tests thực thi đạt và 1 public-network opt-in skipped (Core26/Media21/App12 listed). App/helper codesign deep/strict PASS; resource verification PASS; DMG verify/mount read-only/verify app trong DMG/detach PASS. SHA-256 DMG 1d48b4be30e8087b464bdc1bc1d876f2f730ca90e02ad0773ebd82d0ef790d59. Bundle trước được kiểm tra không chạy trước publication.
- `scripts/site.sh` exit0 tạo dist/site0.3.0: DMG1,688,922byte (~1.7MB), app bundle logical files3,772,177byte (~3.8MB), không phải RAM/allocated disk. `test-delivery.sh` PASS version/link upgrade, metadata/bytes/checksum và source protection. WebKit localhost PASS2trang×6chiềurộng×2ngônngữ; đã xem bảng so sánh actual1.7/3.8MB. Source UI images thay bằng native fixtures mới, không có desktop/camera riêng tư.
- App compile với SDK26.5 có sẵn PASS (71.81s), không đổi selectedtoolchain/càiXcode; đây chỉ là compilation, không phải runtime OS15 hay remoteCI pass.

## 0.3.12 — sửa updater mở lại bản cũ — 2026-12-10
- Tái hiện helper nhúng trong bundle bị macOS nhận cùng app identity, khiến guard tính chính helper là instance còn chạy và dừng trước bước thay app. Loại helper/parent PID khỏi guard.
- Upgrade và recovery yêu cầu instance mới đúng đường dẫn; kiểm tra PID/path sau relaunch.
- Native fixture nay nhúng/ký helper như production: trước sửa FAIL, sau sửa PASS wait/replace/backup/relaunch. `make release` exit 0; Core 26, Media 21, App 12 trường hợp (1 opt-in network skipped), ký app/helper và DMG verify/mount PASS.
- Bản đang cài /Applications là 0.2.10; cần Quit và cài bản sửa một lần vì helper cũ không tự sửa được. Chưa thay bundle đang chạy, chưa push/publish remote.

Artifact: `dist/TutoFrame-arm64.dmg`, SHA-256 `4254d7fbd6956963c28efa09fd8914f5b45114aaedbed17a08a11fb5eca0349c`.

### Cài bản sửa updater — 2026-12-10
Owner xác nhận Quit. Kiểm tra NSRunningApplication không còn TutoFrame trước cài; copy staging cùng volume, verify codesign/version, recheck idle rồi rename có backup. Đã cài `/Applications/TutoFrame.app` 0.3.12 build 1, mở lại exit 0; NSRunningApplication xác nhận PID 84151 đúng đường dẫn/version. Backup bản cũ: `/Applications/.TutoFrame-backup-512039BA-B2D4-41F1-A6EB-47416953C045.app`. Không sửa recordings/preferences/TCC; không push hay publish remote. Nâng cấp qua mạng tới một release mới hơn vẫn chờ release tiếp theo; embedded helper native fixture đã PASS.
