table 70115 "Watched FlowFieldCalcField"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

table 70185 "Kind FlowFieldCalcField"
{
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("Open FlowFieldCalcField");
        }
    }
    keys { key(PK; Code) { } }
}

table 70135 "Open FlowFieldCalcField"
{
    fields { field(1; Code; Code[20]) { } }
    keys { key(PK; Code) { } }
}

codeunit 70155 "Writes FlowFieldCalcField"
{
    [EventSubscriber(ObjectType::Table, Database::"Watched FlowFieldCalcField", 'OnAfterInsertEvent', '', false, false)]
    local procedure Inserted(var Rec: Record "Watched FlowFieldCalcField"; RunTrigger: Boolean)
    var
        R: Record "Open FlowFieldCalcField";
    begin
        R.Code := 'B';
        if R.Insert() then;
    end;
}

codeunit 70175 "Inst FlowFieldCalcField"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        T: Record "Open FlowFieldCalcField" temporary;
    begin
        T.FilterGroup(1);
        T.SetRange(Code, 'A');
        T.FilterGroup(0);
        After();
    end;

    local procedure After()
    var
        Watched: Record "Watched FlowFieldCalcField";
        Ref: RecordRef;
        Fld: FieldRef;
        No: Integer;
    begin
        if Watched.IsEmpty() then;
        No := Database::"Kind FlowFieldCalcField";
        Ref.Open(No);
        if Ref.FindFirst() then;
        Fld := Ref.Field(2);
        Fld.CalcField();
    end;
}
