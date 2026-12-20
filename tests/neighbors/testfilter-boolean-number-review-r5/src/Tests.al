codeunit 52037 "R5 Tests"
{
    Subtype = Test;

    [Test]
    procedure PubDelete()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.PubDeleteAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure PubInsert()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.PubInsertAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure PubReadOnly()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.PubReadAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure TablePubDelete()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.TablePubDeleteAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure TablePubInsert()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.TablePubInsertAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure TablePubReadOnly()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.TablePubReadAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure RunCodeunit()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.RunCodeunitAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure AssignTxt()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.AssignTxtAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure AssignOption()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.AssignOptionAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure AssignCode()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.AssignCodeAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure AssignInteger()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.AssignIntegerAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure AssignFlowField()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.AssignFlowFieldAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetTableLocal()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.SetTableLocalAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure SetTableLocalAfterSetRange()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.SetTableLocalAfterSetRangeAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure PageExtensionAction()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Card";
    begin
        R.Seed();
        C.OpenView();
        C.ExtAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    // A RecordRef that is a page global, filled by OnOpenPage.
    [Test]
    procedure SetTableFromPageGlobal()
    var
        R: Record "R5 Row";
        C: TestPage "R5 Global Card";
    begin
        R.Seed();
        C.OpenView();
        C.SetTableFromGlobalAct.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Anchor_PlainTableLands()
    var
        R: Record "R5 Plain Row";
        C: TestPage "R5 Plain Card";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;
}
