// Issue 6924 (al-runtime-rs): a Page variable around a RunModal that ended in an error raised by OnInit, OnNewRecord,
// OnAfterGetCurrRecord, OnOpenPage or the ModalPageHandler, and OnInit raising in a call that builds the page.
// Scope: in. Fixtures: the objects of MxModalCloseOnInitPages.al.
// Each test compares the notes written by the steps. "label[I]" means that OnInit ran once in that step, "label[]" that it
// did not run. "o:" lines are written by OnOpenPage: global/LookupMode/Editable/Caption/filters/No. of Rec.
// "at=X rows=..." is written by the handler: the row it stood on and the rows it walked. 0 is the new-row line.
// Measured on BC 27.5, 28.5 and 29.0; the answers are the same on the three.
codeunit 52701 "MX IN Fresh Variable"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        S: Codeunit "MX IN State";
        Assert: Codeunit Assert;
    [Test] [HandlerFunctions('Hnd')]
    procedure Untouched_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
         S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2a:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[];r1:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2a:NOERR[];end[];',
            S.Notes(), 'Untouched_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Untouched_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
         S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2a:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[];r1:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2a:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Untouched_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Untouched_ThenRaiseAgain()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
         S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2b:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r3a:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[];r1:E-I[I];r2b:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r3a:NOERR[];end[];',
            S.Notes(), 'Untouched_ThenRaiseAgain');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure LookupMode_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2a:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r1:NOERR[];lm:Yes[];ed:Yes[];cap:MX IN Card[];g:0[];o:0/Yes/Yes/MX IN Card//4;at=4 rows=1,2,3,4,;r2a:NOERR[];end[];',
            S.Notes(), 'LookupMode_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure LookupMode_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2a:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r1:NOERR[];o:0/Yes/Yes/MX IN Card//4;at=4 rows=1,2,3,4,;r2a:NOERR[];lm:Yes[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'LookupMode_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure LookupMode_ThenRaiseAgain()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2b:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r3a:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r1:NOERR[];o:0/Yes/Yes/MX IN Card//4;at=4 rows=1,2,3,4,;r2b:NOERR[];lm:Yes[];ed:Yes[];cap:MX IN Card[];g:0[];o:0/Yes/Yes/MX IN Card//4;at=4 rows=1,2,3,4,;r3a:NOERR[];end[];',
            S.Notes(), 'LookupMode_ThenRaiseAgain');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Editable_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.Editable(false); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2a:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/No/MX IN Card//0;at=1 rows=1,2,3,4,;r1:NOERR[];lm:No[];ed:No[];cap:MX IN Card[];g:0[];o:0/No/No/MX IN Card//4;at=4 rows=1,2,3,4,;r2a:NOERR[];end[];',
            S.Notes(), 'Editable_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Editable_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.Editable(false); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2a:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/No/MX IN Card//0;at=1 rows=1,2,3,4,;r1:NOERR[];o:0/No/No/MX IN Card//4;at=4 rows=1,2,3,4,;r2a:NOERR[];lm:No[];ed:No[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Editable_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Editable_ThenRaiseAgain()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.Editable(false); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2b:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r3a:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/No/MX IN Card//0;at=1 rows=1,2,3,4,;r1:NOERR[];o:0/No/No/MX IN Card//4;at=4 rows=1,2,3,4,;r2b:NOERR[];lm:No[];ed:No[];cap:MX IN Card[];g:0[];o:0/No/No/MX IN Card//4;at=4 rows=1,2,3,4,;r3a:NOERR[];end[];',
            S.Notes(), 'Editable_ThenRaiseAgain');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Caption_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.Caption('CAPX'); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2a:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/CAPX//0;at=1 rows=1,2,3,4,;r1:NOERR[];lm:No[];ed:Yes[];cap:CAPX[];g:0[];o:0/No/Yes/CAPX//4;at=4 rows=1,2,3,4,;r2a:NOERR[];end[];',
            S.Notes(), 'Caption_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Caption_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.Caption('CAPX'); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2a:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/CAPX//0;at=1 rows=1,2,3,4,;r1:NOERR[];o:0/No/Yes/CAPX//4;at=4 rows=1,2,3,4,;r2a:NOERR[];lm:No[];ed:Yes[];cap:CAPX[];g:0[];end[];',
            S.Notes(), 'Caption_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Caption_ThenRaiseAgain()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.Caption('CAPX'); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2b:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r3a:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/CAPX//0;at=1 rows=1,2,3,4,;r1:NOERR[];o:0/No/Yes/CAPX//4;at=4 rows=1,2,3,4,;r2b:NOERR[];lm:No[];ed:Yes[];cap:CAPX[];g:0[];o:0/No/Yes/CAPX//4;at=4 rows=1,2,3,4,;r3a:NOERR[];end[];',
            S.Notes(), 'Caption_ThenRaiseAgain');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure ThreeSettings_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('CAPX'); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2a:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/CAPX//0;at=1 rows=1,2,3,4,;r1:NOERR[];lm:Yes[];ed:No[];cap:CAPX[];g:0[];o:0/Yes/No/CAPX//4;at=4 rows=1,2,3,4,;r2a:NOERR[];end[];',
            S.Notes(), 'ThreeSettings_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure ThreeSettings_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('CAPX'); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2a:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/CAPX//0;at=1 rows=1,2,3,4,;r1:NOERR[];o:0/Yes/No/CAPX//4;at=4 rows=1,2,3,4,;r2a:NOERR[];lm:Yes[];ed:No[];cap:CAPX[];g:0[];end[];',
            S.Notes(), 'ThreeSettings_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure ThreeSettings_ThenRaiseAgain()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('CAPX'); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2b:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r3a:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/CAPX//0;at=1 rows=1,2,3,4,;r1:NOERR[];o:0/Yes/No/CAPX//4;at=4 rows=1,2,3,4,;r2b:NOERR[];lm:Yes[];ed:No[];cap:CAPX[];g:0[];o:0/Yes/No/CAPX//4;at=4 rows=1,2,3,4,;r3a:NOERR[];end[];',
            S.Notes(), 'ThreeSettings_ThenRaiseAgain');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure SetRecord_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Get(3); P.SetRecord(R); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2a:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card//3;at=3 rows=1,2,3,4,;r1:NOERR[];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//4;at=4 rows=1,2,3,4,;r2a:NOERR[];end[];',
            S.Notes(), 'SetRecord_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure SetRecord_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Get(3); P.SetRecord(R); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2a:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card//3;at=3 rows=1,2,3,4,;r1:NOERR[];o:0/No/Yes/MX IN Card//4;at=4 rows=1,2,3,4,;r2a:NOERR[];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'SetRecord_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure SetRecord_ThenRaiseAgain()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Get(3); P.SetRecord(R); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2b:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r3a:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card//3;at=3 rows=1,2,3,4,;r1:NOERR[];o:0/No/Yes/MX IN Card//4;at=4 rows=1,2,3,4,;r2b:NOERR[];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//4;at=4 rows=1,2,3,4,;r3a:NOERR[];end[];',
            S.Notes(), 'SetRecord_ThenRaiseAgain');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure SetTableView_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.SetRange("No.", 2, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2a:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 2..3/0;at=2 rows=2,3,;r1:NOERR[];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card/No.: 2..3/3;at=3 rows=2,3,;r2a:NOERR[];end[];',
            S.Notes(), 'SetTableView_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure SetTableView_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.SetRange("No.", 2, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2a:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 2..3/0;at=2 rows=2,3,;r1:NOERR[];o:0/No/Yes/MX IN Card/No.: 2..3/3;at=3 rows=2,3,;r2a:NOERR[];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'SetTableView_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure SetTableView_ThenRaiseAgain()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.SetRange("No.", 2, 3); P.SetTableView(R); S.Step('prep');
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2b:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r3a:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/No/Yes/MX IN Card/No.: 2..3/0;at=2 rows=2,3,;r1:NOERR[];o:0/No/Yes/MX IN Card/No.: 2..3/3;at=3 rows=2,3,;r2b:NOERR[];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card/No.: 2..3/3;at=3 rows=2,3,;r3a:NOERR[];end[];',
            S.Notes(), 'SetTableView_ThenRaiseAgain');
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

codeunit 52710 "MX IN Init In Call"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        S: Codeunit "MX IN State";
        Assert: Codeunit Assert;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_SetLookupMode_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin P.LookupMode(true); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Fresh_SetLookupMode_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_SetLookupMode_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin P.LookupMode(true); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Fresh_SetLookupMode_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_SetLookupMode_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin P.LookupMode(true); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Cleared_SetLookupMode_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_SetLookupMode_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin P.LookupMode(true); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Cleared_SetLookupMode_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_SetEditable_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin P.Editable(false); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Fresh_SetEditable_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_SetEditable_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin P.Editable(false); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Fresh_SetEditable_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_SetEditable_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin P.Editable(false); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Cleared_SetEditable_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_SetEditable_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin P.Editable(false); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Cleared_SetEditable_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_SetCaption_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin P.Caption('CAPX'); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Fresh_SetCaption_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_SetCaption_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin P.Caption('CAPX'); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Fresh_SetCaption_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_SetCaption_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin P.Caption('CAPX'); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Cleared_SetCaption_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_SetCaption_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin P.Caption('CAPX'); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Cleared_SetCaption_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_SetRecord_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Get(3); S.SetMode('I'); ClearLastError(); asserterror begin P.SetRecord(R); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Fresh_SetRecord_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_SetRecord_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.Get(3); S.SetMode('I'); ClearLastError(); asserterror begin P.SetRecord(R); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Fresh_SetRecord_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_SetRecord_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Get(3); S.SetMode('I'); ClearLastError(); asserterror begin P.SetRecord(R); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Cleared_SetRecord_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_SetRecord_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.Get(3); S.SetMode('I'); ClearLastError(); asserterror begin P.SetRecord(R); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Cleared_SetRecord_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_SetTableView_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.SetRange("No.", 2, 3); S.SetMode('I'); ClearLastError(); asserterror begin P.SetTableView(R); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Fresh_SetTableView_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_SetTableView_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        R.SetRange("No.", 2, 3); S.SetMode('I'); ClearLastError(); asserterror begin P.SetTableView(R); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Fresh_SetTableView_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_SetTableView_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.SetRange("No.", 2, 3); S.SetMode('I'); ClearLastError(); asserterror begin P.SetTableView(R); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Cleared_SetTableView_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_SetTableView_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        R.SetRange("No.", 2, 3); S.SetMode('I'); ClearLastError(); asserterror begin P.SetTableView(R); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Cleared_SetTableView_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_PageProcedure_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin P.SetG(5); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Fresh_PageProcedure_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_PageProcedure_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin P.SetG(5); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Fresh_PageProcedure_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_PageProcedure_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin P.SetG(5); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Cleared_PageProcedure_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_PageProcedure_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin P.SetG(5); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Cleared_PageProcedure_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_ReadGlobal_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(Format(P.GetG())); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Fresh_ReadGlobal_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_ReadGlobal_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(Format(P.GetG())); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Fresh_ReadGlobal_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_ReadGlobal_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(Format(P.GetG())); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Cleared_ReadGlobal_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_ReadGlobal_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(Format(P.GetG())); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Cleared_ReadGlobal_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_ReadLookupMode_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(Format(P.LookupMode())); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Fresh_ReadLookupMode_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_ReadLookupMode_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(Format(P.LookupMode())); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Fresh_ReadLookupMode_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_ReadLookupMode_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(Format(P.LookupMode())); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Cleared_ReadLookupMode_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_ReadLookupMode_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(Format(P.LookupMode())); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Cleared_ReadLookupMode_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_ReadEditable_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(Format(P.Editable())); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Fresh_ReadEditable_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_ReadEditable_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(Format(P.Editable())); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Fresh_ReadEditable_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_ReadEditable_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(Format(P.Editable())); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Cleared_ReadEditable_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_ReadEditable_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(Format(P.Editable())); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Cleared_ReadEditable_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_ReadCaption_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(P.Caption()); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Fresh_ReadCaption_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Fresh_ReadCaption_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(P.Caption()); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Fresh_ReadCaption_ThenRun');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_ReadCaption_ThenReads()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(P.Caption()); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];lm:No[I];ed:Yes[];cap:MX IN Card[];g:0[];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[];end[];',
            S.Notes(), 'Cleared_ReadCaption_ThenReads');
    end;
    [Test] [HandlerFunctions('Hnd')]
    procedure Cleared_ReadCaption_ThenRun()
    var
        P: Page "MX IN Card";
        R: Record "MX IN Row";
        V: Record "MX IN Row";
    begin
        S.Reset(); S.Seed();
        P.LookupMode(true); P.Editable(false); P.Caption('OLD'); S.Step('prep');
        S.SetMode('H'); ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r1:' + S.Err());
        S.SetMode('I'); ClearLastError(); asserterror begin S.Note(P.Caption()); Error('NOERR'); end; S.SetMode('K'); S.Step('c:' + S.Err());
        ClearLastError(); asserterror begin P.RunModal(); Error('NOERR'); end; S.SetMode('K'); S.Step('r2:' + S.Err());
        S.Step('lm:' + Format(P.LookupMode())); S.Step('ed:' + Format(P.Editable())); S.Step('cap:' + P.Caption()); S.Step('g:' + Format(P.GetG()));

        S.Step('end');
        Assert.AreEqual(
            'prep[I];o:0/Yes/No/OLD//0;r1:E-H[];c:E-I[I];o:0/No/Yes/MX IN Card//0;at=1 rows=1,2,3,4,;r2:NOERR[I];lm:No[];ed:Yes[];cap:MX IN Card[];g:0[];end[];',
            S.Notes(), 'Cleared_ReadCaption_ThenRun');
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
