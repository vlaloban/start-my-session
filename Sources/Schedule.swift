import SwiftUI

struct Plan: Codable {
  var start: Date
  var next: Date
  var minutes: Int
  var paused: Bool
  var connected = true
  var interval: TimeInterval { Double(minutes) * 60 }
  func following(_ now: Date) -> Date {
    guard start <= now else { return start }
    return start.addingTimeInterval((floor(now.timeIntervalSince(start) / interval) + 1) * interval)
  }
  mutating func changeInterval(_ value: Int) {
    minutes = value
    next = following(Date())
  }
  func preview() -> [Date] { (0..<3).map { next.addingTimeInterval(Double($0) * interval) } }
  mutating func setStart(_ time: Date, now: Date = Date()) {
    let calendar = Calendar.current
    let parts = calendar.dateComponents([.hour, .minute], from: time)
    start = calendar.nextDate(after: now, matching: parts, matchingPolicy: .nextTime)!
    next = start
  }
}

func clock(_ date: Date) -> String {
  let c = Calendar.current.dateComponents([.hour, .minute], from: date)
  return String(format: "%02d:%02d", c.hour!, c.minute!)
}

@MainActor final class Account: ObservableObject {
  let p: Provider
  let prefs: UserDefaults
  @Published var plan: Plan {
    didSet { prefs.set(try? JSONEncoder().encode(plan), forKey: p.rawValue + "Plan") }
  }
  @Published var model: String {
    didSet { prefs.set(model, forKey: p.rawValue) }
  }
  @Published var auth: Int32?
  @Published var last: String?
  @Published var sending = false
  private var checking = false
  init(_ provider: Provider, prefs: UserDefaults) {
    p = provider
    self.prefs = prefs
    model = prefs.string(forKey: provider.rawValue) ?? provider.models[0]
    last = prefs.string(forKey: provider.rawValue + "Last")
    let key = provider.rawValue + "Plan"
    if let data = prefs.data(forKey: key),
      let saved = try? JSONDecoder().decode(Plan.self, from: data)
    {
      plan = saved
    } else {
      let minutes = 310
      let next = Date().addingTimeInterval(Double(minutes) * 60)
      plan = Plan(start: next, next: next, minutes: minutes, paused: false)
      prefs.set(try? JSONEncoder().encode(plan), forKey: key)
    }
  }
  var connected: Bool { plan.connected && auth == 0 }
  func togglePause() {
    plan.paused.toggle()
    if !plan.paused { plan.next = plan.following(Date()) }
  }
  func disconnect() {
    plan.connected = false
    auth = nil
  }
  func refresh(connect: Bool = false) {
    guard plan.connected || connect, !checking, !sending else { return }
    checking = true
    let provider = p
    Task {
      let code = await Task.detached { provider.run(nil).0 }.value
      checking = false
      guard plan.connected || connect else { return }
      if connect {
        plan.next = plan.following(Date())
        plan.connected = true
        if code == 81 { provider.login() }
      }
      auth = code
    }
  }
  func due(_ now: Date) -> Bool {
    guard plan.connected, !plan.paused, !sending, now >= plan.next else { return false }
    plan.next = plan.following(now)
    return true
  }
  func send() {
    guard plan.connected, !sending else { return }
    sending = true
    let provider = p
    let chosen = model
    Task {
      let (code, reply) = await Task.detached { provider.run(chosen) }.value
      sending = false
      auth = code == 80 || code == 81 ? code : 0
      let ok = code == 0 && reply.lowercased().contains("hello")
      last = (ok ? "Hello" : "Error") + " · " + clock(Date())
      prefs.set(last, forKey: p.rawValue + "Last")
    }
  }
}

@MainActor final class Schedule: ObservableObject {
  let accounts: [Account]
  var timer: Timer?
  init(prefs: UserDefaults = .standard, running: Bool = true) {
    accounts = Provider.allCases.map { Account($0, prefs: prefs) }
    guard running else { return }
    timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
      Task { @MainActor in self?.tick() }
    }
    tick()
  }
  func tick() {
    let now = Date()
    for a in accounts where a.due(now) { a.send() }
  }
  func refresh() { accounts.forEach { $0.refresh() } }
}
