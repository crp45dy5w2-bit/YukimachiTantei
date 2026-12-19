import SwiftUI

/// 調査のようすと、報告書、事件簿
@MainActor
final class Casebook: ObservableObject {
    enum Phase { case waiting, investigating, report }

    @Published private(set) var phase = Phase.waiting
    @Published private(set) var status = ""
    @Published private(set) var message: String?
    @Published private(set) var report: [Story] = []
    @Published private(set) var clues: [Story] = []
    @Published private(set) var failed: [String] = []
    @Published private(set) var kept: [Story] = [] { didSet { save(kept, "kept") } }
    @Published private(set) var firstNumber = 1
    @Published private(set) var reportDate: Date?
    @Published var page = 0
    /// 増えるたびに雪が舞う
    @Published private(set) var gusts = 0
    /// 探偵の歩き。始めた時刻と向き
    @Published private(set) var walk = Walk()

    struct Walk: Equatable {
        var start: Date?
        var toRight = true
    }

    private let defaults = UserDefaults.standard
    /// もう報告した話（同じ話を二度出さない）
    private var reported: [String]
    private var found: (stories: [Story], at: Date)?
    private var stepTimer: Timer?

    init() {
        reported = defaults.stringArray(forKey: "reported") ?? []
        kept = load("kept")
        report = load("report")
        firstNumber = max(1, defaults.integer(forKey: "firstNumber"))
        reportDate = defaults.object(forKey: "reportDate") as? Date
    }

    var hasReport: Bool { !report.isEmpty }

    // MARK: 調査

    func investigate() {
        guard phase != .investigating else { return }
        message = nil
        failed = []
        phase = .investigating
        gusts += 1
        startWalking()
        Task {
            let began = Date()
            var failures: [String] = [], reached = 1
            let stories: [Story]
            if let found, Date().timeIntervalSince(found.at) < 600 {
                // さっき見てきたばかりなら、サイトには行かず、手元の手がかりから
                status = "さっき集めた手がかりを、見直しています"
                stories = found.stories
            } else {
                let r = await Investigator.investigate { self.status = $0 }
                stories = r.stories
                failures = r.failed
                reached = r.reached
                if reached > 0 { found = (stories, Date()) }
            }
            let rest = Town.crossing - Date().timeIntervalSince(began)
            if rest > 0 { try? await Task.sleep(for: .seconds(rest)) }
            finish(stories, failures, reached)
        }
    }

    private func finish(_ stories: [Story], _ failures: [String], _ reached: Int) {
        stopWalking()
        gusts += 1
        failed = failures
        let known = Set(reported)
        let fresh = stories.filter { !known.contains($0.url) }
        let picked = Investigator.choose(fresh)
        guard !picked.isEmpty else {
            phase = .waiting
            message = reached == 0 ? "吹雪で、調査に出られませんでした。\nインターネットにつながっているか、見てみてください。"
                                   : "今夜は、新しい話は見つかりませんでした。\nまた少したってから、調査しましょう。"
            return
        }
        firstNumber = defaults.object(forKey: "firstNumber") == nil ? 1 : firstNumber + report.count
        report = picked
        clues = fresh.filter { !picked.contains($0) }
        page = 0
        reportDate = Date()
        reported = Array((reported + picked.map(\.url)).suffix(3000))
        defaults.set(reported, forKey: "reported")
        defaults.set(firstNumber, forKey: "firstNumber")
        defaults.set(reportDate, forKey: "reportDate")
        save(report, "report")
        phase = .report
    }

    func showReport() { if hasReport { phase = .report } }
    func turn(_ step: Int) { page = min(max(0, page + step), report.count - 1) }

    // MARK: 歩く

    private func startWalking() {
        walk = Walk(start: Date(), toRight: walk.start == nil ? true : !walk.toRight)
        Footsteps.shared.startWind()
        stepTimer?.invalidate()
        let t = Timer(timeInterval: Town.stride, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let s = self.walk.start, Date().timeIntervalSince(s) < Town.crossing else { return }
                Footsteps.shared.step()
            }
        }
        RunLoop.main.add(t, forMode: .common)
        stepTimer = t
    }

    private func stopWalking() {
        stepTimer?.invalidate()
        stepTimer = nil
        Footsteps.shared.stopWind()
    }

    // MARK: 事件簿

    func isKept(_ s: Story) -> Bool { kept.contains { $0.url == s.url } }
    func toggleKept(_ s: Story) {
        if isKept(s) { kept.removeAll { $0.url == s.url } } else { kept.insert(s, at: 0) }
    }

    /// 元のサイトで読む
    func read(_ s: Story) {
        guard let u = URL(string: s.url), u.scheme == "https" else { return }
        NSWorkspace.shared.open(u)
    }

    private func save(_ s: [Story], _ key: String) { if let d = try? JSONEncoder().encode(s) { defaults.set(d, forKey: key) } }
    private func load(_ key: String) -> [Story] { defaults.data(forKey: key).flatMap { try? JSONDecoder().decode([Story].self, from: $0) } ?? [] }
}
