// A copy of the var-argument cells of corpus pull request 1669 (merged as cd48874a, tests/al-language/types/decimal-integer/
// DecimalOverflowMore.al, codeunits 73113-73116 and table 73112), renumbered: one test per cell, with BC's reading.
table 50520 "NB DVR3 Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 50522 "NB DVR3 Prop Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Decimal) { }
        field(3; "Cap Amount"; Decimal) { Caption = 'Captioned Amount'; }
        field(4; "Max Amount"; Decimal) { MaxValue = 100; }
        field(5; "Max Int"; Integer) { MaxValue = 100; }
    }
    keys { key(PK; Id) { Clustered = true; } }

    procedure SetAmount(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;
}

codeunit 50521 "NB DVR3 Dov"
{
    procedure Show(X: Decimal): Text
    begin
        if (X > 999999999999999.99) or (X < -999999999999999.99) then
            exit('big ' + Format(X / 1000000000000000.0, 0, 9) + ' e15');
        exit(Format(X, 0, 9));
    end;
}

interface "NB DVR3 Setter I"
{
    procedure SetTo(var X: Decimal; V: Decimal);
}

codeunit 50523 "NB DVR3 Setter" implements "NB DVR3 Setter I"
{
    procedure SetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;
}

codeunit 50524 "NB DVR3 Subscribers"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB DVR3 Var Probe", 'OnSet', '', false, false)]
    local procedure SetPast(var X: Decimal)
    begin
        X := 10000000000000000.0;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NB DVR3 Var Probe", 'OnSetBack', '', false, false)]
    local procedure SetPastAndBack(var X: Decimal)
    begin
        X := 10000000000000000.0;
        X := 5;
    end;
}

codeunit 50525 "NB DVR3 Var Probe"
{
    var
        Dov: Codeunit "NB DVR3 Dov";
        GRow: Record "NB DVR3 Row";

    [IntegrationEvent(false, false)]
    procedure OnSet(var X: Decimal)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnSetBack(var X: Decimal)
    begin
    end;

    local procedure SetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    local procedure SetPastAndBack(var X: Decimal)
    begin
        X := 10000000000000000.0;
        X := 5;
    end;

    local procedure SetIntTo(var X: Integer; V: Integer)
    begin
        X := V;
    end;

    [TryFunction]
    local procedure TrySetTo(var X: Decimal; V: Decimal)
    begin
        X := V;
    end;

    local procedure PlainCaller(var Row: Record "NB DVR3 Row")
    begin
        SetTo(Row.Amount, 10000000000000000.0);
    end;

    local procedure AddTo(var X: Decimal; V: Decimal)
    begin
        X += V;
    end;

    local procedure SetTimes10(var X: Decimal; V: Decimal)
    begin
        X := V * 10;
    end;

    local procedure EvaluateBack(var X: Decimal)
    begin
        Evaluate(X, '10000000000000000');
        X := 5;
    end;

    local procedure PassOn(var X: Decimal)
    begin
        SetTo(X, 10000000000000000.0);
    end;

    local procedure PassOnBack(var X: Decimal)
    begin
        SetPastAndBack(X);
    end;

    local procedure ListGet(var X: Decimal; L: List of [Decimal])
    begin
        L.Get(1, X);
    end;

    local procedure ListGetBack(var X: Decimal; L: List of [Decimal])
    begin
        L.Get(1, X);
        X := 5;
    end;

    [TryFunction]
    local procedure TryVar(Cell: Text; var Row: Record "NB DVR3 Row"; var PRow: Record "NB DVR3 Prop Row")
    var
        LRow: Record "NB DVR3 Row";
        Setter: Codeunit "NB DVR3 Setter";
        SetterI: Interface "NB DVR3 Setter I";
        L: List of [Decimal];
    begin
        case Cell of
            'field_varset_1e16':
                SetTo(Row.Amount, 10000000000000000.0);
            'field_varleave':
                Row.Amount := Row.Amount;
            'field_varset_neg1e16':
                SetTo(Row.Amount, -10000000000000000.0);
            'local_varset_1e16':
                begin
                    LRow.Amount := 1;
                    SetTo(LRow.Amount, 10000000000000000.0);
                end;
            'global_varset_1e16':
                SetTo(GRow.Amount, 10000000000000000.0);
            'field_plaincaller_1e16':
                PlainCaller(Row);
            'field_othercodeunit_1e16':
                Setter.SetTo(Row.Amount, 10000000000000000.0);
            'field_interface_1e16':
                begin
                    SetterI := Setter;
                    SetterI.SetTo(Row.Amount, 10000000000000000.0);
                end;
            'field_event_1e16':
                OnSet(Row.Amount);
            'field_event_back':
                OnSetBack(Row.Amount);
            'field_trycallee_1e16':
                TrySetTo(Row.Amount, 10000000000000000.0);
            'prop_tableproc_1e16':
                PRow.SetAmount(PRow.Amount, 10000000000000000.0);
            'field_plusassign_1e16':
                AddTo(Row.Amount, 10000000000000000.0);
            'field_times10_1e15':
                SetTimes10(Row.Amount, 1000000000000000.0);
            'field_evaluate_back':
                EvaluateBack(Row.Amount);
            'field_passon_1e16':
                PassOn(Row.Amount);
            'field_passon_back':
                PassOnBack(Row.Amount);
            'prop_caption_1e16':
                SetTo(PRow."Cap Amount", 10000000000000000.0);
            'prop_max_500':
                SetTo(PRow."Max Amount", 500);
            'prop_max_1e16':
                SetTo(PRow."Max Amount", 10000000000000000.0);
            'prop_maxint_500':
                SetIntTo(PRow."Max Int", 500);
            'field_varset_995':
                SetTo(Row.Amount, 999999999999999.995);
            'field_listget_1e16':
                begin
                    L.Add(10000000000000000.0);
                    ListGet(Row.Amount, L);
                end;
            'field_listget_back':
                begin
                    L.Add(10000000000000000.0);
                    ListGetBack(Row.Amount, L);
                end;
        end;
    end;

    local procedure Preset(var Row: Record "NB DVR3 Row"; var PRow: Record "NB DVR3 Prop Row")
    begin
        Row.Amount := 1;
        GRow.Amount := 1;
        PRow.Amount := 1;
        PRow."Cap Amount" := 1;
        PRow."Max Amount" := 1;
        PRow."Max Int" := 1;
    end;

    local procedure Target(Name: Text; var Row: Record "NB DVR3 Row"; var PRow: Record "NB DVR3 Prop Row"): Text
    begin
        case true of
            Name.StartsWith('local_'):
                exit('not readable');
            Name.StartsWith('global_'):
                exit(Dov.Show(GRow.Amount));
            Name.StartsWith('prop_tableproc'):
                exit(Dov.Show(PRow.Amount));
            Name.StartsWith('prop_caption'):
                exit(Dov.Show(PRow."Cap Amount"));
            Name.StartsWith('prop_maxint'):
                exit(Format(PRow."Max Int"));
            Name.StartsWith('prop_max'):
                exit(Dov.Show(PRow."Max Amount"));
        end;
        exit(Dov.Show(Row.Amount));
    end;

    local procedure Outcome(Ok: Boolean; After: Text): Text
    var
        T: Text;
    begin
        if Ok then
            T := 'ok: ' + After
        else
            T := 'E: ' + GetLastErrorText() + ' | ' + GetLastErrorCode() + '; after ' + After;
        ClearLastError();
        exit(T);
    end;

    procedure Cell(Name: Text): Text
    var
        Row: Record "NB DVR3 Row";
        PRow: Record "NB DVR3 Prop Row";
        Ok: Boolean;
    begin
        Preset(Row, PRow);
        ClearLastError();
        Ok := TryVar(Name, Row, PRow);
        exit(Outcome(Ok, Target(Name, Row, PRow)));
    end;

    procedure GlobalRowCell(Name: Text): Text
    var
        PRow: Record "NB DVR3 Prop Row";
        Ok: Boolean;
    begin
        Preset(GRow, PRow);
        ClearLastError();
        Ok := TryVar(Name, GRow, PRow);
        exit(Outcome(Ok, Dov.Show(GRow.Amount)));
    end;

    procedure VarRowCell(Name: Text; var Row: Record "NB DVR3 Row"): Text
    var
        PRow: Record "NB DVR3 Prop Row";
        Ok: Boolean;
    begin
        Preset(Row, PRow);
        ClearLastError();
        Ok := TryVar(Name, Row, PRow);
        exit(Outcome(Ok, Dov.Show(Row.Amount)));
    end;

    procedure DiscardCell(Name: Text): Text
    var
        Row: Record "NB DVR3 Row";
        PRow: Record "NB DVR3 Prop Row";
    begin
        Preset(Row, PRow);
        TryVar(Name, Row, PRow);
        exit('reached: ' + Format(Row.Amount));
    end;

    procedure AsserterrorCell(Name: Text): Text
    var
        Row: Record "NB DVR3 Row";
        PRow: Record "NB DVR3 Prop Row";
    begin
        Preset(Row, PRow);
        ClearLastError();
        asserterror TryVar(Name, Row, PRow);
        exit(Outcome(false, Dov.Show(Row.Amount)));
    end;
}
