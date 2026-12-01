// The shapes of review round 3 of al-runner PR 9797 (al-runner issue 9699): the buffer that holds the appended key reaches
// a host or a native as an argument (a Page, a Report, a Codeunit, a procedure that passes it on), and the Record and
// RecordRef readers the round-2 app did not name. One codeunit each.
page 61860 "NC Log Card"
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

report 61861 "NC Log Report"
{
    dataset
    {
        dataitem(Log; "NC Log")
        {
            column(Note; Note) { }
        }
    }
}

codeunit 61862 "NC Reads Key"
{
    TableNo = "NC Log";

    trigger OnRun()
    begin
        if Rec."Entry No." = 0 then
            Error('no key');
    end;

    procedure ReadKey(L: Record "NC Log"): Integer
    begin
        exit(L."Entry No.");
    end;

    procedure RunPage(L: Record "NC Log")
    begin
        Page.Run(Page::"NC Log Card", L);
    end;
}

codeunit 61863 "NC R3 Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    begin
    end;
}

codeunit 61864 "NC R3 Page Run"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure AppendsThenRunsAPageOnTheRecord()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        Page.Run(Page::"NC Log Card", L);
    end;

    [PageHandler]
    procedure CardHandler(var P: TestPage "NC Log Card")
    begin
        if P."Entry No.".AsInteger() = 0 then
            Error('no key');
    end;
}

codeunit 61865 "NC R3 Page RunModal"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure AppendsThenRunsAPageModalOnTheRecord()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        Page.RunModal(Page::"NC Log Card", L);
    end;

    [ModalPageHandler]
    procedure CardHandler(var P: TestPage "NC Log Card")
    begin
        if P."Entry No.".AsInteger() = 0 then
            Error('no key');
    end;
}

codeunit 61866 "NC R3 GoToRecord"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenGoesToTheRecord()
    var
        L: Record "NC Log";
        P: TestPage "NC Log Card";
    begin
        L.Insert();
        P.OpenView();
        P.GoToRecord(L);
        if P."Entry No.".AsInteger() = 0 then
            Error('no key');
    end;
}

codeunit 61867 "NC R3 SetRecord"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenSetsTheRecordOnAPageVariable()
    var
        L: Record "NC Log";
        P: Page "NC Log Card";
    begin
        L.Insert();
        P.SetRecord(L);
    end;
}

codeunit 61868 "NC R3 SetTableView"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenSetsAReportTableView()
    var
        L: Record "NC Log";
        R: Report "NC Log Report";
    begin
        L.Insert();
        R.SetTableView(L);
    end;
}

codeunit 61869 "NC R3 Codeunit Run"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenRunsACodeunitOnTheRecord()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        Codeunit.Run(Codeunit::"NC Reads Key", L);
    end;
}

codeunit 61870 "NC R3 Procedure Reads"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenPassesTheRecordToACodeunitThatReadsTheKey()
    var
        L: Record "NC Log";
        C: Codeunit "NC Reads Key";
    begin
        L.Insert();
        if C.ReadKey(L) = 0 then
            Error('no key');
    end;
}

codeunit 61871 "NC R3 Procedure Runs Page"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure AppendsThenPassesTheRecordToAProcedureThatRunsAPage()
    var
        L: Record "NC Log";
        C: Codeunit "NC Reads Key";
    begin
        L.Insert();
        C.RunPage(L);
    end;

    [PageHandler]
    procedure CardHandler(var P: TestPage "NC Log Card")
    begin
        if P."Entry No.".AsInteger() = 0 then
            Error('no key');
    end;
}

codeunit 61872 "NC R3 Variant Page"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('CardHandler')]
    procedure AppendsThenRunsAPageOnAVariantHoldingTheRecord()
    var
        L: Record "NC Log";
        V: Variant;
    begin
        L.Insert();
        V := L;
        Page.Run(Page::"NC Log Card", V);
    end;

    [PageHandler]
    procedure CardHandler(var P: TestPage "NC Log Card")
    begin
        if P."Entry No.".AsInteger() = 0 then
            Error('no key');
    end;
}

codeunit 61873 "NC R3 Get"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenGets()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        if not L.Get(L."Entry No.") then
            Error('gone');
    end;
}

codeunit 61874 "NC R3 Find"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenFinds()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        if not L.Find('=') then
            Error('gone');
    end;
}

codeunit 61875 "NC R3 FindSet"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenFindsASet()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        if not L.FindSet() then
            Error('gone');
    end;
}

codeunit 61876 "NC R3 SetRange"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenFiltersTheKey()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        L.SetRange("Entry No.", L."Entry No.");
        if L.Count() <> 1 then
            Error('rows %1', L.Count());
    end;
}

codeunit 61877 "NC R3 RecRef Field"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenReadsTheKeyByRecordRef()
    var
        R: RecordRef;
        V: Variant;
    begin
        R.Open(Database::"NC Log");
        R.Insert();
        V := R.Field(1).Value();
        if Format(V) = '0' then
            Error('no key');
    end;
}

codeunit 61878 "NC R3 RecRef SetRange"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenFiltersTheKeyByRecordRef()
    var
        R: RecordRef;
    begin
        R.Open(Database::"NC Log");
        R.Insert();
        R.Field(1).SetRange(R.Field(1).Value());
        if R.Count() <> 1 then
            Error('rows %1', R.Count());
    end;
}

codeunit 61879 "NC R3 RecRef Copy"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenCopiesTheRecordRefAndReadsTheKey()
    var
        R: RecordRef;
        R2: RecordRef;
        V: Variant;
    begin
        R.Open(Database::"NC Log");
        R.Insert();
        R2.Open(Database::"NC Log");
        R2.Copy(R);
        V := R2.Field(1).Value();
        if Format(V) = '0' then
            Error('no key');
    end;
}

codeunit 61880 "NC R3 Metadata"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenReadsTheTableName()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        if L.IsTemporary() or (L.TableName() = '') then
            Error('metadata');
    end;
}

codeunit 61881 "NC R3 Copy Buffer"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenCopiesTheBuffer()
    var
        L: Record "NC Log";
        C: Record "NC Log";
    begin
        L.Insert();
        C.Copy(L);
        if C.TableName() = '' then
            Error('metadata');
    end;
}

codeunit 61882 "NC R3 Clear Buffer"
{
    Subtype = Test;

    [Test]
    procedure AppendsThenClearsTheBuffer()
    var
        L: Record "NC Log";
    begin
        L.Insert();
        Clear(L);
        if L.TableName() = '' then
            Error('metadata');
    end;
}
