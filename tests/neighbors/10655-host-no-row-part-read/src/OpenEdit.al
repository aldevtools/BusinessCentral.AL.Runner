// An open of the cell's part and log other than the test's OpenView (OpenEdit, OpenNew) on a host that shows no row is not
// served: the part reads by main's path, and what BC logs there is not served here, so it marks the log for the rest of its
// life and a later OpenView is refused (`unlinked_part.rs`). Each case has its own codeunit so that only its own open
// marks the log.

codeunit 79688 "NB OFR Edit NoClear"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB OFR Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    [Test]
    procedure OpenEdit_ThenViewNoClear()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenEdit();
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('edit current');
        H.Close();
        H.OpenView();
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}

codeunit 79689 "NB OFR Edit Cleared"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB OFR Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    [Test]
    procedure OpenEdit_ThenViewCleared()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenEdit();
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('edit current');
        H.Close();
        Log.Clear();
        H.OpenView();
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}

codeunit 79690 "NB OFR Edit Viewed"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB OFR Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    [Test]
    procedure OpenEditViewed_ThenViewCleared()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenEdit();
        H.View().Invoke();
        H.Close();
        Log.Clear();
        H.OpenView();
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}

codeunit 79691 "NB OFR New"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB OFR Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    [Test]
    procedure OpenNew_ThenViewNoClear()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenNew();
        H.Close();
        H.OpenView();
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}

// The OpenEdit itself, read by main's path: it shows R1 as before. Its own codeunit, as it marks the log.
codeunit 79692 "NB OFR Edit Open"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB OFR Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    [Test]
    procedure Cell_OpenEdit()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenEdit();
        if H.Lines.NoCtl.Value() <> 'R1' then
            Error('edit current [%1]', H.Lines.NoCtl.Value());
        H.Close();
    end;
}
