// Neighbors of the unassigned-value rules whose arguments' values are not part of the shape (al-runner issue 7760):
// XmlElement.SetAttribute(Text, Text) on an unassigned XmlElement and FieldRef.Value(x) / Value := x on a FieldRef never assigned.
// The type of an argument is part of the shape: only Text for SetAttribute and Integer or Text for the FieldRef setter run.
table 51800 "N7760 Row"
{
    TableType = Temporary;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 51801 "N7760 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure ExpectNotInitialized()
    begin
        if GetLastErrorCode() <> 'NotInitialized' then
            Error('expected NotInitialized, got %1|%2', GetLastErrorText(), GetLastErrorCode());
    end;

    [Test]
    procedure XmlSetAttr_OtherTexts()
    var
        E: XmlElement;
    begin
        asserterror E.SetAttribute('Name', 'Value');
        ExpectNotInitialized();
    end;

    [Test]
    procedure XmlSetAttr_FormattedInteger()
    var
        E: XmlElement;
        AttrName: Text;
    begin
        AttrName := 'Count';
        asserterror E.SetAttribute(AttrName, Format(5, 0, 9));
        ExpectNotInitialized();
    end;

    [Test]
    procedure XmlSetAttr_EmptyTexts()
    var
        E: XmlElement;
    begin
        asserterror E.SetAttribute('', '');
        ExpectNotInitialized();
    end;

    [Test]
    procedure XmlSetAttr_PinnedTexts()
    var
        E: XmlElement;
    begin
        asserterror E.SetAttribute('a', 'b');
        ExpectNotInitialized();
    end;

    [Test]
    procedure XmlSetAttr_Namespace()
    var
        E: XmlElement;
    begin
        asserterror E.SetAttribute('n', 'urn:x', 'v');
        ExpectNotInitialized();
    end;

    [Test]
    procedure XmlSetAttr_CodeArguments()
    var
        E: XmlElement;
        N: Code[10];
        V: Code[10];
    begin
        N := 'NAME';
        V := 'VALUE';
        asserterror E.SetAttribute(N, V);
        ExpectNotInitialized();
    end;

    [Test]
    procedure XmlSetAttr_AssignedElement()
    var
        E: XmlElement;
    begin
        E := XmlElement.Create('root');
        E.SetAttribute('Name', 'Value');
        if not E.HasAttributes() then
            Error('attribute missing');
    end;

    [Test]
    procedure FieldRefValue_AssignInteger()
    var
        F: FieldRef;
    begin
        asserterror F.Value := 99;
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_AssignText()
    var
        F: FieldRef;
    begin
        asserterror F.Value := 'abc';
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_AssignCode()
    var
        F: FieldRef;
        C: Code[20];
    begin
        C := 'ABC';
        asserterror F.Value := C;
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_CallFormInteger()
    var
        F: FieldRef;
    begin
        asserterror F.Value(5);
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_AssignDecimal()
    var
        F: FieldRef;
    begin
        asserterror F.Value := 1.5;
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_AssignBoolean()
    var
        F: FieldRef;
    begin
        asserterror F.Value := true;
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_AssignDate()
    var
        F: FieldRef;
    begin
        asserterror F.Value := 20200101D;
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRef_SetRangeTwoValues()
    var
        F: FieldRef;
    begin
        asserterror F.SetRange(1, 2);
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_AssignedFieldRef()
    var
        R: RecordRef;
        F: FieldRef;
    begin
        R.Open(Database::"N7760 Row", true);
        F := R.Field(1);
        F.Value := 7;
        if Format(F.Value) <> '7' then
            Error('value not set: %1', Format(F.Value));
    end;
}
