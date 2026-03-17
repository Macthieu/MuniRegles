import Foundation

public enum ReglesAction: String, CaseIterable, Sendable {
    case validate
    case bundle
    case inspect
}

public struct ReglesInputPaths: Equatable, Sendable {
    public let classificationPath: String?
    public let rulesPath: String?
    public let guidePath: String?
    public let bundlePath: String?
    public let reportPath: String?

    public init(
        classificationPath: String? = nil,
        rulesPath: String? = nil,
        guidePath: String? = nil,
        bundlePath: String? = nil,
        reportPath: String? = nil
    ) {
        self.classificationPath = classificationPath
        self.rulesPath = rulesPath
        self.guidePath = guidePath
        self.bundlePath = bundlePath
        self.reportPath = reportPath
    }
}
