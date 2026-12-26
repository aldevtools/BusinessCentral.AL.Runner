// al-runner issue 11244. main does not compile this app (AL0122 'None' to 'Boolean'), so every test differs.
table 50100 "TFE Row"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { } }
}

tableextension 50101 "TFE Row Ext" extends "TFE Row"
{
    fields
    {
        field(50101; Ok; Boolean) { }
        field(50102; Value; Integer) { trigger OnValidate() begin Ok := TryLocal(Value); end; }
        field(50103; Write; Boolean) { trigger OnValidate() begin Ok := TryModify(xRec); end; }
    }

    trigger OnBeforeInsert() begin Ok := TryLocal(K); end;

    procedure ViaLocal(V: Integer): Boolean
    var
        Result: Boolean;
    begin
        Result := TryLocal(V);
        exit(Result);
    end;

    procedure ViaOverload(V: Text): Boolean
    var
        Result: Boolean;
    begin
        Result := TryOverload(V);
        exit(Result);
    end;

    procedure ViaArrayElement(V: Integer): Boolean
    var
        Result: array[2] of Boolean;
    begin
        Result[2] := TryLocal(V);
        exit(Result[2]);
    end;

    procedure AsStatement(V: Integer): Boolean
    var
        Result: Boolean;
    begin
        Result := TryLocal(1);
        TryLocal(V);
        exit(Result);
    end;

    [TryFunction]
    local procedure TryLocal(V: Integer) begin if V < 0 then Error('local %1', V); end;

    [TryFunction]
    procedure TryPublic(V: Integer) begin if V < 0 then Error('public %1', V); end;

    [TryFunction]
    local procedure TryOverload(V: Integer) begin Error('integer'); end;

    [TryFunction]
    local procedure TryOverload(V: Text) begin if V = 'bad' then Error('text'); end;

    [TryFunction]
    local procedure TryModify(var R: Record "TFE Row") begin R.Modify(false); end;
}

tableextension 50102 "TFE Row Second" extends "TFE Row"
{
    procedure ViaOtherExtension(V: Integer): Boolean
    var
        Result: Boolean;
    begin
        Result := TryPublic(V);
        exit(Result);
    end;
}

codeunit 50103 "TFE Tests"
{
    Subtype = Test;

    var
        Row: Record "TFE Row";

    local procedure Check(Good: Boolean; Bad: Boolean; Expected: Text)
    begin
        if not Good or Bad or (GetLastErrorText() <> Expected) then
            Error('%1 %2 %3', Good, Bad, GetLastErrorText());
    end;

    [Test] procedure LocalVariable() begin Check(Row.ViaLocal(1), Row.ViaLocal(-1), 'local -1'); end;
    [Test] procedure Overload() begin Check(Row.ViaOverload('good'), Row.ViaOverload('bad'), 'text'); end;
    [Test] procedure ArrayElement() begin Check(Row.ViaArrayElement(1), Row.ViaArrayElement(-1), 'local -1'); end;
    [Test] procedure OtherExtension() begin Check(Row.ViaOtherExtension(1), Row.ViaOtherExtension(-1), 'public -1'); end;

    [Test]
    procedure FieldTrigger()
    var
        Good: Boolean;
    begin
        Row.Validate(Value, 1);
        Good := Row.Ok;
        Row.Validate(Value, -1);
        Check(Good, Row.Ok, 'local -1');
    end;

    [Test]
    procedure InsertTrigger()
    begin
        Row.K := 1;
        Row.Insert(true);
        if not Row.Ok then
            Error('false');
    end;

    [Test]
    procedure WriteToXRec()
    begin
        Row.K := 2;
        Row.Insert(false);
        asserterror Row.Validate(Write, true);
        if GetLastErrorCode() <> 'TryFunctionWrite' then
            Error('%1 %2', GetLastErrorCode(), GetLastErrorText());
    end;

    [Test]
    procedure StatementStillThrows()
    begin
        asserterror Row.AsStatement(-1);
        if GetLastErrorText() <> 'local -1' then
            Error(GetLastErrorText());
    end;
}
