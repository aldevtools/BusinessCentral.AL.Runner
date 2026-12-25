UpperLimitTwoMemberEnum => {
    id: "upper-limit-two-member-enum",
    assumed: "field(upperlimit(F)) over an Enum FlowFilter whose Enum has two members only, with a filter that lists both in their order (First|Second): the upper limit is the last member, so CalcFields takes every row, as the pinned filter on the last two of three members does (corpus:\"FFM CountExist Tests\"/FlowFieldCount_WhereUpperLimit_UnsetAndSet ulenum.set). The reversed list keeps main's error (al-vm flowfield_readers.rs Session::last_two_members).",
    tests: "No Microsoft test. Measured on a local Business Central 28.5 OnPrem W1.",
    probe: "record/flowfields/UpperLimitTwoMemberEnum.al of corpus PR @@N@@ (open).",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr@@N@@:"REC UpperLimit Tests"/FlowFieldSum_UpperLimitOfTwoMemberEnum_EveryFilter"#],
        since: "2026-12-25",
    },
}
