table 81100 "LIS Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Name; Text[30]) { }
    }
}

codeunit 81101 "LIS PageRun Zero"
{
    Subtype = Test;

    [Test]
    procedure Test_PageRunZero_NeverReads()
    var
        Row: Record "LIS Row";
    begin
        if Row.Get(1) then
            Page.Run(0, Row);
    end;
}

codeunit 81102 "LIS ReportSaveAs Id"
{
    Subtype = Test;

    [Test]
    procedure Test_ReportSaveAsRunTimeId_NeverReads()
    var
        Row: Record "LIS Row";
        Data: OutStream;
        Id: Integer;
    begin
        if Row.Get(1) then
            Report.SaveAs(Id, '', ReportFormat::Xml, Data);
    end;
}

codeunit 81103 "LIS RunModal Id"
{
    Subtype = Test;

    [Test]
    procedure Test_PageRunModalRunTimeId_NeverReads()
    var
        Row: Record "LIS Row";
        Id: Integer;
    begin
        if Row.Get(1) then
            Page.RunModal(Id);
    end;
}

codeunit 81104 "LIS CodeunitRun Id"
{
    Subtype = Test;

    [Test]
    procedure Test_CodeunitRunRunTimeId_NeverReads()
    var
        Row: Record "LIS Row";
        Id: Integer;
    begin
        if Row.Get(1) then
            Codeunit.Run(Id);
    end;
}

codeunit 81105 "LIS FieldRef Validate"
{
    Subtype = Test;

    [Test]
    procedure Test_FieldRefValidate_NeverReads()
    var
        Ref: RecordRef;
        FRef: FieldRef;
    begin
        Ref.Open(Database::"LIS Row");
        FRef := Ref.Field(2);
        FRef.Validate('x');
    end;
}

codeunit 81106 "LIS RecordRef Modify"
{
    Subtype = Test;

    [Test]
    procedure Test_RecordRefModify_NeverReads()
    var
        Row: Record "LIS Row";
        Ref: RecordRef;
    begin
        Row."Entry No." := 1;
        Row.Insert();
        Ref.GetTable(Row);
        Ref.Modify(true);
    end;
}
