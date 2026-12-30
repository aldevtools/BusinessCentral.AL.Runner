table 50101 "TR Before"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}
table 50102 "TR After"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}
table 50103 "TR Static"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}
table 50105 "TR MediaSet"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pics; MediaSet) { }
    }
    keys { key(PK; Id) { } }
}
table 50106 "TR Media"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
    }
    keys { key(PK; Id) { } }
}
table 50107 "TR Flow"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("TR Before");
        }
    }
    keys { key(PK; Id) { } }
}
table 50108 "TR MediaSub"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
    }
    keys { key(PK; Id) { } }
}
table 50109 "TR FlowSub"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("TR Before");
        }
    }
    keys { key(PK; Id) { } }
}
table 50110 "TR MediaFlow"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Pic; Media) { }
        field(3; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("TR Before");
        }
    }
    keys { key(PK; Id) { } }
}
table 50111 "TR Plain"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { } }
}
codeunit 50101 "TR Sub Before"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"TR Before", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure S(var Rec: Record "TR Before")
    begin
    end;
}
codeunit 50102 "TR Sub After"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"TR After", 'OnAfterDeleteEvent', '', false, false)]
    local procedure S(var Rec: Record "TR After")
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"TR MediaSub", 'OnAfterDeleteEvent', '', false, false)]
    local procedure M(var Rec: Record "TR MediaSub")
    begin
    end;
}
codeunit 50103 "TR Sub Static"
{
    [EventSubscriber(ObjectType::Table, Database::"TR Static", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure S(var Rec: Record "TR Static")
    begin
    end;

    [EventSubscriber(ObjectType::Table, Database::"TR FlowSub", 'OnAfterDeleteEvent', '', false, false)]
    local procedure F(var Rec: Record "TR FlowSub")
    begin
    end;
}
