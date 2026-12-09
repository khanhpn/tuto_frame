# TutoFrame user guide / Hướng dẫn sử dụng

Author / Tác giả: **KhanhPham**. Development preview / Bản preview phát triển.

## English

### Language, Help and update settings

Use **TutoFrame → Settings…** (Cmd+,) to choose English or Tiếng Việt. Open **Help → TutoFrame User Guide** for the offline guide. **TutoFrame → Check for Updates…** checks official GitHub versions, including previews, only when idle. Automatic checks are off by default; enable them explicitly in Settings if desired. New versions open the official release page, where you download and verify the installer manually before quitting/replacing the app. macOS permission dialogs use system language.

### Permissions and first recording

1. Launch the app. No capture begins automatically.
2. Click **Allow Screen Recording** and follow macOS's System Settings instructions. Screen Recording, Microphone and Camera are separate permissions. Reopen the app if macOS requests it, then refresh sources.
3. Select **Full Screen**, **Window** or **Selection**. Explicitly choose a display/window; Selection needs a rectangle on that display. Nothing is selected silently.
4. Enable System Audio and/or Microphone as needed, choose a mic device and grant mic permission. If Start reports Setup required, read its footer reason; screen permission does not grant mic permission.
5. Optional: enable **Record with webcam**, grant Camera and choose a camera. Set Position, Size, Mirror and Circle/Rounded/Rectangle before Start. Webcam uses macOS 15.2+; screen-only uses 15+.
6. Pick a writable save folder, codec, FPS and countdown. Review your desktop for sensitive content. Click **Start Recording**.
7. Your camera appears in a floating bubble while recording. Dragging changes only the preview; export uses the selected Position. Stop from the app or menu bar.
8. Wait for finalization and the optional webcam render. Play/Reveal is offered only after validation. Cancel Overlay Export keeps the sources.

### Files and quality

Screen-only recording saves an MP4. Webcam sessions preserve screen MP4, camera MOV and `manifest.json` inside a `.tutoframe` directory; the composed tutorial is in `exports/`. Keep originals until you have checked the final video. Original tracks may contain private material.

Recording defaults to Native/Retina, retaining source pixels within 7680×4320 without upscaling. Choose 4K or 1080p to reduce dimensions, supported H.264/HEVC and 24/30/60 fps. Pause stops screen, microphone and camera; Resume creates a synchronized segment. Stop joins completed segments without the paused interval. Source segments are retained. Controlled bitrate, guaranteed file size, a full editor and crash recovery remain unavailable.

### Shortcuts and troubleshooting

- Cmd+Shift+R is an app-local recording shortcut; it is not registered globally.
- Cmd+Q quits normally. An active capture/export prompts before shutdown and preserves sources.
- If the source list is empty: check Screen Recording permission, return to the app and Refresh Sources. Select the source explicitly.
- If mic/camera blocks setup: grant that separate permission and select a device, or disable the unneeded input.
- If a device disappears or finalization fails: keep the reported staging files. Do not overwrite or delete recoverable media. Report a redacted error with app/macOS version and reproduction steps.

### Updates

Use [official Releases](https://github.com/khanhpn/tuto_frame/releases) to obtain a newer preview and its checksum. Stop recording and quit before replacing TutoFrame. Existing local recordings are separate from the app bundle. Public previews are ad-hoc signed, not notarized; macOS may restrict downloaded apps. Use local source builds if necessary, without disabling OS security.

## Tiếng Việt

### Ngôn ngữ, Help và cập nhật

Mở **TutoFrame → Settings…** (Cmd+,) để chọn English hoặc Tiếng Việt. Menu **Help → Hướng dẫn TutoFrame** mở tài liệu offline. **TutoFrame → Kiểm tra cập nhật…** lấy version từ GitHub chính thức, gồm các bản preview, khi app không quay. Tự kiểm tra mặc định tắt; bạn có thể bật trong Cài đặt. Khi có bản mới, app mở trang release để bạn tải, kiểm checksum rồi thoát trước khi thay app. Hộp thoại quyền macOS dùng ngôn ngữ hệ thống.

### Cấp quyền và quay lần đầu

1. Mở app. App không tự quay hay bật camera lúc khởi động.
2. Bấm **Allow Screen Recording**, làm theo System Settings của macOS. Screen Recording, Microphone và Camera là ba quyền riêng. Thoát/mở lại nếu hệ thống yêu cầu, rồi Refresh Sources.
3. Chọn **Full Screen** (toàn màn hình), **Window** (cửa sổ) hoặc **Selection** (vùng chọn). Chọn màn hình/cửa sổ cụ thể; Selection cần chọn thêm hình chữ nhật. App không âm thầm chọn nguồn thay bạn.
4. Bật System Audio và/hoặc Microphone nếu cần, chọn mic và cấp quyền. Nếu footer báo Setup required, đọc lý do; quyền màn hình không thay cho quyền mic.
5. Nếu quay mặt: bật **Record with webcam**, cấp Camera, chọn thiết bị. Thiết lập Position, Size, Mirror và Circle/Rounded/Rectangle trước Start. Webcam cần macOS 15.2+, quay màn hình cần 15+.
6. Chọn thư mục có quyền ghi, codec, fps và đếm ngược. Kiểm tra nội dung nhạy cảm trên màn hình rồi bấm **Start Recording**.
7. Webcam hiện trong cửa sổ nổi khi quay. Kéo chỉ thay vị trí preview; video xuất dùng Position đã chọn. Dừng bằng Stop trong app hoặc menu bar.
8. Chờ hoàn tất và ghép webcam. Play/Reveal chỉ có sau kiểm tra output. Cancel Overlay Export vẫn giữ video nguồn.

### File lưu, chất lượng và xử lý lỗi

Quay màn hình lưu MP4. Phiên webcam lưu MP4 màn hình, MOV camera, `manifest.json` trong thư mục `.tutoframe`; video ghép nằm trong `exports/`. Giữ nguồn đến khi kiểm tra xong; nguồn vẫn có thể chứa thông tin riêng tư.

Mặc định Native/Retina giữ pixel nguồn trong giới hạn 7680×4320, không phóng lớn nguồn; có lựa chọn 4K/1080p, H.264/HEVC và 24/30/60 fps. Tạm dừng sẽ dừng màn hình, mic và camera; Tiếp tục tạo đoạn đồng bộ mới. Dừng sẽ nối các đoạn đã hoàn tất, bỏ thời gian pause và giữ nguồn. Chưa có chỉnh bitrate, cam kết kích thước file, editor đầy đủ hay crash recovery.

Cmd+Shift+R chỉ hoạt động khi app active, không phải phím toàn hệ thống. Cmd+Q thoát bình thường, có hỏi nếu còn quay/export. Nếu danh sách nguồn rỗng, kiểm tra quyền rồi Refresh Sources. Nếu thiếu mic/camera, cấp quyền riêng và chọn thiết bị hoặc tắt nguồn không cần. Nếu lỗi hoàn tất, giữ staging được báo; không xóa media còn có thể khôi phục.

### Cập nhật

Tải bản mới và checksum từ [Releases chính thức](https://github.com/khanhpn/tuto_frame/releases). Stop rồi Cmd+Q trước khi thay app. Video lưu ngoài app bundle. Preview ký ad-hoc, chưa notarize nên macOS có thể chặn bản tải về. Có thể build local từ source; không tắt bảo mật hệ điều hành.

## Acceptance / Nghiệm thu

See [MANUAL_ACCEPTANCE.md](MANUAL_ACCEPTANCE.md) for real permission, camera LED, audio and duration tests. Passing automated tests does not certify those device checks.

## Recording option explanations / Giải thích thông số quay

Hover over Codec, FPS, Countdown, system audio, microphone or cursor to see native help. Expand **Recording settings explained** to read the main explanations without hovering. H.264 is a compatibility-oriented choice; HEVC may reduce size at similar quality but needs compatible playback. 30 fps is a useful tutorial starting point; 60 fps favors smooth motion and can increase work and size. Countdown gives time to switch apps. Quality/bitrate remain automatic.

Rê chuột lên Codec, FPS, Đếm ngược, system audio, mic hoặc con trỏ để xem tooltip. Mở **Giải thích thông số quay** để đọc mà không cần rê chuột. H.264 ưu tiên tương thích; HEVC có thể giảm dung lượng nhưng cần trình phát hỗ trợ. 30 fps phù hợp bắt đầu quay tutorial; 60 fps mượt hơn nhưng có thể tăng xử lý/dung lượng. Đếm ngược cho thời gian chuyển app; chất lượng/bitrate vẫn tự động.


## Pause, resume and recording status

The menu bar shows a red REC icon and elapsed recorded time while capture is active. Pause changes it to an amber pause icon; Resume continues with a fresh synchronized segment. These shortcuts work while TutoFrame is active: Cmd+Shift+P for Pause/Resume and Cmd+Shift+R for Stop. They are not global shortcuts.

Webcam pause may briefly render the completed segment before becoming paused. Export progress/cancellation remain visible; cancellation preserves raw sources. Do not change source dimensions while paused: a changed window size can make lossless joining fail, with originals retained. The .tutoframe folder contains media/segment-N and a schema-2 segmented manifest; per-webcam source manifests remain inside their segment folders. No source media is overwritten.
