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
