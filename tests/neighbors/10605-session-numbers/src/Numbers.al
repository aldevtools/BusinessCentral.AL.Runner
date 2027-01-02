// Number sequence calls in a started session that fails: with the error of AddNamespace('xmlns', ...) and with Error. A drawn
// number stays taken wherever the call stands, the uncommitted rows are gone. Each expected value is BC's (standalone app on a
// local BC of the 28 series minor 5, al-runner issue 10605: 33 modes x 2 endings x with and without a Record).

table 61217 "CXM Number Row"
{
    fields
    {
        field(1; "Entry"; Integer) { AutoIncrement = true; }
        field(2; "Mark"; Code[10]) { }
    }
    keys
    {
        key(PK; "Entry") { Clustered = true; }
    }
}

codeunit 61218 "CXM Number Session"
{
    TableNo = "CXM Number Row";

    trigger OnRun()
    var
        Mode: Record "CXM Mode";
        Declare: Codeunit "CXM Declare";
        Step: Integer;
    begin
        Mode.Get('');
        for Step := 2 to StrLen(Mode.Mode) do
            Take(CopyStr(Mode.Mode, Step, 1));
        if Mode.Mode[1] = 'X' then
            Declare.Declare();
        // 'O': the session's code ends with no error; only its own commit can still fail.
        if Mode.Mode[1] <> 'O' then
            Error('stop');
    end;

    local procedure Take(Step: Text)
    var
        Number: BigInteger;
    begin
        case Step of
            'N':
                Number := NumberSequence.Next('CXM-N');
            'M':
                Number := NumberSequence.Next('CXM-M');
            'S':
                Number := NumberSequence.Next('CXM-S', false);
            'R':
                Number := NumberSequence.Range('CXM-N', 3);
            'E':
                if NumberSequence.Exists('CXM-N') then;
            'U':
                Number := NumberSequence.Current('CXM-N');
            'F':
                if Codeunit.Run(Codeunit::"CXM Number Inner") then;
            'G':
                if Codeunit.Run(Codeunit::"CXM Number Declares") then;
            'A':
                asserterror Codeunit.Run(Codeunit::"CXM Number Declares");
            'C':
                Commit();
            'W':
                Add('W');
            'K':
                AddKey('A');
            'B':
                AddBlob('A');
            'H':
                if Codeunit.Run(Codeunit::"CXM Number Duplicate") then;
            'J':
                if Codeunit.Run(Codeunit::"CXM Duplicate Only") then;
        end;
    end;

    procedure AddKey(Mark: Code[10])
    var
        KeyRow: Record "CXM Key Row";
    begin
        KeyRow.Key := Mark;
        KeyRow.Insert();
    end;

    local procedure AddBlob(Mark: Code[10])
    var
        BlobRow: Record "CXM Blob Row";
    begin
        BlobRow.Key := Mark;
        BlobRow.Insert();
    end;

    procedure Add(Mark: Code[10])
    var
        Row: Record "CXM Number Row";
    begin
        Row.Mark := Mark;
        Row.Insert();
    end;
}

codeunit 61219 "CXM Number Inner"
{
    trigger OnRun()
    var
        Number: BigInteger;
    begin
        Number := NumberSequence.Next('CXM-N');
        Error('inner');
    end;
}

codeunit 61220 "CXM Number Declares"
{
    trigger OnRun()
    var
        Declare: Codeunit "CXM Declare";
    begin
        Declare.Declare();
    end;
}

table 61223 "CXM Key Row"
{
    fields
    {
        field(1; "Key"; Code[10]) { }
    }
    keys
    {
        key(PK; "Key") { Clustered = true; }
    }
}

table 61224 "CXM Blob Row"
{
    fields
    {
        field(1; "Key"; Code[10]) { }
        field(2; "Data"; Blob) { }
    }
    keys
    {
        key(PK; "Key") { Clustered = true; }
    }
}

codeunit 61223 "CXM Number Duplicate"
{
    trigger OnRun()
    var
        Session: Codeunit "CXM Number Session";
        Number: BigInteger;
    begin
        Number := NumberSequence.Next('CXM-N');
        Session.AddKey('B');
        Session.AddKey('B');
    end;
}

// The same failed commit in a run that takes no number of its own.
codeunit 61224 "CXM Duplicate Only"
{
    trigger OnRun()
    var
        Session: Codeunit "CXM Number Session";
    begin
        Session.AddKey('B');
        Session.AddKey('B');
    end;
}

codeunit 61217 "CXM Number Tests"
{
    Subtype = Test;
    RequiredTestIsolation = Disabled;

    local procedure Fresh(Name: Text; CompanySpecific: Boolean)
    begin
        if NumberSequence.Exists(Name, CompanySpecific) then
            NumberSequence.Delete(Name, CompanySpecific);
        NumberSequence.Insert(Name, 1, 1, CompanySpecific);
    end;

    local procedure One(ModeCode: Code[20]; WithRecord: Boolean; Expected: Text)
    var
        Row: Record "CXM Number Row";
        Mode: Record "CXM Mode";
        Found: Text;
        Id: Integer;
        Started: Boolean;
    begin
        Row.DeleteAll();
        Mode.DeleteAll();
        Mode.Mode := ModeCode;
        Mode.Insert();
        Fresh('CXM-N', true);
        Fresh('CXM-M', true);
        Fresh('CXM-S', false);
        Commit();
        if WithRecord then
            Started := StartSession(Id, Codeunit::"CXM Number Session", CompanyName(), Row)
        else
            Started := StartSession(Id, Codeunit::"CXM Number Session");
        Found := StrSubstNo('%1 N%2 M%3 S%4 rows%5', Started, NumberSequence.Next('CXM-N'), NumberSequence.Next('CXM-M'),
          NumberSequence.Next('CXM-S', false), Row.Count());
        if Found <> Expected then
            Error('%1 record %2: <%3>, expected <%4>', ModeCode, WithRecord, Found, Expected);
    end;

    local procedure All(Steps: Code[10]; Expected: Text)
    begin
        One('X' + Steps, false, Expected);
        One('X' + Steps, true, Expected);
        One('Q' + Steps, false, Expected);
        One('Q' + Steps, true, Expected);
    end;

    [Test]
    procedure NextWithoutAWrite()
    begin
        All('N', 'Yes N2 M1 S1 rows0');
    end;

    [Test]
    procedure NextBeforeAWrite()
    begin
        All('NW', 'Yes N2 M1 S1 rows0');
    end;

    [Test]
    procedure TwoNextAroundAWrite()
    begin
        All('NWN', 'Yes N3 M1 S1 rows0');
    end;

    [Test]
    procedure NextAndCommit()
    begin
        All('NC', 'Yes N2 M1 S1 rows0');
        All('NWCW', 'Yes N2 M1 S1 rows1');
        All('WNCWN', 'Yes N3 M1 S1 rows1');
    end;

    [Test]
    procedure NextOfTwoSequences()
    begin
        All('NWM', 'Yes N2 M2 S1 rows0');
    end;

    [Test]
    procedure NextOfASharedSequence()
    begin
        All('SW', 'Yes N1 M1 S2 rows0');
    end;

    [Test]
    procedure RangeOfASequence()
    begin
        All('RW', 'Yes N4 M1 S1 rows0');
    end;

    [Test]
    procedure SequenceExistsAndCurrent()
    begin
        All('EW', 'Yes N1 M1 S1 rows0');
        All('UW', 'Yes N1 M1 S1 rows0');
    end;

    [Test]
    procedure NextInAGuardedRunThatFails()
    begin
        All('FW', 'Yes N2 M1 S1 rows0');
    end;

    // A duplicate Insert into a table with no Blob field fails at the commit of the session's own run, one with a Blob field at
    // the Insert. BC: the drawn number stays, with no Record and with one.
    local procedure Duplicate(ModeCode: Code[20]; WithRecord: Boolean; Expected: Text)
    var
        KeyRow: Record "CXM Key Row";
        BlobRow: Record "CXM Blob Row";
    begin
        KeyRow.DeleteAll();
        BlobRow.DeleteAll();
        One(ModeCode, WithRecord, Expected);
    end;

    [Test]
    procedure NextThenTheCommitFails()
    begin
        Duplicate('OKNK', true, 'Yes N2 M1 S1 rows0');
        Duplicate('OKKN', true, 'Yes N2 M1 S1 rows0');
    end;

    // Main refused these: no write before the call, or a Commit between.
    [Test]
    procedure NextWithoutAnEarlierWriteThenTheCommitFails()
    begin
        Duplicate('ONKK', true, 'Yes N2 M1 S1 rows0');
        Duplicate('OKCNK', true, 'Yes N2 M1 S1 rows0');
    end;

    // With no Record the error of a duplicate Insert is not served, as on main.
    [Test]
    procedure NextThenTheCommitFailsWithNoRecord()
    begin
        Duplicate('OKNK', false, 'Yes N2 M1 S1 rows0');
    end;

    [Test]
    procedure NextThenADuplicateOnATableWithABlob()
    begin
        Duplicate('OBNB', true, 'Yes N2 M1 S1 rows0');
    end;

    [Test]
    procedure NextInAGuardedRunWhoseCommitFails()
    begin
        Duplicate('OH', false, 'Yes N2 M1 S1 rows0');
        Duplicate('OH', true, 'Yes N2 M1 S1 rows0');
    end;

    // Not served: a guarded run's failed commit and then the session's Error. Main refused this too.
    [Test]
    procedure NextThenAGuardedRunWhoseCommitFailsThenError()
    begin
        Duplicate('QNH', true, 'Yes N3 M1 S1 rows0');
    end;

    // The guarded run fails at its commit before the session takes its first number: the number stays.
    [Test]
    procedure AGuardedRunWhoseCommitFailsThenNextThenError()
    begin
        Duplicate('QJN', false, 'Yes N2 M1 S1 rows0');
        Duplicate('QJN', true, 'Yes N2 M1 S1 rows0');
    end;

    // No cell of its own: a guarded run and asserterror let the xmlns error out (the boundary cells), and it ends the session.
    [Test]
    procedure NextThenXmlnsInAGuardedRun()
    begin
        One('XNG', false, 'Yes N2 M1 S1 rows0');
        One('XNWCG', true, 'Yes N2 M1 S1 rows1');
    end;

    [Test]
    procedure NextThenXmlnsUnderAssertError()
    begin
        One('XNA', false, 'Yes N2 M1 S1 rows0');
        One('XNWCA', true, 'Yes N2 M1 S1 rows1');
    end;
}
