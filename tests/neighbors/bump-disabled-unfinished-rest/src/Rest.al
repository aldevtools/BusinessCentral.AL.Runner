// What the rest of a codeunit under Disabled isolation can change after it stopped, one stopped codeunit and its readers
// each. No stopped codeunit names the table that its reader reads, so those readers keep main's answer; the isolated
// storage key that the rest sets is not known.

table 78651 "UR Parent"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; Note; Text[10]) { }
    }
    keys
    {
        key(PK; K) { }
    }
}

table 78652 "UR Child"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; Parent; Code[10]) { TableRelation = "UR Parent"; }
    }
    keys
    {
        key(PK; K) { }
    }
}

table 78653 "UR Edited Parent"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; Note; Text[10]) { }
    }
    keys
    {
        key(PK; K) { }
    }
}

table 78654 "UR Edited Child"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; Parent; Code[10]) { TableRelation = "UR Edited Parent"; }
    }
    keys
    {
        key(PK; K) { }
    }
}

codeunit 78650 "UR Stops Before Rename"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Stops_Fails()
    var
        Stop: Codeunit "UR Stop";
        Parent: Record "UR Parent";
    begin
        Stop.Now();
        Parent.Rename('NEW');
    end;
}

codeunit 78651 "UR Reads Child"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RelatedTableOfARename_MainAnswer()
    var
        Child: Record "UR Child";
    begin
        Child.SetRange(Parent, 'NEW');
        if not Child.IsEmpty() then
            Error('rewritten');
    end;
}

codeunit 78652 "UR Stops Before Modify"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Stops_Fails()
    var
        Stop: Codeunit "UR Stop";
        Parent: Record "UR Edited Parent";
    begin
        Stop.Now();
        Parent.Modify();
    end;
}

codeunit 78653 "UR Reads Edited Child"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RelatedTableOfAModify_StaysKnown()
    var
        Child: Record "UR Edited Child";
    begin
        if not Child.IsEmpty() then
            Error('rows');
    end;
}

codeunit 78654 "UR Stops Before User"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Stops_Fails()
    var
        Stop: Codeunit "UR Stop";
        NewUser: Record User;
    begin
        Stop.Now();
        NewUser."User Security ID" := CreateGuid();
        NewUser."User Name" := 'UR REST';
        NewUser.Insert();
    end;
}

codeunit 78655 "UR Reads User Property"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure UserPropertyAfterUserInsert_MainAnswer()
    var
        UserProperty: Record "User Property";
    begin
        if UserProperty.IsEmpty() then;
    end;
}

codeunit 78656 "UR Stops Before Isolated"
{
    Subtype = Test;
    TestPermissions = Disabled;
    RequiredTestIsolation = Disabled;

    [Test]
    procedure Stops_Fails()
    var
        Stop: Codeunit "UR Stop";
    begin
        Stop.Now();
        IsolatedStorage.Set('UR-REST', 'v', DataScope::Module);
    end;
}

codeunit 78657 "UR Reads Isolated"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure KeyTheRestSets_NotKnown()
    begin
        if IsolatedStorage.Contains('UR-REST', DataScope::Module) then
            Error('kept');
    end;
}

codeunit 78658 "UR Stop"
{
    procedure Now()
    begin
        Error('stop');
    end;
}
