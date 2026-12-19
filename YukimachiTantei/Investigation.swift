import Foundation

/// 見つけた話ひとつ。本文は持たず、題名と短い紹介、リンクだけを扱う。
struct Story: Codable, Identifiable, Hashable {
    enum Kind: String, Codable { case kaidan = "怪談", legend = "都市伝説" }

    var id: String { url }
    let url: String
    let title: String
    let excerpt: String
    let author: String
    let source: String
    let date: Date
    var kind: Kind
    var score = 0.0
}

/// 調査に行く先。サイトが配っている更新情報（RSS）だけを読む。
struct Place {
    let source: String
    let url: String
    /// リンク先として認めるサイト
    let host: String
    /// 怖い話ばかりの場所か（ちがうなら、題名がはっきりそれらしいものだけ選ぶ）
    let devoted: Bool
    let status: String
    var kind: Story.Kind?

    private static func note(_ tag: String, _ status: String, _ kind: Story.Kind? = nil) -> Place {
        let t = tag.addingPercentEncoding(withAllowedCharacters: .alphanumerics)!
        return Place(source: "note", url: "https://note.com/hashtag/\(t)/rss", host: "note.com", devoted: true, status: status, kind: kind)
    }

    static let all: [Place] = [
        note("実話怪談", "町の人に、話を聞いています", .kaidan),
        note("怖い話", "路地裏の噂をたどっています"),
        note("怪談", "古い家の戸をたたいています"),
        note("都市伝説", "言い伝えを調べています", .legend),
        note("心霊体験", "灯りの消えた窓を見ています", .kaidan),
        Place(source: "TOCANA", url: "https://tocana.jp/index.xml", host: "tocana.jp", devoted: false, status: "夜の新聞社に寄っています"),
        Place(source: "ムー", url: "https://web-mu.jp/feed", host: "web-mu.jp", devoted: false, status: "ふしぎな本屋をのぞいています"),
    ]
}

enum Investigator {
    struct Result {
        var stories: [Story] = []
        var failed: [String] = []
        var reached = 0
    }

    /// 順番に、ゆっくり見に行く（サイトに負担をかけないように）
    static func investigate(progress: @escaping @MainActor (String) -> Void) async -> Result {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 12
        config.httpAdditionalHeaders = ["User-Agent": "YukimachiTantei/1.0 (RSS reader)"]
        let session = URLSession(configuration: config)
        defer { session.finishTasksAndInvalidate() }

        var result = Result()
        var found: [String: (story: Story, hits: Int)] = [:]
        for place in Place.all {
            await progress(place.status)
            let started = Date()
            do {
                let (data, response) = try await session.data(from: URL(string: place.url)!)
                guard (response as? HTTPURLResponse)?.statusCode == 200, data.count < 8_000_000 else { throw URLError(.badServerResponse) }
                let items = FeedReader.read(data)
                guard !items.isEmpty else { throw URLError(.cannotParseResponse) }
                result.reached += 1
                for item in items {
                    guard var s = story(item, place) else { continue }
                    if let old = found[s.url] {
                        if old.story.kind == .legend { s.kind = .legend }
                        found[s.url] = (s, old.hits + 1)
                    } else { found[s.url] = (s, 1) }
                }
            } catch {
                if !result.failed.contains(place.source) { result.failed.append(place.source) }
            }
            let rest = 1.1 - Date().timeIntervalSince(started)
            if rest > 0 { try? await Task.sleep(for: .seconds(rest)) }
        }
        result.stories = found.values.map { f in
            var s = f.story
            s.score += Double(f.hits - 1) * 0.7   // いくつもの場所で見かけた話は、それらしい
            return s
        }.sorted { $0.date > $1.date }
        return result
    }

    /// 報告書にのせる話を選ぶ。同じ人・同じサイトにかたよらないようにする。
    static func choose(_ stories: [Story], count: Int = 5) -> [Story] {
        let ranked = stories.sorted { ($0.score, $0.date) > ($1.score, $1.date) }
        var picked: [Story] = [], authors = Set<String>(), magazines = 0
        for s in ranked where picked.count < count {
            let magazine = s.source != "note"
            if magazine ? magazines >= 2 : authors.contains(s.author) { continue }
            if magazine { magazines += 1 } else { authors.insert(s.author) }
            picked.append(s)
        }
        // 都市伝説と怪談の、両方が入るようにする
        for kind in [Story.Kind.legend, .kaidan] where picked.count == count && !picked.contains(where: { $0.kind == kind }) {
            if let s = ranked.first(where: { $0.kind == kind && !picked.contains($0) }) { picked[count - 1] = s }
        }
        return picked
    }

    // MARK: 見分ける

    /// 怖い話ではないもの、避けたいもの
    private static let avoid = [
        "UFO", "ＵＦＯ", "宇宙人", "異星人", "地球外", "エイリアン", "宇宙船", "予言", "予知", "占い", "星座", "開運", "スピリチュアル", "アセンション", "波動", "目覚め", "チャネリング", "引き寄せ",
        "陰謀", "ユダヤ", "ディープステート", "ワクチン", "フリーメイソン", "イルミナティ", "レプティリアン", "タルタリア", "人工地震", "支配層",
        "投資", "株価", "副業", "稼", "選挙", "トランプ大統領", "OpenAI", "核兵器", "ペンタゴン", "プロンプト", "ChatGPT", "生成AI",
        "映画", "ブックガイド", "レビュー", "感想", "書評", "読書", "アニメ", "ドラマ", "舞台", "歌舞伎", "ゲーム", "漫画", "マンガ", "告知", "お知らせ", "募集", "チケット", "イベント", "ライブ", "配信", "まとめ", "おすすめ", "選！", "ランキング",
        "フォロワー", "ラジオ", "タロット", "youtube", "政界", "創作論", "書き方", "自己紹介", "ダイエット", "1分でわかる", "R18", "R-18", "18禁", "エロ", "官能",
    ]
    private static let scary: [(String, Double)] = [
        ("実話", 1.2), ("体験", 1), ("怪談", 1), ("心霊", 1.2), ("幽霊", 1.2), ("亡霊", 1), ("霊", 0.6), ("呪", 1), ("祟", 1), ("怪異", 1), ("怪奇", 0.8), ("怨", 1), ("死者", 0.8),
        ("都市伝説", 1), ("言い伝え", 1.3), ("伝承", 1), ("伝説", 0.6), ("因習", 1.2), ("禁忌", 1), ("妖怪", 0.8), ("神隠し", 1.3), ("憑", 1), ("人形", 0.8), ("廃墟", 1), ("廃", 0.4),
        ("トンネル", 0.8), ("墓", 0.8), ("神社", 0.5), ("村", 0.4), ("山", 0.2), ("井戸", 0.8), ("足音", 0.9), ("気配", 0.8), ("金縛り", 1), ("影", 0.4), ("声", 0.4), ("夜", 0.3), ("深夜", 0.5),
        ("部屋", 0.3), ("隣", 0.3), ("電話", 0.3), ("鏡", 0.4), ("怖", 0.5), ("いけない", 0.8), ("開けるな", 1), ("見てはい", 1), ("ない部屋", 0.6), ("行方不明", 0.7),
    ]
    private static let legendWords = ["都市伝説", "言い伝え", "伝承", "伝説", "因習", "妖怪", "七不思議", "神隠し", "民話"]

    private static func story(_ item: FeedReader.Item, _ place: Place) -> Story? {
        guard let link = URL(string: item.link), link.scheme == "https",
              let host = link.host, host == place.host || host.hasSuffix("." + place.host),
              let date = item.date, Date().timeIntervalSince(date) < 14 * 86_400 else { return nil }
        let title = clean(item.title), body = clean(item.summary)
        guard title.count >= 2, !avoid.contains(where: { title.localizedCaseInsensitiveContains($0) }) else { return nil }
        let head = String(body.prefix(200))
        // 紹介文のほうは、はっきりちがうものだけ避ける
        guard avoid.prefix(30).filter({ head.localizedCaseInsensitiveContains($0) }).count < 1 else { return nil }

        let inTitle = scary.reduce(0) { $0 + (title.contains($1.0) ? $1.1 : 0) }
        let inBody = scary.reduce(0) { $0 + (head.contains($1.0) ? $1.1 : 0) }
        if !place.devoted && inTitle < 0.8 { return nil }
        var score = min(inTitle, 3) + min(inBody, 3) * 0.4
        if body.count < 30 { score -= 1.5 }
        score -= Date().timeIntervalSince(date) / 86_400 * 0.15   // 新しいほど上に

        guard score > 0 else { return nil }
        let legend = place.kind == .legend || !place.devoted || legendWords.contains { title.contains($0) }
        return Story(url: item.link, title: title, excerpt: excerpt(body, title), author: item.author.isEmpty ? place.source : clean(item.author),
                     source: place.source, date: date, kind: legend ? .legend : .kaidan, score: score)
    }

    /// 出だしだけの短い紹介。作品を写しすぎないよう、長くても70字まで。
    private static func excerpt(_ body: String, _ title: String) -> String {
        var s = body
        if s.hasPrefix(title) { s = String(s.dropFirst(title.count)).trimmingCharacters(in: .whitespaces) }
        for tail in ["続きをみる", "続きを見る", "続きを読む"] { if let r = s.range(of: tail) { s = String(s[..<r.lowerBound]) } }
        s = s.trimmingCharacters(in: .whitespaces)
        // はじめのあいさつは飛ばす
        for _ in 0..<3 {
            guard let end = s.firstIndex(where: { "。！!".contains($0) }) else { break }
            let first = s[...end]
            guard first.count < 40, ["こんにちは", "こんばんは", "おはよう", "皆様", "みなさん", "皆さん", "です。", "と申します"].contains(where: { first.contains($0) }) && !first.contains("話") else { break }
            s = String(s[s.index(after: end)...]).trimmingCharacters(in: .whitespaces)
        }
        if s.count < 20 || s.hasPrefix("http") || s.hasPrefix("※") { return "" }
        return s.count > 70 ? s.prefix(70) + "…" : s
    }

    static func clean(_ s: String) -> String {
        var t = s.replacingOccurrences(of: "<(script|style|figcaption)[^>]*>.*?</\\1>", with: " ", options: [.regularExpression, .caseInsensitive])
        t = t.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        for (a, b) in [("&nbsp;", " "), ("&lt;", "<"), ("&gt;", ">"), ("&quot;", "\""), ("&#39;", "'"), ("&#8217;", "’"), ("&#8230;", "…"), ("&hellip;", "…"), ("[…]", ""), ("&amp;", "&")] {
            t = t.replacingOccurrences(of: a, with: b)
        }
        return t.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// RSS を読む
final class FeedReader: NSObject, XMLParserDelegate {
    struct Item { var title = "", link = "", summary = "", author = "", dateText = ""; var date: Date? { FeedReader.date(dateText) } }

    private var items: [Item] = []
    private var current: Item?
    private var text = ""

    static func read(_ data: Data) -> [Item] {
        let reader = FeedReader(), parser = XMLParser(data: data)
        parser.shouldResolveExternalEntities = false
        parser.delegate = reader
        parser.parse()
        return reader.items
    }

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) {
        if name == "item" { current = Item() }
        text = ""
    }
    func parser(_ parser: XMLParser, foundCharacters s: String) { text += s }
    func parser(_ parser: XMLParser, foundCDATA d: Data) { text += String(decoding: d, as: UTF8.self) }
    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        guard current != nil else { return }
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch name {
        case "title": current!.title = t
        case "link": current!.link = t
        case "description": current!.summary = t
        case "note:creatorName", "dc:creator", "author": if !t.isEmpty { current!.author = t }
        case "pubDate", "dc:date": current!.dateText = t
        case "item": items.append(current!); current = nil
        default: break
        }
        text = ""
    }

    private static let rfc: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "EEE, dd MMM yyyy HH:mm:ss Z"
        return f
    }()
    private static func date(_ s: String) -> Date? { rfc.date(from: s.replacingOccurrences(of: "GMT", with: "+0000")) ?? ISO8601DateFormatter().date(from: s) }
}
