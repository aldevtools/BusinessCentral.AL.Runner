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

    [Test]
    procedure MoveToEmpty_Insert_Find()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Move Find";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Host."No." := 'H2';
        Host.Insert();
        Page.OpenEdit();
        Page.GoToKey('H1');
        Page.GoToKey('H2');
        Log.Take();
        Log.Take();
        Page.RefillOnly.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure MoveToEmpty_Insert_Plain()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Move Plain";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Host."No." := 'H2';
        Host.Insert();
        Page.OpenEdit();
        Page.GoToKey('H1');
        Page.GoToKey('H2');
        Log.Take();
        Log.Take();
        Page.RefillOnly.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Served_TwoRows_RecOnSecond()
    var
        Host: Record "FPE Host";
        Page: TestPage "FPE Plain Card";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Page.GoToKey('H1');
        Log.Take();
        Page.DeleteUpdFalse.SetValue(true);
        Page.RefillTwoStayOnly.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;

    [Test]
    procedure Served_Insert_FindHides()
    var
        Host: Record "FPE Host";
        Page: TestPage "N Empty";
        Shown: Text;
    begin
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Insert();
        Page.OpenEdit();
        Page.GoToKey('H1');
        Log.Take();
        Page.HideRefillOnly.SetValue(true);
        Shown := Format(Page.Details.Shown.Visible(), 0, 9);
        Shown += ' ' + Format(Page.Lines.First(), 0, 9);
        Shown += ' ' + Format(Page.Details.Shown.Visible(), 0, 9);
        Error('%1 %2', Shown, Log.Take());
    end;
}
