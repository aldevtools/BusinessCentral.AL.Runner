table 70100 "Watched ReadsRunTimeNumber"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70120 "Open ReadsRunTimeNumber"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70140 "Writes ReadsRunTimeNumber"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched ReadsRunTimeNumber", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched ReadsRunTimeNumber"; RunTrigger: Boolean)
    var
        R: Record "Open ReadsRunTimeNumber";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70160 "Inst ReadsRunTimeNumber"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open ReadsRunTimeNumber" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Watched: Record "Watched ReadsRunTimeNumber";
        Ref: RecordRef;
        No: Integer; F: FieldRef;
    begin
        if Watched.IsEmpty() then;
        No := Database::"Watched ReadsRunTimeNumber";
        Ref.Open(No); Ref.ChangeCompany(CompanyName()); F := Ref.Field(1); F.SetFilter('<>%1', 'A'); if Ref.FindFirst() then; if Ref.IsEmpty() then; Ref.Close(); Ref.Open(No, false, CompanyName()); if Ref.Find('-') then;
    end;
}
