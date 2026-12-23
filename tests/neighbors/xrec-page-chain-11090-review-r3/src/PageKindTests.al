// A filter and a key written through Rec or xRec in page code, read through the other one: the kinds of page code that
// review round 5 of al-runner PR 11105 named. Expected values: BC of the 28 series, minor 5 (the same cells are in "XPV Tests", corpus PR 2490).
codeunit 52340 "NB3 PK Card A Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB3 PK Log";

    local procedure Setup()
    var
        R: Record "NB3 PK Row";
        I: Integer;
    begin
        Log.Reset();
        R.DeleteAll();
        for I := 1 to 3 do begin
            R.Init();
            R.Code := 'R' + Format(I);
            R.K := 'K';
            R.Insert();
        end;
        ClearLastError();
    end;

    [ModalPageHandler]
    procedure Pick(var P: TestPage "NB3 PK Pick")
    begin
        P.GoToKey('R2');
        P.OK().Invoke();
    end;

    local procedure Nav()
    var
        P: TestPage "NB3 PK Card A";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.Nm.SetValue('M');
        P.Next();
        P.Close();
    end;

    [Test]
    procedure cardA_IN_r_setrange()
    begin
        Setup();
        Log.SetMode('cardA:IN:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', '');
    end;

    [Test]
    procedure cardA_IN_r_setkey()
    begin
        Setup();
        Log.SetMode('cardA:IN:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '');
    end;

    [Test]
    procedure cardA_IN_x_setrange()
    begin
        Setup();
        Log.SetMode('cardA:IN:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', '');
    end;

    [Test]
    procedure cardA_IN_x_setkey()
    begin
        Setup();
        Log.SetMode('cardA:IN:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '');
    end;

    [Test]
    procedure cardA_FR_r_setrange()
    begin
        Setup();
        Log.SetMode('cardA:FR:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardA_FR_r_setkey()
    begin
        Setup();
        Log.SetMode('cardA:FR:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardA_FR_x_setrange()
    begin
        Setup();
        Log.SetMode('cardA:FR:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardA_FR_x_setkey()
    begin
        Setup();
        Log.SetMode('cardA:FR:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardA_NX_r_setrange()
    begin
        Setup();
        Log.SetMode('cardA:NX:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardA_NX_r_setkey()
    begin
        Setup();
        Log.SetMode('cardA:NX:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardA_NX_x_setrange()
    begin
        Setup();
        Log.SetMode('cardA:NX:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardA_NX_x_setkey()
    begin
        Setup();
        Log.SetMode('cardA:NX:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;
}

codeunit 52341 "NB3 PK Card B Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB3 PK Log";

    local procedure Setup()
    var
        R: Record "NB3 PK Row";
        I: Integer;
    begin
        Log.Reset();
        R.DeleteAll();
        for I := 1 to 3 do begin
            R.Init();
            R.Code := 'R' + Format(I);
            R.K := 'K';
            R.Insert();
        end;
        ClearLastError();
    end;

    [ModalPageHandler]
    procedure Pick(var P: TestPage "NB3 PK Pick")
    begin
        P.GoToKey('R2');
        P.OK().Invoke();
    end;

    local procedure Nav()
    var
        P: TestPage "NB3 PK Card B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.Nm.SetValue('M');
        P.Next();
        P.Close();
    end;

    local procedure New()
    var
        P: TestPage "NB3 PK Card B";
    begin
        P.OpenEdit();
        P.New();
        P.CodeF.SetValue('R9');
        P.KF.SetValue('K');
        P.Close();
    end;

    local procedure XVal()
    var
        P: TestPage "NB3 PK Card B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.XVAc.SetValue('M');
        P.Close();
    end;

    local procedure XLook()
    var
        P: TestPage "NB3 PK Card B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.XLUc.Lookup();
        P.Close();
    end;

    local procedure XAssist()
    var
        P: TestPage "NB3 PK Card B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.XAEc.AssistEdit();
        P.Close();
    end;

    local procedure XDrill()
    var
        P: TestPage "NB3 PK Card B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.XDDc.Drilldown();
        P.Close();
    end;

    local procedure Ref()
    var
        P: TestPage "NB3 PK Card B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.RefF.Lookup();
        P.Close();
    end;

    local procedure XRef()
    var
        P: TestPage "NB3 PK Card B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.XRef.Lookup();
        P.Close();
    end;

    local procedure MLook()
    var
        P: TestPage "NB3 PK Card B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.ML.Lookup();
        P.Close();
    end;

    local procedure MAssist()
    var
        P: TestPage "NB3 PK Card B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.MA.AssistEdit();
        P.Close();
    end;

    local procedure MDrill()
    var
        P: TestPage "NB3 PK Card B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.MD.Drilldown();
        P.Close();
    end;

    local procedure BgOk()
    var
        P: TestPage "NB3 PK Card B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.BgOk.Invoke();
        P.Close();
    end;

    local procedure BgFail()
    var
        P: TestPage "NB3 PK Card B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.BgFail.Invoke();
        P.Close();
    end;

    [Test]
    procedure cardB_XGR_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XGR:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XGR_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XGR:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XGR_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XGR:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XGR_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XGR:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XCR_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XCR:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XCR_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XCR:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XCR_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XCR:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XCR_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XCR:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XMR_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XMR:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XMR_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XMR:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XMR_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XMR:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XMR_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XMR:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XQC_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XQC:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XQC_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XQC:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XQC_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XQC:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XQC_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XQC:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XCL_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XCL:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XCL_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XCL:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XCL_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XCL:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XCL_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XCL:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XBV_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XBV:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XBV_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XBV:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XBV_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XBV:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XBV_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XBV:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XAV_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XAV:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XAV_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XAV:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XAV_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XAV:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XAV_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XAV:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XNR_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XNR:r:setrange');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XNR_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XNR:r:setkey');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XNR_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XNR:x:setrange');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XNR_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XNR:x:setkey');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XIR_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XIR:r:setrange');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XIR_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XIR:r:setkey');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XIR_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XIR:x:setrange');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XIR_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XIR:x:setkey');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XVA_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XVA:r:setrange');
        asserterror begin
            XVal();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XVA_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XVA:r:setkey');
        asserterror begin
            XVal();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XVA_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XVA:x:setrange');
        asserterror begin
            XVal();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XVA_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XVA:x:setkey');
        asserterror begin
            XVal();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XLU_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XLU:r:setrange');
        asserterror begin
            XLook();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XLU_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XLU:r:setkey');
        asserterror begin
            XLook();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XLU_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XLU:x:setrange');
        asserterror begin
            XLook();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XLU_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XLU:x:setkey');
        asserterror begin
            XLook();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XAE_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XAE:r:setrange');
        asserterror begin
            XAssist();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XAE_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XAE:r:setkey');
        asserterror begin
            XAssist();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XAE_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XAE:x:setrange');
        asserterror begin
            XAssist();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XAE_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XAE:x:setkey');
        asserterror begin
            XAssist();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XDD_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XDD:r:setrange');
        asserterror begin
            XDrill();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XDD_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XDD:r:setkey');
        asserterror begin
            XDrill();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XDD_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XDD:x:setrange');
        asserterror begin
            XDrill();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XDD_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XDD:x:setkey');
        asserterror begin
            XDrill();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure cardB_AL_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:AL:r:setrange');
        asserterror begin
            Ref();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure cardB_AL_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:AL:r:setkey');
        asserterror begin
            Ref();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure cardB_AL_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:AL:x:setrange');
        asserterror begin
            Ref();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure cardB_AL_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:AL:x:setkey');
        asserterror begin
            Ref();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure cardB_XAL_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XAL:r:setrange');
        asserterror begin
            XRef();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure cardB_XAL_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XAL:r:setkey');
        asserterror begin
            XRef();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure cardB_XAL_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XAL:x:setrange');
        asserterror begin
            XRef();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure cardB_XAL_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XAL:x:setkey');
        asserterror begin
            XRef();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XML_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XML:r:setrange');
        asserterror begin
            MLook();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XML_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XML:r:setkey');
        asserterror begin
            MLook();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XML_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XML:x:setrange');
        asserterror begin
            MLook();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XML_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XML:x:setkey');
        asserterror begin
            MLook();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XMA_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XMA:r:setrange');
        asserterror begin
            MAssist();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XMA_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XMA:r:setkey');
        asserterror begin
            MAssist();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XMA_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XMA:x:setrange');
        asserterror begin
            MAssist();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XMA_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XMA:x:setkey');
        asserterror begin
            MAssist();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XMD_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XMD:r:setrange');
        asserterror begin
            MDrill();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XMD_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XMD:r:setkey');
        asserterror begin
            MDrill();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XMD_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XMD:x:setrange');
        asserterror begin
            MDrill();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XMD_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XMD:x:setkey');
        asserterror begin
            MDrill();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_BC_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:BC:r:setrange');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_BC_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:BC:r:setkey');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_BC_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:BC:x:setrange');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_BC_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:BC:x:setkey');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XBC_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XBC:r:setrange');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XBC_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XBC:r:setkey');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XBC_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XBC:x:setrange');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XBC_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XBC:x:setkey');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_BE_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:BE:r:setrange');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_BE_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:BE:r:setkey');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_BE_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:BE:x:setrange');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_BE_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:BE:x:setkey');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XBE_r_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XBE:r:setrange');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XBE_r_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XBE:r:setkey');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure cardB_XBE_x_setrange()
    begin
        Setup();
        Log.SetMode('cardB:XBE:x:setrange');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure cardB_XBE_x_setkey()
    begin
        Setup();
        Log.SetMode('cardB:XBE:x:setkey');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;
}

codeunit 52342 "NB3 PK List A Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB3 PK Log";

    local procedure Setup()
    var
        R: Record "NB3 PK Row";
        I: Integer;
    begin
        Log.Reset();
        R.DeleteAll();
        for I := 1 to 3 do begin
            R.Init();
            R.Code := 'R' + Format(I);
            R.K := 'K';
            R.Insert();
        end;
        ClearLastError();
    end;

    [ModalPageHandler]
    procedure Pick(var P: TestPage "NB3 PK Pick")
    begin
        P.GoToKey('R2');
        P.OK().Invoke();
    end;

    local procedure Nav()
    var
        P: TestPage "NB3 PK List A";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.Nm.SetValue('M');
        P.Next();
        P.Close();
    end;

    [Test]
    procedure listA_IN_r_setrange()
    begin
        Setup();
        Log.SetMode('listA:IN:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', '');
    end;

    [Test]
    procedure listA_IN_r_setkey()
    begin
        Setup();
        Log.SetMode('listA:IN:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '');
    end;

    [Test]
    procedure listA_IN_x_setrange()
    begin
        Setup();
        Log.SetMode('listA:IN:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', '');
    end;

    [Test]
    procedure listA_IN_x_setkey()
    begin
        Setup();
        Log.SetMode('listA:IN:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '');
    end;

    [Test]
    procedure listA_FR_r_setrange()
    begin
        Setup();
        Log.SetMode('listA:FR:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listA_FR_r_setkey()
    begin
        Setup();
        Log.SetMode('listA:FR:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listA_FR_x_setrange()
    begin
        Setup();
        Log.SetMode('listA:FR:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listA_FR_x_setkey()
    begin
        Setup();
        Log.SetMode('listA:FR:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listA_NX_r_setrange()
    begin
        Setup();
        Log.SetMode('listA:NX:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listA_NX_r_setkey()
    begin
        Setup();
        Log.SetMode('listA:NX:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listA_NX_x_setrange()
    begin
        Setup();
        Log.SetMode('listA:NX:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listA_NX_x_setkey()
    begin
        Setup();
        Log.SetMode('listA:NX:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;
}

codeunit 52343 "NB3 PK List B Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB3 PK Log";

    local procedure Setup()
    var
        R: Record "NB3 PK Row";
        I: Integer;
    begin
        Log.Reset();
        R.DeleteAll();
        for I := 1 to 3 do begin
            R.Init();
            R.Code := 'R' + Format(I);
            R.K := 'K';
            R.Insert();
        end;
        ClearLastError();
    end;

    [ModalPageHandler]
    procedure Pick(var P: TestPage "NB3 PK Pick")
    begin
        P.GoToKey('R2');
        P.OK().Invoke();
    end;

    local procedure Nav()
    var
        P: TestPage "NB3 PK List B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.Nm.SetValue('M');
        P.Next();
        P.Close();
    end;

    local procedure New()
    var
        P: TestPage "NB3 PK List B";
    begin
        P.OpenEdit();
        P.New();
        P.CodeF.SetValue('R9');
        P.KF.SetValue('K');
        P.Close();
    end;

    local procedure XVal()
    var
        P: TestPage "NB3 PK List B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.XVAc.SetValue('M');
        P.Close();
    end;

    local procedure XLook()
    var
        P: TestPage "NB3 PK List B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.XLUc.Lookup();
        P.Close();
    end;

    local procedure XAssist()
    var
        P: TestPage "NB3 PK List B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.XAEc.AssistEdit();
        P.Close();
    end;

    local procedure XDrill()
    var
        P: TestPage "NB3 PK List B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.XDDc.Drilldown();
        P.Close();
    end;

    local procedure Ref()
    var
        P: TestPage "NB3 PK List B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.RefF.Lookup();
        P.Close();
    end;

    local procedure XRef()
    var
        P: TestPage "NB3 PK List B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.XRef.Lookup();
        P.Close();
    end;

    local procedure MLook()
    var
        P: TestPage "NB3 PK List B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.ML.Lookup();
        P.Close();
    end;

    local procedure MAssist()
    var
        P: TestPage "NB3 PK List B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.MA.AssistEdit();
        P.Close();
    end;

    local procedure MDrill()
    var
        P: TestPage "NB3 PK List B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.MD.Drilldown();
        P.Close();
    end;

    local procedure BgOk()
    var
        P: TestPage "NB3 PK List B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.BgOk.Invoke();
        P.Close();
    end;

    local procedure BgFail()
    var
        P: TestPage "NB3 PK List B";
    begin
        P.OpenEdit();
        P.GoToKey('R1');
        P.BgFail.Invoke();
        P.Close();
    end;

    [Test]
    procedure listB_XGR_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XGR:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XGR_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XGR:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XGR_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XGR:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XGR_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XGR:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XCR_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XCR:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XCR_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XCR:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XCR_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XCR:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XCR_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XCR:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XMR_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XMR:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XMR_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XMR:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XMR_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XMR:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XMR_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XMR:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XQC_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XQC:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XQC_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XQC:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XQC_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XQC:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XQC_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XQC:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XCL_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XCL:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XCL_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XCL:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XCL_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XCL:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XCL_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XCL:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XBV_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XBV:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XBV_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XBV:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XBV_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XBV:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XBV_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XBV:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XAV_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XAV:r:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XAV_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XAV:r:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XAV_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XAV:x:setrange');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XAV_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XAV:x:setkey');
        asserterror begin
            Nav();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XNR_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XNR:r:setrange');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XNR_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XNR:r:setkey');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XNR_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XNR:x:setrange');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XNR_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XNR:x:setkey');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XIR_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XIR:r:setrange');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XIR_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XIR:r:setkey');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XIR_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XIR:x:setrange');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XIR_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XIR:x:setkey');
        asserterror begin
            New();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XVA_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XVA:r:setrange');
        asserterror begin
            XVal();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XVA_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XVA:r:setkey');
        asserterror begin
            XVal();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XVA_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XVA:x:setrange');
        asserterror begin
            XVal();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XVA_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XVA:x:setkey');
        asserterror begin
            XVal();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XLU_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XLU:r:setrange');
        asserterror begin
            XLook();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XLU_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XLU:r:setkey');
        asserterror begin
            XLook();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XLU_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XLU:x:setrange');
        asserterror begin
            XLook();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XLU_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XLU:x:setkey');
        asserterror begin
            XLook();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XAE_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XAE:r:setrange');
        asserterror begin
            XAssist();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XAE_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XAE:r:setkey');
        asserterror begin
            XAssist();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XAE_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XAE:x:setrange');
        asserterror begin
            XAssist();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XAE_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XAE:x:setkey');
        asserterror begin
            XAssist();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XDD_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XDD:r:setrange');
        asserterror begin
            XDrill();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XDD_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XDD:r:setkey');
        asserterror begin
            XDrill();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XDD_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XDD:x:setrange');
        asserterror begin
            XDrill();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XDD_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XDD:x:setkey');
        asserterror begin
            XDrill();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure listB_AL_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:AL:r:setrange');
        asserterror begin
            Ref();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure listB_AL_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:AL:r:setkey');
        asserterror begin
            Ref();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure listB_AL_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:AL:x:setrange');
        asserterror begin
            Ref();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure listB_AL_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:AL:x:setkey');
        asserterror begin
            Ref();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure listB_XAL_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XAL:r:setrange');
        asserterror begin
            XRef();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure listB_XAL_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XAL:r:setkey');
        asserterror begin
            XRef();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure listB_XAL_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XAL:x:setrange');
        asserterror begin
            XRef();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    [HandlerFunctions('Pick')]
    procedure listB_XAL_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XAL:x:setkey');
        asserterror begin
            XRef();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XML_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XML:r:setrange');
        asserterror begin
            MLook();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XML_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XML:r:setkey');
        asserterror begin
            MLook();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XML_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XML:x:setrange');
        asserterror begin
            MLook();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XML_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XML:x:setkey');
        asserterror begin
            MLook();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XMA_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XMA:r:setrange');
        asserterror begin
            MAssist();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XMA_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XMA:r:setkey');
        asserterror begin
            MAssist();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XMA_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XMA:x:setrange');
        asserterror begin
            MAssist();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XMA_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XMA:x:setkey');
        asserterror begin
            MAssist();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XMD_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XMD:r:setrange');
        asserterror begin
            MDrill();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XMD_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XMD:r:setkey');
        asserterror begin
            MDrill();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XMD_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XMD:x:setrange');
        asserterror begin
            MDrill();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XMD_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XMD:x:setkey');
        asserterror begin
            MDrill();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_BC_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:BC:r:setrange');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_BC_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:BC:r:setkey');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_BC_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:BC:x:setrange');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_BC_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:BC:x:setkey');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XBC_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XBC:r:setrange');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XBC_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XBC:r:setkey');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XBC_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XBC:x:setrange');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XBC_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XBC:x:setkey');
        asserterror begin
            BgOk();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_BE_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:BE:r:setrange');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_BE_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:BE:r:setkey');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_BE_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:BE:x:setrange');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_BE_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:BE:x:setkey');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XBE_r_setrange()
    begin
        Setup();
        Log.SetMode('listB:XBE:r:setrange');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XBE_r_setkey()
    begin
        Setup();
        Log.SetMode('listB:XBE:r:setkey');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;

    [Test]
    procedure listB_XBE_x_setrange()
    begin
        Setup();
        Log.SetMode('listB:XBE:x:setrange');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('K: K', 'K: K');
    end;

    [Test]
    procedure listB_XBE_x_setkey()
    begin
        Setup();
        Log.SetMode('listB:XBE:x:setkey');
        asserterror begin
            BgFail();
            Error('done');
        end;
        Log.Check('#K', '#K');
    end;
}

