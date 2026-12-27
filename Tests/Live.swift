import WebKit

@main struct Live {
  @MainActor static func main() async throws {
    _ = NSApplication.shared
    let ids = [UUID(), UUID()]
    try await run(ids)
    try await Task.sleep(for: .seconds(1))
    for id in ids { try await WKWebsiteDataStore.remove(forIdentifier: id) }
  }
  @MainActor static func run(_ ids: [UUID]) async throws {
    let js = try String(contentsOfFile: "Sources/quota.js", encoding: .utf8)
    let a = Session(id: ids[0], script: js)
    let b = Session(id: ids[1], script: js)
    a.home()
    b.home()
    let result = await a.read()
    print("login:", result?.login as Any, "error:", a.failure as Any)
    for _ in 0..<80 where b.web.isLoading { try await Task.sleep(for: .milliseconds(250)) }
    let status = try await a.web.evaluateJavaScript(
      "[location.origin, document.title,typeof __deckReadQuota,document.querySelectorAll('input').length,document.body.innerText.slice(0,250)]"
    )
    print(status as Any)
    precondition(a.web.url?.host == "muse.ai")
    precondition(b.web.url?.host == "muse.ai")
    _ = try await a.web.evaluateJavaScript("localStorage.setItem('deckTest','alpha');true")
    _ = try await b.web.evaluateJavaScript("localStorage.setItem('deckTest','beta');true")
    let check = try await a.web.evaluateJavaScript("localStorage.getItem('deckTest')") as? String
    precondition(check == "alpha")
    print("PASS isolation")
    a.dispose()
    b.dispose()
  }
}
