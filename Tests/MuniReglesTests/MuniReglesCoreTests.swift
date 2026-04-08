import Foundation
import OrchivisteKitContracts
import Testing
@testable import MuniReglesCore
@testable import MuniReglesInterop

struct MuniReglesCoreTests {
    @Test
    func validatorDetectsDuplicateAndUnknownCodes() {
        let classification = ClassificationPlan(
            taxonomyID: "TAX-01",
            version: "2026.1",
            entries: [
                ClassificationEntry(code: "A1", label: "Arrêtés", path: "Municipal/Arretes"),
                ClassificationEntry(code: "A1", label: "Doublon", path: "Municipal/Doublon")
            ]
        )

        let rules = NamingAndRoutingRules(
            version: "2026.1",
            namingRules: [
                NamingRule(id: "default", label: "Defaut", template: "{class_code}-{date}-{subject}")
            ],
            routingRules: [
                RoutingRule(id: "route-1", classCode: "ZZ", destinationTemplate: "Archives/{year}/{class_code}")
            ]
        )

        let guide = RenamingGuide(
            title: "Guide",
            conventions: ["Toujours utiliser la date ISO"],
            examples: [GuideExample(input: "doc.pdf", output: "A1-2026-03-17-doc.pdf")]
        )

        let report = ReglesValidator.validate(
            classificationPlan: classification,
            namingAndRoutingRules: rules,
            renamingGuide: guide,
            generatedAt: "2026-03-17T00:00:00Z"
        )

        #expect(report.errorCount >= 2)
        #expect(report.issues.contains(where: { $0.code == "CLASSIFICATION_DUPLICATE_CODE" }))
        #expect(report.issues.contains(where: { $0.code == "ROUTING_RULE_UNKNOWN_CLASS_CODE" }))
    }

    @Test
    func canonicalValidateRunWritesReport() throws {
        let paths = try makeValidFixtureFiles(prefix: "validate")

        let request = ToolRequest(
            requestID: "req-validate",
            tool: "MuniRegles",
            action: "run",
            parameters: [
                "operation": .string("validate"),
                "classification_path": .string(paths.classification.path),
                "rules_path": .string(paths.rules.path),
                "guide_path": .string(paths.guide.path),
                "report_path": .string(paths.report.path)
            ]
        )

        let result = CanonicalRunAdapter.execute(request: request)

        #expect(result.status == .succeeded)
        #expect(result.errors.isEmpty)
        #expect(result.outputArtifacts.contains(where: { $0.id == "validation_report" }))
        #expect(FileManager.default.fileExists(atPath: paths.report.path))
    }

    @Test
    func canonicalBundleThenInspectSucceeds() throws {
        let paths = try makeValidFixtureFiles(prefix: "bundle")

        let bundleRequest = ToolRequest(
            requestID: "req-bundle",
            tool: "MuniRegles",
            action: "bundle",
            parameters: [
                "classification_path": .string(paths.classification.path),
                "rules_path": .string(paths.rules.path),
                "guide_path": .string(paths.guide.path),
                "bundle_path": .string(paths.bundle.path),
                "report_path": .string(paths.report.path)
            ]
        )

        let bundleResult = CanonicalRunAdapter.execute(request: bundleRequest)

        #expect(bundleResult.status == .succeeded)
        #expect(bundleResult.errors.isEmpty)
        #expect(FileManager.default.fileExists(atPath: paths.bundle.path))

        let bundleData = try Data(contentsOf: paths.bundle)
        let bundle = try JSONDecoder().decode(ReglesBundle.self, from: bundleData)
        #expect(bundle.manifest.bundleVersion == "1.0")
        #expect(bundle.manifest.moduleVersion == "0.1.0")
        #expect(bundle.namingRuleContracts.count == 2)
        #expect(bundle.namingRuleContracts.contains(where: {
            $0.ruleID == "std" &&
                $0.template == "{class_code}-{date}-{subject}-{seq}" &&
                $0.requiredMetadataFields == ["class_code", "date", "seq", "subject"]
        }))
        #expect(bundle.namingRuleContracts.contains(where: {
            $0.ruleID == "short" &&
                $0.template == "{class_code}-{date}-{subject}" &&
                $0.requiredMetadataFields == ["class_code", "date", "subject"]
        }))

        let inspectRequest = ToolRequest(
            requestID: "req-inspect",
            tool: "MuniRegles",
            action: "inspect",
            parameters: [
                "bundle_path": .string(paths.bundle.path),
                "report_path": .string(paths.inspect.path)
            ]
        )

        let inspectResult = CanonicalRunAdapter.execute(request: inspectRequest)

        #expect(inspectResult.status == .succeeded)
        #expect(inspectResult.errors.isEmpty)
        #expect(FileManager.default.fileExists(atPath: paths.inspect.path))
    }

    @Test
    func canonicalBundleFailsOnInvalidData() throws {
        let paths = try makeInvalidFixtureFiles(prefix: "invalid")

        let request = ToolRequest(
            requestID: "req-invalid",
            tool: "MuniRegles",
            action: "bundle",
            parameters: [
                "classification_path": .string(paths.classification.path),
                "rules_path": .string(paths.rules.path),
                "guide_path": .string(paths.guide.path),
                "bundle_path": .string(paths.bundle.path)
            ]
        )

        let result = CanonicalRunAdapter.execute(request: request)

        #expect(result.status == .failed)
        #expect(result.errors.contains(where: { $0.code == "VALIDATION_FAILED" }))
        #expect(!FileManager.default.fileExists(atPath: paths.bundle.path))
    }
}

private struct FixturePaths {
    let classification: URL
    let rules: URL
    let guide: URL
    let report: URL
    let bundle: URL
    let inspect: URL
}

private func makeValidFixtureFiles(prefix: String) throws -> FixturePaths {
    let root = FileManager.default.temporaryDirectory
        .appendingPathComponent("muni-regles-tests", isDirectory: true)
        .appendingPathComponent("\(prefix)-\(UUID().uuidString)", isDirectory: true)

    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)

    let classification = root.appendingPathComponent("classification.json")
    let rules = root.appendingPathComponent("rules.json")
    let guide = root.appendingPathComponent("guide.json")

    let classificationPayload = ClassificationPlan(
        taxonomyID: "TAX-100",
        version: "2026.1",
        entries: [
            ClassificationEntry(code: "FIN-01", label: "Comptes", path: "Municipal/Finances/Comptes"),
            ClassificationEntry(code: "ADM-02", label: "Résolutions", path: "Municipal/Administration/Resolutions")
        ]
    )

    let rulesPayload = NamingAndRoutingRules(
        version: "2026.1",
        namingRules: [
            NamingRule(id: "std", label: "Standard", template: "{class_code}-{date}-{subject}-{seq}"),
            NamingRule(id: "short", label: "Court", template: "{class_code}-{date}-{subject}")
        ],
        routingRules: [
            RoutingRule(id: "route-fin", classCode: "FIN-01", destinationTemplate: "Archives/{year}/FIN/{class_code}"),
            RoutingRule(id: "route-adm", classCode: "ADM-02", destinationTemplate: "Archives/{year}/ADM/{class_code}")
        ]
    )

    let guidePayload = RenamingGuide(
        title: "Guide interne",
        conventions: [
            "Utiliser les dates ISO (YYYY-MM-DD)",
            "Utiliser des identifiants stables pour les sujets"
        ],
        examples: [
            GuideExample(input: "resolution-17.pdf", output: "ADM-02-2026-03-17-resolution-17-001.pdf")
        ]
    )

    try writeJSON(classificationPayload, to: classification)
    try writeJSON(rulesPayload, to: rules)
    try writeJSON(guidePayload, to: guide)

    return FixturePaths(
        classification: classification,
        rules: rules,
        guide: guide,
        report: root.appendingPathComponent("validation_report.json"),
        bundle: root.appendingPathComponent("muniregles_bundle.json"),
        inspect: root.appendingPathComponent("inspect_report.json")
    )
}

private func makeInvalidFixtureFiles(prefix: String) throws -> FixturePaths {
    let valid = try makeValidFixtureFiles(prefix: prefix)

    let invalidRules = NamingAndRoutingRules(
        version: "2026.1",
        namingRules: [
            NamingRule(id: "std", label: "Standard", template: "")
        ],
        routingRules: [
            RoutingRule(id: "route-invalid", classCode: "UNKNOWN", destinationTemplate: "")
        ]
    )

    try writeJSON(invalidRules, to: valid.rules)
    return valid
}

private func writeJSON<T: Encodable>(_ value: T, to url: URL) throws {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
    let data = try encoder.encode(value)
    try data.write(to: url, options: .atomic)
}
