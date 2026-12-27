table 70138 "Open PlatformTable"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70158 "Writes PlatformTable"
{
    [EventSubscriber(ObjectType::Table, Database::"Record Link", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(RunTrigger: Boolean)
    var
        R: Record "Open PlatformTable";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70178 "Inst PlatformTable"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open PlatformTable" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Rows: Record "Record Link";
        Ref: RecordRef;
    begin
        if Rows.IsEmpty() then;
        Ref.Open(Database::"Record Link"); if Ref.IsEmpty() then;
    end;
}
