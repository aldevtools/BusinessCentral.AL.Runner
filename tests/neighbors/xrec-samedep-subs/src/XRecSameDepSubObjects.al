// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-ext-object
// Scope: in-scope
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-events-in-al
// Main-app objects of the xRec probe with subscribers of the table events (XRecSameDepSubTests.al, al-runner issue 6924):
// "LT XSD SubAM Ext" (78354) and "LT XSD SubABM Ext" (78355) extend XApp A's "XA XSD SubAM" and "XA XSD SubABM" (each OnBefore
// trigger adds 400 to Serial); "LT XSD Sub Subs" (78353) subscribes to the table events of every Sub table as XApp A's
// "XA XSD Sub Subs" does (tests/al-language-xapp-a/XsdXaSubObjects.al); each OnBefore subscriber adds 70000 to Rec.Serial
// after it logged.

tableextension 78354 "LT XSD SubAM Ext" extends "XA XSD SubAM"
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
        Serial += 400;
    end;
}

tableextension 78355 "LT XSD SubABM Ext" extends "XA XSD SubABM"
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
        Serial += 400;
    end;
}

codeunit 78353 "LT XSD Sub Subs"
{
    var
        Log: Codeunit "XA XSD Sub Log";

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnBeforeInsertEvent', '', false, false)]
    local procedure SubA_OnBeforeInsertEvent(var Rec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnAfterInsertEvent', '', false, false)]
    local procedure SubA_OnAfterInsertEvent(var Rec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.AIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnBeforeModifyEvent', '', false, false)]
    local procedure SubA_OnBeforeModifyEvent(var Rec: Record "XA XSD SubA"; var xRec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnAfterModifyEvent', '', false, false)]
    local procedure SubA_OnAfterModifyEvent(var Rec: Record "XA XSD SubA"; var xRec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.AME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure SubA_OnBeforeDeleteEvent(var Rec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BDE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnAfterDeleteEvent', '', false, false)]
    local procedure SubA_OnAfterDeleteEvent(var Rec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.ADE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnBeforeRenameEvent', '', false, false)]
    local procedure SubA_OnBeforeRenameEvent(var Rec: Record "XA XSD SubA"; var xRec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BRE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnAfterRenameEvent', '', false, false)]
    local procedure SubA_OnAfterRenameEvent(var Rec: Record "XA XSD SubA"; var xRec: Record "XA XSD SubA"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.ARE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnBeforeValidateEvent', 'Name', false, false)]
    local procedure SubA_OnBeforeValidateEvent(var Rec: Record "XA XSD SubA"; var xRec: Record "XA XSD SubA"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubA", 'OnAfterValidateEvent', 'Name', false, false)]
    local procedure SubA_OnAfterValidateEvent(var Rec: Record "XA XSD SubA"; var xRec: Record "XA XSD SubA"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.AVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnBeforeInsertEvent', '', false, false)]
    local procedure SubAM_OnBeforeInsertEvent(var Rec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnAfterInsertEvent', '', false, false)]
    local procedure SubAM_OnAfterInsertEvent(var Rec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.AIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnBeforeModifyEvent', '', false, false)]
    local procedure SubAM_OnBeforeModifyEvent(var Rec: Record "XA XSD SubAM"; var xRec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnAfterModifyEvent', '', false, false)]
    local procedure SubAM_OnAfterModifyEvent(var Rec: Record "XA XSD SubAM"; var xRec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.AME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure SubAM_OnBeforeDeleteEvent(var Rec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BDE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnAfterDeleteEvent', '', false, false)]
    local procedure SubAM_OnAfterDeleteEvent(var Rec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.ADE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnBeforeRenameEvent', '', false, false)]
    local procedure SubAM_OnBeforeRenameEvent(var Rec: Record "XA XSD SubAM"; var xRec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BRE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnAfterRenameEvent', '', false, false)]
    local procedure SubAM_OnAfterRenameEvent(var Rec: Record "XA XSD SubAM"; var xRec: Record "XA XSD SubAM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.ARE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnBeforeValidateEvent', 'Name', false, false)]
    local procedure SubAM_OnBeforeValidateEvent(var Rec: Record "XA XSD SubAM"; var xRec: Record "XA XSD SubAM"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAM", 'OnAfterValidateEvent', 'Name', false, false)]
    local procedure SubAM_OnAfterValidateEvent(var Rec: Record "XA XSD SubAM"; var xRec: Record "XA XSD SubAM"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.AVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnBeforeInsertEvent', '', false, false)]
    local procedure SubAB_OnBeforeInsertEvent(var Rec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnAfterInsertEvent', '', false, false)]
    local procedure SubAB_OnAfterInsertEvent(var Rec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.AIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnBeforeModifyEvent', '', false, false)]
    local procedure SubAB_OnBeforeModifyEvent(var Rec: Record "XA XSD SubAB"; var xRec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnAfterModifyEvent', '', false, false)]
    local procedure SubAB_OnAfterModifyEvent(var Rec: Record "XA XSD SubAB"; var xRec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.AME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure SubAB_OnBeforeDeleteEvent(var Rec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BDE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnAfterDeleteEvent', '', false, false)]
    local procedure SubAB_OnAfterDeleteEvent(var Rec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.ADE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnBeforeRenameEvent', '', false, false)]
    local procedure SubAB_OnBeforeRenameEvent(var Rec: Record "XA XSD SubAB"; var xRec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BRE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnAfterRenameEvent', '', false, false)]
    local procedure SubAB_OnAfterRenameEvent(var Rec: Record "XA XSD SubAB"; var xRec: Record "XA XSD SubAB"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.ARE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnBeforeValidateEvent', 'Name', false, false)]
    local procedure SubAB_OnBeforeValidateEvent(var Rec: Record "XA XSD SubAB"; var xRec: Record "XA XSD SubAB"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubAB", 'OnAfterValidateEvent', 'Name', false, false)]
    local procedure SubAB_OnAfterValidateEvent(var Rec: Record "XA XSD SubAB"; var xRec: Record "XA XSD SubAB"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.AVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnBeforeInsertEvent', '', false, false)]
    local procedure SubABM_OnBeforeInsertEvent(var Rec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnAfterInsertEvent', '', false, false)]
    local procedure SubABM_OnAfterInsertEvent(var Rec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.AIE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnBeforeModifyEvent', '', false, false)]
    local procedure SubABM_OnBeforeModifyEvent(var Rec: Record "XA XSD SubABM"; var xRec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnAfterModifyEvent', '', false, false)]
    local procedure SubABM_OnAfterModifyEvent(var Rec: Record "XA XSD SubABM"; var xRec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.AME r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure SubABM_OnBeforeDeleteEvent(var Rec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BDE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnAfterDeleteEvent', '', false, false)]
    local procedure SubABM_OnAfterDeleteEvent(var Rec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.ADE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnBeforeRenameEvent', '', false, false)]
    local procedure SubABM_OnBeforeRenameEvent(var Rec: Record "XA XSD SubABM"; var xRec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BRE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnAfterRenameEvent', '', false, false)]
    local procedure SubABM_OnAfterRenameEvent(var Rec: Record "XA XSD SubABM"; var xRec: Record "XA XSD SubABM"; RunTrigger: Boolean)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.ARE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' rt=' + Format(RunTrigger));
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnBeforeValidateEvent', 'Name', false, false)]
    local procedure SubABM_OnBeforeValidateEvent(var Rec: Record "XA XSD SubABM"; var xRec: Record "XA XSD SubABM"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.BVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
        Rec.Serial += 70000;
    end;

    [EventSubscriber(ObjectType::Table, Database::"XA XSD SubABM", 'OnAfterValidateEvent', 'Name', false, false)]
    local procedure SubABM_OnAfterValidateEvent(var Rec: Record "XA XSD SubABM"; var xRec: Record "XA XSD SubABM"; CurrFieldNo: Integer)
    begin
        if Log.GetMode() = '' then
            exit;
        Log.Add('SM.AVE r=' + Log.Fmt(Format(Rec."Entry No."), Format(Rec.Serial), Rec.Name) + ' rf=[' + Rec.GetFilters() + '] rk=' + Rec.CurrentKey() +
            ' x=' + Log.Fmt(Format(xRec."Entry No."), Format(xRec.Serial), xRec.Name) + ' xf=[' + xRec.GetFilters() + '] xk=' + xRec.CurrentKey() + ' xc=' + Format(xRec.Count()) +
            ' fn=' + Format(CurrFieldNo));
    end;
}
