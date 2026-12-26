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
        field(18; Picture; Blob) { }
        field(17; Echo; Integer)
        {
            trigger OnValidate()
            begin
                Amount := Next;
            end;
        }
    }

    keys { key(PK; Id) { Clustered = true; } }

    var
        Next: Decimal;

    procedure SetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    procedure AssignOwn(V: Decimal)
    begin
        Amount := V;
    end;

    procedure AssignInTrigger(V: Decimal)
    begin
        Next := V;
        Validate(Echo, 1);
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
    procedure TryRowByValue(Row: Record "FW Row"; V: Decimal; var After: Decimal)
    begin
        SetTo(Row.Amount, V);
        After := Row.Amount;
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
        CopyAmount: Decimal;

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
        if Name.StartsWith('stored ') then
            exit(Stored(Name, V));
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
        GlobalLanguage(1033);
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
        Before := 'Der Wert des Decimal-Parameters  liegt außerhalb des zulässigen Bereichs. Der aktuelle Wert ist: ';
        Behind := '. Der zulässige Bereich ist: -999,999,999,999,999.99 bis 999,999,999,999,999.99.';
        if (GetLastErrorCode() = 'OutsidePermittedRange') and T.StartsWith(Before) and T.EndsWith(Behind) then
            exit('raises in German ' + CopyStr(T, StrLen(Before) + 1, StrLen(T) - StrLen(Before) - StrLen(Behind)) + ', ' + Show(After));
        Before := 'The value of Numeric parameter  is outside of the permitted range. The current value is: ';
        Behind := '. The permitted range is: from -999,999,999,999,999.99 to 999,999,999,999,999.99.';
        if (GetLastErrorCode() = 'OutsidePermittedRange') and T.StartsWith(Before) and T.EndsWith(Behind) then
            exit('raises for a Numeric ' + CopyStr(T, StrLen(Before) + 1, StrLen(T) - StrLen(Before) - StrLen(Behind)) + ', ' + Show(After));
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
            'other':
                Others(Name, V, Row);
            'holder':
                Holders(Name, V, Row);
            'loop':
                Loops(Name, V, Row);
            'biginteger':
                BigIntegers(Name, V, Row);
            'language':
                begin
                    GlobalLanguage(1031);
                    Languages(Name, V, Row);
                end;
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
            'direct validate variant':
                begin
                    A := V;
                    Row.Validate(Amount, A);
                end;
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
                for X := Round(V, 1) to Round(V, 1) do;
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
                if Host.TryRowByValue(Row, V, D) then
                    Row.Amount := D
                else
                    Row.Amount := LastErrorMark();
            'route record array':
                begin
                    Rows[2].Amount := 1;
                    if Host.TrySetTo(Rows[2].Amount, V) then
                        Row.Amount := Rows[2].Amount
                    else
                        Row.Amount := 10 * Rows[2].Amount + LastErrorMark();
                end;
            'route global record':
                if Host.TrySetTo(GRow.Amount, V) then
                    Row.Amount := GRow.Amount
                else
                    Row.Amount := 10 * GRow.Amount + LastErrorMark();
        end;
    end;

    // Writes into a field that no assignment does. A `var X: Variant` parameter takes no Decimal field: AL0133.
    local procedure Others(Name: Text; V: Decimal; var Row: Record "FW Row")
    var
        TempBlobRow: Record "FW Row" temporary;
        InStr: InStream;
        OutStr: OutStream;
        Sign: Text;
    begin
        if V < 0 then
            Sign := '-';
        case Name of
            'other modifyall temporary':
                begin
                    TempBlobRow.Amount := 1;
                    TempBlobRow.Insert();
                    TempBlobRow.ModifyAll(Amount, V);
                    TempBlobRow.FindFirst();
                    Row.Amount := TempBlobRow.Amount;
                end;
            'other outstream write':
                begin
                    TempBlobRow.Picture.CreateOutStream(OutStr);
                    OutStr.Write(V);
                end;
            'other instream read':
                begin
                    TempBlobRow.Picture.CreateOutStream(OutStr);
                    OutStr.Write(V);
                    TempBlobRow.Picture.CreateInStream(InStr);
                    InStr.Read(Row.Amount);
                end;
            'other evaluate 22 digits':
                Evaluate(Row.Amount, Sign + '1000000000000000000000', 9);
            'other evaluate groups':
                Evaluate(Row.Amount, Sign + '10,000,000,000,000,000');
        end;
    end;

    // Cells with stored rows. The error at the end rolls the rows back.
    local procedure Stored(Name: Text; V: Decimal): Text
    var
        After: Decimal;
        Ok: Boolean;
    begin
        After := 1;
        ClearLastError();
        asserterror
        begin
            StoredCell(Name, V, After);
            Ok := true;
            Error('done');
        end;
        exit(Outcome(Ok, After));
    end;

    // Two rows with the largest value in range, of the sign of V, or with 1 when V is in range. After is 3 when a value past the
    // range was read into the record and the next write starts.
    local procedure StoredCell(Name: Text; V: Decimal; var After: Decimal)
    var
        Row: Record "FW Row";
        Target: Record "FW Row";
        TempRow: Record "FW Row" temporary;
    begin
        Row.Amount := 1;
        if V > 999999999999999.99 then
            Row.Amount := 999999999999999.99;
        if V < 0 then
            Row.Amount := -999999999999999.99;
        Row.Id := 1;
        Row.Insert();
        Row.Id := 2;
        Row.Insert();
        case Name of
            'stored modifyall',
            'stored modifyall trigger',
            'stored modifyall no row':
                begin
                    if Name = 'stored modifyall no row' then
                        Row.SetRange(Id, 7);
                    Row.ModifyAll(Amount, V, Name = 'stored modifyall trigger');
                    Row.Reset();
                    Row.FindFirst();
                    After := Row.Amount;
                    exit;
                end;
            'stored calcfields',
            'stored calcfields assign':
                begin
                    Row.CalcFields(Total);
                    After := Row.Total;
                    if Name = 'stored calcfields assign' then begin
                        After := 3;
                        Target.Capt := Row.Total;
                        After := Target.Capt;
                    end;
                    exit;
                end;
            'stored autocalcfields':
                begin
                    Row.SetAutoCalcFields(Total);
                    Row.FindFirst();
                    After := Row.Total;
                    exit;
                end;
        end;
        Row.CalcSums(Amount);
        After := Row.Amount;
        case Name of
            'stored calcsums':
                exit;
        end;
        After := 3;
        case Name of
            'stored calcsums assign':
                Target.Amount := Row.Amount;
            'stored calcsums transferfields':
                Target.TransferFields(Row);
            'stored calcsums record assign':
                Target := Row;
            'stored calcsums insert':
                begin
                    Row.Id := 3;
                    Row.Insert();
                    Target.Get(3);
                end;
            'stored calcsums modify':
                begin
                    Row.FindFirst();
                    Target.Copy(Row);
                    Target.CalcSums(Amount);
                    Target.Modify();
                    Target.Get(Row.Id);
                end;
            'stored calcsums insert temporary':
                begin
                    TempRow.TransferFields(Row);
                    TempRow.Insert();
                    Clear(TempRow);
                    TempRow.FindFirst();
                    Target.Amount := 5;
                    Target.TransferFields(TempRow);
                end;
        end;
        After := Target.Amount;
    end;

    local procedure Holders(Name: Text; V: Decimal; var Row: Record "FW Row")
    var
        Rows: array[2] of Record "FW Row";
    begin
        Rows[2].Amount := 1;
        case Name of
            'holder global assign',
            'holder global plus',
            'holder global minus',
            'holder global validate':
                if TryGlobal(Name, V) then
                    Row.Amount := GRow.Amount
                else
                    Row.Amount := 10 * GRow.Amount + LastErrorMark();
            'holder table procedure':
                Row.AssignOwn(V);
            'holder table trigger':
                Row.AssignInTrigger(V);
            'holder by value assign',
            'holder by value plus',
            'holder by value validate',
            'holder by value fieldref':
                if TryByValue(Name, V, Row) then
                    Row.Amount := CopyAmount
                else
                    Row.Amount := LastErrorMark();
            else
                if TryElement(Name, V, Rows) then
                    Row.Amount := Rows[2].Amount
                else
                    Row.Amount := 10 * Rows[2].Amount + LastErrorMark();
        end;
    end;

    [TryFunction]
    local procedure TryGlobal(Name: Text; V: Decimal)
    begin
        case Name of
            'holder global assign':
                GRow.Amount := V;
            'holder global plus':
                GRow.Amount += V;
            'holder global minus':
                GRow.Amount -= -V;
            'holder global validate':
                GRow.Validate(Amount, V);
        end;
    end;

    [TryFunction]
    local procedure TryElement(Name: Text; V: Decimal; var Rows: array[2] of Record "FW Row")
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        case Name of
            'holder element assign':
                Rows[2].Amount := V;
            'holder element plus':
                Rows[2].Amount += V;
            'holder element validate':
                Rows[2].Validate(Amount, V);
            'holder element fieldref':
                begin
                    RR.GetTable(Rows[2]);
                    FR := RR.Field(2);
                    FR.Value := V;
                    RR.SetTable(Rows[2]);
                end;
        end;
    end;

    [TryFunction]
    local procedure TryByValue(Name: Text; V: Decimal; Row: Record "FW Row")
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        case Name of
            'holder by value assign':
                Row.Amount := V;
            'holder by value plus':
                Row.Amount += V;
            'holder by value validate':
                Row.Validate(Amount, V);
            'holder by value fieldref':
                begin
                    RR.GetTable(Row);
                    FR := RR.Field(2);
                    FR.Value := V;
                    RR.SetTable(Row);
                end;
        end;
        CopyAmount := Row.Amount;
    end;

    local procedure Loops(Name: Text; V: Decimal; var Row: Record "FW Row")
    begin
        case Name of
            'loop for field':
                for Row.Amount := Round(V, 1) to Round(V, 1) do;
            'loop for field step':
                for Row.Amount := 999999999999998.0 to 1000000000000001.0 do;
            'loop for field downto':
                for Row.Amount := -999999999999998.0 downto -1000000000000001.0 do;
            'loop for var step':
                ForUp(Row.Amount);
            'loop for var downto':
                ForDown(Row.Amount);
        end;
    end;

    local procedure ForUp(var X: Decimal)
    begin
        for X := 999999999999998.0 to 1000000000000001.0 do;
    end;

    local procedure ForDown(var X: Decimal)
    begin
        for X := -999999999999998.0 downto -1000000000000001.0 do;
    end;

    // The value is 10,000,000,000,000,000 with the sign of V.
    local procedure BigIntegers(Name: Text; V: Decimal; var Row: Record "FW Row")
    var
        RR: RecordRef;
        FR: FieldRef;
        B: BigInteger;
    begin
        B := 10000000000000000L;
        if V < 0 then
            B := -B;
        case Name of
            'biginteger assign':
                Row.Amount := B;
            'biginteger plus':
                Row.Amount += B;
            'biginteger validate':
                Row.Validate(Amount, B);
            'biginteger fieldref value':
                begin
                    RR.GetTable(Row);
                    FR := RR.Field(2);
                    FR.Value := B;
                    RR.SetTable(Row);
                end;
            'biginteger fieldref validate':
                begin
                    RR.GetTable(Row);
                    FR := RR.Field(2);
                    FR.Validate(B);
                    RR.SetTable(Row);
                end;
            'biginteger var':
                Host.SetTo(Row.Amount, B);
        end;
    end;

    // With the global language 1031 (German) at the write.
    local procedure Languages(Name: Text; V: Decimal; var Row: Record "FW Row")
    var
        L: List of [Decimal];
        T: Text;
    begin
        L.Add(V);
        case Name of
            'language assign':
                Row.Amount := V;
            'language plus':
                Row.Amount += V;
            'language validate':
                Row.Validate(Amount, V);
            'language var':
                Host.SetTo(Row.Amount, V);
            'language list get':
                L.Get(1, Row.Amount);
            'language format':
                begin
                    T := Format(V, 0, 9);
                    Evaluate(Row.Amount, T, 9);
                end;
        end;
    end;

    local procedure Texts(Name: Text; V: Decimal; var Row: Record "FW Row")
    var
        D: Decimal;
        T: Text;
    begin
        case Name of
            'text format':
                begin
                    T := Format(V);
                    Evaluate(Row.Amount, T.Trim());
                end;
            'text format 1':
                begin
                    T := Format(V, 0, 1);
                    Evaluate(Row.Amount, T.Trim());
                end;
            'text format 2':
                begin
                    T := Format(V, 0, 2);
                    Evaluate(Row.Amount, T.Trim());
                end;
            'text format 9':
                begin
                    T := Format(V, 0, 9);
                    Evaluate(Row.Amount, T, 9);
                end;
            'text format length':
                begin
                    T := Format(V, 30);
                    Evaluate(Row.Amount, T.Trim());
                end;
            'text evaluate':
                begin
                    Evaluate(D, Written(V), 9);
                    Row.Amount := D;
                end;
            'text evaluate 0':
                begin
                    Evaluate(D, Written(V));
                    Row.Amount := D;
                end;
            'text evaluate used':
                if Evaluate(D, Written(V), 9) then
                    Row.Amount := D
                else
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
    // One test per cell of the probe, against the readings of BC 28.5 for 1E16, -1E16, +.991, -.995 and the limit.
    Subtype = Test;

    var
        Probe: Codeunit "FW Probe";

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    [Test]
    procedure DirectAssign()
    begin
        Check(Probe.Cell('direct assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure DirectPlus()
    begin
        Check(Probe.Cell('direct plus'), 'raises 10,000,000,000,000,001, 1 | raises -9,999,999,999,999,999, 1 | raises 1,000,000,000,000,000.99, 1 | -999999999999998.995 | raises 1,000,000,000,000,000.99, 1 | ');
    end;

    [Test]
    procedure DirectMinus()
    begin
        Check(Probe.Cell('direct minus'), 'raises 10,000,000,000,000,001, 1 | raises -9,999,999,999,999,999, 1 | raises 1,000,000,000,000,000.99, 1 | -999999999999998.995 | raises 1,000,000,000,000,000.99, 1 | ');
    end;

    [Test]
    procedure DirectTimes()
    begin
        Check(Probe.Cell('direct times'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure DirectDivide()
    begin
        Check(Probe.Cell('direct divide'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 1,000,000,000,000,000, 1 | raises -1,000,000,000,000,000, 1 | raises 1,000,000,000,000,000, 1 | ');
    end;

    [Test]
    procedure DirectPlusExplicit()
    begin
        Check(Probe.Cell('direct plus explicit'), 'raises 10,000,000,000,000,001, 1 | raises -9,999,999,999,999,999, 1 | raises 1,000,000,000,000,000.99, 1 | -999999999999998.995 | raises 1,000,000,000,000,000.99, 1 | ');
    end;

    [Test]
    procedure DirectMinusExplicit()
    begin
        Check(Probe.Cell('direct minus explicit'), 'raises 10,000,000,000,000,001, 1 | raises -9,999,999,999,999,999, 1 | raises 1,000,000,000,000,000.99, 1 | -999999999999998.995 | raises 1,000,000,000,000,000.99, 1 | ');
    end;

    [Test]
    procedure DirectValidate()
    begin
        Check(Probe.Cell('direct validate'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure DirectValidateVariant()
    begin
        Check(Probe.Cell('direct validate variant'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure DirectFieldrefValue()
    begin
        Check(Probe.Cell('direct fieldref value'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure DirectFieldrefValidate()
    begin
        Check(Probe.Cell('direct fieldref validate'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure DirectVariant()
    begin
        Check(Probe.Cell('direct variant'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure DirectListGet()
    begin
        Check(Probe.Cell('direct list get'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure DirectListGetUsed()
    begin
        Check(Probe.Cell('direct list get used'), '7 | 7 | 7 | 7 | 999999999999999.99 | ');
    end;

    [Test]
    procedure DirectDictionaryGet()
    begin
        Check(Probe.Cell('direct dictionary get'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure DirectDictionaryGetUsed()
    begin
        Check(Probe.Cell('direct dictionary get used'), '7 | 7 | 7 | 7 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarParam()
    begin
        Check(Probe.Cell('var param'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarLiteral()
    begin
        Check(Probe.Cell('var literal'), 'raises -10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | ');
    end;

    [Test]
    procedure VarLocal()
    begin
        Check(Probe.Cell('var local'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarExpression()
    begin
        Check(Probe.Cell('var expression'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarNegated()
    begin
        Check(Probe.Cell('var negated'), 'raises -10,000,000,000,000,000, 1 | raises 10,000,000,000,000,000, 1 | raises -999,999,999,999,999.991, 1 | raises 999,999,999,999,999.995, 1 | -999999999999999.99 | ');
    end;

    [Test]
    procedure VarFunctionResult()
    begin
        Check(Probe.Cell('var function result'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarVariant()
    begin
        Check(Probe.Cell('var variant'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarPlus()
    begin
        Check(Probe.Cell('var plus'), 'raises 10,000,000,000,000,001, 1 | raises -9,999,999,999,999,999, 1 | raises 1,000,000,000,000,000.99, 1 | -999999999999998.995 | raises 1,000,000,000,000,000.99, 1 | ');
    end;

    [Test]
    procedure VarMinus()
    begin
        Check(Probe.Cell('var minus'), 'raises 10,000,000,000,000,001, 1 | raises -9,999,999,999,999,999, 1 | raises 1,000,000,000,000,000.99, 1 | -999999999999998.995 | raises 1,000,000,000,000,000.99, 1 | ');
    end;

    [Test]
    procedure VarTimes()
    begin
        Check(Probe.Cell('var times'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarDivide()
    begin
        Check(Probe.Cell('var divide'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 1,000,000,000,000,000, 1 | raises -1,000,000,000,000,000, 1 | raises 1,000,000,000,000,000, 1 | ');
    end;

    [Test]
    procedure VarPlusReversed()
    begin
        Check(Probe.Cell('var plus reversed'), 'raises 10,000,000,000,000,001, 1 | raises -9,999,999,999,999,999, 1 | raises 1,000,000,000,000,000.99, 1 | -999999999999998.995 | raises 1,000,000,000,000,000.99, 1 | ');
    end;

    [Test]
    procedure VarListGet()
    begin
        Check(Probe.Cell('var list get'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarListGetSecond()
    begin
        Check(Probe.Cell('var list get second'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarListGetUsed()
    begin
        Check(Probe.Cell('var list get used'), '7 | 7 | 7 | 7 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarDictionaryGet()
    begin
        Check(Probe.Cell('var dictionary get'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarDictionaryGetUsed()
    begin
        Check(Probe.Cell('var dictionary get used'), '7 | 7 | 7 | 7 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarForeach()
    begin
        Check(Probe.Cell('var foreach'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarFor()
    begin
        Check(Probe.Cell('var for'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 1,000,000,000,000,000, 1 | raises -1,000,000,000,000,000, 1 | raises 1,000,000,000,000,000, 1 | ');
    end;

    [Test]
    procedure VarInRangeThenPast()
    begin
        Check(Probe.Cell('var in range then past'), 'raises 10,000,000,000,000,000, 5 | raises -10,000,000,000,000,000, 5 | raises 999,999,999,999,999.991, 5 | raises -999,999,999,999,999.995, 5 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarSameThenPast()
    begin
        Check(Probe.Cell('var same then past'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarClearThenPast()
    begin
        Check(Probe.Cell('var clear then past'), 'raises 10,000,000,000,000,000, 0 | raises -10,000,000,000,000,000, 0 | raises 999,999,999,999,999.991, 0 | raises -999,999,999,999,999.995, 0 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarEvaluateThenPast()
    begin
        Check(Probe.Cell('var evaluate then past'), 'raises 10,000,000,000,000,000, 4 | raises -10,000,000,000,000,000, 4 | raises 999,999,999,999,999.991, 4 | raises -999,999,999,999,999.995, 4 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarLoopThenPast()
    begin
        Check(Probe.Cell('var loop then past'), 'raises 10,000,000,000,000,000, 3 | raises -10,000,000,000,000,000, 3 | raises 999,999,999,999,999.991, 3 | raises -999,999,999,999,999.995, 3 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarPastThenBack()
    begin
        Check(Probe.Cell('var past then back'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 5 | ');
    end;

    [Test]
    procedure VarTrappedThenBack()
    begin
        Check(Probe.Cell('var trapped then back'), '7 | 7 | 7 | 7 | raises 1,000,000,000,000,005.99, 999999999999999.99 | ');
    end;

    [Test]
    procedure VarPassedOn()
    begin
        Check(Probe.Cell('var passed on'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarPassedOnTwice()
    begin
        Check(Probe.Cell('var passed on twice'), 'raises 10,000,000,000,000,000, 5 | raises -10,000,000,000,000,000, 5 | raises 999,999,999,999,999.991, 5 | raises -999,999,999,999,999.995, 5 | 999999999999999.99 | ');
    end;

    [Test]
    procedure VarPassedOnThenPast()
    begin
        Check(Probe.Cell('var passed on then past'), 'raises 10,000,000,000,000,000, 5 | raises -10,000,000,000,000,000, 5 | raises 999,999,999,999,999.991, 5 | raises -999,999,999,999,999.995, 5 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyCaptVar()
    begin
        Check(Probe.Cell('property Capt var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyCaptAssign()
    begin
        Check(Probe.Cell('property Capt assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyMax100Var()
    begin
        Check(Probe.Cell('property Max100 var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyMax100Assign()
    begin
        Check(Probe.Cell('property Max100 assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyMinM100Var()
    begin
        Check(Probe.Cell('property MinM100 var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyMinM100Assign()
    begin
        Check(Probe.Cell('property MinM100 assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyDp02Var()
    begin
        Check(Probe.Cell('property Dp02 var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyDp02Assign()
    begin
        Check(Probe.Cell('property Dp02 assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyDp00Var()
    begin
        Check(Probe.Cell('property Dp00 var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyDp00Assign()
    begin
        Check(Probe.Cell('property Dp00 assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyBlankVar()
    begin
        Check(Probe.Cell('property Blank var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyBlankAssign()
    begin
        Check(Probe.Cell('property Blank assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyInitVar()
    begin
        Check(Probe.Cell('property Init var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyInitAssign()
    begin
        Check(Probe.Cell('property Init assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyAutoFVar()
    begin
        Check(Probe.Cell('property AutoF var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyAutoFAssign()
    begin
        Check(Probe.Cell('property AutoF assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyNoEditVar()
    begin
        Check(Probe.Cell('property NoEdit var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyNoEditAssign()
    begin
        Check(Probe.Cell('property NoEdit assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyMinMaxVar()
    begin
        Check(Probe.Cell('property MinMax var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyMinMaxAssign()
    begin
        Check(Probe.Cell('property MinMax assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyCaptDpVar()
    begin
        Check(Probe.Cell('property CaptDp var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyCaptDpAssign()
    begin
        Check(Probe.Cell('property CaptDp assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyTrigVar()
    begin
        Check(Probe.Cell('property Trig var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyTrigAssign()
    begin
        Check(Probe.Cell('property Trig assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyTotalVar()
    begin
        Check(Probe.Cell('property Total var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyTotalAssign()
    begin
        Check(Probe.Cell('property Total assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyFltVar()
    begin
        Check(Probe.Cell('property Flt var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyFltAssign()
    begin
        Check(Probe.Cell('property Flt assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyExtAmountVar()
    begin
        Check(Probe.Cell('property ExtAmount var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure PropertyExtAmountAssign()
    begin
        Check(Probe.Cell('property ExtAmount assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TemptableAmountVar()
    begin
        Check(Probe.Cell('temptable Amount var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TemptableAmountAssign()
    begin
        Check(Probe.Cell('temptable Amount assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TemptableAmountPlus()
    begin
        Check(Probe.Cell('temptable Amount plus'), 'raises 10,000,000,000,000,001, 1 | raises -9,999,999,999,999,999, 1 | raises 1,000,000,000,000,000.99, 1 | -999999999999998.995 | raises 1,000,000,000,000,000.99, 1 | ');
    end;

    [Test]
    procedure TemptableDp02Var()
    begin
        Check(Probe.Cell('temptable Dp02 var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TemptableDp02Assign()
    begin
        Check(Probe.Cell('temptable Dp02 assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteCodeunit()
    begin
        Check(Probe.Cell('route codeunit'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteInterface()
    begin
        Check(Probe.Cell('route interface'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteTryStatement()
    begin
        Check(Probe.Cell('route try statement'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteTryUsed()
    begin
        Check(Probe.Cell('route try used'), '9 | 9 | 9 | 9 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteNondebuggableCallee()
    begin
        Check(Probe.Cell('route nondebuggable callee'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteNondebuggableCaller()
    begin
        Check(Probe.Cell('route nondebuggable caller'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteReturning()
    begin
        Check(Probe.Cell('route returning'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteSecondParameter()
    begin
        Check(Probe.Cell('route second parameter'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteIntegrationEvent()
    begin
        Check(Probe.Cell('route integration event'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteEventWithSender()
    begin
        Check(Probe.Cell('route event with sender'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteBusinessEvent()
    begin
        Check(Probe.Cell('route business event'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteInternalEvent()
    begin
        Check(Probe.Cell('route internal event'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteTableCallee()
    begin
        Check(Probe.Cell('route table callee'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteTableOwnField()
    begin
        Check(Probe.Cell('route table own field'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteTableOwnRec()
    begin
        Check(Probe.Cell('route table own rec'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RoutePageCallee()
    begin
        Check(Probe.Cell('route page callee'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RoutePageCaller()
    begin
        Check(Probe.Cell('route page caller'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteReportCallee()
    begin
        Check(Probe.Cell('route report callee'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteReportCaller()
    begin
        Check(Probe.Cell('route report caller'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteRecordByValue()
    begin
        Check(Probe.Cell('route record by value'), '7 | 7 | 7 | 7 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteRecordArray()
    begin
        Check(Probe.Cell('route record array'), '17 | 17 | 17 | 17 | 999999999999999.99 | ');
    end;

    [Test]
    procedure RouteGlobalRecord()
    begin
        Check(Probe.Cell('route global record'), '17 | 17 | 17 | 17 | 999999999999999.99 | ');
    end;

    [Test]
    procedure OtherModifyallTemporary()
    begin
        Check(Probe.Cell('other modifyall temporary'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure OtherOutstreamWrite()
    begin
        Check(Probe.Cell('other outstream write'), 'raises for a Numeric 10,000,000,000,000,000, 1 | raises for a Numeric -10,000,000,000,000,000, 1 | raises for a Numeric 999,999,999,999,999.991, 1 | raises for a Numeric -999,999,999,999,999.995, 1 | 1 | ');
    end;

    [Test]
    procedure OtherInstreamRead()
    begin
        Check(Probe.Cell('other instream read'), 'raises for a Numeric 10,000,000,000,000,000, 1 | raises for a Numeric -10,000,000,000,000,000, 1 | raises for a Numeric 999,999,999,999,999.991, 1 | raises for a Numeric -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure OtherEvaluate22Digits()
    begin
        Check(Probe.Cell('other evaluate 22 digits'), 'E: The value "1000000000000000000000" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "-1000000000000000000000" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "1000000000000000000000" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "-1000000000000000000000" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "1000000000000000000000" can''t be evaluated into type Decimal. [Evaluate], 1 | ');
    end;

    [Test]
    procedure OtherEvaluateGroups()
    begin
        Check(Probe.Cell('other evaluate groups'), 'E: The value "10,000,000,000,000,000" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "-10,000,000,000,000,000" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "10,000,000,000,000,000" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "-10,000,000,000,000,000" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "10,000,000,000,000,000" can''t be evaluated into type Decimal. [Evaluate], 1 | ');
    end;

    [Test]
    procedure StoredModifyall()
    begin
        Check(Probe.Cell('stored modifyall'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure StoredModifyallTrigger()
    begin
        Check(Probe.Cell('stored modifyall trigger'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure StoredModifyallNoRow()
    begin
        Check(Probe.Cell('stored modifyall no row'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 1 | ');
    end;

    [Test]
    procedure StoredCalcfields()
    begin
        Check(Probe.Cell('stored calcfields'), 'big 1.99999999999999998 e15 | big -1.99999999999999998 e15 | big 1.99999999999999998 e15 | big -1.99999999999999998 e15 | 2 | ');
    end;

    [Test]
    procedure StoredCalcfieldsAssign()
    begin
        Check(Probe.Cell('stored calcfields assign'), 'raises 1,999,999,999,999,999.98, 3 | raises -1,999,999,999,999,999.98, 3 | raises 1,999,999,999,999,999.98, 3 | raises -1,999,999,999,999,999.98, 3 | 2 | ');
    end;

    [Test]
    procedure StoredAutocalcfields()
    begin
        Check(Probe.Cell('stored autocalcfields'), 'big 1.99999999999999998 e15 | big -1.99999999999999998 e15 | big 1.99999999999999998 e15 | big -1.99999999999999998 e15 | 2 | ');
    end;

    [Test]
    procedure StoredCalcsums()
    begin
        Check(Probe.Cell('stored calcsums'), 'big 1.99999999999999998 e15 | big -1.99999999999999998 e15 | big 1.99999999999999998 e15 | big -1.99999999999999998 e15 | 2 | ');
    end;

    [Test]
    procedure StoredCalcsumsAssign()
    begin
        Check(Probe.Cell('stored calcsums assign'), 'raises 1,999,999,999,999,999.98, 3 | raises -1,999,999,999,999,999.98, 3 | raises 1,999,999,999,999,999.98, 3 | raises -1,999,999,999,999,999.98, 3 | 2 | ');
    end;

    [Test]
    procedure StoredCalcsumsTransferfields()
    begin
        Check(Probe.Cell('stored calcsums transferfields'), 'big 1.99999999999999998 e15 | big -1.99999999999999998 e15 | big 1.99999999999999998 e15 | big -1.99999999999999998 e15 | 2 | ');
    end;

    [Test]
    procedure StoredCalcsumsRecordAssign()
    begin
        Check(Probe.Cell('stored calcsums record assign'), 'big 1.99999999999999998 e15 | big -1.99999999999999998 e15 | big 1.99999999999999998 e15 | big -1.99999999999999998 e15 | 2 | ');
    end;

    [Test]
    procedure StoredCalcsumsInsert()
    begin
        Check(Probe.Cell('stored calcsums insert'), 'raises 1,999,999,999,999,999.98, 3 | raises -1,999,999,999,999,999.98, 3 | raises 1,999,999,999,999,999.98, 3 | raises -1,999,999,999,999,999.98, 3 | 2 | ');
    end;

    [Test]
    procedure StoredCalcsumsModify()
    begin
        Check(Probe.Cell('stored calcsums modify'), 'raises 1,999,999,999,999,999.98, 3 | raises -1,999,999,999,999,999.98, 3 | raises 1,999,999,999,999,999.98, 3 | raises -1,999,999,999,999,999.98, 3 | 2 | ');
    end;

    [Test]
    procedure StoredCalcsumsInsertTemporary()
    begin
        Check(Probe.Cell('stored calcsums insert temporary'), 'big 1.99999999999999998 e15 | big -1.99999999999999998 e15 | big 1.99999999999999998 e15 | big -1.99999999999999998 e15 | 2 | ');
    end;

    [Test]
    procedure HolderGlobalAssign()
    begin
        Check(Probe.Cell('holder global assign'), '17 | 17 | 17 | 17 | 999999999999999.99 | ');
    end;

    [Test]
    procedure HolderGlobalPlus()
    begin
        Check(Probe.Cell('holder global plus'), '17 | 17 | 17 | -999999999999998.995 | 17 | ');
    end;

    [Test]
    procedure HolderGlobalMinus()
    begin
        Check(Probe.Cell('holder global minus'), '17 | 17 | 17 | -999999999999998.995 | 17 | ');
    end;

    [Test]
    procedure HolderGlobalValidate()
    begin
        Check(Probe.Cell('holder global validate'), '17 | 17 | 17 | 17 | 999999999999999.99 | ');
    end;

    [Test]
    procedure HolderTableProcedure()
    begin
        Check(Probe.Cell('holder table procedure'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure HolderTableTrigger()
    begin
        Check(Probe.Cell('holder table trigger'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure HolderByValueAssign()
    begin
        Check(Probe.Cell('holder by value assign'), '7 | 7 | 7 | 7 | 999999999999999.99 | ');
    end;

    [Test]
    procedure HolderByValuePlus()
    begin
        Check(Probe.Cell('holder by value plus'), '7 | 7 | 7 | -999999999999998.995 | 7 | ');
    end;

    [Test]
    procedure HolderByValueValidate()
    begin
        Check(Probe.Cell('holder by value validate'), '7 | 7 | 7 | 7 | 999999999999999.99 | ');
    end;

    [Test]
    procedure HolderByValueFieldref()
    begin
        Check(Probe.Cell('holder by value fieldref'), '7 | 7 | 7 | 7 | 999999999999999.99 | ');
    end;

    [Test]
    procedure HolderElementAssign()
    begin
        Check(Probe.Cell('holder element assign'), '17 | 17 | 17 | 17 | 999999999999999.99 | ');
    end;

    [Test]
    procedure HolderElementPlus()
    begin
        Check(Probe.Cell('holder element plus'), '17 | 17 | 17 | -999999999999998.995 | 17 | ');
    end;

    [Test]
    procedure HolderElementValidate()
    begin
        Check(Probe.Cell('holder element validate'), '17 | 17 | 17 | 17 | 999999999999999.99 | ');
    end;

    [Test]
    procedure HolderElementFieldref()
    begin
        Check(Probe.Cell('holder element fieldref'), '17 | 17 | 17 | 17 | 999999999999999.99 | ');
    end;

    [Test]
    procedure LoopForField()
    begin
        Check(Probe.Cell('loop for field'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 1,000,000,000,000,000, 1 | raises -1,000,000,000,000,000, 1 | raises 1,000,000,000,000,000, 1 | ');
    end;

    [Test]
    procedure LoopForFieldStep()
    begin
        Check(Probe.Cell('loop for field step'), 'raises 1,000,000,000,000,000, 999999999999999 | raises 1,000,000,000,000,000, 999999999999999 | raises 1,000,000,000,000,000, 999999999999999 | raises 1,000,000,000,000,000, 999999999999999 | raises 1,000,000,000,000,000, 999999999999999 | ');
    end;

    [Test]
    procedure LoopForFieldDownto()
    begin
        Check(Probe.Cell('loop for field downto'), 'raises -1,000,000,000,000,000, -999999999999999 | raises -1,000,000,000,000,000, -999999999999999 | raises -1,000,000,000,000,000, -999999999999999 | raises -1,000,000,000,000,000, -999999999999999 | raises -1,000,000,000,000,000, -999999999999999 | ');
    end;

    [Test]
    procedure LoopForVarStep()
    begin
        Check(Probe.Cell('loop for var step'), 'raises 1,000,000,000,000,000, 999999999999999 | raises 1,000,000,000,000,000, 999999999999999 | raises 1,000,000,000,000,000, 999999999999999 | raises 1,000,000,000,000,000, 999999999999999 | raises 1,000,000,000,000,000, 999999999999999 | ');
    end;

    [Test]
    procedure LoopForVarDownto()
    begin
        Check(Probe.Cell('loop for var downto'), 'raises -1,000,000,000,000,000, -999999999999999 | raises -1,000,000,000,000,000, -999999999999999 | raises -1,000,000,000,000,000, -999999999999999 | raises -1,000,000,000,000,000, -999999999999999 | raises -1,000,000,000,000,000, -999999999999999 | ');
    end;

    [Test]
    procedure BigintegerAssign()
    begin
        Check(Probe.Cell('biginteger assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 10,000,000,000,000,000, 1 | ');
    end;

    [Test]
    procedure BigintegerPlus()
    begin
        Check(Probe.Cell('biginteger plus'), 'raises 10,000,000,000,000,001, 1 | raises -9,999,999,999,999,999, 1 | raises 10,000,000,000,000,001, 1 | raises -9,999,999,999,999,999, 1 | raises 10,000,000,000,000,001, 1 | ');
    end;

    [Test]
    procedure BigintegerValidate()
    begin
        Check(Probe.Cell('biginteger validate'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 10,000,000,000,000,000, 1 | ');
    end;

    [Test]
    procedure BigintegerFieldrefValue()
    begin
        Check(Probe.Cell('biginteger fieldref value'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 10,000,000,000,000,000, 1 | ');
    end;

    [Test]
    procedure BigintegerFieldrefValidate()
    begin
        Check(Probe.Cell('biginteger fieldref validate'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 10,000,000,000,000,000, 1 | ');
    end;

    [Test]
    procedure BigintegerVar()
    begin
        Check(Probe.Cell('biginteger var'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 10,000,000,000,000,000, 1 | ');
    end;

    [Test]
    procedure LanguageAssign()
    begin
        Check(Probe.Cell('language assign'), 'raises in German 10,000,000,000,000,000, 1 | raises in German -10,000,000,000,000,000, 1 | raises in German 999,999,999,999,999.991, 1 | raises in German -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure LanguagePlus()
    begin
        Check(Probe.Cell('language plus'), 'raises in German 10,000,000,000,000,001, 1 | raises in German -9,999,999,999,999,999, 1 | raises in German 1,000,000,000,000,000.99, 1 | -999999999999998.995 | raises in German 1,000,000,000,000,000.99, 1 | ');
    end;

    [Test]
    procedure LanguageValidate()
    begin
        Check(Probe.Cell('language validate'), 'raises in German 10,000,000,000,000,000, 1 | raises in German -10,000,000,000,000,000, 1 | raises in German 999,999,999,999,999.991, 1 | raises in German -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure LanguageVar()
    begin
        Check(Probe.Cell('language var'), 'raises in German 10,000,000,000,000,000, 1 | raises in German -10,000,000,000,000,000, 1 | raises in German 999,999,999,999,999.991, 1 | raises in German -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure LanguageListGet()
    begin
        Check(Probe.Cell('language list get'), 'raises in German 10,000,000,000,000,000, 1 | raises in German -10,000,000,000,000,000, 1 | raises in German 999,999,999,999,999.991, 1 | raises in German -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure LanguageFormat()
    begin
        Check(Probe.Cell('language format'), 'raises in German 10,000,000,000,000,000, 1 | raises in German -10,000,000,000,000,000, 1 | raises in German 999,999,999,999,999.991, 1 | raises in German -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TextFormat()
    begin
        Check(Probe.Cell('text format'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TextFormat1()
    begin
        Check(Probe.Cell('text format 1'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TextFormat2()
    begin
        Check(Probe.Cell('text format 2'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TextFormat9()
    begin
        Check(Probe.Cell('text format 9'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TextFormatLength()
    begin
        Check(Probe.Cell('text format length'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TextEvaluate()
    begin
        Check(Probe.Cell('text evaluate'), 'E: The value "10000000000000000" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "-10000000000000000" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "999999999999999.991" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "-999999999999999.995" can''t be evaluated into type Decimal. [Evaluate], 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TextEvaluate0()
    begin
        Check(Probe.Cell('text evaluate 0'), 'E: The value "10000000000000000" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "-10000000000000000" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "999999999999999.991" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "-999999999999999.995" can''t be evaluated into type Decimal. [Evaluate], 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TextEvaluateUsed()
    begin
        Check(Probe.Cell('text evaluate used'), '6 | 6 | 6 | 6 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TextEvaluateField()
    begin
        Check(Probe.Cell('text evaluate field'), 'E: The value "10000000000000000" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "-10000000000000000" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "999999999999999.991" can''t be evaluated into type Decimal. [Evaluate], 1 | E: The value "-999999999999999.995" can''t be evaluated into type Decimal. [Evaluate], 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TempDirectAssign()
    begin
        Check(Probe.TempCell('direct assign'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TempDirectTimes()
    begin
        Check(Probe.TempCell('direct times'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TempDirectFieldrefValidate()
    begin
        Check(Probe.TempCell('direct fieldref validate'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TempVarParam()
    begin
        Check(Probe.TempCell('var param'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TempVarMinus()
    begin
        Check(Probe.TempCell('var minus'), 'raises 10,000,000,000,000,001, 1 | raises -9,999,999,999,999,999, 1 | raises 1,000,000,000,000,000.99, 1 | -999999999999998.995 | raises 1,000,000,000,000,000.99, 1 | ');
    end;

    [Test]
    procedure TempVarListGet()
    begin
        Check(Probe.TempCell('var list get'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TempVarPassedOn()
    begin
        Check(Probe.TempCell('var passed on'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;

    [Test]
    procedure TempRouteIntegrationEvent()
    begin
        Check(Probe.TempCell('route integration event'), 'raises 10,000,000,000,000,000, 1 | raises -10,000,000,000,000,000, 1 | raises 999,999,999,999,999.991, 1 | raises -999,999,999,999,999.995, 1 | 999999999999999.99 | ');
    end;
}
