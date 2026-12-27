table 70113 "Watched TableExtension"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

tableextension 70180 "Ext TableExtension" extends "Watched TableExtension"
{
    fields { field(70100; Extra; Code[10]) { } }
}

table 70133 "Open TableExtension"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70153 "Writes TableExtension"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched TableExtension", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched TableExtension"; RunTrigger: Boolean)
    var
        R: Record "Open TableExtension";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70173 "Inst TableExtension"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open TableExtension" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"Watched TableExtension");
        if Ref.FindFirst() then;
    end;
}
