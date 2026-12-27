table 70114 "Watched FlowField"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70184 "Kind FlowField"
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

table 70134 "Open FlowField"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70154 "Writes FlowField"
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

codeunit 70174 "Inst FlowField"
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
        Watched: Record "Watched FlowField";
        Ref: RecordRef;
        No: Integer;
    begin
        if Watched.IsEmpty() then;
        No := Database::"Kind FlowField";
        Ref.Open(No);
        if Ref.FindFirst() then;
    end;
}
