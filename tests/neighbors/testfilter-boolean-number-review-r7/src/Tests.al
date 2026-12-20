codeunit 52190 "R7 Tests"
{
    Subtype = Test;

    [Test]
    procedure Ctl_VisibleFalse()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card VisibleFalse";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Ctl_EnabledFalse()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card EnabledFalse";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Ctl_EditableFalse()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card EditableFalse";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Ctl_Importance()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card Importance";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Ctl_ToolTip()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card ToolTip";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Ctl_Promoted()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card Promoted";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Ctl_RunObject()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card RunObject";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Ctl_ActionGroup()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card ActionGroup";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Ctl_SystemAction()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card SystemAction";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Ctl_Repeater()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card Repeater";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Ctl_CueGroup()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card CueGroup";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure Ctl_PlainCard()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card Plain";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ShownSetRange()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.GoShown.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ShownFlagTrueModify()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.GoShownModify.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ObAssignsRow()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card Obs";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        Obs.Fill(3);
        C.OpenView();
        C.ObAssignsRow.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ObAssignsRowNested()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card Obs";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        Obs.Fill(3);
        C.OpenView();
        C.ObAssignsRowNested.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ObAssignsCopy()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card Obs";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        Obs.Fill(3);
        C.OpenView();
        C.ObAssignsCopy.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ObByValueAssign()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card Obs";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        Obs.Fill(3);
        C.OpenView();
        C.ObByValueAssign.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ObByValueRead()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card Obs";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.ObByValueRead.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ObAssignsLocalText()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card Obs";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.ObAssignsLocalText.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;

    [Test]
    procedure ObRead()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card Obs";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.ObRead.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52191 "R7 After_Next"
{
    Subtype = Test;

    [Test]
    procedure After_Next()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.Next() then;
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52192 "R7 After_Close"
{
    Subtype = Test;

    [Test]
    procedure After_Close()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Close();
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52193 "R7 After_FilterGetFilter"
{
    Subtype = Test;

    [Test]
    procedure After_FilterGetFilter()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.Filter.GetFilter(Flag) = '' then;
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52194 "R7 After_Previous"
{
    Subtype = Test;

    [Test]
    procedure After_Previous()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.Previous() then;
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52195 "R7 After_First"
{
    Subtype = Test;

    [Test]
    procedure After_First()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.First() then;
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52196 "R7 After_Last"
{
    Subtype = Test;

    [Test]
    procedure After_Last()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.Last() then;
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52197 "R7 After_GoToKey"
{
    Subtype = Test;

    [Test]
    procedure After_GoToKey()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.GoToKey(1) then;
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52198 "R7 After_GoToKeyInside"
{
    Subtype = Test;

    [Test]
    procedure After_GoToKeyInside()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.GoToKey(4) then;
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52199 "R7 After_FilterSetFilter"
{
    Subtype = Test;

    [Test]
    procedure After_FilterSetFilter()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Filter.SetFilter(Id, '1..4');
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52200 "R7 After_InvokeAgain"
{
    Subtype = Test;

    [Test]
    procedure After_InvokeAgain()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        C.Go.Invoke();
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52201 "R7 After_FieldCaption"
{
    Subtype = Test;

    [Test]
    procedure After_FieldCaption()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.IdCtl.Caption() = '' then;
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52202 "R7 After_FieldVisible"
{
    Subtype = Test;

    [Test]
    procedure After_FieldVisible()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.IdCtl.Visible() then;
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52203 "R7 After_FieldEditable"
{
    Subtype = Test;

    [Test]
    procedure After_FieldEditable()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.IdCtl.Editable() then;
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52204 "R7 After_PageCaption"
{
    Subtype = Test;

    [Test]
    procedure After_PageCaption()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.Caption() = '' then;
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52205 "R7 After_ActionEnabled"
{
    Subtype = Test;

    [Test]
    procedure After_ActionEnabled()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        if C.Go.Enabled() then;
        Error('OBS %1', C.IdCtl.Value());
    end;
}

codeunit 52206 "R7 After_GoToRecord"
{
    Subtype = Test;

    [Test]
    procedure After_GoToRecord()
    var
        R: Record "R7 Row";
        C: TestPage "R7 Card";
        Obs: Codeunit "R7 Observer";
    begin
        R.Seed();
        C.OpenView();
        C.Go.Invoke();
        R.Get(1);
        C.GoToRecord(R);
        Error('OBS %1', C.IdCtl.Value());
    end;
}
