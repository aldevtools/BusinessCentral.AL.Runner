// Issue 8486, item 3: an error in a report saved with a RecordRef that limits the rows, and the saves next to it.
// Each test reports what the save answers; the no-error test checks that the save gives a file.
// Order: first the tests that answer the same on main, then the ones this change serves, last the ones that stay refused.
codeunit 54551 "NB86 Tests"
{
    Subtype = Test;

    [Test]
    procedure RowError_Pdf_NoRecordRef()
    begin
        Check(Saved(Report::"NB86 Row Error", ReportFormat::Pdf, false, false, false), 'No|0|Dialog|NB86 stop');
    end;

    [Test]
    procedure RowError_Pdf_OpenWrite_NoRecordRef()
    begin
        Check(Saved(Report::"NB86 Row Error", ReportFormat::Pdf, false, false, true), 'No|0|Dialog|NB86 stop');
    end;

    [Test]
    procedure OwnRequestPage_Pdf_NoRecordRef()
    begin
        Check(Saved(Report::"NB86 Row Error Page", ReportFormat::Pdf, false, false, false), 'No|0|Dialog|NB86 stop');
    end;

    [Test]
    procedure NoError_Pdf()
    begin
        Check(Saved(Report::"NB86 No Error", ReportFormat::Pdf, false, true, false), 'FILE');
    end;

    // The RecordRef leaves only the first row, so the row that raises is not read.
    [Test]
    procedure RowError_Pdf_RowNotRead()
    var
        TempRow: Record "NB86 Row" temporary;
        Ref: RecordRef;
        Target: OutStream;
    begin
        Rows();
        Commit();
        Ref.Open(Database::"NB86 Row");
        Ref.Field(1).SetRange(1);
        TempRow.Data.CreateOutStream(Target);
        if not Report.SaveAs(Report::"NB86 Row Error", '', ReportFormat::Pdf, Target, Ref) then
            Error('last error: %1', GetLastErrorText());
    end;

    [Test]
    procedure RowError_Pdf_Boolean()
    begin
        Check(Saved(Report::"NB86 Row Error", ReportFormat::Pdf, false, true, false), 'No|0|Dialog|NB86 stop');
    end;

    [Test]
    procedure RowError_Pdf_Statement()
    begin
        Check(Saved(Report::"NB86 Row Error", ReportFormat::Pdf, true, true, false), 'raised|0|Dialog|NB86 stop');
    end;

    // The RecordRef leaves only the row that raises.
    [Test]
    procedure RowError_Pdf_FilteredRecordRef()
    var
        TempRow: Record "NB86 Row" temporary;
        Ref: RecordRef;
        Target: OutStream;
    begin
        Rows();
        Commit();
        ClearLastError();
        Ref.Open(Database::"NB86 Row");
        Ref.Field(1).SetRange(2);
        TempRow.Data.CreateOutStream(Target);
        if Report.SaveAs(Report::"NB86 Row Error", '', ReportFormat::Pdf, Target, Ref) then
            Error('the save answered true');
        Check(StrSubstNo('%1|%2|%3', TempRow.Data.Length(), GetLastErrorCode(), GetLastErrorText()), '0|Dialog|NB86 stop');
    end;

    // The save comes after an insert that is not committed.
    [Test]
    procedure RowError_Pdf_OpenWrite()
    begin
        Check(Saved(Report::"NB86 Row Error", ReportFormat::Pdf, false, true, true), 'No|0|Dialog|NB86 stop');
    end;

    [Test]
    procedure OwnRequestPage_Pdf()
    begin
        Check(Saved(Report::"NB86 Row Error Page", ReportFormat::Pdf, false, true, false), 'No|0|Dialog|NB86 stop');
    end;

    [Test]
    procedure RowError_Word()
    begin
        Check(Saved(Report::"NB86 Row Error", ReportFormat::Word, false, true, false), 'No|0|Dialog|NB86 stop');
    end;

    [Test]
    procedure RowError_Xml()
    begin
        Check(Saved(Report::"NB86 Row Error", ReportFormat::Xml, false, true, false), 'No|0|Dialog|NB86 stop');
    end;

    [Test]
    procedure RowErrorAfterWrite_Pdf()
    begin
        Check(Saved(Report::"NB86 Row Write Error", ReportFormat::Pdf, false, true, false), 'No|0|Dialog|NB86 stop');
    end;

    [Test]
    procedure RowFieldError_Pdf()
    begin
        if CopyStr(Saved(Report::"NB86 Row Field Error", ReportFormat::Pdf, false, true, false), 1, 15) <> 'No|0|TestField|' then
            Error('last error: %1', GetLastErrorText());
    end;

    [Test]
    procedure PreReportError_Pdf()
    begin
        Check(Saved(Report::"NB86 Pre Error", ReportFormat::Pdf, false, true, false), 'No|0|Dialog|NB86 stop');
    end;

    [Test]
    procedure PostReportError_Pdf()
    begin
        Check(Saved(Report::"NB86 Post Error", ReportFormat::Pdf, false, true, false), 'No|0|Dialog|NB86 stop');
    end;

    [Test]
    procedure Extended_Pdf()
    begin
        Check(Saved(Report::"NB86 Extended", ReportFormat::Pdf, false, true, false), 'No|0|Dialog|NB86 stop');
    end;

    local procedure Saved(ReportId: Integer; Format: ReportFormat; AsStatement: Boolean; WithRef: Boolean; OpenWrite: Boolean): Text
    var
        TempRow: Record "NB86 Row" temporary;
        Ref: RecordRef;
        Target: OutStream;
        Answer: Text;
    begin
        Rows();
        if not OpenWrite then
            Commit();
        ClearLastError();
        Ref.Open(Database::"NB86 Row");
        TempRow.Data.CreateOutStream(Target);
        if AsStatement then begin
            asserterror Report.SaveAs(ReportId, '', Format, Target, Ref);
            Answer := 'raised';
        end else
            if WithRef then
                Answer := YesNo(Report.SaveAs(ReportId, '', Format, Target, Ref))
            else
                Answer := YesNo(Report.SaveAs(ReportId, '', Format, Target));
        if (Answer = 'Yes') and (TempRow.Data.Length() > 0) then
            exit('FILE');
        exit(StrSubstNo('%1|%2|%3|%4', Answer, TempRow.Data.Length(), GetLastErrorCode(), GetLastErrorText()));
    end;

    local procedure YesNo(Answer: Boolean): Text
    begin
        if Answer then
            exit('Yes');
        exit('No');
    end;

    local procedure Rows()
    var
        Row: Record "NB86 Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got %1, expected %2', Actual, Expected);
    end;
}
