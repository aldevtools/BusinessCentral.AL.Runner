enum 50100 "NFF State"
{
    Extensible = true;
    value(0; Open) { }
    value(1; Closed) { }
    value(2; Held) { }
}

enum 50101 "NFF More"
{
    Extensible = true;
    value(0; First) { }
    value(1; Second) { }
}

enumextension 50101 "NFF More Third" extends "NFF More"
{
    value(2; Third) { }
}

table 50100 "NFF Line"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Owner; Code[10]) { }
        field(3; Amt; Decimal) { }
        field(4; Qty; Integer) { }
        field(5; Day; Date) { }
        field(6; State; Enum "NFF State") { }
        field(7; More; Enum "NFF More") { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50101 "NFF Head"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Rank; Integer) { }
        field(3; DateF; Date) { FieldClass = FlowFilter; }
        field(4; DecF; Decimal) { FieldClass = FlowFilter; }
        field(5; StateF; Enum "NFF State") { FieldClass = FlowFilter; }
        field(6; MoreF; Enum "NFF More") { FieldClass = FlowFilter; }
        field(10; Low; Decimal) { FieldClass = FlowField; CalcFormula = min("NFF Line".Amt where(Owner = field("Code"))); }
        field(11; High; Decimal) { FieldClass = FlowField; CalcFormula = max("NFF Line".Amt where(Owner = field("Code"))); }
        field(12; Look; Decimal) { FieldClass = FlowField; CalcFormula = lookup("NFF Line".Amt where(Owner = field("Code"))); }
        field(13; Total; Decimal) { FieldClass = FlowField; CalcFormula = sum("NFF Line".Amt where(Owner = field("Code"))); }
        field(14; NMin; Decimal) { FieldClass = FlowField; CalcFormula = -min("NFF Line".Amt where(Owner = field("Code"))); }
        field(15; NMax; Decimal) { FieldClass = FlowField; CalcFormula = -max("NFF Line".Amt where(Owner = field("Code"))); }
        field(16; NLook; Decimal) { FieldClass = FlowField; CalcFormula = -lookup("NFF Line".Amt where(Owner = field("Code"))); }
        field(17; NTotal; Decimal) { FieldClass = FlowField; CalcFormula = -sum("NFF Line".Amt where(Owner = field("Code"))); }
        field(19; NExist; Boolean) { FieldClass = FlowField; CalcFormula = -exist("NFF Line" where(Owner = field("Code"))); }
        field(20; NMinInt; Integer) { FieldClass = FlowField; CalcFormula = -min("NFF Line".Qty where(Owner = field("Code"))); }
        field(21; UpTo; Decimal) { FieldClass = FlowField; CalcFormula = sum("NFF Line".Amt where(Day = field(upperlimit(DateF)))); }
        field(22; UpToF; Decimal) { FieldClass = FlowField; CalcFormula = sum("NFF Line".Amt where(Day = field(upperlimit(filter(DateF))))); }
        field(23; UpToDec; Decimal) { FieldClass = FlowField; CalcFormula = sum("NFF Line".Amt where(Amt = field(upperlimit(DecF)))); }
        field(24; UpToState; Integer) { FieldClass = FlowField; CalcFormula = count("NFF Line" where(State = field(upperlimit(StateF)))); }
        field(25; InRange; Decimal) { FieldClass = FlowField; CalcFormula = sum("NFF Line".Amt where(Day = field(filter(DateF)))); }
        field(26; Mixed; Decimal) { FieldClass = FlowField; CalcFormula = sum("NFF Line".Amt where(Qty = field(filter(DateF)))); }
        field(27; OverSigned; Integer) { FieldClass = FlowField; CalcFormula = count("NFF Line" where(Amt = field(NLook))); }
        field(28; UpToMore; Integer) { FieldClass = FlowField; CalcFormula = count("NFF Line" where(More = field(upperlimit(MoreF)))); }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    procedure CalcInTable(): Text
    begin
        CalcFields(NLook);
        exit(Format(NLook));
    end;
}

table 50102 "NFF Shared Line"
{
    DataPerCompany = false;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Owner; Code[10]) { }
        field(3; Amt; Decimal) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50103 "NFF Shared Head"
{
    DataPerCompany = false;

    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Rank; Integer) { }
        field(3; NLook; Decimal) { FieldClass = FlowField; CalcFormula = -lookup("NFF Shared Line".Amt where(Owner = field("Code"))); }
        field(4; Uq; Integer) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
        key(UqKey; Uq) { Unique = true; }
    }
}

table 50104 "NFF Auto Head"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; No; Integer) { AutoIncrement = true; }
        field(3; NLook; Decimal) { FieldClass = FlowField; CalcFormula = -lookup("NFF Line".Amt where(Owner = field("Code"))); }
        field(4; Day; Date) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

table 50105 "NFF Day Head"
{
    fields
    {
        field(1; Day; Date) { }
        field(2; "Code"; Code[10]) { }
        field(3; NLook; Decimal) { FieldClass = FlowField; CalcFormula = -lookup("NFF Line".Amt where(Owner = field("Code"))); }
    }

    keys
    {
        key(PK; Day) { Clustered = true; }
    }
}

query 50100 "NFF Look"
{
    elements { dataitem(H; "NFF Head") { column(C; "Code") { } column(V; Look) { } } }
}

query 50101 "NFF Signed Look"
{
    elements { dataitem(H; "NFF Head") { column(C; "Code") { } column(V; NLook) { } } }
}

table 50106 "NFF Key Head"
{
    fields
    {
        field(1; No; Integer) { AutoIncrement = true; }
        field(2; "Code"; Code[10]) { }
        field(3; NLook; Decimal) { FieldClass = FlowField; CalcFormula = -lookup("NFF Line".Amt where(Owner = field("Code"))); }
    }

    keys
    {
        key(PK; No) { Clustered = true; }
    }
}

table 50107 "NFF Num Head"
{
    fields
    {
        field(1; "Code"; Code[10]) { SqlDataType = Integer; }
        field(2; Rank; Integer) { }
        field(3; NLook; Decimal) { FieldClass = FlowField; CalcFormula = -lookup("NFF Line".Amt where(Owner = field("Code"))); }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

// Each trigger raises only for its own value of Tag.
table 50108 "NFF Trig Head"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Tag; Code[10]) { }
        field(3; NLook; Decimal) { FieldClass = FlowField; CalcFormula = -lookup("NFF Line".Amt where(Owner = field("Code"))); }
        field(4; Note; Code[10]) { }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        if Tag = 'INSERT' then
            Error('no insert');
    end;

    trigger OnModify()
    begin
        if Tag = 'ERROR' then
            Error('no modify');
        if Tag = 'TESTFIELD' then
            TestField(Note);
    end;
}

codeunit 50114 "NFF Trig Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NFF Trig Head", OnBeforeModifyEvent, '', false, false)]
    local procedure BeforeModify(var Rec: Record "NFF Trig Head")
    begin
        if Rec.Tag = 'SUB' then
            Error('no modify');
    end;
}

table 50109 "NFF Global Head"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Rank; Integer) { }
        field(3; NLook; Decimal) { FieldClass = FlowField; CalcFormula = -lookup("NFF Line".Amt where(Owner = field("Code"))); }
        field(4; Look; Decimal) { FieldClass = FlowField; CalcFormula = lookup("NFF Line".Amt where(Owner = field("Code"))); }
    }

    keys
    {
        key(PK; "Code") { Clustered = true; }
    }
}

// The database events of this table are on, so a bulk write of it goes row by row.
codeunit 50115 "NFF Global Setup"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Global Triggers", 'GetDatabaseTableTriggerSetup', '', false, false)]
    local procedure Setup(TableId: Integer; var OnDatabaseModify: Boolean; var OnDatabaseDelete: Boolean)
    begin
        if TableId = Database::"NFF Global Head" then begin
            OnDatabaseModify := true;
            OnDatabaseDelete := true;
        end;
    end;
}
