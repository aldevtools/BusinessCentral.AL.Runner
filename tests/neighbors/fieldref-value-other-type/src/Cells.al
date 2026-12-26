codeunit 78801 "FC Cells"
{
    // One value into one field, each call on a fresh RecordRef of ALT Universal in a TryFunction: r SetRange(X), f SetFilter('%1', X),
    // v Value := X, d Validate(X), each with the typed value (t) and with a Variant that holds it (v).
    var
        Failed: Boolean;

    procedure FieldNo(Name: Text): Integer
    begin
        case Name of
            'Integer':
                exit(3);
            'BigInteger':
                exit(4);
            'Decimal':
                exit(5);
            'Duration':
                exit(11);
            'Boolean':
                exit(2);
            'Option':
                exit(14);
            'Enum':
                exit(15);
            'Date':
                exit(8);
            'Time':
                exit(9);
            'DateTime':
                exit(10);
            'Guid':
                exit(12);
            'Code':
                exit(7);
            'Text':
                exit(6);
        end;
    end;

    // The outcome of the call M: "ok: <reading>" (a filter: GetFilter(); a value: Format(Value, 0, 9)) or "E: <text> | <code>".
    procedure Outcome(var F: FieldRef; M: Text; Ok: Boolean): Text
    begin
        if not Ok then
            exit('E: ' + GetLastErrorText() + ' | ' + GetLastErrorCode());
        if M in ['r', 'f'] then
            exit('ok: ' + F.GetFilter());
        exit('ok: ' + Format(F.Value, 0, 9));
    end;

    // The eight outcomes of one cell in one line: the outcome of the filters, " / " and that of the writes when they differ (a filter
    // reads otherwise than a value), and behind it each call that gives something else than the first of its kind.
    procedure Merge(R: array[4, 2] of Text): Text
    var
        Methods: Text;
        Result: Text;
        I: Integer;
        J: Integer;
        First: Integer;
    begin
        Methods := 'rfvd';
        Result := R[1, 1];
        if R[3, 1] <> R[1, 1] then
            Result += ' / ' + R[3, 1];
        for I := 1 to 4 do
            for J := 1 to 2 do begin
                First := 1 + 2 * ((I - 1) div 2);
                if R[I, J] <> R[First, 1] then
                    Result += ' ~ ' + CopyStr(Methods, I, 1) + CopyStr('tv', J, 1) + ' ' + R[I, J];
            end;
        exit(Result);
    end;

    [TryFunction]
    procedure TryBool(var F: FieldRef; M: Text; X: Boolean)
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    procedure Bool(Field: Text; X: Boolean): Text
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
        R: array[4, 2] of Text;
        M: Text;
        I: Integer;
    begin
        V := X;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            Fresh(Rec, F, Field);
            Failed := not TryBool(F, M, X);
            R[I, 1] := Outcome(F, M, not Failed);
            Fresh(Rec, F, Field);
            Failed := not TryVar(F, M, V);
            R[I, 2] := Outcome(F, M, not Failed);
        end;
        exit(Merge(R));
    end;

    [TryFunction]
    procedure TryInt(var F: FieldRef; M: Text; X: Integer)
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    procedure Int(Field: Text; X: Integer): Text
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
        R: array[4, 2] of Text;
        M: Text;
        I: Integer;
    begin
        V := X;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            Fresh(Rec, F, Field);
            Failed := not TryInt(F, M, X);
            R[I, 1] := Outcome(F, M, not Failed);
            Fresh(Rec, F, Field);
            Failed := not TryVar(F, M, V);
            R[I, 2] := Outcome(F, M, not Failed);
        end;
        exit(Merge(R));
    end;

    [TryFunction]
    procedure TryBig(var F: FieldRef; M: Text; X: BigInteger)
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    procedure Big(Field: Text; X: BigInteger): Text
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
        R: array[4, 2] of Text;
        M: Text;
        I: Integer;
    begin
        V := X;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            Fresh(Rec, F, Field);
            Failed := not TryBig(F, M, X);
            R[I, 1] := Outcome(F, M, not Failed);
            Fresh(Rec, F, Field);
            Failed := not TryVar(F, M, V);
            R[I, 2] := Outcome(F, M, not Failed);
        end;
        exit(Merge(R));
    end;

    [TryFunction]
    procedure TryDec(var F: FieldRef; M: Text; X: Decimal)
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    procedure Dec(Field: Text; X: Decimal): Text
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
        R: array[4, 2] of Text;
        M: Text;
        I: Integer;
    begin
        V := X;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            Fresh(Rec, F, Field);
            Failed := not TryDec(F, M, X);
            R[I, 1] := Outcome(F, M, not Failed);
            Fresh(Rec, F, Field);
            Failed := not TryVar(F, M, V);
            R[I, 2] := Outcome(F, M, not Failed);
        end;
        exit(Merge(R));
    end;

    [TryFunction]
    procedure TryOpt(var F: FieldRef; M: Text; X: Option " ",One,Two)
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    procedure Opt(Field: Text; X: Option " ",One,Two): Text
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
        R: array[4, 2] of Text;
        M: Text;
        I: Integer;
    begin
        V := X;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            Fresh(Rec, F, Field);
            Failed := not TryOpt(F, M, X);
            R[I, 1] := Outcome(F, M, not Failed);
            Fresh(Rec, F, Field);
            Failed := not TryVar(F, M, V);
            R[I, 2] := Outcome(F, M, not Failed);
        end;
        exit(Merge(R));
    end;

    [TryFunction]
    procedure TryEnum(var F: FieldRef; M: Text; X: Enum "FC Status")
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    procedure Enum(Field: Text; X: Enum "FC Status"): Text
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
        R: array[4, 2] of Text;
        M: Text;
        I: Integer;
    begin
        V := X;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            Fresh(Rec, F, Field);
            Failed := not TryEnum(F, M, X);
            R[I, 1] := Outcome(F, M, not Failed);
            Fresh(Rec, F, Field);
            Failed := not TryVar(F, M, V);
            R[I, 2] := Outcome(F, M, not Failed);
        end;
        exit(Merge(R));
    end;

    [TryFunction]
    procedure TryChr(var F: FieldRef; M: Text; X: Char)
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    procedure Chr(Field: Text; X: Char): Text
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
        R: array[4, 2] of Text;
        M: Text;
        I: Integer;
    begin
        V := X;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            Fresh(Rec, F, Field);
            Failed := not TryChr(F, M, X);
            R[I, 1] := Outcome(F, M, not Failed);
            Fresh(Rec, F, Field);
            Failed := not TryVar(F, M, V);
            R[I, 2] := Outcome(F, M, not Failed);
        end;
        exit(Merge(R));
    end;

    [TryFunction]
    procedure TryByt(var F: FieldRef; M: Text; X: Byte)
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    procedure Byt(Field: Text; X: Byte): Text
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
        R: array[4, 2] of Text;
        M: Text;
        I: Integer;
    begin
        V := X;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            Fresh(Rec, F, Field);
            Failed := not TryByt(F, M, X);
            R[I, 1] := Outcome(F, M, not Failed);
            Fresh(Rec, F, Field);
            Failed := not TryVar(F, M, V);
            R[I, 2] := Outcome(F, M, not Failed);
        end;
        exit(Merge(R));
    end;

    [TryFunction]
    procedure TryDat(var F: FieldRef; M: Text; X: Date)
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    procedure Dat(Field: Text; X: Date): Text
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
        R: array[4, 2] of Text;
        M: Text;
        I: Integer;
    begin
        V := X;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            Fresh(Rec, F, Field);
            Failed := not TryDat(F, M, X);
            R[I, 1] := Outcome(F, M, not Failed);
            Fresh(Rec, F, Field);
            Failed := not TryVar(F, M, V);
            R[I, 2] := Outcome(F, M, not Failed);
        end;
        exit(Merge(R));
    end;

    [TryFunction]
    procedure TryTim(var F: FieldRef; M: Text; X: Time)
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    procedure Tim(Field: Text; X: Time): Text
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
        R: array[4, 2] of Text;
        M: Text;
        I: Integer;
    begin
        V := X;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            Fresh(Rec, F, Field);
            Failed := not TryTim(F, M, X);
            R[I, 1] := Outcome(F, M, not Failed);
            Fresh(Rec, F, Field);
            Failed := not TryVar(F, M, V);
            R[I, 2] := Outcome(F, M, not Failed);
        end;
        exit(Merge(R));
    end;

    [TryFunction]
    procedure TryDT(var F: FieldRef; M: Text; X: DateTime)
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    procedure DT(Field: Text; X: DateTime): Text
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
        R: array[4, 2] of Text;
        M: Text;
        I: Integer;
    begin
        V := X;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            Fresh(Rec, F, Field);
            Failed := not TryDT(F, M, X);
            R[I, 1] := Outcome(F, M, not Failed);
            Fresh(Rec, F, Field);
            Failed := not TryVar(F, M, V);
            R[I, 2] := Outcome(F, M, not Failed);
        end;
        exit(Merge(R));
    end;

    [TryFunction]
    procedure TryDur(var F: FieldRef; M: Text; X: Duration)
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    procedure Dur(Field: Text; X: Duration): Text
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
        R: array[4, 2] of Text;
        M: Text;
        I: Integer;
    begin
        V := X;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            Fresh(Rec, F, Field);
            Failed := not TryDur(F, M, X);
            R[I, 1] := Outcome(F, M, not Failed);
            Fresh(Rec, F, Field);
            Failed := not TryVar(F, M, V);
            R[I, 2] := Outcome(F, M, not Failed);
        end;
        exit(Merge(R));
    end;

    [TryFunction]
    procedure TryGui(var F: FieldRef; M: Text; X: Guid)
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    procedure Gui(Field: Text; X: Guid): Text
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
        R: array[4, 2] of Text;
        M: Text;
        I: Integer;
    begin
        V := X;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            Fresh(Rec, F, Field);
            Failed := not TryGui(F, M, X);
            R[I, 1] := Outcome(F, M, not Failed);
            Fresh(Rec, F, Field);
            Failed := not TryVar(F, M, V);
            R[I, 2] := Outcome(F, M, not Failed);
        end;
        exit(Merge(R));
    end;

    [TryFunction]
    procedure TryTxt(var F: FieldRef; M: Text; X: Text)
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    procedure Txt(Field: Text; X: Text): Text
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
        R: array[4, 2] of Text;
        M: Text;
        I: Integer;
    begin
        V := X;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            Fresh(Rec, F, Field);
            Failed := not TryTxt(F, M, X);
            R[I, 1] := Outcome(F, M, not Failed);
            Fresh(Rec, F, Field);
            Failed := not TryVar(F, M, V);
            R[I, 2] := Outcome(F, M, not Failed);
        end;
        exit(Merge(R));
    end;

    [TryFunction]
    procedure TryCod(var F: FieldRef; M: Text; X: Code[50])
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    procedure Cod(Field: Text; X: Code[50]): Text
    var
        Rec: RecordRef;
        F: FieldRef;
        V: Variant;
        R: array[4, 2] of Text;
        M: Text;
        I: Integer;
    begin
        V := X;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            Fresh(Rec, F, Field);
            Failed := not TryCod(F, M, X);
            R[I, 1] := Outcome(F, M, not Failed);
            Fresh(Rec, F, Field);
            Failed := not TryVar(F, M, V);
            R[I, 2] := Outcome(F, M, not Failed);
        end;
        exit(Merge(R));
    end;

    [TryFunction]
    procedure TryVar(var F: FieldRef; M: Text; X: Variant)
    begin
        case M of
            'r':
                F.SetRange(X);
            'f':
                F.SetFilter('%1', X);
            'v':
                F.Value := X;
            'd':
                F.Validate(X);
        end;
    end;

    // One cell on a FieldRef the test took, in the state it made: the four calls with a Variant, the filter and value reset between them.
    procedure OnFieldRef(var F: FieldRef; V: Variant): Text
    var
        R: array[4, 2] of Text;
        Before: Variant;
        M: Text;
        I: Integer;
    begin
        Before := F.Value;
        for I := 1 to 4 do begin
            M := CopyStr('rfvd', I, 1);
            F.SetRange();
            F.Value := Before;
            ClearLastError();
            Failed := not TryVar(F, M, V);
            R[I, 1] := Outcome(F, M, not Failed);
            R[I, 2] := R[I, 1];
        end;
        F.SetRange();
        F.Value := Before;
        exit(Merge(R));
    end;

    // The samples of the state tests: one of each kind of answer the value tables hold.
    procedure Samples(Rec: RecordRef): Text
    var
        Status: Enum "FC Status";
        Result: Text;
    begin
        Result := Sample(Rec, 'Integer', '5');
        Result += Sample(Rec, 'Integer', 'XY');
        Result += Sample(Rec, 'Integer', 5000000000L);
        Result += Sample(Rec, 'Decimal', 20260117D);
        Result += Sample(Rec, 'Duration', '7');
        Result += Sample(Rec, 'Option', '2');
        Result += Sample(Rec, 'Enum', 'Active');
        Result += Sample(Rec, 'Boolean', 1.5);
        Result += Sample(Rec, 'Time', CreateDateTime(20260117D, 120000T));
        Result += Sample(Rec, 'DateTime', 20260117D);
        Result += Sample(Rec, 'Guid', '{1F2E3D4C-5B6A-4978-8695-A4B3C2D1E0F9}');
        Result += Sample(Rec, 'Code', Status::Active);
        exit(Result);
    end;

    local procedure Sample(Rec: RecordRef; Field: Text; V: Variant): Text
    var
        F: FieldRef;
    begin
        F := Rec.Field(FieldNo(Field));
        exit(Field + ' ' + OnFieldRef(F, V) + ' ; ');
    end;

    local procedure Fresh(var Rec: RecordRef; var F: FieldRef; Field: Text)
    begin
        Clear(Rec);
        Rec.Open(Database::"FC Row");
        F := Rec.Field(FieldNo(Field));
        ClearLastError();
    end;
}
