// ADR-083 amendment 2026-12-13: the triggers a refused install routine runs are followed. A Validate on a table the routine
// does not write runs the OnValidate triggers of that table and of its extensions; what they write is marked as well.
// The install code stops (a filter in group 1 on a temporary record is not run); a test of each table a trigger or a
// call would have filled shows whether it ran flagged.

table 59820 "WV Stop Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59821 "WV Target Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59822 "WV Validated"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Code[20])
        {
            trigger OnValidate()
            var
                T: Record "WV Target Row";
            begin
                T.K := 'A';
                if T.Insert() then;
            end;
        }
    }
    keys { key(PK; K) { Clustered = true; } }
}

table 59823 "WV Ext Target Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59824 "WV Extended"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

tableextension 59825 "WV Extended Ext" extends "WV Extended"
{
    fields
    {
        field(59825; V2; Code[20])
        {
            trigger OnValidate()
            var
                T: Record "WV Ext Target Row";
            begin
                T.K := 'A';
                if T.Insert() then;
            end;
        }
    }
}

table 59826 "WV Temp Target Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

table 59827 "WV Temp Validated"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Code[20])
        {
            trigger OnValidate()
            var
                T: Record "WV Temp Target Row";
            begin
                T.K := 'A';
                if T.Insert() then;
            end;
        }
    }
    keys { key(PK; K) { Clustered = true; } }
}

table 59828 "WV Unvalidated Target Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

// Its OnValidate would write a table, but the routine never validates it.
table 59829 "WV Unvalidated"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Code[20])
        {
            trigger OnValidate()
            var
                T: Record "WV Unvalidated Target Row";
            begin
                T.K := 'A';
                if T.Insert() then;
            end;
        }
    }
    keys { key(PK; K) { Clustered = true; } }
}

interface "WV Writer"
{
    procedure Write();
}

table 59830 "WV Iface Target Row"
{
    fields { field(1; K; Code[20]) { } }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 59831 "WV Writer Impl" implements "WV Writer"
{
    procedure Write()
    var
        T: Record "WV Iface Target Row";
    begin
        T.K := 'A';
        if T.Insert() then;
    end;
}

codeunit 59832 "WV Install"
{
    Subtype = Install;

    trigger OnInstallAppPerCompany()
    var
        Stop: Record "WV Stop Row" temporary;
        Rec: Record "WV Validated";
        Ext: Record "WV Extended";
        Tmp: Record "WV Temp Validated" temporary;
        W: Interface "WV Writer";
        Impl: Codeunit "WV Writer Impl";
    begin
        Stop.FilterGroup(1); Stop.SetRange(K, 'A'); Stop.FilterGroup(0);
        Rec.Validate(V, 'X');
        Ext.Validate(V2, 'X');
        Tmp.Validate(V, 'X');
        W := Impl;
        W.Write();
    end;
}

codeunit 59833 "WV Tests"
{
    Subtype = Test;

    [Test]
    procedure ReadsValidateTarget()
    var
        R: Record "WV Target Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsExtensionValidateTarget()
    var
        R: Record "WV Ext Target Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsTemporaryValidateTarget()
    var
        R: Record "WV Temp Target Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsInterfaceWriteTarget()
    var
        R: Record "WV Iface Target Row";
    begin
        if R.Get('A') then;
    end;

    [Test]
    procedure ReadsTargetOfUnvalidatedTable()
    var
        R: Record "WV Unvalidated Target Row";
    begin
        if R.Get('A') then;
    end;
}
