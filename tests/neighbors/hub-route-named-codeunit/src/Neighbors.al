// Each test reports the error text of a RecordRef.Get of a table number nothing has: BC names the test method's caller
// in it, so the text shows which leg the codeunit ran on.
codeunit 54600 "NB Hub Names In Comment"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CommentNamesRunner()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        // Test Runner - Mgt.
        Evaluate(R, '98765');
        asserterror RR.Get(R);
        Error(GetLastErrorText());
    end;

    [Test]
    procedure SiblingOfTheNamingTest()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        asserterror RR.Get(R);
        Error(GetLastErrorText());
    end;
}

codeunit 54601 "NB Hub Method Attribute"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [TestPermissions(TestPermissions::Disabled)]
    procedure MethodAttribute()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        asserterror RR.Get(R);
        Error(GetLastErrorText());
    end;
}

codeunit 54602 "NB Hub Plain"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // The one test that passes, so the two runs can be compared: the others end in the error text they report.
    [Test]
    procedure PlainPasses()
    begin
    end;

    [Test]
    procedure Plain()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        asserterror RR.Get(R);
        Error(GetLastErrorText());
    end;
}

codeunit 54603 "NB Hub Name Outside A Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure NameOnlyInAHelper()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        asserterror RR.Get(R);
        Error(GetLastErrorText());
    end;

    local procedure Helper()
    begin
        // Test Runner - Mgt.
    end;
}

// The script reads an attribute only when it is alone on its line, so this method is no test to it.
codeunit 54604 "NB Hub Attribute Next To Test"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test] [TestPermissions(TestPermissions::Disabled)]
    procedure AttributeNextToTest()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        // Test Runner - Mgt.
        Evaluate(R, '98765');
        asserterror RR.Get(R);
        Error(GetLastErrorText());
    end;
}

codeunit 54605 "NB Hub Bare Disabled"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [TestPermissions(Disabled)]
    procedure BareDisabled()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        asserterror RR.Get(R);
        Error(GetLastErrorText());
    end;
}

codeunit 54606 "NB Hub Inherit"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    [TestPermissions(InheritFromTestCodeunit)]
    procedure Inherit()
    var
        R: RecordId;
        RR: RecordRef;
    begin
        Evaluate(R, '98765');
        asserterror RR.Get(R);
        Error(GetLastErrorText());
    end;
}
