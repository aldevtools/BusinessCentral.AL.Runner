JsonVariableObjectAndNode => {
    id: "json-variable-object-and-node",
    assumed: "A Json variable (JsonObject, JsonArray, JsonValue, JsonToken) is a name that points at a variable object, and the object points at a node; a container holds the node, also the node of a JsonValue or JsonToken with a scalar that `Add`, `Insert`, `Set` or `Replace` puts in it: `Path` of the variable answers the place of the member, `JsonArray.IndexOf` answers it where the scalar is the first element, or is a text behind numbers only (every other array refuses), and a node that is in a container already is copied (al-builtins `json/var.rs`, the owner). `ReadFrom` (Text, InStream, `ReadFromYaml`) and `SetValue`, `SetValueToNull`, `SetValueToUndefined` give the object a new node: every name of the object shows it (`:=`, a `var` or by-value parameter, a return value, a codeunit global, a Variant, a List, a Dictionary, an element of an array of Variant), and every other object on the old node and its container keep the old node. Other objects on a node are the results of `AsToken`, `AsObject`, `AsArray`, `AsValue`, `Get`, `SelectToken`, `foreach`, and the elements that `CopyArray` or an array of a Json type passed by value copies. The assumption is passed where a second holder makes that visible: a write into an object whose node, inside a container, has another name (`var::before_repoint`); a read of a node that a write moved one object off while another object stayed on it, outside a container or on a scalar a variable added (marked by `var::repoint`, passed by `var::handle_of` and `var::node_handle`); a `ReadFrom` into one of two objects on a node without content (`var::before_read`); and a read of the place of a scalar a variable added (`var::place_read`). A `ReadFrom` whose text does not read leaves an object on a container member where it is. `Clear` of an element of an array of a Json type changes nothing.",
    tests: "No Microsoft test. Measured with standalone probe apps on a service tier of the 28 series, minor 5: 1,584 and 72 cells (12 ways to copy, 3 states, 11 operations, 4 types) 814 cells (steps, states, chains, two copies, list search, Format), 22 cells of a scalar added with `Add`, `Insert`, `Set` and `Replace` and 76 cells of its readers (`IndexOf`, `Format`).",
    probe: "Corpus PR 2578 (draft), json/JsonArrayCopySharing{Object,Array,Value,Token,Writes}.al and json/JsonVariableObjectAndNode.al.",
    awaiting: Awaiting {
        issues: &[11229, 11245, 11246],
        cases: &[
            r#"corpus-pr2578:"JQ JO Tests""#,
            r#"corpus-pr2578:"JQ JA Tests""#,
            r#"corpus-pr2578:"JQ JV Tests""#,
            r#"corpus-pr2578:"JQ JT Tests""#,
            r#"corpus-pr2578:"JQ JO Write Tests""#,
            r#"corpus-pr2578:"JQ JA Write Tests""#,
            r#"corpus-pr2578:"JQ JV Write Tests""#,
            r#"corpus-pr2578:"JQ JT Write Tests""#,
            r#"corpus-pr2578:"JQ Json Variable Tests""#,
        ],
        since: "2026-12-23",
    },
}
