codeunit 50199 "N 12635"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "FPE Log";

    [Test]
    procedure Served_Card()
    var
        Host: Record "FPE Host";
        Page: TestPage "FPE Card";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure OpenView_Host()
    var
        Host: Record "FPE Host";
        Page: TestPage "FPE Card";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenView();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure ListPlus_Host()
    var
        Host: Record "FPE Host";
        Page: TestPage "N ListPlus";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Lines_InsertAllowed()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Card Insert";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Lines_EditableFalse()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Card ReadOnly";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Lines_AfterGetRecord()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Card Row";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Lines_FindOnly()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Card FindOnly";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Box_ListPart()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Card ListBox";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Box_InContent()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Content";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Two_Asks()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Two Asks";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Host_Updates_Too()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Host Update";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Lines_InFactBoxes()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Lines FactBox";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Lines_NoRepeater()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Card Group";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Box_StoredWithFind()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Card StoredFind";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.HideUpdFalse.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Served_EmptyAtOpen()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Empty";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.RefillOnly.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure OpenView_EmptyAtOpen()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Empty";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenView();
        Log.Take();
        Page.RefillOnly.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Served_Keeps_Row()
    var
        Host: Record "FPE Host";
        Page: TestPage "FPE Card";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Log.Take();
        Page.UpdFalse.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;
}
