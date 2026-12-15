GetResourceAsJsonBlanksAndComments => {
    id: "get-resource-as-json-blanks-and-comments",
    assumed: "NavApp.GetResourceAsJson(Name) and GetResourceAsJson(Name, TextEncoding::UTF8) of a resource of the running app whose text is a whole JSON array or number, or a byte order mark before a whole JSON object, with a blank (space, tab, line feed, carriage return) before or after the value or a `/* */` comment before, inside or after it, raise the same error as the bare value: `The data does not represent a valid JSON token.` with code InvalidJsonData (al-builtins `moduleinfo.rs` `get_resource_as_json`, `json/parse.rs` `read_resource_object`). The call marks this entry only when the text holds such a blank or comment. Text after the value, a `//` comment, another text encoding and any other shape keep their refusal.",
    tests: "No Microsoft test. Corpus PR 2271 (aldevtools/BusinessCentral.AL.Language.Tests, open), session-system/NavAppResourceRules.al, codeunit 79189 \"PB Resource Rule Tests\": Json1 to Json3 over the resources session/res/j/j01.json to j17.json. al-runner PR 10804, review round 5 (HIGH 3).",
    probe: "Corpus PR 2271 (measured on a local BC on the three supported majors with the corpus app, 2026-12-15: the same readings on all three): resources `42`, `42<LF>`, `  42`, `42 /* c */`, `/* c */42`, `[1,/* c */2]`, `[1,2] /* c */`, `[1,2]<LF>`, a byte order mark before `{\"x\":1}` with a line feed, two blanks, a comment after it or a comment inside, and a byte order mark before a comment and an object each raise InvalidJsonData with the text above, for both calls; `{\"x\":1} /* c */` reads as an object.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2271:"PB Resource Rule Tests""#],
        since: "2026-12-15",
    },
}
