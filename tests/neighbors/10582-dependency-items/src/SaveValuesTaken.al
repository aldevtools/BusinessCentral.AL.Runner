// What a variable took at its first use stays after a DeleteAll of the stored values, with and without the request page and in
// Execute; parameters that leave a field out keep the variable's value. Cells of corpus "RPT SVX Deleted Tests" (PR 2736).
codeunit 50881 "SVD Taken Log"
{
    SingleInstance = true;
    var
        Events: Text;

    procedure Add(Entry: Text)
    begin
        Events += Entry + ';';
    end;

    procedure Take() Result: Text
    begin
        Result := Events;
        Events := '';
    end;
}

report 50881 "SVD Taken"
{
    ProcessingOnly = true;
    UsageCategory = None;

    requestpage
    {
        SaveValues = true;
        layout
        {
            area(Content)
            {
                field(Qty; Qty) { ApplicationArea = All; }
                field(Note; Note) { ApplicationArea = All; }
            }
        }
    }

    trigger OnPreReport()
    var
        Log: Codeunit "SVD Taken Log";
    begin
        Log.Add('pre ' + Format(Qty) + '/' + Note);
    end;

    var
        Qty: Integer;
        Note: Text[30];

    procedure GetValues(): Text
    begin
        exit(Format(Qty) + '/' + Note);
    end;

    procedure SetNote(NewNote: Text[30])
    begin
        Note := NewNote;
    end;
}

codeunit 50882 "SVD Taken Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "SVD Taken Log";
        Storing: Boolean;

    local procedure Store()
    var
        Rep: Report "SVD Taken";
    begin
        DeleteRows();
        Storing := true;
        Rep.RunModal();
        Commit();
        Storing := false;
        Log.Take();
    end;

    local procedure DeleteRows()
    var
        ObjectOptions: Record "Object Options";
    begin
        ObjectOptions.SetRange("Object Type", ObjectOptions."Object Type"::Report);
        ObjectOptions.SetRange("Object ID", Report::"SVD Taken");
        ObjectOptions.DeleteAll();
        Commit();
    end;

    local procedure Show(var Rep: Report "SVD Taken"; ExpectedLog: Text; ExpectedHeld: Text)
    var
        Logged: Text;
    begin
        Logged := Log.Take();
        if (Logged <> ExpectedLog) or (Rep.GetValues() <> ExpectedHeld) then
            Error('log "%1", held "%2"; expected "%3", "%4"', Logged, Rep.GetValues(), ExpectedLog, ExpectedHeld);
    end;

    [RequestPageHandler]
    procedure Handler(var RP: TestRequestPage "SVD Taken")
    begin
        if Storing then begin
            RP.Qty.SetValue(7);
            RP.Note.SetValue('old');
            RP.OK().Invoke();
        end else begin
            Log.Add('page ' + Format(RP.Qty.Value()) + '/' + RP.Note.Value());
            RP.OK().Invoke();
        end;
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Use_DeleteAll_Page()
    var
        Rep: Report "SVD Taken";
    begin
        Store();
        Rep.UseRequestPage(true);
        DeleteRows();
        Rep.UseRequestPage(true);
        Rep.RunModal();
        Show(Rep, 'page 7/old;pre 7/old;', '7/old');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Use_DeleteAll_NoPage()
    var
        Rep: Report "SVD Taken";
    begin
        Store();
        Rep.UseRequestPage(true);
        DeleteRows();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Show(Rep, 'pre 7/old;', '7/old');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure UseOff_DeleteAll_Page()
    var
        Rep: Report "SVD Taken";
    begin
        Store();
        Rep.UseRequestPage(false);
        DeleteRows();
        Rep.UseRequestPage(true);
        Rep.RunModal();
        Show(Rep, 'page 7/old;pre 7/old;', '7/old');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure UseOff_DeleteAll_NoPage()
    var
        Rep: Report "SVD Taken";
    begin
        Store();
        Rep.UseRequestPage(false);
        DeleteRows();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Show(Rep, 'pre 7/old;', '7/old');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Getter_DeleteAll_Page()
    var
        Rep: Report "SVD Taken";
    begin
        Store();
        Rep.GetValues();
        DeleteRows();
        Rep.UseRequestPage(true);
        Rep.RunModal();
        Show(Rep, 'page 7/old;pre 7/old;', '7/old');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Getter_NoDelete_Page()
    var
        Rep: Report "SVD Taken";
    begin
        Store();
        Rep.GetValues();

        Rep.UseRequestPage(true);
        Rep.RunModal();
        Show(Rep, 'page 7/old;pre 7/old;', '7/old');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Getter_DeleteAll_NoPage()
    var
        Rep: Report "SVD Taken";
    begin
        Store();
        Rep.GetValues();
        DeleteRows();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Show(Rep, 'pre 7/old;', '7/old');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Getter_NoDelete_NoPage()
    var
        Rep: Report "SVD Taken";
    begin
        Store();
        Rep.GetValues();

        Rep.UseRequestPage(false);
        Rep.RunModal();
        Show(Rep, 'pre 7/old;', '7/old');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Setter_DeleteAll_Page()
    var
        Rep: Report "SVD Taken";
    begin
        Store();
        Rep.SetNote('new');
        DeleteRows();
        Rep.UseRequestPage(true);
        Rep.RunModal();
        Show(Rep, 'page 7/new;pre 7/new;', '7/new');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Setter_DeleteAll_NoPage()
    var
        Rep: Report "SVD Taken";
    begin
        Store();
        Rep.SetNote('new');
        DeleteRows();
        Rep.UseRequestPage(false);
        Rep.RunModal();
        Show(Rep, 'pre 7/new;', '7/new');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure UseOff_Execute()
    var
        Rep: Report "SVD Taken";
    begin
        Store();
        Rep.UseRequestPage(false);
        Rep.Execute('');
        Show(Rep, 'pre 7/old;', '7/old');
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure UseOff_ExecuteNoQty()
    var
        Rep: Report "SVD Taken";
    begin
        Store();
        Rep.UseRequestPage(false);
        Rep.Execute('<?xml version="1.0" standalone="yes"?><ReportParameters id="50881"><Options><Field name="Note">y</Field></Options></ReportParameters>');
        Show(Rep, 'pre 7/y;', '7/y');
    end;
}
