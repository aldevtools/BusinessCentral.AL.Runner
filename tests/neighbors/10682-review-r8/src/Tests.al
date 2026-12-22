// Review round 8 of al-runner PR 10724: the mark of an open that is not served lasts as long as the SingleInstance log
// instance, and is made on any host that shows no row. Each case has its own codeunit, so that only its own open marks the
// log; the tests of a codeunit share the instance.

// HIGH 1: an unserved open in one test method, a served open in a later one, without and with Clear.
codeunit 80650 "NB R8 Across Methods"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";

    [Test]
    procedure A_OpenEdit()
    var
        H: TestPage "NB NRH Card Host No Row";
    begin
        Log.Clear();
        H.OpenEdit();
        H.Close();
    end;

    [Test]
    procedure B_View_NoClear()
    var
        H: TestPage "NB NRH Card Host No Row";
    begin
        H.OpenView();
        if Log.Dump() = '' then;
        Error('not refused');
    end;

    [Test]
    procedure C_View_Cleared()
    var
        H: TestPage "NB NRH Card Host No Row";
    begin
        Log.Clear();
        H.OpenView();
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}

// The same over the stored part.
codeunit 80651 "NB R8 Across Methods Stored"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";

    [Test]
    procedure A_OpenEdit()
    var
        Row: Record "NB NRH Row";
        H: TestPage "NB NRH Card Host Stored";
    begin
        Log.InsertRows(Row);
        Log.Clear();
        H.OpenEdit();
        H.Close();
    end;

    [Test]
    procedure B_View_Cleared()
    var
        H: TestPage "NB NRH Card Host Stored";
    begin
        Log.Clear();
        H.OpenView();
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}

// MED 1: the unserved open is on a host outside the measured six.
codeunit 80652 "NB R8 Other Host"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";

    [Test]
    procedure A_OtherHost()
    var
        Other: TestPage "NB NRH Host OnOpen";
    begin
        Log.Clear();
        Other.OpenView();
        Other.Close();
    end;

    [Test]
    procedure B_View_Cleared()
    var
        H: TestPage "NB NRH Card Host No Row";
    begin
        Log.Clear();
        H.OpenView();
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}

// A served open first, then an open of the same log's part on another page while the host is open: the served host's
// filter landing, and its Close that would read the part, are refused, as the second open marks the log.
codeunit 80653 "NB R8 Between Then Filter"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";

    [Test]
    procedure ServedThenOtherThenFilter()
    var
        H: TestPage "NB NRH Card Host No Row";
        Other: TestPage "NB NRH Host OnOpen";
    begin
        Log.Clear();
        H.OpenView();
        Other.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}

codeunit 80654 "NB R8 Between Then Close"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";

    [Test]
    procedure ServedFilterThenOtherThenClose()
    var
        H: TestPage "NB NRH Card Host No Row";
        Other: TestPage "NB NRH Host OnOpen";
    begin
        Log.Clear();
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        Other.OpenView();
        H.Close();
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}

// Control: with no open that is not served, the same served open, filter and Close run.
codeunit 80655 "NB R8 Control"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";

    [Test]
    procedure ServedFilterClose()
    var
        H: TestPage "NB NRH Card Host No Row";
    begin
        Log.Clear();
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        Log.Clear();
        H.Close();
        if Log.Dump() <> 'R:R2;' then
            Error('close log [%1]', Log.Dump());
    end;
}

// The second page's open writes no row: a stored part on a host outside the six, over the same log. It marks the log, so
// the served host's later calls are refused (review round 9, MED 1).

codeunit 80656 "NB R8 Quiet Then First"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";

    [Test]
    procedure ServedThenQuietThenFirst()
    var
        Row: Record "NB NRH Row";
        H: TestPage "NB NRH Card Host Stored";
        Other: TestPage "NB NRH Host OnOpen Stored";
    begin
        Log.InsertRows(Row);
        Log.Clear();
        H.OpenView();
        Other.OpenView();
        H.Lines.First();
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}

codeunit 80657 "NB R8 Quiet Then Filter"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";

    [Test]
    procedure ServedThenQuietThenFilter()
    var
        Row: Record "NB NRH Row";
        H: TestPage "NB NRH Card Host No Row";
        Other: TestPage "NB NRH Host OnOpen Stored";
    begin
        Log.InsertRows(Row);
        Log.Clear();
        H.OpenView();
        Other.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        if Log.Dump() = '' then;
        Error('not refused');
    end;
}

// What a marked log does not refuse: a new open of the closed host, and calls that only read the open one (review round 10).

codeunit 80658 "NB R8 Quiet Then Reopen"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";

    [Test]
    procedure ClosedThenQuietThenOpenEdit()
    var
        Row: Record "NB NRH Row";
        H: TestPage "NB NRH Card Host Stored";
        Other: TestPage "NB NRH Host OnOpen Stored";
    begin
        Log.InsertRows(Row);
        Log.Clear();
        H.OpenView();
        H.Close();
        Other.OpenView();
        H.OpenEdit();
        H.Close();
    end;
}

codeunit 80659 "NB R8 Quiet Then Reads"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";

    [Test]
    procedure ServedThenQuietThenReads()
    var
        Row: Record "NB NRH Row";
        H: TestPage "NB NRH Card Host Stored";
        Other: TestPage "NB NRH Host OnOpen Stored";
    begin
        Log.InsertRows(Row);
        Log.Clear();
        H.OpenView();
        Other.OpenView();
        H.HostNo.AssertEquals('');
        if H.Caption() = '' then;
        if H.Lines.NoCtl.Value() = '' then;
    end;
}

// Nor the host's Close, OK and filter, which run no part code here.

codeunit 80660 "NB R8 Quiet Then Close"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";

    [Test]
    procedure ServedThenQuietThenClose()
    var
        Row: Record "NB NRH Row";
        H: TestPage "NB NRH Card Host Stored";
        Other: TestPage "NB NRH Host OnOpen Stored";
    begin
        Log.InsertRows(Row);
        Log.Clear();
        H.OpenView();
        Other.OpenView();
        H.Close();
    end;
}

codeunit 80661 "NB R8 Quiet Then OK"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";

    [Test]
    procedure ServedThenQuietThenOK()
    var
        Row: Record "NB NRH Row";
        H: TestPage "NB NRH Card Host Stored";
        Other: TestPage "NB NRH Host OnOpen Stored";
    begin
        Log.InsertRows(Row);
        Log.Clear();
        H.OpenView();
        Other.OpenView();
        H.OK().Invoke();
    end;
}

codeunit 80662 "NB R8 Quiet Then HostFilter"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";

    [Test]
    procedure ServedThenQuietThenHostFilter()
    var
        Row: Record "NB NRH Row";
        H: TestPage "NB NRH Card Host No Row";
        Other: TestPage "NB NRH Host OnOpen Stored";
    begin
        Log.InsertRows(Row);
        Log.Clear();
        H.OpenView();
        Other.OpenView();
        H.Filter.SetFilter("No.", 'R1');
    end;
}

// Reading the part's order is a read: it runs no page code.

codeunit 80663 "NB R8 Read Order"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";

    [Test]
    procedure ServedThenReadsOrder()
    var
        Row: Record "NB NRH Row";
        H: TestPage "NB NRH Card Host Stored";
        Other: TestPage "NB NRH Host OnOpen Stored";
    begin
        Log.InsertRows(Row);
        Log.Clear();
        H.OpenView();
        if H.Lines.Filter.Ascending() then;
        if H.Filter.Ascending() then;
    end;
}

// Control: a Close that reads the part after such an open is refused.
codeunit 80664 "NB R8 Quiet Filter Close"
{
    Subtype = Test;
    TestIsolation = Codeunit;

    var
        Log: Codeunit "NB NRH Log";

    [Test]
    procedure ServedFilterThenQuietThenClose()
    var
        H: TestPage "NB NRH Card Host No Row";
        Other: TestPage "NB NRH Host OnOpen Stored";
    begin
        Log.Clear();
        H.OpenView();
        H.Lines.Filter.SetFilter("No.", 'R2..R3');
        Other.OpenView();
        H.Close();
        Error('not refused');
    end;
}
