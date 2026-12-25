// Install code that reads a Moved-table pair: a test that reads or writes a table it wrote carries the mark, every other
// test does not (on main the whole program is marked). Under --strict-order see differences.tsv.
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

// Reads of the row install code wrote that make no record of its table in the test.
query 50604 "MTM Plain Query"
{
    elements { dataitem(Plain; "MTM Plain") { column(Id; Id) { } } }
}
table 50605 "MTM Holder"
{
    fields { field(1; Id; Integer) { } field(2; "Plain Id"; Integer) { TableRelation = "MTM Plain"; } }
    keys { key(PK; Id) { Clustered = true; } }
}
page 50606 "MTM Holder Card"
{
    PageType = Card;
    SourceTable = "MTM Holder";
    layout { area(Content) { field("Plain Id"; Rec."Plain Id") { ApplicationArea = All; } } }
}
codeunit 50653 "MTM Install Query"
{
    Subtype = Test;

    [Test]
    procedure Install_QueryReadsWhatInstallDerived()
    var
        Q: Query "MTM Plain Query";
    begin
        Q.Open();
        Q.Read();
        if Q.Id <> 1 then
            Error('id %1', Q.Id);
    end;
}
codeunit 50654 "MTM Install Relation"
{
    Subtype = Test;

    [Test]
    procedure Install_RelationCheckFindsWhatInstallDerived()
    var
        Holder: Record "MTM Holder";
    begin
        Holder.Validate("Plain Id", 1);
    end;
}
codeunit 50655 "MTM Install Page"
{
    Subtype = Test;

    [Test]
    procedure Install_PageEntryFindsWhatInstallDerived()
    var
        Card: TestPage "MTM Holder Card";
    begin
        Card.OpenNew();
        Card."Plain Id".SetValue(1);
    end;
}

// flags.txt: one session for all codeunits, so a single instance lasts from codeunit to codeunit.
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
