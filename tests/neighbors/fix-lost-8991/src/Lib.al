table 50000 "NB VW Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Category; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } key(ByCategory; Category) { } }
}

table 50001 "NB VW Other"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Category; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 50002 "NB VW Lib"
{
    procedure Initialize()
    var
        Row: Record "NB VW Row";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Category := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Category := 2;
        Row.Insert();
    end;

    procedure Touch(var Ref: RecordRef)
    begin
        if Ref.FindSet() then;
    end;

    procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('Got %1, BC gives %2.', Got, Want);
    end;
}
