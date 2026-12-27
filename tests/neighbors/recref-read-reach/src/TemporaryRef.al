table 70106 "Watched TemporaryRef"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70126 "Open TemporaryRef"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70146 "Writes TemporaryRef"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched TemporaryRef", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched TemporaryRef"; RunTrigger: Boolean)
    var
        R: Record "Open TemporaryRef";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70166 "Inst TemporaryRef"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open TemporaryRef" temporary;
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
        Ref.Open(Database::"Watched TemporaryRef", true, CompanyName());
        if Ref.FindFirst() then;
    end;
}
