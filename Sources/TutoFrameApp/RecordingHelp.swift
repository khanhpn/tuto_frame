/// Shared copy for native tooltips and the expandable recording guide.
enum RecordingHelp {
    static let codec = "H.264 works with more players and editors. HEVC can make smaller files at similar quality, but needs compatible playback. Quality is automatic."
    static let frameRate = "30 fps is a good starting point for tutorials. 24 fps captures fewer frames. 60 fps makes motion smoother but can increase processing and file size."
    static let countdown = "Wait 3, 5 or 10 seconds before capture starts, giving you time to switch to the app you want to show. Off starts without a countdown."
    static let output = "Video is saved as MP4, fitted within 1920×1080 without enlarging the source. Bitrate and quality are chosen automatically by the native recorder."
    static let systemAudio = "Record sounds played by your Mac, such as app audio. Turn this off if you only need your voice."
    static let microphone = "Record your voice from the selected microphone. Requires separate Microphone permission; headphones help avoid feedback when recording system audio."
    static let cursor = "Include the pointer in the screen recording so viewers can follow your actions."
    static let position = "Choose the webcam corner used in the exported video. Dragging the floating preview only changes where you see it while recording."
}
