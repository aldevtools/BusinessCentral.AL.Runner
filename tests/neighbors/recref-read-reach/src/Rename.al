table 70105 "Watched Rename"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70125 "Open Rename"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70145 "Writes Rename"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched Rename", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched Rename"; RunTrigger: Boolean)
    var
        R: Record "Open Rename";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70165 "Inst Rename"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open Rename" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Watched: Record "Watched Rename";
        Ref: RecordRef;
        No: Integer;
    begin
        if Watched.IsEmpty() then;
        No := Database::"Watched Rename";
        Ref.Open(Database::"Watched Rename"); if Ref.FindFirst() then Ref.Rename('C');
    end;
}
