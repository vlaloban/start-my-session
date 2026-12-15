import Foundation

@main struct Test {
  @MainActor static func main() {
    let id = UUID().uuidString
    let prefs = UserDefaults(suiteName: id)!
    defer { prefs.removePersistentDomain(forName: id) }
    let now = Date(timeIntervalSince1970: 1_700_000_000)
    let s = Schedule(prefs: prefs, running: false)
    let a = s.accounts[0]
    let b = s.accounts[1]
    let next = b.plan.next
    precondition(a.plan.minutes == 310 && b.plan.minutes == 310)
    let late = Calendar.current.date(bySettingHour: 23, minute: 50, second: 0, of: now)!
    a.plan.setStart(late, now: late.addingTimeInterval(-60))
    precondition(a.plan.preview().map(clock) == ["23:50", "05:00", "10:10"])
    a.plan.minutes = 360
    a.togglePause()
    precondition(!a.due(late.addingTimeInterval(100000)))
    b.disconnect()
    precondition(!b.due(next.addingTimeInterval(100000)))
    let t = Schedule(prefs: prefs, running: false)
    precondition(t.accounts[0].plan.paused && t.accounts[0].plan.minutes == 360)
    precondition(!t.accounts[1].plan.connected && t.accounts[1].plan.minutes == 310)
    a.togglePause()
    let wake = a.plan.next.addingTimeInterval(44000)
    precondition(a.due(wake) && !a.due(wake) && a.plan.next > wake)
    precondition(b.plan.next == next)
    print("OK")
  }
}
