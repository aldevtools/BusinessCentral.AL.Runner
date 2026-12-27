table 70109 "Watched InVariant"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70129 "Open InVariant"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70149 "Writes InVariant"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched InVariant", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched InVariant"; RunTrigger: Boolean)
    var
        R: Record "Open InVariant";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70169 "Inst InVariant"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open InVariant" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Watched: Record "Watched InVariant";
        Ref: RecordRef;
        No: Integer; V: Variant;
    begin
        if Watched.IsEmpty() then;
        No := Database::"Watched InVariant";
        Ref.Open(Database::"Watched InVariant"); V := Ref;
    end;
}
