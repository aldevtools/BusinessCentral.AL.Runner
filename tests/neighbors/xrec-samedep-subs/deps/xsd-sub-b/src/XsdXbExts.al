// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-ext-object
// Scope: in-scope
// XApp B's extensions of the xRec probe on a table and its extension in the same dependency app (main app tests
// XRecSameDepTests.al, al-runner issue 6924): "XB XSD SameAB Ext" (78296) and "XB XSD SameABM Ext" (78297) extend XApp A's
// "XA XSD SameAB" and "XA XSD SameABM", which XApp A extends too. Same triggers and log as XApp A's extension (XsdXaObjects.al);
// each OnBefore trigger adds 100 to Serial after it logged.

tableextension 78296 "XB XSD SameAB Ext" extends "XA XSD SameAB"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                LogTrigger('B.BV');
            end;

            trigger OnAfterValidate()
            begin
                LogTrigger('B.AV');
            end;
        }
    }

    trigger OnBeforeInsert()
    begin
        LogTrigger('B.BI');
        WriteStep();
    end;

    trigger OnInsert()
    begin
        LogTrigger('B.I');
    end;

    trigger OnAfterInsert()
    begin
        LogTrigger('B.AI');
    end;

    trigger OnBeforeModify()
    begin
        LogTrigger('B.BM');
        WriteStep();
    end;

    trigger OnModify()
    begin
        LogTrigger('B.M');
    end;

    trigger OnAfterModify()
    begin
        LogTrigger('B.AM');
    end;

    trigger OnBeforeDelete()
    begin
        LogTrigger('B.BD');
        WriteStep();
    end;

    trigger OnDelete()
    begin
        LogTrigger('B.D');
    end;

    trigger OnAfterDelete()
    begin
        LogTrigger('B.AD');
    end;

    trigger OnBeforeRename()
    begin
        LogTrigger('B.BR');
        WriteStep();
    end;

    trigger OnRename()
    begin
        LogTrigger('B.R');
    end;

    trigger OnAfterRename()
    begin
        LogTrigger('B.AR');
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
        Serial += 100;
    end;
}

tableextension 78297 "XB XSD SameABM Ext" extends "XA XSD SameABM"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                LogTrigger('B.BV');
            end;

            trigger OnAfterValidate()
            begin
                LogTrigger('B.AV');
            end;
        }
    }

    trigger OnBeforeInsert()
    begin
        LogTrigger('B.BI');
        WriteStep();
    end;

    trigger OnInsert()
    begin
        LogTrigger('B.I');
    end;

    trigger OnAfterInsert()
    begin
        LogTrigger('B.AI');
    end;

    trigger OnBeforeModify()
    begin
        LogTrigger('B.BM');
        WriteStep();
    end;

    trigger OnModify()
    begin
        LogTrigger('B.M');
    end;

    trigger OnAfterModify()
    begin
        LogTrigger('B.AM');
    end;

    trigger OnBeforeDelete()
    begin
        LogTrigger('B.BD');
        WriteStep();
    end;

    trigger OnDelete()
    begin
        LogTrigger('B.D');
    end;

    trigger OnAfterDelete()
    begin
        LogTrigger('B.AD');
    end;

    trigger OnBeforeRename()
    begin
        LogTrigger('B.BR');
        WriteStep();
    end;

    trigger OnRename()
    begin
        LogTrigger('B.R');
    end;

    trigger OnAfterRename()
    begin
        LogTrigger('B.AR');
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
        Serial += 100;
    end;
}
