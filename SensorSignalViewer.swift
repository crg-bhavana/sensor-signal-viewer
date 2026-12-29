import SwiftUI
import Charts
import Combine
import CoreMotion

// MARK: - Model

struct SensorSample: Identifiable {
    let id: Int
    let time: Double
    let raw: Double
    let highPass: Double
    let isAnomaly: Bool
}

// MARK: - Signal processing

enum SignalProcessor {
    /// Simple moving average (low-pass filter) over a fixed window.
    static func movingAverage(_ x: [Double], window: Int) -> [Double] {
        guard window > 0 else { return x }
        var out = [Double](repeating: 0, count: x.count)
        var sum = 0.0
        for i in 0..<x.count {
            sum += x[i]
            if i >= window { sum -= x[i - window] }
            out[i] = sum / Double(min(i + 1, window))
        }
        return out
    }

    /// Sample standard deviation.
    static func standardDeviation(_ x: [Double]) -> Double {
        guard x.count > 1 else { return 0 }
        let mean = x.reduce(0, +) / Double(x.count)
        let variance = x.reduce(0) { $0 + pow($1 - mean, 2) } / Double(x.count - 1)
        return sqrt(variance)
    }
}

// MARK: - Live sensor

final class LiveSensorModel: ObservableObject {
    @Published private(set) var samples: [SensorSample] = []
    @Published private(set) var isRunning = false
    @Published private(set) var status = "Stopped"
    @Published var sigmaThreshold: Double = 3.0 {
        didSet { recompute() }
    }

    private let motion = CMMotionManager()
    private let sampleRate = 50.0      // Hz
    private let windowSize = 15        // moving-average length
    private let bufferSize = 300       // samples shown on screen

    private var buffer: [Double] = []  // magnitude of userAcceleration
    private var totalSamples = 0       // running count, used as a stable ID

    func start() {
        guard motion.isDeviceMotionAvailable else {
            status = "Motion sensors unavailable. Run on a physical iPhone."
            return
        }
        motion.deviceMotionUpdateInterval = 1.0 / sampleRate
        motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
            guard let self, let a = data?.userAcceleration else { return }
            let magnitude = sqrt(a.x * a.x + a.y * a.y + a.z * a.z)
            self.append(magnitude)
        }
        isRunning = true
        status = "Live"
    }

    func stop() {
        motion.stopDeviceMotionUpdates()
        isRunning = false
        status = "Stopped"
    }

    private func append(_ value: Double) {
        buffer.append(value)
        totalSamples += 1
        if buffer.count > bufferSize {
            buffer.removeFirst()
        }
        recompute()
    }

    private func recompute() {
        let lowPass = SignalProcessor.movingAverage(buffer, window: windowSize)
        let highPass = zip(buffer, lowPass).map { $0 - $1 }
        let sigma = SignalProcessor.standardDeviation(highPass)
        let firstID = totalSamples - buffer.count

        samples = buffer.indices.map { i in
            SensorSample(
                id: firstID + i,
                time: Double(firstID + i) / sampleRate,
                raw: buffer[i],
                highPass: highPass[i],
                isAnomaly: sigma > 0 && abs(highPass[i]) > sigmaThreshold * sigma
            )
        }
    }
}

// MARK: - UI

struct ContentView: View {
    @StateObject private var model = LiveSensorModel()
    @State private var showHighPass = true

    private var anomalyCount: Int {
        model.samples.filter { $0.isAnomaly }.count
    }

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 12) {
                Picker("Signal", selection: $showHighPass) {
                    Text("Raw").tag(false)
                    Text("High-pass").tag(true)
                }
                .pickerStyle(.segmented)

                Chart(model.samples) { s in
                    LineMark(
                        x: .value("Time", s.time),
                        y: .value("Amplitude", showHighPass ? s.highPass : s.raw)
                    )
                    .foregroundStyle(.blue)

                    if showHighPass && s.isAnomaly {
                        PointMark(
                            x: .value("Time", s.time),
                            y: .value("Amplitude", s.highPass)
                        )
                        .foregroundStyle(.red)
                    }
                }
                .frame(height: 280)

                HStack {
                    Text("Threshold: \(model.sigmaThreshold, specifier: "%.1f")σ")
                    Slider(value: $model.sigmaThreshold, in: 2...5, step: 0.5)
                }

                Text("\(anomalyCount) samples flagged · \(model.status)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Button(model.isRunning ? "Stop" : "Start") {
                    if model.isRunning {
                        model.stop()
                    } else {
                        model.start()
                    }
                }
                .buttonStyle(.borderedProminent)

                Spacer()
            }
            .padding()
            .navigationTitle("Live Sensor Viewer")
        }
        .onAppear { model.start() }
        .onDisappear { model.stop() }
    }
}

// MARK: - App entry point

@main
struct SensorSignalViewerApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
