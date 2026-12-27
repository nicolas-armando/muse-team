import SwiftUI
import WebKit

@main struct Profiles {
  @MainActor static func main() async throws {
    _ = NSApplication.shared
    let js = try String(contentsOfFile: "Sources/quota.js", encoding: .utf8)
    let deck = Deck(test: true, script: js)
    let one = Account(name: "Test 1", color: 1)
    let two = Account(name: "Test 2", color: 2)
    let window = NSWindow(
      contentRect: NSMakeRect(0, 0, 1100, 710), styleMask: [.borderless], backing: .buffered,
      defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = NSHostingView(rootView: Root(deck: deck))
    func wait(_ check: () -> Bool) async throws {
      for _ in 0..<200 {
        if check() { return }
        try await Task.sleep(for: .milliseconds(200))
      }
      throw NSError(domain: deck.message ?? "Timeout", code: 1)
    }
    deck.commit(one)
    try await wait { deck.current?.login == true && deck.busy.isEmpty }
    precondition(deck.session?.web.configuration.websiteDataStore.identifier == one.id)
    _ = try await deck.session!.web.evaluateJavaScript("localStorage.setItem('sample','one');true")
    deck.commit(two)
    try await wait { deck.current?.login == true && deck.busy.isEmpty }
    precondition(deck.session?.web.configuration.websiteDataStore.identifier == two.id)
    let separate =
      try await deck.session!.web.evaluateJavaScript("localStorage.getItem('sample')===null")
      as? Bool
    precondition(separate == true)
    _ = try await deck.session!.web.evaluateJavaScript("localStorage.setItem('sample','two');true")
    print("PASS add and switch")
    deck.open(one.id)
    let first =
      try await deck.session!.web.evaluateJavaScript("localStorage.getItem('sample')") as? String
    precondition(first == "one")
    var update = one
    update.name = "Renamed"
    deck.commit(update)
    precondition(deck.current?.name == "Renamed")
    deck.remove(one)
    try await wait { deck.deleting.isEmpty }
    guard deck.message == nil else { throw NSError(domain: deck.message!, code: 2) }
    precondition(deck.accounts.count == 1 && deck.selected == nil)
    deck.open(two.id)
    let second =
      try await deck.session!.web.evaluateJavaScript("localStorage.getItem('sample')") as? String
    precondition(second == "two")
    print("PASS rename and removal isolation")
    deck.remove(two)
    try await wait { deck.deleting.isEmpty }
    precondition(deck.accounts.isEmpty)
    window.close()
    print("PASS clean up")
  }
}
