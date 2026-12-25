ClearAllUnsharedTempStore => {
    id: "clear-all-unshared-temp-store",
    assumed: "ClearAll() in a codeunit with a TableNo (not SingleInstance, no Subtype) resets in place a global codeunit instance that nothing else holds and whose temporary table holds rows, when that store is a plain codeunit with EventSubscriberInstance = Manual that implements no interface and whose globals are exactly a temporary record then a Text. Every other store is outside this entry (the Text first, no Manual, an interface, the temporary record alone): clear-all-keeps-temp-rows and its pins answer it. The instance stays in the variable, its temporary rows stay, and the record loses its filters, marks, current key, sort order and field values; the Text is empty. The ClearAll runs in OnRun of a Codeunit.Run (static or of a variable run twice), in a procedure called directly, or in a TryFunction. The instance may be bound by BindSubscription: it stays bound, and its subscriber runs on the reset instance. No routine of the store runs and no record outside shares its temporary table.",
    tests: "The clear_all tests of crates/al-vm/tests/language (clear_shared_codeunit*.rs, clear_all_temp_rows_why.rs). The probe's owner models Microsoft's \"Change Global Dimensions\" ResetState (al-runner issue 6924), but its store has one more global, a Text: Microsoft's \"Change Global Dim. Log Mgt.\" holds the temporary buffer alone, a store this entry does not cover.",
    probe: "Open corpus pull request 1800 (branch probe-clearall-temp-rows-6924, commit 8f724f0c4), tests/al-language/codeunits/clear-instance/ClearAllTempRowsRun.al: the owner with a TableNo, bound (RunBound_ClearAllInOnRun :335, Procedure_ResetState_Bound :416) and not (RunUnbound_ClearAllInOnRun :354, VarRunTwice_ClearAllInSecondOnRun :369, Procedure_ResetState_Unbound :389), marks, key and record buffer (TempMarksKeyAuto_ClearAll :438, TempAutoIncrement_ClearAll :466), TryFunction (:491, :506), the same on each BC major of the corpus CI. Not yet in the runner's corpus pin.",
    awaiting: Awaiting {
        issues: &[6924],
        cases: &[r#"corpus-pr1800:"CTR ClearAll Temp Tests""#],
        since: "2026-12-01",
    },
}
