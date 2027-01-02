table 50100 "SUM Row"
{
    fields
    {
        field(1; PK; Code[10]) { }
        field(2; N; Integer) { }
        field(3; M; Integer) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

// Its OnModify changes the row on Modify(true).
table 50101 "SUM Trig"
{
    fields
    {
        field(1; PK; Code[10]) { }
        field(2; N; Integer) { }
        field(3; Stamp; Integer) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }

    trigger OnModify()
    begin
        Stamp += 1;
    end;
}

// A rename runs code, and a subscriber changes the row after a Modify.
table 50102 "SUM After"
{
    fields
    {
        field(1; PK; Code[10]) { }
        field(2; N; Integer) { }
    }
    keys
    {
        key(PK; PK) { Clustered = true; }
    }

    trigger OnRename()
    begin
    end;
}

codeunit 50100 "SUM Assert"
{
    procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('EXPECTED=%1 ACTUAL=%2', Expected, Actual);
    end;
}

codeunit 50101 "SUM Subscriber"
{
    SingleInstance = true;

    var
        Armed: Boolean;

    procedure Arm()
    begin
        Armed := true;
    end;

    [EventSubscriber(ObjectType::Table, Database::"SUM After", OnAfterModifyEvent, '', false, false)]
    local procedure OnAfterModify()
    var
        A: Record "SUM After";
    begin
        if not Armed then
            exit;
        Armed := false;
        A.Get('K');
        A.N += 1;
        A.Modify();
    end;
}
