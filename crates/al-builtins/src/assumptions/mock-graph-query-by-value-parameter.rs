MockGraphQueryByValueParameter => {
    id: "mock-graph-query-by-value-parameter",
    assumed: "A DotNet MockGraphQuery parameter written without var is the caller's variable, as a var parameter is. An assignment to it in the callee shows in the caller's variable when the variable already holds a mock, and when the parameter was bound by an event raise to a subscriber, by an interface call, or to an argument that is no plain variable (an array element), at any number of calls by name further down. A callee may pass it on to a var parameter. The assignment reaches the variable; a global passed by value and read by its name while the call runs still shows the old value (al-runner issue 11080). A MockGraphQuery parameter passed by reference, var or not, goes back to the caller only when it holds another object than it was bound with, so a variable that the callee changed by name, or handed to two parameters, keeps the newer value. Two parameters of one variable do not follow each other while the call runs, and a parameter assigned the very object it was bound with, after the variable changed by another way, leaves the newer value. An error after an assignment leaves the caller with the assigned object. A call during which both the parameter and the variable it stands for were assigned, each with another object, is refused. The pinned part runs unmarked: a parameter bound to a variable by calls by name only, not the same variable as another parameter, given an object while it holds nothing (corpus:\"LT Y58 AAD Graph With Mock\"/AadGraph_Mock_SaaS_ReadsMock).",
    tests: "No Microsoft test beyond the pinned one. Measured on a local BC of each supported major (corpus PR 2449), 30 shapes each for System.Text.StringBuilder, List`1 and MockGraphQuery, the caller's variable empty and held: the caller sees the callee's new instance in every shape.",
    probe: "corpus PR 2449",
    awaiting: Awaiting {
        issues: &[11080],
        cases: &[r#"corpus-pr2449:"DN Ref Mock Test""#],
        since: "2026-12-22",
    },
}
