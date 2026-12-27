table 70110 "Watched UnlistedCall"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70130 "Open UnlistedCall"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70150 "Writes UnlistedCall"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched UnlistedCall", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched UnlistedCall"; RunTrigger: Boolean)
    var
        R: Record "Open UnlistedCall";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70170 "Inst UnlistedCall"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open UnlistedCall" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Watched: Record "Watched UnlistedCall";
        Ref: RecordRef;
        No: Integer;
    begin
        if Watched.IsEmpty() then;
        No := Database::"Watched UnlistedCall";
        Ref.Open(Database::"Watched UnlistedCall"); if Ref.IsTemporary() then;
    end;
}
