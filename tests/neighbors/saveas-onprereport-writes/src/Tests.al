// Each test expects what the rule of the cells of corpus pull request 2083 gives for its shape: the Boolean form and a
// TryFunction keep the caller's row and the trigger's row, asserterror rolls both back, Codeunit.Run after a Commit keeps the
// committed caller row and rolls the trigger's row back. A test of a shape the entry does not name is not run on either binary
// (it is refused), and then its name says what is not served.
codeunit 97520 "NW Tests"
{
    Subtype = Test;

    // ---- served by the entry (corpus PR 2083) ----

    [Test]
    procedure Multi_S1_Bool_Pdf()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 101, ReportFormat::Pdf, 1), 'false Dialog/E1 caller=Yes report=No');
    end;

    [Test]
    procedure Multi_S6_Bool_Word()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 106, ReportFormat::Word, 1), 'false Dialog/E6 caller=Yes report=Yes');
    end;

    [Test]
    procedure Multi_S6_Try_Xml()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 106, ReportFormat::Xml, 3), 'No Dialog/E6 caller=Yes report=Yes');
    end;

    [Test]
    procedure Multi_S6_Assert_Pdf()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 106, ReportFormat::Pdf, 4), 'raised Dialog/E6 caller=No report=No');
    end;

    [Test]
    procedure Multi_S6_RunAfterCommit_Pdf()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 106, ReportFormat::Pdf, 5), 'raised Dialog/E6 caller=Yes report=No');
    end;

    [Test]
    procedure Ext_S6_Bool_Pdf()
    begin
        Expect(Cells.Cell(Report::"NW Ext Rpt", 106, ReportFormat::Pdf, 1), 'false Dialog/E6 caller=Yes report=Yes');
    end;

    [Test]
    procedure Word_S6_Bool_Pdf()
    begin
        Expect(Cells.Cell(Report::"NW Word Rpt", 106, ReportFormat::Pdf, 1), 'false Dialog/E6 caller=Yes report=Yes');
    end;

    // ---- served by the entry: the caller's state at the call and a Commit in the run (corpus PR 2083, "SOW Caller Cells") ----

    [Test]
    procedure Multi_S6_Bool_NoWrite()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 106, ReportFormat::Pdf, 1, 1), 'false Dialog/E6 caller=No report=Yes later caller=No report=No');
    end;

    [Test]
    procedure Multi_S6_Try_NoWrite()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 106, ReportFormat::Pdf, 3, 1), 'No Dialog/E6 caller=No report=Yes later caller=No report=No');
    end;

    [Test]
    procedure Multi_S6_Assert_NoWrite()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 106, ReportFormat::Pdf, 4, 1), 'raised Dialog/E6 caller=No report=No later caller=No report=No');
    end;

    [Test]
    procedure Multi_S6_Bool_Committed()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 106, ReportFormat::Pdf, 1, 2), 'false Dialog/E6 caller=Yes report=Yes later caller=Yes report=No');
    end;

    [Test]
    procedure Multi_S6_Assert_Committed()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 106, ReportFormat::Pdf, 4, 2), 'raised Dialog/E6 caller=Yes report=No later caller=Yes report=No');
    end;

    [Test]
    procedure Word_S6_Bool_NoWrite()
    begin
        Expect(Cells.StateCell(Report::"NW Word Rpt", 106, ReportFormat::Pdf, 1, 1), 'false Dialog/E6 caller=No report=Yes later caller=No report=No');
    end;

    [Test]
    procedure Multi_S1_Bool_NoWrite()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 101, ReportFormat::Pdf, 1, 1), 'false Dialog/E1 caller=No report=No later caller=No report=No');
    end;

    [Test]
    procedure Multi_S1_Try_Committed()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 101, ReportFormat::Pdf, 3, 2), 'No Dialog/E1 caller=Yes report=No later caller=Yes report=No');
    end;

    [Test]
    procedure Multi_S7_Bool_Pending()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 114, ReportFormat::Pdf, 1, 3), 'false Dialog/E14 caller=Yes report=No later caller=Yes report=No');
    end;

    [Test]
    procedure Multi_S7_Assert_Pending()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 114, ReportFormat::Pdf, 4, 3), 'raised Dialog/E14 caller=Yes report=No later caller=Yes report=No');
    end;

    [Test]
    procedure Multi_S8_Bool_Pending()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 117, ReportFormat::Pdf, 1, 3), 'false Dialog/E17 caller=Yes report=Yes later caller=Yes report=Yes');
    end;

    [Test]
    procedure Multi_S8_Assert_Pending()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 117, ReportFormat::Pdf, 4, 3), 'raised Dialog/E17 caller=Yes report=Yes later caller=Yes report=Yes');
    end;

    // The caller's row is in another table than the trigger's: not a state of the cells (their one table), and the rule does not
    // depend on the caller's state. Served by the same entry.
    [Test]
    procedure Multi_S1_Bool_CallerRowOfOtherTable()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 101, ReportFormat::Pdf, 1, 5), 'false Dialog/E1 caller=No report=No later caller=No report=No');
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('expected [%1] but was [%2]', Want, Got);
    end;

    var
        Cells: Codeunit "NW Cells";
}

// The shapes the entry does not name: not run on either binary, so their order and notes are the same on both.
codeunit 97521 "NW Refused Tests"
{
    Subtype = Test;

    // ---- not served: the facts of the trigger's write ----

    [Test]
    procedure Multi_Modify_Bool_Refused()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 107, ReportFormat::Pdf, 1), 'false Dialog/E7 caller=Yes report=No');
    end;

    [Test]
    procedure Multi_Delete_Bool_Refused()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 108, ReportFormat::Pdf, 1), 'false Dialog/E8 caller=No report=No');
    end;

    [Test]
    procedure Multi_InsertWithTrigger_Bool_Refused()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 109, ReportFormat::Pdf, 1), 'false Dialog/E9 caller=Yes report=No');
    end;

    [Test]
    procedure Multi_TwoInserts_Bool_Refused()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 110, ReportFormat::Pdf, 1), 'false Dialog/E10 caller=Yes report=Yes');
    end;

    [Test]
    procedure Multi_InsertThenTestField_Bool_Refused()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 111, ReportFormat::Pdf, 1), 'false TestField/' + GetLastErrorText() + ' caller=Yes report=Yes');
    end;

    [Test]
    procedure Multi_InsertThenFailedGet_Bool_Refused()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 112, ReportFormat::Pdf, 1), 'false DB:RecordNotFound/' + GetLastErrorText() + ' caller=Yes report=Yes');
    end;

    [Test]
    procedure Multi_IsolatedSubscriberWriteRolledBack_Run_Refused()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 113, ReportFormat::Pdf, 5), 'raised Dialog/E13 caller=Yes report=No');
    end;

    // ---- not served: the caller's state at the call and a Commit in the run ----

    // A Commit with nothing pending is the cells' NoWrite at site 7 and their unmeasured Committed state; the log cannot tell
    // them apart.
    [Test]
    procedure Multi_S7_Bool_NoWrite_Refused()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 114, ReportFormat::Pdf, 1, 1), 'false Dialog/E14 caller=No report=No later caller=No report=No');
    end;

    [Test]
    procedure Multi_S7_Bool_Committed_Refused()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 114, ReportFormat::Pdf, 1, 2), 'false Dialog/E14 caller=Yes report=No later caller=Yes report=No');
    end;

    [Test]
    procedure Multi_S8_Bool_NoWrite_Refused()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 117, ReportFormat::Pdf, 1, 1), 'false Dialog/E17 caller=No report=Yes later caller=No report=Yes');
    end;

    [Test]
    procedure Multi_S7_Try_Pending_Refused()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 114, ReportFormat::Pdf, 3, 3), 'false Dialog/E14 caller=Yes report=No later caller=Yes report=No');
    end;

    [Test]
    procedure Multi_S8_Try_Pending_Refused()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 117, ReportFormat::Pdf, 3, 3), 'false Dialog/E17 caller=Yes report=Yes later caller=Yes report=Yes');
    end;

    [Test]
    procedure Word_S8_Bool_Pending_Refused()
    begin
        Expect(Cells.StateCell(Report::"NW Word Rpt", 117, ReportFormat::Pdf, 1, 3), 'false Dialog/E17 caller=Yes report=Yes later caller=Yes report=Yes');
    end;

    [Test]
    procedure Multi_S7_Bool_Xml_Pending_Refused()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 114, ReportFormat::Xml, 1, 3), 'false Dialog/E14 caller=Yes report=No later caller=Yes report=No');
    end;

    [Test]
    procedure Ext_S7_Bool_Pending_Refused()
    begin
        Expect(Cells.StateCell(Report::"NW Ext Rpt", 114, ReportFormat::Pdf, 1, 3), 'false Dialog/E14 caller=Yes report=No later caller=Yes report=No');
    end;

    [Test]
    procedure Multi_S7_Bool_TwoCallerInserts_Refused()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 114, ReportFormat::Pdf, 1, 4), 'false Dialog/E14 caller=Yes report=No later caller=Yes report=No');
    end;

    [Test]
    procedure Multi_S6_Bool_TwoCallerInserts_Refused()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 106, ReportFormat::Pdf, 1, 4), 'false Dialog/E6 caller=No report=Yes later caller=No report=No');
    end;

    [Test]
    procedure Multi_S7_IsolatedEventCommit_Bool_Committed_Refused()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 118, ReportFormat::Pdf, 1, 2), 'false Dialog/E18 caller=Yes report=No later caller=Yes report=No');
    end;

    // The caller's state with nothing pending is measured for Word and Multi as Pdf only.
    [Test]
    procedure Multi_S6_Bool_Word_NoWrite_Refused()
    begin
        Expect(Cells.StateCell(Report::"NW Multi Rpt", 106, ReportFormat::Word, 1, 1), 'false Dialog/E6 caller=No report=Yes later caller=No report=No');
    end;

    [Test]
    procedure Ext_S6_Bool_NoWrite_Refused()
    begin
        Expect(Cells.StateCell(Report::"NW Ext Rpt", 106, ReportFormat::Pdf, 1, 1), 'false Dialog/E6 caller=No report=Yes later caller=No report=No');
    end;


    [Test]
    procedure Multi_InsertInOtherCompany_Bool_Refused()
    begin
        Expect(Cells.OtherCompanyCell(Report::"NW Multi Rpt", ReportFormat::Pdf), 'false Dialog/E15 caller=Yes report=No');
    end;

    // ---- not served: the trigger and the call ----

    [Test]
    procedure Multi_ErrorInOnPostReport_Bool_Refused()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 201, ReportFormat::Pdf, 1), 'false Dialog/E1 caller=Yes report=No');
    end;

    [Test]
    procedure Multi_ErrorInOnPreDataItem_Bool_Refused()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 301, ReportFormat::Pdf, 1), 'false Dialog/E1 caller=Yes report=No');
    end;

    [Test]
    procedure Multi_ReportVariable_Try_Refused()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 106, ReportFormat::Pdf, 7), 'false Dialog/E6 caller=Yes report=Yes');
    end;

    [Test]
    procedure Multi_FormatHtml_Bool_Refused()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 101, ReportFormat::Html, 1), 'false Dialog/E1 caller=Yes report=No');
    end;

    // ---- not served: the report ----

    [Test]
    procedure MultiRdlcDefault_S1_Bool_Pdf()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rdlc Default Rpt", 101, ReportFormat::Pdf, 1), 'false Dialog/E1 caller=Yes report=No');
    end;

    [Test]
    procedure MultiRdlcDefault_S6_Bool_Pdf()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rdlc Default Rpt", 106, ReportFormat::Pdf, 1), 'false Dialog/E6 caller=Yes report=Yes');
    end;

    [Test]
    procedure TwoItems_S1_Bool_Pdf()
    begin
        Expect(Cells.Cell(Report::"NW Two Items Rpt", 101, ReportFormat::Pdf, 1), 'false Dialog/E1 caller=Yes report=No');
    end;

    [Test]
    procedure MultiWithOnInitReport_S1_Bool_Pdf()
    begin
        Expect(Cells.Cell(Report::"NW Multi Init Rpt", 101, ReportFormat::Pdf, 1), 'false Dialog/E1 caller=Yes report=No');
    end;

    [Test]
    procedure TwoExtensions_S1_Bool_Pdf()
    begin
        Expect(Cells.Cell(Report::"NW Two Ext Rpt", 101, ReportFormat::Pdf, 1), 'false Dialog/E1 caller=Yes report=No');
    end;

    [Test]
    procedure ExtensionWithColumn_S1_Bool_Pdf()
    begin
        Expect(Cells.Cell(Report::"NW Ext Col Rpt", 101, ReportFormat::Pdf, 1), 'false Dialog/E1 caller=Yes report=No');
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('expected [%1] but was [%2]', Want, Got);
    end;

    var
        Cells: Codeunit "NW Cells";
}

// Apart from the refused ones: a test after a refused test of its codeunit carries a "ran after refused" note that differs
// with the refusals of each binary.
codeunit 97523 "NW Kept Tests"
{
    Subtype = Test;

    // A caught error inside the run keeps main's answer for the shape of the older entry (Word, no write): main and head agree.
    [Test]
    procedure Word_S16_UsedTryFunction_Bool_Pdf()
    begin
        Expect(Cells.Cell(Report::"NW Word Rpt", 116, ReportFormat::Pdf, 1), 'false Dialog/E16 caller=Yes report=No');
    end;

    // A Commit in the trigger of the Word set with the caller's Insert pending: the older entry's shape, main answers.
    [Test]
    procedure Word_S7_Bool_Pending()
    begin
        Expect(Cells.StateCell(Report::"NW Word Rpt", 114, ReportFormat::Pdf, 1, 3), 'false Dialog/E14 caller=Yes report=No later caller=Yes report=No');
    end;

    // BC stops the transaction fatally when Codeunit.Run starts with an uncommitted write of the caller (corpus pull request
    // 2083 holds it as a finding): the runner's own rule for it, not the entry's, answers.
    [Test]
    procedure Multi_S1_RunWithUncommittedCallerRow()
    begin
        Expect(Cells.Cell(Report::"NW Multi Rpt", 101, ReportFormat::Pdf, 6), 'raised Dialog/E1 caller=Yes report=No');
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('expected [%1] but was [%2]', Want, Got);
    end;

    var
        Cells: Codeunit "NW Cells";
}
