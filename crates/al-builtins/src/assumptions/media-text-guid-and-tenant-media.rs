MediaTextGuidAndTenantMedia => {
    id: "media-text-guid-and-tenant-media",
    assumed: "On Business Central 27, 28 and 29: (1) A Text or Code that spells a GUID as Evaluate reads one (with hyphens, with or without braces, with blanks around, in parentheses without braces, in lower case, or as 32 digits), assigned through FieldRef.Value, FieldRef.Value() or FieldRef.Validate to a Media or MediaSet field, is that GUID: the null GUID clears the field and the ID of a media (a set) the session holds is kept, as the Guid of that value is. An empty Text, blanks only, a Text that is no GUID, one brace, parentheses inside braces and 32 digits in braces raise InvalidGuidFormat. Any other GUID refuses. (2) A read of Tenant Media Set (FindSet, FindFirst, FindLast, Find, IsEmpty, Count, Next) filtered on exactly the ID of a set no MediaSet of the session holds finds no row and raises nothing; every other read of the table and every write refuses.",
    tests: "Al-runner issue 10540: the reporter's own repro (the zero GUID as Text assigned to a Media field through FieldRef.Value; FindSet on Tenant Media Set filtered on a new ID). Its Tenant Media Insert(true) with only ID and Content raises the Description TestField error on real BC, so that shape is not served.",
    probe: "Corpus pull request 2085 (open): tests/al-language/recordref-fieldref/fieldref/FieldRefValueMediaReadBack.al (Forms, Media_Forms_* and MediaSet_Forms_*), FieldRefValueMediaZeroGuid.al (ZeroKinds, OwnKinds) and tests/al-language/streams/media/TenantMediaInsertAndSetReads.al:740 (TMS_UnusedId_Reads), green on a local Business Central of majors 27, 28 and 29.",
    awaiting: Awaiting {
        issues: &[10540],
        cases: &[r#"corpus-pr2085:"LT Tenant Media Set Reads"/TMS_UnusedId_Reads"#],
        since: "2026-12-17",
    },
}
