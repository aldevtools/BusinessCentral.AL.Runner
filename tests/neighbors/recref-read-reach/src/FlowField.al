table 70104 "Watched FlowField"
{
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("Open FlowField");
        }
    }
    keys { key(PK; Code) { } }
}

table 70124 "Open FlowField"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70144 "Writes FlowField"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched FlowField", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched FlowField"; RunTrigger: Boolean)
    var
        R: Record "Open FlowField";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70164 "Inst FlowField"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open FlowField" temporary;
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
        Ref.Open(Database::"Watched FlowField");
        if Ref.FindFirst() then;
    end;
}
