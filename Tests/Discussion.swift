import WebKit

@MainActor final class Fake: DiscussionChannel {
  var prompts = [String]()
  var refuse = false
  var closed = false
  func prepare() async throws { if refuse { throw GroupIssue("Fixture failure") } }
  func close() { closed = true }
  func reply(job: String, prompt: String) async throws -> String {
    prompts.append(prompt)
    try await Task.sleep(for: .milliseconds(65))
    return "Unique response from test \(job)"
  }
}
@main struct DiscussionTests {
  @MainActor static func main() async throws {
    let deck = Deck(test: true)
    deck.accounts = [Account(name: "Alpha", color: 0), Account(name: "Beta", color: 1)]
    var group = Room(name: "Test", members: deck.accounts.map(\.id))
    let tmp = URL(fileURLWithPath: "Build/test-\(UUID()).json")
    deck.groupFile = tmp
    defer { try? FileManager.default.removeItem(at: tmp) }
    try deck.storeRoom(group)
    let a = Fake()
    let b = Fake()
    let factory: @MainActor (Account) throws -> DiscussionChannel = { account in
      account.name == "Alpha" ? a : b
    }
    b.refuse = true
    deck.startDiscussion(group, topic: "Not sent", factory: factory)
    await deck.roomTask?.value
    precondition(a.prompts.isEmpty && deck.groups[0].turns.isEmpty)
    b.refuse = false
    deck.startDiscussion(group, topic: "First question", factory: factory)
    try await Task.sleep(for: .milliseconds(20))
    deck.drafts[group.id] = "NEW_QUESTION"
    deck.sendToRoom(group)
    await deck.roomTask?.value
    group = deck.groups[0]
    precondition(group.turns.count == 7 && a.prompts.count == 3 && b.prompts.count == 2)
    precondition(
      b.prompts[0].contains("NEW_QUESTION") && b.prompts[0].contains(group.turns[2].text))
    precondition(a.prompts[1].contains(group.turns[3].text))
    let after = Deck(test: true)
    after.groupFile = tmp
    after.loadGroups()
    precondition(after.groups[0].turns.count == 7)
    deck.startDiscussion(group, topic: "Stop here", factory: factory)
    try await Task.sleep(for: .milliseconds(20))
    deck.stopGroup()
    await deck.roomTask?.value
    precondition(a.closed && b.closed && b.prompts.count == 2 && deck.runningRoom == nil)
    precondition(deck.groups[0].turns.count == 8 && deck.groupError.contains("dihentikan"))
    print("PASS preflight, relay, mid-turn input, round limits, persistence and stop")
  }
}
