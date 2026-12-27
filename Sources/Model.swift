import SwiftUI
import WebKit

struct Quota: Codable, Equatable {
  let plan: String
  let left: Double?
  let value: String
  let extra: Double?
  let extraText: String
  let reset: Double?
  let footer: String
  var tokenBalance: String? {
    // Retain Muse's abbreviated units. Invoices and local estimates aren't used.
    if let match = extraText.firstMatch(of: /([0-9][0-9.,]*[KMBT]?)\s+tokens?\s+left/.ignoresCase())
    {
      return String(match.1)
    }
    if let match = extraText.firstMatch(of: /^([0-9][0-9.,]*[KMBT]?)\s+tokens?$/.ignoresCase()) {
      return String(match.1)
    }
    return nil
  }
}
struct Readout: Decodable {
  var login: Bool?
  var data: Quota?
}
struct Account: Identifiable, Codable, Equatable {
  var id = UUID()
  var name: String
  var color: Int
  var quota: Quota?
  var updated: Date?
  var login = false
  var initials: String {
    let words = name.split(whereSeparator: { !$0.isLetter && !$0.isNumber })
    return
      (words.count > 1
      ? words.prefix(2).map { String($0.prefix(1)) }.joined() : String(name.prefix(2))).uppercased()
  }
  var stale: Bool {
    guard let updated else { return true }
    if let timestamp = quota?.reset, Date(timeIntervalSince1970: timestamp) < Date() { return true }
    return Date().timeIntervalSince(updated) > 600
  }
  var low: Bool { !stale && (quota?.left ?? 101) <= 15 }
}

@MainActor
final class Deck: ObservableObject {
  @Published var accounts = [Account]()
  @Published var selected: UUID?
  @Published var busy = Set<UUID>()
  @Published var notes = [UUID: String]()
  @Published var message: String?
  @Published var sidebar = false
  @Published var edit: Account?
  @Published var removing: Account?
  @Published var deleting = Set<UUID>()
  @Published var search = ""
  @Published var groups = [Room]()
  @Published var inGroups = false
  @Published var roomID: UUID?
  @Published var acceptingInput = false
  @Published var runningRoom: UUID?
  @Published var groupStatus = ""
  @Published var groupError = ""
  @Published var lastGroupIssue: UUID?
  @Published var editingRoom: Room?
  @Published var drafts = [UUID: String]()
  weak var chatMount: ChatMount?
  var groupFile: URL?
  var roomTask: Task<Void, Never>?
  var groupReadFailed = false
  private var sessions = [UUID: Session]()
  private var queue = [UUID]()
  private var file: URL?
  private var writable = true
  private let script: String?
  var current: Account? { accounts.first { $0.id == selected } }
  var session: Session? { selected.flatMap { sessions[$0] } }
  var filtered: [Account] {
    search.isEmpty ? accounts : accounts.filter { $0.name.localizedCaseInsensitiveContains(search) }
  }
  init(test: Bool = false, script: String? = nil) {
    self.script = script
    if test { return }
    do {
      let dir = try FileManager.default.url(
        for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
      )
      .appendingPathComponent("Muse Deck", isDirectory: true)
      try FileManager.default.createDirectory(
        at: dir, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
      let url = dir.appendingPathComponent("profiles.json")
      file = url
      groupFile = dir.appendingPathComponent("groups.json")
      loadGroups()
      if FileManager.default.fileExists(atPath: url.path) {
        accounts = try JSONDecoder().decode([Account].self, from: Data(contentsOf: url))
      }
    } catch {
      writable = false
      message =
        "Data profil tidak bisa dibuka. File asli tetap tersimpan. " + error.localizedDescription
    }
  }
  @discardableResult private func save(_ list: [Account]) -> Bool {
    guard writable else {
      message = "Data profil tidak bisa ditulis. Periksa folder Application Support/Muse Deck."
      return false
    }
    do {
      if let file { try JSONEncoder().encode(list).write(to: file, options: .atomic) }
      accounts = list
      return true
    } catch {
      message = error.localizedDescription
      return false
    }
  }
  func add() { edit = Account(name: "", color: accounts.count % 6) }
  func commit(_ account: Account) {
    var list = accounts
    if let i = list.firstIndex(where: { $0.id == account.id }) {
      list[i].name = account.name
      list[i].color = account.color
      if save(list) {
        edit = nil
        search = ""
      }
    } else if save(list + [account]) {
      edit = nil
      search = ""
      open(account.id)
    }
  }
  private func get(_ id: UUID) -> Session {
    if let s = sessions[id] { return s }
    let s = Session(id: id, script: script)
    sessions[id] = s
    s.ready = { [weak self, weak s] in
      guard let self, let s, self.sessions[id] === s else { return }
      self.refresh(id)
    }
    s.home()
    return s
  }
  func open(_ id: UUID) {
    guard accounts.contains(where: { $0.id == id }), !deleting.contains(id) else { return }
    let s = get(id)
    s.opened = true
    inGroups = false
    selected = id
    if s.failure != nil { s.home() } else if !s.web.isLoading { refresh(id) }
  }
  func home() {
    inGroups = false
    selected = nil
    sidebar = false
  }
  func refreshAll() {
    for a in accounts
    where !queue.contains(a.id) && !busy.contains(a.id) && !deleting.contains(a.id) {
      queue.append(a.id)
    }
    pump()
  }
  private func pump() {
    while busy.count < 2 && !queue.isEmpty {
      let id = queue.removeFirst()
      refresh(id)
    }
  }
  func refresh(_ id: UUID) {
    guard !busy.contains(id), !deleting.contains(id), accounts.contains(where: { $0.id == id })
    else { return }
    busy.insert(id)
    queue.removeAll { $0 == id }
    let s = get(id)
    Task { [weak self, weak s] in
      guard let self, let s else { return }
      let result = await s.read()
      guard self.sessions[id] === s else { return }
      if let i = self.accounts.firstIndex(where: { $0.id == id }) {
        var list = self.accounts
        if let q = result?.data {
          list[i].quota = q
          list[i].updated = Date()
          list[i].login = false
          self.notes[id] = nil
        } else if result?.login == true {
          list[i].quota = nil
          list[i].updated = nil
          list[i].login = true
          self.notes[id] = nil
        } else {
          if s.failure == nil { list[i].login = false }
          self.notes[id] = s.failure != nil ? "Koneksi gagal" : "Kuota belum terbaca"
        }
        if list != self.accounts { self.save(list) }
      }
      self.busy.remove(id)
      if !s.opened {
        self.sessions.removeValue(forKey: id)?.dispose()
      }
      self.pump()
    }
  }
  func remove(_ account: Account) {
    let id = account.id
    guard !deleting.contains(id), accounts.contains(where: { $0.id == id }) else { return }
    if let runningRoom, groups.first(where: { $0.id == runningRoom })?.members.contains(id) == true
    {
      message = "Hentikan diskusi sebelum menghapus akun ini."
      return
    }
    if selected == id { home() }
    deleting.insert(id)
    queue.removeAll { $0 == id }
    sessions.removeValue(forKey: id)?.dispose()
    busy.remove(id)
    notes[id] = nil
    pump()
    Task {
      try? await Task.sleep(for: .milliseconds(450))
      do {
        for attempt in 0...8 {
          do {
            try await WKWebsiteDataStore.remove(forIdentifier: id)
            break
          } catch {
            if attempt == 8 { throw error }
            try await Task.sleep(for: .seconds(1.6))
          }
        }
        save(accounts.filter { $0.id != id })
        search = ""
      } catch {
        message =
          "Gagal membersihkan sesi. Coba lagi setelah aplikasi dibuka ulang. "
          + error.localizedDescription
      }
      deleting.remove(id)
    }
  }
}
