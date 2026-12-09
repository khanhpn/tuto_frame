
### Ngôn ngữ, Help và cập nhật

Mở **TutoFrame → Settings…** (Cmd+,) để chọn English hoặc Tiếng Việt. Menu **Help → Hướng dẫn TutoFrame** mở tài liệu offline. **TutoFrame → Kiểm tra cập nhật…** lấy version từ GitHub chính thức, gồm các bản preview, khi app không quay. Tự kiểm tra mặc định tắt; bạn có thể bật trong Cài đặt. Khi có bản mới, bấm Cập nhật và mở lại. App hiện tiến trình tải, kiểm SHA-256 và bundle, rồi thoát để helper đi kèm cài và mở lại. Có thể hủy khi đang tải. Cần thư mục app có quyền ghi; nếu chạy từ DMG, hãy chép vào Applications trước. Trang release vẫn là cách tải thủ công dự phòng. Preview ký ad-hoc, chưa notarize; checksum không xác thực Developer ID. Hộp thoại quyền macOS dùng ngôn ngữ hệ thống.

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


## Thông số quay

Rê chuột lên Codec, FPS hoặc Đếm ngược để xem giải thích, hoặc mở Giải thích thông số quay. H.264 ưu tiên tương thích; HEVC có thể giảm dung lượng ở chất lượng tương đương nhưng cần trình phát hỗ trợ. Bắt đầu với 30 fps cho tutorial; 60 fps mượt hơn khi chuyển động nhưng có thể tăng xử lý và dung lượng. Đếm ngược cho bạn thời gian chuyển app trước quay. Native/Retina là mặc định; tùy chọn 4K/1080p giúp giảm kích thước. Bitrate và chất lượng tự động.


## Tạm dừng, tiếp tục và trạng thái quay

Thanh menu hiện REC đỏ và thời gian đã quay khi đang ghi; Tạm dừng đổi sang biểu tượng pause màu cam. Tiếp tục tạo đoạn đồng bộ mới. Cmd+Shift+P để tạm dừng/tiếp tục, Cmd+Shift+R để dừng khi TutoFrame đang active; đây không phải phím tắt toàn hệ thống.

Pause webcam có thể cần ghép đoạn vừa quay trước khi dừng hẳn. Tiến trình và hủy ghép vẫn hiện, giữ track gốc khi hủy. Không đổi kích thước nguồn khi pause vì có thể khiến nối không mất chất lượng bị lỗi; các đoạn gốc vẫn được giữ. Thư mục .tutoframe chứa media/segment-N và manifest segmented schema 2, cùng manifest nguồn webcam bên trong từng đoạn.
