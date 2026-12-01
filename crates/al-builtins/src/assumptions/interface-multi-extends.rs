InterfaceMultiExtends => {
    id: "interface-multi-extends",
    assumed: "An interface extends a list of interfaces, `interface \"IBoth\" extends \"IFirst\", \"ISecond\"`, and the runner serves it as alc 18 compiles it on the symbols of each supported BC major: a call of a procedure of any base through a variable of the interface or of a base, an assignment of a codeunit or enum that implements the interface to a variable of any base, of the interface to a base (also a base of a base), `is` and `as` against the interface and its bases, and a diamond (one base reached twice), run as for a single base (codeunits/TestInterfaceRuntimeContracts.al Interface_ExtendedInterface_IsAndAs pins one base). The compile errors alc 18 gives for the shapes of the probe are refused statically (al-sema `alcodes/interface_extends.rs`): AL0185, AL0301, AL0587, AL0852, AL0867 (also for one base), AL0868 and AL0582 (also for one interface), and an interface assigned to an interface that is not one of its bases (AL0122) or a member only a sibling base declares (AL0132) when a multi-base interface is involved. Not measured, so served as for one base: a base from another app, an enum that implements the interface assigned to a base, and a derived interface with a default body. A list on any other object kind stays a parse error.",
    tests: "No Microsoft test. The reporter's repro of al-runner issue 9865 (an interface that extends a list of interfaces) runs; the compile errors were measured with alc 18 against the symbols of each supported BC major (runtimes 16.1, 17.1, 18.0).",
    probe: "Corpus pull request PENDING (branch probe-interface-multi-extends-9865): tests/al-language/codeunits/interfaces/IxMultiExtends.al (`LT IX Multi Extends`) and the must-not-compile cases of the compile errors above.",
    awaiting: Awaiting {
        issues: &[9865],
        cases: &[r#"corpus-prPENDING:"LT IX Multi Extends""#],
        since: "2026-12-01",
    },
}
