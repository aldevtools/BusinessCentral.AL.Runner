UnassignedInterfaceRead => {
    id: "unassigned-interface-read",
    assumed: "A read of an interface variable that holds no implementation (never assigned, cleared, an element of an array never filled, a global of a SingleInstance codeunit, or the result of a procedure that assigns no return value) raises `Interface not initialized` (code InvalidOperation) and the target keeps its value, except a Variant variable, which is left empty: Format, StrSubstNo, Message, Error, into a Variant, a by-value argument (also to a subscriber that takes it by value from a publisher that takes it by value), `exit`, an assignment to a named return value, a Variant parameter of an event publisher (subscribed or not), List Add, Set, Insert and AddRange (which adds the elements before the unset one), Dictionary Add and Set, `in` as the left side or the first element, and CopyArray at the first unset element (the elements before it are copied, the rest stay as they were). List Contains, IndexOf, LastIndexOf and Remove of an unset interface, also in parentheses, raise `The function is not supported on lists of type 'Microsoft.Dynamics.Nav.Runtime.NavInterfaceHandle'.` (code NotSupportedOperation). Passing by `var`, `is`, an interface parameter of a publisher with no subscriber that takes it, a call that drops its result do not read. In the arguments of a TryFunction whose result is used, the error of such a read, of a search in a List of interfaces or of a call on an unset interface is trapped: the call gives false and the body does not run; a TryFunction call that is itself in the arguments of another one does not trap it, the error leaves both (no value on BC, which crashes the test there). A by-value interface parameter of a codeunit's procedure (a TryFunction or not, of the same or another codeunit, called from a codeunit) whose argument is a variable, an array element or a procedure result of the parameter's own interface reads it after the later arguments: they run first, the error of a later one wins, and a variable they set or clear counts. Measured on the 28 series, minor 5.",
    tests: "None: no Microsoft test run on BC for this path here.",
    probe: "Corpus PR 3163 (open), tests/al-language/language/interfaces/unassigned: each read above, per state of the variable.",
    awaiting: Awaiting {
        issues: &[12758, 11509, 11817, 12871],
        cases: &[
            r#"corpus-pr3163:"LT UNI Uses Tests""#,
            r#"corpus-pr3163:"LT UNI Return Tests""#,
            r#"corpus-pr3163:"LT UNI CopyArray Tests""#,
            r#"corpus-pr3163:"LT UNI Format Tests""#,
        ],
        since: "2026-12-31",
    },
}
