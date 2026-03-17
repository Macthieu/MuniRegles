import Foundation

public enum ReglesValidator {
    public static func validate(
        classificationPlan: ClassificationPlan,
        namingAndRoutingRules: NamingAndRoutingRules,
        renamingGuide: RenamingGuide,
        generatedAt: String = CoreIO.isoTimestamp()
    ) -> ValidationReport {
        var issues: [ValidationIssue] = []

        let taxonomyID = classificationPlan.taxonomyID.trimmingCharacters(in: .whitespacesAndNewlines)
        if taxonomyID.isEmpty {
            issues.append(
                ValidationIssue(
                    severity: .error,
                    code: "CLASSIFICATION_TAXONOMY_MISSING",
                    message: "classification_plan.taxonomy_id is required.",
                    field: "classification_plan.taxonomy_id"
                )
            )
        }

        if classificationPlan.entries.isEmpty {
            issues.append(
                ValidationIssue(
                    severity: .error,
                    code: "CLASSIFICATION_EMPTY",
                    message: "classification_plan.entries must contain at least one entry.",
                    field: "classification_plan.entries"
                )
            )
        }

        let classCodes = classificationPlan.entries.map { $0.code.trimmingCharacters(in: .whitespacesAndNewlines) }
        let duplicateClassCodes = duplicates(in: classCodes)
        for code in duplicateClassCodes.sorted() {
            issues.append(
                ValidationIssue(
                    severity: .error,
                    code: "CLASSIFICATION_DUPLICATE_CODE",
                    message: "Duplicate class code detected: \(code)",
                    field: "classification_plan.entries.code"
                )
            )
        }

        for (index, entry) in classificationPlan.entries.enumerated() {
            if entry.code.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                issues.append(
                    ValidationIssue(
                        severity: .error,
                        code: "CLASSIFICATION_CODE_MISSING",
                        message: "Classification entry at index \(index) is missing code.",
                        field: "classification_plan.entries[\(index)].code"
                    )
                )
            }
            if entry.label.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                issues.append(
                    ValidationIssue(
                        severity: .error,
                        code: "CLASSIFICATION_LABEL_MISSING",
                        message: "Classification entry at index \(index) is missing label.",
                        field: "classification_plan.entries[\(index)].label"
                    )
                )
            }
            if entry.path.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                issues.append(
                    ValidationIssue(
                        severity: .warning,
                        code: "CLASSIFICATION_PATH_MISSING",
                        message: "Classification entry at index \(index) has an empty path.",
                        field: "classification_plan.entries[\(index)].path"
                    )
                )
            }
        }

        let namingRuleIDs = namingAndRoutingRules.namingRules.map { $0.id.trimmingCharacters(in: .whitespacesAndNewlines) }
        let duplicateNamingRuleIDs = duplicates(in: namingRuleIDs)
        for id in duplicateNamingRuleIDs.sorted() {
            issues.append(
                ValidationIssue(
                    severity: .error,
                    code: "NAMING_RULE_DUPLICATE_ID",
                    message: "Duplicate naming rule id detected: \(id)",
                    field: "naming_and_routing_rules.naming_rules.id"
                )
            )
        }

        for (index, rule) in namingAndRoutingRules.namingRules.enumerated() {
            if rule.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                issues.append(
                    ValidationIssue(
                        severity: .error,
                        code: "NAMING_RULE_ID_MISSING",
                        message: "Naming rule at index \(index) is missing id.",
                        field: "naming_and_routing_rules.naming_rules[\(index)].id"
                    )
                )
            }
            if rule.template.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                issues.append(
                    ValidationIssue(
                        severity: .error,
                        code: "NAMING_RULE_TEMPLATE_MISSING",
                        message: "Naming rule \(rule.id) is missing template.",
                        field: "naming_and_routing_rules.naming_rules[\(index)].template"
                    )
                )
            }
            if !rule.template.contains("{") || !rule.template.contains("}") {
                issues.append(
                    ValidationIssue(
                        severity: .warning,
                        code: "NAMING_RULE_TEMPLATE_STATIC",
                        message: "Naming rule \(rule.id) template looks static and may not include placeholders.",
                        field: "naming_and_routing_rules.naming_rules[\(index)].template"
                    )
                )
            }
        }

        let routingRuleIDs = namingAndRoutingRules.routingRules.map { $0.id.trimmingCharacters(in: .whitespacesAndNewlines) }
        let duplicateRoutingRuleIDs = duplicates(in: routingRuleIDs)
        for id in duplicateRoutingRuleIDs.sorted() {
            issues.append(
                ValidationIssue(
                    severity: .error,
                    code: "ROUTING_RULE_DUPLICATE_ID",
                    message: "Duplicate routing rule id detected: \(id)",
                    field: "naming_and_routing_rules.routing_rules.id"
                )
            )
        }

        let knownClassCodes = Set(classCodes.filter { !$0.isEmpty })
        for (index, rule) in namingAndRoutingRules.routingRules.enumerated() {
            let classCode = rule.classCode.trimmingCharacters(in: .whitespacesAndNewlines)
            if classCode.isEmpty {
                issues.append(
                    ValidationIssue(
                        severity: .error,
                        code: "ROUTING_RULE_CLASS_CODE_MISSING",
                        message: "Routing rule \(rule.id) is missing class_code.",
                        field: "naming_and_routing_rules.routing_rules[\(index)].class_code"
                    )
                )
            } else if !knownClassCodes.contains(classCode) {
                issues.append(
                    ValidationIssue(
                        severity: .error,
                        code: "ROUTING_RULE_UNKNOWN_CLASS_CODE",
                        message: "Routing rule \(rule.id) references unknown class_code \(classCode).",
                        field: "naming_and_routing_rules.routing_rules[\(index)].class_code"
                    )
                )
            }

            if rule.destinationTemplate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                issues.append(
                    ValidationIssue(
                        severity: .error,
                        code: "ROUTING_RULE_DESTINATION_TEMPLATE_MISSING",
                        message: "Routing rule \(rule.id) is missing destination_template.",
                        field: "naming_and_routing_rules.routing_rules[\(index)].destination_template"
                    )
                )
            }
        }

        if renamingGuide.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            issues.append(
                ValidationIssue(
                    severity: .error,
                    code: "GUIDE_TITLE_MISSING",
                    message: "renaming_guide.title is required.",
                    field: "renaming_guide.title"
                )
            )
        }

        if renamingGuide.conventions.isEmpty {
            issues.append(
                ValidationIssue(
                    severity: .error,
                    code: "GUIDE_CONVENTIONS_EMPTY",
                    message: "renaming_guide.conventions must contain at least one rule.",
                    field: "renaming_guide.conventions"
                )
            )
        }

        let warningCount = issues.filter { $0.severity == .warning }.count
        let errorCount = issues.filter { $0.severity == .error }.count

        return ValidationReport(
            generatedAt: generatedAt,
            taxonomyID: taxonomyID,
            errorCount: errorCount,
            warningCount: warningCount,
            issues: issues
        )
    }

    private static func duplicates(in values: [String]) -> Set<String> {
        var seen: Set<String> = []
        var duplicates: Set<String> = []

        for value in values where !value.isEmpty {
            if !seen.insert(value).inserted {
                duplicates.insert(value)
            }
        }

        return duplicates
    }
}
