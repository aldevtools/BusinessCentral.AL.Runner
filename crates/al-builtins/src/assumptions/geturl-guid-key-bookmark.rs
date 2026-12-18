GetUrlGuidKeyBookmark => {
    id: "geturl-guid-key-bookmark",
    assumed: "The bookmark= value of GetUrl(ClientType::Web, Default or Windows, Company, ObjectType::Page, Id, Record | RecordRef [, UseFilters [, Layout]]) of a record whose primary key is one Guid field, a Guid and then a Code[10] field, or a Code[10] and then a Guid field (the last two for Web and Default only): the table number (4 bytes), then for the Guid `00 91` and its 16 bytes in .NET order (the first three groups little endian), a Code as in the other keys (only the empty Code and `A1`; every other Code refuses, except on page 21, where `geturl-guid-code-key-values` serves the Code values it names). The layout name of a Web call changes nothing (corpus:\"LT P95 GetUrl Layout\"/GetUrl_Record_Layout), zero bytes at the end dropped; the size is 6, plus 18 for the Guid, plus 5 and 2 per character for the Code. Every value is identical on the three BC majors of the probe's CI run. Refused: other key shapes with a Guid, a Guid with a Code[10] for Windows (page 21 is served by `geturl-guid-code-key-values`), ClientType::Current, Phone, Tablet and Desktop with a Guid key, the Guid forms of Format(RecordId).",
    tests: "A partner suite sends the link of a Job Queue Entry with GetUrl(ClientType::Web, CompanyName(), ObjectType::Page, Page::\"Job Queue Entry Card\", JobQueueEntry), key ID, a Guid (al-runner issue 6924). 1 test of that suite uses it; no Microsoft test run on BC for this shape here.",
    probe: "Corpus PR 2098, tests/al-language/metadata/platform-tables/GetUrlGuidKeyBookmark.al: GuidOnly (Web, Default, Windows; Record and RecordRef; 5 arguments, UseFilters false and true), GuidValues (ten Guid values, the null Guid and all bits set; Web and Default), GuidKey_InsertedRow_SameAsNotInserted, GuidAndCode (both orders, Code A1 and blank, RecordRef; Web and Default), JobQueueEntryForms (page 673; Web, Default, Windows), JobQueueEntry_GeneratedId_Shape.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr2098:"GUG GetUrl Guid Key""#],
        since: "2026-12-10",
    },
}
