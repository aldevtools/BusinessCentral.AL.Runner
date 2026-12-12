// Round 6: the end views and blank-line filter sets no cell measures keep main's answer (corpus PR 2058 at c322d074,
// HandedFilterCardLanding.al:853-:973 and :1179-:1197, HandedFilterPageFacts.al:2309). Every row is an observation: main and the
// head must answer alike. Rows 1 to 4: Flag false, true, false, true; Opt Quote, Order, Order, Invoice; Num 10, 20, 30, 40.
codeunit 52018 "TF3 Narrowing Tests 2"
{
    Subtype = Test;

    // `Flag = false` is not the measured Boolean value (cells end on `Flag = true`).
    [Test]
    procedure CardEnd_FlagFalse_FromRow2()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.GoToKey(2);
        C.FlagFalseAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    // An Integer field outside the primary key (`Num`) is not the measured Integer filter (`Id = 3`, `Id = 9`).
    [Test]
    procedure CardEnd_NonKeyInteger_FromRow1()
    var
        R: Record "TF3 Row";
        C: TestPage "TF3 Card";
    begin
        R.Seed();
        C.OpenView();
        C.NumTwentyAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    local procedure Walk(var P: TestPage "TF3 Editable List"): Text
    var
        Rows: Text;
    begin
        if P.First() then
            repeat
                Rows += P.IdCtl.Value() + ',';
            until not P.Next();
        exit(Rows);
    end;

    local procedure MoreOrders(Count: Integer)
    var
        R: Record "TF3 Row";
        I: Integer;
    begin
        for I := 1 to Count do begin
            R.Init();
            R.Id := 100 + I;
            R.Opt := R.Opt::"Order";
            R.Insert();
        end;
    end;

    local procedure RunWithOrder(Matches: Integer; Mode: Text): Text
    var
        R: Record "TF3 Row";
        P: TestPage "TF3 Editable List";
    begin
        R.Seed();
        MoreOrders(Matches - 2);
        R.SetRange(Opt, R.Opt::"Order");
        case Mode of
            'flag range':
                R.SetRange(Flag, false, true);
            'flag false':
                R.SetRange(Flag, false);
            'num single':
                R.SetRange(Num, 30);
        end;
        P.Trap();
        Page.Run(Page::"TF3 Editable List", R);
        exit(Walk(P));
    end;

    // The Boolean range of two values is not the measured `Flag = true` or `Flag = false`.
    [Test]
    procedure EditableList_OptionAndFlagRange()
    begin
        Error('OBS %1', RunWithOrder(2, 'flag range'));
    end;

    // An Integer single value is not the measured Integer range 25..45.
    [Test]
    procedure EditableList_OptionAndNumSingle()
    begin
        Error('OBS %1', RunWithOrder(2, 'num single'));
    end;

    // The cells measure one and two matches: three and twenty keep main's rows.
    [Test]
    procedure EditableList_OneOption_ThreeMatches()
    begin
        Error('OBS %1', RunWithOrder(3, ''));
    end;

    [Test]
    procedure EditableList_OneOption_TwentyMatches()
    begin
        Error('OBS %1', RunWithOrder(20, ''));
    end;

    // No cell hands a temporary record to the editable List.
    [Test]
    procedure EditableList_OneOption_TemporarySource()
    var
        R: Record "TF3 Row" temporary;
        P: TestPage "TF3 Editable List";
    begin
        R.Init(); R.Id := 2; R.Opt := R.Opt::"Order"; R.Insert();
        R.Init(); R.Id := 3; R.Opt := R.Opt::"Order"; R.Insert();
        R.SetRange(Opt, R.Opt::"Order");
        P.Trap();
        Page.Run(Page::"TF3 Editable List", R);
        Error('OBS %1', Walk(P));
    end;
}
