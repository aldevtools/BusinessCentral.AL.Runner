// Issue 6924 (al-runtime-rs): a Page variable around a RunModal that ended in an error raised by OnInit, OnNewRecord,
// OnAfterGetCurrRecord, OnOpenPage or the ModalPageHandler, and OnInit raising in a call that builds the page.
// Scope: in. Fixtures: the objects of MxModalCloseOnInitPages.al.
// Each test compares the notes written by the steps. "label[I]" means that OnInit ran once in that step, "label[]" that it
// did not run. "o:" lines are written by OnOpenPage: global/LookupMode/Editable/Caption/filters/No. of Rec.
// "at=X rows=..." is written by the handler: the row it stood on and the rows it walked. 0 is the new-row line.
// Measured on BC 27.5, 28.5 and 29.0; the answers are the same on the three.
codeunit 52702 "MX IN Raise Card"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        S: Codeunit "MX IN State";
        Assert: Codeunit Assert;
    [Test] [HandlerFunctions('Hnd')]
    procedure CurrRecordAtOpen_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(false); P.Caption('CAPX'); R.SetRange("No.", 2, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('prep');
        S.SetMode('Y'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        P.GetRecord(V); S.Step('gr:' + Format(V."No."));
        S.Step('f:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/No/CAPX/No.: 2..3/3;r1:E-Y[];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];gr:0[];f:[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'CurrRecordAtOpen_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure CurrRecordAtOpen_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(false); P.Caption('CAPX'); R.SetRange("No.", 2, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('prep');
        S.SetMode('Y'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/No/CAPX/No.: 2..3/3;r1:E-Y[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];end[];',
            S.Notes(), 'CurrRecordAtOpen_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure CurrRecordInHandler_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(false); P.Caption('CAPX'); R.SetRange("No.", 2, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('prep');
        S.SetMode('2'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        P.GetRecord(V); S.Step('gr:' + Format(V."No."));
        S.Step('f:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/No/CAPX/No.: 2..3/3;h0[];r1:E-Y[];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];gr:0[];f:[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'CurrRecordInHandler_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure CurrRecordInHandler_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(false); P.Caption('CAPX'); R.SetRange("No.", 2, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('prep');
        S.SetMode('2'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/No/CAPX/No.: 2..3/3;h0[];r1:E-Y[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];end[];',
            S.Notes(), 'CurrRecordInHandler_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure NewRecordAtOpen_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(true); P.Caption('CAPX'); R.SetRange("No.", 99); P.SetTableView(R); S.Step('prep');
        S.SetMode('N'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        P.GetRecord(V); S.Step('gr:' + Format(V."No."));
        S.Step('f:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/Yes/CAPX/No.: 99/0;r1:E-N[];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];gr:0[];f:[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'NewRecordAtOpen_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure NewRecordAtOpen_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(true); P.Caption('CAPX'); R.SetRange("No.", 99); P.SetTableView(R); S.Step('prep');
        S.SetMode('N'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/Yes/CAPX/No.: 99/0;r1:E-N[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];end[];',
            S.Notes(), 'NewRecordAtOpen_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure NewRecordInHandler_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(true); P.Caption('CAPX'); R.SetRange("No.", 2, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('prep');
        S.SetMode('3'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        P.GetRecord(V); S.Step('gr:' + Format(V."No."));
        S.Step('f:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/Yes/CAPX/No.: 2..3/3;h0[];r1:E-N[];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];gr:0[];f:[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'NewRecordInHandler_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure NewRecordInHandler_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(true); P.Caption('CAPX'); R.SetRange("No.", 2, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('prep');
        S.SetMode('3'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/Yes/CAPX/No.: 2..3/3;h0[];r1:E-N[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];end[];',
            S.Notes(), 'NewRecordInHandler_ThenRun');
    end;
    [ModalPageHandler]
    procedure Hnd(var TP: TestPage "MX IN Card")
    var
        Seen: Text;
        Moved: Boolean;
    begin
        case S.Mode() of
            'H': Error('E-H');
            '2': begin S.Step('h0'); S.SetMode('Y'); Moved := TP.Previous(); S.SetMode('K'); S.Step('hy:' + Format(Moved) + ' ' + TP.No.Value()); end;
            '3': begin S.Step('h0'); S.SetMode('N'); TP.New(); S.SetMode('K'); S.Step('hn:' + TP.No.Value()); end;
        end;
        Seen := 'at=' + TP.No.Value() + ' rows=';
        if TP.First() then
            repeat
                Seen += TP.No.Value() + ',';
            until not TP.Next();
        S.Note(Seen);
        TP.OK().Invoke();
    end;
}

codeunit 52703 "MX IN Raise List"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        S: Codeunit "MX IN State";
        Assert: Codeunit Assert;
    [Test] [HandlerFunctions('Hnd')]
    procedure CurrRecordAtOpen_ThenReads()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(false); P.Caption('CAPX'); R.SetRange("No.", 2, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('prep');
        S.SetMode('Y'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        P.GetRecord(V); S.Step('gr:' + Format(V."No."));
        S.Step('f:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/No/CAPX/No.: 2..3/3;r1:E-Y[];lm:No[I];ed:Yes[];cap:MX IN List[];g:0[];gr:0[];f:[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'CurrRecordAtOpen_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure CurrRecordAtOpen_ThenRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(false); P.Caption('CAPX'); R.SetRange("No.", 2, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('prep');
        S.SetMode('Y'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/No/CAPX/No.: 2..3/3;r1:E-Y[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[I];end[];',
            S.Notes(), 'CurrRecordAtOpen_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure CurrRecordInHandler_ThenReads()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(false); P.Caption('CAPX'); R.SetRange("No.", 2, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('prep');
        S.SetMode('2'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        P.GetRecord(V); S.Step('gr:' + Format(V."No."));
        S.Step('f:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/No/CAPX/No.: 2..3/3;h0[];r1:E-Y[];lm:No[I];ed:Yes[];cap:MX IN List[];g:0[];gr:0[];f:[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'CurrRecordInHandler_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure CurrRecordInHandler_ThenRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(false); P.Caption('CAPX'); R.SetRange("No.", 2, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('prep');
        S.SetMode('2'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/No/CAPX/No.: 2..3/3;h0[];r1:E-Y[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[I];end[];',
            S.Notes(), 'CurrRecordInHandler_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure NewRecordAtOpen_ThenReads()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(true); P.Caption('CAPX'); R.SetRange("No.", 99); P.SetTableView(R); S.Step('prep');
        S.SetMode('N'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        P.GetRecord(V); S.Step('gr:' + Format(V."No."));
        S.Step('f:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/No/CAPX/No.: 99/0;r1:E-N[];lm:No[I];ed:Yes[];cap:MX IN List[];g:0[];gr:0[];f:[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'NewRecordAtOpen_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure NewRecordAtOpen_ThenRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(true); P.Caption('CAPX'); R.SetRange("No.", 99); P.SetTableView(R); S.Step('prep');
        S.SetMode('N'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/No/CAPX/No.: 99/0;r1:E-N[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[I];end[];',
            S.Notes(), 'NewRecordAtOpen_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure NewRecordInHandler_ThenReads()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(true); P.Caption('CAPX'); R.SetRange("No.", 2, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('prep');
        S.SetMode('3'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        P.GetRecord(V); S.Step('gr:' + Format(V."No."));
        S.Step('f:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/No/CAPX/No.: 2..3/3;h0[];r1:E-N[];lm:No[I];ed:Yes[];cap:MX IN List[];g:0[];gr:0[];f:[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'NewRecordInHandler_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure NewRecordInHandler_ThenRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); P.LookupMode(true); P.Editable(true); P.Caption('CAPX'); R.SetRange("No.", 2, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('prep');
        S.SetMode('3'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/Yes/No/CAPX/No.: 2..3/3;h0[];r1:E-N[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[I];end[];',
            S.Notes(), 'NewRecordInHandler_ThenRun');
    end;
    [ModalPageHandler]
    procedure Hnd(var TP: TestPage "MX IN List")
    var
        Seen: Text;
        Moved: Boolean;
    begin
        case S.Mode() of
            'H': Error('E-H');
            '2': begin S.Step('h0'); S.SetMode('Y'); Moved := TP.Previous(); S.SetMode('K'); S.Step('hy:' + Format(Moved) + ' ' + TP.No.Value()); end;
            '3': begin S.Step('h0'); S.SetMode('N'); TP.New(); S.SetMode('K'); S.Step('hn:' + TP.No.Value()); end;
        end;
        Seen := 'at=' + TP.No.Value() + ' rows=';
        if TP.First() then
            repeat
                Seen += TP.No.Value() + ',';
            until not TP.Next();
        S.Note(Seen);
        TP.OK().Invoke();
    end;
}
