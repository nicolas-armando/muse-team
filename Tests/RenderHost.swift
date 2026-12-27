import SwiftUI
import WebKit

// Run in a macOS GUI session. No network or stored account data.
@main struct RenderHostCheck {
  @MainActor static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    Task { @MainActor in
      do {
        try await check()
        print("PASS: both mounted views have a visible, nonzero composer.")
        app.terminate(nil)
      } catch {
        print("FAIL:", error.localizedDescription)
        exit(1)
      }
    }
    app.run()
  }

  @MainActor static func check() async throws {
    let deck = Deck(test: true)
    let frame = NSMakeRect(40, 65, 320, 58)
    let win = NSWindow(
      contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
    win.isReleasedWhenClosed = false
    win.level = .floating
    win.contentView = NSHostingView(
      rootView: Text("Muse Team · Tes tampilan lokal")
        .frame(width: 320, height: 58).background(Color(nsColor: .windowBackgroundColor))
        .background {
          RoomBackground(deck: deck).frame(width: 48, height: 48).allowsHitTesting(false)
            .accessibilityHidden(true)
        })
    win.orderFrontRegardless()
    defer { win.close() }
    try await Task.sleep(for: .milliseconds(400))
    guard let host = deck.chatMount, host.window === win else {
      throw GroupIssue("Missing view host")
    }
    var views = [WKWebView]()
    for _ in 0..<2 {
      let config = WKWebViewConfiguration()
      config.websiteDataStore = .nonPersistent()
      let view = WKWebView(frame: NSMakeRect(0, 0, 1280, 820), configuration: config)
      host.addSubview(view)
      views.append(view)
      view.loadHTMLString(
        """
        <textarea style="display:none" placeholder="Message"></textarea>
        <script>
        function redraw() {document.querySelector('textarea').style.display = document.hidden ? 'none':'block'}
        document.addEventListener('visibilitychange', redraw);redraw()
        </script>
        """, baseURL: nil)
    }
    for view in views {
      var visible = false
      for _ in 0..<30 {
        try await Task.sleep(for: .milliseconds(100))
        if (try? await view.evaluateJavaScript(
          "!document.hidden && document.querySelector('textarea')?.offsetHeight>0")) as? Bool
          == true
        {
          visible = true
          break
        }
      }
      guard visible else { throw GroupIssue("Composer hidden") }
    }
  }
}
