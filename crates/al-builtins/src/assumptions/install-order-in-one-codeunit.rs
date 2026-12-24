InstallOrderInOneCodeunit => {
    id: "install-order-in-one-codeunit",
    assumed: "The install routines of one codeunit (its install trigger and its subscribers of codeunit Extension Triggers) run in the order of the UTF-16 character codes of their names, in each part (per company, per database): `B2` before `Z` before `_x` before lower case, `a b` before `a-b` before `a10` before `a9`, an umlaut after the ASCII letters. An install trigger spelled OnInstallAppPerCompany or OnInstallAppPerDatabase has the place of that name. Flagged: a test that touches a table of an app under test that shows the order of two such routines (ADR-046 amendment 1, A2 items a to c). Dependency apps run their install routines in the same name order, and their tables are not flagged. Not covered, refused: a trigger spelled otherwise. Two routines of the same name do not compile (AL0155; AL1073 for a trigger and a procedure), and the runner refuses them too.",
    tests: "No Microsoft test. The corpus install tests read the order.",
    probe: "Corpus PR 2614 (aldevtools/BusinessCentral.AL.Language.Tests, open): IsInstallOrderNames.al, one codeunit with eleven per-company subscribers whose names differ in case, digits, `_`, a space, `-` and an umlaut, and Y8XaInstallOrder.al, one install codeunit with its triggers among its subscribers in both parts.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[
            r#"corpus-pr2614:"LT ISC Install Clock Tests"/InstallOrder_OneCodeunit_SubscribersByCharacterCodesOfNames"#,
            r#"corpus-pr2614:"LT ISC Install Clock Tests"/InstallOrder_OneCodeunit_PerCompanyTriggerHasThePlaceOfItsName"#,
            r#"corpus-pr2614:"LT ISC Install Clock Tests"/InstallOrder_OneCodeunit_PerDatabaseTriggerHasThePlaceOfItsName"#,
        ],
        since: "2026-12-24",
    },
}
