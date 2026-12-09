MediaTextGuidAndTenantMedia => {
    id: "media-text-guid-and-tenant-media",
    assumed: "On Business Central 27, 28 and 29: (1) A Text holding a GUID with hyphens, with or without braces, assigned through FieldRef.Value, FieldRef.Value(), or FieldRef.Validate to a Media or MediaSet field is that GUID, and an empty Text or a Text that is no GUID raises InvalidGuidFormat. (2) Tenant Media Set lists one row per item of every MediaSet the session holds (ID the set, Media ID the item, Company Name the session company), and a read of an unused set ID finds nothing and raises nothing; Insert(true), Insert(false), DeleteAll(true) and DeleteAll(false) of a row from AL code work. (3) Insert of a Tenant Media row from a Record statement stores the row as inserted (Company Name only when set, Mime Type empty), Insert(true) runs the OnInsert trigger that raises TestField on ID, Description, Height and Width in that order, Insert(false) accepts empty columns and a null ID, an existing ID returns false, Modify(true) raises NotSupported and Modify(false) changes the row, and a Media field that holds the new ID shows its content until the Tenant Media row is deleted.",
    tests: "Al-runner issue 10540: the reporter's own repro (three tests that pass on their Microsoft pipeline), except that its Tenant Media Insert(true) with only ID and Content raises the Description TestField error on real BC.",
    probe: "Corpus pull request 2085 (open), tests/al-language/recordref-fieldref/fieldref/FieldRefValueMediaZeroGuid.al and tests/al-language/streams/media/TenantMediaInsertAndSetReads.al, 39 tests, green on a local Business Central 27.5, 28.5 and 29.0.",
    awaiting: Awaiting {
        issues: &[10540],
        cases: &[r#"corpus-pr2085:"LT FieldRef Media Zero Guid""#, r#"corpus-pr2085:"LT Tenant Media Insert""#, r#"corpus-pr2085:"LT Tenant Media Set Reads""#],
        since: "2026-12-09",
    },
}
