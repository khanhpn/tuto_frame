# Kiểm thử native cần owner

Không có test quay thật nào được coi là đạt trước khi thực hiện các bước này. Chỉ dùng nội dung thử không nhạy cảm.

1. Thoát bản TutoFrame đang chạy (Cmd+Q), chạy `make build` rồi `make run`.
2. Xác nhận cửa sổ native, menu bar, nút Start bị khóa khi chưa chọn nguồn/quyền.
3. Chọn Allow Screen Recording, chấp thuận trong macOS System Settings → Privacy & Security → Screen & System Audio Recording. Nếu macOS yêu cầu, thoát/mở lại app; chọn Retry / Refresh Sources.
4. Chọn đúng Display hoặc Window, bật/tắt mic và system audio theo từng tổ hợp. Mic chỉ được cấp khi bạn bật nó. Chọn thư mục lưu bằng Choose.
5. Countdown 3 giây: Start rồi Cancel, xác nhận không có video mới.
6. Ghi 60 giây display, sau đó Stop. Chờ Saved and validated, Play bằng QuickTime, kiểm tra hình/tiếng/độ dài, Reveal in Finder. Lặp lại với window và Select Region (kéo vùng, Return xác nhận, Esc hủy).
7. Ghi màn hình tĩnh 60 giây; kiểm tra thời lượng. Ghi 10 và 30 phút, kiểm tra video, tiếng, độ nét và CPU/RAM. Không coi metadata hoặc compile là bằng chứng nghe được tiếng.
8. Trong một phiên thử, đóng cửa sổ nguồn hoặc ngắt màn hình; xác nhận app kết thúc an toàn và không đổi nguồn. Thử Stop trong Starting và Cmd+Q khi đang quay; app phải hỏi và finalization trước thoát.
9. Kiểm tra Retina/monitor phụ/scale fractional và vùng trên màn hình origin âm. Kiểm tra crop, không méo/nhảy nguồn.
10. Mở app từ bản copy trong đường dẫn có khoảng trắng, kiểm tra icon/UI/permissions; không yêu cầu reset TCC. Bản app đổi vị trí có thể cần cấp quyền riêng.

Gửi kết quả thực tế: OS, nguồn, codec, âm thanh bật/tắt, thời lượng, kích thước file, lỗi quan sát. M1 chỉ qua gate sau các bài 1/10/30 phút và ma trận TEST_PLAN.md. M2 không bắt đầu trước gate M1.

## Kiểm thử UI chế độ nguồn mới
- Khi mở app với quyền Screen Recording đã cấp, danh sách tự tải. Chưa cấp quyền thì không tự yêu cầu; quay về từ System Settings sẽ refresh nếu danh sách trống.
- Full Screen: chọn display, Start quay toàn display. Window: danh sách chỉ cửa sổ. Selection: chọn display rồi Select Region, kéo và Return; Start khóa khi chưa có vùng.
- Khi overlay mở không đổi mode/source được. Esc hủy không làm mất vùng hợp lệ trước đó. Đổi Full Screen không mang crop cũ sang phiên mới.
- Nếu source vẫn trống sau refresh, ghi lại thông báo lỗi hiển thị bên dưới; không reset TCC. Webcam hiện chưa triển khai và không có nút quay mặt.

## Screen + webcam mới
1. Mở app mới, bật Record screen + webcam. Chấp thuận Camera khi macOS hỏi; nếu từ chối, Start phải khóa và có hướng dẫn. App không tự mở camera chỉ vì khởi động.
2. Chọn camera trong Camera. Chọn Face position, Face size, Mirror; chọn Full Screen/Window/Selection và mic/system audio như mong muốn.
3. Start, quay thử 20–60 giây. Đèn camera phải bật khi bắt đầu capture; vỗ tay/nói một câu có động tác môi để kiểm tra sync, không dùng nội dung nhạy cảm.
4. Stop: đèn camera phải tắt khi capture dừng; đợi Rendering webcam overlay hoàn tất rồi Play. Kiểm tra góc/kích thước/mirror và tiếng thực. Source Tracks mở thư mục media, trong đó có file screen MP4 và camera MOV riêng; camera MOV không chứa mic audio.
5. Quay phiên khác, Stop rồi Cancel Overlay trong lúc ghép. Source Tracks vẫn mở được hai nguồn; không xuất hiện tutorial.mp4 được coi là thành công khi bị hủy. Thử Quit lúc đang ghép và chọn Cancel Export and Quit.
6. Thử camera off: không có Camera permission prompt/LED/access; screen-only vẫn chạy. Thử ngắt webcam khi quay, app phải báo lỗi và dừng an toàn, không tự đổi camera.
7. Sync 1/10/30 phút, playback source/output và theo dõi drift chưa thể suy ra từ synthetic tests. Ghi actual OS/device/duration/audio settings/lỗi. Không reset TCC.

## Webcam live và dashboard mới
- Bật webcam, chọn camera, Shape = Circle, Position = Bottom Right, chọn nguồn rồi Start. Khi camera bắt đầu chạy phải có bubble live nổi góc phải, hình thật chuyển động; đổi sang editor/browser vẫn thấy bubble, không lấy focus gõ.
- Drag chỉ di chuyển preview trên desktop. Position/Size/Shape đã chọn lúc Start là cấu hình video xuất; chưa có keyframe reposition trong lúc quay.
- Stop: bubble phải biến mất khi camera dừng, không đợi toàn bộ export mới biến mất; LED tắt và nguồn MOV còn nguyên. Quit/Cancel export không để lại bubble treo.
- Thử Circle/Rounded/Rectangle và mirror, so sánh preview với MP4: shape/crop/mirror khớp, góc bo của bubble không che mất nội dung nền trong file xuất. Raw screen không có thêm một bubble trùng, raw camera không bị crop.
- Thử màn hình phụ/Retina/window/selection. Display/Selection đặt preview trên display đã chọn; window mode dùng màn hình chính của app, có thể drag preview.
- UI mới: hai cột, footer Setup required/permission/Start/Stop luôn thấy; đổi sáng/tối và kích thước cửa sổ tối thiểu. Quay keyboard shortcut Cmd+Shift+R là shortcut trong app, không phải global hotkey.
- Native UI snapshot tests dùng fixture metadata và một preview layer chưa nối input/không start session; đó không phải bằng chứng camera phần cứng. Chỉ owner tests ở trên xác nhận live/LED/drag/teardown.

## Language, offline Help and updates (0.2 preview)

1. After Stop and Quit, install the new verified app. Open Settings (Cmd+,), switch English ↔ Tiếng Việt and confirm dashboard/footer/menus update. Relaunch and verify the choice persists. Native permission panels follow system language.
2. Disconnect networking and open Help → TutoFrame User Guide. Read/scroll the bilingual offline guide. Check source/permission/webcam/storage/update instructions without a web connection.
3. Confirm automatic update checks are OFF on a fresh preference domain. A manual Check for Updates should show an honest network error while offline, never an available installer.
4. Reconnect; manually check the official repository. With no published installer, show that state. After the first workflow release exists, compare numeric app/release versions. Open Official Release only after clicking it. Confirm the URL is khanhpn/tuto_frame and verify SHA256SUMS before replacing the app.
5. While recording, the update action must be disabled and no automatic check should begin. Stop/Quit before installing. No source media is moved/deleted by the update flow.

Remote delivery acceptance: push an authorized reviewed main change; inspect native package, release and pages jobs; verify tag SHA, app version, metadata version/checksum and Pages link. Retry an old failed Pages run after a newer release and confirm it skips deployment. These remote/device checks remain pending until actual execution.

## Camera finalization regression (2026-12-09, owner pending)

Use the newly built `dist/TutoFrame.app` (`make run`), not an older Applications copy. Select a display and camera, enable webcam and record 15–30 seconds. Stop normally from TutoFrame and wait for overlay export. Expected: Saved and validated, independent screen/camera tracks and playable composed MP4, with the end of both tracks intact. Repeat three times, then verify one screen-only recording. Do not delete previous failed-session folders. If this fails, report the displayed Camera/Screen error and native domain/code; no private footage is needed.

Hover over Codec/FPS/Countdown and verify explanations. Expand Recording settings explained, switch English/Tiếng Việt, and check the same guidance remains readable. Live permission/camera behavior and tooltip hover interaction require owner confirmation; fixture rendering and translation tests alone do not certify them.

## In-app update acceptance (2026-12-09)

Install a build containing the updater once. When a newer official release is available, open Settings → Updates → Check Now → Update and Relaunch. Verify real byte progress, verification state, Quit, replacement and reopen with the new version. No recording may start during the operation. Test Cancel during download and Cmd+Q during download/verification; the old app must remain intact and temporary mounts must be cleaned up. A read-only DMG location must produce manual-install guidance. Do not grant administrator access for this updater.

The local native helper fixture tests replacement/relaunch of isolated accessory app bundles, not an installed user app upgrade. The opt-in public-release download test validates real HTTPS/CDN/checksum/mount/staging without installing the downloaded app. Future-version owner acceptance is separate from those tests. Ad-hoc signing is not Developer ID authentication; macOS can still restrict downloaded builds or request permissions again.

## Native quality, pause and black-output investigation (0.3, 2026-12-10)

1. Open the new dist/TutoFrame.app, select a display/window/region and Native/Retina, 30 fps. Record a visible non-protected app with small tutorial text for 15 seconds, then Stop. Check output pixel dimensions against the selected source. Native has an 8K bound and never upscales; 4K/1080p are optional lower bounds.
2. Record screen plus webcam and audio. The menu bar must show red REC with recorded duration. Pause: capture must stop, the elapsed recorded time freezes and the label becomes amber Paused after segment finalization. Resume, record another 10 seconds, then Stop. Play across the boundary: no paused-time black gap or silent interval, speech and camera remain synchronized. Check Sources preserves both segments and raw webcam tracks. Pause may render the current webcam segment before Resume becomes available; cancellation retains its sources.
3. Repeat Stop while paused and Stop during the pausing transition. Test a failed/disconnected device during Resume. Verify an error still permits Stop/recovery; no false Saved state or invisible active capture. Root project manifests are schema 2, with media/segment-N folders and per-webcam source manifests nested inside.
4. For the reported black video, compare the raw screen track and composed exports/tutorial.mp4 from the same session. Supply the affected file/folder path for local-only metadata and brightness diagnostics. No clip was available during implementation; synthetic pixel tests are not proof this owner incident is fixed. Do not delete old recordings. Protected content may be uncapturable under macOS; no protection is bypassed.
5. Confirm menu-bar color/REC text in the real system menu bar and Pause/Resume/Stop actions while another app is frontmost. Cmd+Shift+P and Cmd+Shift+R remain app-local keyboard shortcuts, not global listeners. Verify the new setup UI in English and Vietnamese at 920×660 and the default size.
