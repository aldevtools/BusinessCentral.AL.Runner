MissingObjectEmitVersionFromArtifact => {
    id: "missing-object-emit-version-from-artifact",
    assumed: "The number at the end of the missing-object error of an XmlPort or a query (\"... does not exist in the current application compiled with emit version N.\") is the one of a missing codeunit, table, page and report of the same build: the constant EmitVersion.CodeEmitVersion of Microsoft.Dynamics.Nav.CodeAnalysis.dll in the platform artifact (al-deps `emit_version`; al-vm missing_object.rs `missing_object_from`), for any call that raises the error and any caller. Pinned, not assumed: the number of a codeunit, table, page and report (corpus:\"LT P160 Emit Version\"/MissingCodeunit_InTestMethod, corpus:\"LT P160 Emit Version\"/MissingTablePageReport_SameNumber), and the rest of the text of an XmlPort and a query, where the corpus masks the number (corpus:\"MOC Missing Caller Tests\"/Nested_All).",
    tests: "No Microsoft test.",
    probe: "Corpus PR 99999 (aldevtools/BusinessCentral.AL.Language.Tests, open), corpus:\"LT P160 Emit Version\", MissingXmlPortQuery_SameNumber: the numbers of Xmlport.Run, Xmlport.Export, Xmlport.Import, Query.SaveAsXml and Query.SaveAsCsv of an unknown id equal the number of Codeunit.Run; MissingObject_InTryFunction_SameNumber: the same for Xmlport.Run and Query.SaveAsXml inside a try function. LOCAL",
    awaiting: Awaiting {
        issues: &[7617],
        cases: &[r#"corpus-pr99999:"LT P160 Emit Version"/MissingXmlPortQuery_SameNumber"#, r#"corpus-pr99999:"LT P160 Emit Version"/MissingObject_InTryFunction_SameNumber"#],
        since: "2026-12-26",
    },
}
