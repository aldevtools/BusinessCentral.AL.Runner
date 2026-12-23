LoadFieldsWritten => {
    id: "load-fields-written",
    assumed: "A record holds a write mark from the moment AL code puts a value into a field of it, the same value or not, and AreFieldsLoaded of a stored field, system fields included, then answers true. It marks: an assignment, Clear of a field, Evaluate that succeeds, FieldRef.Value, Validate and FieldRef.Validate once the value converted (also when OnValidate then fails), CalcFields, FieldRef.CalcField, CalcSums, FieldRef.CalcSum, CreateOutStream on a Blob, TransferFields (a failing one once a field before the failing one was copied), SetPosition and Rename that succeed, an Insert of a database record (also a failed one, from OnBeforeInsertEvent on), an Insert of a temporary record that added the row, and a Modify that reaches the row write. A var parameter that got a record field marks the record when the callee writes the parameter (also the default value, a for loop with no iteration, a List.Get or Dictionary.Get that answers true, InStream.ReadText at the end of the stream). No mark: a var parameter the callee does not write, a write that fails, a failed Evaluate, a foreach over an empty list, List.Get and Dictionary.Get that answer false, a failed conversion, a failed SetPosition, a failed CalcSum, TransferFields that fails on the first field, a Modify stopped by OnModify, Delete, ModifyAll, DeleteAll, and Rename of a missing row or to an existing key. The xRec of a statement does not carry the mark of that statement. Clear takes the mark off. A copy by := or RecordRef.GetTable carries it. A record without the mark whose fields are those of a fresh record reads as not loaded, also when the runner tracks a Blob of it as read or saved since (the xRec of a temporary Modify; both sides of a := from a record that was never fetched). The pinned cases of a never fetched record carry no mark. Applied without a case of their own: a var parameter of type BigInteger, Time, DateTime, Duration, DateFormula, Enum or RecordId, an element write V[1] := 'x' on a var Text parameter, and a builtin other than Evaluate, List.Get and Dictionary.Get that answers false (it marks).",
    tests: "No Microsoft test. al-runner issue 10002 (reporter's repro on BC). Corpus PR 2606 (open): tests/al-language/record/load-fields/AreFieldsLoadedClearWrite.al, AreFieldsLoadedVarArgXRec.al and AreFieldsLoadedFailedWrite.al.",
    probe: "Corpus PR 2606.",
    awaiting: Awaiting {
        issues: &[10002],
        cases: &[
            r#"corpus-pr2606:"AFC Loaded Clear Tests""#,
            r#"corpus-pr2606:"AFA Loaded VarArg Tests""#,
            r#"corpus-pr2606:"AFF Loaded Failed Write Tests""#,
        ],
        since: "2026-12-23",
    },
}
