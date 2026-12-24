FormatJsonStandardFormats => {
    id: "format-json-standard-formats",
    assumed: "`Format(Value, 0, N)` of a JsonObject, a JsonArray or a JsonToken, typed or held in a Variant (al-builtins `format_json.rs`): with N = 1 or 2 it gives the text of N = 0, and with N = 9 it raises InvalidStandardFormat `Standard format number 9 does not exist for the type '<type>'.`, the type being the declared Json type, for: a JsonObject with members or empty (`{}`), a JsonArray with members or empty (`[]`), a JsonToken holding an object, an array or a whole number; and with N = 9 also for a JsonValue or a JsonToken never used, or one that only a read touched (`null` in every other format). Formats 3 to 8, a JsonToken holding any other value, and a JsonValue holding one keep main's answer (a JsonValue holding a value is pinned by corpus:\"LT Y44 Format JsonValue\").",
    tests: "No Microsoft test. The repro of al-runner issue 10051 (an outside reporter): `Format(V, 0, 9)` of a Variant holding a JsonObject raises `Standard format number 9 does not exist for the type 'JsonObject'.` Never used: standalone probe apps on a service tier of the 28 series, minor 5.",
    probe: "Corpus PR 1863 (merged, not yet pinned), tests/al-language/json/FormatVariantJson.al: Variant_JsonObject (:54), Variant_JsonArray (:88), Variant_JsonToken (:123), Variant_JsonValue (:173), Direct_JsonTypes (:221); equal on the local BC of each of the three tested majors. Never used: corpus PR 2578 (draft), json/JsonVariableObjectAndNode.al.",
    awaiting: Awaiting {
        issues: &[10051, 11229],
        cases: &[
            r#"corpus-pr1863:"SSX Format Variant Json""#,
            r#"corpus-pr2578:"JQ Json Variable Tests""#,
        ],
        since: "2026-12-02",
    },
}
