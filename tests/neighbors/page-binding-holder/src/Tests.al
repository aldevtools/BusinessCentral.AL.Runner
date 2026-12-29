codeunit 78930 "NB Tests"
{
    Subtype = Test;

    local procedure Start(Cell: Integer; Refuse: Boolean; var Row: Record "NB Row")
    var
        Log: Codeunit "NB Log";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Log.Start(Cell, Refuse);
    end;

    local procedure Check(Expected: Text)
    var
        Log: Codeunit "NB Log";
    begin
        if Log.Get() <> Expected then
            Error('GOT %1', Log.Get());
    end;

    [TryFunction]
    local procedure TryCloseCard(var T: TestPage "NB Card")
    begin
        T.Close();
    end;

    [TryFunction]
    local procedure TryClosePlain(var T: TestPage "NB Plain")
    begin
        T.Close();
    end;

    [Test]
    procedure Card_RunRec_Trap()
    var
        Row: Record "NB Row";
        T: TestPage "NB Card";
        Pub: Codeunit "NB Pub";
    begin
        Start(1, false, Row);
        T.Trap();
        Page.Run(Page::"NB Card", Row);
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure List_RunRec_Trap()
    var
        Row: Record "NB Row";
        T: TestPage "NB List";
        Pub: Codeunit "NB Pub";
    begin
        Start(2, false, Row);
        T.Trap();
        Page.Run(Page::"NB List", Row);
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure Card_RunRec_Trap_Refused()
    var
        Row: Record "NB Row";
        T: TestPage "NB Card";
        Pub: Codeunit "NB Pub";
    begin
        Start(3, true, Row);
        T.Trap();
        Page.Run(Page::"NB Card", Row);
        Pub.Raise('open');
        if TryCloseCard(T) then;
        Pub.Raise('after');
        Clear(T);
        Pub.Raise('cleared');
        Check('open;SUB;after;SUB;cleared;SUB;');
    end;

    [Test]
    procedure Card_RunRec_Trap_Twice()
    var
        Row: Record "NB Row";
        T: TestPage "NB Card";
        Pub: Codeunit "NB Pub";
    begin
        Start(4, false, Row);
        T.Trap();
        Page.Run(Page::"NB Card", Row);
        T.Close();
        Pub.Raise('after1');
        T.Trap();
        Page.Run(Page::"NB Card", Row);
        Pub.Raise('open2');
        T.Close();
        Pub.Raise('after2');
        Check('after1;open2;SUB;after2;');
    end;

    [Test]
    procedure Var_HoldBeforeTrappedRun()
    var
        Row: Record "NB Row";
        T: TestPage "NB Plain";
        P: Page "NB Plain";
        Pub: Codeunit "NB Pub";
    begin
        Start(5, false, Row);
        P.Hold();
        Pub.Raise('held');
        T.Trap();
        P.Run();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Clear(T);
        Pub.Raise('cleared');
        Check('held;SUB;open;SUB;after;cleared;');
    end;

    [Test]
    procedure Var_HoldBeforeTrappedRun_Refused()
    var
        Row: Record "NB Row";
        T: TestPage "NB Plain";
        P: Page "NB Plain";
        Pub: Codeunit "NB Pub";
    begin
        Start(6, true, Row);
        P.Hold();
        T.Trap();
        P.Run();
        Pub.Raise('open');
        if TryClosePlain(T) then;
        Pub.Raise('after');
        Clear(T);
        Pub.Raise('cleared');
        Check('open;SUB;after;SUB;cleared;SUB;');
    end;

    [Test]
    procedure RunRec_Trap_ActionHolds()
    var
        Row: Record "NB Row";
        T: TestPage "NB Plain";
        Pub: Codeunit "NB Pub";
    begin
        Start(7, false, Row);
        T.Trap();
        Page.Run(Page::"NB Plain", Row);
        T.DoHold.Invoke();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure RunNoRec_Trap_ActionHolds()
    var
        Row: Record "NB Row";
        T: TestPage "NB Plain";
        Pub: Codeunit "NB Pub";
    begin
        Start(8, false, Row);
        T.Trap();
        Page.Run(Page::"NB Plain");
        T.DoHold.Invoke();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure RunRec_Trap_PartOpenHolds()
    var
        Row: Record "NB Row";
        T: TestPage "NB Auto Host";
        Pub: Codeunit "NB Pub";
    begin
        Start(9, false, Row);
        T.Trap();
        Page.Run(Page::"NB Auto Host", Row);
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('open;SUB;after;');
    end;

    [Test]
    procedure Var_PartHoldBeforeTrappedRun()
    var
        Row: Record "NB Row";
        T: TestPage "NB Host";
        P: Page "NB Host";
        Pub: Codeunit "NB Pub";
    begin
        Start(10, false, Row);
        P.HoldInPart();
        Pub.Raise('held');
        T.Trap();
        P.Run();
        Pub.Raise('open');
        T.Close();
        Pub.Raise('after');
        Check('held;SUB;open;SUB;after;');
    end;
}
