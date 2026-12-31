// A bulk write over no row in a loop, where only a database trigger setup nobody asked yet, or a table extension's Media
// field, would say the route: main's answer, and the setup subscriber does not run at the statement.
table 50110 "NFF Count Head"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Rank; Integer) { }
        // Unsigned: main serves the loop, and an unknown route keeps its place.
        field(3; NLook; Decimal) { FieldClass = FlowField; CalcFormula = lookup("NFF Line".Amt where(Owner = field("Code"))); }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 50111 "NFF Raise Head"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Rank; Integer) { }
        field(3; NLook; Decimal) { FieldClass = FlowField; CalcFormula = lookup("NFF Line".Amt where(Owner = field("Code"))); }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 50112 "NFF Media Head"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; NLook; Decimal) { FieldClass = FlowField; CalcFormula = -lookup("NFF Line".Amt where(Owner = field("Code"))); }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

tableextension 50100 "NFF Media Head Ext" extends "NFF Media Head"
{
    fields
    {
        field(50100; Picture; Media) { }
    }
}

table 50113 "NFF Ask Log"
{
    fields
    {
        field(1; "Entry"; Integer) { }
    }

    keys
    {
        key(PK; "Entry") { Clustered = true; }
    }
}

codeunit 50116 "NFF Ask State"
{
    SingleInstance = true;

    var
        Armed: Boolean;
        Runs: Integer;

    procedure Arm()
    begin
        Armed := true;
        Runs := 0;
    end;

    procedure Ran(): Boolean
    begin
        if Armed then
            Runs += 1;
        exit(Armed);
    end;

    procedure Count(): Integer
    begin
        Armed := false;
        exit(Runs);
    end;
}

codeunit 50117 "NFF Ask Setup"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseModify: Boolean)
    var
        Log: Record "NFF Ask Log";
        State: Codeunit "NFF Ask State";
    begin
        if not (TableId in [Database::"NFF Count Head", Database::"NFF Raise Head"]) then
            exit;
        if not State.Ran() then
            exit;
        if TableId = Database::"NFF Raise Head" then begin
            Log."Entry" := 1;
            Log.Insert();
            Error('setup raises');
        end;
        OnDatabaseModify := true;
    end;
}

// The rows are written by another session, so no test has asked the setup of these two tables.
codeunit 50118 "NFF Ask Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        C: Record "NFF Count Head";
        R: Record "NFF Raise Head";
        I: Integer;
    begin
        for I := 1 to 3 do begin
            C."Code" := 'H' + Format(I);
            C.Insert();
            R."Code" := C."Code";
            R.Insert();
        end;
    end;
}

codeunit 50119 "NFF Ask"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ModifyAllWithTriggerOfNoRow_SetupNotAsked_IsNotRun()
    var
        G: Record "NFF Count Head";
        H: Record "NFF Count Head";
        State: Codeunit "NFF Ask State";
        Next: Text;
    begin
        Seed();
        H.SetCurrentKey(NLook);
        H.FindSet();
        State.Arm();
        G.SetRange("Code", 'ZZ');
        G.ModifyAll(Rank, 7, true);
        H.CalcFields(NLook);
        Next := Format(H.Next()) + H."Code";
        Assert('0 1H2', Format(State.Count()) + ' ' + Next);
    end;

    [Test]
    procedure ModifyAllWithTriggerOfNoRow_SetupThatRaises_IsNotRun()
    var
        G: Record "NFF Raise Head";
        H: Record "NFF Raise Head";
        Log: Record "NFF Ask Log";
        State: Codeunit "NFF Ask State";
        Next: Text;
    begin
        Seed();
        H.SetCurrentKey(NLook);
        H.FindSet();
        State.Arm();
        G.SetRange("Code", 'ZZ');
        G.ModifyAll(Rank, 7, true);
        H.CalcFields(NLook);
        Next := Format(H.Next()) + H."Code";
        Assert('0 0 1H2', StrSubstNo('%1 %2 %3', State.Count(), Log.Count(), Next));
    end;

    [Test]
    procedure DeleteAllOfNoRow_MediaFieldOfAnExtension()
    var
        G: Record "NFF Media Head";
        H: Record "NFF Media Head";
        I: Integer;
    begin
        Seed();
        H.DeleteAll();
        for I := 1 to 3 do begin
            H."Code" := 'H' + Format(I);
            H.Insert();
        end;
        Commit();
        H.SetCurrentKey(NLook);
        H.FindSet();
        G.SetRange("Code", 'ZZ');
        G.DeleteAll();
        H.CalcFields(NLook);
        Assert('1H2', Format(H.Next()) + H."Code");
    end;

    local procedure Seed()
    var
        L: Record "NFF Line";
    begin
        L.DeleteAll();
        AddLine(1, 'H1', 10.5);
        AddLine(2, 'H2', 7);
        Commit();
    end;

    local procedure AddLine(Id: Integer; Owner: Code[10]; Amt: Decimal)
    var
        L: Record "NFF Line";
    begin
        L.Id := Id;
        L.Owner := Owner;
        L.Amt := Amt;
        L.Insert();
    end;

    local procedure Assert(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected [%1] but was [%2]', Expected, Actual);
    end;
}
