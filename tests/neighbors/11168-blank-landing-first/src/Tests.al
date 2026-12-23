codeunit 79610 "NBL Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NBL Log";

    [Test]
    procedure Validate_1Row_RecFirst()
    begin
        ValidateTemp(1, false, true, '1', 'N0 C0 | G1 C1 G1 C1 |');
    end;

    [Test]
    procedure Validate_3Rows_RecFirst()
    begin
        ValidateTemp(3, false, true, '1', 'N0 C0 | G1 C1 G1 C1 G2 G2 C2 G3 G3 C3 |');
    end;

    [Test]
    procedure Validate_4Rows_RecFirst()
    begin
        ValidateTemp(4, false, true, '1', 'N0 C0 | G1 C1 G1 C1 G2 G2 C2 G3 G3 C3 G4 G4 C4 |');
    end;

    [Test]
    procedure Validate_5Rows_RecFirst_FirstOnly()
    begin
        // Five rows: not measured by the probe, main's answer stays.
        ValidateTemp(5, false, true, '1', '');
    end;

    [Test]
    procedure Validate_3Rows_RecLast_FirstOnly()
    begin
        ValidateTemp(3, true, true, '1', '');
    end;

    [Test]
    procedure Validate_LeavesViewEmpty()
    begin
        ValidateTemp(0, false, false, '', '');
    end;

    [Test]
    procedure Validate_3Rows_FilterSetAtOpen()
    var
        P: TestPage "NBL Ws Temp";
    begin
        Initialize(3);
        Log.FilterAtOpen();
        P.OpenEdit();
        P.Hdr.SetValue('x');
        Check(P.First(), true, P.Id.Value(), '1');
    end;

    [Test]
    procedure Validate_3Rows_OpenView()
    var
        P: TestPage "NBL Ws Temp";
    begin
        Initialize(3);
        P.OpenView();
        P.Hdr.SetValue('x');
        Check(P.First(), true, P.Id.Value(), '1');
    end;

    [Test]
    procedure Validate_Card_1Row()
    var
        P: TestPage "NBL Card";
    begin
        Initialize(1);
        P.OpenEdit();
        P.Hdr.SetValue('x');
        Check(P.First(), true, P.Id.Value(), '1');
    end;

    [Test]
    procedure Action_3Rows()
    var
        P: TestPage "NBL Ws Temp";
    begin
        Initialize(3);
        P.OpenEdit();
        P.Find.Invoke();
        Check(P.First(), true, P.Id.Value(), '1');
    end;

    [Test]
    procedure Action_3Rows_TextFilterSetInAction()
    var
        P: TestPage "NBL Ws Temp";
    begin
        Initialize(3);
        Log.FilterInAction();
        P.OpenEdit();
        P.Find.Invoke();
        Check(P.First(), true, P.Id.Value(), '1');
    end;

    [Test]
    procedure Action_3Rows_TextFilterSetAtOpen()
    var
        P: TestPage "NBL Ws Temp";
    begin
        Initialize(3);
        Log.FilterAtOpen();
        P.OpenEdit();
        P.Find.Invoke();
        Check(P.First(), true, P.Id.Value(), '1');
    end;

    [Test]
    procedure Action_OnPart_3Rows()
    var
        P: TestPage "NBL Host";
    begin
        Initialize(3);
        P.OpenEdit();
        P.Lines.Find.Invoke();
        Check(P.Lines.First(), true, P.Lines.Id.Value(), '1');
    end;

    [Test]
    procedure TestInserts_3Rows()
    var
        R: Record "NBL Row";
        P: TestPage "NBL Ws Db";
    begin
        Initialize(3);
        P.OpenEdit();
        Log.Fill(R);
        Check(P.First(), false, P.Id.Value(), '');
    end;

    [Test]
    procedure TestInserts_ThenActionThatDoesNothing()
    var
        R: Record "NBL Row";
        P: TestPage "NBL Ws Db";
    begin
        // The view held rows before the action ran: the action gave it none.
        Initialize(3);
        P.OpenEdit();
        Log.Fill(R);
        P.Nothing.Invoke();
        Check(P.First(), false, P.Id.Value(), '');
    end;

    [Test]
    procedure Validate_ThenTestDeletesTheRows()
    var
        R: Record "NBL Row";
        P: TestPage "NBL Ws Db";
    begin
        // Five rows (main's answer stays), then the test empties the view before First.
        Initialize(5);
        P.OpenEdit();
        P.Hdr.SetValue('x');
        R.DeleteAll();
        Check(P.First(), false, P.Id.Value(), '');
    end;

    local procedure ValidateTemp(Rows: Integer; OnLast: Boolean; WantFirst: Boolean; WantId: Text; WantLog: Text)
    var
        P: TestPage "NBL Ws Temp";
    begin
        Initialize(Rows);
        if OnLast then
            Log.StandOnLast();
        P.OpenEdit();
        Log.Add('|');
        P.Hdr.SetValue('x');
        Log.Add('|');
        Check(P.First(), WantFirst, P.Id.Value(), WantId);
        if (WantLog <> '') and (Log.Get() <> WantLog) then
            Error('log: %1', Log.Get());
    end;

    local procedure Check(First: Boolean; WantFirst: Boolean; Id: Text; WantId: Text)
    begin
        if (First <> WantFirst) or (Id <> WantId) then
            Error('First %1 Id %2 Log %3', First, Id, Log.Get());
    end;

    local procedure Initialize(Rows: Integer)
    var
        R: Record "NBL Row";
    begin
        R.DeleteAll();
        Log.Start(Rows);
    end;
}
