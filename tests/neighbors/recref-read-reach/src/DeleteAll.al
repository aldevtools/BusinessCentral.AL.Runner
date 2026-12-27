table 70106 "Watched DeleteAll"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70126 "Open DeleteAll"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70146 "Writes DeleteAll"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched DeleteAll", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched DeleteAll"; RunTrigger: Boolean)
    var
        R: Record "Open DeleteAll";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70166 "Inst DeleteAll"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open DeleteAll" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Watched: Record "Watched DeleteAll";
        Ref: RecordRef;
        No: Integer;
    begin
        if Watched.IsEmpty() then;
        No := Database::"Watched DeleteAll";
        Ref.Open(Database::"Watched DeleteAll"); Ref.DeleteAll();
    end;
}
