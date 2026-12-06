import Foundation

public enum AlertCommand: Equatable {
    case show(URL)
    case check
    case checkMicrophone
    case help
}

public struct AlertCommandLineError: Error, Equatable {
    public let message: String

    public init(message: String) {
        self.message = message
    }
}

public enum AlertCommandLine {
    public static let usage = """
    Usage:
      ada-alert <alert-url>
      ada-alert --check
      ada-alert --check-microphone

    <alert-url> is the file:// URL built by ada-show-alert.sh.
    """

    public static func parse(_ arguments: [String]) -> Result<AlertCommand, AlertCommandLineError> {
        guard let first = arguments.first else {
            return .failure(AlertCommandLineError(message: usage))
        }

        switch first {
        case "-h", "--help", "help":
            return .success(.help)
        case "--check-microphone" where arguments.count == 1:
            return .success(.checkMicrophone)
        case "--check":
            return .success(.check)
        default:
            guard arguments.count == 1, let url = URL(string: first), !url.scheme.isNilOrEmpty else {
                return .failure(AlertCommandLineError(message: usage))
            }
            return .success(.show(url))
        }
    }
}

public let nativeCloseBridgeScript = """
(function() {
  window.adaNative = true;
  window.close = function() {
    try {
      window.webkit.messageHandlers.adaClose.postMessage('close');
    } catch (e) {}
  };
})();
"""

private extension Optional where Wrapped == String {
    var isNilOrEmpty: Bool {
        switch self {
        case .some(let value): return value.isEmpty
        case .none: return true
        }
    }
}
