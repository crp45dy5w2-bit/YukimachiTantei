<p align="center">
  <img src="docs/icon.png" width="128" alt="Yukimachi Tantei のアイコン">
</p>

<h1 align="center">Yukimachi Tantei</h1>

<p align="center">雪の夜、探偵が怖い話を集めてくる。<br>怪談と都市伝説の調査報告書「ゆきまちたんてい」（macOS）</p>

---

## できること

- **調査開始** — ボタンを押すと、灯りを持った探偵が雪の町へ。10秒ほどで、新しい怖い話を見つけて戻ってきます
- **調査報告書** — えらんだ5件を、事件ファイルとして1件ずつ。一度報告した話は、報告書には二度出ません
- **ほかの手がかり** — 5件にもれた話も一覧で。怪談と都市伝説で絞りこめます
- **事件簿** — 気に入った話を残しておけます
- **足音と風の音** — その場で合成しています。消すこともできます
- **夜と昼** — はじめは夜。昼の雪の町にもできます

## ダウンロード

[Releases](../../releases/latest) から `YukimachiTantei.zip` をダウンロードしてください。macOS 14 以降（Apple シリコン / Intel）。

Apple の有料の署名を受けていないため、**はじめて開くときだけ** Mac が確認の画面を出します。
一度開こうとしたあと、**システム設定 → プライバシーとセキュリティ** のいちばん下にある **「このまま開く」** を押してください。
くわしい手順は[配布ページ](https://crp45dy5w2-bit.github.io/YukimachiTantei/)にあります。

## 調査のしくみ

- 見に行くのは、note のハッシュタグ（実話怪談・怖い話・怪談・都市伝説・心霊体験）、TOCANA、ムーが配っている更新情報（RSS）です。どのサイトとも関係のない、個人が作った非公式のアプリです
- アプリに出すのは、題名・作者・短い紹介・リンクだけです。本文は、元のサイトで読んでください。作品の権利は、それぞれの作者とサイトにあります
- サイトに負担をかけないよう、1か所ずつ間をあけて見に行きます。10分以内にもう一度調査したときは、サイトには行かず、集めた手がかりからえらびます
- AI は使っていません。題名や出だしの言葉で点をつけてえらんでいます。ときどき、怖くない話も混ざります
- 話が本当かどうかは確かめていません。創作もあります
- 事件簿や報告書は、お使いの Mac の中にだけ保存します

## 自分でビルドする

1. Xcode（16 以降）で `YukimachiTantei.xcodeproj` を開く
2. ⌘R で実行

コマンドでビルドする場合:

```bash
xcodebuild -project YukimachiTantei.xcodeproj -scheme YukimachiTantei -configuration Release build
```

## フォルダの中身

| 場所 | 中身 |
| --- | --- |
| `YukimachiTantei/YukimachiTanteiApp.swift` | 画面（SwiftUI） |
| `YukimachiTantei/Investigation.swift` | 話を集めてえらぶしくみ |
| `YukimachiTantei/Casebook.swift` | 調査の進みぐあい、報告書、事件簿 |
| `YukimachiTantei/Town.swift` | 雪の通りと、歩く探偵 |
| `YukimachiTantei/Footsteps.swift` | 足音と風の音 |
| `YukimachiTantei/SnowView.swift` | 降る雪 |
| `YukimachiTantei/CityscapeView.swift` | 町並みと、積もった雪 |
| `docs/` | 配布ページ（GitHub Pages） |
| `Tools/make_icon.swift` | アイコンを描くスクリプト |
| `Tools/package_free.sh` | 配布用の zip を作るスクリプト |

姉妹アプリ：[Yukimachi](https://github.com/crp45dy5w2-bit/Yukimachi)（書く）、[Yukimachi Bunko](https://github.com/crp45dy5w2-bit/YukimachiBunko)（読む）、[Yukimachi Timer](https://github.com/crp45dy5w2-bit/YukimachiTimer)（はかる）、[Yukimachi Monitor](https://github.com/crp45dy5w2-bit/YukimachiMonitor)（見る）、[Yukimachi Chord](https://github.com/crp45dy5w2-bit/YukimachiChord)（弾く）、[Yukimachi Kissa](https://github.com/crp45dy5w2-bit/YukimachiKissa)（話す）、[Yukimachi Kamenoko](https://github.com/crp45dy5w2-bit/YukimachiKamenoko)（眺める）、[Yukimachi Yozora](https://github.com/crp45dy5w2-bit/YukimachiYozora)（見上げる）、[Yukimachi micro.](https://github.com/crp45dy5w2-bit/YukimachiMicro)（のぞく）、[Yukimachi cosmos.](https://github.com/crp45dy5w2-bit/YukimachiCosmos)（見届ける）、[Yukimachi atom.](https://github.com/crp45dy5w2-bit/YukimachiAtom)（くっつける）、[Yukimachi quanta.](https://github.com/crp45dy5w2-bit/YukimachiQuanta)（そそぐ）、[Yukimachi Law](https://github.com/crp45dy5w2-bit/YukimachiLaw)（引く）

## ライセンス

[MIT License](LICENSE)

---

<p align="center"><sub>POWERED BY CLAUDE CODE</sub></p>
