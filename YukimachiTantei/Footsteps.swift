import AVFoundation

/// 雪を踏む音と、かすかな風。その場で合成する（音声ファイルは使わない）。
final class Footsteps {
    static let shared = Footsteps()
    static let mutedKey = "muted"

    private let engine = AVAudioEngine()
    private static let rate = 44_100.0
    private let format = AVAudioFormat(standardFormatWithSampleRate: Footsteps.rate, channels: 1)!
    private let feet = AVAudioPlayerNode(), wind = AVAudioPlayerNode()
    private lazy var steps = (0..<4).map { buffer(Self.crunch(seed: UInt64($0 * 17 + 3))) }
    private lazy var gust = buffer(Self.breeze(seconds: 12))
    private var prepared = false, count = 0, generation = 0

    private init() {}
    private var muted: Bool { UserDefaults.standard.bool(forKey: Self.mutedKey) }

    func startWind() {
        guard !muted, start() else { return }
        generation += 1
        wind.stop()
        wind.volume = 0
        wind.scheduleBuffer(gust, at: nil, options: .loops)
        wind.play()
        fade(to: 1, seconds: 1.5)
    }

    func step() {
        guard !muted, start() else { return }
        feet.scheduleBuffer(steps[count % steps.count], at: nil)
        count += 1
        if !feet.isPlaying { feet.play() }
    }

    func stopWind() {
        guard prepared else { return }
        fade(to: 0, seconds: 1.8)
        let g = generation
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { [weak self] in
            guard let self, self.generation == g else { return }
            self.wind.stop(); self.feet.stop(); self.engine.pause()
        }
    }

    func silence() {
        guard prepared else { return }
        generation += 1
        wind.stop(); feet.stop(); engine.pause()
    }

    private func start() -> Bool {
        if !prepared {
            prepared = true
            for n in [feet, wind] { engine.attach(n); engine.connect(n, to: engine.mainMixerNode, format: format) }
            engine.mainMixerNode.outputVolume = 0.5
        }
        if engine.isRunning { return true }
        do { try engine.start(); return true } catch {
            NSLog("YukimachiTantei: audio start failed: \(error)")
            return false
        }
    }

    private func fade(to target: Float, seconds: Double) {
        generation += 1
        let g = generation, from = wind.volume
        for i in 1...20 {
            DispatchQueue.main.asyncAfter(deadline: .now() + seconds * Double(i) / 20) { [weak self] in
                guard let self, self.generation == g else { return }
                self.wind.volume = from + (target - from) * Float(i) / 20
            }
        }
    }

    private func buffer(_ s: [Float]) -> AVAudioPCMBuffer {
        let b = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(s.count))!
        b.frameLength = AVAudioFrameCount(s.count)
        s.withUnsafeBufferPointer { b.floatChannelData![0].update(from: $0.baseAddress!, count: s.count) }
        return b
    }

    /// 「ザクッ」：雪の粒がつぶれる小さな音を、たくさん重ねる
    static func crunch(seed: UInt64) -> [Float] {
        var rng = SeededRandom(seed: seed)
        let n = Int(rate * 0.34)
        var out = [Double](repeating: 0, count: n)
        for _ in 0..<150 {
            // かかとで踏んで、つま先で押す、二つの山
            let heel = Double.random(in: 0...1, using: &rng) < 0.6
            let at = (heel ? 0.015 : 0.13) + pow(Double.random(in: 0...1, using: &rng), 1.6) * (heel ? 0.10 : 0.13)
            let f = Double.random(in: 900...3800, using: &rng), life = Double.random(in: 0.002...0.007, using: &rng)
            let amp = Double.random(in: 0.2...1, using: &rng) * (heel ? 1 : 0.7), start = Int(at * rate), phase = Double.random(in: 0...6.28, using: &rng)
            for i in 0..<Int(life * 6 * rate) where start + i < n {
                let t = Double(i) / rate
                out[start + i] += amp * exp(-t / life) * min(1, t / 0.0006) * sin(2 * .pi * f * t + phase)
            }
        }
        // 足の重み
        var low = 0.0
        for i in 0..<n {
            let t = Double(i) / rate
            low += 0.025 * (Double.random(in: -1...1, using: &rng) - low)
            out[i] += low * 14 * exp(-pow((t - 0.05) / 0.045, 2))
        }
        // 雪なので、高い音はやわらかく
        var y = 0.0
        for i in 0..<n { y += 0.33 * (out[i] - y); out[i] = y * min(1, Double(n - i) / (rate * 0.05)) }
        let peak = out.reduce(0) { max($0, abs($1)) }
        return out.map { Float($0 / peak * 0.16) }
    }

    /// 遠くの風。つなぎ目がわからないように、終わりと始まりを重ねる
    static func breeze(seconds: Double) -> [Float] {
        var rng = SeededRandom(seed: 99)
        let n = Int(rate * seconds), over = Int(rate * 1.5)
        var a = 0.0, b = 0.0, raw = [Double](repeating: 0, count: n + over)
        for i in raw.indices {
            let t = Double(i) / rate
            let f = 330 + 150 * sin(2 * .pi * t / 5.3) + 70 * sin(2 * .pi * t / 2.9 + 1)
            let g = 2 * sin(.pi * f / rate)
            a += g * b
            b += g * (Double.random(in: -1...1, using: &rng) - a - 0.35 * b)
            raw[i] = b * (0.6 + 0.4 * sin(2 * .pi * t / 6.1 + 2))
        }
        for i in 0..<over { let k = Double(i) / Double(over); raw[i] = raw[i] * sqrt(k) + raw[n + i] * sqrt(1 - k) }
        let peak = raw[..<n].reduce(0) { max($0, abs($1)) }
        return raw[..<n].map { Float($0 / peak * 0.16) }
    }
}
