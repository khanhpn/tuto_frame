import AppKit
let expected = URL(fileURLWithPath: CommandLine.arguments[1]).standardizedFileURL
let running = NSRunningApplication.runningApplications(withBundleIdentifier: "com.khanhpham.tutoframe")
if running.contains(where: { !$0.isTerminated && $0.bundleURL?.standardizedFileURL == expected }) {
    fputs("Quit the running TutoFrame app before replacing its bundle.\n", stderr)
    exit(73)
}
