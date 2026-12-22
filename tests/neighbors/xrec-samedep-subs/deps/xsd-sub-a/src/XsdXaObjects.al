// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-ext-object
// Scope: in-scope
// Objects of the xRec probe on a table and its extension in the same dependency app (main app tests XRecSameDepTests.al,
// al-runner issue 6924, the shape of a table and its extension in one ISV app with the tests in another app):
// - "XA XSD SameA", "XA XSD SameAM", "XA XSD SameAB", "XA XSD SameABM" (78344-78347): own tables. Each logs Rec and xRec
//   (fields, filters, key, Count) in OnInsert, OnModify, OnDelete, OnRename and in the OnValidate of field Name.
// - "XA XSD <table> Ext" (78348-78351): this app's extension of each table. It declares OnBefore/On/OnAfter Insert, Modify,
//   Delete and Rename and OnBeforeValidate/OnAfterValidate of Name; each OnBefore trigger adds 500 to Serial after it logged.
//   The other extensions: "XB XSD SameAB Ext" and "XB XSD SameABM Ext" in XApp B (78296, 78297; + 100), "LT XSD SameAM Ext"
//   and "LT XSD SameABM Ext" in the main app (78292, 78293; + 400). Their object ids are lower than this app's on purpose.
// - "XA XSD Log" (78352), SingleInstance: the log, used only by "LT XSD Same Tests". Nothing logs or writes while its mode is
//   empty.
// No subscriber subscribes to these tables' events (the tables with subscribers are in XsdXaSubObjects.al).

table 78344 "XA XSD SameA"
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
        Log: Codeunit "XA XSD Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;
}

table 78345 "XA XSD SameAM"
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
        Log: Codeunit "XA XSD Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;
}

table 78346 "XA XSD SameAB"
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
        Log: Codeunit "XA XSD Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;
}

table 78347 "XA XSD SameABM"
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
        Log: Codeunit "XA XSD Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;
}

tableextension 78348 "XA XSD SameA Ext" extends "XA XSD SameA"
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
        Log: Codeunit "XA XSD Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;

    // Writes Rec after the OnBefore trigger logged it (only while a test of the probe runs).
    local procedure WriteStep()
    var
        Log: Codeunit "XA XSD Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Serial += 500;
    end;
}

tableextension 78349 "XA XSD SameAM Ext" extends "XA XSD SameAM"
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
        Log: Codeunit "XA XSD Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;

    // Writes Rec after the OnBefore trigger logged it (only while a test of the probe runs).
    local procedure WriteStep()
    var
        Log: Codeunit "XA XSD Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Serial += 500;
    end;
}

tableextension 78350 "XA XSD SameAB Ext" extends "XA XSD SameAB"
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
        Log: Codeunit "XA XSD Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;

    // Writes Rec after the OnBefore trigger logged it (only while a test of the probe runs).
    local procedure WriteStep()
    var
        Log: Codeunit "XA XSD Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Serial += 500;
    end;
}

tableextension 78351 "XA XSD SameABM Ext" extends "XA XSD SameABM"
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
        Log: Codeunit "XA XSD Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add(TriggerName + ' r=' + Log.Fmt(Format("Entry No."), Format(Serial), Name) + ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) +
            ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()));
    end;

    // Writes Rec after the OnBefore trigger logged it (only while a test of the probe runs).
    local procedure WriteStep()
    var
        Log: Codeunit "XA XSD Log";
    begin
        if Log.GetMode() = '' then
            exit;
        Serial += 500;
    end;
}

codeunit 78352 "XA XSD Log"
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
