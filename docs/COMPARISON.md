# Choosing a screen recorder

Checked: 9 December 2026. This compares selected workflows, not every feature, price or performance characteristic. Product capabilities can change; official sources are linked below.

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

Use the same physical Mac, macOS, screen content, dimensions, frame rate, codec and enabled inputs. Record the exact app versions and settings. Measure idle, screen-only capture, screen plus webcam, finalization and export separately. Repeat each workload and report duration, CPU, resident memory, energy, output bytes, dropped frames and readability of tutorial text. Compare similar visual quality rather than file size alone.

No invented benchmark bars, relative percentages or “fastest/lightest” claims should appear before those results exist. Follow [PERFORMANCE.md](../PERFORMANCE.md); update this comparison when actual evidence is available.

## Official references

- [OBS Studio features](https://obsproject.com/): scenes from multiple sources, webcam capture, per-source audio mixing and livestreaming.
- [Screen Studio](https://screen.studio/): automatic zoom, framing and editing for Mac recordings.
- [Loom screen recorder](https://www.loom.com/screen-recorder): screen and webcam recording, instant sharing links and recipient feedback.

## Tiếng Việt

TutoFrame hướng tới quy trình quay tutorial gọn nhẹ, native và lưu trên máy. Điểm nhấn hiện có là không cần tài khoản, không kèm runtime trình duyệt, không tự upload, queue màn hình có giới hạn và không giữ toàn bộ video trong RAM. Đây chưa phải kết quả benchmark ít CPU/RAM hơn OBS, Screen Studio hay Loom.

OBS phù hợp scene/livestream/mixer; Screen Studio phù hợp auto zoom và hậu kỳ; Loom phù hợp chia sẻ link và trao đổi. TutoFrame hiện là preview tập trung quay màn hình cùng webcam; editor và auto zoom vẫn chưa có. Các app khác cũng có thể hỗ trợ quay local, vì vậy không coi lưu trên máy là ưu thế độc quyền. Quay webcam giữ thêm bản gốc và cần xử lý overlay sau Stop, nên vẫn tốn thêm đĩa và thời gian xuất.
