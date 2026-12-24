codeunit 50826 "NB State Lib"
{
    procedure Act(var Me: Record "NB Move Row"; F: Integer; A: Text)
    begin
        if not RecSolo(Me, F, A) then
            Error('no action %1', A);
    end;

    procedure ActRef(var Me: RecordRef; F: Integer; A: Text; var Base: Record "NB Move Row")
    var
        Tmp: Record "NB Move Row";
    begin
        if RefSolo(Me, F, A, Base) then
            exit;
        if A <> 'w' then
            Error('no action %1', A);
        WriteF(Tmp, F, 'Q');
        SetFR(Me, Tmp, F);
    end;

    local procedure Letter(Equal: Boolean): Text
    begin
        if Equal then
            exit('T');
        exit('F');
    end;

    procedure WriteF(var Me: Record "NB Move Row"; F: Integer; Content: Text)
    var
        O: OutStream;
    begin
        case F of
            2:
                Me.Bin.CreateOutStream(O);
            4:
                Me.BinU.CreateOutStream(O);
            else
                Me.BinE.CreateOutStream(O);
        end;
        O.WriteText(Content);
    end;

    procedure CalcF(var Me: Record "NB Move Row"; F: Integer)
    begin
        case F of
            2:
                Me.CalcFields(Bin);
            4:
                Me.CalcFields(BinU);
            else
                Me.CalcFields(BinE);
        end;
    end;

    local procedure ClearF(var Me: Record "NB Move Row"; F: Integer)
    begin
        case F of
            2:
                Clear(Me.Bin);
            4:
                Clear(Me.BinU);
            else
                Clear(Me.BinE);
        end;
    end;

    procedure Content(var Me: Record "NB Move Row"; F: Integer): Text
    var
        I: InStream;
        Res: Text;
    begin
        case F of
            2:
                begin
                    if not Me.Bin.HasValue() then
                        exit('-');
                    Me.Bin.CreateInStream(I);
                end;
            4:
                begin
                    if not Me.BinU.HasValue() then
                        exit('-');
                    Me.BinU.CreateInStream(I);
                end;
            else begin
                if not Me.BinE.HasValue() then
                    exit('-');
                Me.BinE.CreateInStream(I);
            end;
        end;
        I.ReadText(Res);
        exit(Res);
    end;

    local procedure SetRR(var Me: Record "NB Move Row"; var Other: Record "NB Move Row"; F: Integer)
    begin
        case F of
            2:
                Me.Bin := Other.Bin;
            4:
                Me.BinU := Other.BinU;
            else
                Me.BinE := Other.BinE;
        end;
    end;

    local procedure ValRR(var Me: Record "NB Move Row"; var Other: Record "NB Move Row"; F: Integer)
    begin
        case F of
            2:
                Me.Validate(Bin, Other.Bin);
            4:
                Me.Validate(BinU, Other.BinU);
            else
                Me.Validate(BinE, Other.BinE);
        end;
    end;

    procedure SetRF(var Me: Record "NB Move Row"; var Other: RecordRef; F: Integer)
    begin
        case F of
            2:
                Me.Bin := Other.Field(F).Value;
            4:
                Me.BinU := Other.Field(F).Value;
            else
                Me.BinE := Other.Field(F).Value;
        end;
    end;

    local procedure ValRF(var Me: Record "NB Move Row"; var Other: RecordRef; F: Integer)
    begin
        case F of
            2:
                Me.Validate(Bin, Other.Field(F).Value);
            4:
                Me.Validate(BinU, Other.Field(F).Value);
            else
                Me.Validate(BinE, Other.Field(F).Value);
        end;
    end;

    procedure SetFR(var Me: RecordRef; var Other: Record "NB Move Row"; F: Integer)
    begin
        case F of
            2:
                Me.Field(F).Value := Other.Bin;
            4:
                Me.Field(F).Value := Other.BinU;
            else
                Me.Field(F).Value := Other.BinE;
        end;
    end;

    local procedure ValFR(var Me: RecordRef; var Other: Record "NB Move Row"; F: Integer)
    begin
        case F of
            2:
                Me.Field(F).Validate(Other.Bin);
            4:
                Me.Field(F).Validate(Other.BinU);
            else
                Me.Field(F).Validate(Other.BinE);
        end;
    end;

    local procedure WriteAll(var Row: Record "NB Move Row"; Content: Text)
    begin
        WriteF(Row, 2, Content);
        WriteF(Row, 4, Content);
        WriteF(Row, 50821, Content);
    end;

    local procedure NewRow(var Row: Record "NB Move Row"; Id: Integer; Content: Text)
    begin
        Row.Init();
        Row.Id := Id;
        if Content <> '' then
            WriteAll(Row, Content);
        Row.Insert();
    end;

    procedure Seed(Content1: Text)
    var
        Row: Record "NB Move Row";
    begin
        Row.DeleteAll();
        NewRow(Row, 1, Content1);
        NewRow(Row, 2, 'wxyz');
        NewRow(Row, 3, 'abc');
        NewRow(Row, 4, '');
        Commit();
    end;

    // Row 1 in the temporary table of T; T itself is left empty.
    procedure FillTemp(var T: Record "NB Move Row"; Content1: Text)
    begin
        T.DeleteAll();
        NewRow(T, 1, Content1);
        T.Init();
        T.Id := 0;
    end;

    // A third variable stores 'xyz' in row 1 of the table the holder reads: the database table, or the temporary table of Base.
    local procedure Change(Temp: Boolean; var Base: Record "NB Move Row")
    var
        X: Record "NB Move Row";
        XT: Record "NB Move Row" temporary;
    begin
        if Temp then begin
            XT.Copy(Base, true);
            XT.Get(1);
            WriteAll(XT, 'xyz');
            XT.Modify();
        end else begin
            X.Get(1);
            WriteAll(X, 'xyz');
            X.Modify();
        end;
    end;

    procedure GotRef(var R: RecordRef; F: Integer): Text
    var
        U: Record "NB Move Row";
        S: Record "NB Move Row";
        L: Record "NB Move Row";
        E: Record "NB Move Row";
        RU: RecordRef;
        RS: RecordRef;
        RL: RecordRef;
        RE: RecordRef;
    begin
        U.Get(2);
        S.Get(3);
        L.Get(3);
        CalcF(L, F);
        E.Get(4);
        RU.GetTable(U);
        RS.GetTable(S);
        RL.GetTable(L);
        RE.GetTable(E);
        exit(Letter(R.Field(F).Value = RU.Field(F).Value) + Letter(R.Field(F).Value = RS.Field(F).Value) +
            Letter(R.Field(F).Value = RL.Field(F).Value) + Letter(R.Field(F).Value = RE.Field(F).Value));
    end;

    procedure Got(var Row: Record "NB Move Row"; F: Integer): Text
    var
        R: RecordRef;
    begin
        R.GetTable(Row);
        exit(GotRef(R, F));
    end;

    procedure ContentRef(var R: RecordRef; F: Integer): Text
    var
        Tmp: Record "NB Move Row";
    begin
        SetRF(Tmp, R, F);
        exit(Content(Tmp, F));
    end;

    procedure PairRR(F: Integer; var S: Record "NB Move Row"; var T: Record "NB Move Row"): Text
    var
        Letters: Text;
    begin
        Letters := Got(S, F) + '/' + Got(T, F);
        exit(Letters + ':' + Content(S, F) + '|' + Content(T, F));
    end;

    procedure PairRF(F: Integer; var S: Record "NB Move Row"; var T: RecordRef): Text
    var
        Letters: Text;
    begin
        Letters := Got(S, F) + '/' + GotRef(T, F);
        exit(Letters + ':' + Content(S, F) + '|' + ContentRef(T, F));
    end;

    procedure PairFR(F: Integer; var S: RecordRef; var T: Record "NB Move Row"): Text
    var
        Letters: Text;
    begin
        Letters := GotRef(S, F) + '/' + Got(T, F);
        exit(Letters + ':' + ContentRef(S, F) + '|' + Content(T, F));
    end;

    procedure PairFF(F: Integer; var S: RecordRef; var T: RecordRef): Text
    var
        Letters: Text;
    begin
        Letters := GotRef(S, F) + '/' + GotRef(T, F);
        exit(Letters + ':' + ContentRef(S, F) + '|' + ContentRef(T, F));
    end;

    local procedure RecSolo(var Me: Record "NB Move Row"; F: Integer; A: Text): Boolean
    begin
        case A of
            'c':
                CalcF(Me, F);
            'x':
                begin
                    Change(Me.IsTemporary(), Me);
                    CalcF(Me, F);
                end;
            'w':
                WriteF(Me, F, 'Q');
            'm':
                Me.Modify();
            'z':
                ClearF(Me, F);
            else
                exit(false);
        end;
        exit(true);
    end;

    local procedure RefSolo(var Me: RecordRef; F: Integer; A: Text; var Base: Record "NB Move Row"): Boolean
    begin
        case A of
            'c':
                Me.Field(F).CalcField();
            'x':
                begin
                    Change(Me.IsTemporary(), Base);
                    Me.Field(F).CalcField();
                end;
            'm':
                Me.Modify();
            else
                exit(false);
        end;
        exit(true);
    end;

    local procedure ActRR(var Me: Record "NB Move Row"; var Other: Record "NB Move Row"; F: Integer; A: Text)
    begin
        if RecSolo(Me, F, A) then
            exit;
        case A of
            'a':
                SetRR(Me, Other, F);
            'v':
                ValRR(Me, Other, F);
            else
                Error('no action %1', A);
        end;
    end;

    local procedure ActRF(var Me: Record "NB Move Row"; var Other: RecordRef; F: Integer; A: Text)
    begin
        if RecSolo(Me, F, A) then
            exit;
        case A of
            'a':
                SetRF(Me, Other, F);
            'v':
                ValRF(Me, Other, F);
            else
                Error('no action %1', A);
        end;
    end;

    local procedure ActFR(var Me: RecordRef; var Other: Record "NB Move Row"; F: Integer; A: Text; var Base: Record "NB Move Row")
    begin
        if RefSolo(Me, F, A, Base) then
            exit;
        case A of
            'a':
                SetFR(Me, Other, F);
            'v':
                ValFR(Me, Other, F);
            else
                Error('no action %1', A);
        end;
    end;

    local procedure ActFF(var Me: RecordRef; var Other: RecordRef; F: Integer; A: Text; var Base: Record "NB Move Row")
    begin
        if RefSolo(Me, F, A, Base) then
            exit;
        case A of
            'a':
                Me.Field(F).Value := Other.Field(F).Value;
            'v':
                Me.Field(F).Validate(Other.Field(F).Value);
            else
                Error('no action %1', A);
        end;
    end;

    procedure RunRR(Seq: Text; F: Integer; var S: Record "NB Move Row"; var T: Record "NB Move Row")
    var
        I: Integer;
    begin
        I := 1;
        while I < StrLen(Seq) do begin
            if Seq[I] = 's' then
                ActRR(S, T, F, CopyStr(Seq, I + 1, 1))
            else
                ActRR(T, S, F, CopyStr(Seq, I + 1, 1));
            I += 2;
        end;
    end;

    // S is a Record, T a RecordRef that reads the table of S.
    procedure RunRF(Seq: Text; F: Integer; var S: Record "NB Move Row"; var T: RecordRef)
    var
        I: Integer;
    begin
        I := 1;
        while I < StrLen(Seq) do begin
            if Seq[I] = 's' then
                ActRF(S, T, F, CopyStr(Seq, I + 1, 1))
            else
                ActFR(T, S, F, CopyStr(Seq, I + 1, 1), S);
            I += 2;
        end;
    end;

    // S is a RecordRef (on the table of Base when temporary), T a Record.
    procedure RunFR(Seq: Text; F: Integer; var S: RecordRef; var T: Record "NB Move Row"; var Base: Record "NB Move Row")
    var
        I: Integer;
    begin
        I := 1;
        while I < StrLen(Seq) do begin
            if Seq[I] = 's' then
                ActFR(S, T, F, CopyStr(Seq, I + 1, 1), Base)
            else
                ActRF(T, S, F, CopyStr(Seq, I + 1, 1));
            I += 2;
        end;
    end;

    procedure RunFF(Seq: Text; F: Integer; var S: RecordRef; var T: RecordRef; var Base: Record "NB Move Row")
    var
        I: Integer;
    begin
        I := 1;
        while I < StrLen(Seq) do begin
            if Seq[I] = 's' then
                ActFF(S, T, F, CopyStr(Seq, I + 1, 1), Base)
            else
                ActFF(T, S, F, CopyStr(Seq, I + 1, 1), Base);
            I += 2;
        end;
    end;
}

