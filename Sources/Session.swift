import WebKit

@MainActor
final class Session: NSObject, ObservableObject, WKNavigationDelegate, WKUIDelegate,
  NSWindowDelegate
{
  static let root = URL(string: "https://muse.ai/")!
  let web: WKWebView
  var opened = false
  var ready: (() -> Void)?
  @Published var host = "muse.ai"
  @Published var failure: String?
  @Published var loading = true
  @Published var back = false
  @Published var forward = false
  private var windows = [NSWindow]()
  private var stopped = false
  private var version = 0
  private var pending: Task<Void, Never>?
  private var observers: [NSKeyValueObservation] = []
  init(id: UUID, script: String? = nil) {
    let config = WKWebViewConfiguration()
    config.websiteDataStore = WKWebsiteDataStore(forIdentifier: id)
    config.preferences.isElementFullscreenEnabled = true
    let source =
      script ?? Bundle.main.url(forResource: "quota", withExtension: "js").flatMap {
        try? String(contentsOf: $0, encoding: .utf8)
      } ?? ""
    config.userContentController.addUserScript(
      WKUserScript(source: source, injectionTime: .atDocumentStart, forMainFrameOnly: true))
    web = WKWebView(frame: NSRect(x: 0, y: 0, width: 1000, height: 760), configuration: config)
    super.init()
    web.uiDelegate = self
    web.navigationDelegate = self
    web.allowsBackForwardNavigationGestures = true
    observers = [
      web.observe(\.canGoBack) { [weak self] _, _ in
        Task { @MainActor in if let self { self.back = self.web.canGoBack } }
      },
      web.observe(\.canGoForward) { [weak self] _, _ in
        Task { @MainActor in if let self { self.forward = self.web.canGoForward } }
      },
    ]
  }
  func home() { web.load(URLRequest(url: Self.root)) }
  func reload() { if failure != nil || web.url == nil { home() } else { web.reload() } }
  func dispose() {
    stopped = true
    observers.removeAll()
    pending?.cancel()
    ready = nil
    for window in windows {
      window.delegate = nil
      window.close()
    }
    windows = []
    web.stopLoading()
    web.uiDelegate = nil
    web.navigationDelegate = nil
    web.removeFromSuperview()
  }
  func read() async -> Readout? {
    for _ in 0..<80 {
      if stopped || failure != nil { return nil }
      if !web.isLoading && web.url != nil { break }
      try? await Task.sleep(for: .milliseconds(200))
    }
    guard !stopped, !web.isLoading, web.url?.scheme == "https", web.url?.host == "muse.ai" else {
      return nil
    }
    let requested = version
    let js = "return JSON.stringify(await window.__deckReadQuota?.() || {})"
    for attempt in 0..<3 {
      try? await Task.sleep(for: .milliseconds(attempt == 0 ? 350 : 1500))
      guard !stopped, version == requested else { return nil }
      if let json = try? await web.callAsyncJavaScript(
        js, arguments: [:], in: nil, contentWorld: .page) as? String,
        let value = try? JSONDecoder().decode(Readout.self, from: Data(json.utf8)),
        !stopped, version == requested, value.login == true || value.data != nil
      {
        return value
      }
    }
    return nil
  }
  func webView(
    _ view: WKWebView, decidePolicyFor nav: WKNavigationAction,
    decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
  ) {
    guard let url = nav.request.url else {
      decisionHandler(.cancel)
      return
    }
    let allowed =
      url.scheme == "https" || url.absoluteString == "about:blank"
      || nav.targetFrame?.isMainFrame == false
    decisionHandler(allowed ? .allow : .cancel)
  }
  func webView(_ view: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
    if view === web {
      failure = nil
      loading = true
      version += 1
    }
  }
  func webView(_ view: WKWebView, didCommit navigation: WKNavigation!) {
    let origin = view.url?.host ?? "…"
    if view === web { host = origin } else { view.window?.title = origin }
  }
  func webView(_ view: WKWebView, didFinish navigation: WKNavigation!) {
    if view === web {
      loading = false
      back = view.canGoBack
      forward = view.canGoForward
    }
    pending?.cancel()
    pending = Task { [weak self] in
      try? await Task.sleep(for: .seconds(1))
      if !Task.isCancelled { self?.ready?() }
    }
  }
  private func failed(_ view: WKWebView, _ error: Error) {
    guard view === web, (error as NSError).code != NSURLErrorCancelled else { return }
    failure = error.localizedDescription
    loading = false
  }
  func webView(_ v: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
    failed(v, error)
  }
  func webView(
    _ v: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error
  ) { failed(v, error) }
  func webViewWebContentProcessDidTerminate(_ view: WKWebView) {
    if view === web {
      failure = "Halaman perlu dimuat ulang."
      loading = false
    }
  }
  func webView(
    _ parent: WKWebView, createWebViewWith config: WKWebViewConfiguration,
    for nav: WKNavigationAction, windowFeatures: WKWindowFeatures
  ) -> WKWebView? {
    guard opened, !stopped, parent.window?.isVisible == true,
      nav.request.url == nil || nav.request.url?.scheme == "https"
        || nav.request.url?.absoluteString == "about:blank"
    else { return nil }
    let popup = WKWebView(frame: .zero, configuration: config)
    popup.uiDelegate = self
    popup.navigationDelegate = self
    let win = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 720, height: 700),
      styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false
    )
    win.isReleasedWhenClosed = false
    win.title = nav.request.url?.host ?? "Muse Team"
    win.delegate = self
    win.contentView = popup
    windows.append(win)
    win.center()
    win.makeKeyAndOrderFront(nil)
    return popup
  }
  func webViewDidClose(_ view: WKWebView) { if view !== web { view.window?.close() } }
  func windowWillClose(_ notification: Notification) {
    windows.removeAll { $0 === notification.object as? NSWindow }
    ready?()
  }
  func webView(
    _ v: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
    initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void
  ) {
    guard let window = v.window, window.isKeyWindow else {
      completionHandler(nil)
      return
    }
    let panel = NSOpenPanel()
    panel.allowsMultipleSelection = parameters.allowsMultipleSelection
    panel.canChooseDirectories = parameters.allowsDirectories
    panel.beginSheetModal(for: window) { answer in
      completionHandler(answer == .OK ? panel.urls : nil)
    }
  }
}
