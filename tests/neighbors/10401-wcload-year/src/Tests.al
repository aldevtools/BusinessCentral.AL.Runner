// The measured shape, and the shapes that keep main's path. The values the measured tests expect are BC's (corpus PR 2007):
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

// The shapes next to the reported one that corpus PR 2007 measures (the head gives BC's values; main kept the rows of the
// old length), and the ones it does not (main's path on both sides).
codeunit 51411 "NB10401 Next To It"
{
    Subtype = Test;

    local procedure Seed()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.SetDays(60, 30);
    end;

    local procedure Open(var Host: TestPage "NB10401 Host")
    var
        Walker: Codeunit "NB10401 Walker";
    begin
        Seed();
        Host.OpenEdit();
        Walker.Take();
    end;

    local procedure OpenCard(var Host: TestPage "NB10401 Card Host")
    var
        Walker: Codeunit "NB10401 Walker";
    begin
        Seed();
        Host.OpenEdit();
        Walker.Take();
    end;

    // Update(true) and two updates refill as one Update(false) (corpus PR 2007 OpenEdit_UpdateTrue_RefillsAsUpdateFalse, _TwoUpdates_RefillsOnce).
    [Test]
    procedure OpenEdit_UpdateTrue_RefillsAsUpdateFalse()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        Open(Host);
        Host.SavedLength.SetValue(10);
        if Host.Lines."Day No.".Value() <> '31' then
            Error('shown %1', Host.Lines."Day No.".Value());
        Host.Close();
        HostRow.DeleteAll();
    end;

    [Test]
    procedure OpenEdit_TwoUpdates_RefillsOnce()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        Open(Host);
        Host.TwiceLength.SetValue(10);
        if Walker.Take() <> 'U(10);R30;F(=>)=Yes:31;R31;N(1)=1:41;R41;N(1)=1:51;R51;N(1)=0:51;R31;N(-1)=-1:21;R21;N(-1)=-1:11;R11;N(-1)=-1:1;R1;N(-1)=0:1;' then
            Error('log %1', Walker.Take());
        Host.Close();
        HostRow.DeleteAll();
    end;

    // The part moved before the SetValue: the refill reads the row it stands on (OpenEdit_PartNextBeforeSet_RefillReadsTheRowItStandsOn).
    [Test]
    procedure OpenEdit_PartNextBeforeSet_RefillReadsTheRowItStandsOn()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        Open(Host);
        Host.Lines.Next();
        Walker.Take();
        Host.Length.SetValue(10);
        if Walker.Take() <> 'U(10);R31;F(=>)=Yes:31;R31;N(1)=1:41;R41;N(1)=1:51;R51;N(1)=0:51;R31;N(-1)=-1:21;R21;N(-1)=-1:11;R11;N(-1)=-1:1;R1;N(-1)=0:1;' then
            Error('log %1', Walker.Take());
        Host.Close();
        HostRow.DeleteAll();
    end;

    // OnFindRecord('=>') finds nothing: the part asks '=><' and reads from there (OpenEdit_FindForwardFindsNothing_FindsAsTheOpenRead).
    [Test]
    procedure OpenEdit_FindForwardFindsNothing_FindsAsTheOpenRead()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        Open(Host);
        Walker.SetNoForward();
        Host.Length.SetValue(10);
        if Host.Lines."Day No.".Value() <> '21' then
            Error('shown %1', Host.Lines."Day No.".Value());
        Host.Close();
        HostRow.DeleteAll();
    end;

    // OnFindRecord finds no row at all: the part shows none and the close reads nothing (OpenEdit_FindFindsNothing_PartShowsNoRow).
    [Test]
    procedure OpenEdit_FindFindsNothing_PartShowsNoRow()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        Open(Host);
        Walker.SetNoRows();
        Host.Length.SetValue(10);
        if Host.Lines."Day No.".Value() + '|' + Walker.Take() <> '|U(10);R30;F(=>)=No:30;F(=><)=No:30;' then
            Error('set');
        Host.Close();
        if Walker.Take() <> '' then
            Error('close');
        HostRow.DeleteAll();
    end;

    // Moves after the refill read nothing (OpenEdit_NextTwiceAfterSet_MovesInTheRowsRead).
    [Test]
    procedure OpenEdit_NextTwiceAfterSet_MovesInTheRowsRead()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        Open(Host);
        Host.Length.SetValue(10);
        Walker.Take();
        Host.Lines.Next();
        Host.Lines.Next();
        if Host.Lines."Day No.".Value() + '|' + Walker.Take() <> '51|' then
            Error('next %1', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        HostRow.DeleteAll();
    end;

    // A host read after the refill reads nothing (OpenEdit_HostReadAfterSet_ReadsNothing).
    [Test]
    procedure OpenEdit_HostReadAfterSet_ReadsNothing()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Host";
    begin
        Open(Host);
        Host.Length.SetValue(10);
        Walker.Take();
        if Host.Code.Value() + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take() <> 'A|31|' then
            Error('read %1', Host.Code.Value() + '|' + Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        HostRow.DeleteAll();
    end;

    // A Card host (OpenEdit_CardHost_LengthTen_PartShowsNextStart).
    [Test]
    procedure OpenEdit_CardHost_LengthTen_PartShowsNextStart()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Card Host";
    begin
        OpenCard(Host);
        Host.Length.SetValue(10);
        if Host.Lines."Day No.".Value() <> '31' then
            Error('shown %1', Host.Lines."Day No.".Value());
        Host.Close();
        HostRow.DeleteAll();
    end;

    // A host with OnQueryClosePage: the part reads the row it stands on at the close, before the trigger
    // (RunModal_CloseHost_LengthTen_PartReadsBeforeTheCloseTriggers).
    [Test]
    procedure OpenEdit_QueryCloseHost_LengthTen_ReadsAtTheClose()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Query Host";
    begin
        Seed();
        Host.OpenEdit();
        Host.Length.SetValue(10);
        Walker.Take();
        Host.Close();
        if Walker.Take() <> 'R31;' then
            Error('close %1', Walker.Take());
        HostRow.DeleteAll();
    end;

    // Three updates, and Update(true) with Update(false), in the OnValidate: not measured, main's path.
    [Test]
    procedure OpenEdit_ThreeUpdates_MainsPath()
    var
        HostRow: Record "NB10401 Host";
        Host: TestPage "NB10401 Host";
    begin
        Open(Host);
        Host.ThriceLength.SetValue(10);
        Host.Close();
        HostRow.DeleteAll();
    end;

    [Test]
    procedure OpenEdit_SaveThenRefresh_MainsPath()
    var
        HostRow: Record "NB10401 Host";
        Host: TestPage "NB10401 Host";
    begin
        Open(Host);
        Host.MixedLength.SetValue(10);
        Host.Close();
        HostRow.DeleteAll();
    end;

    // Two parts ask their Update in the one OnValidate: the order of their reads is not measured, main's path.
    [Test]
    procedure OpenEdit_TwoPartsAsk_MainsPath()
    var
        HostRow: Record "NB10401 Host";
        Walker: Codeunit "NB10401 Walker";
        Host: TestPage "NB10401 Two Ask Host";
    begin
        Seed();
        Host.OpenEdit();
        Walker.Take();
        Host.Length.SetValue(10);
        Host.Close();
        HostRow.DeleteAll();
    end;

    // The part moved by Previous before the SetValue: not measured, main's path.
    [Test]
    procedure OpenEdit_PartPreviousBeforeSet_MainsPath()
    var
        HostRow: Record "NB10401 Host";
        Host: TestPage "NB10401 Host";
    begin
        Open(Host);
        Host.Lines.Previous();
        Host.Length.SetValue(10);
        Host.Close();
        HostRow.DeleteAll();
    end;
}

codeunit 51412 "NB10401 Last"
{
    Subtype = Test;

    // Main refuses this Last (its open read stepped back from a full first window): its own codeunit, so the refusal flags no
    // other test.
    // Moves after the refill read nothing (OpenEdit_LastAfterSet_MovesToTheLastRowRead).
    [Test]
    procedure OpenEdit_LastAfterSet_MovesToTheLastRowRead()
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
        Walker.Take();
        Host.Length.SetValue(10);
        Walker.Take();
        Host.Lines.Last();
        if Host.Lines."Day No.".Value() + '|' + Walker.Take() <> '51|' then
            Error('last %1', Host.Lines."Day No.".Value() + '|' + Walker.Take());
        Host.Close();
        HostRow.DeleteAll();
    end;
}

codeunit 51414 "NB10401 Field"
{
    Subtype = Test;

    // A host control bound to a field of Rec: not measured, main's path (refused on main).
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

