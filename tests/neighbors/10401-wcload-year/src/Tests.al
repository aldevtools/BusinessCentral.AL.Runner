// The measured shape, and the shapes that keep main's path. The values the measured tests expect are BC's (corpus PR <probe>):
// after SetValue(10) on day 30 of 60 the part shows day 31, reads `R30;F(=>)=Yes:31;R31;...`, and OK reads `R31;`.
codeunit 51410 "NB10401 Tests"
{
    Subtype = Test;

    var
        Seen: Text;

    local procedure Seed(StartDayNo: Integer)
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetDays(60, StartDayNo);
        Seen := '';
    end;

    local procedure RunModal(PageId: Integer) After: Text
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
    begin
        HostRow.SetRange(Code, 'A');
        Walker.Take();
        Page.RunModal(PageId, HostRow);
        After := Walker.Take();
    end;

    [Test]
    [HandlerFunctions('SetTenHandler')]
    procedure RunModal_SetTen_PartShowsNextStart()
    var
        After: Text;
    begin
        Seed(30);
        After := RunModal(Page::"NB10401 Host");
        if Seen <> '31|U(10);R30;F(=>)=Yes:31;R31;N(1)=1:41;R41;N(1)=1:51;R51;N(1)=0:51;R31;N(-1)=-1:21;R21;N(-1)=-1:11;R11;N(-1)=-1:1;R1;N(-1)=0:1;' then
            Error('seen %1', Seen);
        if After <> 'R31;' then
            Error('after %1', After);
    end;

    [Test]
    [HandlerFunctions('SetTenThenNextHandler')]
    procedure RunModal_SetTenThenNext_PartMovesInItsRows()
    var
        After: Text;
    begin
        Seed(30);
        After := RunModal(Page::"NB10401 Host");
        if Seen <> 'Yes|41|' then
            Error('seen %1', Seen);
        if After <> 'R41;' then
            Error('after %1', After);
    end;

    [Test]
    procedure OpenEdit_SetTen_PartShowsNextStart()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        Seed(30);
        Host.OpenEdit();
        Walker.Take();
        Host.Length.SetValue(10);
        if Host.Lines."Day No.".Value() <> '31' then
            Error('shown %1', Host.Lines."Day No.".Value());
        Host.Close();
        if Walker.Take() <> 'U(10);R30;F(=>)=Yes:31;R31;N(1)=1:41;R41;N(1)=1:51;R51;N(1)=0:51;R31;N(-1)=-1:21;R21;N(-1)=-1:11;R11;N(-1)=-1:1;R1;N(-1)=0:1;R31;' then
            Error('log');
        HostRow.DeleteAll();
    end;

    // OnAfterGetCurrRecord on the part: another shape, main's path (what BC does there is not measured).
    [Test]
    [HandlerFunctions('CurrHostHandler')]
    procedure RunModal_CurrPart_SetTen_MainsPath()
    begin
        Seed(30);
        RunModal(Page::"NB10401 Curr Host");
    end;

    [ModalPageHandler]
    procedure SetTenHandler(var Host: TestPage "NB10401 Host")
    var
        Walker: Codeunit "NB10401 Walker";
    begin
        Walker.Take();
        Host.Length.SetValue(10);
        Seen := Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure SetTenThenNextHandler(var Host: TestPage "NB10401 Host")
    var
        Walker: Codeunit "NB10401 Walker";
    begin
        Host.Length.SetValue(10);
        Walker.Take();
        Seen := Format(Host.Lines.Next()) + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take();
        Host.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure CurrHostHandler(var Host: TestPage "NB10401 Curr Host")
    begin
        Host.Length.SetValue(10);
        Seen := Host.Lines."Day No.".Value();
        Host.OK().Invoke();
    end;
}

// Each shape below the head refuses: one codeunit each, so a refusal leaves the others alone.
codeunit 51411 "NB10401 Refused Save"
{
    Subtype = Test;

    // The part's Update(true) from the host control's OnValidate: not measured.
    [Test]
    procedure OpenEdit_UpdateTrue()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetDays(60, 30);
        Host.OpenEdit();
        Host.SavedLength.SetValue(10);
        if Host.Lines."Day No.".Value() = '' then
            Error('no row');
        Host.Close();
    end;
}

codeunit 51412 "NB10401 Refused Twice"
{
    Subtype = Test;

    // Two Update(false) calls in the one OnValidate: not measured.
    [Test]
    procedure OpenEdit_UpdateTwice()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetDays(60, 30);
        Host.OpenEdit();
        Host.TwiceLength.SetValue(10);
        if Host.Lines."Day No.".Value() = '' then
            Error('no row');
        Host.Close();
    end;
}

codeunit 51413 "NB10401 Refused Card"
{
    Subtype = Test;

    // A Card host: not measured.
    [Test]
    procedure OpenEdit_CardHost()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Card Host";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetDays(60, 30);
        Host.OpenEdit();
        Host.Length.SetValue(10);
        if Host.Lines."Day No.".Value() = '' then
            Error('no row');
        Host.Close();
    end;
}

codeunit 51414 "NB10401 Refused Field"
{
    Subtype = Test;

    // A host control bound to a field of Rec: not measured.
    [Test]
    procedure OpenEdit_FieldControl()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetDays(60, 30);
        Host.OpenEdit();
        Host.Len.SetValue(10);
        if Host.Lines."Day No.".Value() = '' then
            Error('no row');
        Host.Close();
    end;
}

codeunit 51415 "NB10401 Refused MovedFirst"
{
    Subtype = Test;

    // The part moved before the SetValue: not measured.
    [Test]
    procedure OpenEdit_PartNextThenSet()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetDays(60, 30);
        Host.OpenEdit();
        Host.Lines.Next();
        Host.Length.SetValue(10);
        if Host.Lines."Day No.".Value() = '' then
            Error('no row');
        Host.Close();
    end;
}

codeunit 51416 "NB10401 Refused NoForward"
{
    Subtype = Test;

    // OnFindRecord('=>') finds nothing: not measured.
    [Test]
    procedure OpenEdit_FindForwardFindsNothing()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetDays(60, 30);
        Host.OpenEdit();
        Walker.SetNoForward();
        Host.Length.SetValue(10);
        if Host.Lines."Day No.".Value() = '' then
            Error('no row');
        Host.Close();
    end;
}

codeunit 51417 "NB10401 Refused Last"
{
    Subtype = Test;

    // Last of the part after the refill: not measured.
    [Test]
    procedure OpenEdit_SetThenPartLast()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetDays(60, 30);
        Host.OpenEdit();
        Host.Length.SetValue(10);
        Host.Lines.Last();
        Host.Close();
    end;
}

codeunit 51418 "NB10401 Refused NextNext"
{
    Subtype = Test;

    // A second move of the part after the refill: not measured.
    [Test]
    procedure OpenEdit_SetThenPartNextTwice()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetDays(60, 30);
        Host.OpenEdit();
        Host.Length.SetValue(10);
        Host.Lines.Next();
        Host.Lines.Next();
        Host.Close();
    end;
}

codeunit 51419 "NB10401 Refused HostRead"
{
    Subtype = Test;

    // A read of a host control after the refill: not measured.
    [Test]
    procedure OpenEdit_SetThenHostRead()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetDays(60, 30);
        Host.OpenEdit();
        Host.Length.SetValue(10);
        if Host.Code.Value() <> 'A' then
            Error('code');
        Host.Close();
    end;
}

codeunit 51420 "NB10401 Refused QueryClose"
{
    Subtype = Test;

    // A host with OnQueryClosePage closes after the refill: the order of the part's read and the trigger is not measured.
    [Test]
    procedure OpenEdit_QueryCloseHost_SetThenClose()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Query Host";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetDays(60, 30);
        Host.OpenEdit();
        Host.Length.SetValue(10);
        Host.Close();
    end;
}
