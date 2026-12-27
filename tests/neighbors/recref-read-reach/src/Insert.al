table 70102 "Watched Insert"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70122 "Open Insert"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70142 "Writes Insert"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched Insert", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched Insert"; RunTrigger: Boolean)
    var
        R: Record "Open Insert";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70162 "Inst Insert"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open Insert" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Watched: Record "Watched Insert";
        Ref: RecordRef;
        No: Integer;
    begin
        if Watched.IsEmpty() then;
        No := Database::"Watched Insert";
        Ref.Open(Database::"Watched Insert"); Ref.Insert();
    end;
}
