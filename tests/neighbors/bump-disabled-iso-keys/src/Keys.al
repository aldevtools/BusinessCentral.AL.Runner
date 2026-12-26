codeunit 78620 "IK Sets"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Writes()
    begin
        IsolatedStorage.Set('IK-NEW', 'v');
        IsolatedStorage.Set('IK-GUID', CreateGuid());
        IsolatedStorage.Set('IK-TWICE', 'v');
        IsolatedStorage.Set('IK-TWICE', 'w');
        IsolatedStorage.Set('IK-AGAIN', 'v');
        IsolatedStorage.Delete('IK-AGAIN');
        IsolatedStorage.Set('IK-AGAIN', 'v');
        IsolatedStorage.SetEncrypted('IK-ENC', 'v');
        IsolatedStorage.Set('IK-COMPANY', 'v', DataScope::Company);
    end;
}

codeunit 78621 "IK Reads"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure NewKey_IsFound()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('IK-NEW', T) then
            Error('missing');
    end;

    [Test]
    procedure SetTwice_MainAnswer()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('IK-TWICE', T) then
            Error('missing');
    end;

    [Test]
    procedure SetDeleteSet_MainAnswer()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('IK-AGAIN', T) then
            Error('missing');
    end;

    [Test]
    procedure Encrypted_MainAnswer()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('IK-ENC', T) then
            Error('missing');
    end;

    [Test]
    procedure CompanyScope_MainAnswer()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('IK-COMPANY', DataScope::Company, T) then
            Error('missing');
    end;
}

/// Runs after "IK Reads", which is refused from its second test on and changes no store: the followed key stays followed.
codeunit 78622 "IK Reads Later"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure NewKey_AfterRefusedReader()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('IK-NEW', T) then
            Error('missing');
    end;

    [Test]
    procedure GuidKey_IsFound()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('IK-GUID', T) then
            Error('missing');
    end;

    [Test]
    procedure Contains_OtherKey()
    begin
        if IsolatedStorage.Contains('IK-NONE') then
            Error('found');
    end;

    [Test]
    procedure SetThenDelete_OtherKey()
    begin
        IsolatedStorage.Set('IK-DOOMED', 'v');
        if not IsolatedStorage.Delete('IK-DOOMED') then
            Error('missing');
    end;

    [Test]
    procedure Contains_UnfollowedKey_MainAnswer()
    begin
        if not IsolatedStorage.Contains('IK-TWICE') then
            Error('missing');
    end;
}

/// Leaves a sequence that is not followed: it took a number.
codeunit 78623 "IK Takes A Number"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Takes()
    begin
        NumberSequence.Insert('IKTAKEN', 10, 1);
        if NumberSequence.Next('IKTAKEN') <> 10 then
            Error('first number');
    end;
}

/// Refused, and it can change neither store.
codeunit 78624 "IK Refused Reader"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Reads_MainAnswer()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('IK-TWICE', T) then
            Error('missing');
    end;
}

codeunit 78625 "IK Own Sequence"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure ConstantName()
    begin
        NumberSequence.Insert('IKOWN', 10, 5);
        if NumberSequence.Next('IKOWN') <> 10 then
            Error('first number');
    end;

    [Test]
    procedure NameBuiltAtRunTime()
    var
        N: Text;
    begin
        N := 'IK' + Format(78625);
        NumberSequence.Insert(N, 10, 5);
        if NumberSequence.Next(N) <> 10 then
            Error('first number');
    end;

    [Test]
    procedure TakenSequence_MainAnswer()
    begin
        if not NumberSequence.Exists('IKTAKEN') then
            Error('missing');
    end;
}

/// Refused, and it can take a number of any sequence.
codeunit 78626 "IK Refused Taker"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Reads_MainAnswer()
    var
        T: Text;
    begin
        if not IsolatedStorage.Get('IK-TWICE', T) then
            if NumberSequence.Next('IKTAKEN') = 0 then
                Error('missing');
    end;
}

codeunit 78627 "IK After The Taker"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure OwnSequence_MainAnswer()
    begin
        NumberSequence.Insert('IKLATE', 10, 5);
        if NumberSequence.Next('IKLATE') <> 10 then
            Error('first number');
    end;
}

table 78620 "IK Renamed"
{
    fields
    {
        field(1; K; Code[10]) { }
    }
    keys
    {
        key(PK; K) { }
    }
}

table 78621 "IK Relates"
{
    fields
    {
        field(1; N; Integer) { }
        field(2; K; Code[10]) { TableRelation = "IK Renamed"; }
    }
    keys
    {
        key(PK; N) { }
    }
}

/// Reads "IK Relates" and stops before the Rename that would rewrite its rows.
codeunit 78628 "IK Stops Before Rename"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Reads()
    var
        Relates: Record "IK Relates";
    begin
        if not Relates.IsEmpty() then
            Error('rows');
    end;

    [Test]
    procedure Renames_Fails()
    var
        Renamed: Record "IK Renamed";
    begin
        Renamed.FindFirst();
        Renamed.Rename('NEW');
    end;
}

codeunit 78629 "IK Reads Relates"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RowsOfARename_MainAnswer()
    var
        Relates: Record "IK Relates";
    begin
        if not Relates.IsEmpty() then
            Error('rows');
    end;
}

/// Reads "Record Link", which a Rename of any table rewrites in the runtime, and stops before its Rename.
codeunit 78634 "IK Stops Before Link Move"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Reads()
    var
        Links: Record "Record Link";
    begin
        if not Links.IsEmpty() then
            Error('rows');
    end;

    [Test]
    procedure Renames_Fails()
    var
        Renamed: Record "IK Moved";
    begin
        Renamed.FindFirst();
        Renamed.Rename('NEW');
    end;
}

codeunit 78635 "IK Reads Links"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure LinksOfARename()
    var
        Links: Record "Record Link";
    begin
        if not Links.IsEmpty() then
            Error('rows');
    end;
}

table 78624 "IK Moved"
{
    fields
    {
        field(1; K; Code[10]) { }
    }
    keys
    {
        key(PK; K) { }
    }
}
