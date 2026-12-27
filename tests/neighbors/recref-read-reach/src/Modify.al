table 70103 "Watched Modify"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70123 "Open Modify"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70143 "Writes Modify"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched Modify", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched Modify"; RunTrigger: Boolean)
    var
        R: Record "Open Modify";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70163 "Inst Modify"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open Modify" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Watched: Record "Watched Modify";
        Ref: RecordRef;
        No: Integer;
    begin
        if Watched.IsEmpty() then;
        No := Database::"Watched Modify";
        Ref.Open(Database::"Watched Modify"); if Ref.FindFirst() then Ref.Modify();
    end;
}
