GetUrlGuidCodeKeyValues => {
    id: "geturl-guid-code-key-values",
    assumed: "The bookmark= value of GetUrl(ClientType::Web, Default or Windows, Company, ObjectType::Page, 21, Record | RecordRef [, UseFilters]) of a record whose primary key is a Guid and a Code field of the length 10, 20, 50 or 250, in either order, for the Windows client type too: the Code is written as in other keys (a marker, its characters as two bytes each, two zero bytes) after the Guid bytes (Guid first) or before them (Code first), in upper case and without leading and trailing spaces. Measured Code values: the empty Code, A, A1, a1, A-1, A 1, a leading or trailing space, A&B, A=B, A+B, A/B, A%B, A;B, a value with the umlaut Ä and a value of the full length of the field, with the Guid {01020304-0506-0708-090A-0B0C0D0E0F10} and the null Guid. Every value is identical on the three BC majors of the probe's CI run. Served for exactly these values (after upper case and trimming) and a Code of the letter Z repeated; every other Code (another umlaut, a symbol at the end, repeated or next to another symbol, two spaces inside, a digit first, any other character) keeps main's refusal. Other pages than 21, a key with a third field, and the Phone, Tablet and Desktop client types keep main's answer.",
    tests: "A partner suite sends the link of a record with a Guid and a Code key (al-runner issue 6924); no Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2365, tests/al-language/metadata/platform-tables/GetUrlGuidCodeValues.al: Guid first and Code first, Code[10], Code[20], Code[50] and Code[250], the 16 Code values above, the Web, Windows and Default client types, 5 arguments, UseFilters false and true, RecordRef and a typed Record.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2365:"GUV GetUrl Guid Code""#],
        since: "2026-12-17",
    },
}
