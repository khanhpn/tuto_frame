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
    private func load() {
        let url = root.appendingPathComponent(page)
        if root.isFileURL { web.loadFileURL(url, allowingReadAccessTo: root) }
        else { web.load(URLRequest(url: url)) }
    }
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
          const comparison = document.querySelector('.comparison-table');
          if (comparison) {
            assert(comparison.caption && comparison.querySelectorAll('th[scope="col"]').length === 5, 'Comparison header associations missing');
            assert(comparison.querySelectorAll('tbody th[scope="row"]').length === 8, 'Comparison row labels missing');
            assert(comparison.querySelectorAll('tbody td').length === 32, 'Comparison cells missing');
            ['price','download','installed','resources','startup','export','output'].forEach(key => assert(comparison.querySelector('[data-comparison-criterion="'+key+'"]'), 'Missing criterion: '+key));
            assert(comparison.querySelector('[href="https://screen.studio/pricing"]') && comparison.querySelector('[href="https://www.loom.com/pricing"]'), 'Official pricing sources missing');
          }
          assert(document.querySelector('a[href*="/releases/download/v"]').href.endsWith('/TutoFrame-arm64.dmg'), 'Installer link missing');
          document.querySelectorAll('[data-en], [data-vi]').forEach(element => assert(element.dataset.en && element.dataset.vi, 'Incomplete bilingual copy'));
          document.querySelectorAll('a[href]').forEach(link => {
            const target = new URL(link.href);
            if (target.origin === location.origin && target.pathname === location.pathname && target.hash) assert(document.getElementById(decodeURIComponent(target.hash.slice(1))), 'Broken page anchor ' + target.hash);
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
        if !root.isFileURL {
            _ = try await web.callAsyncJavaScript("""
            return await Promise.all(Array.from(document.querySelectorAll('img[src],script[src],link[href],a[href]')).map(e => e.src || e.href).filter(u => u && new URL(u).origin === location.origin).map(async u => { const r = await fetch(u); if (!r.ok) throw Error('Missing HTTP asset: ' + u); })).then(() => true);
            """, arguments: [:], in: nil, contentWorld: .page)
        }
        let references = try await web.evaluateJavaScript(#"Array.from(document.querySelectorAll('[src],a[href],link[href]')).map(e => e.src || e.href).filter(u => u && u.startsWith('file:'))"#) as? [String] ?? []
        for reference in references {
            guard let url = URL(string: reference), FileManager.default.fileExists(atPath: url.path) else { throw CheckFailure(message: "Missing local reference: \(reference)") }
        }
        for width in [1440, 1024, 768, 600, 390, 320] {
            let height = width <= 600 ? 844 : 900
            window.setContentSize(CGSize(width: width, height: height))
            web.frame = CGRect(x: 0, y: 0, width: width, height: height)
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
                  const comparison = document.querySelector('.comparison-table');
                  if (comparison) {
                    const labels = comparison.querySelectorAll('.mobile-table-label');
                    if (labels.length !== 32) throw Error('Comparison mobile tool labels missing');
                    if (innerWidth <= 850 && Array.from(labels).some(e => getComputedStyle(e).display === 'none')) throw Error('Comparison mobile labels hidden');
                  }
                  if (innerWidth <= 600) {
                    const button = document.querySelector('[data-menu-toggle]');
                    button.click();
                    if (button.getAttribute('aria-expanded') !== 'true' || getComputedStyle(document.getElementById('navigation')).display === 'none') throw Error('Mobile navigation cannot open');
                    if (document.activeElement !== document.querySelector('#navigation a')) throw Error('Keyboard focus skipped the opened menu');
                    document.dispatchEvent(new KeyboardEvent('keydown', {key: 'Escape'}));
                    if (button.getAttribute('aria-expanded') !== 'false') throw Error('Mobile navigation cannot close');
                    button.blur();
                  }
                })();
                """#)
                if width == 1440 && language == "en" || width == 390 && language == "vi" {
                    try await snapshot("\(page == "index.html" ? "home" : "guide")-\(width)-\(language)")
                }
            }
        }
        try await evaluate(#"""
        (() => {
          const assert = (c,m) => { if (!c) throw Error(m); };
          assert(!document.querySelector('.eyebrow,.kicker,.release-pill,.floating-note,.mini-tags'), 'Decorative marketing chrome found');
          document.querySelectorAll('h2,h3,p,dd,summary,figcaption').forEach(e => {
            assert([14,16,32].includes(parseFloat(getComputedStyle(e).fontSize)), 'Unexpected body type size');
          });
          const rgb = s => (s.match(/[\d.]+/g) || []).map(Number);
          const composite = (a,b) => { const t = a.length > 3 ? a[3] : 1; return [0,1,2].map(i => a[i]*t+b[i]*(1-t)); };
          const background = e => {
            if (!e) return [255,255,255];
            const c = rgb(getComputedStyle(e).backgroundColor);
            return composite(c,background(e.parentElement));
          };
          const luminance = a => a.map(c => { c /= 255; return c <= .04045 ? c/12.92 : ((c+.055)/1.055)**2.4; }).reduce((s,c,i) => s+c*[.2126,.7152,.0722][i],0);
          document.querySelectorAll('p,h1,h2,h3,dt,dd,summary,figcaption,a,button,strong,code,span').forEach(e => {
            if (!e.getClientRects().length || !e.textContent.trim() || e.closest('svg')) return;
            const style = getComputedStyle(e), fg = luminance(rgb(style.color)), bg = luminance(background(e));
            const ratio = (Math.max(fg,bg)+.05)/(Math.min(fg,bg)+.05);
            const large = parseFloat(style.fontSize) >= 24 || (parseFloat(style.fontSize) >= 18.66 && parseInt(style.fontWeight) >= 700);
            assert(ratio >= (large ? 3 : 4.5), 'Text contrast below AA: '+e.tagName+' '+e.textContent.slice(0,40)+' '+ratio);
          });
        })();
        """#)
        if page == "index.html" {
            for width in [1440, 390] {
                let height = width == 390 ? 844 : 900
                window.setContentSize(CGSize(width: width, height: height)); web.frame.size = CGSize(width: width, height: height)
                try await evaluate("applyLanguage('\(width == 390 ? "vi" : "en")')")
                for identifier in ["lightweight", "compare", "features", "workspace", "language", "privacy", "steps", "faq", "download"] {
                    try await evaluate("document.getElementById('\(identifier)').scrollIntoView({behavior:'instant'})")
                    try await Task.sleep(for: .milliseconds(100))
                    try await snapshot(width == 1440 ? identifier : "\(identifier)-mobile")
                    if identifier == "compare" {
                        try await evaluate("document.querySelector('[data-comparison-criterion=output]').scrollIntoView({behavior:'instant',block:'end'})")
                        try await Task.sleep(for: .milliseconds(100))
                        try await snapshot(width == 1440 ? "compare-output" : "compare-output-mobile")
                    }
                }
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
        let argument = CommandLine.arguments[1]
        let root = argument.hasPrefix("http://127.0.0.1:") ? URL(string: argument) ?? URL(fileURLWithPath: argument) : URL(fileURLWithPath: argument).standardizedFileURL
        let snapshots = URL(fileURLWithPath: CommandLine.arguments[2]).standardizedFileURL
        try FileManager.default.createDirectory(at: snapshots, withIntermediateDirectories: true)
        _ = NSApplication.shared; NSApp.setActivationPolicy(.accessory)
        let check = SiteCheck(root: root, snapshots: snapshots)
        check.start()
        DispatchQueue.main.asyncAfter(deadline: .now() + 45) { fputs("Pages WebKit check timeout\n", stderr); exit(1) }
        withExtendedLifetime(check) { NSApp.run() }
    }
}
