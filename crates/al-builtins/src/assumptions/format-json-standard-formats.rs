FormatJsonStandardFormats => {
    id: "format-json-standard-formats",
    assumed: "`Format(Value, 0, N)` of a JsonObject, a JsonArray or a JsonToken, typed or held in a Variant (al-builtins `format_json.rs`): with N = 1 or 2 it gives the text of N = 0, and with N = 9 it raises InvalidStandardFormat `Standard format number 9 does not exist for the type '<type>'.`, the type being the declared Json type, for: a JsonObject with members or empty (`{}`), a JsonArray with members or empty (`[]`), a JsonToken holding an object, an array or a whole number; and with N = 9 also for a JsonValue never used and for a JsonToken never used or holding a null, however the null came: only read, `ReadFrom` of `null` as first use or after another text, `ReadFrom` of a text that does not read, `SetValueToNull`, a member got by `Get`, `SelectToken`, `foreach` or `JsonArray.Get`, parsed from a text, `Clone`, `AsToken`, `:=` (`null` in every other format). An undefined value keeps main's answer. Formats 3 to 8, a JsonToken holding any other value, and a JsonValue holding one keep main's answer (a JsonValue holding a value is pinned by corpus:\"LT Y44 Format JsonValue\").",
    tests: "No Microsoft test. The repro of al-runner issue 10051 (an outside reporter): `Format(V, 0, 9)` of a Variant holding a JsonObject raises `Standard format number 9 does not exist for the type 'JsonObject'.` Never used and null: standalone probe apps on a service tier of the 28 series, minor 5.",
    probe: "Corpus PR 1863 (merged, not yet pinned), tests/al-language/json/FormatVariantJson.al: Variant_JsonObject (:54), Variant_JsonArray (:88), Variant_JsonToken (:123), Variant_JsonValue (:173), Direct_JsonTypes (:221); equal on the local BC of each of the three tested majors. Never used and null: corpus PR 2578 (draft), json/JsonVariableObjectAndNode.al and json/JsonNullFormatIndexOfAndReturns.al.",
    awaiting: Awaiting {
        issues: &[10051, 11229],
        cases: &[
            r#"corpus-pr1863:"SSX Format Variant Json""#,
            r#"corpus-pr2578:"JQ Json Variable Tests""#,
            r#"corpus-pr2578:"JN Json Null IndexOf Tests""#,
        ],
        since: "2026-12-02",
    },
}
