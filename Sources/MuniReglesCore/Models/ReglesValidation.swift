import Foundation

public enum ValidationSeverity: String, Codable, Equatable, Sendable {
    case warning
    case error
}

public struct ValidationIssue: Codable, Equatable, Sendable {
    public let severity: ValidationSeverity
    public let code: String
    public let message: String
    public let field: String?

    public init(severity: ValidationSeverity, code: String, message: String, field: String? = nil) {
        self.severity = severity
        self.code = code
        self.message = message
        self.field = field
    }
}

public struct ValidationReport: Codable, Equatable, Sendable {
    public let generatedAt: String
    public let taxonomyID: String
    public let errorCount: Int
    public let warningCount: Int
    public let issues: [ValidationIssue]

    public init(
        generatedAt: String,
        taxonomyID: String,
        errorCount: Int,
        warningCount: Int,
        issues: [ValidationIssue]
    ) {
        self.generatedAt = generatedAt
        self.taxonomyID = taxonomyID
        self.errorCount = errorCount
        self.warningCount = warningCount
        self.issues = issues
    }

    enum CodingKeys: String, CodingKey {
        case generatedAt = "generated_at"
        case taxonomyID = "taxonomy_id"
        case errorCount = "error_count"
        case warningCount = "warning_count"
        case issues
    }
}
