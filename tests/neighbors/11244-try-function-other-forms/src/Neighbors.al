// al-runner issue 11244: forms that main already runs. None may differ.
table 50130 "TFO Row"
{
    fields { field(1; K; Integer) { } }
    keys { key(PK; K) { } }

    procedure FromTable(V: Integer) Result: Boolean begin Result := TryTable(V); end;

    [TryFunction]
    procedure TryTable(V: Integer) begin if V < 0 then Error('bad'); end;
}

tableextension 50131 "TFO Row Ext" extends "TFO Row"
{
    procedure InCondition(V: Integer): Boolean begin if TryLocal(V) then exit(true); end;
    procedure InExit(V: Integer): Boolean begin exit(TryLocal(V)); end;
    procedure InExpression(V: Integer) Result: Boolean begin Result := not TryLocal(V); end;
    procedure AsArgument(V: Integer): Boolean begin exit(Same(TryLocal(V))); end;
    procedure ThroughRec(V: Integer) Result: Boolean begin Result := Rec.TryLocal(V); end;
    procedure OfBaseTable(V: Integer) Result: Boolean begin Result := TryTable(V); end;
    procedure IntoVariant(V: Integer): Boolean
    var
        Result: Variant;
    begin
        Result := TryLocal(V);
        exit(Result);
    end;
    procedure WithResult(V: Integer) Result: Boolean begin Result := Same(V > 0); end;
    procedure BesideOverloadWithResult(V: Integer) Result: Boolean begin Result := Mixed(V); end;
    local procedure Same(B: Boolean): Boolean begin exit(B); end;

    [TryFunction]
    local procedure Mixed(V: Integer) begin if V < 0 then Error('bad'); end;
    local procedure Mixed(V: Text): Boolean begin exit(V <> ''); end;

    [TryFunction]
    procedure TryLocal(V: Integer) begin if V < 0 then Error('bad'); end;
}

page 50132 "TFO Page"
{
    SourceTable = "TFO Row";
    layout { area(Content) { field(K; Rec.K) { } } }
}

pageextension 50133 "TFO Page Ext" extends "TFO Page"
{
    procedure FromPageExt(V: Integer) Result: Boolean begin Result := TryPage(V); end;
    [TryFunction]
    local procedure TryPage(V: Integer) begin if V < 0 then Error('bad'); end;
}

report 50134 "TFO Report" { ProcessingOnly = true; }

reportextension 50135 "TFO Report Ext" extends "TFO Report"
{
    procedure FromReportExt(V: Integer) Result: Boolean begin Result := TryReport(V); end;
    [TryFunction]
    local procedure TryReport(V: Integer) begin if V < 0 then Error('bad'); end;
}

codeunit 50136 "TFO Tests"
{
    Subtype = Test;

    var
        Row: Record "TFO Row";
        P: Page "TFO Page";
        R: Report "TFO Report";

    local procedure Check(Good: Boolean; Bad: Boolean) begin if not Good or Bad then Error('%1 %2', Good, Bad); end;

    [Test] procedure InCondition() begin Check(Row.InCondition(1), Row.InCondition(-1)); end;
    [Test] procedure InExit() begin Check(Row.InExit(1), Row.InExit(-1)); end;
    [Test] procedure InExpression() begin Check(Row.InExpression(-1), Row.InExpression(1)); end;
    [Test] procedure AsArgument() begin Check(Row.AsArgument(1), Row.AsArgument(-1)); end;
    [Test] procedure ThroughRec() begin Check(Row.ThroughRec(1), Row.ThroughRec(-1)); end;
    [Test] procedure OfBaseTable() begin Check(Row.OfBaseTable(1), Row.OfBaseTable(-1)); end;
    [Test] procedure WithResult() begin Check(Row.WithResult(1), Row.WithResult(-1)); end;
    [Test] procedure BesideOverloadWithResult() begin Check(Row.BesideOverloadWithResult(1), Row.BesideOverloadWithResult(-1)); end;
    [Test] procedure Table() begin Check(Row.FromTable(1), Row.FromTable(-1)); end;
    [Test] procedure PageExtension() begin Check(P.FromPageExt(1), P.FromPageExt(-1)); end;
    [Test] procedure ReportExtension() begin Check(R.FromReportExt(1), R.FromReportExt(-1)); end;
    [Test] procedure FromCodeunit() var Good: Boolean; Bad: Boolean; begin Good := Row.TryLocal(1); Bad := Row.TryLocal(-1); Check(Good, Bad); end;
    [Test] procedure IntoVariant() begin Check(Row.IntoVariant(1), Row.IntoVariant(-1)); end;
}
