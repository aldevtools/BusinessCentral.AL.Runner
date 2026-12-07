// Neighbors of the unassigned-setter rules (al-runner issue 7760): XmlElement.SetAttribute on an unassigned XmlElement and
// FieldRef.Value(x) / Value := x on a FieldRef that holds no field. The first codeunit holds the shapes the head serves, the
// second the shapes that stay refused (a refused test makes the later tests of its codeunit flagged, so they are apart).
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

enum 51802 "N7760 Kind"
{
    Extensible = true;
    value(0; A) { }
    value(1; B) { }
}

codeunit 51801 "N7760 Served"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure ExpectNotInitialized()
    begin
        if GetLastErrorCode() <> 'NotInitialized' then
            Error('expected NotInitialized, got %1|%2', GetLastErrorText(), GetLastErrorCode());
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
    procedure XmlSetAttr_EmptyValue()
    var
        E: XmlElement;
    begin
        asserterror E.SetAttribute('a', '');
        ExpectNotInitialized();
    end;

    [Test]
    procedure XmlSetAttr_InvalidName()
    var
        E: XmlElement;
    begin
        asserterror E.SetAttribute('a b', 'v');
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
    procedure XmlSetAttr_EmptyNamespace()
    var
        E: XmlElement;
    begin
        asserterror E.SetAttribute('n', '', 'v');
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
    procedure XmlSetAttr_Labels()
    var
        E: XmlElement;
        NameLbl: Label 'lname';
        ValueLbl: Label 'lvalue';
    begin
        asserterror E.SetAttribute(NameLbl, ValueLbl);
        ExpectNotInitialized();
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
    procedure FieldRefValue_CallFormInteger()
    var
        F: FieldRef;
    begin
        asserterror F.Value(5);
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
    procedure FieldRefValue_ClearedInteger()
    var
        R: RecordRef;
        F: FieldRef;
    begin
        R.Open(Database::"N7760 Row", true);
        F := R.Field(1);
        Clear(F);
        asserterror F.Value := 5;
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_ClearedText()
    var
        R: RecordRef;
        F: FieldRef;
    begin
        R.Open(Database::"N7760 Row", true);
        F := R.Field(1);
        Clear(F);
        asserterror F.Value('x');
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_AssignEmptyText()
    var
        F: FieldRef;
    begin
        asserterror F.Value := '';
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_CallEmptyText()
    var
        F: FieldRef;
    begin
        asserterror F.Value('');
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
    procedure FieldRefValue_AssignDateTime()
    var
        F: FieldRef;
    begin
        asserterror F.Value := CreateDateTime(20200101D, 120000T);
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_AssignGuid()
    var
        F: FieldRef;
    begin
        asserterror F.Value := CreateGuid();
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_AssignOption()
    var
        F: FieldRef;
        O: Option A,B;
    begin
        O := O::B;
        asserterror F.Value := O;
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_AssignEnum()
    var
        F: FieldRef;
    begin
        asserterror F.Value := "N7760 Kind"::B;
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_AssignVariantInteger()
    var
        F: FieldRef;
        V: Variant;
    begin
        V := 7;
        asserterror F.Value := V;
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_AssignVariantText()
    var
        F: FieldRef;
        V: Variant;
    begin
        V := 'abc';
        asserterror F.Value := V;
        ExpectNotInitialized();
    end;

    [Test]
    procedure FieldRefValue_AssignLabel()
    var
        F: FieldRef;
        Lbl: Label 'lbl';
    begin
        asserterror F.Value := Lbl;
        ExpectNotInitialized();
    end;
}

codeunit 51804 "N7760 Unchanged"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Main answers these as the head does.
    [Test]
    procedure FieldRefValue_ClosedRecordRef()
    var
        R: RecordRef;
        F: FieldRef;
    begin
        // Main's behavior, kept: a FieldRef of a closed RecordRef raises nothing on a set (corpus PR 2015, Closed_Assign).
        R.Open(Database::"N7760 Row", true);
        F := R.Field(1);
        R.Close();
        F.Value := 7;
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

codeunit 51803 "N7760 Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    // Not measured: main refuses these and so does the head.
    [Test]
    procedure FieldRefValue_AssignTime()
    var
        F: FieldRef;
    begin
        asserterror F.Value := 120000T;
    end;

    [Test]
    procedure FieldRefValue_AssignBigInteger()
    var
        F: FieldRef;
        B: BigInteger;
    begin
        B := 5;
        asserterror F.Value := B;
    end;

    [Test]
    procedure FieldRefValue_AssignDuration()
    var
        F: FieldRef;
        D: Duration;
    begin
        D := 5;
        asserterror F.Value := D;
    end;

    [Test]
    procedure FieldRef_SetRangeTwoValues()
    var
        F: FieldRef;
    begin
        asserterror F.SetRange(1, 2);
    end;
}
