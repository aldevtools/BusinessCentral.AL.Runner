// Objects of the neighbor app: a second extension of the dependency's "NXP Own" (OnBeforeInsert only), the three extensions
// that make "NXP Five" a table with five, and subscribers.

tableextension 51000 "NXP Own Main Ext" extends "NXP Own"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Add('M.BI x=' + xRec.Name + '/' + Format(xRec.Serial));
        Serial += 100;
    end;
}

tableextension 51001 "NXP Five Ext 3" extends "NXP Five"
{
    fields
    {
        field(51001; "NXP Note 3"; Text[10]) { }
    }
}

tableextension 51002 "NXP Five Ext 4" extends "NXP Five"
{
    fields
    {
        field(51002; "NXP Note 4"; Text[10]) { }
    }
}

tableextension 51003 "NXP Five Ext 5" extends "NXP Five"
{
    fields
    {
        field(51003; "NXP Note 5"; Text[10]) { }
    }
}

codeunit 51004 "NXP Mode"
{
    SingleInstance = true;

    var
        Mode: Text;

    procedure Set(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    procedure Get(): Text
    begin
        exit(Mode);
    end;
}

codeunit 51005 "NXP Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NXP Own", 'OnBeforeInsertEvent', '', false, false)]
    local procedure OwnBeforeInsert(var Rec: Record "NXP Own")
    var
        Mode: Codeunit "NXP Mode";
    begin
        if Mode.Get() = 'subw' then
            Rec.Serial += 1000;
    end;
}

tableextension 51006 "NXP Order Main Ext" extends "NXP Order"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Add('M.I');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Add('M.M');
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Add('M.D');
    end;
}

tableextension 51007 "NXP Order2 Main Ext 1" extends "NXP Order2"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Add('M1.I');
    end;
}

tableextension 51008 "NXP Order2 Main Ext 2" extends "NXP Order2"
{
    trigger OnInsert()
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Add('M2.I');
    end;
}

codeunit 51009 "NXP SubRead Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"NXP SubRead", 'OnBeforeInsertEvent', '', false, false)]
    local procedure SubReadBeforeInsert(var Rec: Record "NXP SubRead")
    var
        Mode: Codeunit "NXP Mode";
        Log: Codeunit "NXP Log";
    begin
        if Mode.Get() = 'subwrite' then
            Rec.Serial += 1000;
        if Mode.Get() in ['subread', 'subwrite'] then
            Log.Add('S rp=' + Rec.ReadXRec());
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXP SubRead", 'OnAfterDeleteEvent', '', false, false)]
    local procedure SubReadAfterDelete(var Rec: Record "NXP SubRead")
    var
        Mode: Codeunit "NXP Mode";
        Log: Codeunit "NXP Log";
    begin
        if Mode.Get() = 'subread' then
            Log.Add('S rp=' + Rec.ReadXRec());
    end;
}
