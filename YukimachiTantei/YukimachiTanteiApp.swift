import SwiftUI

@main
struct YukimachiTanteiApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        Window("Yukimachi Tantei", id: "main") {
            TanteiScreen().frame(minWidth: 400, minHeight: 620)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 430, height: 680)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

struct TanteiScreen: View {
    @StateObject private var book = Casebook()
    @AppStorage("night") private var night = true   // 怖い話なので、はじめは夜
    @AppStorage(Footsteps.mutedKey) private var muted = false
    @State private var list: ListKind?

    enum ListKind { case clues, kept }

    private var p: Palette { Palette(night: night) }

    var body: some View {
        ZStack {
            LinearGradient(colors: night ? [Palette.nightSkyTop, Palette.nightSkyBottom] : [.white, Color(red: 0.89, green: 0.92, blue: 0.97)],
                           startPoint: .top, endPoint: .bottom)
            CityscapeView(night: night, level: 0.4).padding(.bottom, Town.street - 16)
            StreetView(walk: book.walk, walking: book.phase == .investigating, night: night)
            SnowView(gusts: book.gusts, night: night)

            content
                .padding(.top, 40)
                .padding(.bottom, 128)
                .padding(.horizontal, 24)
                .frame(maxWidth: 560)

            if let list {
                StoryList(book: book, kind: list) { self.list = nil }
                    .padding(.top, 34).padding([.horizontal, .bottom], 14)
                    .frame(maxWidth: 620)
            } else {
                buttons
            }
        }
        .ignoresSafeArea()
        .environment(\.night, night)
        .preferredColorScheme(night ? .dark : .light)
        .background(WindowSetup(onKey: handle))
    }

    @ViewBuilder private var content: some View {
        switch book.phase {
        case .waiting: waiting
        case .investigating: investigating
        case .report: ReportView(book: book) { list = .clues }
        }
    }

    private var waiting: some View {
        VStack(spacing: 0) {
            Spacer()
            Text("ゆきまちたんてい")
                .font(.custom("HiraMinProN-W6", size: 30)).foregroundStyle(p.iconStrong)
            Text(book.message ?? "今夜も、どこかで怖い話が生まれています。")
                .font(.custom("HiraMinProN-W3", size: 14)).foregroundStyle(p.icon)
                .multilineTextAlignment(.center).lineSpacing(6).padding(.top, 16)
            Button { book.investigate() } label: {
                HStack(spacing: 9) {
                    Image(systemName: "magnifyingglass").font(.system(size: 15, weight: .semibold))
                    Text("調査開始").font(.system(size: 17, weight: .semibold)).tracking(3)
                }
                .foregroundStyle(Color(red: 0.16, green: 0.13, blue: 0.10))
                .frame(width: 200, height: 52)
                .background(Color(red: 1, green: 0.84, blue: 0.55), in: Capsule())
                .shadow(color: Color(red: 1, green: 0.78, blue: 0.42).opacity(night ? 0.45 : 0.3), radius: 16)
                .contentShape(Capsule())
            }
            .buttonStyle(.plain).focusable(false).padding(.top, 34)
            if book.hasReport {
                Button("前の報告書を見る") { book.showReport() }
                    .buttonStyle(.plain).focusable(false)
                    .font(.system(size: 13)).foregroundStyle(p.icon).padding(.top, 20)
            }
            Spacer()
        }
    }

    private var investigating: some View {
        VStack(spacing: 14) {
            Spacer()
            Text("調査中").font(.custom("HiraMinProN-W6", size: 24)).tracking(6).foregroundStyle(p.iconStrong)
            Text(book.status).font(.custom("HiraMinProN-W3", size: 14)).foregroundStyle(p.icon)
                .id(book.status).transition(.opacity)
            Spacer()
        }
        .animation(.easeInOut(duration: 0.4), value: book.status)
    }

    private var buttons: some View {
        VStack {
            Spacer()
            HStack(spacing: 8) {
                Spacer()
                RoundButton(symbol: "books.vertical", help: "事件簿（\(book.kept.count)件）") { list = .kept }
                RoundButton(symbol: muted ? "speaker.slash" : "speaker.wave.2", help: muted ? "音を出す" : "音を消す") {
                    muted.toggle()
                    if muted { Footsteps.shared.silence() } else if book.phase == .investigating { Footsteps.shared.startWind() }
                }
                RoundButton(symbol: night ? "moon.stars" : "sun.max", help: night ? "昼にする" : "夜にする") { night.toggle() }
            }
            .padding(14)
        }
    }

    private func handle(_ e: NSEvent) -> Bool {
        if list != nil {
            if e.keyCode == 53 { list = nil; return true }
            return false
        }
        switch (e.keyCode, book.phase) {
        case (36, .waiting): book.investigate()
        case (123, .report): book.turn(-1)
        case (124, .report): book.turn(1)
        default: return false
        }
        return true
    }
}

// MARK: - 報告書

enum Paper {
    static let sheet = Color(red: 0.97, green: 0.95, blue: 0.90)
    static let ink = Color(red: 0.20, green: 0.18, blue: 0.17)
    static let faint = Color(red: 0.46, green: 0.42, blue: 0.38)
    static let line = Color(red: 0.80, green: 0.75, blue: 0.67)
    static let stamp = Color(red: 0.72, green: 0.22, blue: 0.18)
    static let folder = Color(red: 0.84, green: 0.76, blue: 0.62)

    static func day(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "M月d日 H:mm"
        return f.string(from: d)
    }
}

struct ReportView: View {
    @ObservedObject var book: Casebook
    let openClues: () -> Void
    @Environment(\.night) private var night

    var body: some View {
        let p = Palette(night: night)
        let i = min(book.page, book.report.count - 1)
        VStack(spacing: 12) {
            VStack(spacing: 4) {
                Text("調査報告書").font(.custom("HiraMinProN-W6", size: 20)).tracking(4).foregroundStyle(p.iconStrong)
                Text([book.reportDate.map(Paper.day), book.failed.isEmpty ? nil : "\(book.failed.joined(separator: "、"))には会えませんでした"].compactMap { $0 }.joined(separator: "　"))
                    .font(.system(size: 11)).foregroundStyle(p.icon)
            }
            CaseCard(story: book.report[i], number: book.firstNumber + i, kept: book.isKept(book.report[i]),
                     read: { book.read(book.report[i]) }, keep: { book.toggleKept(book.report[i]) })
                .id(book.report[i].url)
                .frame(maxHeight: 360)
            HStack(spacing: 14) {
                arrow("chevron.left", "前の事件", i > 0) { book.turn(-1) }
                Text("\(i + 1) / \(book.report.count)").font(.system(size: 13, weight: .medium)).monospacedDigit().foregroundStyle(p.icon)
                arrow("chevron.right", "次の事件", i < book.report.count - 1) { book.turn(1) }
            }
            HStack(spacing: 10) {
                if !book.clues.isEmpty { pill("ほかの手がかり \(book.clues.count)件", "list.bullet", openClues) }
                pill("もう一度調査", "magnifyingglass") { book.investigate() }
            }
            Spacer(minLength: 0)
        }
    }

    private func arrow(_ symbol: String, _ help: String, _ on: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 15, weight: .medium)).foregroundStyle(Palette(night: night).icon.opacity(on ? 1 : 0.25))
                .frame(width: 44, height: 28).contentShape(Rectangle())
        }
        .buttonStyle(.plain).focusable(false).disabled(!on).help(help).accessibilityLabel(help)
    }

    private func pill(_ title: String, _ symbol: String, _ action: @escaping () -> Void) -> some View {
        let p = Palette(night: night)
        return Button(action: action) {
            Label(title, systemImage: symbol).font(.system(size: 12, weight: .medium)).foregroundStyle(p.iconStrong)
                .padding(.horizontal, 14).frame(height: 32)
                .background(p.panel, in: Capsule()).overlay(Capsule().stroke(p.panelStroke)).contentShape(Capsule())
        }
        .buttonStyle(.plain).focusable(false)
    }
}

struct CaseCard: View {
    let story: Story
    let number: Int
    let kept: Bool
    let read: () -> Void
    let keep: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 見出しの耳
            Text("事件ファイル 第\(number)号")
                .font(.system(size: 11, weight: .semibold)).foregroundStyle(Paper.ink.opacity(0.75))
                .padding(.horizontal, 14).frame(height: 26)
                .background(Paper.folder, in: UnevenRoundedRectangle(topLeadingRadius: 8, topTrailingRadius: 8))
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    Text("\(story.source == story.author ? story.source : "\(story.source) ・ \(story.author)")\n\(Paper.day(story.date))")
                        .font(.system(size: 11)).foregroundStyle(Paper.faint).lineSpacing(3).lineLimit(2)
                    Spacer()
                    Text(story.kind.rawValue)
                        .font(.custom("HiraMinProN-W6", size: 13)).foregroundStyle(Paper.stamp)
                        .padding(.horizontal, 9).padding(.vertical, 5)
                        .overlay(RoundedRectangle(cornerRadius: 4).stroke(Paper.stamp, lineWidth: 1.8))
                        .rotationEffect(.degrees(5)).opacity(0.82)
                }
                Text(story.title)
                    .font(.custom("HiraMinProN-W6", size: 19)).foregroundStyle(Paper.ink)
                    .lineSpacing(6).lineLimit(4).minimumScaleFactor(0.8)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 14)
                Rectangle().fill(Paper.line).frame(height: 1).padding(.vertical, 13)
                Text(story.excerpt.isEmpty ? "（紹介文はありません。つづきは現場で。）" : story.excerpt)
                    .font(.custom("HiraMinProN-W3", size: 13)).foregroundStyle(Paper.ink.opacity(0.85)).lineSpacing(7)
                    .lineLimit(5)
                Spacer(minLength: 14)
                HStack(spacing: 10) {
                    Button(action: read) {
                        Label("読みに行く", systemImage: "arrow.up.right").font(.system(size: 13, weight: .semibold)).foregroundStyle(Paper.sheet)
                            .padding(.horizontal, 16).frame(height: 34).background(Paper.ink, in: Capsule()).contentShape(Capsule())
                    }
                    .help("\(story.source) のページをブラウザで開く")
                    Button(action: keep) {
                        Label(kept ? "事件簿にあります" : "事件簿に残す", systemImage: kept ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 13, weight: .medium)).foregroundStyle(kept ? Paper.stamp : Paper.ink)
                            .padding(.horizontal, 12).frame(height: 34).contentShape(Rectangle())
                    }
                }
                .buttonStyle(.plain).focusable(false)
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Paper.sheet, in: UnevenRoundedRectangle(bottomLeadingRadius: 10, bottomTrailingRadius: 10, topTrailingRadius: 10))
        }
        .compositingGroup()   // 影は紙だけに
        .shadow(color: .black.opacity(0.28), radius: 14, y: 6)
    }
}

// MARK: - ほかの手がかり・事件簿

struct StoryList: View {
    @ObservedObject var book: Casebook
    let kind: TanteiScreen.ListKind
    let close: () -> Void
    @State private var filter: Story.Kind?

    var body: some View {
        let all = kind == .kept ? book.kept : book.clues
        let shown = all.filter { filter == nil || $0.kind == filter }
        VStack(spacing: 0) {
            HStack {
                Text(kind == .kept ? "事件簿" : "ほかの手がかり").font(.custom("HiraMinProN-W6", size: 18)).foregroundStyle(Paper.ink)
                Text("\(shown.count)件").font(.system(size: 12)).foregroundStyle(Paper.faint)
                Spacer()
                ForEach([nil, Story.Kind.kaidan, .legend], id: \.self) { k in
                    Button { filter = k } label: {
                        Text(k?.rawValue ?? "すべて").font(.system(size: 11, weight: .medium)).foregroundStyle(filter == k ? Paper.sheet : Paper.ink)
                            .padding(.horizontal, 9).frame(height: 23).background(filter == k ? Paper.ink : .clear, in: Capsule()).contentShape(Capsule())
                    }
                }
                Button(action: close) {
                    Image(systemName: "xmark").font(.system(size: 12, weight: .semibold)).foregroundStyle(Paper.ink).frame(width: 26, height: 26).contentShape(Rectangle())
                }
                .help("閉じる").accessibilityLabel("閉じる")
            }
            .buttonStyle(.plain).focusable(false)
            .padding(.horizontal, 18).frame(height: 52)
            Rectangle().fill(Paper.line).frame(height: 1)
            if shown.isEmpty {
                Text(kind == .kept ? "まだ何もありません。\n気に入った話の「事件簿に残す」を押すと、ここに並びます。" : "ありません。")
                    .font(.system(size: 13)).foregroundStyle(Paper.faint).multilineTextAlignment(.center).lineSpacing(5)
                    .padding(30).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(shown) { s in row(s) }
                    }
                }
            }
        }
        .background(Paper.sheet, in: RoundedRectangle(cornerRadius: 12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.3), radius: 18, y: 6)
        .environment(\.colorScheme, .light)
    }

    private func row(_ s: Story) -> some View {
        let kept = book.isKept(s)
        return VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button { book.read(s) } label: {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(s.title).font(.custom("HiraMinProN-W6", size: 14)).foregroundStyle(Paper.ink).lineSpacing(4).lineLimit(2).multilineTextAlignment(.leading)
                        Text("\(s.kind.rawValue) ・ \(s.source)\(s.source == s.author ? "" : " ・ \(s.author)") ・ \(Paper.day(s.date))")
                            .font(.system(size: 11)).foregroundStyle(Paper.faint).lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading).contentShape(Rectangle())
                }
                .help("\(s.source) のページをブラウザで開く")
                Button { book.toggleKept(s) } label: {
                    Image(systemName: kept ? "bookmark.fill" : "bookmark").font(.system(size: 14)).foregroundStyle(kept ? Paper.stamp : Paper.faint)
                        .frame(width: 32, height: 36).contentShape(Rectangle())
                }
                .help(kept ? "事件簿からはずす" : "事件簿に残す").accessibilityLabel(kept ? "事件簿からはずす" : "事件簿に残す")
            }
            .buttonStyle(.plain).focusable(false)
            .padding(.leading, 18).padding(.trailing, 10).padding(.vertical, 11)
            Rectangle().fill(Paper.line.opacity(0.5)).frame(height: 1).padding(.leading, 18)
        }
    }
}

// MARK: - 部品

struct RoundButton: View {
    let symbol: String
    let help: String
    var weak = false
    let action: () -> Void
    @Environment(\.night) private var night

    var body: some View {
        let p = Palette(night: night)
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(p.icon.opacity(weak ? 0.45 : 1))
                .frame(width: 28, height: 28)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .help(help)
        .accessibilityLabel(help)
        .padding(4)
        .background(p.panel, in: Circle())
        .overlay(Circle().stroke(p.panelStroke))
    }
}

/// 窓の見た目を整えて、打ったキーを受けとる。
struct WindowSetup: NSViewRepresentable {
    let onKey: (NSEvent) -> Bool

    func makeNSView(context: Context) -> WindowHook { WindowHook() }
    func updateNSView(_ view: WindowHook, context: Context) { view.onKey = onKey }

    final class WindowHook: NSView {
        var onKey: ((NSEvent) -> Bool)?
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
            guard let window else { return }
            window.backgroundColor = .white
            window.titlebarAppearsTransparent = true
            window.isMovableByWindowBackground = true
            window.collectionBehavior.insert(.fullScreenPrimary)
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
                guard let self, let window = self.window, e.window === window, window.attachedSheet == nil,
                      e.modifierFlags.intersection([.command, .control, .option]).isEmpty,
                      self.onKey?(e) == true else { return e }
                return nil
            }
        }
    }
}
