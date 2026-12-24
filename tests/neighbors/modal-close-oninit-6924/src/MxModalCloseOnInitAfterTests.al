// Issue 6924 (al-runtime-rs): a Page variable around a RunModal that ended in an error raised by OnInit, OnNewRecord,
// OnAfterGetCurrRecord, OnOpenPage or the ModalPageHandler, and OnInit raising in a call that builds the page.
// Scope: in. Fixtures: the objects of MxModalCloseOnInitPages.al.
// Each test compares the notes written by the steps. "label[I]" means that OnInit ran once in that step, "label[]" that it
// did not run. "o:" lines are written by OnOpenPage: global/LookupMode/Editable/Caption/filters/No. of Rec.
// "at=X rows=..." is written by the handler: the row it stood on and the rows it walked. 0 is the new-row line.
// Measured on BC 27.5, 28.5 and 29.0; the answers are the same on the three.
codeunit 52704 "MX IN After Card"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        S: Codeunit "MX IN State";
        Assert: Codeunit Assert;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_SrCallRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Get(3); P.SetRecord(R); S.Step('sr');
        S.Step('call:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN Card//0;r1:E-H[];sr[I];call:0[];o:0/No/Yes/MX IN Card//3;at=3 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_SrCallRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_CallSrRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('call:' + Format(P.GetG()));
        R.Get(3); P.SetRecord(R); S.Step('sr');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN Card//0;r1:E-H[];call:0[I];sr[];o:0/No/Yes/MX IN Card//3;at=3 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_CallSrRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_SrRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Get(3); P.SetRecord(R); S.Step('sr');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN Card//0;r1:E-H[];sr[I];o:0/No/Yes/MX IN Card//3;at=3 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_SrRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_TvCallRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.SetRange("No.", 2, 3); P.SetTableView(R); S.Step('tv');
        S.Step('call:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN Card//0;r1:E-H[];tv[I];call:0[];o:0/No/Yes/MX IN Card/No.: 2..3/0;at=2 rows=2,3,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_TvCallRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_CallTvRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('call:' + Format(P.GetG()));
        R.SetRange("No.", 2, 3); P.SetTableView(R); S.Step('tv');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN Card//0;r1:E-H[];call:0[I];tv[];o:0/No/Yes/MX IN Card/No.: 2..3/0;at=2 rows=2,3,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_CallTvRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_TvRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.SetRange("No.", 2, 3); P.SetTableView(R); S.Step('tv');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN Card//0;r1:E-H[];tv[I];o:0/No/Yes/MX IN Card/No.: 2..3/0;at=2 rows=2,3,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_TvRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_SetgSrRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        P.SetG(7); S.Step('setg');
        R.Get(3); P.SetRecord(R); S.Step('sr');
        S.Step('call:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN Card//0;r1:E-H[];setg[I];sr[];call:7[];o:7/No/Yes/MX IN Card//3;at=3 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_SetgSrRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_LmSrRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        P.LookupMode(true); S.Step('lm');
        R.Get(3); P.SetRecord(R); S.Step('sr');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN Card//0;r1:E-H[];lm[I];sr[];o:0/Yes/Yes/MX IN Card//3;at=3 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_LmSrRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_Run()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN Card//0;r1:E-H[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];end[];',
            S.Notes(), 'Failed_Run');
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

codeunit 52705 "MX IN After List"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        S: Codeunit "MX IN State";
        Assert: Codeunit Assert;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_SrCallRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Get(3); P.SetRecord(R); S.Step('sr');
        S.Step('call:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN List//0;r1:E-H[];sr[I];call:0[];o:0/No/Yes/MX IN List//3;at=3 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_SrCallRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_CallSrRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('call:' + Format(P.GetG()));
        R.Get(3); P.SetRecord(R); S.Step('sr');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN List//0;r1:E-H[];call:0[I];sr[];o:0/No/Yes/MX IN List//3;at=3 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_CallSrRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_SrRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Get(3); P.SetRecord(R); S.Step('sr');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN List//0;r1:E-H[];sr[I];o:0/No/Yes/MX IN List//3;at=3 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_SrRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_TvCallRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.SetRange("No.", 2, 3); P.SetTableView(R); S.Step('tv');
        S.Step('call:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN List//0;r1:E-H[];tv[I];call:0[];o:0/No/Yes/MX IN List/No.: 2..3/0;at=2 rows=2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_TvCallRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_CallTvRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('call:' + Format(P.GetG()));
        R.SetRange("No.", 2, 3); P.SetTableView(R); S.Step('tv');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN List//0;r1:E-H[];call:0[I];tv[];o:0/No/Yes/MX IN List/No.: 2..3/0;at=2 rows=2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_CallTvRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_TvRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.SetRange("No.", 2, 3); P.SetTableView(R); S.Step('tv');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN List//0;r1:E-H[];tv[I];o:0/No/Yes/MX IN List/No.: 2..3/0;at=2 rows=2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_TvRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_SetgSrRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        P.SetG(7); S.Step('setg');
        R.Get(3); P.SetRecord(R); S.Step('sr');
        S.Step('call:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN List//0;r1:E-H[];setg[I];sr[];call:7[];o:7/No/Yes/MX IN List//3;at=3 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_SetgSrRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_LmSrRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        P.LookupMode(true); S.Step('lm');
        R.Get(3); P.SetRecord(R); S.Step('sr');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN List//0;r1:E-H[];lm[I];sr[];o:0/Yes/No/MX IN List//3;at=3 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Failed_LmSrRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Failed_Run()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetG(5); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:5/No/Yes/MX IN List//0;r1:E-H[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[I];end[];',
            S.Notes(), 'Failed_Run');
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
