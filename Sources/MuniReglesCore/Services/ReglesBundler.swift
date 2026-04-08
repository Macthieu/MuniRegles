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

        let namingRuleContracts = namingAndRoutingRules.namingRules.map { rule in
            NamingRuleContract(
                moduleVersion: manifest.moduleVersion,
                bundleVersion: manifest.bundleVersion,
                ruleID: rule.id,
                template: rule.template,
                requiredMetadataFields: requiredMetadataFields(fromTemplate: rule.template)
            )
        }

        let bundle = ReglesBundle(
            manifest: manifest,
            classificationPlan: classificationPlan,
            namingAndRoutingRules: namingAndRoutingRules,
            renamingGuide: renamingGuide,
            namingRuleContracts: namingRuleContracts
        )

        return BundleBuildOutcome(bundle: bundle, validationReport: validationReport)
    }

    private static func requiredMetadataFields(fromTemplate template: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: #"\{([^{}]+)\}"#) else {
            return []
        }

        let range = NSRange(template.startIndex..<template.endIndex, in: template)
        let matches = regex.matches(in: template, options: [], range: range)

        var fields: Set<String> = []
        fields.reserveCapacity(matches.count)

        for match in matches {
            guard match.numberOfRanges > 1,
                  let fieldRange = Range(match.range(at: 1), in: template) else {
                continue
            }
            let field = template[fieldRange]
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .lowercased()
            if !field.isEmpty {
                fields.insert(field)
            }
        }

        return fields.sorted()
    }
}
