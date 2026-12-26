// Shapes next to an item on a table with TableType = Temporary below the top item (corpus pull request 2722). Each test saves a
// report as Html with the answer used and creates an e-mail message from it. Invented names only.
table 98700 "NT Row"
{
    fields { field(1; Id; Integer) { } field(2; Ref; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 98701 "NT Temp"
{
    TableType = Temporary;
    fields { field(1; Id; Integer) { } field(2; Ref; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

table 98702 "NT Normal"
{
    TableType = Normal;
    fields { field(1; Id; Integer) { } field(2; Ref; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

report 98700 "NT ViewUseTemporary"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = 'src/NTmp.docx';
    dataset
    {
        dataitem(Head; "NT Row")
        {
            column(HeadCol; Id) { }
            dataitem(Sub; "NT Temp") { DataItemTableView = sorting(Id); UseTemporary = true; column(SubCol; Id) { } }
            dataitem(Note; Integer) { DataItemTableView = where(Number = const(1)); column(NoteCol; Number) { } }
        }
    }
}

report 98701 "NT ViewAndLink"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = 'src/NTmp.docx';
    dataset
    {
        dataitem(Head; "NT Row")
        {
            column(HeadCol; Id) { }
            dataitem(Sub; "NT Temp") { DataItemLink = Ref = field(Id); DataItemTableView = sorting(Id); UseTemporary = true; column(SubCol; Id) { } }
            dataitem(Note; Integer) { DataItemTableView = where(Number = const(1)); column(NoteCol; Number) { } }
        }
    }
}

report 98702 "NT Bare"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = 'src/NTmp.docx';
    dataset
    {
        dataitem(Head; "NT Row")
        {
            column(HeadCol; Id) { }
            dataitem(Sub; "NT Temp") { column(SubCol; Id) { } }
            dataitem(Note; Integer) { DataItemTableView = where(Number = const(1)); column(NoteCol; Number) { } }
        }
    }
}

report 98703 "NT LinkReference"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = 'src/NTmp.docx';
    dataset
    {
        dataitem(Head; "NT Row")
        {
            column(HeadCol; Id) { }
            dataitem(Sub; "NT Temp") { DataItemLink = Ref = field(Id); DataItemLinkReference = Head; column(SubCol; Id) { } }
            dataitem(Note; Integer) { DataItemTableView = where(Number = const(1)); column(NoteCol; Number) { } }
        }
    }
}

report 98704 "NT PrintOnlyIfDetail"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = 'src/NTmp.docx';
    dataset
    {
        dataitem(Head; "NT Row")
        {
            column(HeadCol; Id) { }
            dataitem(Sub; "NT Temp") { PrintOnlyIfDetail = true; column(SubCol; Id) { } }
            dataitem(Note; Integer) { DataItemTableView = where(Number = const(1)); column(NoteCol; Number) { } }
        }
    }
}

report 98705 "NT NormalStated"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = 'src/NTmp.docx';
    dataset
    {
        dataitem(Head; "NT Row")
        {
            column(HeadCol; Id) { }
            dataitem(Sub; "NT Normal") { DataItemTableView = sorting(Id); column(SubCol; Id) { } }
            dataitem(Note; Integer) { DataItemTableView = where(Number = const(1)); column(NoteCol; Number) { } }
        }
    }
}

report 98706 "NT TopTemporary"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = 'src/NTmp.docx';
    dataset
    {
        dataitem(Head; "NT Temp")
        {
            column(HeadCol; Id) { }
            dataitem(Sub; "NT Row") { DataItemLink = Ref = field(Id); column(SubCol; Id) { } }
            dataitem(Note; Integer) { DataItemTableView = where(Number = const(1)); column(NoteCol; Number) { } }
        }
    }
}

report 98707 "NT OnlyItemPair"
{
    UsageCategory = None;
    UseRequestPage = false;
    DefaultLayout = Word;
    WordLayout = 'src/NTmp.docx';
    dataset
    {
        dataitem(Head; "NT Row")
        {
            column(HeadCol; Id) { }
            dataitem(Sub; "NT Temp") { DataItemTableView = sorting(Id); UseTemporary = true; column(SubCol; Id) { } }
        }
    }
}

codeunit 98720 "NT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test] procedure ViewUseTemporary() begin Run(Report::"NT ViewUseTemporary"); end;
    [Test] procedure ViewAndLink() begin Run(Report::"NT ViewAndLink"); end;
    [Test] procedure Bare() begin Run(Report::"NT Bare"); end;
    [Test] procedure LinkReference() begin Run(Report::"NT LinkReference"); end;
    [Test] procedure PrintOnlyIfDetail() begin Run(Report::"NT PrintOnlyIfDetail"); end;
    [Test] procedure NormalStated() begin Run(Report::"NT NormalStated"); end;
    [Test] procedure TopTemporary() begin Run(Report::"NT TopTemporary"); end;
    [Test] procedure OnlyItemPair() begin Run(Report::"NT OnlyItemPair"); end;

    local procedure Run(ReportId: Integer)
    var
        Row: Record "NT Row";
        Msg: Codeunit "Email Message";
        TempBlob: Codeunit "Temp Blob";
        InS: InStream;
        OutS: OutStream;
        Body: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        TempBlob.CreateOutStream(OutS, TextEncoding::UTF8);
        if not Report.SaveAs(ReportId, '', ReportFormat::Html, OutS) then
            Error('the answer was false');
        TempBlob.CreateInStream(InS, TextEncoding::UTF8);
        InS.Read(Body);
        Msg.Create('a@b.invalid', 'subject', Body, true);
        if Msg.GetBody() = '' then
            Error('empty body');
    end;
}
