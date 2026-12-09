![TutoFrame — Record. Teach. Inspire.](docs/assets/readme-cover.svg)

# TutoFrame

Quay màn hình, giọng nói và webcam bằng ứng dụng Mac native. Giữ bản gốc. Chia sẻ tutorial của bạn.

Tác giả: **KhanhPham** · [English](README.md) · [Website](https://khanhpn.github.io/tuto_frame/) · [Tải ứng dụng](https://github.com/khanhpn/tuto_frame/releases) · [Hướng dẫn](docs/USER_GUIDE.md)

![Dashboard TutoFrame giao diện tối](docs/assets/dashboard-dark.png)

*Giao diện SwiftUI thật được render với metadata thiết bị dành cho test. Không chứa nội dung desktop hay webcam riêng tư.*

> **Bản preview đang phát triển.** App ký ad-hoc, chưa notarize. Đồng bộ camera/âm thanh, quay dài, hiệu năng và cài đặt trên Mac sạch vẫn cần nghiệm thu thực tế. Các milestone M0–M6 chưa được coi là hoàn tất.

## Quy trình quay gọn nhẹ trên Mac

TutoFrame tập trung giảm thiết lập: giao diện Mac native, không tài khoản, không tự upload, không kèm runtime trình duyệt và không package Swift bên ngoài. Queue màn hình có giới hạn; video ghi xuống đĩa thay vì giữ toàn bộ phiên quay trong RAM.

| Tiêu chí | TutoFrame | [OBS Studio](https://obsproject.com/) | [Screen Studio](https://screen.studio/pricing) | [Loom](https://www.loom.com/pricing) |
|---|---|---|---|---|
| Nhu cầu | Tutorial native, local; preview | Scene, mixer, livestream | Auto zoom và biên tập | Chia sẻ link, phản hồi |
| Giá (USD) | Tải preview không cần mua; chưa quyết định giá tương lai | Miễn phí, mã nguồn mở | $9/tháng trả theo năm; $29/tháng trả theo tháng | Starter $0: 25 video/người, 5 phút/lần quay; có gói trả phí |
| Dung lượng tải | DMG hiện tại trên [trang tải](https://khanhpn.github.io/tuto_frame/#compare) | DMG 209.6 MB; 33.0.3 arm64 | DMG 665.8 MB; 4.2.1-5116 Apple Silicon | DMG Mac hiện hành 54.1 MB; chưa công bố phiên bản/kiến trúc |
| App đã cài | Chưa đo | Chưa đo | Chưa đo | Chưa đo |
| CPU / RAM khi quay | Chưa đo | Chưa đo | Chưa đo | Chưa đo |
| Tốc độ mở / xuất | Chưa đo | Chưa đo | Chưa đo | Chưa đo |
| Dung lượng video | Chưa đo đối chiếu | Chưa đo | Chưa đo | Chưa đo |

“Gọn nhẹ” là hướng thiết kế, chưa phải lợi thế CPU/RAM đã đo. Chưa có benchmark đối chiếu; editor và auto zoom của TutoFrame vẫn trong kế hoạch. Xem [so sánh, nguồn chính thức và phương pháp đo](docs/COMPARISON.md), kiểm tra ngày 9/12/2026.

Giá USD và điều kiện gói có thể thay đổi. DMG đối chiếu ngày 9/12/2026 qua metadata/HTTP header chính thức; MB = 1.000.000 byte. Các build/biến thể khác nhau, không phải xếp hạng hiệu năng. Dung lượng tải khác dung lượng cài và RAM. File video phụ thuộc codec, bitrate/chất lượng, độ phân giải, fps, nội dung và thời lượng; cần so cùng bài quay và chữ đọc rõ.

## Tính năng hiện có

| Nhu cầu | Cách hoạt động |
|---|---|
| Chọn nội dung quay | Toàn màn hình, cửa sổ hoặc vùng chọn rõ ràng |
| Video | H.264 / HEVC theo khả năng native, Native/Retina mặc định, tùy chọn giới hạn 4K/1080p, 24/30/60 fps |
| Âm thanh | Bật/tắt system audio và microphone, chọn thiết bị mic |
| Webcam | Preview nổi, hình tròn/bo góc/chữ nhật, chọn góc, kích thước và mirror |
| Bảo toàn bản gốc | Màn hình và camera lưu riêng; ghép overlay sau Stop, có tiến trình và hủy xuất |
| Sử dụng hàng ngày | Đếm ngược, trạng thái quay, Stop qua menu bar, Play/Reveal sau kiểm tra đầu ra |
| Ngôn ngữ | English và Tiếng Việt, Help offline, kiểm tra cập nhật tùy chọn |

Kéo webcam chỉ di chuyển **preview**, vị trí trên video dùng Position đã chọn trước quay. Camera không chạy khi vừa mở app. Chất lượng video dùng native tự động; chưa có chỉnh bitrate, ước lượng dung lượng hay bảo đảm CPU/RAM đã đo.

## Cài đặt hoặc build

Tải DMG từ [GitHub Releases](https://github.com/khanhpn/tuto_frame/releases), mở rồi kéo TutoFrame vào Applications. Dừng quay và thoát app trước khi cập nhật. Kiểm tra cùng file `SHA256SUMS` của release:

```sh
shasum -a 256 -c SHA256SUMS
```

macOS có thể hạn chế bản tải ký ad-hoc. Có thể build từ source; không tắt Gatekeeper hoặc reset quyền riêng tư.

Cần Mac Apple Silicon, macOS 15+ (webcam cần 15.2+), Apple Swift 6 và SDK có sẵn qua Command Line Tools. Môi trường phát triển đã kiểm tra: Swift 6.4.2 / SDK 27.2. Kiểm thử runtime trên macOS tối thiểu đang chờ. Không cần Xcode IDE, Docker, Rust, Homebrew, FFmpeg hay package Swift bên ngoài.

```sh
git clone https://github.com/khanhpn/tuto_frame.git
cd tuto_frame
make setup    # kiểm tra môi trường, không cài công cụ
make build    # dist/TutoFrame.app
make run      # mở ứng dụng
make test     # automated tests native
make release  # dist/TutoFrame-arm64.dmg + SHA256SUMS
```

Build bảo toàn artifact cũ nếu staging thất bại và từ chối thay bundle đang chạy. Quy trình đầy đủ: [BUILD_RELEASE.md](BUILD_RELEASE.md).

## Quay tutorial đầu tiên

1. Mở app, cấp Screen Recording trong System Settings → Privacy & Security → Screen & System Audio Recording. Mở lại app nếu macOS yêu cầu.
2. Chọn Full Screen, Window hoặc Selection, refresh và chọn nguồn cụ thể. Selection cần chọn thêm vùng.
3. Bật nguồn âm thanh cần dùng, cấp Microphone riêng. Footer cho biết thiết lập nào còn thiếu.
4. Bật Record with webcam nếu cần, cấp Camera, chọn thiết bị và hình dạng/vị trí/kích thước/mirror.
5. Chọn thư mục lưu, Start Recording, rồi Stop khi xong. Chờ hoàn tất và ghép overlay trước khi Play hoặc Reveal.

## Ngôn ngữ, Help và cập nhật

Mở **TutoFrame → Settings…** (Cmd+,) để chọn English hoặc Tiếng Việt. Giao diện đổi ngay và nhớ lựa chọn; hộp thoại quyền theo ngôn ngữ macOS. **Help → Hướng dẫn TutoFrame** mở tài liệu offline.

**Kiểm tra cập nhật…** lấy metadata release chính thức từ GitHub khi không quay. Tự kiểm tra mặc định tắt. Bấm **Cập nhật và mở lại** để tải với tiến trình byte, kiểm SHA-256/bundle rồi cài bằng helper đi kèm sau khi app thoát. Chặn quay khi đang cập nhật; hủy tải hoặc thoát sẽ chờ dọn dẹp. Cần thư mục app có quyền ghi; DMG/thư mục chỉ đọc dùng trang release dự phòng. Bản app trước được giữ thành backup ẩn bên cạnh. Chữ ký ad-hoc và HTTPS/checksum không xác thực Developer ID. Cài bản có updater một lần để dùng cập nhật trong app cho các version tiếp theo.

<details><summary>Xem Cài đặt tiếng Việt</summary>

![Cài đặt tiếng Việt](docs/assets/settings-vietnamese.png)

*Render Settings native, tự kiểm tra cập nhật đang tắt.*

</details>

## Quyền riêng tư và lưu trữ

Quay và Help hoạt động offline. Không tài khoản, analytics, xử lý cloud hay tự upload video. Capture không chạy khi mở app; nguồn camera/mic bị tắt phải giữ trạng thái không hoạt động.

Quay màn hình lưu MP4. Phiên webcam giữ screen MP4, camera MOV và manifest trong thư mục `.tutoframe`, video ghép trong `exports/`. File gốc có thể chứa nội dung nhạy cảm ngoài crop của video ghép. Giữ bản gốc đến khi kiểm tra kết quả, không commit video riêng tư hoặc thông tin xác thực. Xem [SECURITY.md](SECURITY.md).

## Phát hành và đóng góp

Workflow trên main chạy test, build app/DMG, kiểm tra, tạo version/tag/release rồi cập nhật Pages theo cùng version. PR chỉ kiểm tra. Runner dùng toolchain Apple đã có; không cài thêm. Xem [thiết lập và phục hồi CI](docs/DELIVERY.md); việc phát hành build không chứng minh nghiệm thu phần cứng đã đạt.

Editor không phá hủy, auto zoom, hiệu ứng con trỏ, annotation, chỉnh bitrate, mixer độc lập, crash recovery và phụ đề offline vẫn nằm trong roadmap.

| Tài liệu | Nội dung |
|---|---|
| [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) | Trạng thái và bằng chứng thực tế |
| [MANUAL_ACCEPTANCE.md](docs/MANUAL_ACCEPTANCE.md) | Các bước nghiệm thu trên thiết bị |
| [TASKS.md](TASKS.md) | Milestone và điều kiện hoàn tất |
| [PERFORMANCE.md](PERFORMANCE.md) | Mục tiêu và cách đo hiệu năng |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Quy trình đóng góp và báo lỗi |

Source và comment viết tiếng Anh. Giấy phép vẫn đang chờ lựa chọn; repository công khai không đồng nghĩa quyền tái sử dụng chung.
