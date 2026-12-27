import WebKit

@main struct CheckChat {
  @MainActor static func main() async throws {
    _ = NSApplication.shared
    let config = WKWebViewConfiguration()
    config.websiteDataStore = .nonPersistent()
    config.preferences.inactiveSchedulingPolicy = .none
    let web = WKWebView(frame: NSMakeRect(0, 0, 1100, 760), configuration: config)
    let source = try String(contentsOfFile: "Sources/SideChat.js", encoding: .utf8)
    web.loadHTMLString(
      """
      <meta http-equiv="Content-Security-Policy" content="default-src 'none'; style-src 'unsafe-inline';script-src 'unsafe-inline'">
      <style>textarea{width:650px;height:100px}button{width:100px;height:30px}main{width:900px}article{white-space:pre-wrap;width:780px}</style>
      <nav><button aria-label="New side chat" onclick="history.pushState({},'','/thread/new');document.getElementById('turns').innerHTML=''">New</button></nav>
      <main><section aria-label="Chat messages" data-testid="message-list" id="turns"><article data-message-author-role="assistant">DO NOT SHARE</article></section>
      <form onsubmit="return false"><textarea placeholder="Message"></textarea><button type="button" aria-label="Send message" id="submit">Send</button></form></main>
      <script>
      let count=0;
      document.getElementById('submit').onclick = ()=>{
        const turns=document.getElementById('turns');
        const input=document.querySelector('textarea');
        const add=(who,text)=>{let el=document.createElement('article');el.setAttribute('data-message-author-role',who);el.innerText=text;turns.appendChild(el)};
        add('user',input.value);input.value='';
        if(location.pathname==='/thread/new') history.replaceState({},'','/thread/fixture-id');
        count++;
        setTimeout(()=>add('assistant','Balasan simulasi dari Muse untuk giliran '+count+'. Ini hanya pengujian lokal di WebKit tanpa akun sungguhan.'),500);
      };
      </script>
      """, baseURL: URL(string: "https://muse.ai/")!)
    try await Task.sleep(for: .seconds(1))
    var id = "MT-1234"
    var prior = ""
    var side = "/"
    func call(_ op: String) async throws -> String {
      let prompt =
        "Muse Team \(id) diskusi grup, jawablah bersama. \n[Current question]\nApa contoh ide baru? Referensi \(id)\n(Please answer the \"Current question\" directly; do not repeat the bracketed headings above.)"
      let r =
        try await web.callAsyncJavaScript(
          source,
          arguments: [
            "jobId": id, "previous": prior, "operation": op, "promptText": prompt,
            "boundThreadUrl": side == "/thread/new" ? "" : "https://muse.ai" + side,
            "expectedPath": side, "wasDraft": side == "/thread/new",
          ], in: nil, contentWorld: .defaultClient) as! [String: Any]
      let state = r["state"] as! String
      print(op, state, r["path"] ?? "", r["text"] ?? "")
      if state == "done" {
        guard let text = r["text"] as? String, text.hasPrefix("Balasan simulasi"),
          !text.contains("DO NOT SHARE")
        else { throw NSError(domain: "wrong reply", code: 4) }
      }
      return state
    }
    func check(_ op: String, _ target: String) async throws {
      if try await call(op) != target {
        throw NSError(domain: "expected \(target) in \(op)", code: 1)
      }
    }
    try await check("compose", "unsafe")
    try await check("prepare", "wait")
    try await check("prepare", "ready")
    side = "/thread/new"
    for turn in 1...2 {
      try await check("compose", "written")
      try await check("send", "sent")
      try await check("send", "unsafe")
      try await Task.sleep(for: .seconds(1))
      try await check("poll", "wait")
      try await Task.sleep(for: .seconds(7))
      try await check("poll", "done")
      side = "/thread/fixture-id"
      prior = id
      id = "MT-more\(turn)"
    }
    _ = try await web.evaluateJavaScript("history.pushState({},'','/c/other')")
    try await check("compose", "unsafe")
    try await check("poll", "unsafe")
    print("PASS: main chat blocked, two rounds, duplicate and mismatched thread blocked.")
  }
}
