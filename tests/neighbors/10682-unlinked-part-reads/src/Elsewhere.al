// The first open of a host and its part in this codeunit, where another test codeunit can open the host or the part too:
// BC's test session may hold that other codeunit before this one, so the open is not known to be the first of the
// session (review of al-runner PR 10724, HIGH 4). Not measured: main.

page 80645 "NB NRX Part Elsewhere"
{
    PageType = ListPart;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
                field(NameCtl; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NB NRX Log";
    begin
        Log.InsertRows(Rec);
        Rec.FindFirst();
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Log: Codeunit "NB NRX Log";
    begin
        exit(Log.Find(Rec, Which));
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Log: Codeunit "NB NRX Log";
    begin
        exit(Log.Next(Rec, Steps));
    end;

    trigger OnAfterGetRecord()
    var
        Log: Codeunit "NB NRX Log";
    begin
        Log.Add('R:' + Rec."No.");
    end;
}


page 80646 "NB NRX Card Host Elsewhere A"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRX Part Elsewhere") { ApplicationArea = All; }
        }
    }
}

page 80647 "NB NRX Card Host Elsewhere B"
{
    PageType = Card;
    SourceTable = "NB NRH Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB NRX Part Elsewhere") { ApplicationArea = All; }
        }
    }
}

codeunit 80648 "NB NRX Elsewhere Tests"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        NrxLog: Codeunit "NB NRX Log";

    // The first open of host A in this codeunit; the codeunit 80649 opens host A too. Main.
    [Test]
    procedure FirstOpen_HostElsewhere()
    var
        H: TestPage "NB NRX Card Host Elsewhere A";
        Row: Record "NB NRH Row";
        Open: Text;
        Cur: Text;
    begin
        Row.DeleteAll();
        NrxLog.Clear();
        H.OpenView();
        Open := NrxLog.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        if StrSubstNo('open=[%1] cur=[%2]', Open, Cur) <> 'open=[] cur=[]' then
            Error('got open=[%1] cur=[%2]; want open=[] cur=[]', Open, Cur);
    end;
}

codeunit 80649 "NB NRX Elsewhere Other Tests"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        NrxLog: Codeunit "NB NRX Log";

    // The first open of host B, which only this codeunit opens; its part is in host A, which the codeunit 80648 opens. Main.
    [Test]
    procedure FirstOpen_PartElsewhere()
    var
        H: TestPage "NB NRX Card Host Elsewhere B";
        Row: Record "NB NRH Row";
        Open: Text;
        Cur: Text;
    begin
        Row.DeleteAll();
        NrxLog.Clear();
        H.OpenView();
        Open := NrxLog.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        if StrSubstNo('open=[%1] cur=[%2]', Open, Cur) <> 'open=[] cur=[]' then
            Error('got open=[%1] cur=[%2]; want open=[] cur=[]', Open, Cur);
    end;

    // Host A, its part opened before in this codeunit (runner session): main on every build.
    [Test]
    procedure HostAOpenedHereToo()
    var
        H: TestPage "NB NRX Card Host Elsewhere A";
        Row: Record "NB NRH Row";
        Open: Text;
        Cur: Text;
    begin
        Row.DeleteAll();
        NrxLog.Clear();
        H.OpenView();
        Open := NrxLog.Take();
        Cur := H.Lines.NoCtl.Value();
        H.Close();
        if StrSubstNo('open=[%1] cur=[%2]', Open, Cur) <> 'open=[] cur=[]' then
            Error('got open=[%1] cur=[%2]; want open=[] cur=[]', Open, Cur);
    end;
}
