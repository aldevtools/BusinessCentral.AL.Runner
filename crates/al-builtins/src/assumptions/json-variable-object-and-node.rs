JsonVariableObjectAndNode => {
    id: "json-variable-object-and-node",
    assumed: "A Json variable (JsonObject, JsonArray, JsonValue, JsonToken) is a name that points at a variable object, and the object points at a node; a container holds the node, also the node of a JsonValue or JsonToken with a scalar that `Add`, `Insert`, `Set` or `Replace` puts in it: `Path` of the variable answers the place of the member, `JsonArray.IndexOf` of a JsonToken or JsonValue that is an element of the array answers its own place, for every scalar (text, whole and decimal number, Boolean, date, null, undefined, never used), also behind an equal value (a scalar that is no element refuses), and a node that is in a container already is copied (al-builtins `json/var.rs`, the owner). `ReadFrom` (Text, InStream, `ReadFromYaml`) and `SetValue`, `SetValueToNull`, `SetValueToUndefined` give the object a new node: every name of the object shows it (`:=`, a `var` or by-value parameter, a return value, a codeunit global, a Variant, a List, a Dictionary, an element of an array of Variant), and every other object on the old node and its container keep the old node. Other objects on a node are the results of `AsToken`, `AsObject`, `AsArray`, `AsValue`, `Get`, `SelectToken`, `foreach`, and the elements that `CopyArray` or an array of a Json type passed by value copies. The assumption is passed where a second holder makes that visible: a write into an object whose node, inside a container, has another name, also when the write is on a return value (`var::before_repoint`; a `var` parameter is the caller's variable and no other name, one variable passed to two `var` parameters of one call counts as a second name, a by-value parameter is one, and so is a value that a running statement took before the write); an `IndexOf` of a scalar element outside the two places the pinned corpus has (`json.rs` `pinned_token_place`); a read of a node that a write moved one object off while another object stayed on it, outside a container or on a scalar a variable added (marked by `var::repoint`, passed by `var::handle_of` and `var::node_handle`); a `ReadFrom` into one of two objects on a node without content (`var::before_read`); and a read of the place of a scalar a variable added (`var::place_read`). A `ReadFrom` whose text does not read leaves an object on a container member where it is. `Clear` of an element of an array of a Json type changes nothing. An array of two or more dimensions (measured with two) follows the same rules (a by-value copy, a var parameter, CopyArray, `Clear` of an element), and `Clear` of a whole JsonArray, JsonValue or JsonToken array of two or more dimensions changes nothing either (al-vm `json_vars.rs`, `json_clear_keeps`). `Clear` of a whole one-dimensional array of these three refuses (not measured).",
    tests: "No Microsoft test. Measured with standalone probe apps on a service tier of the 28 series, minor 5: 1,584 and 72 cells (12 ways to copy, 3 states, 11 operations, 4 types) 814 cells (steps, states, chains, two copies, list search, Format), 22 cells of a scalar added with `Add`, `Insert`, `Set` and `Replace` and 76 cells of its readers (`IndexOf`, `Format`), and 412 cells of `Format` of a null, `IndexOf` of an element and writes through a return value.",
    probe: "Corpus PR 2578 (draft), json/JsonArrayCopySharing{Object,Array,Value,Token,Writes}.al json/JsonVariableObjectAndNode.al and json/JsonNullFormatIndexOfAndReturns.al. Corpus PR 2672 (open), collections/array-result-element/ReturnedArraySourceJson.al (\"COL RAX T Json 1\").",
    awaiting: Awaiting {
        issues: &[11229, 11245, 11246],
        cases: &[
            r#"corpus-pr2578:"JQ JO Tests""#,
            r#"corpus-pr2672:"COL RAX T Json 1""#,
            r#"corpus-pr2578:"JQ JA Tests""#,
            r#"corpus-pr2578:"JQ JV Tests""#,
            r#"corpus-pr2578:"JQ JT Tests""#,
            r#"corpus-pr2578:"JQ JO Write Tests""#,
            r#"corpus-pr2578:"JQ JA Write Tests""#,
            r#"corpus-pr2578:"JQ JV Write Tests""#,
            r#"corpus-pr2578:"JQ JT Write Tests""#,
            r#"corpus-pr2578:"JQ Json Variable Tests""#,
            r#"corpus-pr2578:"JN Json Null IndexOf Tests""#,
        ],
        since: "2026-12-23",
    },
}
