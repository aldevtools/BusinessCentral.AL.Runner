table 70101 "Watched ReadsStaticNumber"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70121 "Open ReadsStaticNumber"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70141 "Writes ReadsStaticNumber"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched ReadsStaticNumber", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched ReadsStaticNumber"; RunTrigger: Boolean)
    var
        R: Record "Open ReadsStaticNumber";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70161 "Inst ReadsStaticNumber"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open ReadsStaticNumber" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Watched: Record "Watched ReadsStaticNumber";
        Ref: RecordRef;
        No: Integer;
    begin
        if Watched.IsEmpty() then;
        No := Database::"Watched ReadsStaticNumber";
        Ref.Open(Database::"Watched ReadsStaticNumber"); if Ref.IsEmpty() then;
    end;
}
