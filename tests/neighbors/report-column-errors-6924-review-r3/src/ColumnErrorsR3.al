// Neighbors of the round 3 fix of al-runner PR 11000: a column whose source is a call of a report procedure. The head serves the
// error of an Integer div by a zero Integer in the arguments and a non-collectible ErrorInfo with a Message
// (corpus pull request 2404, ColumnSourceErrorsArgs.al Arg_Report_Op, ColumnSourceErrorsMore.al *_ErrorInfo_Try). It keeps main's
// refusal for every other operator error (mod, Decimal and BigInteger division, Decimal div, an overflow, Duration division),
// in the arguments and in the body of the called procedure, and for a collectible ErrorInfo with a Message, with or without an
// ErrorBehavior(Collect) scope. Each test sets one kind of error and saves the report as Xml.
table 64200 "RC3 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Mode; Integer) { }
        field(3; Divisor; Integer) { }
        field(4; Num; Decimal) { }
        field(5; Den; Decimal) { }
        field(6; BigNum; BigInteger) { }
        field(7; BigDen; BigInteger) { }
        field(8; MaxInt; Integer) { }
        field(9; Span; Duration) { }
        field(11; ModDiv; Integer) { }
        field(12; DurDiv; Integer) { }
        field(13; ByteDiv; Integer) { }
        field(14; Den2; Decimal) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

report 64201 "RC3 Report"
{
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RC3 Row")
        {
            column(Id; Row.Id) { }
            column(IntDiv; TakeInt(Row.Id div Row.Divisor)) { }
            column(IntMod; TakeInt(Row.Id mod Row.ModDiv)) { }
            column(DecDiv; TakeDec(Row.Num / Row.Den)) { }
            column(DecIntDiv; TakeInt(Row.Num div Row.Den2)) { }
            column(BigDiv; TakeBig(Row.BigNum div Row.BigDen)) { }
            column(Over; TakeInt(Row.MaxInt + Row.Id)) { }
            column(DurDiv; TakeText(Format(Row.Span / Row.DurDiv))) { }
            column(ByteDiv; TakeInt(ByteOf(Row.Id) div Row.ByteDiv)) { }
            column(Body; TakeBody(Row.Mode)) { }
        }
    }

    procedure TakeInt(N: Integer): Text
    begin
        exit('I' + Format(N));
    end;

    procedure TakeDec(N: Decimal): Text
    begin
        exit('D' + Format(N));
    end;

    procedure TakeBig(N: BigInteger): Text
    begin
        exit('B' + Format(N));
    end;

    procedure ByteOf(N: Integer): Byte
    begin
        exit(N);
    end;

    procedure TakeText(T: Text): Text
    begin
        exit('T' + T);
    end;

    // Mode 1: a Decimal division by zero in the body, 2: Integer div, 3: Integer mod, 4: a collectible ErrorInfo with a Message,
    // 5: a collectible ErrorInfo with a Message inside an ErrorBehavior(Collect) procedure, 6: an ErrorInfo with a Message that
    // is not collectible, 7: a collectible ErrorInfo with no Message.
    procedure TakeBody(Mode: Integer): Text
    var
        Zero: Integer;
        Quotient: Decimal;
    begin
        case Mode of
            1:
                begin
                    Quotient := 5 / Zero;
                    exit(Format(Quotient));
                end;
            2:
                exit(Format(5 div Zero));
            3:
                exit(Format(5 mod Zero));
            4:
                RaiseInfo(true, 'collectible');
            5:
                CollectScope();
            6:
                RaiseInfo(false, 'plain');
            7:
                RaiseInfo(true, '');
        end;
        exit('ok');
    end;

    local procedure RaiseInfo(Collectible: Boolean; Message: Text)
    var
        Info: ErrorInfo;
    begin
        Info.Message := Message;
        Info.Collectible := Collectible;
        Error(Info);
    end;

    [ErrorBehavior(ErrorBehavior::Collect)]
    local procedure CollectScope()
    begin
        RaiseInfo(true, 'in a scope');
    end;
}

codeunit 64202 "RC3 Tests"
{
    Subtype = Test;

    [Test]
    procedure Arg_IntDiv_Zero()
    begin
        Check(Set(1, 0), 'Attempted to divide by zero.');
    end;

    [Test]
    procedure Arg_IntMod_Zero()
    begin
        Check(Set(2, 0), 'Attempted to divide by zero.');
    end;

    [Test]
    procedure Arg_DecimalDivide_Zero()
    begin
        Check(Set(3, 0), 'Attempted to divide by zero.');
    end;

    [Test]
    procedure Arg_DecimalDiv_Zero()
    begin
        Check(Set(4, 0), 'Attempted to divide by zero.');
    end;

    [Test]
    procedure Arg_BigIntegerDiv_Zero()
    begin
        Check(Set(5, 0), 'Attempted to divide by zero.');
    end;

    [Test]
    procedure Arg_IntegerOverflow()
    begin
        Check(Set(6, 0), 'Arithmetic operation resulted in an overflow.');
    end;

    [Test]
    procedure Arg_DurationDivide_Zero()
    begin
        Check(Set(7, 0), 'Attempted to divide by zero.');
    end;

    [Test]
    procedure Arg_ByteDiv_Zero()
    begin
        Check(Set(8, 0), 'Attempted to divide by zero.');
    end;

    [Test]
    procedure Body_DecimalDivide_Zero()
    begin
        Check(Set(9, 1), 'Attempted to divide by zero.');
    end;

    [Test]
    procedure Body_IntDiv_Zero()
    begin
        Check(Set(9, 2), 'Attempted to divide by zero.');
    end;

    [Test]
    procedure Body_IntMod_Zero()
    begin
        Check(Set(9, 3), 'Attempted to divide by zero.');
    end;

    [Test]
    procedure Info_Collectible_WithMessage()
    begin
        Check(Set(9, 4), 'collectible');
    end;

    [Test]
    procedure Info_CollectScope_WithMessage()
    begin
        Check(Set(9, 5), 'in a scope');
    end;

    [Test]
    procedure Info_NotCollectible_WithMessage()
    begin
        Check(Set(9, 6), 'plain');
    end;

    [Test]
    procedure Info_Collectible_NoMessage()
    begin
        Check(Set(9, 7), 'NavNCLDialogException');
    end;

    // Which column raises: 1 IntDiv, 2 IntMod, 3 DecDiv, 4 DecIntDiv, 5 BigDiv, 6 Over, 7 DurDiv, 8 ByteDiv, 9 Body. Every other
    // column of the row computes without an error.
    local procedure Set(Which: Integer; Mode: Integer): Integer
    var
        Row: Record "RC3 Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Divisor := 1;
        Row.ModDiv := 1;
        Row.DurDiv := 1;
        Row.ByteDiv := 1;
        Row.Den2 := 1;
        Row.Num := 1;
        Row.Den := 1;
        Row.BigNum := 1;
        Row.BigDen := 1;
        Row.Span := 1000;
        Row.Mode := Mode;
        case Which of
            1:
                Row.Divisor := 0;
            2:
                Row.ModDiv := 0;
            3:
                Row.Den := 0;
            4:
                Row.Den2 := 0;
            7:
                Row.DurDiv := 0;
            8:
                Row.ByteDiv := 0;
            5:
                Row.BigDen := 0;
            6:
                Row.MaxInt := 2147483647;
        end;
        Row.Insert();
        exit(Which);
    end;

    local procedure Check(Which: Integer; Expected: Text)
    var
        TempBlob: Codeunit "Temp Blob";
        OutStr: OutStream;
    begin
        TempBlob.CreateOutStream(OutStr);
        asserterror Report.SaveAs(Report::"RC3 Report", '', ReportFormat::Xml, OutStr);
        if StrPos(GetLastErrorText(), Expected) = 0 then
            Error('the error is "%1", expected a text with "%2" (case %3)', GetLastErrorText(), Expected, Which);
    end;
}
