// Issue 6924 (al-runtime-rs): a Page variable around a RunModal that ended in an error raised by OnInit, OnNewRecord,
// OnAfterGetCurrRecord, OnOpenPage or the ModalPageHandler, and OnInit raising in a call that builds the page.
// Scope: in. Fixtures: the objects of MxModalCloseOnInitPages.al.
// Each test compares the notes written by the steps. "label[I]" means that OnInit ran once in that step, "label[]" that it
// did not run. "o:" lines are written by OnOpenPage: global/LookupMode/Editable/Caption/filters/No. of Rec.
// "at=X rows=..." is written by the handler: the row it stood on and the rows it walked. 0 is the new-row line.
// Measured on BC 27.5, 28.5 and 29.0; the answers are the same on the three.
codeunit 52706 "MX IN Filter Card"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        S: Codeunit "MX IN State";
        Assert: Codeunit Assert;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_Filter_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF(); S.Step('f0:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:No.: 2..3[I];o:0/No/Yes/MX IN Card/No.: 2..3/0;at=2 rows=2,3,;r1:NOERR[];o:0/No/Yes/MX IN Card/No.: 2..3/3;at=3 rows=2,3,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_Filter_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_Filter_ThenReadRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF(); S.Step('f0:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('f1:' + P.GetF()); S.Step('rows:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:No.: 2..3[I];o:0/No/Yes/MX IN Card/No.: 2..3/0;at=2 rows=2,3,;r1:NOERR[];f1:No.: 2..3[];rows:2[];o:0/No/Yes/MX IN Card/No.: 2..3/3;at=3 rows=2,3,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_Filter_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_Group2Filter_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF2(); S.Step('f0:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:[I];o:0/No/Yes/MX IN Card//0;at=2 rows=2,3,;r1:NOERR[];o:0/No/Yes/MX IN Card//3;at=3 rows=2,3,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_Group2Filter_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_Group2Filter_ThenReadRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF2(); S.Step('f0:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('f1:' + P.GetF()); S.Step('rows:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:[I];o:0/No/Yes/MX IN Card//0;at=2 rows=2,3,;r1:NOERR[];f1:[];rows:2[];o:0/No/Yes/MX IN Card//3;at=3 rows=2,3,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_Group2Filter_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_PositionThenSameView()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;at=2 rows=1,2,3,;r1:NOERR[];again[];o:0/No/Yes/MX IN Card/No.: 1..3/3;at=3 rows=1,2,3,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_PositionThenSameView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_PositionThenOtherView()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 3, 4); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;at=2 rows=1,2,3,;r1:NOERR[];again[];o:0/No/Yes/MX IN Card/No.: 3..4/3;at=3 rows=3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_PositionThenOtherView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_PositionThenNothing()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
         S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;at=2 rows=1,2,3,;r1:NOERR[];again[];o:0/No/Yes/MX IN Card/No.: 1..3/3;at=3 rows=1,2,3,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_PositionThenNothing');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_PositionThenSetRecord()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.Get(2); P.SetRecord(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;at=2 rows=1,2,3,;r1:NOERR[];again[];o:0/No/Yes/MX IN Card/No.: 1..3/2;at=2 rows=1,2,3,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_PositionThenSetRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_PositionThenRecordThenView()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.Get(3); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;at=2 rows=1,2,3,;r1:NOERR[];again[];o:0/No/Yes/MX IN Card/No.: 1..3/3;at=3 rows=1,2,3,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_PositionThenRecordThenView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_PositionThenViewThenRecord()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 1, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;at=2 rows=1,2,3,;r1:NOERR[];again[];o:0/No/Yes/MX IN Card/No.: 1..3/3;at=3 rows=1,2,3,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_PositionThenViewThenRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_PositionThenEmptyView()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;at=2 rows=1,2,3,;r1:NOERR[];again[];o:0/No/Yes/MX IN Card//3;at=3 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_PositionThenEmptyView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_Filter_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF(); S.Step('f0:' + P.GetF());
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:No.: 2..3[I];o:0/No/Yes/MX IN Card/No.: 2..3/0;r1:E-H[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];end[];',
            S.Notes(), 'HandlerError_Filter_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_Filter_ThenReadRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF(); S.Step('f0:' + P.GetF());
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('f1:' + P.GetF()); S.Step('rows:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:No.: 2..3[I];o:0/No/Yes/MX IN Card/No.: 2..3/0;r1:E-H[];f1:[I];rows:4[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_Filter_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_Group2Filter_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF2(); S.Step('f0:' + P.GetF());
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:[I];o:0/No/Yes/MX IN Card//0;r1:E-H[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];end[];',
            S.Notes(), 'HandlerError_Group2Filter_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_Group2Filter_ThenReadRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF2(); S.Step('f0:' + P.GetF());
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('f1:' + P.GetF()); S.Step('rows:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:[I];o:0/No/Yes/MX IN Card//0;r1:E-H[];f1:[I];rows:4[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_Group2Filter_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_PositionThenSameView()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;r1:E-H[];again[I];o:0/No/Yes/MX IN Card/No.: 1..3/0;at=1 rows=1,2,3,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_PositionThenSameView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_PositionThenOtherView()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 3, 4); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;r1:E-H[];again[I];o:0/No/Yes/MX IN Card/No.: 3..4/0;at=3 rows=3,4,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_PositionThenOtherView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_PositionThenNothing()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
         S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;r1:E-H[];again[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];end[];',
            S.Notes(), 'HandlerError_PositionThenNothing');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_PositionThenSetRecord()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.Get(2); P.SetRecord(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;r1:E-H[];again[I];o:0/No/Yes/MX IN Card//2;at=2 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_PositionThenSetRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_PositionThenRecordThenView()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.Get(3); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;r1:E-H[];again[I];o:0/No/Yes/MX IN Card/No.: 1..3/3;at=3 rows=1,2,3,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_PositionThenRecordThenView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_PositionThenViewThenRecord()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 1, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;r1:E-H[];again[I];o:0/No/Yes/MX IN Card/No.: 1..3/3;at=3 rows=1,2,3,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_PositionThenViewThenRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_PositionThenEmptyView()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;r1:E-H[];again[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_PositionThenEmptyView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_Filter_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF(); S.Step('f0:' + P.GetF());
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:No.: 2..3[I];o:0/No/Yes/MX IN Card/No.: 2..3/0;r1:E-O[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];end[];',
            S.Notes(), 'OpenError_Filter_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_Filter_ThenReadRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF(); S.Step('f0:' + P.GetF());
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('f1:' + P.GetF()); S.Step('rows:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:No.: 2..3[I];o:0/No/Yes/MX IN Card/No.: 2..3/0;r1:E-O[];f1:[I];rows:4[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_Filter_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_Group2Filter_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF2(); S.Step('f0:' + P.GetF());
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:[I];o:0/No/Yes/MX IN Card//0;r1:E-O[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];end[];',
            S.Notes(), 'OpenError_Group2Filter_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_Group2Filter_ThenReadRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF2(); S.Step('f0:' + P.GetF());
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('f1:' + P.GetF()); S.Step('rows:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:[I];o:0/No/Yes/MX IN Card//0;r1:E-O[];f1:[I];rows:4[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_Group2Filter_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_PositionThenSameView()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;r1:E-O[];again[I];o:0/No/Yes/MX IN Card/No.: 1..3/0;at=1 rows=1,2,3,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_PositionThenSameView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_PositionThenOtherView()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 3, 4); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;r1:E-O[];again[I];o:0/No/Yes/MX IN Card/No.: 3..4/0;at=3 rows=3,4,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_PositionThenOtherView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_PositionThenNothing()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
         S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;r1:E-O[];again[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];end[];',
            S.Notes(), 'OpenError_PositionThenNothing');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_PositionThenSetRecord()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.Get(2); P.SetRecord(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;r1:E-O[];again[I];o:0/No/Yes/MX IN Card//2;at=2 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_PositionThenSetRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_PositionThenRecordThenView()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.Get(3); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;r1:E-O[];again[I];o:0/No/Yes/MX IN Card/No.: 1..3/3;at=3 rows=1,2,3,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_PositionThenRecordThenView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_PositionThenViewThenRecord()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 1, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;r1:E-O[];again[I];o:0/No/Yes/MX IN Card/No.: 1..3/3;at=3 rows=1,2,3,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_PositionThenViewThenRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_PositionThenEmptyView()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 1..3/2;r1:E-O[];again[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_PositionThenEmptyView');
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

codeunit 52707 "MX IN Filter List"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        S: Codeunit "MX IN State";
        Assert: Codeunit Assert;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_Filter_ThenRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF(); S.Step('f0:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:No.: 2..3[I];o:0/No/Yes/MX IN List/No.: 2..3/0;at=2 rows=2,3,0,;r1:NOERR[];o:0/No/Yes/MX IN List/No.: 2..3/0;at=2 rows=2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_Filter_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_Filter_ThenReadRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF(); S.Step('f0:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('f1:' + P.GetF()); S.Step('rows:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:No.: 2..3[I];o:0/No/Yes/MX IN List/No.: 2..3/0;at=2 rows=2,3,0,;r1:NOERR[];f1:No.: 2..3[];rows:2[];o:0/No/Yes/MX IN List/No.: 2..3/0;at=2 rows=2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_Filter_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_Group2Filter_ThenRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF2(); S.Step('f0:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:[I];o:0/No/Yes/MX IN List//0;at=2 rows=2,3,0,;r1:NOERR[];o:0/No/Yes/MX IN List//0;at=2 rows=2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_Group2Filter_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_Group2Filter_ThenReadRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF2(); S.Step('f0:' + P.GetF());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('f1:' + P.GetF()); S.Step('rows:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:[I];o:0/No/Yes/MX IN List//0;at=2 rows=2,3,0,;r1:NOERR[];f1:[];rows:2[];o:0/No/Yes/MX IN List//0;at=2 rows=2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_Group2Filter_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_PositionThenSameView()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;at=2 rows=1,2,3,0,;r1:NOERR[];again[];o:0/No/Yes/MX IN List/No.: 1..3/0;at=1 rows=1,2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_PositionThenSameView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_PositionThenOtherView()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 3, 4); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;at=2 rows=1,2,3,0,;r1:NOERR[];again[];o:0/No/Yes/MX IN List/No.: 3..4/0;at=3 rows=3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_PositionThenOtherView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_PositionThenNothing()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
         S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;at=2 rows=1,2,3,0,;r1:NOERR[];again[];o:0/No/Yes/MX IN List/No.: 1..3/0;at=1 rows=1,2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_PositionThenNothing');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_PositionThenSetRecord()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.Get(2); P.SetRecord(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;at=2 rows=1,2,3,0,;r1:NOERR[];again[];o:0/No/Yes/MX IN List/No.: 1..3/2;at=2 rows=1,2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_PositionThenSetRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_PositionThenRecordThenView()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.Get(3); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;at=2 rows=1,2,3,0,;r1:NOERR[];again[];o:0/No/Yes/MX IN List/No.: 1..3/3;at=3 rows=1,2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_PositionThenRecordThenView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_PositionThenViewThenRecord()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 1, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;at=2 rows=1,2,3,0,;r1:NOERR[];again[];o:0/No/Yes/MX IN List/No.: 1..3/3;at=3 rows=1,2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_PositionThenViewThenRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_PositionThenEmptyView()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;at=2 rows=1,2,3,0,;r1:NOERR[];again[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_PositionThenEmptyView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_Filter_ThenRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF(); S.Step('f0:' + P.GetF());
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:No.: 2..3[I];o:0/No/Yes/MX IN List/No.: 2..3/0;r1:E-H[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[I];end[];',
            S.Notes(), 'HandlerError_Filter_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_Filter_ThenReadRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF(); S.Step('f0:' + P.GetF());
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('f1:' + P.GetF()); S.Step('rows:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:No.: 2..3[I];o:0/No/Yes/MX IN List/No.: 2..3/0;r1:E-H[];f1:[I];rows:4[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_Filter_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_Group2Filter_ThenRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF2(); S.Step('f0:' + P.GetF());
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:[I];o:0/No/Yes/MX IN List//0;r1:E-H[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[I];end[];',
            S.Notes(), 'HandlerError_Group2Filter_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_Group2Filter_ThenReadRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF2(); S.Step('f0:' + P.GetF());
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('f1:' + P.GetF()); S.Step('rows:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:[I];o:0/No/Yes/MX IN List//0;r1:E-H[];f1:[I];rows:4[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_Group2Filter_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_PositionThenSameView()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;r1:E-H[];again[I];o:0/No/Yes/MX IN List/No.: 1..3/0;at=1 rows=1,2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_PositionThenSameView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_PositionThenOtherView()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 3, 4); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;r1:E-H[];again[I];o:0/No/Yes/MX IN List/No.: 3..4/0;at=3 rows=3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_PositionThenOtherView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_PositionThenNothing()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
         S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;r1:E-H[];again[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[I];end[];',
            S.Notes(), 'HandlerError_PositionThenNothing');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_PositionThenSetRecord()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.Get(2); P.SetRecord(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;r1:E-H[];again[I];o:0/No/Yes/MX IN List//2;at=2 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_PositionThenSetRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_PositionThenRecordThenView()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.Get(3); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;r1:E-H[];again[I];o:0/No/Yes/MX IN List/No.: 1..3/3;at=3 rows=1,2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_PositionThenRecordThenView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_PositionThenViewThenRecord()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 1, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;r1:E-H[];again[I];o:0/No/Yes/MX IN List/No.: 1..3/3;at=3 rows=1,2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_PositionThenViewThenRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_PositionThenEmptyView()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;r1:E-H[];again[I];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_PositionThenEmptyView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_Filter_ThenRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF(); S.Step('f0:' + P.GetF());
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:No.: 2..3[I];o:0/No/Yes/MX IN List/No.: 2..3/0;r1:E-O[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[I];end[];',
            S.Notes(), 'OpenError_Filter_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_Filter_ThenReadRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF(); S.Step('f0:' + P.GetF());
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('f1:' + P.GetF()); S.Step('rows:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:No.: 2..3[I];o:0/No/Yes/MX IN List/No.: 2..3/0;r1:E-O[];f1:[I];rows:4[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_Filter_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_Group2Filter_ThenRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF2(); S.Step('f0:' + P.GetF());
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:[I];o:0/No/Yes/MX IN List//0;r1:E-O[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[I];end[];',
            S.Notes(), 'OpenError_Group2Filter_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_Group2Filter_ThenReadRun()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.SetF2(); S.Step('f0:' + P.GetF());
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('f1:' + P.GetF()); S.Step('rows:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'f0:[I];o:0/No/Yes/MX IN List//0;r1:E-O[];f1:[I];rows:4[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_Group2Filter_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_PositionThenSameView()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;r1:E-O[];again[I];o:0/No/Yes/MX IN List/No.: 1..3/0;at=1 rows=1,2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_PositionThenSameView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_PositionThenOtherView()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 3, 4); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;r1:E-O[];again[I];o:0/No/Yes/MX IN List/No.: 3..4/0;at=3 rows=3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_PositionThenOtherView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_PositionThenNothing()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
         S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;r1:E-O[];again[];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[I];end[];',
            S.Notes(), 'OpenError_PositionThenNothing');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_PositionThenSetRecord()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.Get(2); P.SetRecord(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;r1:E-O[];again[I];o:0/No/Yes/MX IN List//2;at=2 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_PositionThenSetRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_PositionThenRecordThenView()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.Get(3); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;r1:E-O[];again[I];o:0/No/Yes/MX IN List/No.: 1..3/3;at=3 rows=1,2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_PositionThenRecordThenView');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_PositionThenViewThenRecord()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); R.SetRange("No.", 1, 3); P.SetTableView(R); R.Get(3); P.SetRecord(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;r1:E-O[];again[I];o:0/No/Yes/MX IN List/No.: 1..3/3;at=3 rows=1,2,3,0,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_PositionThenViewThenRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_PositionThenEmptyView()
    var
        P: Page "MX IN List";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Reset(); R.Get(2); P.SetRecord(R); R.SetRange("No.", 1, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Reset(); P.SetTableView(R); S.Step('again');
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN List/No.: 1..3/2;r1:E-O[];again[I];o:0/No/Yes/MX IN List//0;at=1 rows=1,2,3,4,0,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_PositionThenEmptyView');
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

codeunit 52708 "MX IN Temp Card"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        S: Codeunit "MX IN State";
        Assert: Codeunit Assert;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_TempRows_ThenRun()
    var
        P: Page "MX IN TCard";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TCard//6;at=6 rows=5,6,;r1:NOERR[];o:0/No/Yes/MX IN TCard//6;at=6 rows=5,6,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_TempRows_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_TempRows_ThenReadRun()
    var
        P: Page "MX IN TCard";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('rows:' + Format(P.Rows()) + ' cur:' + Format(P.Cur()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TCard//6;at=6 rows=5,6,;r1:NOERR[];rows:2 cur:6[];o:0/No/Yes/MX IN TCard//6;at=6 rows=5,6,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_TempRows_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_TempRows_ThenAddRow()
    var
        P: Page "MX IN TCard";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        P.AddRow(7); S.Step('add7:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TCard//6;at=6 rows=5,6,;r1:NOERR[];add7:3[];o:0/No/Yes/MX IN TCard//7;at=7 rows=5,6,7,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_TempRows_ThenAddRow');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_TempRows_AfterSetRecord()
    var
        P: Page "MX IN TCard";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); R."No." := 6; P.SetRecord(R); S.Step('prep:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep:2[I];o:0/No/Yes/MX IN TCard//6;at=6 rows=5,6,;r1:NOERR[];o:0/No/Yes/MX IN TCard//6;at=6 rows=5,6,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_TempRows_AfterSetRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_TempRows_ThenRun()
    var
        P: Page "MX IN TCard";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TCard//6;r1:E-H[];o:0/No/Yes/MX IN TCard//0;at= rows=;r2:NOERR[I];end[];',
            S.Notes(), 'HandlerError_TempRows_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_TempRows_ThenReadRun()
    var
        P: Page "MX IN TCard";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('rows:' + Format(P.Rows()) + ' cur:' + Format(P.Cur()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TCard//6;r1:E-H[];rows:0 cur:0[I];o:0/No/Yes/MX IN TCard//0;at= rows=;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_TempRows_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_TempRows_ThenAddRow()
    var
        P: Page "MX IN TCard";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        P.AddRow(7); S.Step('add7:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TCard//6;r1:E-H[];add7:1[I];o:0/No/Yes/MX IN TCard//7;at=7 rows=7,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_TempRows_ThenAddRow');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_TempRows_AfterSetRecord()
    var
        P: Page "MX IN TCard";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); R."No." := 6; P.SetRecord(R); S.Step('prep:' + Format(P.Rows()));
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep:2[I];o:0/No/Yes/MX IN TCard//6;r1:E-H[];o:0/No/Yes/MX IN TCard//0;at= rows=;r2:NOERR[I];end[];',
            S.Notes(), 'HandlerError_TempRows_AfterSetRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_TempRows_ThenRun()
    var
        P: Page "MX IN TCard";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TCard//6;r1:E-O[];o:0/No/Yes/MX IN TCard//0;at= rows=;r2:NOERR[I];end[];',
            S.Notes(), 'OpenError_TempRows_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_TempRows_ThenReadRun()
    var
        P: Page "MX IN TCard";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('rows:' + Format(P.Rows()) + ' cur:' + Format(P.Cur()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TCard//6;r1:E-O[];rows:0 cur:0[I];o:0/No/Yes/MX IN TCard//0;at= rows=;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_TempRows_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_TempRows_ThenAddRow()
    var
        P: Page "MX IN TCard";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        P.AddRow(7); S.Step('add7:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TCard//6;r1:E-O[];add7:1[I];o:0/No/Yes/MX IN TCard//7;at=7 rows=7,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_TempRows_ThenAddRow');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_TempRows_AfterSetRecord()
    var
        P: Page "MX IN TCard";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); R."No." := 6; P.SetRecord(R); S.Step('prep:' + Format(P.Rows()));
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep:2[I];o:0/No/Yes/MX IN TCard//6;r1:E-O[];o:0/No/Yes/MX IN TCard//0;at= rows=;r2:NOERR[I];end[];',
            S.Notes(), 'OpenError_TempRows_AfterSetRecord');
    end;
    [ModalPageHandler]
    procedure Hnd(var TP: TestPage "MX IN TCard")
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

codeunit 52709 "MX IN Temp List"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        S: Codeunit "MX IN State";
        Assert: Codeunit Assert;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_TempRows_ThenRun()
    var
        P: Page "MX IN TList";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TList//6;at=6 rows=5,6,0,;r1:NOERR[];o:0/No/Yes/MX IN TList//0;at=5 rows=5,6,0,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_TempRows_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_TempRows_ThenReadRun()
    var
        P: Page "MX IN TList";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('rows:' + Format(P.Rows()) + ' cur:' + Format(P.Cur()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TList//6;at=6 rows=5,6,0,;r1:NOERR[];rows:2 cur:0[];o:0/No/Yes/MX IN TList//0;at=5 rows=5,6,0,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_TempRows_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_TempRows_ThenAddRow()
    var
        P: Page "MX IN TList";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        P.AddRow(7); S.Step('add7:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TList//6;at=6 rows=5,6,0,;r1:NOERR[];add7:3[];o:0/No/Yes/MX IN TList//7;at=7 rows=5,6,7,0,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_TempRows_ThenAddRow');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Returned_TempRows_AfterSetRecord()
    var
        P: Page "MX IN TList";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); R."No." := 6; P.SetRecord(R); S.Step('prep:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep:2[I];o:0/No/Yes/MX IN TList//6;at=6 rows=5,6,0,;r1:NOERR[];o:0/No/Yes/MX IN TList//0;at=5 rows=5,6,0,;r2:NOERR[];end[];',
            S.Notes(), 'Returned_TempRows_AfterSetRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_TempRows_ThenRun()
    var
        P: Page "MX IN TList";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TList//6;r1:E-H[];o:0/No/Yes/MX IN TList//0;at=0 rows=;r2:NOERR[I];end[];',
            S.Notes(), 'HandlerError_TempRows_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_TempRows_ThenReadRun()
    var
        P: Page "MX IN TList";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('rows:' + Format(P.Rows()) + ' cur:' + Format(P.Cur()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TList//6;r1:E-H[];rows:0 cur:0[I];o:0/No/Yes/MX IN TList//0;at=0 rows=;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_TempRows_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_TempRows_ThenAddRow()
    var
        P: Page "MX IN TList";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        P.AddRow(7); S.Step('add7:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TList//6;r1:E-H[];add7:1[I];o:0/No/Yes/MX IN TList//7;at=7 rows=7,0,;r2:NOERR[];end[];',
            S.Notes(), 'HandlerError_TempRows_ThenAddRow');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure HandlerError_TempRows_AfterSetRecord()
    var
        P: Page "MX IN TList";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); R."No." := 6; P.SetRecord(R); S.Step('prep:' + Format(P.Rows()));
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep:2[I];o:0/No/Yes/MX IN TList//6;r1:E-H[];o:0/No/Yes/MX IN TList//0;at=0 rows=;r2:NOERR[I];end[];',
            S.Notes(), 'HandlerError_TempRows_AfterSetRecord');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_TempRows_ThenRun()
    var
        P: Page "MX IN TList";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TList//6;r1:E-O[];o:0/No/Yes/MX IN TList//0;at=0 rows=;r2:NOERR[I];end[];',
            S.Notes(), 'OpenError_TempRows_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_TempRows_ThenReadRun()
    var
        P: Page "MX IN TList";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('rows:' + Format(P.Rows()) + ' cur:' + Format(P.Cur()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TList//6;r1:E-O[];rows:0 cur:0[I];o:0/No/Yes/MX IN TList//0;at=0 rows=;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_TempRows_ThenReadRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_TempRows_ThenAddRow()
    var
        P: Page "MX IN TList";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); S.Step('add:' + Format(P.Rows()));
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        P.AddRow(7); S.Step('add7:' + Format(P.Rows()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'add:2[I];o:0/No/Yes/MX IN TList//6;r1:E-O[];add7:1[I];o:0/No/Yes/MX IN TList//7;at=7 rows=7,0,;r2:NOERR[];end[];',
            S.Notes(), 'OpenError_TempRows_ThenAddRow');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure OpenError_TempRows_AfterSetRecord()
    var
        P: Page "MX IN TList";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.AddRow(5); P.AddRow(6); R."No." := 6; P.SetRecord(R); S.Step('prep:' + Format(P.Rows()));
        S.SetMode('O'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep:2[I];o:0/No/Yes/MX IN TList//6;r1:E-O[];o:0/No/Yes/MX IN TList//0;at=0 rows=;r2:NOERR[I];end[];',
            S.Notes(), 'OpenError_TempRows_AfterSetRecord');
    end;
    [ModalPageHandler]
    procedure Hnd(var TP: TestPage "MX IN TList")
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
