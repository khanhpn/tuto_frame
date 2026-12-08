import AppKit
import WebKit

/// Local WebKit acceptance checks. No third-party runtime or network service is used.
@MainActor final class SiteCheck: NSObject, WKNavigationDelegate {
    private let root: URL
    private let snapshots: URL
    private let web: WKWebView
    private let window: NSWindow
    private var page = "index.html"
    init(root: URL, snapshots: URL) {
        self.root = root; self.snapshots = snapshots
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        web = WKWebView(frame: CGRect(x: 0, y: 0, width: 1440, height: 1000), configuration: configuration)
        window = NSWindow(contentRect: web.frame, styleMask: [.titled], backing: .buffered, defer: false)
        super.init()
        window.contentView = web; web.navigationDelegate = self
    }
    func start() { window.orderFrontRegardless(); load() }
    private func load() { web.loadFileURL(root.appendingPathComponent(page), allowingReadAccessTo: root) }
    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { fail(error) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { fail(error) }
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        Task { @MainActor in
            do {
                try await Task.sleep(for: .milliseconds(400))
                try await inspect()
                if page == "index.html" { page = "guide.html"; load() }
                else { print("Pages WebKit acceptance: PASS (2 pages × 6 widths × 2 languages, navigation, appearance, FAQ, links and assets)"); window.orderOut(nil); NSApp.terminate(nil) }
            } catch { fail(error) }
        }
    }
    private func evaluate(_ script: String) async throws { _ = try await web.evaluateJavaScript(script) }
    private func inspect() async throws {
        try await evaluate(#"""
        document.querySelectorAll('img').forEach(image => image.loading = 'eager');
        (() => {
          const assert = (condition, message) => { if (!condition) throw Error(message); };
          assert(document.querySelectorAll('h1').length === 1, 'One primary heading required');
          assert(!document.body.textContent.includes('{{'), 'Unresolved version placeholder');
          assert(document.querySelector('a[href*="/releases/download/v"]').href.endsWith('/TutoFrame-arm64.dmg'), 'Installer link missing');
          document.querySelectorAll('[data-en], [data-vi]').forEach(element => assert(element.dataset.en && element.dataset.vi, 'Incomplete bilingual copy'));
          document.querySelectorAll('a[href]').forEach(link => {
            const target = new URL(link.href);
            if (target.protocol === 'file:' && target.pathname === location.pathname && target.hash) assert(document.getElementById(decodeURIComponent(target.hash.slice(1))), 'Broken page anchor ' + target.hash);
          });
          if (document.querySelector('[data-app-preview]')) {
            document.querySelector('[data-appearance="light"]').click();
            assert(document.querySelector('[data-app-preview]').src.endsWith('dashboard-light.png'), 'Light preview did not switch');
            assert(document.querySelector('[data-appearance="light"]').getAttribute('aria-pressed') === 'true', 'Appearance accessibility state missing');
            document.querySelector('[data-appearance="dark"]').click();
            assert(document.querySelector('[data-app-preview]').src.endsWith('dashboard-dark.png'), 'Dark preview did not switch');
            const faq = document.querySelector('details.faq'); faq.open = true; assert(faq.open, 'FAQ cannot open'); faq.open = false;
          }
          const before = document.documentElement.lang;
          document.querySelector('[data-language-toggle]').click();
          assert(document.documentElement.lang !== before, 'Language toggle failed');
        })();
        """#)
        // Check every local HTML, stylesheet, script, icon and image exists without fetching external links.
        let references = try await web.evaluateJavaScript(#"Array.from(document.querySelectorAll('[src],a[href],link[href]')).map(e => e.src || e.href).filter(u => u && u.startsWith('file:'))"#) as? [String] ?? []
        for reference in references {
            guard let url = URL(string: reference), FileManager.default.fileExists(atPath: url.path) else { throw CheckFailure(message: "Missing local reference: \(reference)") }
        }
        for width in [1440, 1024, 768, 600, 390, 320] {
            window.setContentSize(CGSize(width: width, height: 1000))
            web.frame = CGRect(x: 0, y: 0, width: width, height: 1000)
            for language in ["en", "vi"] {
                try await evaluate("applyLanguage('\(language)'); window.scrollTo(0,0)")
                try await Task.sleep(for: .milliseconds(100))
                try await evaluate(#"""
                (() => {
                  if (document.documentElement.scrollWidth > innerWidth + 1) throw Error('Horizontal overflow: ' + innerWidth + '/' + document.documentElement.lang);
                  document.querySelectorAll('img').forEach(image => {
                    if (!image.complete || image.naturalWidth === 0) throw Error('Image failed to load');
                    const bounds = image.getBoundingClientRect();
                    if (getComputedStyle(image).objectFit === 'fill' && Math.abs(bounds.width / bounds.height - image.naturalWidth / image.naturalHeight) > 0.06) throw Error('Image aspect ratio distorted');
                  });
                  if (innerWidth <= 600) {
                    const button = document.querySelector('[data-menu-toggle]');
                    button.click();
                    if (button.getAttribute('aria-expanded') !== 'true' || getComputedStyle(document.getElementById('navigation')).display === 'none') throw Error('Mobile navigation cannot open');
                    if (document.activeElement !== document.querySelector('#navigation a')) throw Error('Keyboard focus skipped the opened menu');
                    document.dispatchEvent(new KeyboardEvent('keydown', {key: 'Escape'}));
                    if (button.getAttribute('aria-expanded') !== 'false') throw Error('Mobile navigation cannot close');
                  }
                })();
                """#)
                if width == 1440 && language == "en" || width == 390 && language == "vi" {
                    try await snapshot("\(page == "index.html" ? "home" : "guide")-\(width)-\(language)")
                }
            }
        }
        if page == "index.html" {
            window.setContentSize(CGSize(width: 1440, height: 1000)); web.frame.size = CGSize(width: 1440, height: 1000)
            try await evaluate("applyLanguage('en')")
            for identifier in ["features", "workspace", "faq"] {
                try await evaluate("document.getElementById('\(identifier)').scrollIntoView({behavior:'instant'})")
                try await Task.sleep(for: .milliseconds(100))
                try await snapshot(identifier)
            }
        }
    }
    private func snapshot(_ name: String) async throws {
        let image = try await web.takeSnapshot(configuration: nil)
        guard let tiff = image.tiffRepresentation, let bitmap = NSBitmapImageRep(data: tiff), let png = bitmap.representation(using: .png, properties: [:]) else { throw CheckFailure(message: "Snapshot failed") }
        try png.write(to: snapshots.appendingPathComponent(name + ".png"))
    }
    private func fail(_ error: Error) { fputs("Pages WebKit check failed: \(error)\n", stderr); exit(1) }
}
private struct CheckFailure: Error { let message: String }
@main struct SiteCheckMain {
    @MainActor static func main() throws {
        guard CommandLine.arguments.count == 3 else { throw CheckFailure(message: "Pass generated site and snapshot directories") }
        let root = URL(fileURLWithPath: CommandLine.arguments[1]).standardizedFileURL
        let snapshots = URL(fileURLWithPath: CommandLine.arguments[2]).standardizedFileURL
        try FileManager.default.createDirectory(at: snapshots, withIntermediateDirectories: true)
        _ = NSApplication.shared; NSApp.setActivationPolicy(.accessory)
        let check = SiteCheck(root: root, snapshots: snapshots)
        check.start()
        DispatchQueue.main.asyncAfter(deadline: .now() + 45) { fputs("Pages WebKit check timeout\n", stderr); exit(1) }
        withExtendedLifetime(check) { NSApp.run() }
    }
}
