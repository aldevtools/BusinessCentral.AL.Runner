// The call forms next to must-not-compile 2628, 2640 and 3833 that the AL0130 and AL0133 checks do not judge (Copilot
// review of the merge train). Each compiles on head as on main.
codeunit 50104 "NB1 Call Forms"
{
    Subtype = Test;

    [Test]
    procedure ClearInWithOfTableProcedure()
    var
        R: Record "NB1 Row";
    begin
        with R do
            Clear(TInt());
    end;

    [Test]
    procedure ClearInWithOfOwnProcedure()
    var
        R: Record "NB1 Row";
    begin
        with R do
            Clear(OwnInt());
    end;

    [Test]
    procedure ClearThisArrayResult()
    begin
        Clear(this.OwnGuids());
    end;

    [Test]
    procedure ClearThisIntegerResult()
    begin
        Clear(this.OwnInt());
    end;

    [Test]
    procedure ClearCodeunitParameterArrayResult()
    var
        Pv: Codeunit "NB1 Provider";
    begin
        ClearOnParameter(Pv);
    end;

    [Test]
    procedure ClearPageVariableArrayResult()
    var
        Pg: Page "NB1 Page";
    begin
        Clear(Pg.PgGuids());
    end;

    [Test]
    procedure ClearInPageProcedure()
    var
        Pg: Page "NB1 Page";
    begin
        Pg.ClearOwn();
    end;

    [Test]
    procedure ClearInTableProcedure()
    var
        R: Record "NB1 Row";
    begin
        R.ClearOwn();
    end;

    [Test]
    procedure ClearInCodeunitTrigger()
    begin
        Codeunit.Run(Codeunit::"NB1 Clear OnRun");
    end;

    [Test]
    procedure TakeInWithOfTableProcedure()
    var
        R: Record "NB1 Row";
        C: Codeunit "NB1 Impl";
    begin
        with R do
            if Take(C) <> 7 then
                Error('with take');
    end;

    [Test]
    procedure TakeInTableProcedure()
    var
        R: Record "NB1 Row";
    begin
        if R.RunTake() <> 7 then
            Error('table take');
    end;

    [Test]
    procedure TakeInPageProcedure()
    var
        Pg: Page "NB1 Page";
    begin
        if Pg.RunTake() <> 7 then
            Error('page take');
    end;

    [Test]
    procedure TakeInCodeunitTrigger()
    begin
        Codeunit.Run(Codeunit::"NB1 Take OnRun");
    end;

    [Test]
    procedure TakeAsSecondParameter()
    var
        C: Codeunit "NB1 Impl";
    begin
        if Take2(1, C) <> 8 then
            Error('second parameter');
    end;

    local procedure ClearOnParameter(Pp: Codeunit "NB1 Provider")
    begin
        Clear(Pp.GetGuids());
    end;

    local procedure OwnInt(): Integer
    begin
        exit(1);
    end;

    local procedure OwnGuids(): array[2] of Guid
    var
        G: array[2] of Guid;
    begin
        exit(G);
    end;

    local procedure Take2(N: Integer; var I: Interface "NB1 Calc"): Integer
    begin
        exit(N + I.Calc());
    end;
}
