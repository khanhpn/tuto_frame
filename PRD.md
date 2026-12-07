# Product requirements — TutoFrame

## 1. Product goal
Ứng dụng quay màn hình native macOS, tập trung video tutorial lập trình, Terraform, AWS, terminal và IDE; ưu tiên chữ sắc nét, file nhẹ, ít tài nguyên, không phí dịch vụ. Người dùng chính là KhanhPham trên MacBook Air M2 16GB/256GB. Không xây livestream platform hay trình dựng phim tổng quát.

## 2. User journeys
- Quick: mở menu bar → chọn màn hình/cửa sổ/vùng → chọn mic/system audio → preset → countdown → record/pause/stop → file playable → Reveal in Finder.
- Studio: chọn nguồn + mic + webcam → quay các track độc lập và metadata chuột → mở project → trim/split/zoom/blur/caption → preview → export MP4.
- Recovery: mở app sau sự cố → xem session chưa hoàn tất → giữ phần đã lưu, thử recover → báo rõ phần mất nếu có.

## 3. Scope and requirements
| ID | Requirement | Milestone | Acceptance |
|---|---|---|---|
| R01 | Display/window recording, multi-monitor selection | M1 | Chọn đúng nguồn, không đổi sang nguồn khác khi cửa sổ đóng |
| R02 | Region recording | M1 | Crop đúng trên Retina và màn hình scale khác, không méo hình |
| R03 | Start/stop/countdown/elapsed time, permission UX | M1 | Trạng thái chính xác; không ghi trước consent; file phát được |
| R04 | Mic + system audio toggles, device selection | M1 | Tắt nguồn nào thì nguồn đó không được ghi; test từng tổ hợp |
| R05 | H.264/HEVC, MOV/MP4 theo capability | M1/M2 | Codec/container thực tế đúng nhãn, unsupported disabled |
| R06 | Pause/resume | M2 | Khoảng pause không xuất hiện trong timeline, A/V không lệch |
| R07 | Global shortcut, menu bar, floating controls | M2 | Có chỉ báo recording; UI riêng không lọt vào video khi hỗ trợ |
| R08 | Preset + bitrate controls, disk guard, file size | M2 | Metadata output khớp preset; low disk kết thúc an toàn |
| R09 | Cursor highlight/click ripple/shortcut overlay/annotation | M3 | Có thể bật/tắt, không lưu ký tự gõ thường |
| R10 | Webcam + independent audio tracks + mixer | M3 | Mute/volume từng track; timestamp đồng bộ |
| R11 | Editable project + library + recovery segments | M3 | Reopen đúng, không phá source, crash chỉ mất phần chưa commit |
| R12 | Trim/split/ripple delete/undo/redo/speed | M4 | Timeline không phá hủy, preview và export khớp |
| R13 | Auto zoom/manual keyframes/spotlight | M4 | Zoom mượt, không nhảy liên tục, chỉnh sửa được |
| R14 | Blur/mask/text/background/intro/outro/chapter markers | M4 | Mask đúng frame khi export; không tuyên bố tự phát hiện mọi secret |
| R15 | MP4/MOV export, progress/cancel | M4 | Hủy an toàn, không overwrite, H.264 tương thích phổ biến |
| R16 | Noise suppression, normalization, voice-over | M5 | Xử lý offline, source giữ nguyên |
| R17 | Subtitle/SRT, local speech-to-text, silence removal | M5 | Có thể sửa transcript, không tự tải model |
| R18 | DMG/sign/notarize, privacy docs | M6 | Tạo DMG local với ad-hoc signing; kiểm tra cài chạy trên Mac sạch; Developer ID/notarize nếu có tài khoản và được phép |
| R19 | Scheduled capture/multi-source scenes | Later | Explicit opt-in, visible indicator; không trong release đầu |

## 4. Presets (starting targets; controlled writer only)
| Preset | Output bounds | FPS | Codec | Video bitrate | AAC |
|---|---|---|---|---|---|
| Compact | 1280×720 | 30 | HEVC | 1.5 Mbps | 128 kbps |
| Tutorial Lite (default) | 1920×1080 | 30 | HEVC | 2.5 Mbps | 128 kbps |
| Compatible | 1920×1080 | 30 | H.264 | 5 Mbps | 128 kbps |
| Sharp | 2560×1440 | 30 | HEVC | 6 Mbps | 160 kbps |
| Smooth | 1920×1080 | 60 | H.264 | 8 Mbps | 160 kbps |
| UHD | 3840×2160 | 30 | HEVC | 16 Mbps | 192 kbps |
Preserve aspect ratio; fit within bounds or pad explicitly for export. Even output dimensions. Never upscale silently. In direct recorder mode show only supported settings; estimated size and bitrate may be unavailable until controlled encoding exists. Prefer SDR Rec.709 in first release.

## 5. Nonfunctional goals
30 min Tutorial Lite ~591 MB at 2.628 Mbps total (decimal MB, excluding overhead); target <700 MB for final single-mixed-audio compact export, not total project storage. Text legibility is a release criterion, not merely small file size. Target 2-hour recording, no unbounded memory growth; app CPU <15% of one core in simple 1080p30 benchmark, idle RAM <150 MB, recording RAM <350 MB, A/V drift <40 ms; all are aspirational measured targets, not guaranteed. No Internet for normal recording/editing.

## 6. Non-goals
No livestream, multi-user cloud collaboration, account/login, online AI, mobile app, screen recording DRM bypass, full NLE, default continuous keylogger or 4K60 promise. No Mac App Store requirement for MVP.
