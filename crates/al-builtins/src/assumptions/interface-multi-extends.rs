InterfaceMultiExtends => {
    id: "interface-multi-extends",
    assumed: "An interface that extends a list of two or more interfaces, one of which no app declares or is a codeunit (AL0185 `Interface 'X' is missing`), is a compile error on alc 18 (runtimes 16.1, 17.1, 18.0), measured by hand: the compiler reports it once or twice from run to run for the same file, so no must-not-compile case can hold it (header of IxMultiExtends.al). The runner refuses it statically (al-sema `alcodes/interface_extends.rs`, the `_rests_on` of the AL0185 gate). A compile refusal ends before any test runs, so it carries no flagged-pass mark. Every other shape of the list is pinned by corpus pull request 1786 (the 13 run-time cells of IxMultiExtends.al, IxMultiExtendsShapes.al, IxMultiExtendsOverloads.al, IxMultiExtendsDefaults.al and the cells of IxMultiExtendsCrossApp.al served by al-sema `lower/multi_extends.rs` `family_pinned`; the must-not-compile cases 3880 to 3925) and runs clean.",
    tests: "No Microsoft test. The compile error was measured with alc 18 against the symbols of each supported BC major (runtimes 16.1, 17.1, 18.0).",
    probe: "No probe holds it: the header of corpus IxMultiExtends.al says the compiler reports AL0185 with one bad base in a list once or twice from run to run, so a must-not-compile case cannot hold it.",
    awaiting: Awaiting {
        issues: &[9865],
        cases: &["no-open-probe:interface-list-one-bad-base"],
        since: "2026-12-01",
    },
}
