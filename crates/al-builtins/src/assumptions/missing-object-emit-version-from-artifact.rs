MissingObjectEmitVersionFromArtifact => {
    id: "missing-object-emit-version-from-artifact",
    assumed: "The number at the end of the missing-object error of an XmlPort or a query (\"... does not exist in the current application compiled with emit version N.\") is the one of a missing codeunit, table, page and report of the same build: the constant EmitVersion.CodeEmitVersion of Microsoft.Dynamics.Nav.CodeAnalysis.dll in the platform artifact (al-deps `emit_version`; al-vm missing_object.rs `missing_object_from`), for any call that raises the error and any caller. The same holds for the exact number of a codeunit, table, page and report on the majors 27 and 28, where the pinned tests compare only its major and that the kinds agree. Pinned, not assumed: the exact number of these four kinds on the major 29 (corpus:\"LT P160 Emit Version\"/MissingCodeunit_InTestMethod, corpus:\"LT P160 Emit Version\"/MissingTablePageReport_SameNumber), and the rest of the text of an XmlPort and a query, where the corpus masks the number (corpus:\"MOC Missing Caller Tests\"/Nested_All).",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2875 (aldevtools/BusinessCentral.AL.Language.Tests, merged, not pinned yet), corpus:\"LT P160 Emit Version\": MissingXmlPortQuery_SameNumber (the numbers of Xmlport.Run, Xmlport.Export, Xmlport.Import and Query.SaveAsXml of an unknown id equal the number of Codeunit.Run) and MissingObject_InTryFunction_SameNumber (the same inside a try function, Xmlport.Run among them). Both pass on a local Business Central of the major 28 (build 54976.60507 of minor 5), where an XmlPort's error ends in 28015, the constant of that build.",
    awaiting: Awaiting {
        issues: &[7617],
        cases: &[r#"corpus-pr2875:"LT P160 Emit Version"/MissingXmlPortQuery_SameNumber"#, r#"corpus-pr2875:"LT P160 Emit Version"/MissingObject_InTryFunction_SameNumber"#],
        since: "2026-12-26",
    },
}
