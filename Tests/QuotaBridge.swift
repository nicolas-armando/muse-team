import WebKit

@main struct QuotaBridge {
  @MainActor static func main() async throws {
    _ = NSApplication.shared
    let id = UUID()
    try await run(id)
    try await Task.sleep(for: .seconds(1))
    try await WKWebsiteDataStore.remove(forIdentifier: id)
  }
  @MainActor static func run(_ id: UUID) async throws {
    let script = try String(contentsOfFile: "Sources/quota.js", encoding: .utf8)
    let s = Session(id: id, script: script)
    s.web.loadHTMLString(
      """
      <html><body><div role="dialog">Free plan<br>Used 37%<br>Additional tokens<br>4% remaining</div></body></html>
      """, baseURL: Session.root)
    let q = await s.read()?.data
    guard q?.left == 63, q?.extra == 4 else { throw NSError(domain: "Quota fixture", code: 1) }
    print("PASS WebKit → Swift quota model")
    s.dispose()
  }
}
