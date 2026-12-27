table 70131 "Open VirtualTable"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70151 "Writes VirtualTable"
{
    [EventSubscriber(ObjectType::Table, Database::Integer, 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(RunTrigger: Boolean)
    var
        R: Record "Open VirtualTable";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70171 "Inst VirtualTable"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open VirtualTable" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Rows: Record Integer;
        Ref: RecordRef;
    begin
        if Rows.IsEmpty() then;
        Ref.Open(Database::Integer); if Ref.IsEmpty() then;
    end;
}
