// The shapes of review round 4 of al-runner PR 9797 (al-runner issue 9699): the buffer that holds the appended key reaches a
// host through a RecordRef (a Variant holding one, a procedure parameter), an array or a FieldRef instead of a Record. One
// codeunit each (a refusal while a test runs marks the later tests of its codeunit). Main and head both do not run them.
page 61900 "NC Log Card"
{
    PageType = Card;
    SourceTable = "NC Log";

    layout
    {
        area(Content)
        {
            field("Entry No."; Rec."Entry No.") { }
            field(Note; Rec.Note) { }
        }
    }
}

report 61901 "NC Log Report"
{
    dataset
    {
        dataitem(Log; "NC Log")
        {
            column(Note; Note) { }
        }
    }
}

table 61902 "NC Blob"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; B; Blob) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 61903 "NC R4 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 61904 "NC R4 Page Run Variant"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure AppendsThenRunsAPageOnAVariantHoldingTheRecordRef()
    var
        L: Record "NC Log";
        R: RecordRef;
        V: Variant;
    begin
        L.Insert();
        R.GetTable(L);
        V := R;
        Page.Run(Page::"NC Log Card", V);
    end;

    [PageHandler]
    procedure CardHandler(var P: TestPage "NC Log Card")
    begin
        if P."Entry No.".AsInteger() = 0 then
            Error('no key');
    end;
}

codeunit 61905 "NC R4 Page RunModal Variant"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure AppendsThenRunsAPageModalOnAVariantHoldingTheRecordRef()
    var
        L: Record "NC Log";
        R: RecordRef;
        V: Variant;
    begin
        L.Insert();
        R.GetTable(L);
        V := R;
        Page.RunModal(Page::"NC Log Card", V);
    end;

    [ModalPageHandler]
    procedure CardHandler(var P: TestPage "NC Log Card")
    begin
        if P."Entry No.".AsInteger() = 0 then
            Error('no key');
    end;
}

codeunit 61906 "NC R4 Report SaveAs"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenSavesAReportAsOnTheRecordRef()
    var
        L: Record "NC Log";
        B: Record "NC Blob" temporary;
        R: RecordRef;
        OutS: OutStream;
    begin
        L.Insert();
        R.GetTable(L);
        B.B.CreateOutStream(OutS);
        Report.SaveAs(Report::"NC Log Report", '', ReportFormat::Xml, OutS, R);
    end;
}

codeunit 61907 "NC R4 CopyLinks"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenCopiesLinksFromTheRecordRef()
    var
        L: Record "NC Log";
        M: Record "NC Log";
        R: RecordRef;
    begin
        L.Insert();
        R.GetTable(L);
        M.CopyLinks(R);
    end;
}

codeunit 61908 "NC R4 GetUrl"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenGetsTheUrlOfTheRecordRef()
    var
        L: Record "NC Log";
        R: RecordRef;
        Url: Text;
    begin
        L.Insert();
        R.GetTable(L);
        Url := GetUrl(ClientType::Web, CompanyName(), ObjectType::Page, Page::"NC Log Card", R);
    end;
}

codeunit 61909 "NC R4 Procedure"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure AppendsThenPassesTheRecordRefToAProcedureThatRunsAPage()
    var
        L: Record "NC Log";
        R: RecordRef;
    begin
        L.Insert();
        R.GetTable(L);
        TakeRef(R);
    end;

    local procedure TakeRef(R: RecordRef)
    var
        V: Variant;
    begin
        V := R;
        Page.Run(Page::"NC Log Card", V);
    end;

    [PageHandler]
    procedure CardHandler(var P: TestPage "NC Log Card")
    begin
        if P."Entry No.".AsInteger() = 0 then
            Error('no key');
    end;
}

codeunit 61910 "NC R4 Array"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure AppendsThenRunsAPageOnAnArrayElement()
    var
        L: array[2] of Record "NC Log";
    begin
        L[1].Insert();
        Page.Run(Page::"NC Log Card", L[1]);
    end;

    [PageHandler]
    procedure CardHandler(var P: TestPage "NC Log Card")
    begin
        if P."Entry No.".AsInteger() = 0 then
            Error('no key');
    end;
}

codeunit 61911 "NC R4 FieldRef Variant"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenFormatsAVariantHoldingTheKeyFieldRef()
    var
        L: Record "NC Log";
        R: RecordRef;
        F: FieldRef;
        V: Variant;
        T: Text;
    begin
        L.Insert();
        R.GetTable(L);
        F := R.Field(1);
        V := F;
        T := Format(V);
    end;
}

codeunit 61912 "NC R4 Control"
{
    Subtype = Test;

    // Touches no table the login wrote: passes on main and head, so the run compares.
    [Test]
    procedure TouchesNoLoginTable()
    var
        K: Record "NC Keyed";
    begin
        K.K := 'a';
        K.Insert();
    end;
}
