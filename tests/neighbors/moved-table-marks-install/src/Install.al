// Install code that reads a Moved-table pair: what it wrote carries the mark to every test of the run (on main the whole
// program is marked). An app of its own, so that the install mark does not reach the clean rows of moved-table-marks.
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
table 50602 "MTM Plain"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
// No install code writes this table.
table 50603 "MTM Unwritten"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 50650 "MTM Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Row: Record "MTM Row";
        Plain: Record "MTM Plain";
    begin
        Plain.Id := 1 + Row.Count();
        Plain.Insert();
    end;
}

codeunit 50651 "MTM Install Reads"
{
    Subtype = Test;

    [Test]
    procedure Install_TestReadsWhatInstallDerived()
    var
        Plain: Record "MTM Plain";
    begin
        if not Plain.Get(1) then
            Error('no row');
    end;
}

codeunit 50652 "MTM Install Clean"
{
    Subtype = Test;

    [Test]
    procedure Install_TestOfATableInstallDidNotWrite()
    var
        Unwritten: Record "MTM Unwritten";
    begin
        if not Unwritten.IsEmpty() then
            Error('rows');
    end;
}
