import SwiftUI
import AVFoundation

@main
struct IntonationPracticeApp: App {
    init() {
        // Play audio even when the ring/silent switch is on, and allow playback
        // together with microphone recording.
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothA2DP])
        try? session.setActive(true)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
