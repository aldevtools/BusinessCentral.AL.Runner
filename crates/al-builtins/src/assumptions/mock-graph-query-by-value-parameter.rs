MockGraphQueryByValueParameter => {
    id: "mock-graph-query-by-value-parameter",
    assumed: "A DotNet MockGraphQuery parameter written without var is the caller's variable, as a var parameter is. An assignment to it in the callee shows in the caller's variable when the variable already holds a mock, and when the parameter was bound by an event raise to a subscriber, by an interface call, or to an argument that is no plain variable (an array element), at any number of calls by name further down. A callee may pass it on to a var parameter. While the call runs, a MockGraphQuery parameter passed by reference, var or not, and a global of the caller's own codeunit instance are one variable: a read or a write of that global by its name and a read or an assignment of the parameter follow each other in every order. An assignment to a parameter written without var that is followed by an error of the call stays in the caller's variable. Refused: reaching the global by its name while a procedure of another instance holds it as a parameter; an assignment, other than of nothing to an empty parameter, to a MockGraphQuery parameter whose variable the call also handed to another parameter; while an event runs that was handed such a parameter, every assignment of a mock, or over a mock, to a DotNet parameter passed by reference. While the session has built no MockGraphQuery object, a global handed to such a parameter is read and written by its name as on main. The pinned part runs unmarked: a parameter bound to a variable by calls by name only, not the same variable as another parameter, given an object while it holds nothing (corpus:\"LT Y58 AAD Graph With Mock\"/AadGraph_Mock_SaaS_ReadsMock).",
    tests: "No Microsoft test beyond the pinned one. Measured on a local BC of each supported major (corpus PR 2449), 30 shapes each for System.Text.StringBuilder, List`1 and MockGraphQuery, the caller's variable empty and held: the caller sees the callee's new instance in every shape.",
    probe: "corpus PR 2449",
    awaiting: Awaiting {
        issues: &[11080],
        cases: &[r#"corpus-pr2449:"DN Ref Mock Test""#],
        since: "2026-12-22",
    },
}
