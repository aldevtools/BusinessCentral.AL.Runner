// Objects of XApp B of the neighbor app of runner issue 6924: the table extensions that read xRec in their triggers.
tableextension 52310 "XB NXH Line Ext" extends "XA NXH Line"
{
    trigger OnInsert()
    var
        Inner: Record "XA NXH Line";
    begin
        LogTrigger('I');
        // Same-table nesting: an Insert(true) of another variable of the table inside the extension's OnInsert.
        if Description in ['NEST', 'QNEST'] then
            InsertInner();
    end;

    trigger OnAfterInsert()
    var
        Reader: Codeunit "XB NXH Reader";
    begin
        LogTrigger('AI');
        // A statement on the handle the insert runs on: the row exists in OnAfterInsert, the nested Delete(true) takes Rec by var.
        if Description = 'SELFDEL' then
            Reader.DeleteIt(Rec);
    end;

    trigger OnDelete()
    begin
        LogTrigger('D');
        if Description = 'QNESTD' then
            InsertInner();
    end;

    trigger OnModify()
    begin
        LogTrigger('M');
        if Description = 'QNESTM' then
            InsertInner();
    end;

    trigger OnRename()
    begin
        LogTrigger('R');
        if Description = 'QNESTR' then
            InsertInner();
    end;

    // The nested statement: an Insert(true) of another row of the table through a local variable, inside a trigger.
    local procedure InsertInner()
    var
        Inner: Record "XA NXH Line";
    begin
        Inner.Init();
        Inner."Entry No." := "Entry No." + 1000;
        Inner.Description := 'INNER';
        Inner.Insert(true);
    end;

    // An outer statement whose Description starts with Q reads no xRec itself: only the nested statement's triggers log.
    local procedure LogTrigger(Tag: Text)
    var
        Log: Codeunit "XA NXH Log";
        Reader: Codeunit "XB NXH Reader";
    begin
        if CopyStr(Description, 1, 1) = 'Q' then
            exit;
        Log.Add(Tag, Reader.Fmt(Rec), Reader.Fmt(xRec), Reader.ByValueLine(xRec));
    end;
}

tableextension 52311 "XB NXH Other Ext" extends "XA NXH Other"
{
    trigger OnInsert()
    begin
        LogTrigger('I');
    end;

    trigger OnDelete()
    begin
        LogTrigger('D');
    end;

    trigger OnModify()
    begin
        LogTrigger('M');
    end;

    trigger OnRename()
    begin
        LogTrigger('R');
    end;

    local procedure LogTrigger(Tag: Text)
    var
        Log: Codeunit "XA NXH Log";
        Reader: Codeunit "XB NXH Reader";
    begin
        Log.Add(Tag, Reader.TextOther(Rec), Reader.TextOther(xRec), Reader.ByValueOther(xRec));
    end;
}

codeunit 52312 "XB NXH Reader"
{
    procedure Fmt(L: Record "XA NXH Line"): Text
    begin
        exit(Format(L."Entry No.") + '|' + L.Kind + '|' + L.Description + '|' + L.Extra);
    end;

    procedure ByValueLine(XRecByValue: Record "XA NXH Line"): Text
    begin
        exit(Fmt(XRecByValue));
    end;

    procedure TextOther(O: Record "XA NXH Other"): Text
    begin
        exit(Format(O."Entry No.") + '|' + O.Description);
    end;

    procedure ByValueOther(XRecByValue: Record "XA NXH Other"): Text
    begin
        exit(TextOther(XRecByValue));
    end;

    procedure DeleteIt(var L: Record "XA NXH Line")
    begin
        L.Delete(true);
    end;
}
