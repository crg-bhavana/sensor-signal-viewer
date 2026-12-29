# Sensor Signal Viewer

A SwiftUI iOS app that streams live accelerometer data from an iPhone using
Core Motion, applies a moving-average low-pass filter and a high-pass residual,
and flags samples that exceed a configurable sigma threshold.

## Features
- Live `userAcceleration` data at 50 Hz via `CMMotionManager`
- Moving-average low-pass filter and high-pass residual
- Sigma-based anomaly detection with an adjustable threshold
- Real-time chart using Swift Charts

## Screenshots

**High-pass view with detected spikes**
![High-pass with spikes](screenshots/highpass_spikes.jpg)

**Raw signal**
![Raw signal](screenshots/raw.jpg)

## Requirements
- Xcode 16 or later
- iOS 17 or later
- A physical iPhone (Core Motion is not available in the simulator)

## Run it
1. Open a new iOS App project in Xcode (SwiftUI, Swift).
2. Replace `ContentView.swift` with `SensorSignalViewer.swift`.
3. Delete the generated app file, since the entry point is included.
4. Select your iPhone and press Command-R.
