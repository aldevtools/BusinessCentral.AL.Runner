// A variable Run whose page binds after the Run (modes 2 and 4): main ends that binding itself, so a later event of the
// subscriber codeunit must stay a clean pass.
codeunit 78999 "NB3 Var Run Tests"
{
    Subtype = Test;

    local procedure RunAndClose(Combo: Integer)
    var
        Row: Record "NB3 Row";
        P: Page "NB3 Card";
        T: TestPage "NB3 Card";
        Log: Codeunit "NB3 Log";
        Pub: Codeunit "NB3 Pub";
        Result: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        Log.Use(9000 + Combo * 10 + 1, Combo);
        T.Trap();
        P.Run();
        if Log.Mode() = 4 then
            T.BindAct.Invoke();
        Pub.Raise('o');
        T.Close();
        Pub.Raise('x');
        Result := Log.TakeText();
        if Result <> 'oSqcx' then
            Error('GOT %1', Result);
    end;

    local procedure Later()
    var
        Log: Codeunit "NB3 Log";
        Pub: Codeunit "NB3 Pub";
        Result: Text;
    begin
        Log.SetListing(true);
        Pub.Raise('later=');
        Result := Log.TakeText();
        Log.SetListing(false);
        if Result <> 'later=' then
            Error('GOT %1', Result);
    end;

    [Test]
    procedure A_OnOpen()
    begin
        RunAndClose(2);
    end;

    [Test]
    procedure B_AfterOnOpen()
    begin
        Later();
    end;

    [Test]
    procedure C_Action()
    begin
        RunAndClose(4);
    end;

    [Test]
    procedure D_AfterAction()
    begin
        Later();
    end;
}
