codeunit 50199 "N 12919"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "FPE Log";

    [Test]
    procedure Served_Keeps_Row()
    var
        Host: Record "FPE Host";
        Page: TestPage "FPE Row Card";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.UpdFalse.SetValue(true);
        Shown := Log.Take() + ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Served_Loses_Row()
    var
        Host: Record "FPE Host";
        Page: TestPage "FPE Row Card";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Log.Take() + ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure UpdateTrue()
    var
        Host: Record "FPE Host";
        Page: TestPage "FPE Row Card";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdTrue.SetValue(true);
        Shown := Log.Take() + ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Two_Rows()
    var
        Host: Record "FPE Host";
        Page: TestPage "FPE Row Card";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.TwoRows.SetValue(true);
        Shown := Log.Take() + ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Row_Only()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Row Only";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Log.Take() + ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Curr_Only()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Curr Only";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Log.Take() + ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Document_Host()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Document";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Log.Take() + ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;
}
