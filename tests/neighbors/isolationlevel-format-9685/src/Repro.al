// The reporter's repro of al-runner issue 9685, unchanged.
table 51000 "Iso Row"
{
    fields
    {
        field(1; "Key"; Integer) { }
    }
    keys { key(PK; "Key") { Clustered = true; } }
}

codeunit 51001 "Iso Format"
{
    Subtype = Test;

    [Test]
    procedure Cell()
    var
        Row: Record "Iso Row";
    begin
        Row.ReadIsolation := IsolationLevel::ReadUncommitted;
        Error('V:[%1]', Format(Row.ReadIsolation, 0, 9));
    end;
}
