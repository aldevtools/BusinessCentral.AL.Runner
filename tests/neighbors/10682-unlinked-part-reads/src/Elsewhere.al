// The first open of a host and its part in this codeunit, where another test codeunit can open the host or the part too.
// Which open of the host it is, in which test codeunit, is no deciding fact: the part reads at every open (corpus PR 2179,
// NoRowHostAcrossCodeunits.al:191 and :239; NoRowHostCalls.al:1887 - :2374). Served. The first Which of the read (=> or
// =><) is the business of al-runner pull request 10506: it is written as *.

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

    // The first open of host A in this codeunit; the codeunit 80649 opens host A too. Served.
    [Test]
    procedure FirstOpen_HostElsewhere_Reads()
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
        Open := Open.Replace('F:=><=', 'F:*=').Replace('F:=>=', 'F:*=');
        if StrSubstNo('open=[%1] cur=[%2]', Open, Cur) <> 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1]' then
            Error('got open=[%1] cur=[%2]; want the read', Open, Cur);
    end;
}

codeunit 80649 "NB NRX Elsewhere Other Tests"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        NrxLog: Codeunit "NB NRX Log";

    // The first open of host B, which only this codeunit opens; its part is in host A, which the codeunit 80648 opens.
    // Served.
    [Test]
    procedure FirstOpen_PartElsewhere_Reads()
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
        Open := Open.Replace('F:=><=', 'F:*=').Replace('F:=>=', 'F:*=');
        if StrSubstNo('open=[%1] cur=[%2]', Open, Cur) <> 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1]' then
            Error('got open=[%1] cur=[%2]; want the read', Open, Cur);
    end;

    // Host A, its part opened before in this codeunit. Served.
    [Test]
    procedure HostAOpenedHereToo_Reads()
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
        Open := Open.Replace('F:=><=', 'F:*=').Replace('F:=>=', 'F:*=');
        if StrSubstNo('open=[%1] cur=[%2]', Open, Cur) <> 'open=[F:*=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;] cur=[R1]' then
            Error('got open=[%1] cur=[%2]; want the read', Open, Cur);
    end;
}
