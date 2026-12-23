InstallOrderInOneCodeunit => {
    id: "install-order-in-one-codeunit",
    assumed: "The install routines of one codeunit (its install trigger and its subscribers of codeunit Extension Triggers) run in the order of the character codes of their names, in each part (per company, per database): upper case before `_` before lower case, `a10` before `a9`, an umlaut after the letters. An install trigger has the place of its own name, OnInstallAppPerCompany or OnInstallAppPerDatabase. Flagged: a test that touches a table that shows the order of two such routines, and a read of SystemCreatedAt of a row one of them wrote. Not flagged, pinned: two subscribers whose names sort the same without case (corpus:\"LT SBI Subscriber By Id Tests\"/ById_ExtensionTriggers_OnInstallApp).",
    tests: "No Microsoft test: the install tests of the corpus read it.",
    probe: "Corpus PR 2614: one codeunit with eleven install subscribers whose names differ in case, digits, `_`, space, `-` and an umlaut, and one install codeunit with its trigger between the subscribers Aaron and Zebra, in both parts. Measured on a local BC of the 28 series, minor 5.",
}
