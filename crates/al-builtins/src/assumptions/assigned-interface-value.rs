AssignedInterfaceValue => {
    id: "assigned-interface-value",
    assumed: "An interface that holds a codeunit, a codeunit variable and a Variant holding either format as the codeunit id in Format with no format number or format 0, 1, 2 or 9, in StrSubstNo (measured for a codeunit variable and a Variant holding an interface) and in the other texts made with format 0;a length of 0 or more pads with spaces and cuts. A format string that is one `<Standard Format,N>` code (N = 0, 1, 2 or 9) does the same, measured at lengths 0, 8 and 2 (2 with N = 0 and 9). At length 0, text around that code, or two such codes, gives the text with the id, and a string without codes (`abc`, the empty string) gives its own text without the id. In a length, the empty string and `x<Standard Format,0>y` were measured at 8, both padded on the right; other strings in a length are refused here, and so is a negative length. `<Standard Format,3>`, `<Text>` and `<Integer>` raise in BC and are refused here, as are other codes. `I in [J, ...]` of assigned interfaces raises `Unable to compare operands of type Codeunit<id> with Codeunit<id>.` (code InvalidComparison) for `I` and the first element, whatever follows it (later elements measured as variables); where the first element is of an interface that extends that of `I`, directly or not, also one with two bases, the second name is `NavInterfaceHandle` (first element a variable, an array element, a List.Get or a function result). The same interface written in another case, with or without its namespace, is the same interface. A first element of any other interface does not compile in BC (AL0122). List Remove and LastIndexOf on a List of interfaces, as a statement or with the result used, raise `The function is not supported on lists of type 'Microsoft.Dynamics.Nav.Runtime.NavInterfaceHandle'.` (code NotSupportedOperation). Measured on the 28 series, minor 5.",
    tests: "None: no Microsoft test run on BC for this path here.",
    probe: "Corpus PR 3163 (open), tests/al-language/language/interfaces/unassigned; corpus PR 3159 (open) measures the format of a codeunit too.",
    awaiting: Awaiting {
        issues: &[12758],
        cases: &[
            r#"corpus-pr3163:"LT UNI Uses Tests""#,
            r#"corpus-pr3163:"LT UNI Format Tests""#,
            r#"corpus-pr3163:"LT UNI In Spelling Tests""#,
        ],
        since: "2026-12-31",
    },
}
