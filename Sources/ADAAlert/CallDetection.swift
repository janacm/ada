#if canImport(CoreAudio)
import CoreAudio
import Foundation

enum CallDetection {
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

    static func isActive() -> Bool {
        guard #available(macOS 14.2, *) else { return false }

        var address = property(kAudioHardwarePropertyProcessObjectList)
        let system = AudioObjectID(kAudioObjectSystemObject)
        var size: UInt32 = 0
        let stride = UInt32(MemoryLayout<AudioObjectID>.stride)
        guard AudioObjectGetPropertyDataSize(system, &address, 0, nil, &size) == noErr,
              size >= stride, size % stride == 0 else { return false }

        var processes = [AudioObjectID](repeating: 0, count: Int(size / stride))
        let status = processes.withUnsafeMutableBufferPointer { buffer -> OSStatus in
            guard let base = buffer.baseAddress else { return kAudioHardwareUnspecifiedError }
            return AudioObjectGetPropertyData(system, &address, 0, nil, &size, base)
        }
        guard status == noErr else { return false }

        return processes.prefix(Int(size / stride)).contains { process in
            hasActiveInput(process) && belongsToCallApp(process)
        }
    }

    private static func hasActiveInput(_ process: AudioObjectID) -> Bool {
        var address = property(kAudioProcessPropertyIsRunningInput)
        var running: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        return AudioObjectGetPropertyData(process, &address, 0, nil, &size, &running) == noErr && running == 1
    }

    private static func belongsToCallApp(_ process: AudioObjectID) -> Bool {
        var address = property(kAudioProcessPropertyBundleID)
        var bundle: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout.size(ofValue: bundle))
        guard AudioObjectGetPropertyData(process, &address, 0, nil, &size, &bundle) == noErr,
              let bundle else { return false }
        let id = bundle.takeRetainedValue() as String
        return callApps.contains { id == $0 || id.hasPrefix($0 + ".") }
    }

    private static func property(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal,
                                   mElement: kAudioObjectPropertyElementMain)
    }
}
#endif
