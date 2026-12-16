EnumExtensionValueOrder => {
    id: "enum-extension-value-order",
    assumed: "AL sees the values of an enum that several enum extensions of one app extend in this order: the values of the enum, then those of the extensions by the object id of the extension, each as declared, whatever the files, the places, the names and the ordinals. Enum.Ordinals() and Names(), FieldRef.GetEnumValueOrdinal, GetEnumValueName and GetEnumValueCaption by index, FieldRef.OptionMembers, OptionString and OptionCaption of an enum field, and GetOption of a page control without ValuesAllowed and without an OptionCaption. Marked when the order of the program (by file and place) gives another value at the index that is read, or another list; EnumValueCount, OptionCount and every read by an ordinal, a name or a caption assume nothing. Extensions of several apps keep the order of the apps, and only those of one app go by id. A control with an OptionCaption, ValuesAllowed, a caption with a comma, and OptionString of the virtual table Field keep the order of the program, without a mark.",
    tests: "Corpus PR https://github.com/aldevtools/BusinessCentral.AL.Language.Tests/pull/2338 (open, not yet pinned), table-objects/extensions/extension-list-order/ExtensionListOrder.al, measured by that PR's CI for Enum.Ordinals() and FieldRef.GetEnumValueOrdinal: three extensions in one file, the first with the middle id, 20, 5, 41, 40, 31, 30, 11, 10, and three in Beta.al, alpha.al and gamma.al, 20, 5, 23, 22, 33, 32, 13, 12. The lists of names, members, captions and page options are cells of the same file that its next run reads. Al-runner issue 10897.",
    probe: "Pin corpus PR 2338 with the next corpus bump. Still to measure: extensions of two or more apps, which need the cross-app fixtures of the corpus; a control with an OptionCaption.",
    awaiting: Awaiting {
        issues: &[10897],
        cases: &[r#"corpus-pr2338:"LT XLO List Order Tests""#],
        since: "2026-12-16",
    },
}
