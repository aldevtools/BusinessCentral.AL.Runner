table 70104 "Watched Delete"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70124 "Open Delete"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70144 "Writes Delete"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched Delete", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched Delete"; RunTrigger: Boolean)
    var
        R: Record "Open Delete";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70164 "Inst Delete"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open Delete" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Watched: Record "Watched Delete";
        Ref: RecordRef;
        No: Integer;
    begin
        if Watched.IsEmpty() then;
        No := Database::"Watched Delete";
        Ref.Open(Database::"Watched Delete"); if Ref.FindFirst() then Ref.Delete();
    end;
}
