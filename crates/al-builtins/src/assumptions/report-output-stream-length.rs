ReportOutputStreamLength => {
    id: "report-output-stream-length",
    assumed: "InStream.Length of a stream that reads the bytes of a placeholder report output (report-pdf-placeholder and the Word, Excel and Html ones) is, like Blob.Length of them, a size known only to be greater than 0: it answers a comparison with 0 and every other use refuses (a number, Format, arithmetic, a comparison with another number or with Blob.Length). It changes a clause of ADR-040 (amendment 2026-12-23, Proposed), which listed InStream.Length among the refused reads. Served because the length is that of the content the stream reads and that content is not empty: the measured streams on a Temp Blob, on a temporary and a stored record's Blob, before and after ReadText, handed to another codeunit and before Media.ImportStream; and, by the same argument and measured by no cell, a stream on a CopyStream copy that took bytes, on a File, on a Blob a new OutStream wrote over, and on a file an earlier session wrote. Refused: a stream that reads no bytes (a record read without CalcFields, a copy made from a stream already drained), and a stream on a record's Blob field that holds another buffer by now or whose record is gone (an assignment, a Get, a Clear). Clear of a Temp Blob answers for the empty content the stream reads then (instream-live-view). Every read of the content stays refused.",
    tests: "No Microsoft test is cited. Base Application table Document Attachment, ImportFromStream, raises when the stream's Length is 0 and else imports the stream into its Media field.",
    probe: "corpus PR 2600, tests/al-language/datatypes/report/saveas/RPTStreamLength.Codeunit.al, codeunit \"REP StreamLen Tests\": RdlcPdf :129, Word-layout Pdf :137, Word :144, Excel :151, Html :158, after ReadText :166 and :174, temporary record :181, database record :206, another codeunit :230, then Media.ImportStream :252.",
    awaiting: Awaiting {
        issues: &[],
        cases: &[r#"corpus-pr2600:"REP StreamLen Tests""#],
        since: "2026-12-23",
    },
}
