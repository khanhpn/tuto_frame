# TutoFrame — preview phát triển

Tác giả: KhanhPham. Native Swift/SwiftUI/AppKit, arm64, không dependency ngoài hay cloud recording. Cập nhật 2026-12-08.

## Có trong bản này
- make build/run/test/release; app ad-hoc signed và DMG local được verify/mount test.
- Full Screen/Window/Selection, nguồn native, mic/system audio, countdown, Stop, validate trước save/play/reveal.
- Screen + camera MOV độc lập, manifest local; MP4 overlay sau Stop, tiến độ/hủy, Sources để giữ video gốc.
- Webcam live native trong bubble nổi không lấy focus, mặc định Circle ở góc dưới phải. Shape Circle/Rounded/Rectangle, size/mirror/corner thật trong cả preview và export.
- Dashboard native hai cột, source/audio/webcam/output/storage rõ ràng, footer trạng thái/quyền mic/Start/Stop cố định.
- GPU Core Image compositor không gửi buffer qua actor hoặc đọc pixel CPU cho preview/export. Kiểm thử pixel shapes/mirror/corners/audio, cancellation, source integrity, duration video tĩnh; app-level native UI tests sáng/tối và geometry bubble.

## Cần owner nghiệm thu
Camera hình thật/LED/disconnect/drag/teardown/clock drift và recording 1/10/30 phút chưa được coi là pass chỉ từ tests. Xem docs/MANUAL_ACCEPTANCE.md. Drag chỉ đổi vị trí preview; export dùng position snapshot lúc Start, chưa keyframe chỉnh vị trí trong lúc quay.

Webcam native timestamp sync cần macOS 15.2+; screen-only target macOS 15, minimum-OS runtime chưa có máy để xác minh. Chưa full editor/auto zoom/annotations/segmented recovery/global hotkey/controlled bitrate/pause/offline subtitles; chưa hoàn tất M0–M6. Các slice ưu tiên mới không thay thế gate trước.

Chữ ký ad-hoc không phải Developer ID/notarization. Chưa public-distribution/clean-Mac acceptance. CPU/RAM/2h endurance/hardware encoding chưa được xác minh bằng test video tổng hợp.

## 0.2 preview additions

English/Tiếng Việt UI selection, native Settings and offline Help; optional/manual GitHub update metadata checks with explicit official-release opening. Installer replacement remains manual after Quit. Illustrated README, CONTRIBUTING, bilingual user guide, a static Pages site and automatic main-branch preview release workflows are included. Public CI previews remain ad-hoc signed and not notarized; hardware/media/performance acceptance above remains pending.
