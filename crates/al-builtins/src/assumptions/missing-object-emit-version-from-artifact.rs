MissingObjectEmitVersionFromArtifact => {
    id: "missing-object-emit-version-from-artifact",
    assumed: "The number at the end of the missing-object error (\"... does not exist in the current application compiled with emit version N.\", errors/error-texts/AzErrorTexts.al:125, where the corpus masks N) for a missing xmlport or query is the same constant EmitVersion.CodeEmitVersion of Microsoft.Dynamics.Nav.CodeAnalysis.dll in the platform artifact of the run's BC build that the text of a missing codeunit, table, page and report carries (pinned: errors/last-error/EmitVersion.al:93-123; al-deps `emit_version`, al-vm missing_object.rs `missing_object_from`). Every other kind of object passes through this entry too. When the run has no build to read it from, or the artifact gives no number, the text is not known: a reader of the text refuses and GetLastErrorCode still answers AL:MetadataNotFound.",
    tests: "No Microsoft test. On BC, NavEnvironment.EmitVersion formats the error for every object kind and defaults to that constant (EmitVersionOverride -1).",
    probe: "Corpus PR 1716 (aldevtools/BusinessCentral.AL.Language.Tests, open), tests/al-language/errors/MissingObjectCaller.al: Nested_All and Direct_Query raise the missing xmlport and query texts on local Business Central of the majors 27, 28 and 29; the Probe Observer masks the number there. Still to measure: the number of the xmlport and query texts against the codeunit's (errors/last-error/EmitVersion.al:93-123 measures the four other kinds).",
    awaiting: Awaiting {
        issues: &[9715],
        files: &["tests/al-language/errors/MissingObjectCaller.al::Nested_All"],
        since: "2026-11-30",
    },
}
