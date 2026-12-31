// Every expected trace is the BC 28.5 result of the round 2 cells (cell name behind each test).
codeunit 80601 "NB SR Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB SR Log";

    // H2_none
    [Test]
    procedure ReadOnlyPart_HostMove_LandsFromLastRowRead()
    var
        Host: TestPage "NB SR Read Doc";
    begin
        Initialize(0);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Log.Take();
        Host.Act.Invoke();
        Check('r20 RD1 A E RD1 RD1 CD1 r20 r30 r20 r10', Log.Take(), '20', Host.Lines."Line No.".Value());
        Host.GoToKey('D2');
        Check('RD1 CD1 RD2 CD2 r15 r25 r35 r15', Log.Take(), '15', Host.Lines."Line No.".Value());
    end;

    // Local observation on BC 28.5: after a test move in a part without OnAfterGetCurrRecord the part does not land from the
    // line the test moved to. Main's answer is BC's.
    [Test]
    procedure ReadOnlyPart_TestMovesAfterAction_AsMain()
    var
        Host: TestPage "NB SR Read Doc";
    begin
        Initialize(0);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Host.Act.Invoke();
        Host.Lines.GoToKey(20);
        Log.Take();
        Host.GoToKey('D2');
        Check('RD1 CD1 RD2 CD2 r15 r25 r35 r15', Log.Take(), '15', Host.Lines."Line No.".Value());
    end;

    [Test]
    procedure ReadOnlyPart_TestMoves_AsMain()
    var
        Host: TestPage "NB SR Read Doc";
    begin
        Initialize(0);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Log.Take();
        Host.GoToKey('D2');
        Check('RD1 CD1 RD2 CD2 r15 r25 r35 r15', Log.Take(), '15', Host.Lines."Line No.".Value());
    end;

    [Test]
    procedure PartWithoutRowTriggers_TestMoves_AsMain()
    var
        Host: TestPage "NB SR Plain Doc";
    begin
        Initialize(0);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Log.Take();
        Host.GoToKey('D2');
        Check('RD1 CD1 RD2 CD2', Log.Take(), '15', Host.Lines."Line No.".Value());
    end;

    // H5_none
    [Test]
    procedure TwoReadOnlyParts_BothReadBeforeAction()
    var
        Host: TestPage "NB SR Siblings Doc";
    begin
        Initialize(0);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Host.Lines2.GoToKey(20);
        Log.Take();
        Host.Act.Invoke();
        Check(
            'r20 s20 RD1 A E RD1 RD1 CD1 r20 r30 r20 r10 s20 s30 s20 s10', Log.Take(), '20', Host.Lines2."Line No.".Value());
        Host.GoToKey('D2');
        Check('RD1 CD1 RD2 CD2 r15 r25 r35 r15 s15 s25 s35 s15', Log.Take(), '15', Host.Lines2."Line No.".Value());
    end;

    // H4_delShown
    [Test]
    procedure BesideFactBox_DeletedLine_ReadsBetween()
    var
        Host: TestPage "NB SR Fact Doc";
    begin
        Initialize(20);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Log.Take();
        Host.Act.Invoke();
        Check('RD1 A E RD1 r10 r10 c10 RD1 CD1 r10 r30 r10 r10 c10 fD1', Log.Take(), '10', Host.Lines."Line No.".Value());
    end;

    // NoAgr_del
    [Test]
    procedure HostWithoutRowTriggers_DeletedLine_ReadsBetween()
    var
        Host: TestPage "NB SR Silent Doc";
    begin
        Initialize(20);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Log.Take();
        Host.Act.Invoke();
        Check('A E r10 r10 c10 r10 r30 r10 r10 c10', Log.Take(), '10', Host.Lines."Line No.".Value());
    end;

    // Find_del
    [Test]
    procedure HostWithOnFindRecord_DeletedLine_ReadsBetween()
    var
        Host: TestPage "NB SR Find Doc";
    begin
        Initialize(20);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Log.Take();
        Host.Act.Invoke();
        Check('RD1 A E RD1 r10 r10 c10 F= RD1 CD1 r10 r30 r10 r10 c10', Log.Take(), '10', Host.Lines."Line No.".Value());
    end;

    // Const_move
    [Test]
    procedure ConstLink_HostMove_PartStays()
    var
        Host: TestPage "NB SR Const Doc";
    begin
        Initialize(0);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Log.Take();
        Host.GoToKey('D2');
        Check('RD1 CD1 RD2 CD2', Log.Take(), '20', Host.Lines."Line No.".Value());
        Host.GoToKey('D1');
        Check('RD1 CD1', Log.Take(), '20', Host.Lines."Line No.".Value());
    end;

    // No cell: a const() link with the part on its first line. Main's answer.
    [Test]
    procedure ConstLink_FirstLine_HostMove_AsMain()
    var
        Host: TestPage "NB SR Const Doc";
    begin
        Initialize(0);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Log.Take();
        Host.GoToKey('D2');
        Check('RD1 CD1 RD2 CD2 r10 r20 r30 r10 r10 c10', Log.Take(), '10', Host.Lines."Line No.".Value());
    end;

    // No cell: a filter() link with one value. Main's answer.
    [Test]
    procedure FilterLink_HostMove_AsMain()
    var
        Host: TestPage "NB SR Filter Doc";
    begin
        Initialize(0);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Log.Take();
        Host.GoToKey('D2');
        Check('RD1 CD1 RD2 CD2 r10 r20 r30 r10 r10 c10', Log.Take(), '10', Host.Lines."Line No.".Value());
    end;

    // No cell, as above.
    [Test]
    procedure FilterLink_Action_AsMain()
    var
        Host: TestPage "NB SR Filter Doc";
    begin
        Initialize(20);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Log.Take();
        Host.Act.Invoke();
        Check('RD1 A E RD1 RD1 CD1 r10 r30 r10 r10 c10', Log.Take(), '10', Host.Lines."Line No.".Value());
    end;

    // Agr_dirty_upd: stays refused. Last: main flags every test after a refused one.
    [Test]
    procedure ReadOnlyPart_DirtyHost_ReadsLineBeforeAction_AsMain()
    var
        Host: TestPage "NB SR Read Doc";
    begin
        Initialize(0);
        Host.OpenEdit();
        Host.GoToKey('D1');
        Host.Lines.GoToKey(20);
        Host.Descr.SetValue('x');
        Log.Take();
        Host.ActUpdate.Invoke();
        Check('r20 RD1 A E RD1 RD1 CD1 r20 r30 r20 r10', Log.Take(), '20', Host.Lines."Line No.".Value());
    end;

    local procedure Check(Trace: Text; ActualTrace: Text; LineNo: Text; ActualLineNo: Text)
    begin
        if (Trace <> ActualTrace) or (LineNo <> ActualLineNo) then
            Error('OBS:%1 => %2;END', ActualTrace, ActualLineNo);
    end;

    local procedure Initialize(LineToDelete: Integer)
    var
        Doc: Record "NB SR Doc";
        Line: Record "NB SR Line";
        I: Integer;
    begin
        Doc.DeleteAll();
        Line.DeleteAll();
        Doc."No." := 'D1';
        Doc.Insert();
        Doc."No." := 'D2';
        Doc.Insert();
        for I := 1 to 3 do begin
            Line."Line No." := I * 10;
            Line."Doc No." := 'D1';
            Line.Insert();
            Line."Line No." := I * 10 + 5;
            Line."Doc No." := 'D2';
            Line.Insert();
        end;
        Commit();
        Log.SetDelete(LineToDelete);
        Log.Take();
    end;
}
