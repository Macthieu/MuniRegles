import Foundation

public struct ReglesBundleManifest: Codable, Equatable, Sendable {
    public let bundleVersion: String
    public let moduleVersion: String
    public let generatedAt: String
    public let sourceChecksums: [String: String]

    public init(
        bundleVersion: String,
        moduleVersion: String,
        generatedAt: String,
        sourceChecksums: [String: String]
    ) {
        self.bundleVersion = bundleVersion
        self.moduleVersion = moduleVersion
        self.generatedAt = generatedAt
        self.sourceChecksums = sourceChecksums
    }

    enum CodingKeys: String, CodingKey {
        case bundleVersion = "bundle_version"
        case moduleVersion = "module_version"
        case generatedAt = "generated_at"
        case sourceChecksums = "source_checksums"
    }
}

public struct ReglesBundle: Codable, Equatable, Sendable {
    public let manifest: ReglesBundleManifest
    public let classificationPlan: ClassificationPlan
    public let namingAndRoutingRules: NamingAndRoutingRules
    public let renamingGuide: RenamingGuide

    public init(
        manifest: ReglesBundleManifest,
        classificationPlan: ClassificationPlan,
        namingAndRoutingRules: NamingAndRoutingRules,
        renamingGuide: RenamingGuide
    ) {
        self.manifest = manifest
        self.classificationPlan = classificationPlan
        self.namingAndRoutingRules = namingAndRoutingRules
        self.renamingGuide = renamingGuide
    }

    enum CodingKeys: String, CodingKey {
        case manifest
        case classificationPlan = "classification_plan"
        case namingAndRoutingRules = "naming_and_routing_rules"
        case renamingGuide = "renaming_guide"
    }
}

public struct InspectReport: Codable, Equatable, Sendable {
    public let generatedAt: String
    public let bundleVersion: String
    public let moduleVersion: String
    public let taxonomyID: String
    public let classificationEntryCount: Int
    public let namingRuleCount: Int
    public let routingRuleCount: Int
    public let guideConventionCount: Int
    public let errorCount: Int
    public let warningCount: Int

    public init(
        generatedAt: String,
        bundleVersion: String,
        moduleVersion: String,
        taxonomyID: String,
        classificationEntryCount: Int,
        namingRuleCount: Int,
        routingRuleCount: Int,
        guideConventionCount: Int,
        errorCount: Int,
        warningCount: Int
    ) {
        self.generatedAt = generatedAt
        self.bundleVersion = bundleVersion
        self.moduleVersion = moduleVersion
        self.taxonomyID = taxonomyID
        self.classificationEntryCount = classificationEntryCount
        self.namingRuleCount = namingRuleCount
        self.routingRuleCount = routingRuleCount
        self.guideConventionCount = guideConventionCount
        self.errorCount = errorCount
        self.warningCount = warningCount
    }

    enum CodingKeys: String, CodingKey {
        case generatedAt = "generated_at"
        case bundleVersion = "bundle_version"
        case moduleVersion = "module_version"
        case taxonomyID = "taxonomy_id"
        case classificationEntryCount = "classification_entry_count"
        case namingRuleCount = "naming_rule_count"
        case routingRuleCount = "routing_rule_count"
        case guideConventionCount = "guide_convention_count"
        case errorCount = "error_count"
        case warningCount = "warning_count"
    }
}
