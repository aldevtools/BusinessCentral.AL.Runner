// A single instance keeps a value of a Moved-table pair from codeunit to codeunit (flags.txt).
table 50600 "MTM Row"
{
    DataClassification = SystemMetadata;
    ObsoleteState = Moved;
    ObsoleteReason = 'Moved to the live app';
    ObsoleteTag = '1.0';
    MovedTo = '0b6f2a71-5c3d-4e18-9a47-1f7d3c5e9b02';
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
// One session for all codeunits, so a single instance lasts from codeunit to codeunit.
codeunit 50656 "MTM Single"
{
    SingleInstance = true;

    var
        Kept: Text;

    procedure Keep(Value: Text)
    begin
        Kept := Value;
    end;

    procedure Get(): Text
    begin
        exit(Kept);
    end;
}
codeunit 50657 "MTM Single Writer"
{
    Subtype = Test;

    [Test]
    procedure Single_KeepsAValueOfTheMarkedRow()
    var
        Obj: Record AllObj;
        Single: Codeunit "MTM Single";
    begin
        Obj.Get(Obj."Object Type"::Table, 50600);
        Single.Keep(Obj."Object Name");
    end;
}
codeunit 50658 "MTM Single Not Used"
{
    Subtype = Test;

    [Test]
    procedure Single_CodeunitThatDoesNotUseIt()
    begin
    end;
}
codeunit 50659 "MTM Single Reader"
{
    Subtype = Test;

    [Test]
    procedure Single_BeforeTheFirstUse()
    begin
    end;

    [Test]
    procedure Single_LaterCodeunitUsesTheValue()
    var
        Single: Codeunit "MTM Single";
    begin
        if Single.Get() <> 'MTM Row' then
            Error('kept %1', Single.Get());
    end;
}
