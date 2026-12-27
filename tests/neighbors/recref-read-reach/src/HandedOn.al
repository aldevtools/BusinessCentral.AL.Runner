table 70108 "Watched HandedOn"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70128 "Open HandedOn"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70148 "Writes HandedOn"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched HandedOn", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched HandedOn"; RunTrigger: Boolean)
    var
        R: Record "Open HandedOn";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70168 "Inst HandedOn"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open HandedOn" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Watched: Record "Watched HandedOn";
        Ref: RecordRef;
        No: Integer;
    begin
        if Watched.IsEmpty() then;
        No := Database::"Watched HandedOn";
        Ref.Open(Database::"Watched HandedOn"); Take(Ref);
    end;
    local procedure Take(var Ref: RecordRef)
    begin
    end;
}
