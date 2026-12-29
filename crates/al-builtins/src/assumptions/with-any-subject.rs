WithAnySubject => {
    id: "with-any-subject",
    assumed: "A with statement whose subject is a codeunit, report, page, XmlPort, query, interface, test page, List, Dictionary, RecordRef, JsonObject, TextBuilder or XmlElement, or a record that is no plain variable: each bare name of the body that is a member of the subject means Subject.Name, before every local, global and procedure of the code around it; the innermost statement that has the name wins. The subject is evaluated again at each such name, and not at all when the body uses none. A data item, element or control of the object is no such name; a query column is. A subject that is no variable (a function result, an array element) runs for a codeunit, a record and an interface only. Every other subject refuses (al-sema check/with_region.rs, lower/with_region.rs).",
    tests: "None.",
    probe: "Corpus PR 3073 (open), tests/al-language/language/statements/control-statements/WithOnObjectsMemberNames.al (which name a subject supplies, nesting) and WithOnObjectsEvaluation.al (every subject type, when and how often the subject is evaluated, exit, break, Error).",
    awaiting: Awaiting {
        issues: &[12504],
        cases: &[r#"corpus-pr3073:"WOBNames""#, r#"corpus-pr3073:"WOBFlow""#],
        since: "2026-12-29",
    },
}
