# Changelog

## 0.1.0 — preview phát triển — 2026-12-08
- Khởi tạo SwiftPM native, Swift 6 strict mode, macOS 15+ arm64, không dependency ngoài.
- Thêm `make setup/build/run/dev/test/release/clean`, build staging, icon, ký ad-hoc, verify bundle và DMG mount read-only.
- Thêm workaround CLT 6.4.2 bằng SwiftPM native và Testing framework/plugin có sẵn; không yêu cầu Xcode.
- Thêm settings/source/capability/lifecycle/coordinator; từ chối double start và stale callbacks, xử lý Stop trong Starting.
- Thêm ScreenCaptureKit direct backend và native source/region picker, HEVC/H.264 theo capability, MP4 SDR, mic/system audio, countdown/cancel/stop, menu indicator, save/play/reveal.
- Thêm filesystem/validator DI, output validation trước move, no-overwrite, giữ staging khi lỗi, callback timeout, kiểm tra disk/source.
- Thêm 14 tests, gồm AVAssetWriter/AVURLAsset integration với video tổng hợp và kiểm tra corrupt media/source integrity.
- **Chưa nghiệm thu M1**: quyền, video/audio quay thật, long recording và performance cần owner. M2–M6 chưa triển khai; không tuyên bố studio hoàn thiện.
- Sau code review: sửa race Start/Stop, chỉ báo Saved khi output hoàn tất, giữ cleanupRequired/indicator khi Stop chưa được xác nhận, chặn telemetry cũ và recheck bundle đang chạy ngay trước publication.

## Sửa UX chọn nguồn — 2026-12-08
- Tách Full Screen, Window và Selection thành ba chế độ rõ ràng, lọc source đúng loại.
- Tự refresh quyền/nguồn khi mở app hoặc quay lại từ System Settings nếu chưa có source; không tự chọn nguồn hay bắt đầu quay.
- Hiển thị lý do Start bị khóa và trạng thái đang tải; Selection yêu cầu vùng đã xác nhận, Full Screen bỏ crop cũ.
- Khóa đổi source/mode khi overlay chọn vùng mở, kiểm tra lại display identity trước khi nhận kết quả.
- Webcam được ghi rõ chưa triển khai, không có toggle giả. Chưa có thay đổi camera/overlay/export.

## Screen + webcam — 2026-12-08
- Thêm camera recorder AVFoundation actor, native file delegate, timestamp startPTS chuyển từ synchronizationClock sang host clock; camera chỉ mở sau Start và permission explicit.
- Quay camera video-only ra file MOV riêng, màn hình/audio ra file riêng; không nối audio port của webcam.
- Thêm overlay bốn góc, kích thước 15–40%, mirror; ghép native MP4 sau Stop, giữ source, có tiến độ/hủy và Source Tracks.
- Thêm session manifest schema 1 atomic, relative paths, reject traversal/symlink/schema lạ và không overwrite.
- Thêm kiểm thử export/pixel/audio/mirror/corners/cancel/source integrity; tổng 22 tests đạt trước build đóng gói.
- Theo yêu cầu owner, ưu tiên camera slice trước khi các gate toàn bộ M1/M2 hoàn tất. Không đánh dấu M3/M4 toàn bộ là xong. Camera thật/sync dài hạn còn pending; chưa có live camera preview hay editor camera.

## Sửa Start bị khóa do Microphone — 2026-12-08
- Owner xác nhận tắt Microphone thì Start sáng: gate microphone authorization đang chặn, không phải chưa chọn Display/Camera.
- Tách RecordingSetup policy có semantic issue; hiển thị lý do ở footer ngoài vùng cuộn và dùng Setup required thay Ready khi thiếu điều kiện.
- Start idle cho phép bấm để xem preflight alert; không gọi backend khi thiếu quyền/source/region/camera. Chỉ khóa tạm khi loading/chọn vùng.
- Hiển thị Microphone access (Allowed/Not requested/Denied/Restricted), Allow Microphone và Privacy Settings; alert Start có hành động Allow trực tiếp. Không tự ghi sau khi grant.
- Thêm ba test source/camera/mic/region; tổng 25 tests đạt trước packaging.

## Webcam live bo tròn và dashboard native — 2026-12-08
- Thêm AVCaptureVideoPreviewLayer và NSPanel nổi không chiếm focus: live camera ở góc phải khi quay, kéo được preview, ẩn khi camera dừng; không đưa preview lặp vào source màn hình.
- Thêm Circle (mặc định mới), Rounded, Rectangle cho cả preview và export; giữ camera source nguyên vẹn và đọc được settings cũ thiếu shape.
- Thêm Core Image/Metal custom video compositor, mask GPU và pixel tests. Sửa containsTweening để giữ đủ đoạn cuối frame tĩnh; không nới output validation để giấu lỗi.
- Sắp lại UI hai cột native: Capture/Audio, Webcam/Recording/Save; footer trạng thái/quyền/Start/Stop cố định; controls gọn và switch căn phải.
- Thêm app-level Swift Testing target, regression footer quyền mic và native NSHostingView render sáng/tối. Tổng 30 tests đạt trước đóng gói.
- Live camera/LED/drag/teardown vẫn cần owner test phần cứng; không tự mở camera trong tests/smoke.
- Đóng gói cuối: 31 tests pass, signed app + DMG verify/mount pass; kiểm thử host preview có frame/mask trước frame đầu và native launch pass. Camera thật vẫn chờ owner xác nhận.

## 0.2.0 — Language, Help and delivery foundation (2026-12-08)

- Added persistent English/Vietnamese UI selection, translated recording setup/status controls, native camera/region guidance, and localized permission purpose strings.
- Added native Settings, offline bilingual Help and explicit GitHub release checks. Automatic checks are opt-in and start only while idle; update UI opens the validated official release page for manual installer replacement.
- Replaced the specification-kit README with illustrated product/developer documentation; added CONTRIBUTING, bilingual usage guide, issue/PR templates and delivery operations.
- Added a dependency-free responsive bilingual Pages site with real native dashboard fixture screenshots and version/checksum metadata.
- Added read-only PR validation and main-branch native package → immutable tag/draft-to-preview release → matching Pages deployment workflows. Versions derive from VERSION and workflow run number; no recursive version commits.
- Bound website metadata to the version/build and SHA-256 recorded after validating the mounted DMG. Added retry/tag/immutable-asset and stale Pages rollback guards.
- Added SwiftPM resource bundling and packaged/relocated resource diagnostics. No additional toolchain or application runtime installed.
- Hardware recording and distribution acceptance remain pending; CI previews are ad-hoc signed, not notarized. Remote workflow execution is not claimed until it actually runs.

### Local release validation — 2026-12-08

- Built and opened the main 0.2.0 release app with bilingual Settings, offline Help and update checks. `make release` passed 36 tests, app signing/resource checks and real DMG verification/mount checks. Native launch smoke passed; downloaded-update and real device acceptance remain pending.

### GitHub Pages visual redesign — 2026-12-08

- Rebuilt the bilingual landing page with a warm light/forest palette, product-led split hero, framed native app screenshots, asymmetric feature cards, dark/light preview, privacy/storage panel, FAQ and version-bound downloads.
- Restyled the guide with a sticky contents sidebar and working topic anchors; added language, offline Help and update usage instructions.
- Added responsive mobile navigation with keyboard focus/Escape handling, local appearance switching, SVG brand mark, reduced-motion support and no external fonts or runtime dependencies.
- Added native WebKit acceptance checks across two pages, six viewport widths and both languages. Found/fixed stretched feature imagery and mobile keyboard focus with regression checks; download metadata pipeline remains intact.

### Fix GitHub runner SDK compatibility — 2026-12-08

- Removed a redundant assignment to the macOS 27-only `SCRecordingOutputConfiguration.mixesAudioWithMicrophone` property. Apple defaults it to true, so a fresh configuration retains native mixing while compiling against SDK 26.
- Added a runtime-guarded native default-value regression that does not statically reference the newer SDK property. No compiler-version guesses, KVC production workaround or additional toolchain is required.

### Try macOS 15 hosted runners — 2026-12-08

- Switched native PR validation and release packaging jobs from `macos-26` to the standard ARM64 `macos-15` runner after repeated provisioning queues. Ubuntu release/Pages jobs, permissions and publication gates are unchanged. Runner availability and the hosted macOS 15 execution remain unverified until a new run starts.

### Pin the hosted Apple toolchain — 2026-12-08

- Kept macos-15 ARM64 while selecting its preinstalled Xcode 26.3 command-line developer directory for native PR and release jobs. The image's default Xcode 16.4 / SDK 15.5 caused strict-concurrency import errors.
- Added an explicit missing-toolchain failure without installation and a Swift 6 SDK isolation probe to preflight. Production concurrency checks are not weakened and no SDK classes gain unchecked Sendable conformance.

### Diagnose native CI test crashes — 2026-12-09

- Confirmed the hosted build compiles successfully but its test process exits with SIGBUS (signal 10); this is not a failed test assertion or the earlier SDK error.
- Run all three current test targets in separate serial processes, keeping every test assertion. Preserve native/tee failure codes and stop release on any failed target.
- Enable noninteractive Swift backtraces on CI and upload target logs plus only this run's TutoFramePackageTests crash reports on failure. Remove stale diagnostic copies before a new run; original OS reports remain untouched.
- Added CLI-stub regression checks for target coverage, failure propagation, logging and stale reports. The exact hosted SIGBUS cause remains pending a native crash report; local success is not claimed as a remote fix.

## Pages và README: nhận diện mới — 2026-12-09
- Thiết kế lại landing và trang hướng dẫn theo Gemini Frontend Design: nền mực xanh, accent cyan, bề mặt bạc, tiêu đề toàn chiều rộng, ảnh app native thật và các phần nội dung thoáng.
- Đồng bộ logo SVG và cover README; thêm README tiếng Việt riêng, ảnh light/dark theo theme GitHub và đường dẫn tài liệu rõ ràng.
- Giữ chức năng song ngữ, menu bàn phím/mobile, chuyển ảnh sáng/tối, FAQ, version và checksum release; không thêm analytics, font từ xa hay dependency.
- Mở rộng WebKit acceptance cho HTTP localhost, viewport mobile 390×844, kiểm tra tương phản chữ AA và ba cỡ chữ phần nội dung. Không thay đổi ứng dụng hay tuyên bố hoàn tất milestone pending.

## CI: tách test encode/render khỏi hosted VM — 2026-12-09
- Theo yêu cầu owner sau crash SIGSEGV ở `nativeSyntheticMoviePassesValidation`, CI dùng profile `hosted` và bỏ đúng 5 function test encode/render video native (kể cả parameter cases).
- `make test` local giữ full suite; không thay đổi recorder/encoder production. Test logic, storage, media hỏng, App/Core và kiểm tra app/DMG vẫn bắt buộc. Log/release notes công khai phần bị bỏ qua.
- Local: profile hosted 32 tests PASS, mặc định full 37 tests PASS; chưa xác nhận lại trên GitHub runner.

## Sửa GitHub CLI tại gate deploy Pages — 2026-12-09
- Bỏ tổ hợp `gh api --slurp --jq` không được hỗ trợ; dùng `--paginate --jq` lấy version trên từng trang, rồi sắp xếp số trên toàn bộ kết quả.
- Giữ chống rollback khi retry release cũ; bỏ draft/tag không hợp lệ, bao gồm preview đã publish. API lỗi hoặc không có version vẫn chặn deploy.
- Regression fixture tái hiện lỗi cờ CLI trước sửa; sau sửa PASS kiểm tra pagination, thứ tự version số và API failure. Chưa xác nhận deployment remote mới.

## Dọn asset release cũ sau deploy — 2026-12-09
- Theo yêu cầu owner, thêm job cleanup sau Pages thành công, xóa DMG/checksum/version metadata của các release version cũ hơn.
- Giữ asset bản mới nhất, release/tag/notes lịch sử, draft và asset ngoài danh sách của TutoFrame. Recheck latest và payload mới; lỗi API lúc lập kế hoạch chặn xóa.
- CLI fixture PASS phạm vi xóa, giữ bản hiện tại/mới hơn, payload thiếu, stale run và API failure. Chưa xóa asset remote hay push cấu hình.

## Kiểm tra link tải khi nâng version Pages — 2026-12-09
- Xác nhận generator đã thay DOWNLOAD_URL cho mọi nút tải trên landing và guide theo version release mới, đồng bộ version.json.
- Thêm regression tạo 0.2.123 rồi nâng cùng output lên 0.2.124, kiểm tra không còn link/version cũ; test delivery PASS. Pages mới deploy trước cleanup asset cũ.

## So sánh công cụ và nhấn mạnh gọn nhẹ — 2026-12-09
- Thêm phần lightweight và bảng so sánh TutoFrame/OBS Studio/Screen Studio/Loom trên Pages, có nguồn chính thức và ngày kiểm tra; đồng bộ README Anh–Việt và tài liệu COMPARISON.
- Nhấn mạnh native, không runtime trình duyệt/package Swift ngoài, không tài khoản/upload và pipeline ghi đĩa có queue giới hạn. Không tuyên bố ít CPU/RAM hơn đối thủ khi chưa benchmark.
- Hiển thị dung lượng DMG lấy động từ artifact từng release; bản local hiện tại 1.404.881 byte, hiển thị 1.4 MB. Phân biệt dung lượng tải với cài đặt/RAM.
- Kiểm tra WebKit desktop/mobile, sửa bảng mobile xếp dọc vẫn giữ semantics và ngôn ngữ. Test delivery/version/dung lượng động PASS; không thay ứng dụng native.

## Sửa dừng webcam và giải thích thông số quay — 2026-12-09
- Sửa thứ tự dừng camera: chờ delegate ghi xong file trước khi teardown session; vẫn teardown khi lỗi/timeout.
- Xử lý cờ AVErrorRecordingSuccessfullyFinishedKey của AVFoundation: file được native đánh dấu hoàn tất vẫn phải qua validator trước publication; lỗi thật/không rõ và camera dừng bất ngờ vẫn thất bại, giữ nguồn.
- Giữ domain/code lỗi camera và nhãn Camera/Screen trong chẩn đoán; thông báo footer không cắt ở ba dòng, trạng thái lỗi dùng màu cảnh báo.
- Thêm tooltip Anh–Việt cho Codec/FPS/Countdown/output/audio/cursor/position và mục mở rộng Giải thích thông số quay; cập nhật Help offline.
- Regression classification và localization cùng full native suite 39 tests PASS. Quay webcam thật sau bản sửa vẫn chờ owner xác nhận; không coi lỗi runtime đã được nghiệm thu chỉ từ tests.

## 0.3.0 — local development preview — 2026-12-10
- Native/Retina trở thành mặc định, thêm lựa chọn 4K/1080p; nâng settings 1080p cũ chưa có lựa chọn độ phân giải, giữ lựa chọn mới khi lưu. Không upscale; ScreenCaptureKit dùng best capture resolution và BGRA.
- Thêm Pause/Resume thực bằng đoạn ghi đồng bộ: dừng màn hình/mic/camera, tiếp tục vào đoạn mới, nối MP4 passthrough không chèn thời gian pause; giữ nguồn và manifest segmented schema 2. Xử lý lỗi resume/journal/cancel và Retry Stop chưa xác nhận.
- Menu bar có REC đỏ/thời gian, trạng thái tạm dừng màu cam, Pause/Resume/Stop; thiết kế lại UI native ưu tiên nguồn và chất lượng, thư mục lưu luôn thấy, tooltip Anh–Việt.
- Giữ updater native có byte progress, checksum/DMG/bundle verification, helper có backup/rollback và mở lại; bảng so sánh theo giá/size/load/speed/output, dùng số liệu download có nguồn chính thức, không dựng benchmark CPU/RAM.
- Đã chạy native regression về pixel, rotation, camera timeline, nối video/audio, lifecycle/failure và UI fixture. Lỗi video đen owner báo chưa có file để tái hiện; không tuyên bố đã sửa chỉ từ test tổng hợp. Quay/pause/menu bar thật cần nghiệm thu owner.

## 0.3.12 — sửa updater mở lại bản cũ — 2026-12-10
- Tái hiện helper nhúng trong bundle bị macOS nhận cùng app identity, khiến guard tính chính helper là instance còn chạy và dừng trước bước thay app. Loại helper/parent PID khỏi guard.
- Upgrade và recovery yêu cầu instance mới đúng đường dẫn; kiểm tra PID/path sau relaunch.
- Native fixture nay nhúng/ký helper như production: trước sửa FAIL, sau sửa PASS wait/replace/backup/relaunch. `make release` exit 0; Core 26, Media 21, App 12 trường hợp (1 opt-in network skipped), ký app/helper và DMG verify/mount PASS.
- Bản đang cài /Applications là 0.2.10; cần Quit và cài bản sửa một lần vì helper cũ không tự sửa được. Chưa thay bundle đang chạy, chưa push/publish remote.

- 2026-12-10: Sau xác nhận owner, cài và mở bản sửa 0.3.12 tại /Applications; xác nhận process/version thực, giữ backup 0.2.10.
