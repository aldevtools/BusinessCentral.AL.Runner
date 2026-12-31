AssignedInterfaceValue => {
    id: "assigned-interface-value",
    assumed: "An interface that holds a codeunit, a codeunit variable and a Variant holding either format as the codeunit id in Format with no format number or format 0, 1, 2 or 9, in StrSubstNo (measured for a codeunit variable and a Variant holding an interface) and in the other texts made with format 0;a length of 0 or more pads with spaces and cuts. `I in [J]` of two assigned interfaces, a set of one element, raises `Unable to compare operands of type Codeunit<id> with Codeunit<id>.` (code InvalidComparison). List Remove on a List of interfaces, with its result used, raises `The function is not supported on lists of type 'Microsoft.Dynamics.Nav.Runtime.NavInterfaceHandle'.` (code NotSupportedOperation). Measured on the 28 series, minor 5.",
    tests: "None: no Microsoft test run on BC for this path here.",
    probe: "Corpus PR 3163 (open), tests/al-language/language/interfaces/unassigned; corpus PR 3159 (open) measures the format of a codeunit too.",
    awaiting: Awaiting {
        issues: &[12758],
        cases: &[
            r#"corpus-pr3163:"LT UNI Uses Tests""#,
            r#"corpus-pr3163:"LT UNI Format Tests""#,
        ],
        since: "2026-12-31",
    },
}
