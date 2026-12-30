// Each test ends with what it saw as its error, so the two binaries are compared on rows and triggers.
codeunit 77431 "HFN Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "HFN Log";

    // First: no refused test before it on main.
    [Test]
    procedure Move_Kept()
    begin
        Base('', 3, 2);
    end;

    [Test]
    procedure Move_Empty()
    begin
        Base('', 3, 9);
    end;

    [Test]
    procedure Move_Next()
    begin
        Base('', 3, 3);
    end;

    [Test]
    procedure Move_Previous()
    begin
        Base('', 3, 4);
    end;

    [Test]
    procedure Move_Both()
    begin
        Base('', 3, 5);
    end;

    [Test]
    procedure Back_3Rows()
    begin
        Back('', 3, 1);
    end;

    [Test]
    procedure Back_41Rows()
    begin
        Back('', 41, 1);
    end;

    [Test]
    procedure SameValueFirst()
    var
        P: TestPage "HFN Base";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(1);
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
        Done();
    end;

    [Test]
    procedure Saved_Empty()
    var
        P: TestPage "HFN Saved";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        P.SelCtl.SetValue(1);
        P.Close();
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(9);
        Note(P.NoCtl.Value());
        P.Act.Invoke();
        Note(P.NoCtl.Value());
        Done();
    end;

    [Test]
    procedure NoDelayedInsert()
    var
        P: TestPage "HFN NoDI";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
        P.Act.Invoke();
        Note(P.NoCtl.Value());
        Done();
    end;

    [Test]
    procedure CurrRecordAdded()
    var
        P: TestPage "HFN Curr";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
        P.Act.Invoke();
        Note(P.NoCtl.Value());
        Done();
    end;

    [Test]
    procedure CurrRecordOnly()
    var
        P: TestPage "HFN CurrOnly";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
        P.Act.Invoke();
        Note(P.NoCtl.Value());
        Done();
    end;

    [Test]
    procedure NoOnNewRecord()
    var
        P: TestPage "HFN NoNew";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(9);
        Note(P.NoCtl.Value());
        P.Act.Invoke();
        Note(P.NoCtl.Value());
        Done();
    end;

    [Test]
    procedure SaveRecordFirst()
    begin
        Back('saverec', 3, 1);
    end;

    [Test]
    procedure UpdateTrue()
    begin
        Back('updtrue', 3, 1);
    end;

    [Test]
    procedure OpenedForView()
    begin
        Back('view', 3, 1);
    end;

    [Test]
    procedure OpenedOnMiddleRow()
    begin
        Base('mid', 3, 3);
    end;

    [Test]
    procedure WorksheetTemporary()
    var
        P: TestPage "HFN Sheet";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
        P.Act.Invoke();
        Note(P.NoCtl.Value());
        Done();
    end;

    [Test]
    procedure ReadOnlyPage()
    var
        P: TestPage "HFN ReadOnly";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
        Done();
    end;

    [Test]
    procedure InsertNotAllowed()
    var
        P: TestPage "HFN NoInsert";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
        Done();
    end;

    [Test]
    [HandlerFunctions('SheetHandler')]
    procedure ModalSheet()
    begin
        Log.Start(3, '');
        Page.RunModal(Page::"HFN ModalSheet");
        Done();
    end;

    [ModalPageHandler]
    procedure SheetHandler(var P: TestPage "HFN ModalSheet")
    begin
        Note(P.NoCtl.Value());
        if Log.GetMode() = 'upd' then begin
            P.SelCtl.SetValue(9);
            Note(P.NoCtl.Value());
            P.SelCtl.SetValue(1);
        end else
            P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
    end;

    [Test]
    [HandlerFunctions('SheetHandler')]
    procedure ModalSheet_Group2()
    begin
        Log.Start(3, 'g2');
        Page.RunModal(Page::"HFN ModalSheet");
        Done();
    end;

    [Test]
    procedure Group2_Kept()
    begin
        Base('g2', 3, 2);
    end;

    [Test]
    procedure Group2_Next()
    begin
        Base('g2', 3, 3);
    end;

    [Test]
    procedure Group2_Back()
    begin
        Back('g2', 3, 1);
    end;

    [Test]
    procedure Group2_TwoOnField()
    begin
        Base('two', 3, 3);
    end;

    [Test]
    procedure Back_30Rows()
    begin
        Back('', 30, 1);
    end;

    [Test]
    procedure Back_40Rows()
    begin
        Back('', 40, 1);
    end;

    // From here on: shapes that keep main's answer, after the served ones so none runs after a refused test.
    [Test]
    procedure Back_OtherView_Main()
    begin
        Back('', 3, 3);
    end;

    [Test]
    procedure SecondFilterAfterMove_Main()
    var
        P: TestPage "HFN Base";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(4);
        Note(P.NoCtl.Value());
        Done();
    end;

    [Test]
    procedure CurrPageReadOnly_Main()
    var
        P: TestPage "HFN ReadOnlyRun";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
        Done();
    end;

    [Test]
    procedure GoToKeyFirst_Main()
    var
        P: TestPage "HFN Base";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.GoToKey('K002');
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
        Done();
    end;

    [Test]
    procedure SourceTableView_Main()
    var
        P: TestPage "HFN Viewed";
    begin
        Log.Start(3, '');
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
        Done();
    end;

    [Test]
    procedure KeyFieldFilter_Main()
    begin
        Base('key', 3, 3);
    end;

    [Test]
    procedure RangeWithTwoEnds_Main()
    begin
        Base('', 3, 7);
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure ModalPage_Main()
    begin
        Log.Start(3, '');
        Page.RunModal(Page::"HFN Base");
        Done();
    end;

    [ModalPageHandler]
    procedure ModalHandler(var P: TestPage "HFN Base")
    begin
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(3);
        Note(P.NoCtl.Value());
    end;

    // Measured: after CurrPage.Update() the way back shows the last row, not the line: main's answer is kept.
    [Test]
    [HandlerFunctions('SheetHandler')]
    procedure ModalSheet_UpdateBack()
    begin
        Log.Start(3, 'upd');
        Page.RunModal(Page::"HFN ModalSheet");
        Done();
    end;

    // Filter group 1 keeps main's refusal. Last: the filter stays on the table and later reads there are refused.
    [Test]
    procedure Group1_Next_Main()
    begin
        Base('g1', 3, 3);
    end;

    local procedure Base(Mode: Text; Rows: Integer; Move: Integer)
    var
        P: TestPage "HFN Base";
    begin
        Log.Start(Rows, Mode);
        P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(Move);
        Note(P.NoCtl.Value());
        P.Act.Invoke();
        Note(P.NoCtl.Value());
        Done();
    end;

    // To the empty view, an action on it, then to the view of Target.
    local procedure Back(Mode: Text; Rows: Integer; Target: Integer)
    var
        P: TestPage "HFN Base";
    begin
        Log.Start(Rows, Mode);
        if Mode = 'view' then
            P.OpenView()
        else
            P.OpenEdit();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(9);
        Note(P.NoCtl.Value());
        P.Act.Invoke();
        Note(P.NoCtl.Value());
        P.SelCtl.SetValue(Target);
        Note(P.NoCtl.Value());
        Done();
    end;

    // The value read, between the triggers before it and after it.
    local procedure Note(Value: Text)
    begin
        Log.Add('[' + Value + ']');
    end;

    local procedure Done()
    var
        Observed: Text;
    begin
        Observed := Log.Take();
        Error(Observed);
    end;
}
