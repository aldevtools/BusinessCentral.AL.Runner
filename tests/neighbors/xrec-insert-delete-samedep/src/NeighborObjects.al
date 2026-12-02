// The app under test's side of the neighbor shapes (deps/xsd-xapp-a/src/NeighborObjects.al).

tableextension 78295 "LT XSD Sub Ext" extends "XA XSD Sub"
{
    trigger OnInsert()
    var
        Log: Codeunit "XA XSD Log";
    begin
        Log.Add('M.I x=' + xRec.Name);
    end;
}

codeunit 78299 "LT XSD Sub Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"XA XSD Sub", 'OnAfterInsertEvent', '', false, false)]
    local procedure AfterInsert(var Rec: Record "XA XSD Sub")
    var
        Log: Codeunit "XA XSD Log";
    begin
        Log.Add('S.AI');
    end;
}

tableextension 78294 "LT XSD Ren Ext" extends "XA XSD Ren"
{
    trigger OnRename()
    var
        Log: Codeunit "XA XSD Log";
    begin
        Log.Add('M.R x=' + Format(xRec."Entry No."));
    end;
}

tableextension 78299 "LT XSD Part Ext" extends "XA XSD Part"
{
    trigger OnBeforeModify()
    var
        Log: Codeunit "XA XSD Log";
    begin
        Log.Add('M.BM');
    end;
}
