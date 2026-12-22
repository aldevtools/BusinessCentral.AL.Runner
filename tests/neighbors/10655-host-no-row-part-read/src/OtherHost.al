// The cell's part and log opened on a host that shows no row outside `HOSTS` (code in OnOpenPage, or Document with an
// empty OnOpenPage): not served, main's no row, where BC may read the part. Such an open marks the log for the rest of its
// life whatever the host, so a later served open on the Card host is refused (`self_filled_part.rs` `UNSERVED_BEFORE`), with
// or without Clear, in one test method or across methods. Each case has its own codeunit so that no earlier test's open
// marks the log first.

codeunit 79684 "NB OFR Other Host Tests"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB OFR Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    [Test]
    procedure OtherHostOpen_ThenServedOpen()
    var
        Other: TestPage "NB OFR Host OnOpen";
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        Other.OpenView();
        Other.Close();
        Log.Clear();
        H.OpenView();
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}

codeunit 79685 "NB OFR DocEmpty OneMethod"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB OFR Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    [Test]
    procedure DocOpenEmpty_ThenCardNoClear()
    var
        Doc: TestPage "NB OFR Doc Open Empty";
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        Doc.OpenView();
        Doc.Close();
        H.OpenView();
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}

codeunit 79686 "NB OFR DocEmpty Clear"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB OFR Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    [Test]
    procedure DocOpenEmpty_ThenCardCleared()
    var
        Doc: TestPage "NB OFR Doc Open Empty";
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        Doc.OpenView();
        Doc.Close();
        Log.Clear();
        H.OpenView();
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}

codeunit 79687 "NB OFR DocEmpty TwoMethods"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB OFR Log";
        Mode: Option FirstRow,SecondRow,NoFind,GetFirst,Filtered,OneRow,OneRowFirst,Reverse,FindMinus,FindSetFirst,LastBack,BySystemId,ReverseFindEq,CopyShared;

    [Test]
    procedure DocOpenEmpty_First()
    var
        Doc: TestPage "NB OFR Doc Open Empty";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        Doc.OpenView();
        Doc.Close();
    end;

    [Test]
    procedure Card_Second_NoClear()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        if Log.Dump() = '' then;
        Error('not refused');
    end;

    [Test]
    procedure Card_Second_Cleared()
    var
        H: TestPage "NB OFR Host No Row";
    begin
        Log.Clear();
        Log.SetMode(Mode::FirstRow);
        H.OpenView();
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}
