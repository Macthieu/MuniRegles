import Foundation
import MuniReglesCore
import OrchivisteKitContracts

public enum CanonicalRunAdapterError: Error, Sendable {
    case unsupportedAction(String)
    case missingOperation
    case missingParameter(String)
    case invalidParameter(String, String)
    case sourceReadFailed(String)
    case decodeFailed(String)
    case writeFailed(String)
    case validationFailed(String)
    case runtimeFailure(String)

    var toolError: ToolError {
        switch self {
        case .unsupportedAction(let action):
            return ToolError(code: "UNSUPPORTED_ACTION", message: "Unsupported action: \(action)", retryable: false)
        case .missingOperation:
            return ToolError(code: "MISSING_OPERATION", message: "For action run, parameters.operation is required.", retryable: false)
        case .missingParameter(let parameter):
            return ToolError(code: "MISSING_PARAMETER", message: "Missing required parameter: \(parameter)", retryable: false)
        case .invalidParameter(let parameter, let reason):
            return ToolError(code: "INVALID_PARAMETER", message: "Invalid parameter \(parameter): \(reason)", retryable: false)
        case .sourceReadFailed(let reason):
            return ToolError(code: "SOURCE_READ_FAILED", message: reason, retryable: false)
        case .decodeFailed(let reason):
            return ToolError(code: "DECODE_FAILED", message: reason, retryable: false)
        case .writeFailed(let reason):
            return ToolError(code: "WRITE_FAILED", message: reason, retryable: true)
        case .validationFailed(let reason):
            return ToolError(code: "VALIDATION_FAILED", message: reason, retryable: false)
        case .runtimeFailure(let reason):
            return ToolError(code: "RUNTIME_FAILURE", message: reason, retryable: false)
        }
    }
}

private struct ResolvedContext: Sendable {
    let action: ReglesAction
    let paths: ReglesInputPaths
}

public enum CanonicalRunAdapter {
    private static let moduleVersion = "0.1.0"

    public static func execute(request: ToolRequest) -> ToolResult {
        let startedAt = CoreIO.isoTimestamp()

        do {
            let context = try resolveContext(from: request)

            switch context.action {
            case .validate:
                return try executeValidate(request: request, context: context, startedAt: startedAt)
            case .bundle:
                return try executeBundle(request: request, context: context, startedAt: startedAt)
            case .inspect:
                return try executeInspect(request: request, context: context, startedAt: startedAt)
            }
        } catch let adapterError as CanonicalRunAdapterError {
            return makeFailureResult(
                request: request,
                startedAt: startedAt,
                finishedAt: CoreIO.isoTimestamp(),
                errors: [adapterError.toolError],
                summary: "MuniRegles canonical execution failed."
            )
        } catch {
            return makeFailureResult(
                request: request,
                startedAt: startedAt,
                finishedAt: CoreIO.isoTimestamp(),
                errors: [CanonicalRunAdapterError.runtimeFailure(error.localizedDescription).toolError],
                summary: "MuniRegles canonical execution failed with an unexpected runtime error."
            )
        }
    }

    private static func executeValidate(
        request: ToolRequest,
        context: ResolvedContext,
        startedAt: String
    ) throws -> ToolResult {
        guard let classificationPath = context.paths.classificationPath else {
            throw CanonicalRunAdapterError.missingParameter("classification_path")
        }
        guard let rulesPath = context.paths.rulesPath else {
            throw CanonicalRunAdapterError.missingParameter("rules_path")
        }
        guard let guidePath = context.paths.guidePath else {
            throw CanonicalRunAdapterError.missingParameter("guide_path")
        }

        let classificationPlan: ClassificationPlan = try decodeFile(type: ClassificationPlan.self, path: classificationPath)
        let namingAndRoutingRules: NamingAndRoutingRules = try decodeFile(type: NamingAndRoutingRules.self, path: rulesPath)
        let renamingGuide: RenamingGuide = try decodeFile(type: RenamingGuide.self, path: guidePath)

        let report = ReglesValidator.validate(
            classificationPlan: classificationPlan,
            namingAndRoutingRules: namingAndRoutingRules,
            renamingGuide: renamingGuide,
            generatedAt: CoreIO.isoTimestamp()
        )

        var outputArtifacts: [ArtifactDescriptor] = []
        if let reportPath = context.paths.reportPath {
            do {
                try CoreIO.writeJSON(report, toPath: reportPath)
            } catch {
                throw CanonicalRunAdapterError.writeFailed(error.localizedDescription)
            }
            outputArtifacts.append(
                ArtifactDescriptor(
                    id: "validation_report",
                    kind: .report,
                    uri: fileURI(forPath: reportPath),
                    mediaType: "application/json"
                )
            )
        }

        let status = statusFromValidation(errorCount: report.errorCount, warningCount: report.warningCount)
        let finishedAt = CoreIO.isoTimestamp()

        return makeResult(
            request: request,
            startedAt: startedAt,
            finishedAt: finishedAt,
            status: status,
            summary: summaryForValidation(status: status),
            outputArtifacts: outputArtifacts,
            errors: status == .failed ? [CanonicalRunAdapterError.validationFailed("Validation report contains blocking errors.").toolError] : [],
            metadata: [
                "action": .string("validate"),
                "module_version": .string(moduleVersion),
                "taxonomy_id": .string(report.taxonomyID),
                "error_count": .number(Double(report.errorCount)),
                "warning_count": .number(Double(report.warningCount))
            ]
        )
    }

    private static func executeBundle(
        request: ToolRequest,
        context: ResolvedContext,
        startedAt: String
    ) throws -> ToolResult {
        guard let classificationPath = context.paths.classificationPath else {
            throw CanonicalRunAdapterError.missingParameter("classification_path")
        }
        guard let rulesPath = context.paths.rulesPath else {
            throw CanonicalRunAdapterError.missingParameter("rules_path")
        }
        guard let guidePath = context.paths.guidePath else {
            throw CanonicalRunAdapterError.missingParameter("guide_path")
        }
        guard let bundlePath = context.paths.bundlePath, !bundlePath.isEmpty else {
            throw CanonicalRunAdapterError.missingParameter("bundle_path")
        }

        let classificationData = try readData(path: classificationPath)
        let rulesData = try readData(path: rulesPath)
        let guideData = try readData(path: guidePath)

        let outcome: BundleBuildOutcome
        do {
            outcome = try ReglesBundler.build(
                classificationData: classificationData,
                rulesData: rulesData,
                guideData: guideData,
                moduleVersion: moduleVersion,
                generatedAt: CoreIO.isoTimestamp()
            )
        } catch {
            throw CanonicalRunAdapterError.decodeFailed(error.localizedDescription)
        }

        var outputArtifacts: [ArtifactDescriptor] = []

        if let reportPath = context.paths.reportPath {
            do {
                try CoreIO.writeJSON(outcome.validationReport, toPath: reportPath)
            } catch {
                throw CanonicalRunAdapterError.writeFailed(error.localizedDescription)
            }
            outputArtifacts.append(
                ArtifactDescriptor(
                    id: "validation_report",
                    kind: .report,
                    uri: fileURI(forPath: reportPath),
                    mediaType: "application/json"
                )
            )
        }

        if outcome.validationReport.errorCount > 0 {
            let finishedAt = CoreIO.isoTimestamp()
            return makeResult(
                request: request,
                startedAt: startedAt,
                finishedAt: finishedAt,
                status: .failed,
                summary: "Bundle generation aborted: validation contains blocking errors.",
                outputArtifacts: outputArtifacts,
                errors: [CanonicalRunAdapterError.validationFailed("Validation report contains \(outcome.validationReport.errorCount) blocking error(s).").toolError],
                metadata: [
                    "action": .string("bundle"),
                    "module_version": .string(moduleVersion),
                    "taxonomy_id": .string(outcome.validationReport.taxonomyID),
                    "error_count": .number(Double(outcome.validationReport.errorCount)),
                    "warning_count": .number(Double(outcome.validationReport.warningCount))
                ]
            )
        }

        let bundleData: Data
        do {
            bundleData = try CoreIO.encode(outcome.bundle)
            try CoreIO.writeData(bundleData, toPath: bundlePath)
        } catch {
            throw CanonicalRunAdapterError.writeFailed(error.localizedDescription)
        }

        outputArtifacts.append(
            ArtifactDescriptor(
                id: "regles_bundle",
                kind: .output,
                uri: fileURI(forPath: bundlePath),
                mediaType: "application/json",
                checksum: Checksum.fnv1a64Hex(bundleData),
                sizeBytes: bundleData.count
            )
        )

        let status: ToolStatus = outcome.validationReport.warningCount > 0 ? .needsReview : .succeeded
        let finishedAt = CoreIO.isoTimestamp()

        return makeResult(
            request: request,
            startedAt: startedAt,
            finishedAt: finishedAt,
            status: status,
            summary: status == .succeeded ? "Bundle generated successfully." : "Bundle generated with warnings.",
            outputArtifacts: outputArtifacts,
            errors: [],
            metadata: [
                "action": .string("bundle"),
                "module_version": .string(moduleVersion),
                "taxonomy_id": .string(outcome.validationReport.taxonomyID),
                "error_count": .number(Double(outcome.validationReport.errorCount)),
                "warning_count": .number(Double(outcome.validationReport.warningCount))
            ]
        )
    }

    private static func executeInspect(
        request: ToolRequest,
        context: ResolvedContext,
        startedAt: String
    ) throws -> ToolResult {
        guard let bundlePath = context.paths.bundlePath, !bundlePath.isEmpty else {
            throw CanonicalRunAdapterError.missingParameter("bundle_path")
        }

        let bundle: ReglesBundle = try decodeFile(type: ReglesBundle.self, path: bundlePath)
        let report = ReglesInspector.inspect(bundle: bundle, generatedAt: CoreIO.isoTimestamp())

        var outputArtifacts: [ArtifactDescriptor] = []
        if let reportPath = context.paths.reportPath {
            do {
                try CoreIO.writeJSON(report, toPath: reportPath)
            } catch {
                throw CanonicalRunAdapterError.writeFailed(error.localizedDescription)
            }
            outputArtifacts.append(
                ArtifactDescriptor(
                    id: "inspect_report",
                    kind: .report,
                    uri: fileURI(forPath: reportPath),
                    mediaType: "application/json"
                )
            )
        }

        let status = statusFromValidation(errorCount: report.errorCount, warningCount: report.warningCount)
        let finishedAt = CoreIO.isoTimestamp()

        return makeResult(
            request: request,
            startedAt: startedAt,
            finishedAt: finishedAt,
            status: status,
            summary: status == .failed ? "Bundle inspection found blocking errors." : "Bundle inspection completed.",
            outputArtifacts: outputArtifacts,
            errors: status == .failed ? [CanonicalRunAdapterError.validationFailed("Bundle inspection found blocking errors.").toolError] : [],
            metadata: [
                "action": .string("inspect"),
                "module_version": .string(moduleVersion),
                "taxonomy_id": .string(report.taxonomyID),
                "error_count": .number(Double(report.errorCount)),
                "warning_count": .number(Double(report.warningCount)),
                "classification_entry_count": .number(Double(report.classificationEntryCount)),
                "naming_rule_count": .number(Double(report.namingRuleCount)),
                "routing_rule_count": .number(Double(report.routingRuleCount)),
                "guide_convention_count": .number(Double(report.guideConventionCount))
            ]
        )
    }

    private static func resolveContext(from request: ToolRequest) throws -> ResolvedContext {
        let action = try resolveAction(from: request)

        let classificationPath = try resolvePathParameter(
            key: "classification_path",
            request: request,
            artifactFallbackIDs: ["classification_plan", "classification"]
        )
        let rulesPath = try resolvePathParameter(
            key: "rules_path",
            request: request,
            artifactFallbackIDs: ["naming_and_routing_rules", "rules"]
        )
        let guidePath = try resolvePathParameter(
            key: "guide_path",
            request: request,
            artifactFallbackIDs: ["renaming_guide", "guide"]
        )
        let bundlePath = try resolvePathParameter(
            key: "bundle_path",
            request: request,
            artifactFallbackIDs: ["regles_bundle", "bundle"]
        )
        let reportPath = try resolvePathParameter(
            key: "report_path",
            request: request,
            artifactFallbackIDs: []
        )

        return ResolvedContext(
            action: action,
            paths: ReglesInputPaths(
                classificationPath: classificationPath,
                rulesPath: rulesPath,
                guidePath: guidePath,
                bundlePath: bundlePath,
                reportPath: reportPath
            )
        )
    }

    private static func resolveAction(from request: ToolRequest) throws -> ReglesAction {
        let normalizedAction = request.action.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()

        if let direct = ReglesAction(rawValue: normalizedAction) {
            return direct
        }

        guard normalizedAction == "run" else {
            throw CanonicalRunAdapterError.unsupportedAction(request.action)
        }

        guard let operation = request.parameters["operation"] else {
            throw CanonicalRunAdapterError.missingOperation
        }

        guard case .string(let rawOperation) = operation else {
            throw CanonicalRunAdapterError.invalidParameter("operation", "expected string")
        }

        let normalizedOperation = rawOperation.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard let action = ReglesAction(rawValue: normalizedOperation) else {
            throw CanonicalRunAdapterError.invalidParameter("operation", "unsupported operation \(rawOperation)")
        }

        return action
    }

    private static func resolvePathParameter(
        key: String,
        request: ToolRequest,
        artifactFallbackIDs: [String]
    ) throws -> String? {
        if let value = request.parameters[key] {
            guard case .string(let rawValue) = value else {
                throw CanonicalRunAdapterError.invalidParameter(key, "expected string")
            }
            let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : resolvePathFromURIOrPath(trimmed)
        }

        guard !artifactFallbackIDs.isEmpty else {
            return nil
        }

        if let artifact = request.inputArtifacts.first(where: { artifact in
            artifact.kind == .input && artifactFallbackIDs.contains(artifact.id)
        }) {
            return resolvePathFromURIOrPath(artifact.uri)
        }

        return nil
    }

    private static func decodeFile<T: Decodable>(type: T.Type, path: String) throws -> T {
        do {
            return try CoreIO.decode(type, fromPath: path)
        } catch {
            throw CanonicalRunAdapterError.decodeFailed(error.localizedDescription)
        }
    }

    private static func readData(path: String) throws -> Data {
        do {
            return try CoreIO.readData(atPath: path)
        } catch {
            throw CanonicalRunAdapterError.sourceReadFailed(error.localizedDescription)
        }
    }

    private static func statusFromValidation(errorCount: Int, warningCount: Int) -> ToolStatus {
        if errorCount > 0 {
            return .failed
        }
        if warningCount > 0 {
            return .needsReview
        }
        return .succeeded
    }

    private static func summaryForValidation(status: ToolStatus) -> String {
        switch status {
        case .succeeded:
            return "Validation completed successfully."
        case .needsReview:
            return "Validation completed with warnings."
        case .failed:
            return "Validation failed with blocking errors."
        default:
            return "Validation completed."
        }
    }

    private static func makeResult(
        request: ToolRequest,
        startedAt: String,
        finishedAt: String,
        status: ToolStatus,
        summary: String,
        outputArtifacts: [ArtifactDescriptor],
        errors: [ToolError],
        metadata: [String: JSONValue]
    ) -> ToolResult {
        ToolResult(
            requestID: request.requestID,
            tool: request.tool,
            status: status,
            startedAt: startedAt,
            finishedAt: finishedAt,
            progressEvents: [
                ProgressEvent(
                    requestID: request.requestID,
                    status: .running,
                    stage: "load_input",
                    percent: 30,
                    message: "Canonical request parsed.",
                    occurredAt: startedAt
                ),
                ProgressEvent(
                    requestID: request.requestID,
                    status: .running,
                    stage: "execute_action",
                    percent: 80,
                    message: "Action processing complete.",
                    occurredAt: finishedAt
                ),
                ProgressEvent(
                    requestID: request.requestID,
                    status: status,
                    stage: "completed",
                    percent: 100,
                    message: summary,
                    occurredAt: finishedAt
                )
            ],
            outputArtifacts: outputArtifacts,
            errors: errors,
            summary: summary,
            metadata: metadata
        )
    }

    private static func makeFailureResult(
        request: ToolRequest,
        startedAt: String,
        finishedAt: String,
        errors: [ToolError],
        summary: String
    ) -> ToolResult {
        ToolResult(
            requestID: request.requestID,
            tool: request.tool,
            status: .failed,
            startedAt: startedAt,
            finishedAt: finishedAt,
            progressEvents: [
                ProgressEvent(
                    requestID: request.requestID,
                    status: .failed,
                    stage: "failed",
                    percent: 100,
                    message: summary,
                    occurredAt: finishedAt
                )
            ],
            outputArtifacts: [],
            errors: errors,
            summary: summary,
            metadata: ["module_version": .string(moduleVersion)]
        )
    }

    private static func fileURI(forPath path: String) -> String {
        URL(fileURLWithPath: path).absoluteString
    }

    private static func resolvePathFromURIOrPath(_ value: String) -> String {
        guard value.lowercased().hasPrefix("file://") else {
            return value
        }
        return URL(string: value)?.path ?? value
    }
}
