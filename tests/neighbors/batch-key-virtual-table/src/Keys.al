table 50100 "KP A"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; A; Code[10]) { }
        field(3; B; Code[10]) { }
        field(4; Amt; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.") { }
        key(K2; A, B) { }
        key(K3; B) { Enabled = false; }
        key(K4; A) { Clustered = false; }
        key(K5; B, A) { SQLIndex = A, B; }
        key(K6; A, Amt) { MaintainSQLIndex = false; }
        key(K7; B, Amt) { MaintainSQLIndex = true; }
        key(K8; Amt) { SumIndexFields = Amt; }
        key(K9; Amt, A) { SumIndexFields = Amt; MaintainSIFTIndex = false; }
        key(K10; Amt, B) { Enabled = false; MaintainSQLIndex = true; }
        key(K11; B, "Entry No.") { Unique = true; }
        key(K12; A, "Entry No.") { ObsoleteState = Pending; ObsoleteReason = 'x'; }
        key(K13; Amt, "Entry No.") { Enabled = false; SQLIndex = "Entry No."; MaintainSQLIndex = false; }
        key(K14; B, A, Amt) { SQLIndex = Amt, B; }
        key(K15; A, B, Amt) { Enabled = false; SumIndexFields = Amt; }
        key(K16; A, B, "Entry No.") { Enabled = false; Clustered = false; Unique = true; }
        key(K17; B, "Entry No.", A) { SumIndexFields = Amt; MaintainSQLIndex = false; }
    }
}

table 50101 "KP T"
{
    DataClassification = CustomerContent;
    TableType = Temporary;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; A; Code[10]) { }
        field(3; B; Code[10]) { }
        field(4; Amt; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.") { }
        key(K2; A, B) { }
        key(K3; B) { Enabled = false; }
        key(K4; A) { Clustered = false; }
        key(K5; B, A) { SQLIndex = A, B; }
        key(K6; A, Amt) { MaintainSQLIndex = false; }
        key(K7; B, Amt) { MaintainSQLIndex = true; }
        key(K8; Amt) { SumIndexFields = Amt; }
        key(K9; Amt, A) { SumIndexFields = Amt; MaintainSIFTIndex = false; }
        key(K10; Amt, B) { Enabled = false; MaintainSQLIndex = true; }
        key(K11; B, "Entry No.") { Unique = true; }
        key(K12; A, "Entry No.") { ObsoleteState = Pending; ObsoleteReason = 'x'; }
        key(K13; Amt, "Entry No.") { Enabled = false; SQLIndex = "Entry No."; MaintainSQLIndex = false; }
        key(K14; B, A, Amt) { SQLIndex = Amt, B; }
        key(K15; A, B, Amt) { Enabled = false; SumIndexFields = Amt; }
        key(K16; A, B, "Entry No.") { Enabled = false; Clustered = false; Unique = true; }
        key(K17; B, "Entry No.", A) { SumIndexFields = Amt; MaintainSQLIndex = false; }
    }
}

table 50102 "KP B"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; A; Code[10]) { }
        field(3; B; Code[10]) { }
        field(4; Amt; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = false; }
        key(K2; A) { Clustered = true; }
        key(K3; B) { Enabled = false; }
    }
}

table 50103 "KP C"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; A; Code[10]) { }
        field(3; B; Code[10]) { }
        field(4; Amt; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(K2; A) { Clustered = false; }
    }
}

table 50104 "KP D"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; A; Code[10]) { }
        field(3; B; Code[10]) { }
        field(4; Amt; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.") { }
        key(K2; A) { Clustered = true; }
    }
}

table 50105 "KP E"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; A; Code[10]) { }
        field(3; B; Code[10]) { }
        field(4; Amt; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = false; }
        key(K2; A) { }
    }
}

table 50106 "KP F"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; A; Code[10]) { }
        field(3; B; Code[10]) { }
        field(4; Amt; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.", A) { SQLIndex = A, "Entry No."; }
        key(K2; B) { }
    }
}

table 50107 "KP H"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; A; Code[10]) { }
        field(3; B; Code[10]) { }
        field(4; Amt; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.") { }
        key(H2; A, B) { Enabled = false; SQLIndex = B, A; }
        key(H3; B, A) { SQLIndex = A; MaintainSQLIndex = false; }
        key(H4; A) { Enabled = false; Clustered = true; }
        key(H5; B) { SQLIndex = B; MaintainSQLIndex = true; }
        key(H6; Amt) { Enabled = true; }
    }
}

table 50108 "KP I"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; A; Code[10]) { }
        field(3; B; Code[10]) { }
        field(4; Amt; Decimal) { }
    }
}

table 50109 "KP J"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; A; Code[10]) { }
        field(3; B; Code[10]) { }
        field(4; Amt; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.") { }
        key(J2; A) { ObsoleteState = Removed; ObsoleteReason = 'r'; }
        key(J3; B) { ObsoleteState = Removed; ObsoleteReason = 'r'; MaintainSQLIndex = false; SQLIndex = B; }
        key(J4; Amt) { ObsoleteState = Removed; ObsoleteReason = 'r'; Enabled = false; }
        key(J5; A, B) { ObsoleteState = Removed; ObsoleteReason = 'r'; Clustered = true; }
        key(J6; B, A) { ObsoleteState = Removed; ObsoleteReason = 'r'; SQLIndex = A, B; SumIndexFields = Amt; }
        key(J7; A, Amt) { }
    }
}

table 50110 "KP U"
{
    DataClassification = CustomerContent;
    TableType = Temporary;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; A; Code[10]) { }
        field(3; B; Code[10]) { }
        field(4; Amt; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = false; }
        key(K2; A) { Clustered = true; }
    }
}

table 50112 "KP K"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; A; Code[10]) { }
        field(3; B; Code[10]) { }
        field(4; Amt; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = false; }
        key(K2; A) { Enabled = false; Clustered = true; }
    }
}

table 50111 "KP V"
{
    DataClassification = CustomerContent;
    TableType = Temporary;

    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; A; Code[10]) { }
        field(3; B; Code[10]) { }
        field(4; Amt; Decimal) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(K2; A) { }
    }
}

tableextension 50100 "KP D Ext" extends "KP D"
{
    keys
    {
        key(X1; B) { }
        key(X2; Amt) { Enabled = false; }
        key(X3; A, B) { MaintainSQLIndex = false; }
        key(X4; B, A) { SQLIndex = A, B; }
    }
}

codeunit 50100 "KP Rows"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit "KP Assert";

    // Key|SumIndexFields|SQLIndex|Enabled|MaintainSQLIndex|MaintainSIFTIndex|Clustered|ObsoleteState
    local procedure Row(TableNo: Integer; KeyNo: Integer): Text
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(TableNo, KeyNo);
        exit(StrSubstNo('%1|%2|%3|%4|%5|%6|%7|%8',
            KeyRow."Key", KeyRow.SumIndexFields, KeyRow.SQLIndex, Format(KeyRow.Enabled, 0, 9),
            Format(KeyRow.MaintainSQLIndex, 0, 9), Format(KeyRow.MaintainSIFTIndex, 0, 9),
            Format(KeyRow.Clustered, 0, 9), Format(KeyRow.ObsoleteState, 0, 9)));
    end;

    local procedure RowCount(TableNo: Integer): Integer
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, TableNo);
        exit(KeyRow.Count());
    end;

    [Test]
    procedure Ordinary_RowCount()
    begin
        Assert.AreEqual(18, RowCount(Database::"KP A"), 'rows of the Key table');
    end;

    [Test]
    procedure Ordinary_Row01()
    begin
        Assert.AreEqual('Entry No.|||true|true|false|true|0', Row(Database::"KP A", 1), 'key 1');
    end;

    [Test]
    procedure Ordinary_Row02()
    begin
        Assert.AreEqual('A,B|||true|true|false|false|0', Row(Database::"KP A", 2), 'key 2');
    end;

    [Test]
    procedure Ordinary_Row03()
    begin
        Assert.AreEqual('B|||false|false|false|false|0', Row(Database::"KP A", 3), 'key 3');
    end;

    [Test]
    procedure Ordinary_Row04()
    begin
        Assert.AreEqual('A|||true|true|false|false|0', Row(Database::"KP A", 4), 'key 4');
    end;

    [Test]
    procedure Ordinary_Row05()
    begin
        Assert.AreEqual('B,A||A,B|true|true|false|false|0', Row(Database::"KP A", 5), 'key 5');
    end;

    [Test]
    procedure Ordinary_Row06()
    begin
        Assert.AreEqual('A,Amt|||true|false|false|false|0', Row(Database::"KP A", 6), 'key 6');
    end;

    [Test]
    procedure Ordinary_Row07()
    begin
        Assert.AreEqual('B,Amt|||true|true|false|false|0', Row(Database::"KP A", 7), 'key 7');
    end;

    [Test]
    procedure Ordinary_Row08()
    begin
        Assert.AreEqual('Amt|Amt||true|true|true|false|0', Row(Database::"KP A", 8), 'key 8');
    end;

    [Test]
    procedure Ordinary_Row09()
    begin
        Assert.AreEqual('Amt,A|Amt||true|true|false|false|0', Row(Database::"KP A", 9), 'key 9');
    end;

    [Test]
    procedure Ordinary_Row10()
    begin
        Assert.AreEqual('Amt,B|||false|false|false|false|0', Row(Database::"KP A", 10), 'key 10');
    end;

    [Test]
    procedure Ordinary_Row11()
    begin
        Assert.AreEqual('B,Entry No.|||true|true|false|false|0', Row(Database::"KP A", 11), 'key 11');
    end;

    [Test]
    procedure Ordinary_Row12()
    begin
        Assert.AreEqual('A,Entry No.|||true|true|false|false|1', Row(Database::"KP A", 12), 'key 12');
    end;

    [Test]
    procedure Ordinary_Row13()
    begin
        Assert.AreEqual('Amt,Entry No.|||false|false|false|false|0', Row(Database::"KP A", 13), 'key 13');
    end;

    [Test]
    procedure Ordinary_Row14()
    begin
        Assert.AreEqual('B,A,Amt||Amt,B|true|true|false|false|0', Row(Database::"KP A", 14), 'key 14');
    end;

    [Test]
    procedure Ordinary_Row15()
    begin
        Assert.AreEqual('A,B,Amt|Amt||false|false|false|false|0', Row(Database::"KP A", 15), 'key 15');
    end;

    [Test]
    procedure Ordinary_Row16()
    begin
        Assert.AreEqual('A,B,Entry No.|||false|false|false|false|0', Row(Database::"KP A", 16), 'key 16');
    end;

    [Test]
    procedure Ordinary_Row17()
    begin
        Assert.AreEqual('B,Entry No.,A|Amt||true|false|true|false|0', Row(Database::"KP A", 17), 'key 17');
    end;

    [Test]
    procedure Ordinary_Row18()
    begin
        Assert.AreEqual('$systemId||$systemId|true|true|false|false|0', Row(Database::"KP A", 18), 'key 18');
    end;

    [Test]
    procedure Temporarytype_RowCount()
    begin
        Assert.AreEqual(17, RowCount(Database::"KP T"), 'rows of the Key table');
    end;

    [Test]
    procedure Temporarytype_Row01()
    begin
        Assert.AreEqual('Entry No.|||true|true|false|true|0', Row(Database::"KP T", 1), 'key 1');
    end;

    [Test]
    procedure Temporarytype_Row02()
    begin
        Assert.AreEqual('A,B|||true|true|false|false|0', Row(Database::"KP T", 2), 'key 2');
    end;

    [Test]
    procedure Temporarytype_Row03()
    begin
        Assert.AreEqual('B|||false|false|false|false|0', Row(Database::"KP T", 3), 'key 3');
    end;

    [Test]
    procedure Temporarytype_Row04()
    begin
        Assert.AreEqual('A|||true|true|false|false|0', Row(Database::"KP T", 4), 'key 4');
    end;

    [Test]
    procedure Temporarytype_Row05()
    begin
        Assert.AreEqual('B,A||A,B|true|true|false|false|0', Row(Database::"KP T", 5), 'key 5');
    end;

    [Test]
    procedure Temporarytype_Row06()
    begin
        Assert.AreEqual('A,Amt|||true|false|false|false|0', Row(Database::"KP T", 6), 'key 6');
    end;

    [Test]
    procedure Temporarytype_Row07()
    begin
        Assert.AreEqual('B,Amt|||true|true|false|false|0', Row(Database::"KP T", 7), 'key 7');
    end;

    [Test]
    procedure Temporarytype_Row08()
    begin
        Assert.AreEqual('Amt|Amt||true|true|true|false|0', Row(Database::"KP T", 8), 'key 8');
    end;

    [Test]
    procedure Temporarytype_Row09()
    begin
        Assert.AreEqual('Amt,A|Amt||true|true|false|false|0', Row(Database::"KP T", 9), 'key 9');
    end;

    [Test]
    procedure Temporarytype_Row10()
    begin
        Assert.AreEqual('Amt,B|||false|false|false|false|0', Row(Database::"KP T", 10), 'key 10');
    end;

    [Test]
    procedure Temporarytype_Row11()
    begin
        Assert.AreEqual('B,Entry No.|||true|true|false|false|0', Row(Database::"KP T", 11), 'key 11');
    end;

    [Test]
    procedure Temporarytype_Row12()
    begin
        Assert.AreEqual('A,Entry No.|||true|true|false|false|1', Row(Database::"KP T", 12), 'key 12');
    end;

    [Test]
    procedure Temporarytype_Row13()
    begin
        Assert.AreEqual('Amt,Entry No.|||false|false|false|false|0', Row(Database::"KP T", 13), 'key 13');
    end;

    [Test]
    procedure Temporarytype_Row14()
    begin
        Assert.AreEqual('B,A,Amt||Amt,B|true|true|false|false|0', Row(Database::"KP T", 14), 'key 14');
    end;

    [Test]
    procedure Temporarytype_Row15()
    begin
        Assert.AreEqual('A,B,Amt|Amt||false|false|false|false|0', Row(Database::"KP T", 15), 'key 15');
    end;

    [Test]
    procedure Temporarytype_Row16()
    begin
        Assert.AreEqual('A,B,Entry No.|||false|false|false|false|0', Row(Database::"KP T", 16), 'key 16');
    end;

    [Test]
    procedure Temporarytype_Row17()
    begin
        Assert.AreEqual('B,Entry No.,A|Amt||true|false|true|false|0', Row(Database::"KP T", 17), 'key 17');
    end;

    [Test]
    procedure PkFalseSecondTrue_RowCount()
    begin
        Assert.AreEqual(4, RowCount(Database::"KP B"), 'rows of the Key table');
    end;

    [Test]
    procedure PkFalseSecondTrue_Row01()
    begin
        Assert.AreEqual('Entry No.|||true|true|false|false|0', Row(Database::"KP B", 1), 'key 1');
    end;

    [Test]
    procedure PkFalseSecondTrue_Row02()
    begin
        Assert.AreEqual('A|||true|true|false|true|0', Row(Database::"KP B", 2), 'key 2');
    end;

    [Test]
    procedure PkFalseSecondTrue_Row03()
    begin
        Assert.AreEqual('B|||false|false|false|false|0', Row(Database::"KP B", 3), 'key 3');
    end;

    [Test]
    procedure PkFalseSecondTrue_Row04()
    begin
        Assert.AreEqual('$systemId||$systemId|true|true|false|false|0', Row(Database::"KP B", 4), 'key 4');
    end;

    [Test]
    procedure PkTrue_Row01()
    begin
        Assert.AreEqual('Entry No.|||true|true|false|true|0', Row(Database::"KP C", 1), 'key 1');
    end;

    [Test]
    procedure PkTrue_Row02()
    begin
        Assert.AreEqual('A|||true|true|false|false|0', Row(Database::"KP C", 2), 'key 2');
    end;

    [Test]
    procedure PkTrue_Row03()
    begin
        Assert.AreEqual('$systemId||$systemId|true|true|false|false|0', Row(Database::"KP C", 3), 'key 3');
    end;

    [Test]
    procedure SecondTrueWithExtension_RowCount()
    begin
        Assert.AreEqual(7, RowCount(Database::"KP D"), 'rows of the Key table');
    end;

    [Test]
    procedure SecondTrueWithExtension_Row01()
    begin
        Assert.AreEqual('Entry No.|||true|true|false|false|0', Row(Database::"KP D", 1), 'key 1');
    end;

    [Test]
    procedure SecondTrueWithExtension_Row02()
    begin
        Assert.AreEqual('A|||true|true|false|true|0', Row(Database::"KP D", 2), 'key 2');
    end;

    [Test]
    procedure SecondTrueWithExtension_Row03()
    begin
        Assert.AreEqual('B|||true|true|false|false|0', Row(Database::"KP D", 3), 'key 3');
    end;

    [Test]
    procedure SecondTrueWithExtension_Row04()
    begin
        Assert.AreEqual('Amt|||false|false|false|false|0', Row(Database::"KP D", 4), 'key 4');
    end;

    [Test]
    procedure SecondTrueWithExtension_Row05()
    begin
        Assert.AreEqual('A,B|||true|false|false|false|0', Row(Database::"KP D", 5), 'key 5');
    end;

    [Test]
    procedure SecondTrueWithExtension_Row06()
    begin
        Assert.AreEqual('B,A||A,B|true|true|false|false|0', Row(Database::"KP D", 6), 'key 6');
    end;

    [Test]
    procedure SecondTrueWithExtension_Row07()
    begin
        Assert.AreEqual('$systemId||$systemId|true|true|false|false|0', Row(Database::"KP D", 7), 'key 7');
    end;

    [Test]
    procedure PkFalseNoOther_Row01()
    begin
        Assert.AreEqual('Entry No.|||true|true|false|true|0', Row(Database::"KP E", 1), 'key 1');
    end;

    [Test]
    procedure PkFalseNoOther_Row02()
    begin
        Assert.AreEqual('A|||true|true|false|false|0', Row(Database::"KP E", 2), 'key 2');
    end;

    [Test]
    procedure PkFalseNoOther_Row03()
    begin
        Assert.AreEqual('$systemId||$systemId|true|true|false|false|0', Row(Database::"KP E", 3), 'key 3');
    end;

    [Test]
    procedure PkSqlIndex_Row01()
    begin
        Assert.AreEqual('Entry No.,A||A,Entry No.|true|true|false|true|0', Row(Database::"KP F", 1), 'key 1');
    end;

    [Test]
    procedure PkSqlIndex_Row02()
    begin
        Assert.AreEqual('B|||true|true|false|false|0', Row(Database::"KP F", 2), 'key 2');
    end;

    [Test]
    procedure PkSqlIndex_Row03()
    begin
        Assert.AreEqual('$systemId||$systemId|true|true|false|false|0', Row(Database::"KP F", 3), 'key 3');
    end;

    [Test]
    procedure DisabledAndSqlIndex_RowCount()
    begin
        Assert.AreEqual(7, RowCount(Database::"KP H"), 'rows of the Key table');
    end;

    [Test]
    procedure DisabledAndSqlIndex_Row01()
    begin
        Assert.AreEqual('Entry No.|||true|true|false|false|0', Row(Database::"KP H", 1), 'key 1');
    end;

    [Test]
    procedure DisabledAndSqlIndex_Row02()
    begin
        Assert.AreEqual('A,B||B,A|false|false|false|false|0', Row(Database::"KP H", 2), 'key 2');
    end;

    [Test]
    procedure DisabledAndSqlIndex_Row03()
    begin
        Assert.AreEqual('B,A|||true|false|false|false|0', Row(Database::"KP H", 3), 'key 3');
    end;

    [Test]
    procedure DisabledAndSqlIndex_Row04()
    begin
        Assert.AreEqual('A|||false|false|false|true|0', Row(Database::"KP H", 4), 'key 4');
    end;

    [Test]
    procedure DisabledAndSqlIndex_Row05()
    begin
        Assert.AreEqual('B||B|true|true|false|false|0', Row(Database::"KP H", 5), 'key 5');
    end;

    [Test]
    procedure DisabledAndSqlIndex_Row06()
    begin
        Assert.AreEqual('Amt|||true|true|false|false|0', Row(Database::"KP H", 6), 'key 6');
    end;

    [Test]
    procedure DisabledAndSqlIndex_Row07()
    begin
        Assert.AreEqual('$systemId||$systemId|true|true|false|false|0', Row(Database::"KP H", 7), 'key 7');
    end;

    [Test]
    procedure NoKeys_Row01()
    begin
        Assert.AreEqual('Entry No.|||true|true|false|true|0', Row(Database::"KP I", 1), 'key 1');
    end;

    [Test]
    procedure NoKeys_Row02()
    begin
        Assert.AreEqual('$systemId||$systemId|true|true|false|false|0', Row(Database::"KP I", 2), 'key 2');
    end;

    [Test]
    procedure RemovedKeys_RowCount()
    begin
        Assert.AreEqual(8, RowCount(Database::"KP J"), 'rows of the Key table');
    end;

    [Test]
    procedure RemovedKeys_Row01()
    begin
        Assert.AreEqual('Entry No.|||true|true|false|false|0', Row(Database::"KP J", 1), 'key 1');
    end;

    [Test]
    procedure RemovedKeys_Row02()
    begin
        Assert.AreEqual('A|||true|true|false|false|2', Row(Database::"KP J", 2), 'key 2');
    end;

    [Test]
    procedure RemovedKeys_Row03()
    begin
        Assert.AreEqual('B|||true|false|false|false|2', Row(Database::"KP J", 3), 'key 3');
    end;

    [Test]
    procedure RemovedKeys_Row04()
    begin
        Assert.AreEqual('Amt|||false|false|false|false|2', Row(Database::"KP J", 4), 'key 4');
    end;

    [Test]
    procedure RemovedKeys_Row05()
    begin
        Assert.AreEqual('A,B|||true|true|false|true|2', Row(Database::"KP J", 5), 'key 5');
    end;

    [Test]
    procedure RemovedKeys_Row06()
    begin
        Assert.AreEqual('B,A|Amt|A,B|true|true|true|false|2', Row(Database::"KP J", 6), 'key 6');
    end;

    [Test]
    procedure RemovedKeys_Row07()
    begin
        Assert.AreEqual('A,Amt|||true|true|false|false|0', Row(Database::"KP J", 7), 'key 7');
    end;

    [Test]
    procedure RemovedKeys_Row08()
    begin
        Assert.AreEqual('$systemId||$systemId|true|true|false|false|0', Row(Database::"KP J", 8), 'key 8');
    end;

    [Test]
    procedure TempPkFalse_RowCount()
    begin
        Assert.AreEqual(2, RowCount(Database::"KP U"), 'rows of the Key table');
    end;

    [Test]
    procedure TempPkFalse_Row01()
    begin
        Assert.AreEqual('Entry No.|||true|true|false|false|0', Row(Database::"KP U", 1), 'key 1');
    end;

    [Test]
    procedure TempPkFalse_Row02()
    begin
        Assert.AreEqual('A|||true|true|false|true|0', Row(Database::"KP U", 2), 'key 2');
    end;

    [Test]
    procedure DisabledClusteredSecond_RowCount()
    begin
        Assert.AreEqual(3, RowCount(Database::"KP K"), 'rows of the Key table');
    end;

    [Test]
    procedure DisabledClusteredSecond_Row01()
    begin
        Assert.AreEqual('Entry No.|||true|true|false|false|0', Row(Database::"KP K", 1), 'key 1');
    end;

    [Test]
    procedure DisabledClusteredSecond_Row02()
    begin
        Assert.AreEqual('A|||false|false|false|true|0', Row(Database::"KP K", 2), 'key 2');
    end;

    [Test]
    procedure DisabledClusteredSecond_Row03()
    begin
        Assert.AreEqual('$systemId||$systemId|true|true|false|false|0', Row(Database::"KP K", 3), 'key 3');
    end;

    [Test]
    procedure TempPkTrue_RowCount()
    begin
        Assert.AreEqual(2, RowCount(Database::"KP V"), 'rows of the Key table');
    end;

    [Test]
    procedure TempPkTrue_Row01()
    begin
        Assert.AreEqual('Entry No.|||true|true|false|true|0', Row(Database::"KP V", 1), 'key 1');
    end;

    [Test]
    procedure TempPkTrue_Row02()
    begin
        Assert.AreEqual('A|||true|true|false|false|0', Row(Database::"KP V", 2), 'key 2');
    end;

    [Test]
    procedure Ref_DisabledKeysAreNotActive()
    var
        Ref: RecordRef;
        KeyRef: KeyRef;
        Actives: Text;
        i: Integer;
    begin
        Ref.Open(Database::"KP A");
        for i := 1 to Ref.KeyCount() do begin
            KeyRef := Ref.KeyIndex(i);
            Actives += Format(KeyRef.Active(), 0, 9) + ';';
        end;
        Assert.AreEqual(
            'true;true;false;true;true;true;true;true;true;false;true;true;false;true;false;false;true;true;', Actives,
            'Active of every key in KeyIndex order');
    end;

    [Test]
    procedure Ref_DisabledKeyWithSqlIndexIsNotActive()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP H");
        Assert.IsFalse(Ref.KeyIndex(2).Active(), 'a disabled key that declares SQLIndex');
    end;

    [Test]
    procedure Ref_DisabledClusteredKeyIsNotActive()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP H");
        Assert.IsFalse(Ref.KeyIndex(4).Active(), 'a disabled key that declares Clustered = true');
    end;

    [Test]
    procedure Ref_DisabledKeyWithSqlIndexCannotBeSelected()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP H");
        asserterror Ref.CurrentKeyIndex(2);
        Assert.ExpectedError('table does not have an active key at index 2');
    end;

    [Test]
    procedure Ref_TemporaryTypeTableHasNoSystemIdKey()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP T");
        Assert.AreEqual(17, Ref.KeyCount(), 'KeyCount of a TableType = Temporary table');
    end;
}

codeunit 50101 "KP Assert"
{
    procedure AreEqual(Expected: Variant; Actual: Variant; Message: Text)
    begin
        if Format(Expected, 0, 9) <> Format(Actual, 0, 9) then
            Error('%1: expected <%2>, actual <%3>', Message, Expected, Actual);
    end;

    procedure IsFalse(Value: Boolean; Message: Text)
    begin
        if Value then
            Error(Message);
    end;

    procedure ExpectedError(Text: Text)
    begin
        if StrPos(GetLastErrorText(), Text) = 0 then
            Error('unexpected error: %1', GetLastErrorText());
    end;
}

table 50130 "KP Crm"
{
    TableType = CRM;
    ExternalName = 'kp_crm';

    fields
    {
        field(1; Id; Guid) { ExternalName = 'kp_id'; ExternalType = 'Uniqueidentifier'; }
        field(2; Name; Code[10]) { ExternalName = 'kp_name'; ExternalType = 'String'; }
    }

    keys
    {
        key(PK; Id) { Clustered = false; }
        key(K2; Name) { Clustered = true; }
    }
}

codeunit 50102 "KP Neighbors"
{
    Subtype = Test;

    var
        Assert: Codeunit "KP Assert";

    [Test]
    procedure OtherTableType_ClusteredAndCount()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KP Crm", 1);
        Assert.AreEqual(false, KeyRow.Clustered, 'the secondary key is the clustered one');
        KeyRow.SetRange(TableNo, Database::"KP Crm");
        Assert.AreEqual(2, KeyRow.Count(), 'a CRM table has no SystemId row');
    end;

    [Test]
    procedure TemporaryType_SetCurrentKeyOnSystemId()
    var
        Rec: Record "KP T";
    begin
        Rec.SetCurrentKey(SystemId);
        Assert.AreEqual(0, Rec.Count(), 'sorting by SystemId still runs');
    end;

    [Test]
    procedure TemporaryType_KeyIndexPastTheDeclaredKeys()
    var
        Ref: RecordRef;
        KeyRef: KeyRef;
    begin
        Ref.Open(Database::"KP T");
        asserterror KeyRef := Ref.KeyIndex(18);
        Assert.ExpectedError('Index out of bounds');
    end;

    [Test]
    procedure RemovedKeys_RecordRefCountsThemOut()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP J");
        Assert.AreEqual(3, Ref.KeyCount(), 'PK, J7 and the SystemId key');
    end;

    [Test]
    procedure OtherTableType_SqlIndexOfACrmTable()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KP Crm", 2);
        Assert.AreEqual('', KeyRow.SQLIndex, 'CRM key without SQLIndex');
    end;

    [Test]
    procedure OtherTableType_SqlIndexIsRefused()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KP Sql", 1);
        Assert.AreEqual('', KeyRow.SQLIndex, 'not measured');
    end;

    [Test]
    procedure TemporaryType_SetViewOnSystemId()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP T");
        Ref.SetView('SORTING(SystemId)');
        Assert.AreEqual(1, Ref.CurrentKeyIndex(), 'CurrentKeyIndex');
    end;

    [Test]
    procedure TemporaryType_CurrentKeyIndexOnSystemId()
    var
        Rec: Record "KP T";
        Ref: RecordRef;
    begin
        Rec.SetCurrentKey(SystemId);
        Ref.GetTable(Rec);
        Assert.AreEqual(-1, Ref.CurrentKeyIndex(), 'CurrentKeyIndex');
    end;

    [Test]
    procedure TemporaryType_CurrentKeyIndexAboveCount()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP T");
        asserterror Ref.CurrentKeyIndex(18);
        Assert.ExpectedError('does not have an active key at index 18');
    end;

    [Test]
    procedure TemporaryType_SystemIdRowIsMissing()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, Database::"KP T");
        KeyRow.SetRange("Key", '$systemId');
        Assert.AreEqual(true, KeyRow.IsEmpty(), 'IsEmpty');
        Assert.AreEqual(false, KeyRow.Get(Database::"KP T", 18), 'Get');
    end;

    [Test]
    procedure RecordRef_ValueOfSqlIndex()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"Key");
        Ref.Field(1).SetRange(Database::"KP Spell");
        Ref.Field(2).SetRange(2);
        Ref.FindFirst();
        Assert.AreEqual('City,Name', Format(Ref.Field(6).Value), 'SQLIndex');
    end;

    [Test]
    procedure RecordRef_FilterOnMaintainSqlIndex()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"Key");
        Ref.Field(1).SetRange(Database::"KP Spell");
        Ref.Field(8).SetRange(false);
        Assert.AreEqual(0, Ref.Count(), 'MaintainSQLIndex');
    end;

    [Test]
    procedure TransferFields_SqlIndex()
    var
        KeyRow: Record "Key";
        Copy: Record "KP Copy";
    begin
        KeyRow.Get(Database::"KP Spell", 2);
        Copy.TransferFields(KeyRow);
        Assert.AreEqual('City,Name', Copy.SqlIdx, 'SQLIndex');
    end;

    [Test]
    procedure Spellings_DeclaredNames()
    var
        KeyRow: Record "Key";
    begin
        KeyRow.Get(Database::"KP Spell", 2);
        Assert.AreEqual('Name,City', KeyRow."Key", 'Key');
        Assert.AreEqual('City,Name', KeyRow.SQLIndex, 'SQLIndex');
        KeyRow.Get(Database::"KP Spell", 3);
        Assert.AreEqual('"Amount, LCY"', KeyRow."Key", 'quoted Key');
    end;
}

table 50131 "KP Sql"
{
    TableType = ExternalSQL;
    ExternalName = 'kp_sql';

    fields
    {
        field(1; Id; Integer) { }
    }

    keys
    {
        key(PK; Id) { }
    }
}

table 50132 "KP Spell"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Code[10]) { }
        field(3; City; Code[10]) { }
        field(4; "Amount, LCY"; Decimal) { }
    }

    keys
    {
        key(PK; Id) { }
        key(K2; NAME, city) { SQLIndex = city, NAME; }
        key(K3; "Amount, LCY") { }
    }
}

table 50133 "KP Copy"
{
    fields
    {
        field(1; TableNo; Integer) { }
        field(6; SqlIdx; Text[250]) { }
    }

    keys
    {
        key(PK; TableNo) { }
    }
}

// Counts and KeyRef reads that refuse on neither side: apart, so that main runs them without a refused test before them.
codeunit 50103 "KP Counts"
{
    Subtype = Test;

    var
        Assert: Codeunit "KP Assert";

    local procedure RowCount(TableNo: Integer): Integer
    var
        KeyRow: Record "Key";
    begin
        KeyRow.SetRange(TableNo, TableNo);
        exit(KeyRow.Count());
    end;

    [Test]
    procedure NoKeys_RowCount()
    begin
        Assert.AreEqual(2, RowCount(Database::"KP I"), 'rows of the Key table');
    end;

    [Test]
    procedure PkFalseNoOther_RowCount()
    begin
        Assert.AreEqual(3, RowCount(Database::"KP E"), 'rows of the Key table');
    end;

    [Test]
    procedure PkSqlIndex_RowCount()
    begin
        Assert.AreEqual(3, RowCount(Database::"KP F"), 'rows of the Key table');
    end;

    [Test]
    procedure PkTrue_RowCount()
    begin
        Assert.AreEqual(3, RowCount(Database::"KP C"), 'rows of the Key table');
    end;

    [Test]
    procedure Ref_NormalTableHasTheSystemIdKey()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP A");
        Assert.AreEqual(18, Ref.KeyCount(), 'KeyCount of an ordinary table with the same keys');
    end;

    [Test]
    procedure Ref_TemporaryRecordOfNormalTableKeepsTheSystemIdKey()
    var
        Ref: RecordRef;
    begin
        Ref.Open(Database::"KP D", true);
        Assert.AreEqual(7, Ref.KeyCount(), 'KeyCount of a temporary record of a Normal table');
    end;
}
