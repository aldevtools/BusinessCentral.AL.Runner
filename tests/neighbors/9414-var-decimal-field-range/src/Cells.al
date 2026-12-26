// Generated from the cells of the corpus probe of assumption decimal-field-write-range.
table 50100 "FW Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
        field(3; Capt; Decimal) { Caption = 'Captioned'; }
        field(4; Max100; Decimal) { MaxValue = 100; }
        field(5; MinM100; Decimal) { MinValue = -100; }
        field(6; Dp02; Decimal) { DecimalPlaces = 0 : 2; }
        field(7; Dp00; Decimal) { DecimalPlaces = 0 : 0; }
        field(8; Blank; Decimal) { BlankZero = true; }
        field(9; Init; Decimal) { InitValue = 3; }
        field(10; AutoF; Decimal) { AutoFormatType = 1; }
        field(11; NoEdit; Decimal) { Editable = false; }
        field(12; MinMax; Decimal) { MinValue = 0; MaxValue = 100; }
        field(13; CaptDp; Decimal) { Caption = 'Both'; DecimalPlaces = 0 : 2; }
        field(14; Trig; Decimal)
        {
            trigger OnValidate()
            begin
                Id := 9;
            end;
        }
        field(15; Total; Decimal) { FieldClass = FlowField; CalcFormula = sum("FW Row".Amount); }
        field(16; Flt; Decimal) { FieldClass = FlowFilter; }
    }

    keys { key(PK; Id) { Clustered = true; } }

    procedure SetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    procedure OwnField(V: Decimal)
    begin
        SetTo(Amount, V);
    end;

    procedure OwnRec(V: Decimal)
    begin
        SetTo(Rec.Amount, V);
    end;
}

tableextension 50100 "FW Row Ext" extends "FW Row"
{
    fields
    {
        field(50100; ExtAmount; Decimal) { }
    }
}

table 50101 "FW Temp Row"
{
    TableType = Temporary;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
        field(3; Dp02; Decimal) { DecimalPlaces = 0 : 2; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

interface "FW Setter"
{
    procedure SetTo(var X: Decimal; V: Decimal);
}

codeunit 50102 "FW Host" implements "FW Setter"
{
    procedure SetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    [TryFunction]
    procedure TrySetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    [NonDebuggable]
    procedure SetToNonDebuggable(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    procedure SetToReturning(var X: Decimal; V: Decimal): Boolean
    begin
        X := V;
        exit(true);
    end;

    procedure SetBoth(var X: Decimal; var Y: Decimal; V: Decimal)
    begin
        X := V;
        Y := V;
    end;

    [NonDebuggable]
    procedure RowNonDebuggable(var Row: Record "FW Row"; V: Decimal)
    begin
        SetTo(Row.Amount, V);
    end;

    [TryFunction]
    procedure TryRowByValue(Row: Record "FW Row"; V: Decimal)
    begin
        SetTo(Row.Amount, V);
    end;

    [IntegrationEvent(false, false)]
    procedure OnIntegration(var X: Decimal; V: Decimal)
    begin
    end;

    [IntegrationEvent(true, false)]
    procedure OnWithSender(var X: Decimal; V: Decimal)
    begin
    end;

    [BusinessEvent(false)]
    local procedure OnBusiness(var X: Decimal; V: Decimal)
    begin
    end;

    procedure RaiseBusiness(var X: Decimal; V: Decimal)
    begin
        OnBusiness(X, V);
    end;

    [InternalEvent(false)]
    local procedure OnInternal(var X: Decimal; V: Decimal)
    begin
    end;

    procedure RaiseInternal(var X: Decimal; V: Decimal)
    begin
        OnInternal(X, V);
    end;
}

codeunit 50103 "FW Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"FW Host", 'OnIntegration', '', false, false)]
    local procedure SetOnIntegration(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"FW Host", 'OnWithSender', '', false, false)]
    local procedure SetOnWithSender(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"FW Host", 'OnBusiness', '', false, false)]
    local procedure SetOnBusiness(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"FW Host", 'OnInternal', '', false, false)]
    local procedure SetOnInternal(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;
}

page 50100 "FW Page"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "FW Row";

    procedure SetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    procedure CallHost(var Row: Record "FW Row"; V: Decimal)
    var
        Host: Codeunit "FW Host";
    begin
        Host.SetTo(Row.Amount, V);
    end;
}

report 50100 "FW Report"
{
    ProcessingOnly = true;
    ApplicationArea = All;
    UsageCategory = None;

    procedure SetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    procedure CallHost(var Row: Record "FW Row"; V: Decimal)
    var
        Host: Codeunit "FW Host";
    begin
        Host.SetTo(Row.Amount, V);
    end;
}

codeunit 50104 "FW Probe"
{
    var
        Host: Codeunit "FW Host";
        GRow: Record "FW Row";

    procedure Cell(Name: Text): Text
    var
        Result: TextBuilder;
        V: Decimal;
    begin
        foreach V in Values() do
            Result.Append(OneValue(Name, V) + ' | ');
        exit(Result.ToText());
    end;

    procedure TempCell(Name: Text): Text
    var
        TempRow: Record "FW Row" temporary;
        Result: TextBuilder;
        V: Decimal;
        Ok: Boolean;
    begin
        foreach V in Values() do begin
            Clear(TempRow);
            TempRow.Amount := 1;
            ClearLastError();
            Ok := TryRow(Name, V, TempRow);
            Result.Append(Outcome(Ok, TempRow.Amount) + ' | ');
        end;
        exit(Result.ToText());
    end;

    local procedure Values() L: List of [Decimal]
    begin
        L.Add(10000000000000000.0);
        L.Add(-10000000000000000.0);
        L.Add(999999999999999.991);
        L.Add(-999999999999999.995);
        L.Add(999999999999999.99);
    end;

    local procedure OneValue(Name: Text; V: Decimal): Text
    var
        Row: Record "FW Row";
        TT: Record "FW Temp Row";
        RR: RecordRef;
        FR: FieldRef;
        Field: Text;
        Ok: Boolean;
    begin
        GRow.Amount := 1;
        if Name.StartsWith('temptable ') then begin
            TT.Amount := 1;
            TT.Dp02 := 1;
            ClearLastError();
            Ok := TryTempTable(Name, V, TT);
            if Name.Contains('Dp02') then
                exit(Outcome(Ok, TT.Dp02));
            exit(Outcome(Ok, TT.Amount));
        end;
        if Name.StartsWith('property ') then begin
            // The field through a FieldRef: set to 1 before, read after.
            Field := Name.Split(' ').Get(2);
            RR.GetTable(Row);
            FR := RR.Field(FieldNo(Field));
            FR.Value := 1;
            RR.SetTable(Row);
            ClearLastError();
            Ok := TryProperty(Name, V, Row);
            RR.GetTable(Row);
            FR := RR.Field(FieldNo(Field));
            exit(Outcome(Ok, FR.Value()));
        end;
        Row.Amount := 1;
        ClearLastError();
        Ok := TryRow(Name, V, Row);
        exit(Outcome(Ok, Row.Amount));
    end;

    local procedure FieldNo(Field: Text): Integer
    var
        Names: List of [Text];
    begin
        if Field = 'ExtAmount' then
            exit(50100);
        Names.AddRange('Id', 'Amount', 'Capt', 'Max100', 'MinM100', 'Dp02', 'Dp00', 'Blank', 'Init', 'AutoF', 'NoEdit', 'MinMax', 'CaptDp', 'Trig', 'Total', 'Flt');
        exit(Names.IndexOf(Field));
    end;

    local procedure Outcome(Ok: Boolean; After: Decimal): Text
    var
        T: Text;
        Before: Text;
        Behind: Text;
    begin
        if Ok then
            exit(Show(After));
        T := GetLastErrorText();
        Before := 'The value of Decimal parameter  is outside of the permitted range. The current value is: ';
        Behind := '. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99.';
        if (GetLastErrorCode() = 'OutsidePermittedRange') and T.StartsWith(Before) and T.EndsWith(Behind) then
            exit('raises ' + CopyStr(T, StrLen(Before) + 1, StrLen(T) - StrLen(Before) - StrLen(Behind)) + ', ' + Show(After));
        exit('E: ' + T + ' [' + GetLastErrorCode() + '], ' + Show(After));
    end;

    // Format raises past the range, so such a value is shown divided by 10^15.
    local procedure Show(X: Decimal): Text
    begin
        if (X > 999999999999999.99) or (X < -999999999999999.99) then
            exit('big ' + Format(X / 1000000000000000.0, 0, 9) + ' e15');
        exit(Format(X, 0, 9));
    end;

    [TryFunction]
    local procedure TryRow(Name: Text; V: Decimal; var Row: Record "FW Row")
    begin
        case Name.Split(' ').Get(1) of
            'direct':
                Direct(Name, V, Row);
            'var':
                VarWrite(Name, Row.Amount, V);
            'route':
                Route(Name, V, Row);
            'text':
                Texts(Name, V, Row);
        end;
    end;

    local procedure Direct(Name: Text; V: Decimal; var Row: Record "FW Row")
    var
        L: List of [Decimal];
        M: Dictionary of [Integer, Decimal];
        RR: RecordRef;
        FR: FieldRef;
        A: Variant;
    begin
        L.Add(V);
        M.Add(1, V);
        case Name of
            'direct assign':
                Row.Amount := V;
            'direct plus':
                Row.Amount += V;
            'direct minus':
                Row.Amount -= -V;
            'direct times':
                Row.Amount *= V;
            'direct divide':
                Row.Amount /= 1 / V;
            'direct plus explicit':
                Row.Amount := Row.Amount + V;
            'direct minus explicit':
                Row.Amount := Row.Amount - (-V);
            'direct validate':
                Row.Validate(Amount, V);
            'direct fieldref value':
                begin
                    RR.GetTable(Row);
                    FR := RR.Field(2);
                    FR.Value := V;
                    RR.SetTable(Row);
                end;
            'direct fieldref validate':
                begin
                    RR.GetTable(Row);
                    FR := RR.Field(2);
                    FR.Validate(V);
                    RR.SetTable(Row);
                end;
            'direct variant':
                begin
                    A := V;
                    Row.Amount := A;
                end;
            'direct list get':
                L.Get(1, Row.Amount);
            'direct list get used':
                if not L.Get(1, Row.Amount) then
                    Row.Amount := LastErrorMark();
            'direct dictionary get':
                M.Get(1, Row.Amount);
            'direct dictionary get used':
                if not M.Get(1, Row.Amount) then
                    Row.Amount := LastErrorMark();
        end;
    end;

    // 7 when the last error is the range error, the mark of a Get that answered false; 8 for any other last error.
    local procedure LastErrorMark(): Decimal
    begin
        if GetLastErrorCode() = 'OutsidePermittedRange' then
            exit(7);
        exit(8);
    end;

    local procedure VarWrite(Name: Text; var X: Decimal; V: Decimal)
    var
        L: List of [Decimal];
        M: Dictionary of [Integer, Decimal];
        A: Variant;
        D: Decimal;
        I: Integer;
    begin
        L.Add(V);
        L.Add(V);
        M.Add(1, V);
        case Name of
            'var param':
                X := V;
            'var literal':
                X := -10000000000000000.0;
            'var local':
                begin
                    D := V;
                    X := D;
                end;
            'var expression':
                X := V + 0;
            'var negated':
                X := -V;
            'var function result':
                X := Same(V);
            'var variant':
                begin
                    A := V;
                    X := A;
                end;
            'var plus':
                X += V;
            'var minus':
                X -= -V;
            'var times':
                X *= V;
            'var divide':
                X /= 1 / V;
            'var plus reversed':
                X := V + X;
            'var list get':
                L.Get(1, X);
            'var list get second':
                L.Get(2, X);
            'var list get used':
                if not L.Get(1, X) then
                    X := LastErrorMark();
            'var dictionary get':
                M.Get(1, X);
            'var dictionary get used':
                if not M.Get(1, X) then
                    X := LastErrorMark();
            'var foreach':
                foreach X in L do;
            'var for':
                for X := V to V do;
            'var in range then past':
                begin
                    X := 5;
                    X := V;
                end;
            'var same then past':
                begin
                    X := 1;
                    X := V;
                end;
            'var clear then past':
                begin
                    Clear(X);
                    X := V;
                end;
            'var evaluate then past':
                begin
                    Evaluate(X, '4');
                    X := V;
                end;
            'var loop then past':
                begin
                    for I := 1 to 3 do
                        X := I;
                    X := V;
                end;
            'var past then back':
                begin
                    X := V;
                    X := 5;
                end;
            'var trapped then back':
                begin
                    if Host.TrySetTo(X, V) then;
                    X += 6;
                end;
            'var passed on':
                Host.SetTo(X, V);
            'var passed on twice':
                begin
                    Host.SetTo(X, 5);
                    Host.SetTo(X, V);
                end;
            'var passed on then past':
                begin
                    Host.SetTo(X, 5);
                    X := V;
                end;
        end;
    end;

    local procedure Same(V: Decimal): Decimal
    begin
        exit(V);
    end;

    [TryFunction]
    local procedure TryProperty(Name: Text; V: Decimal; var Row: Record "FW Row")
    begin
        case Name of
            'property Capt var':
                Host.SetTo(Row.Capt, V);
            'property Capt assign':
                Row.Capt := V;
            'property Max100 var':
                Host.SetTo(Row.Max100, V);
            'property Max100 assign':
                Row.Max100 := V;
            'property MinM100 var':
                Host.SetTo(Row.MinM100, V);
            'property MinM100 assign':
                Row.MinM100 := V;
            'property Dp02 var':
                Host.SetTo(Row.Dp02, V);
            'property Dp02 assign':
                Row.Dp02 := V;
            'property Dp00 var':
                Host.SetTo(Row.Dp00, V);
            'property Dp00 assign':
                Row.Dp00 := V;
            'property Blank var':
                Host.SetTo(Row.Blank, V);
            'property Blank assign':
                Row.Blank := V;
            'property Init var':
                Host.SetTo(Row.Init, V);
            'property Init assign':
                Row.Init := V;
            'property AutoF var':
                Host.SetTo(Row.AutoF, V);
            'property AutoF assign':
                Row.AutoF := V;
            'property NoEdit var':
                Host.SetTo(Row.NoEdit, V);
            'property NoEdit assign':
                Row.NoEdit := V;
            'property MinMax var':
                Host.SetTo(Row.MinMax, V);
            'property MinMax assign':
                Row.MinMax := V;
            'property CaptDp var':
                Host.SetTo(Row.CaptDp, V);
            'property CaptDp assign':
                Row.CaptDp := V;
            'property Trig var':
                Host.SetTo(Row.Trig, V);
            'property Trig assign':
                Row.Trig := V;
            'property Total var':
                Host.SetTo(Row.Total, V);
            'property Total assign':
                Row.Total := V;
            'property Flt var':
                Host.SetTo(Row.Flt, V);
            'property Flt assign':
                Row.Flt := V;
            'property ExtAmount var':
                Host.SetTo(Row.ExtAmount, V);
            'property ExtAmount assign':
                Row.ExtAmount := V;
        end;
    end;

    [TryFunction]
    local procedure TryTempTable(Name: Text; V: Decimal; var TT: Record "FW Temp Row")
    begin
        case Name of
            'temptable Amount var':
                Host.SetTo(TT.Amount, V);
            'temptable Amount assign':
                TT.Amount := V;
            'temptable Amount plus':
                TT.Amount += V;
            'temptable Dp02 var':
                Host.SetTo(TT.Dp02, V);
            'temptable Dp02 assign':
                TT.Dp02 := V;
        end;
    end;

    local procedure Route(Name: Text; V: Decimal; var Row: Record "FW Row")
    var
        Rows: array[2] of Record "FW Row";
        SetterI: Interface "FW Setter";
        SetterPage: Page "FW Page";
        SetterReport: Report "FW Report";
        D: Decimal;
    begin
        case Name of
            'route codeunit':
                Host.SetTo(Row.Amount, V);
            'route interface':
                begin
                    SetterI := Host;
                    SetterI.SetTo(Row.Amount, V);
                end;
            'route try statement':
                Host.TrySetTo(Row.Amount, V);
            'route try used':
                if not Host.TrySetTo(Row.Amount, V) then
                    Row.Amount += 1 + LastErrorMark();
            'route nondebuggable callee':
                Host.SetToNonDebuggable(Row.Amount, V);
            'route nondebuggable caller':
                Host.RowNonDebuggable(Row, V);
            'route returning':
                if Host.SetToReturning(Row.Amount, V) then;
            'route second parameter':
                Host.SetBoth(D, Row.Amount, V);
            'route integration event':
                Host.OnIntegration(Row.Amount, V);
            'route event with sender':
                Host.OnWithSender(Row.Amount, V);
            'route business event':
                Host.RaiseBusiness(Row.Amount, V);
            'route internal event':
                Host.RaiseInternal(Row.Amount, V);
            'route table callee':
                Row.SetTo(Row.Amount, V);
            'route table own field':
                Row.OwnField(V);
            'route table own rec':
                Row.OwnRec(V);
            'route page callee':
                SetterPage.SetTo(Row.Amount, V);
            'route page caller':
                SetterPage.CallHost(Row, V);
            'route report callee':
                SetterReport.SetTo(Row.Amount, V);
            'route report caller':
                SetterReport.CallHost(Row, V);
            'route record by value':
                if not Host.TryRowByValue(Row, V) then
                    Row.Amount := LastErrorMark();
            'route record array':
                begin
                    Rows[2].Amount := 1;
                    if not Host.TrySetTo(Rows[2].Amount, V) then
                        Row.Amount := 10 * Rows[2].Amount + LastErrorMark();
                end;
            'route global record':
                if not Host.TrySetTo(GRow.Amount, V) then
                    Row.Amount := 10 * GRow.Amount + LastErrorMark();
        end;
    end;

    local procedure Texts(Name: Text; V: Decimal; var Row: Record "FW Row")
    var
        D: Decimal;
        T: Text;
    begin
        case Name of
            'text format':
                T := Format(V);
            'text format 1':
                T := Format(V, 0, 1);
            'text format 2':
                T := Format(V, 0, 2);
            'text format 9':
                T := Format(V, 0, 9);
            'text format length':
                T := Format(V, 30);
            'text evaluate':
                Evaluate(D, Written(V), 9);
            'text evaluate 0':
                Evaluate(D, Written(V));
            'text evaluate used':
                if not Evaluate(D, Written(V), 9) then
                    Row.Amount := 6;
            'text evaluate field':
                Evaluate(Row.Amount, Written(V), 9);
        end;
    end;

    // The digits of a value of Values.
    local procedure Written(V: Decimal): Text
    begin
        case V of
            10000000000000000.0:
                exit('10000000000000000');
            -10000000000000000.0:
                exit('-10000000000000000');
            999999999999999.991:
                exit('999999999999999.991');
            -999999999999999.995:
                exit('-999999999999999.995');
        end;
        exit('999999999999999.99');
    end;
}

codeunit 50105 "FW Tests"
{
    // One test per cell of the probe. Each ends in an error with its readings for 1E16, -1E16, +.991, -.995 and the limit.
    Subtype = Test;

    var
        Probe: Codeunit "FW Probe";

    [Test]
    procedure DirectAssign()
    begin
        Error(Probe.Cell('direct assign'));
    end;

    [Test]
    procedure DirectPlus()
    begin
        Error(Probe.Cell('direct plus'));
    end;

    [Test]
    procedure DirectMinus()
    begin
        Error(Probe.Cell('direct minus'));
    end;

    [Test]
    procedure DirectTimes()
    begin
        Error(Probe.Cell('direct times'));
    end;

    [Test]
    procedure DirectDivide()
    begin
        Error(Probe.Cell('direct divide'));
    end;

    [Test]
    procedure DirectPlusExplicit()
    begin
        Error(Probe.Cell('direct plus explicit'));
    end;

    [Test]
    procedure DirectMinusExplicit()
    begin
        Error(Probe.Cell('direct minus explicit'));
    end;

    [Test]
    procedure DirectValidate()
    begin
        Error(Probe.Cell('direct validate'));
    end;

    [Test]
    procedure DirectFieldrefValue()
    begin
        Error(Probe.Cell('direct fieldref value'));
    end;

    [Test]
    procedure DirectFieldrefValidate()
    begin
        Error(Probe.Cell('direct fieldref validate'));
    end;

    [Test]
    procedure DirectVariant()
    begin
        Error(Probe.Cell('direct variant'));
    end;

    [Test]
    procedure DirectListGet()
    begin
        Error(Probe.Cell('direct list get'));
    end;

    [Test]
    procedure DirectListGetUsed()
    begin
        Error(Probe.Cell('direct list get used'));
    end;

    [Test]
    procedure DirectDictionaryGet()
    begin
        Error(Probe.Cell('direct dictionary get'));
    end;

    [Test]
    procedure DirectDictionaryGetUsed()
    begin
        Error(Probe.Cell('direct dictionary get used'));
    end;

    [Test]
    procedure VarParam()
    begin
        Error(Probe.Cell('var param'));
    end;

    [Test]
    procedure VarLiteral()
    begin
        Error(Probe.Cell('var literal'));
    end;

    [Test]
    procedure VarLocal()
    begin
        Error(Probe.Cell('var local'));
    end;

    [Test]
    procedure VarExpression()
    begin
        Error(Probe.Cell('var expression'));
    end;

    [Test]
    procedure VarNegated()
    begin
        Error(Probe.Cell('var negated'));
    end;

    [Test]
    procedure VarFunctionResult()
    begin
        Error(Probe.Cell('var function result'));
    end;

    [Test]
    procedure VarVariant()
    begin
        Error(Probe.Cell('var variant'));
    end;

    [Test]
    procedure VarPlus()
    begin
        Error(Probe.Cell('var plus'));
    end;

    [Test]
    procedure VarMinus()
    begin
        Error(Probe.Cell('var minus'));
    end;

    [Test]
    procedure VarTimes()
    begin
        Error(Probe.Cell('var times'));
    end;

    [Test]
    procedure VarDivide()
    begin
        Error(Probe.Cell('var divide'));
    end;

    [Test]
    procedure VarPlusReversed()
    begin
        Error(Probe.Cell('var plus reversed'));
    end;

    [Test]
    procedure VarListGet()
    begin
        Error(Probe.Cell('var list get'));
    end;

    [Test]
    procedure VarListGetSecond()
    begin
        Error(Probe.Cell('var list get second'));
    end;

    [Test]
    procedure VarListGetUsed()
    begin
        Error(Probe.Cell('var list get used'));
    end;

    [Test]
    procedure VarDictionaryGet()
    begin
        Error(Probe.Cell('var dictionary get'));
    end;

    [Test]
    procedure VarDictionaryGetUsed()
    begin
        Error(Probe.Cell('var dictionary get used'));
    end;

    [Test]
    procedure VarForeach()
    begin
        Error(Probe.Cell('var foreach'));
    end;

    [Test]
    procedure VarInRangeThenPast()
    begin
        Error(Probe.Cell('var in range then past'));
    end;

    [Test]
    procedure VarSameThenPast()
    begin
        Error(Probe.Cell('var same then past'));
    end;

    [Test]
    procedure VarClearThenPast()
    begin
        Error(Probe.Cell('var clear then past'));
    end;

    [Test]
    procedure VarEvaluateThenPast()
    begin
        Error(Probe.Cell('var evaluate then past'));
    end;

    [Test]
    procedure VarLoopThenPast()
    begin
        Error(Probe.Cell('var loop then past'));
    end;

    [Test]
    procedure VarPastThenBack()
    begin
        Error(Probe.Cell('var past then back'));
    end;

    [Test]
    procedure VarTrappedThenBack()
    begin
        Error(Probe.Cell('var trapped then back'));
    end;

    [Test]
    procedure VarPassedOn()
    begin
        Error(Probe.Cell('var passed on'));
    end;

    [Test]
    procedure VarPassedOnTwice()
    begin
        Error(Probe.Cell('var passed on twice'));
    end;

    [Test]
    procedure VarPassedOnThenPast()
    begin
        Error(Probe.Cell('var passed on then past'));
    end;

    [Test]
    procedure PropertyCaptVar()
    begin
        Error(Probe.Cell('property Capt var'));
    end;

    [Test]
    procedure PropertyCaptAssign()
    begin
        Error(Probe.Cell('property Capt assign'));
    end;

    [Test]
    procedure PropertyMax100Var()
    begin
        Error(Probe.Cell('property Max100 var'));
    end;

    [Test]
    procedure PropertyMax100Assign()
    begin
        Error(Probe.Cell('property Max100 assign'));
    end;

    [Test]
    procedure PropertyMinM100Var()
    begin
        Error(Probe.Cell('property MinM100 var'));
    end;

    [Test]
    procedure PropertyMinM100Assign()
    begin
        Error(Probe.Cell('property MinM100 assign'));
    end;

    [Test]
    procedure PropertyDp02Var()
    begin
        Error(Probe.Cell('property Dp02 var'));
    end;

    [Test]
    procedure PropertyDp02Assign()
    begin
        Error(Probe.Cell('property Dp02 assign'));
    end;

    [Test]
    procedure PropertyDp00Var()
    begin
        Error(Probe.Cell('property Dp00 var'));
    end;

    [Test]
    procedure PropertyDp00Assign()
    begin
        Error(Probe.Cell('property Dp00 assign'));
    end;

    [Test]
    procedure PropertyBlankVar()
    begin
        Error(Probe.Cell('property Blank var'));
    end;

    [Test]
    procedure PropertyBlankAssign()
    begin
        Error(Probe.Cell('property Blank assign'));
    end;

    [Test]
    procedure PropertyInitVar()
    begin
        Error(Probe.Cell('property Init var'));
    end;

    [Test]
    procedure PropertyInitAssign()
    begin
        Error(Probe.Cell('property Init assign'));
    end;

    [Test]
    procedure PropertyAutoFVar()
    begin
        Error(Probe.Cell('property AutoF var'));
    end;

    [Test]
    procedure PropertyAutoFAssign()
    begin
        Error(Probe.Cell('property AutoF assign'));
    end;

    [Test]
    procedure PropertyNoEditVar()
    begin
        Error(Probe.Cell('property NoEdit var'));
    end;

    [Test]
    procedure PropertyNoEditAssign()
    begin
        Error(Probe.Cell('property NoEdit assign'));
    end;

    [Test]
    procedure PropertyMinMaxVar()
    begin
        Error(Probe.Cell('property MinMax var'));
    end;

    [Test]
    procedure PropertyMinMaxAssign()
    begin
        Error(Probe.Cell('property MinMax assign'));
    end;

    [Test]
    procedure PropertyCaptDpVar()
    begin
        Error(Probe.Cell('property CaptDp var'));
    end;

    [Test]
    procedure PropertyCaptDpAssign()
    begin
        Error(Probe.Cell('property CaptDp assign'));
    end;

    [Test]
    procedure PropertyTrigVar()
    begin
        Error(Probe.Cell('property Trig var'));
    end;

    [Test]
    procedure PropertyTrigAssign()
    begin
        Error(Probe.Cell('property Trig assign'));
    end;

    [Test]
    procedure PropertyTotalVar()
    begin
        Error(Probe.Cell('property Total var'));
    end;

    [Test]
    procedure PropertyTotalAssign()
    begin
        Error(Probe.Cell('property Total assign'));
    end;

    [Test]
    procedure PropertyFltVar()
    begin
        Error(Probe.Cell('property Flt var'));
    end;

    [Test]
    procedure PropertyFltAssign()
    begin
        Error(Probe.Cell('property Flt assign'));
    end;

    [Test]
    procedure PropertyExtAmountVar()
    begin
        Error(Probe.Cell('property ExtAmount var'));
    end;

    [Test]
    procedure PropertyExtAmountAssign()
    begin
        Error(Probe.Cell('property ExtAmount assign'));
    end;

    [Test]
    procedure TemptableAmountVar()
    begin
        Error(Probe.Cell('temptable Amount var'));
    end;

    [Test]
    procedure TemptableAmountAssign()
    begin
        Error(Probe.Cell('temptable Amount assign'));
    end;

    [Test]
    procedure TemptableAmountPlus()
    begin
        Error(Probe.Cell('temptable Amount plus'));
    end;

    [Test]
    procedure TemptableDp02Var()
    begin
        Error(Probe.Cell('temptable Dp02 var'));
    end;

    [Test]
    procedure TemptableDp02Assign()
    begin
        Error(Probe.Cell('temptable Dp02 assign'));
    end;

    [Test]
    procedure RouteCodeunit()
    begin
        Error(Probe.Cell('route codeunit'));
    end;

    [Test]
    procedure RouteInterface()
    begin
        Error(Probe.Cell('route interface'));
    end;

    [Test]
    procedure RouteTryStatement()
    begin
        Error(Probe.Cell('route try statement'));
    end;

    [Test]
    procedure RouteTryUsed()
    begin
        Error(Probe.Cell('route try used'));
    end;

    [Test]
    procedure RouteNondebuggableCallee()
    begin
        Error(Probe.Cell('route nondebuggable callee'));
    end;

    [Test]
    procedure RouteNondebuggableCaller()
    begin
        Error(Probe.Cell('route nondebuggable caller'));
    end;

    [Test]
    procedure RouteReturning()
    begin
        Error(Probe.Cell('route returning'));
    end;

    [Test]
    procedure RouteSecondParameter()
    begin
        Error(Probe.Cell('route second parameter'));
    end;

    [Test]
    procedure RouteIntegrationEvent()
    begin
        Error(Probe.Cell('route integration event'));
    end;

    [Test]
    procedure RouteEventWithSender()
    begin
        Error(Probe.Cell('route event with sender'));
    end;

    [Test]
    procedure RouteBusinessEvent()
    begin
        Error(Probe.Cell('route business event'));
    end;

    [Test]
    procedure RouteInternalEvent()
    begin
        Error(Probe.Cell('route internal event'));
    end;

    [Test]
    procedure RouteTableCallee()
    begin
        Error(Probe.Cell('route table callee'));
    end;

    [Test]
    procedure RouteTableOwnField()
    begin
        Error(Probe.Cell('route table own field'));
    end;

    [Test]
    procedure RouteTableOwnRec()
    begin
        Error(Probe.Cell('route table own rec'));
    end;

    [Test]
    procedure RoutePageCallee()
    begin
        Error(Probe.Cell('route page callee'));
    end;

    [Test]
    procedure RoutePageCaller()
    begin
        Error(Probe.Cell('route page caller'));
    end;

    [Test]
    procedure RouteReportCallee()
    begin
        Error(Probe.Cell('route report callee'));
    end;

    [Test]
    procedure RouteReportCaller()
    begin
        Error(Probe.Cell('route report caller'));
    end;

    [Test]
    procedure RouteRecordByValue()
    begin
        Error(Probe.Cell('route record by value'));
    end;

    [Test]
    procedure RouteRecordArray()
    begin
        Error(Probe.Cell('route record array'));
    end;

    [Test]
    procedure RouteGlobalRecord()
    begin
        Error(Probe.Cell('route global record'));
    end;

    [Test]
    procedure TextFormat()
    begin
        Error(Probe.Cell('text format'));
    end;

    [Test]
    procedure TextFormat1()
    begin
        Error(Probe.Cell('text format 1'));
    end;

    [Test]
    procedure TextFormat2()
    begin
        Error(Probe.Cell('text format 2'));
    end;

    [Test]
    procedure TextFormat9()
    begin
        Error(Probe.Cell('text format 9'));
    end;

    [Test]
    procedure TextFormatLength()
    begin
        Error(Probe.Cell('text format length'));
    end;

    [Test]
    procedure TextEvaluate()
    begin
        Error(Probe.Cell('text evaluate'));
    end;

    [Test]
    procedure TextEvaluate0()
    begin
        Error(Probe.Cell('text evaluate 0'));
    end;

    [Test]
    procedure TextEvaluateUsed()
    begin
        Error(Probe.Cell('text evaluate used'));
    end;

    [Test]
    procedure TextEvaluateField()
    begin
        Error(Probe.Cell('text evaluate field'));
    end;

    [Test]
    procedure TempDirectAssign()
    begin
        Error(Probe.TempCell('direct assign'));
    end;

    [Test]
    procedure TempDirectTimes()
    begin
        Error(Probe.TempCell('direct times'));
    end;

    [Test]
    procedure TempDirectFieldrefValidate()
    begin
        Error(Probe.TempCell('direct fieldref validate'));
    end;

    [Test]
    procedure TempVarParam()
    begin
        Error(Probe.TempCell('var param'));
    end;

    [Test]
    procedure TempVarMinus()
    begin
        Error(Probe.TempCell('var minus'));
    end;

    [Test]
    procedure TempVarListGet()
    begin
        Error(Probe.TempCell('var list get'));
    end;

    [Test]
    procedure TempVarPassedOn()
    begin
        Error(Probe.TempCell('var passed on'));
    end;

    [Test]
    procedure TempRouteIntegrationEvent()
    begin
        Error(Probe.TempCell('route integration event'));
    end;
}

codeunit 50112 "FW For Tests"
{
    // Last, because main and the head refuse a for over a Decimal with a fraction.
    Subtype = Test;

    [Test]
    procedure VarFor()
    var
        Probe: Codeunit "FW Probe";
    begin
        Error(Probe.Cell('var for'));
    end;
}
