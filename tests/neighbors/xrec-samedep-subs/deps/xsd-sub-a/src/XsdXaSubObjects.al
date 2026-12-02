// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-ext-object
// Scope: in-scope
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-events-in-al
// Objects of the xRec probe on a table and its extension in the same dependency app, with subscribers of the table events
// (main app tests XRecSameDepSubTests.al, al-runner issue 6924):
// - "XA XSD SubA", "XA XSD SubAM", "XA XSD SubAB", "XA XSD SubABM" (78360-78363): own tables, the same fields, triggers and
//   log as the Same tables (XsdXaObjects.al).
// - "XA XSD <table> Ext" (78364-78367): this app's extension of each table, the same triggers as the Same tables' extensions
//   (each OnBefore trigger adds 500 to Serial). The other extensions: "XB XSD SubAB Ext" and "XB XSD SubABM Ext" in XApp B
//   (78358, 78359; + 100), "LT XSD SubAM Ext" and "LT XSD SubABM Ext" in the main app (78354, 78355; + 400).
// - "XA XSD Sub Log" (78368), SingleInstance: the log, used only by "LT XSD Sub Tests". Nothing logs or writes while its mode
//   is empty.
// - "XA XSD Sub Subs" (78369): this app's subscribers of OnBefore/OnAfter Insert, Modify, Delete and Rename Event and of
//   OnBefore/OnAfter ValidateEvent of field Name, of every Sub table. Each logs Rec (fields, filters, key), xRec where the
//   event has one (fields, filters, key, Count) and RunTrigger or CurrFieldNo; each OnBefore subscriber adds 10000 to
//   Rec.Serial after it logged. The other subscriber codeunits: "XB XSD Sub Subs" in XApp B (78357; + 30000) and
//   "LT XSD Sub Subs" in the main app (78353; + 70000). Their object ids are lower than this app's on purpose.

table 78360 "XA XSD SubA"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            begin
                LogTrigger('T.V');
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }

    trigger OnInsert()
    begin
        LogTrigger('T.I');
    end;

    trigger OnModify()
    begin
        LogTrigger('T.M');
    end;

    trigger OnDelete()
    begin
        LogTrigger('T.D');
    end;

    trigger OnRename()
    begin
        LogTrigger('T.R');
    end;

    local procedure LogTrigger(TriggerName: Text)
    var
        Log: Codeunit "XA XSD Sub Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;
}

table 78361 "XA XSD SubAM"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            begin
                LogTrigger('T.V');
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }

    trigger OnInsert()
    begin
        LogTrigger('T.I');
    end;

    trigger OnModify()
    begin
        LogTrigger('T.M');
    end;

    trigger OnDelete()
    begin
        LogTrigger('T.D');
    end;

    trigger OnRename()
    begin
        LogTrigger('T.R');
    end;

    local procedure LogTrigger(TriggerName: Text)
    var
        Log: Codeunit "XA XSD Sub Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;
}

table 78362 "XA XSD SubAB"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            begin
                LogTrigger('T.V');
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }

    trigger OnInsert()
    begin
        LogTrigger('T.I');
    end;

    trigger OnModify()
    begin
        LogTrigger('T.M');
    end;

    trigger OnDelete()
    begin
        LogTrigger('T.D');
    end;

    trigger OnRename()
    begin
        LogTrigger('T.R');
    end;

    local procedure LogTrigger(TriggerName: Text)
    var
        Log: Codeunit "XA XSD Sub Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;
}

table 78363 "XA XSD SubABM"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Serial; Integer) { }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            begin
                LogTrigger('T.V');
            end;
        }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByName; Name) { }
    }

    trigger OnInsert()
    begin
        LogTrigger('T.I');
    end;

    trigger OnModify()
    begin
        LogTrigger('T.M');
    end;

    trigger OnDelete()
    begin
        LogTrigger('T.D');
    end;

    trigger OnRename()
    begin
        LogTrigger('T.R');
    end;

    local procedure LogTrigger(TriggerName: Text)
    var
        Log: Codeunit "XA XSD Sub Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;
}

tableextension 78364 "XA XSD SubA Ext" extends "XA XSD SubA"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                LogTrigger('A.BV');
            end;

            trigger OnAfterValidate()
            begin
                LogTrigger('A.AV');
            end;
        }
    }

    trigger OnBeforeInsert()
    begin
        LogTrigger('A.BI');
        WriteStep();
    end;

    trigger OnInsert()
    begin
        LogTrigger('A.I');
    end;

    trigger OnAfterInsert()
    begin
        LogTrigger('A.AI');
    end;

    trigger OnBeforeModify()
    begin
        LogTrigger('A.BM');
        WriteStep();
    end;

    trigger OnModify()
    begin
        LogTrigger('A.M');
    end;

    trigger OnAfterModify()
    begin
        LogTrigger('A.AM');
    end;

    trigger OnBeforeDelete()
    begin
        LogTrigger('A.BD');
        WriteStep();
    end;

    trigger OnDelete()
    begin
        LogTrigger('A.D');
    end;

    trigger OnAfterDelete()
    begin
        LogTrigger('A.AD');
    end;

    trigger OnBeforeRename()
    begin
        LogTrigger('A.BR');
        WriteStep();
    end;

    trigger OnRename()
    begin
        LogTrigger('A.R');
    end;

    trigger OnAfterRename()
    begin
        LogTrigger('A.AR');
    end;

    local procedure LogTrigger(TriggerName: Text)
    var
        Log: Codeunit "XA XSD Sub Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;

    // Writes Rec after the OnBefore trigger logged it (only while a test of the probe runs).
    local procedure WriteStep()
    var
        Log: Codeunit "XA XSD Sub Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Serial += 500;
    end;
}

tableextension 78365 "XA XSD SubAM Ext" extends "XA XSD SubAM"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                LogTrigger('A.BV');
            end;

            trigger OnAfterValidate()
            begin
                LogTrigger('A.AV');
            end;
        }
    }

    trigger OnBeforeInsert()
    begin
        LogTrigger('A.BI');
        WriteStep();
    end;

    trigger OnInsert()
    begin
        LogTrigger('A.I');
    end;

    trigger OnAfterInsert()
    begin
        LogTrigger('A.AI');
    end;

    trigger OnBeforeModify()
    begin
        LogTrigger('A.BM');
        WriteStep();
    end;

    trigger OnModify()
    begin
        LogTrigger('A.M');
    end;

    trigger OnAfterModify()
    begin
        LogTrigger('A.AM');
    end;

    trigger OnBeforeDelete()
    begin
        LogTrigger('A.BD');
        WriteStep();
    end;

    trigger OnDelete()
    begin
        LogTrigger('A.D');
    end;

    trigger OnAfterDelete()
    begin
        LogTrigger('A.AD');
    end;

    trigger OnBeforeRename()
    begin
        LogTrigger('A.BR');
        WriteStep();
    end;

    trigger OnRename()
    begin
        LogTrigger('A.R');
    end;

    trigger OnAfterRename()
    begin
        LogTrigger('A.AR');
    end;

    local procedure LogTrigger(TriggerName: Text)
    var
        Log: Codeunit "XA XSD Sub Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;

    // Writes Rec after the OnBefore trigger logged it (only while a test of the probe runs).
    local procedure WriteStep()
    var
        Log: Codeunit "XA XSD Sub Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Serial += 500;
    end;
}

tableextension 78366 "XA XSD SubAB Ext" extends "XA XSD SubAB"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                LogTrigger('A.BV');
            end;

            trigger OnAfterValidate()
            begin
                LogTrigger('A.AV');
            end;
        }
    }

    trigger OnBeforeInsert()
    begin
        LogTrigger('A.BI');
        WriteStep();
    end;

    trigger OnInsert()
    begin
        LogTrigger('A.I');
    end;

    trigger OnAfterInsert()
    begin
        LogTrigger('A.AI');
    end;

    trigger OnBeforeModify()
    begin
        LogTrigger('A.BM');
        WriteStep();
    end;

    trigger OnModify()
    begin
        LogTrigger('A.M');
    end;

    trigger OnAfterModify()
    begin
        LogTrigger('A.AM');
    end;

    trigger OnBeforeDelete()
    begin
        LogTrigger('A.BD');
        WriteStep();
    end;

    trigger OnDelete()
    begin
        LogTrigger('A.D');
    end;

    trigger OnAfterDelete()
    begin
        LogTrigger('A.AD');
    end;

    trigger OnBeforeRename()
    begin
        LogTrigger('A.BR');
        WriteStep();
    end;

    trigger OnRename()
    begin
        LogTrigger('A.R');
    end;

    trigger OnAfterRename()
    begin
        LogTrigger('A.AR');
    end;

    local procedure LogTrigger(TriggerName: Text)
    var
        Log: Codeunit "XA XSD Sub Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;

    // Writes Rec after the OnBefore trigger logged it (only while a test of the probe runs).
    local procedure WriteStep()
    var
        Log: Codeunit "XA XSD Sub Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Serial += 500;
    end;
}

tableextension 78367 "XA XSD SubABM Ext" extends "XA XSD SubABM"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                LogTrigger('A.BV');
            end;

            trigger OnAfterValidate()
            begin
                LogTrigger('A.AV');
            end;
        }
    }

    trigger OnBeforeInsert()
    begin
        LogTrigger('A.BI');
        WriteStep();
    end;

    trigger OnInsert()
    begin
        LogTrigger('A.I');
    end;

    trigger OnAfterInsert()
    begin
        LogTrigger('A.AI');
    end;

    trigger OnBeforeModify()
    begin
        LogTrigger('A.BM');
        WriteStep();
    end;

    trigger OnModify()
    begin
        LogTrigger('A.M');
    end;

    trigger OnAfterModify()
    begin
        LogTrigger('A.AM');
    end;

    trigger OnBeforeDelete()
    begin
        LogTrigger('A.BD');
        WriteStep();
    end;

    trigger OnDelete()
    begin
        LogTrigger('A.D');
    end;

    trigger OnAfterDelete()
    begin
        LogTrigger('A.AD');
    end;

    trigger OnBeforeRename()
    begin
        LogTrigger('A.BR');
        WriteStep();
    end;

    trigger OnRename()
    begin
        LogTrigger('A.R');
    end;

    trigger OnAfterRename()
    begin
        LogTrigger('A.AR');
    end;

    local procedure LogTrigger(TriggerName: Text)
    var
        Log: Codeunit "XA XSD Sub Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;

    // Writes Rec after the OnBefore trigger logged it (only while a test of the probe runs).
    local procedure WriteStep()
    var
        Log: Codeunit "XA XSD Sub Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Serial += 500;
    end;
}

codeunit 78368 "XA XSD Sub Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        Mode: Text;

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;

    procedure Count(): Integer
    begin
        exit(Lines.Count());
    end;

    procedure Line(Index: Integer): Text
    begin
        if Index > Lines.Count() then
            exit('<none>');
        exit(Lines.Get(Index));
    end;

    procedure Reset()
    begin
        Clear(Lines);
        Mode := '';
    end;

    procedure SetMode(NewMode: Text)
    begin
        Mode := NewMode;
    end;

    procedure GetMode(): Text
    begin
        exit(Mode);
    end;

    procedure Fmt(A: Text; B: Text; C: Text): Text
    begin
        exit(A + '/' + B + '/' + C);
    end;
}

codeunit 78369 "XA XSD Sub Subs"
{
    var
        Log: Codeunit "XA XSD Sub Log";

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnBeforeInsertEvent', '', false, false)]
    local procedure SubA_OnBeforeInsertEvent(var Rec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnAfterInsertEvent', '', false, false)]
    local procedure SubA_OnAfterInsertEvent(var Rec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.AIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnBeforeModifyEvent', '', false, false)]
    local procedure SubA_OnBeforeModifyEvent(var Rec: Record "XA XSD SubA"; var xRec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnAfterModifyEvent', '', false, false)]
    local procedure SubA_OnAfterModifyEvent(var Rec: Record "XA XSD SubA"; var xRec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.AME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure SubA_OnBeforeDeleteEvent(var Rec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BDE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnAfterDeleteEvent', '', false, false)]
    local procedure SubA_OnAfterDeleteEvent(var Rec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.ADE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnBeforeRenameEvent', '', false, false)]
    local procedure SubA_OnBeforeRenameEvent(var Rec: Record "XA XSD SubA"; var xRec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BRE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnAfterRenameEvent', '', false, false)]
    local procedure SubA_OnAfterRenameEvent(var Rec: Record "XA XSD SubA"; var xRec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.ARE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnBeforeValidateEvent', 'Name', false, false)]
    local procedure SubA_OnBeforeValidateEvent(var Rec: Record "XA XSD SubA"; var xRec: Record "XA XSD SubA"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnAfterValidateEvent', 'Name', false, false)]
    local procedure SubA_OnAfterValidateEvent(var Rec: Record "XA XSD SubA"; var xRec: Record "XA XSD SubA"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.AVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnBeforeInsertEvent', '', false, false)]
    local procedure SubAM_OnBeforeInsertEvent(var Rec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnAfterInsertEvent', '', false, false)]
    local procedure SubAM_OnAfterInsertEvent(var Rec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.AIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnBeforeModifyEvent', '', false, false)]
    local procedure SubAM_OnBeforeModifyEvent(var Rec: Record "XA XSD SubAM"; var xRec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnAfterModifyEvent', '', false, false)]
    local procedure SubAM_OnAfterModifyEvent(var Rec: Record "XA XSD SubAM"; var xRec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.AME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure SubAM_OnBeforeDeleteEvent(var Rec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BDE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnAfterDeleteEvent', '', false, false)]
    local procedure SubAM_OnAfterDeleteEvent(var Rec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.ADE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnBeforeRenameEvent', '', false, false)]
    local procedure SubAM_OnBeforeRenameEvent(var Rec: Record "XA XSD SubAM"; var xRec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BRE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnAfterRenameEvent', '', false, false)]
    local procedure SubAM_OnAfterRenameEvent(var Rec: Record "XA XSD SubAM"; var xRec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.ARE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnBeforeValidateEvent', 'Name', false, false)]
    local procedure SubAM_OnBeforeValidateEvent(var Rec: Record "XA XSD SubAM"; var xRec: Record "XA XSD SubAM"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnAfterValidateEvent', 'Name', false, false)]
    local procedure SubAM_OnAfterValidateEvent(var Rec: Record "XA XSD SubAM"; var xRec: Record "XA XSD SubAM"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.AVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnBeforeInsertEvent', '', false, false)]
    local procedure SubAB_OnBeforeInsertEvent(var Rec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnAfterInsertEvent', '', false, false)]
    local procedure SubAB_OnAfterInsertEvent(var Rec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.AIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnBeforeModifyEvent', '', false, false)]
    local procedure SubAB_OnBeforeModifyEvent(var Rec: Record "XA XSD SubAB"; var xRec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnAfterModifyEvent', '', false, false)]
    local procedure SubAB_OnAfterModifyEvent(var Rec: Record "XA XSD SubAB"; var xRec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.AME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure SubAB_OnBeforeDeleteEvent(var Rec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BDE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnAfterDeleteEvent', '', false, false)]
    local procedure SubAB_OnAfterDeleteEvent(var Rec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.ADE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnBeforeRenameEvent', '', false, false)]
    local procedure SubAB_OnBeforeRenameEvent(var Rec: Record "XA XSD SubAB"; var xRec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BRE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnAfterRenameEvent', '', false, false)]
    local procedure SubAB_OnAfterRenameEvent(var Rec: Record "XA XSD SubAB"; var xRec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.ARE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnBeforeValidateEvent', 'Name', false, false)]
    local procedure SubAB_OnBeforeValidateEvent(var Rec: Record "XA XSD SubAB"; var xRec: Record "XA XSD SubAB"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnAfterValidateEvent', 'Name', false, false)]
    local procedure SubAB_OnAfterValidateEvent(var Rec: Record "XA XSD SubAB"; var xRec: Record "XA XSD SubAB"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.AVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnBeforeInsertEvent', '', false, false)]
    local procedure SubABM_OnBeforeInsertEvent(var Rec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnAfterInsertEvent', '', false, false)]
    local procedure SubABM_OnAfterInsertEvent(var Rec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.AIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnBeforeModifyEvent', '', false, false)]
    local procedure SubABM_OnBeforeModifyEvent(var Rec: Record "XA XSD SubABM"; var xRec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnAfterModifyEvent', '', false, false)]
    local procedure SubABM_OnAfterModifyEvent(var Rec: Record "XA XSD SubABM"; var xRec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.AME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure SubABM_OnBeforeDeleteEvent(var Rec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BDE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnAfterDeleteEvent', '', false, false)]
    local procedure SubABM_OnAfterDeleteEvent(var Rec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.ADE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnBeforeRenameEvent', '', false, false)]
    local procedure SubABM_OnBeforeRenameEvent(var Rec: Record "XA XSD SubABM"; var xRec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BRE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnAfterRenameEvent', '', false, false)]
    local procedure SubABM_OnAfterRenameEvent(var Rec: Record "XA XSD SubABM"; var xRec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.ARE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnBeforeValidateEvent', 'Name', false, false)]
    local procedure SubABM_OnBeforeValidateEvent(var Rec: Record "XA XSD SubABM"; var xRec: Record "XA XSD SubABM"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.BVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
        Rec.Serial += 10000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnAfterValidateEvent', 'Name', false, false)]
    local procedure SubABM_OnAfterValidateEvent(var Rec: Record "XA XSD SubABM"; var xRec: Record "XA XSD SubABM"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SA.AVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
    end;
}
