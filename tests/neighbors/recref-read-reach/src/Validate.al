table 70107 "Watched Validate"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70127 "Open Validate"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70147 "Writes Validate"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched Validate", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched Validate"; RunTrigger: Boolean)
    var
        R: Record "Open Validate";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70167 "Inst Validate"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open Validate" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Watched: Record "Watched Validate";
        Ref: RecordRef;
        No: Integer; F: FieldRef;
    begin
        if Watched.IsEmpty() then;
        No := Database::"Watched Validate";
        Ref.Open(Database::"Watched Validate"); F := Ref.Field(1); F.Validate('C');
    end;
}
