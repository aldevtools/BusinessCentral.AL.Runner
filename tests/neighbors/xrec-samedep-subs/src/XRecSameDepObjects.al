// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-ext-object
// Scope: in-scope
// Main-app objects of the xRec probe on a table and its extension in the same dependency app (XRecSameDepTests.al,
// al-runner issue 6924): "LT XSD SameAM Ext" (78292) and "LT XSD SameABM Ext" (78293) extend XApp A's "XA XSD SameAM" and
// "XA XSD SameABM", which XApp A extends too (and XApp B, for SameABM). Same triggers and log as XApp A's extension
// (tests/al-language-xapp-a/XsdXaObjects.al); each OnBefore trigger adds 400 to Serial after it logged.

tableextension 78292 "LT XSD SameAM Ext" extends "XA XSD SameAM"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                LogTrigger('M.BV');
            end;

            trigger OnAfterValidate()
            begin
                LogTrigger('M.AV');
            end;
        }
    }

    trigger OnBeforeInsert()
    begin
        LogTrigger('M.BI');
        WriteStep();
    end;

    trigger OnInsert()
    begin
        LogTrigger('M.I');
    end;

    trigger OnAfterInsert()
    begin
        LogTrigger('M.AI');
    end;

    trigger OnBeforeModify()
    begin
        LogTrigger('M.BM');
        WriteStep();
    end;

    trigger OnModify()
    begin
        LogTrigger('M.M');
    end;

    trigger OnAfterModify()
    begin
        LogTrigger('M.AM');
    end;

    trigger OnBeforeDelete()
    begin
        LogTrigger('M.BD');
        WriteStep();
    end;

    trigger OnDelete()
    begin
        LogTrigger('M.D');
    end;

    trigger OnAfterDelete()
    begin
        LogTrigger('M.AD');
    end;

    trigger OnBeforeRename()
    begin
        LogTrigger('M.BR');
        WriteStep();
    end;

    trigger OnRename()
    begin
        LogTrigger('M.R');
    end;

    trigger OnAfterRename()
    begin
        LogTrigger('M.AR');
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
        Serial += 400;
    end;
}

tableextension 78293 "LT XSD SameABM Ext" extends "XA XSD SameABM"
{
    fields
    {
        modify(Name)
        {
            trigger OnBeforeValidate()
            begin
                LogTrigger('M.BV');
            end;

            trigger OnAfterValidate()
            begin
                LogTrigger('M.AV');
            end;
        }
    }

    trigger OnBeforeInsert()
    begin
        LogTrigger('M.BI');
        WriteStep();
    end;

    trigger OnInsert()
    begin
        LogTrigger('M.I');
    end;

    trigger OnAfterInsert()
    begin
        LogTrigger('M.AI');
    end;

    trigger OnBeforeModify()
    begin
        LogTrigger('M.BM');
        WriteStep();
    end;

    trigger OnModify()
    begin
        LogTrigger('M.M');
    end;

    trigger OnAfterModify()
    begin
        LogTrigger('M.AM');
    end;

    trigger OnBeforeDelete()
    begin
        LogTrigger('M.BD');
        WriteStep();
    end;

    trigger OnDelete()
    begin
        LogTrigger('M.D');
    end;

    trigger OnAfterDelete()
    begin
        LogTrigger('M.AD');
    end;

    trigger OnBeforeRename()
    begin
        LogTrigger('M.BR');
        WriteStep();
    end;

    trigger OnRename()
    begin
        LogTrigger('M.R');
    end;

    trigger OnAfterRename()
    begin
        LogTrigger('M.AR');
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
        Serial += 400;
    end;
}
