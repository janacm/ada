#if canImport(CoreAudio)
import CoreAudio
import Foundation

enum MicrophoneActivity: String {
    case call, dictation

    private static let wisprFlow = "com.electron.wispr-flow"

    // Core Audio reports microphone activity per process, including browser
    // helpers. It has no visibility into the tab or the meeting itself.
    private static let callApps = [
        "us.zoom.xos",
        "com.google.Chrome",
        "com.apple.Safari",
        "com.apple.WebKit",
        "org.mozilla.firefox",
        "com.microsoft.edgemac",
        "com.brave.Browser",
    ]

    static func detect() -> Self? {
        guard #available(macOS 14.2, *) else { return nil }

        var address = property(kAudioHardwarePropertyProcessObjectList)
        let system = AudioObjectID(kAudioObjectSystemObject)
        var size: UInt32 = 0
        let stride = UInt32(MemoryLayout<AudioObjectID>.stride)
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr,
              size >= stride, size % stride == 0 else { return nil }

        var processes = [AudioObjectID](repeating: 0, count: Int(size / stride))
        let status = processes.withUnsafeMutableBufferPointer { buffer -> OSStatus in
            guard let base = buffer.baseAddress else { return kAudioHardwareUnspecifiedError }
            return AudioObjectGetPropertyData(system, &address, 0, nil, &size, base)
        }
        guard status == noErr else { return nil }

        for process in processes.prefix(Int(size / stride)) where hasActiveInput(process) {
            if let activity = activity(for: process) {
                return activity
            }
        }
        return nil
    }

    private static func hasActiveInput(_ process: AudioObjectID) -> Bool {
        var address = property(kAudioProcessPropertyIsRunningInput)
        var running: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        return AudioObjectGetPropertyData(process, &address, 0, nil, &size, &running) == noErr && running == 1
    }

    private static func activity(for process: AudioObjectID) -> Self? {
        var address = property(kAudioProcessPropertyBundleID)
        var bundle: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout.size(ofValue: bundle))
        guard AudioObjectGetPropertyData(process, &address, 0, nil, &size, &bundle) == noErr,
              let bundle else { return nil }
        let id = bundle.takeRetainedValue() as String
        if id == wisprFlow || id.hasPrefix(wisprFlow + ".") { return .dictation }
        return callApps.contains { id == $0 || id.hasPrefix($0 + ".") } ? .call : nil
    }

    private static func property(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal,
                                   mElement: kAudioObjectPropertyElementMain)
    }
}
#endif
