# Choosing a screen recorder

Checked: 9 December 2026. This compares cost, app footprint, speed and output size alongside selected workflows. Product capabilities can change; official sources are linked below.

## Where TutoFrame fits

TutoFrame targets a focused, lightweight workflow for tutorials on Apple Silicon Macs: choose a screen/window/region, add microphone and webcam if needed, record, then keep the files locally. English and Vietnamese interfaces and offline Help are available.

“Lightweight” describes the engineering direction and reduced setup. It does **not** mean TutoFrame has been measured to use less CPU, RAM, battery or disk space than another recorder. No matched cross-product benchmark has been completed.

| Recorder | Selected workflow | When it fits |
|---|---|---|
| TutoFrame | Native screen, voice and webcam recording, local files, no account or automatic upload | A focused local tutorial workflow; currently a development preview |
| [OBS Studio](https://obsproject.com/) | Recording and livestreaming, multiple sources/scenes and audio mixing | Scene switching, broadcast controls and flexible mixing |
| [Screen Studio](https://screen.studio/) | Mac demos with automatic zoom and editing | Automated framing and post-production |
| [Loom](https://www.loom.com/screen-recorder) | Screen and camera messages with instant sharing links and recipient feedback | Link-based communication and collaboration |

OBS and Screen Studio also support local recording workflows. Local storage is not an exclusive TutoFrame feature. No competitor is labeled slow, heavy or unsafe here, and implementation technology is not used as a substitute for measurement.

## Cost, footprint and speed

| Criterion | TutoFrame | [OBS Studio](https://obsproject.com/) | [Screen Studio](https://screen.studio/pricing) | [Loom](https://www.loom.com/pricing) |
|---|---|---|---|---|
| Focus | Native local tutorials; preview | Scenes, mixing, livestreams | Auto zoom and editing | Sharing links and feedback |
| Price (USD) | Preview download, no purchase required; future pricing undecided | Free, open source | $9/month billed yearly; $29/month billed monthly | Starter $0: 25 videos/person, 5 min/recording; paid plans available |
| Download size | Current DMG size shown on [download page](https://khanhpn.github.io/tuto_frame/#compare) | 209.6 MB DMG; 33.0.3 arm64 | 665.8 MB DMG; 4.2.1-5116 Apple Silicon | 54.1 MB current Mac DMG; version/architecture unpublished |
| Installed size | Not measured | Not measured | Not measured | Not measured |
| Recording CPU / RAM | Not measured | Not measured | Not measured | Not measured |
| Startup / export speed | Not measured | Not measured | Not measured | Not measured |
| Output video size | Not measured against other apps | Not measured | Not measured | Not measured |

Prices are USD and were checked on 9 December 2026. Screen Studio billing periods are stated explicitly. Loom paid pricing depends on the selected plan and billing terms; consult its official pricing page. TutoFrame preview availability is not a promise of future pricing. Download size is compressed installer bytes for a specific build; it is not installed app size or memory usage. The site inserts the actual current DMG size from the verified release artifact instead of keeping a stale number here.

Not measured means no matched, documented measurement is available. It does not imply zero load or a faster/slower result. No competitor installation or comparative benchmark was performed for this update.

## Download-byte evidence

Checked 9 December 2026 using public release metadata and HTTP HEAD only. No competitor application was downloaded or installed. Decimal MB = bytes / 1,000,000. These are compressed installer sizes for different builds and variants, not installed footprint, CPU/RAM measurements or a performance ranking.

| Product / variant | Exact bytes | Primary evidence |
|---|---:|---|
| OBS Studio 33.0.3, Apple Silicon arm64 DMG | 209,590,030 | [Official download page](https://obsproject.com/download), [release asset metadata](https://api.github.com/repos/obsproject/obs-studio/releases/tags/33.0.3), [official DMG HEAD](https://cdn-fastly.obsproject.com/downloads/obs-studio-33.0.3-macos-apple.dmg); asset `size` matches `Content-Length` |
| Screen Studio 4.2.1-5116, Apple Silicon DMG | 665,848,767 | [Official download page](https://screen.studio/download), [versioned DMG HEAD](https://screenstudioassets.com/releases/4.2.1-5116/Screen%20Studio%204.2.1-5116%20Apple%20Silicon.dmg); `Content-Length`, Last-Modified 1 December 2026 14:38:03 GMT |
| Loom current macOS 15+ DMG | 54,120,690 | [Official Atlassian download page](https://www.atlassian.com/software/loom/download), [current DMG HEAD](https://packages.loom.com/mac/Loom.dmg); `Content-Length`, Last-Modified 7 December 2026 19:15:44 GMT |

Loom's current official URL and headers do not publish the app version or binary architecture. Its 54.1 MB entry must not be described as a matched ARM64 build. The mutable URL can serve different bytes later; this is a dated observation. No size ratios or performance-winner claims follow from these installer bytes.

## What supports the lightweight direction today

- SwiftUI/AppKit interface and Apple capture/media frameworks. The package has no external Swift dependencies; the app does not bundle a browser runtime. See [Package.swift](../Package.swift).
- The screen stream is explicitly bounded to `queueDepth = 3`. Recording output goes to disk; the application does not retain an entire recording in RAM. See [DirectRecorder.swift](../Sources/TutoFrameMedia/DirectRecorder.swift).
- Capture starts only after explicit Start Recording. Camera is optional; a webcam session keeps screen and camera media separately and renders the overlay after Stop.
- Recording and bundled Help work offline. Automatic update checks are off by default, with no account, analytics or automatic recording upload.

These design choices are inspectable. They do not establish a numerical performance advantage or guarantee a small output file in every workload. Webcam composition after Stop adds processing time and independent originals use additional disk space.

## Current tradeoffs

TutoFrame is ad-hoc signed and not notarized. Hardware recording, audio sync, long recordings, performance and clean-Mac acceptance remain pending. The current path uses native automatic quality and offers H.264/HEVC according to native capabilities; controlled bitrate and certified hardware-encoding telemetry remain planned.

The non-destructive timeline editor, smart auto zoom, cursor effects, pause/resume and independent studio audio mixer are not implemented. Choose tools with those capabilities when they are essential today. See [implementation status](../IMPLEMENTATION_STATUS.md) and [manual acceptance](MANUAL_ACCEPTANCE.md).

## How to measure fairly

Use the same physical Mac, macOS, screen content, dimensions, frame rate, codec and enabled inputs. Separate compressed download bytes from installed app bytes. Measure cold and warm launch to an interactive window, idle CPU/RAM, recording CPU/RAM, Stop-to-playable-file finalization, and export wall time; use the same definitions for every tool. Video size depends on codec, bitrate or automatic quality, resolution, fps, content complexity, duration and audio tracks. Report final video bytes separately from all retained source/project bytes. There is no universal MB/min figure or file-size winner without these controls. Record the exact app versions and settings. Measure idle, screen-only capture, screen plus webcam, finalization and export separately. Repeat each workload and report duration, CPU, resident memory, energy, output bytes, dropped frames and readability of tutorial text. Compare similar visual quality rather than file size alone.

No invented benchmark bars, relative percentages or “fastest/lightest” claims should appear before those results exist. Follow [PERFORMANCE.md](../PERFORMANCE.md); update this comparison when actual evidence is available.

## Official references

- [OBS Studio features](https://obsproject.com/): scenes from multiple sources, webcam capture, per-source audio mixing and livestreaming.
- [Screen Studio pricing](https://screen.studio/pricing): personal $9/month billed yearly or $29/month billed monthly; automatic zoom and editing.
- [Loom pricing](https://www.loom.com/pricing): Starter $0, up to 25 videos/person and 5 minutes per recording; paid plans available.

## Tiếng Việt

| Tiêu chí | TutoFrame | [OBS Studio](https://obsproject.com/) | [Screen Studio](https://screen.studio/pricing) | [Loom](https://www.loom.com/pricing) |
|---|---|---|---|---|
| Nhu cầu | Tutorial native, local; preview | Scene, mixer, livestream | Auto zoom và biên tập | Chia sẻ link, phản hồi |
| Giá (USD) | Tải preview không cần mua; chưa quyết định giá tương lai | Miễn phí, mã nguồn mở | $9/tháng trả theo năm; $29/tháng trả theo tháng | Starter $0: 25 video/người, 5 phút/lần quay; có gói trả phí |
| Dung lượng tải | DMG hiện tại trên [trang tải](https://khanhpn.github.io/tuto_frame/#compare) | DMG 209.6 MB; 33.0.3 arm64 | DMG 665.8 MB; 4.2.1-5116 Apple Silicon | DMG Mac hiện hành 54.1 MB; chưa công bố phiên bản/kiến trúc |
| App đã cài | Chưa đo | Chưa đo | Chưa đo | Chưa đo |
| CPU / RAM khi quay | Chưa đo | Chưa đo | Chưa đo | Chưa đo |
| Tốc độ mở / xuất | Chưa đo | Chưa đo | Chưa đo | Chưa đo |
| Dung lượng video | Chưa đo đối chiếu | Chưa đo | Chưa đo | Chưa đo |

DMG đối chiếu ngày 9/12/2026 bằng metadata/HTTP HEAD chính thức, không tải hay cài ứng dụng; MB = 1.000.000 byte. Loom chưa công bố phiên bản/kiến trúc của DMG hiện hành, không coi là build ARM64 đối chiếu. Các số chỉ là dung lượng installer nén của build/biến thể khác nhau, không chứng minh lợi thế hiệu năng.

Giá USD kiểm tra ngày 9/12/2026, có thể thay đổi; xem nguồn chính thức để biết điều kiện gói và thanh toán. Dung lượng tải là DMG nén, khác dung lượng app đã cài và RAM. Chưa có số đo đối chiếu CPU/RAM, mở app, hoàn tất/xuất hay file video. Không xem “chưa đo” là không tốn tài nguyên. Dung lượng video phụ thuộc codec, bitrate/chất lượng, độ phân giải, fps, nội dung, âm thanh và thời lượng; cần cùng bài quay, chất lượng chữ và cách đo. Tách file xuất cuối khỏi tổng đĩa chứa bản gốc/project.

TutoFrame hướng tới quy trình quay tutorial gọn nhẹ, native và lưu trên máy. Điểm nhấn hiện có là không cần tài khoản, không kèm runtime trình duyệt, không tự upload, queue màn hình có giới hạn và không giữ toàn bộ video trong RAM. Đây chưa phải kết quả benchmark ít CPU/RAM hơn OBS, Screen Studio hay Loom.

OBS phù hợp scene/livestream/mixer; Screen Studio phù hợp auto zoom và hậu kỳ; Loom phù hợp chia sẻ link và trao đổi. TutoFrame hiện là preview tập trung quay màn hình cùng webcam; editor và auto zoom vẫn chưa có. Các app khác cũng có thể hỗ trợ quay local, vì vậy không coi lưu trên máy là ưu thế độc quyền. Quay webcam giữ thêm bản gốc và cần xử lý overlay sau Stop, nên vẫn tốn thêm đĩa và thời gian xuất.
