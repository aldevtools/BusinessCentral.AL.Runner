// Neighbors of issue 9548: a Decimal field passed as a `var` argument and set past +-999,999,999,999,999.99 in the callee.
// The cells field_varset_1e16, field_varset_back, field_varleave, temp_varset_1e16 and varset_1e16 copy the shape of corpus
// pull request 1669 (tests/al-language/types/decimal-integer/DecimalOverflowMore.al, VarArgument_Cells): a TryFunction
// that has the records as `var` parameters calls a procedure of its own codeunit with the field. Every other cell changes one
// fact of that shape.
table 97960 "NB DVR Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
        field(3; Qty; Integer) { }
        field(4; Captioned; Decimal) { Caption = 'Captioned'; }
        field(5; Capped; Decimal) { MaxValue = 100; }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

interface "NB DVR Setter"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB DVR Probe", 'OnSetBack', '', false, false)]
    local procedure SetBackOnEvent(var X: Decimal)
    begin
        X := 10000000000000000.0;
        X := 5;
    end;

    procedure SetIt(var X: Decimal; V: Decimal);
}

codeunit 97961 "NB DVR Probe"
{
    var
        GRow: Record "NB DVR Row";

    [TryFunction]
    local procedure TryCell(Cell: Text; var R: Decimal; var Row: Record "NB DVR Row"; var TempRow: Record "NB DVR Row" temporary)
    var
        LRow: Record "NB DVR Row";
        Other: Codeunit "NB DVR Other";
        Setter: Interface "NB DVR Setter";
    begin
        case Cell of
            // The measured shapes.
            'field_varset_1e16':
                SetTo(Row.Amount, 10000000000000000.0);
            'field_varset_back':
                SetPastAndBack(Row.Amount);
            'field_varleave':
                LeaveIt(Row.Amount);
            'temp_varset_1e16':
                SetTo(TempRow.Amount, 10000000000000000.0);
            'varset_1e16':
                SetTo(R, 10000000000000000.0);
            // One fact changed each.
            'field_varset_neg1e16':
                SetTo(Row.Amount, -10000000000000000.0);
            'field_varset_max':
                SetTo(Row.Amount, 999999999999999.99);
            'field_varset_justpast':
                SetTo(Row.Amount, 999999999999999.995);
            'field_varadd':
                AddTo(Row.Amount, 10000000000000000.0);
            'field_varexpr':
                SetTimesTen(Row.Amount, 1000000000000000.0);
            'field_passon':
                PassOn(Row.Amount);
            'field_evaluate':
                EvaluateInto(Row.Amount);
            'field_plaincaller':
                PlainCaller(Row);
            'field_othercu':
                Other.SetTo(Row.Amount, 10000000000000000.0);
            'field_trycallee':
                SetToTry(Row.Amount, 10000000000000000.0);
            'field_event':
                OnSet(Row.Amount);
            'field_iface':
                begin
                    Setter := Other;
                    Setter.SetIt(Row.Amount, 10000000000000000.0);
                end;
            'local_varset_1e16':
                begin
                    LRow.Amount := 1;
                    SetTo(LRow.Amount, 10000000000000000.0);
                    R := LRow.Amount;
                end;
            'global_varset_1e16':
                SetTo(GRow.Amount, 10000000000000000.0);
            'capt_varset_1e16':
                SetTo(Row.Captioned, 10000000000000000.0);
            'maxv_varset_1e16':
                SetTo(Row.Capped, 10000000000000000.0);
            'local_setback':
                begin
                    LRow.Amount := 1;
                    SetPastAndBack(LRow.Amount);
                    R := LRow.Amount;
                end;
            'field_passon_back':
                PassOnBack(Row.Amount);
            'field_event_back':
                OnSetBack(Row.Amount);
            'int_varset_max':
                SetToInt(Row.Qty, 2147483647);
            'field_varset_literal995':
                SetLiteral995(Row.Amount);
            'field_varset_param33':
                SetAt33(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, Row.Amount, 10000000000000000.0);
        end;
    end;

    local procedure SetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    local procedure SetLiteral995(var X: Decimal)
    begin
        X := 999999999999999.995;
    end;

    // The `var` Decimal parameter is the 33rd.
    local procedure SetAt33(P1: Integer; P2: Integer; P3: Integer; P4: Integer; P5: Integer; P6: Integer; P7: Integer; P8: Integer; P9: Integer; P10: Integer; P11: Integer; P12: Integer; P13: Integer; P14: Integer; P15: Integer; P16: Integer; P17: Integer; P18: Integer; P19: Integer; P20: Integer; P21: Integer; P22: Integer; P23: Integer; P24: Integer; P25: Integer; P26: Integer; P27: Integer; P28: Integer; P29: Integer; P30: Integer; P31: Integer; P32: Integer; var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    local procedure SetPastAndBack(var X: Decimal)
    begin
        X := 10000000000000000.0;
        X := 5;
    end;

    local procedure LeaveIt(var X: Decimal)
    begin
        if X = 0 then
            Error('not reached');
    end;

    local procedure AddTo(var X: Decimal; V: Decimal)
    begin
        X += V;
    end;

    local procedure SetTimesTen(var X: Decimal; V: Decimal)
    begin
        X := V * 10;
    end;

    local procedure PassOn(var X: Decimal)
    begin
        SetTo(X, 10000000000000000.0);
    end;

    local procedure PassOnBack(var X: Decimal)
    begin
        SetPastAndBack(X);
    end;

    local procedure EvaluateInto(var X: Decimal)
    begin
        Evaluate(X, '10000000000000000');
    end;

    local procedure PlainCaller(var Row: Record "NB DVR Row")
    begin
        SetTo(Row.Amount, 10000000000000000.0);
    end;

    [TryFunction]
    local procedure SetToTry(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    local procedure SetToInt(var X: Integer; V: Integer)
    begin
        X := V;
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSet(var X: Decimal)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnSetBack(var X: Decimal)
    begin
    end;

    local procedure Show(D: Decimal): Text
    begin
        if (D > 999999999999999.99) or (D < -999999999999999.99) then
            exit('big ' + Format(D / 1000000000000000.0) + ' e15');
        exit(Format(D));
    end;

    // Review round 1: the caller of the TryFunction changes one fact of `Cell` each.
    [TryFunction]
    local procedure TryWrap(var Row: Record "NB DVR Row")
    begin
        SetTo(Row.Amount, 10000000000000000.0);
    end;

    // The TryFunction's result is discarded, so the error is not trapped.
    procedure WrapDiscarded(): Text
    var
        Row: Record "NB DVR Row";
    begin
        Row.Amount := 1;
        TryWrap(Row);
        exit('after ' + Format(Row.Amount));
    end;

    // The reporter's shape (asserterror) around the TryFunction.
    procedure WrapInAssertError(): Text
    var
        Row: Record "NB DVR Row";
    begin
        Row.Amount := 1;
        asserterror TryWrap(Row);
        exit(GetLastErrorCode() + '; after ' + Format(Row.Amount));
    end;

    // The record handed to the TryFunction is a global of the codeunit.
    procedure WrapUsedGlobal(): Text
    begin
        GRow.Amount := 1;
        if TryWrap(GRow) then
            exit('ok: ' + Show(GRow.Amount));
        exit(GetLastErrorCode() + '; after ' + Show(GRow.Amount));
    end;

    // The field already holds a value past the range (a builtin write-back); the callee only reads it.
    procedure HeldLeave(): Text
    var
        Row: Record "NB DVR Row";
        L: List of [Decimal];
    begin
        L.Add(10000000000000000.0);
        L.Get(1, Row.Amount);
        LeaveIt(Row.Amount);
        exit(Show(Row.Amount));
    end;

    procedure Cell(Name: Text): Text
    var
        Row: Record "NB DVR Row";
        TempRow: Record "NB DVR Row" temporary;
        R: Decimal;
        Ok: Boolean;
        T: Text;
    begin
        R := 1;
        Row.Amount := 1;
        Row.Qty := 1;
        Row.Captioned := 1;
        Row.Capped := 1;
        TempRow.Amount := 1;
        GRow.Amount := 1;
        ClearLastError();
        Ok := TryCell(Name, R, Row, TempRow);
        case true of
            Name.StartsWith('field_'):
                T := Show(Row.Amount);
            Name.StartsWith('temp_'):
                T := Show(TempRow.Amount);
            Name.StartsWith('global_'):
                T := Show(GRow.Amount);
            Name.StartsWith('capt_'):
                T := Show(Row.Captioned);
            Name.StartsWith('maxv_'):
                T := Show(Row.Capped);
            Name.StartsWith('int_'):
                T := Format(Row.Qty);
            else
                T := Show(R);
        end;
        if Ok then
            exit('ok: ' + T);
        exit('E: ' + GetLastErrorText() + ' | ' + GetLastErrorCode() + '; after ' + T);
    end;
}

codeunit 97963 "NB DVR Other" implements "NB DVR Setter"
{
    procedure SetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB DVR Probe", 'OnSetBack', '', false, false)]
    local procedure SetBackOnEvent(var X: Decimal)
    begin
        X := 10000000000000000.0;
        X := 5;
    end;

    procedure SetIt(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB DVR Probe", 'OnSet', '', false, false)]
    local procedure SetOnEvent(var X: Decimal)
    begin
        X := 10000000000000000.0;
    end;
}
