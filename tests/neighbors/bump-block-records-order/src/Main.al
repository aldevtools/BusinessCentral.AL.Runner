table 51800 "NB BBR Mine"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Name; Text[30]) { }
        field(3; Qty; Integer) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

table 51801 "NB BBR Saved"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; Name; Text[250]) { }
        field(3; Qty; Integer) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

tableextension 51810 "NB BBR Main Mine Ext" extends "NB BBR Mine"
{
    trigger OnModify()
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('M.OnModify');
    end;
}

codeunit 51811 "NB BBR Main Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NB BBR Mine", 'OnBeforeModifyEvent', '', false, false)]
    local procedure OnBeforeModify(var Rec: Record "NB BBR Mine"; var xRec: Record "NB BBR Mine"; RunTrigger: Boolean)
    var
        Log: Codeunit "NB BBR Log";
    begin
        Log.Add('SM.BM rk=' + Rec.CurrentKey + ' xk=' + xRec.CurrentKey);
    end;
}

codeunit 51812 "NB BBR Runner"
{
    trigger OnRun()
    var
        Line: Record "NB BBR Chain";
    begin
        Line.Init();
        Line."Line No." := 90;
        Line.Insert(false);
        Line.Qty := 1;
        Line.Modify(true);
    end;
}

codeunit 51813 "NB BBR Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Line: Record "NB BBR Chain";
        Saved: Record "NB BBR Saved";
        Log: Codeunit "NB BBR Log";
    begin
        Log.Reset();
        Line.Init();
        Line."Line No." := 77;
        Line.Insert(false);
        Line.Qty := 1;
        Line.Modify(true);
        Saved.Init();
        Saved."Line No." := 1;
        Saved.Name := CopyStr(Log.Taken(), 1, 250);
        Saved.Insert(false);
    end;
}
