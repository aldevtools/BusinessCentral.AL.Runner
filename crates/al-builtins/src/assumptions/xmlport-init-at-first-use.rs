XmlportInitAtFirstUse => {
    id: "xmlport-init-at-first-use",
    assumed: "OnInitXmlPort runs once per instance at the first use of an xmlport variable, before the arguments of that call are evaluated (al-vm `xmlports/init_trigger.rs`). (1) A first use is a call of a procedure of the port, any builtin on the variable (SetSource, SetDestination, SetTableView, Export, Import, Run, and the get or set of a property), the variable as the right side of an assignment, after which both variables are one instance, or the variable as the value of `exit`. Passing it by value or by var is none. Each array element has its own instance; Clear makes a new one. (2) Skip, Break and BreakUnbound end the trigger only. Quit too, but every later Export and Import of the instance does nothing and succeeds; Run still opens the request page, and after a Quit no Export or Import raises the error of a port that allows only the other direction. (3) An error is raised at the first use, the called procedure does not run, and the next use makes the globals again and runs the trigger again; a TryFunction of the port whose result is used gives false and does not evaluate its arguments. (4) A static Export or Import runs it first; with the result used, an error in it gives false and a Quit true, and a static Import into an Xml port after an uncommitted write runs it before it gives false. A VariableText import into a port that declares WINDOWS whose OnInitXmlPort sets TextEncoding is refused. A pass carries no id where the first use is SetDestination or SetSource and the trigger ends as pinned, or is a set of TextEncoding, SetTableView, a static call or a procedure that only stores its parameter and the trigger runs to its end, although the pins do not read what happened between that call and the Export or Import.",
    tests: "No Microsoft test.",
    probe: "Corpus PR 2719 (codeunit 71839 \"LT P112 Xml Tests\") and corpus PR 2725 (tests/al-language/xmlports/init-trigger/, codeunit 60284).",
    awaiting: Awaiting {
        issues: &[11596],
        cases: &[
            r#"corpus-pr2719:"LT P112 Xml Tests"/P112_Export_GlobalSetByProcedureBeforeIt_IsKept"#,
            r#"corpus-pr2719:"LT P112 Xml Tests"/P112_Import_GlobalSetByProcedureBeforeIt_IsKept"#,
            r#"corpus-pr2719:"LT P112 Xml Tests"/P112_SetDestination_FirstUseOfVariable_RunsOnInitXmlPort"#,
            r#"corpus-pr2719:"LT P112 Xml Tests"/P112_SetSource_FirstUseOfVariable_RunsOnInitXmlPort"#,
            r#"corpus-pr2719:"LT P112 Xml Tests"/P112_SetTableView_FirstUseOfVariable_RunsOnInitXmlPort"#,
            r#"corpus-pr2719:"LT P112 Xml Tests"/P112_Clear_Variable_NextProcedureCallRunsOnInitXmlPortAgain"#,
        ],
        since: "2026-12-24",
    },
}
