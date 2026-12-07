# TutoFrame 0.1.0 — preview phát triển

Tác giả: KhanhPham. Cập nhật 2026-12-08. Swift/SwiftUI/AppKit native, arm64, không dependency ngoài hay dịch vụ cloud.

## Có trong bản này
- Make build/run/test/release, app ký ad-hoc local, DMG verify và mount test.
- Full Screen, Window, Selection với consent explicit, nguồn thật, mic/system audio, countdown, Stop, validate/save/play/reveal.
- Screen + webcam: chọn camera, camera MOV video-only độc lập, màn hình/audio MP4 riêng, timestamp native và manifest schema 1 local.
- Overlay hình chữ nhật ở bốn góc, kích thước 15–40%, mirror; ghép MP4 sau Stop, giữ audio, có tiến độ/hủy và Source Tracks. Hai nguồn giữ nguyên khi ghép lỗi/hủy.
- 22 tests đạt, gồm native export/pixel/audio/corner/mirror/source integrity/cancellation/path validation; app launch smoke và DMG đã xác minh.

## Cần nghiệm thu và chưa có
- Camera thật/permission/LED/disconnect/lip-sync và ghi dài hạn/performance chưa được đo; xem docs/MANUAL_ACCEPTANCE.md.
- Camera sync cần macOS 15.2+ cho native startPTS. Screen-only vẫn deployment target macOS 15; minimum-OS runtime chưa có máy để xác minh.
- Overlay được tạo sau Stop, chưa live webcam preview/floating camera bubble/circle mask hoặc editor chỉnh camera sau quay.
- Chưa controlled bitrate/hardware telemetry/pause, độc lập toàn bộ audio tracks, cursor effects, auto zoom, full editor/library/segmented recovery/subtitles. Chưa hoàn tất M0–M6.
- Camera slice được owner ưu tiên triển khai sớm; không tự coi các gate trước đã đạt.
- Chữ ký ad-hoc không phải Developer ID/notarization. Chưa clean-Mac/public-distribution acceptance.
