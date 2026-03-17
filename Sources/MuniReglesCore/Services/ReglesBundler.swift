import Foundation

public struct BundleBuildOutcome: Sendable {
    public let bundle: ReglesBundle
    public let validationReport: ValidationReport

    public init(bundle: ReglesBundle, validationReport: ValidationReport) {
        self.bundle = bundle
        self.validationReport = validationReport
    }
}

public enum ReglesBundler {
    public static func build(
        classificationData: Data,
        rulesData: Data,
        guideData: Data,
        moduleVersion: String,
        generatedAt: String = CoreIO.isoTimestamp()
    ) throws -> BundleBuildOutcome {
        let classificationPlan = try JSONDecoder().decode(ClassificationPlan.self, from: classificationData)
        let namingAndRoutingRules = try JSONDecoder().decode(NamingAndRoutingRules.self, from: rulesData)
        let renamingGuide = try JSONDecoder().decode(RenamingGuide.self, from: guideData)

        let validationReport = ReglesValidator.validate(
            classificationPlan: classificationPlan,
            namingAndRoutingRules: namingAndRoutingRules,
            renamingGuide: renamingGuide,
            generatedAt: generatedAt
        )

        let sourceChecksums: [String: String] = [
            "classification_plan": Checksum.fnv1a64Hex(classificationData),
            "naming_and_routing_rules": Checksum.fnv1a64Hex(rulesData),
            "renaming_guide": Checksum.fnv1a64Hex(guideData)
        ]

        let manifest = ReglesBundleManifest(
            bundleVersion: "1.0",
            moduleVersion: moduleVersion,
            generatedAt: generatedAt,
            sourceChecksums: sourceChecksums
        )

        let bundle = ReglesBundle(
            manifest: manifest,
            classificationPlan: classificationPlan,
            namingAndRoutingRules: namingAndRoutingRules,
            renamingGuide: renamingGuide
        )

        return BundleBuildOutcome(bundle: bundle, validationReport: validationReport)
    }
}
