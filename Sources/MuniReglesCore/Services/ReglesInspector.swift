import Foundation

public enum ReglesInspector {
    public static func inspect(
        bundle: ReglesBundle,
        generatedAt: String = CoreIO.isoTimestamp()
    ) -> InspectReport {
        let validation = ReglesValidator.validate(
            classificationPlan: bundle.classificationPlan,
            namingAndRoutingRules: bundle.namingAndRoutingRules,
            renamingGuide: bundle.renamingGuide,
            generatedAt: generatedAt
        )

        return InspectReport(
            generatedAt: generatedAt,
            bundleVersion: bundle.manifest.bundleVersion,
            moduleVersion: bundle.manifest.moduleVersion,
            taxonomyID: bundle.classificationPlan.taxonomyID,
            classificationEntryCount: bundle.classificationPlan.entries.count,
            namingRuleCount: bundle.namingAndRoutingRules.namingRules.count,
            routingRuleCount: bundle.namingAndRoutingRules.routingRules.count,
            guideConventionCount: bundle.renamingGuide.conventions.count,
            errorCount: validation.errorCount,
            warningCount: validation.warningCount
        )
    }
}
