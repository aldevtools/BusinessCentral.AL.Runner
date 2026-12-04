XliffEnumExtSameAppMergedUnit => {
    id: "xliff-enum-ext-same-app-merged-unit",
    assumed: "For an enum that an enum extension of the enum's own app extends, with the enum's app shipping a translation file of the language in force (nl-NL under 1043 and 2067), a value that a same-app extension adds reads the unit `Enum <enum> - EnumValue <value> - Property Caption` of that file, and the unit `EnumExtension <extension> - EnumValue <value> - Property Caption` is not read: the value keeps its source caption when only that unit exists, and the `Enum` unit's target wins when both exist. Values the enum declares read their `Enum` unit as for any enum. Format shows that text; Evaluate accepts the shown text, the value name and the ordinal, and rejects the source caption of a translated value and the target of the unread unit. Values of an extension in a second app read that app's `EnumExtension` unit as pinned (localization/enum-ext-xliff/RxXlStatusExtTests.al).",
    tests: "No Microsoft test. Outside report al-runner issue 6924 (extended enums in an app with a translation file).",
    probe: "corpus PR 1929, tests/al-language/localization/app-xliff/enum-ext-same-app/EnumExtSameApp.al, codeunit \"LT SameApp EnumExt Tests\": Format :214-:269, Evaluate :298-:398; the same readings on majors 27, 28 and 29 in a local BC.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr1929:"LT SameApp EnumExt Tests""#],
        since: "2026-12-04",
    },
}
