import Foundation

public struct ClassificationEntry: Codable, Equatable, Sendable {
    public let code: String
    public let label: String
    public let path: String

    public init(code: String, label: String, path: String) {
        self.code = code
        self.label = label
        self.path = path
    }
}

public struct ClassificationPlan: Codable, Equatable, Sendable {
    public let taxonomyID: String
    public let version: String
    public let entries: [ClassificationEntry]

    public init(taxonomyID: String, version: String, entries: [ClassificationEntry]) {
        self.taxonomyID = taxonomyID
        self.version = version
        self.entries = entries
    }

    enum CodingKeys: String, CodingKey {
        case taxonomyID = "taxonomy_id"
        case version
        case entries
    }
}

public struct NamingRule: Codable, Equatable, Sendable {
    public let id: String
    public let label: String
    public let template: String

    public init(id: String, label: String, template: String) {
        self.id = id
        self.label = label
        self.template = template
    }
}

public struct RoutingRule: Codable, Equatable, Sendable {
    public let id: String
    public let classCode: String
    public let destinationTemplate: String

    public init(id: String, classCode: String, destinationTemplate: String) {
        self.id = id
        self.classCode = classCode
        self.destinationTemplate = destinationTemplate
    }

    enum CodingKeys: String, CodingKey {
        case id
        case classCode = "class_code"
        case destinationTemplate = "destination_template"
    }
}

public struct NamingAndRoutingRules: Codable, Equatable, Sendable {
    public let version: String
    public let namingRules: [NamingRule]
    public let routingRules: [RoutingRule]

    public init(version: String, namingRules: [NamingRule], routingRules: [RoutingRule]) {
        self.version = version
        self.namingRules = namingRules
        self.routingRules = routingRules
    }

    enum CodingKeys: String, CodingKey {
        case version
        case namingRules = "naming_rules"
        case routingRules = "routing_rules"
    }
}

public struct GuideExample: Codable, Equatable, Sendable {
    public let input: String
    public let output: String

    public init(input: String, output: String) {
        self.input = input
        self.output = output
    }
}

public struct RenamingGuide: Codable, Equatable, Sendable {
    public let title: String
    public let conventions: [String]
    public let examples: [GuideExample]

    public init(title: String, conventions: [String], examples: [GuideExample]) {
        self.title = title
        self.conventions = conventions
        self.examples = examples
    }
}
