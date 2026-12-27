// Each test `<shape>_None` opens a page without OnAfterGetRecord, `<shape>_Empty` the same page with an empty one: both expect the
// same log. The control `_Empty` runs on main too. An expected log is the answer of main for the control, not a measurement of
// Business Central; the measurements are corpus PR 2848 and corpus PR 2922.
codeunit 78703 "RE Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "RE Log";

    [Test]
    procedure List_None()
    var
        P: TestPage "RE List None";
    begin
        Seed();
        P.OpenView();
        P.Next();
        P.GoToKey('C');
        Expect('GA GB GC GA', P."No.".Value(), 'C');
    end;

    [Test]
    procedure List_Empty()
    var
        P: TestPage "RE List Empty";
    begin
        Seed();
        P.OpenView();
        P.Next();
        P.GoToKey('C');
        Expect('GA GB GC GA', P."No.".Value(), 'C');
    end;

    [Test]
    procedure Card_None()
    var
        P: TestPage "RE Card None";
    begin
        Seed();
        P.OpenView();
        P.Next();
        P.GoToKey('C');
        Expect('GA GB GA GB GC', P."No.".Value(), 'C');
    end;

    [Test]
    procedure Card_Empty()
    var
        P: TestPage "RE Card Empty";
    begin
        Seed();
        P.OpenView();
        P.Next();
        P.GoToKey('C');
        Expect('GA GB GA GB GC', P."No.".Value(), 'C');
    end;

    [Test]
    procedure Worksheet_None()
    var
        P: TestPage "RE Worksheet None";
    begin
        Seed();
        P.OpenView();
        P.GoToKey('B');
        Expect('GA GB GC GA', P."No.".Value(), 'B');
    end;

    [Test]
    procedure Worksheet_Empty()
    var
        P: TestPage "RE Worksheet Empty";
    begin
        Seed();
        P.OpenView();
        P.GoToKey('B');
        Expect('GA GB GC GA', P."No.".Value(), 'B');
    end;

    [Test]
    procedure DocumentPart_None()
    var
        P: TestPage "RE Document None";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Expect('GA GB GA GC', P.Lines."No.".Value(), 'C');
    end;

    [Test]
    procedure DocumentPart_Empty()
    var
        P: TestPage "RE Document Empty";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Expect('GA GB GA GC', P.Lines."No.".Value(), 'C');
    end;

    // Gate validate_xrec.rs.
    [Test]
    procedure XRec_None()
    var
        P: TestPage "RE XRec None";
    begin
        Seed();
        P.OpenEdit();
        P.Name.SetValue('New');
        Expect('GA GB GC GA xName A GA', P.Name.Value(), 'New');
    end;

    [Test]
    procedure XRec_Empty()
    var
        P: TestPage "RE XRec Empty";
    begin
        Seed();
        P.OpenEdit();
        P.Name.SetValue('New');
        Expect('GA GB GC GA xName A GA', P.Name.Value(), 'New');
    end;

    // Gate open/page_open.rs `page_code_runs`.
    [Test]
    procedure OrGroup_None()
    var
        P: TestPage "RE Or Group None";
    begin
        Seed();
        P.OpenView();
        Expect('GA GB GC GA', P."No.".Value(), 'A');
    end;

    [Test]
    procedure OrGroup_Empty()
    var
        P: TestPage "RE Or Group Empty";
    begin
        Seed();
        P.OpenView();
        Expect('GA GB GC GA', P."No.".Value(), 'A');
    end;

    // Gate ext_column_visible.rs.
    [Test]
    procedure ColumnVisible_None()
    var
        P: TestPage "RE Column None";
    begin
        Seed();
        P.OpenView();
        Expect('GA GB GC GA', Format(P.Name.Visible()), 'No');
    end;

    [Test]
    procedure ColumnVisible_Empty()
    var
        P: TestPage "RE Column Empty";
    begin
        Seed();
        P.OpenView();
        Expect('GA GB GC GA', Format(P.Name.Visible()), 'No');
    end;

    // Gate caption_runs.rs.
    [Test]
    procedure Caption_None()
    var
        P: TestPage "RE Caption None";
    begin
        Seed();
        P.OpenView();
        Expect('GA', P.Name.Caption(), 'Name caption');
    end;

    [Test]
    procedure Caption_Empty()
    var
        P: TestPage "RE Caption Empty";
    begin
        Seed();
        P.OpenView();
        Expect('GA', P.Name.Caption(), 'Name caption');
    end;

    // Gate relation_lookup_close_only.rs.
    [Test]
    [HandlerFunctions('CloseLookup')]
    procedure LookupClose_None()
    var
        P: TestPage "RE Lookup Host None";
    begin
        Seed();
        P.OpenEdit();
        P.Ref.Lookup();
        Expect('GH1 GH2 GH1 L', P.Ref.Value(), 'A');
    end;

    [Test]
    [HandlerFunctions('CloseLookup')]
    procedure LookupClose_Empty()
    var
        P: TestPage "RE Lookup Host Empty";
    begin
        Seed();
        P.OpenEdit();
        P.Ref.Lookup();
        Expect('GH1 GH2 GH1 L', P.Ref.Value(), 'A');
    end;

    // Gate find_field.rs.
    [Test]
    procedure RowGoneMiss_None()
    var
        Host: Record "RE Host";
        P: TestPage "RE Card Host None";
        Found: Boolean;
    begin
        Seed();
        P.OpenEdit();
        Host.Get('H1');
        Host.Delete();
        Found := P.GoToKey('H9');
        Expect('GA GB GA', Format(Found), 'No');
    end;

    [Test]
    procedure RowGoneMiss_Empty()
    var
        Host: Record "RE Host";
        P: TestPage "RE Card Host Empty";
        Found: Boolean;
    begin
        Seed();
        P.OpenEdit();
        Host.Get('H1');
        Host.Delete();
        Found := P.GoToKey('H9');
        Expect('GA GB GA', Format(Found), 'No');
    end;

    // Gate ext_validate_part_reads.rs `part_page_measured`.
    [Test]
    procedure OwnLinesRead_None()
    var
        P: TestPage "RE Load None";
        Shown: Boolean;
    begin
        Seed();
        P.OpenEdit();
        Shown := P.Lines.Visible();
        P.Choice.SetValue('x');
        Expect('GA GB GC GA KA v', Format(Shown), 'Yes');
    end;

    [Test]
    procedure OwnLinesRead_Empty()
    var
        P: TestPage "RE Load Empty";
        Shown: Boolean;
    begin
        Seed();
        P.OpenEdit();
        Shown := P.Lines.Visible();
        P.Choice.SetValue('x');
        Expect('GA GB GC GA KA v', Format(Shown), 'Yes');
    end;

    // Gate ext_validate_part_reads.rs `chart_card_measured`.
    [Test]
    procedure ChartRead_None()
    var
        P: TestPage "RE Load None";
        Shown: Boolean;
    begin
        Seed();
        P.OpenEdit();
        Shown := P.Chart.Visible();
        P.Choice.SetValue('x');
        Expect('GA GB GC GA KA v', Format(Shown), 'Yes');
    end;

    [Test]
    procedure ChartRead_Empty()
    var
        P: TestPage "RE Load Empty";
        Shown: Boolean;
    begin
        Seed();
        P.OpenEdit();
        Shown := P.Chart.Visible();
        P.Choice.SetValue('x');
        Expect('GA GB GC GA KA v', Format(Shown), 'Yes');
    end;

    // Both row events on a Card: served.
    [Test]
    procedure CardBothEvents()
    var
        P: TestPage "RE Card Both Events";
    begin
        Seed();
        P.OpenView();
        P.Next();
        Expect('GA CA GB CB', P."No.".Value(), 'B');
    end;

    // Both row events on a List that declares OnAfterGetCurrRecord: served.
    [Test]
    procedure ListBothEvents_CurrEmpty()
    var
        P: TestPage "RE List Both Curr Empty";
    begin
        Seed();
        P.OpenView();
        P.GoToKey('B');
        Expect('GA GB GC GA CA CB', P."No.".Value(), 'B');
    end;

    // Refused when the page opens, as on main.
    [Test]
    procedure Refused_ListBothEvents()
    var
        P: TestPage "RE List Both Events";
    begin
        Seed();
        P.OpenView();
        Expect('GA GB GC GA CA', P."No.".Value(), 'A');
    end;

    [Test]
    procedure Refused_ManualSubscriber()
    var
        P: TestPage "RE List Manual";
        Manual: Codeunit "RE Manual Subscribers";
    begin
        Seed();
        BindSubscription(Manual);
        P.OpenView();
        Expect('MA MB MC MA', P."No.".Value(), 'A');
    end;

    [Test]
    procedure Refused_AutomaticAndManualSubscriber()
    var
        P: TestPage "RE List Auto And Manual";
    begin
        Seed();
        P.OpenView();
        Expect('GA GB GC GA', P."No.".Value(), 'A');
    end;

    [Test]
    procedure Refused_ConfirmationDialog()
    var
        P: TestPage "RE Confirmation";
    begin
        Seed();
        P.OpenView();
        Expect('GA', P."No.".Value(), 'A');
    end;

    [Test]
    procedure Refused_HeadlinePart()
    var
        P: TestPage "RE Headline";
    begin
        Seed();
        P.OpenView();
        Expect('GA', P.Name.Value(), 'Name A');
    end;

    [ModalPageHandler]
    procedure CloseLookup(var L: TestPage "RE Lookup")
    begin
        Log.Add('L');
        L.Cancel().Invoke();
    end;

    local procedure Expect(WantedLog: Text; Shown: Text; WantedShown: Text)
    var
        Got: Text;
    begin
        Got := Log.Take();
        if (Got <> WantedLog) or (Shown <> WantedShown) then
            Error('expected [%1|%2] but was [%3|%4]', WantedLog, WantedShown, Got, Shown);
    end;

    local procedure Seed()
    var
        Row: Record "RE Row";
        Host: Record "RE Host";
        CaptionRow: Record "RE Caption Row";
    begin
        Row.DeleteAll();
        AddRow('A', 'H1');
        AddRow('B', 'H1');
        AddRow('C', 'H2');
        Host.DeleteAll();
        Host."No." := 'H1';
        Host.Ref := 'A';
        Host.Insert();
        Host."No." := 'H2';
        Host.Insert();
        CaptionRow.DeleteAll();
        CaptionRow."No." := 'A';
        CaptionRow.Name := 'Name A';
        CaptionRow.Insert();
        Log.Take();
    end;

    local procedure AddRow(No: Code[10]; HostNo: Code[10])
    var
        Row: Record "RE Row";
    begin
        Row."No." := No;
        Row.Name := 'Name ' + No;
        Row."Host No." := HostNo;
        Row.Insert();
    end;
}
