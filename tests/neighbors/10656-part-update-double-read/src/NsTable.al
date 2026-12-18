// The cells' shape, but the host's table is another object of the same name, "NB10656 Row" of this namespace; the part and the
// log keep the root one (review of al-runner PR 10673, 2026-12-11): the host does not show the part's table, so main's one read.
namespace NB10656.NsTable;

table 70670 "NB10656 Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 70671 "NB10656 Host Update"
{
    PageType = Card;
    SourceTable = "NB10656 Row";
    SourceTableTemporary = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(HostNo; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB10656 Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec."No." := 'H';
        Rec.Insert();
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Lines.Page.UpdateNoSave();
    end;
}

codeunit 70672 "NB10656 NsTable Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NB10656 Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    local procedure Initialize()
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
    end;

    local procedure Check(Have: Text; Want: Text)
    var
        Checker: Codeunit "NB10656 Check";
    begin
        Checker.Open(Have, Want);
    end;

    // The host shows the table of this namespace, the part the root one: main's one read.
    [Test]
    procedure Update_HostTableOtherNamespace_ReadsOnce()
    var
        H: TestPage "NB10656 Host Update";
    begin
        Initialize();
        H.OpenView();
        H.Close();
        Log.Clear();
        H.OpenView();
        Check(Log.Dump(), 'P:Update;F:=>=Yes;R:R1;N:1=1;R:R2;N:1=1;R:R3;N:1=0;R:R1;N:-1=0;');
        H.Close();
    end;
}
