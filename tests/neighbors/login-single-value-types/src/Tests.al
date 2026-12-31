table 50150 "TY Fresh"
{
    DataClassification = SystemMetadata;
    fields { field(1; "No."; Integer) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 50151 "TY Check"
{
    procedure Part(Name: Text; Expected: Text)
    var
        Hold: Codeunit "TY Hold";
        Got: Text;
    begin
        Got := Hold.Part(Name);
        if Got <> Expected then
            Error('%1: expected <%2>, got <%3>', Name, Expected, Got);
    end;

    procedure Same(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('expected <%1>, got <%2>', Expected, Got);
    end;
}

// First codeunit: what the login wrote.
codeunit 50160 "TY T1 First"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        C: Codeunit "TY Check";

    [Test]
    procedure Filled()
    begin
        C.Part('filled', 'Yes/Yes');
    end;

    [Test]
    procedure DateFormulaType()
    begin
        C.Part('dateformula', '1M+2D');
    end;

    [Test]
    procedure CharType()
    begin
        C.Part('char', '90');
    end;

    [Test]
    procedure ByteType()
    begin
        C.Part('byte', '200');
    end;

    [Test]
    procedure TextArray()
    begin
        C.Part('arrText', 'a1,,a3');
    end;

    [Test]
    procedure IntegerArray()
    begin
        C.Part('arrInt', '11,0,33');
    end;

    [Test]
    procedure ListInteger()
    begin
        C.Part('listInt', '7,8,');
    end;

    [Test]
    procedure ListCode()
    begin
        C.Part('listCode', 'C1,');
    end;

    [Test]
    procedure ListGuid()
    begin
        C.Part('listGuid', '{00000000-0000-0000-0000-000000000007},');
    end;

    [Test]
    procedure ListText()
    begin
        C.Part('listText', 't1,');
    end;

    [Test]
    procedure DictTextText()
    begin
        C.Part('dictText', 'k=v,');
    end;

    [Test]
    procedure DictIntegerList()
    begin
        C.Part('dictList', 's1,');
    end;

    [Test]
    procedure DictIntegerBoolean()
    begin
        C.Part('dictBool', '1=Yes,');
    end;

    [Test]
    procedure DictCodeDecimal()
    begin
        C.Part('dictCode', 'C=2.5,');
    end;

    [Test]
    procedure TextBuilderType()
    begin
        C.Part('textbuilder', 'tb');
    end;

    [Test]
    procedure BigTextType()
    begin
        C.Part('bigtext', 'big');
    end;

    [Test]
    procedure JsonObjectType()
    begin
        C.Part('jsonobject', '1');
    end;

    [Test]
    procedure JsonArrayType()
    begin
        C.Part('jsonarray', '[5]');
    end;

    [Test]
    procedure JsonTokenType()
    begin
        C.Part('jsontoken', '5');
    end;

    [Test]
    procedure JsonTokenIntoHeldObject()
    begin
        C.Part('jsontokenIntoObject', '{}');
    end;

    [Test]
    procedure XmlDocumentType()
    begin
        C.Part('xml', 'r/0');
    end;

    [Test]
    procedure HttpClientBaseAddress()
    begin
        C.Part('http', 'https://example.com/');
    end;

    [Test]
    procedure RecordIdType()
    begin
        C.Part('recordid', '50100/Yes');
    end;

    [Test]
    procedure RecordWithFilter()
    begin
        C.Part('record', 'stored/Yes/Yes');
    end;

    [Test]
    procedure RecordRefOpen()
    begin
        C.Part('recordref', '50100/stored/Yes');
    end;

    [Test]
    procedure RecordRefClosed()
    begin
        C.Part('recordrefShut', '0');
    end;

    [Test]
    procedure FieldRefType()
    begin
        C.Part('fieldref', '2/stored');
    end;

    [Test]
    procedure TemporaryRecord()
    begin
        C.Part('temprec', '3/2/t2/1..3');
    end;

    [Test]
    procedure BlobInTemporaryRecord()
    begin
        C.Part('blob', 'blobtext');
    end;

    [Test]
    procedure CodeunitVariable()
    begin
        C.Part('cuvar', '1');
    end;

    [Test]
    procedure SingleInstanceCodeunitVariable()
    begin
        C.Part('cuvarSingle', '1');
    end;

    [Test]
    procedure InterfaceSingleInstance()
    begin
        C.Part('faceSingle', '1');
    end;

    [Test]
    procedure InterfaceNormal()
    begin
        C.Part('faceNormal', '1');
    end;

    [Test]
    procedure VariantText()
    begin
        C.Part('variantText', 'vtext');
    end;

    [Test]
    procedure VariantRecord()
    begin
        C.Part('variantRec', '2/t2');
    end;

    [Test]
    procedure SecretTextIsEmpty()
    begin
        C.Part('secretEmpty', 'No');
    end;

    [Test]
    procedure DecimalType()
    begin
        C.Part('decimal', '1.5');
    end;

    [Test]
    procedure BigIntegerType()
    begin
        C.Part('biginteger', '12');
    end;

    [Test]
    procedure CodeType()
    begin
        C.Part('code', 'CODE1');
    end;

    [Test]
    procedure BoundedText()
    begin
        C.Part('text20', 'twenty');
    end;

    [Test]
    procedure DateType()
    begin
        C.Part('date', '2020-01-02');
    end;

    [Test]
    procedure TimeType()
    begin
        C.Part('time', '12:00:00');
    end;

    [Test]
    procedure DateTimeType()
    begin
        C.Part('datetime', '2020-01-02T12:00:00Z');
    end;

    [Test]
    procedure DurationType()
    begin
        C.Part('duration', 'P0DT0H0M5.0S');
    end;

    [Test]
    procedure GuidType()
    begin
        C.Part('guid', '{00000000-0000-0000-0000-000000000007}');
    end;

    [Test]
    procedure OptionType()
    begin
        C.Part('option', 'B');
    end;

    [Test]
    procedure EnumType()
    begin
        C.Part('enum', 'Two');
    end;

    [Test]
    procedure StreamAndTemporaryPosition()
    var
        Hold: Codeunit "TY Hold";
    begin
        C.Same(Hold.ReadStream(), 'No/blobtext/Yes');
        C.Same(Hold.StepTmp(), '1/3');
    end;

    [Test]
    procedure OtherXmlElement()
    var
        O: Codeunit "TY Other Element";
    begin
        C.Same(Format(O.Get()), '1');
    end;

    [Test]
    procedure OtherListDecimal()
    var
        O: Codeunit "TY Other ListDecimal";
    begin
        C.Same(Format(O.Get()), '1');
    end;

    [Test]
    procedure OtherVariantInteger()
    var
        O: Codeunit "TY Other VariantInteger";
    begin
        C.Same(Format(O.Get()), '1');
    end;

    [Test]
    procedure OtherVariantUnassigned()
    var
        O: Codeunit "TY Other VariantUnassigned";
    begin
        C.Same(Format(O.Get()), '1');
    end;

    [Test]
    procedure OtherDictTextInteger()
    var
        O: Codeunit "TY Other DictTextInt";
    begin
        C.Same(Format(O.Get()), '1');
    end;

    [Test]
    procedure OtherHelperHoldsListDecimal()
    var
        O: Codeunit "TY Other HelperHolds";
    begin
        C.Same(Format(O.Get()), '1');
    end;

    [Test]
    procedure OtherInterfaceUnassigned()
    var
        O: Codeunit "TY Other FaceUnassigned";
    begin
        C.Same(Format(O.Get()), '1');
    end;

    [Test]
    procedure OtherAskFedDecimal()
    var
        O: Codeunit "TY Other AskFed";
    begin
        C.Same(Format(O.Get()), '1');
    end;
}

// Second codeunit: a later codeunit reads the login's values, a test asks the setup, then changes them.
codeunit 50161 "TY T2 Changes"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        C: Codeunit "TY Check";

    [Test]
    procedure A_LaterCodeunitReads()
    begin
        C.Part('filled', 'Yes/Yes');
        C.Part('temprec', '3/3/t3/1..3');
        C.Part('jsonobject', '1');
    end;

    [Test]
    procedure B_AskInsideTest()
    var
        Fresh: Record "TY Fresh";
    begin
        Fresh."No." := 1;
        Fresh.Insert();
        C.Part('filled', 'Yes/Yes');
    end;

    [Test]
    procedure C_ConsumedStreamStays()
    var
        Hold: Codeunit "TY Hold";
    begin
        C.Same(Hold.ReadStream(), 'Yes//Yes');
        C.Same(Hold.StepTmp(), '0/3');
    end;

    [Test]
    procedure D_Change()
    var
        Hold: Codeunit "TY Hold";
    begin
        Hold.Change();
    end;
}

// Third codeunit: the changes a test made are visible.
codeunit 50162 "TY T3 After"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        C: Codeunit "TY Check";

    [Test]
    procedure After_Scalars()
    begin
        C.Part('dateformula', '1Y');
        C.Part('char', '81');
        C.Part('byte', '201');
        C.Part('decimal', '2.5');
        C.Part('biginteger', '13');
        C.Part('code', 'CODE2');
        C.Part('text20', 'twenty2');
        C.Part('date', '2020-01-03');
        C.Part('time', '13:00:00');
        C.Part('datetime', '2020-01-02T12:00:01Z');
        C.Part('duration', 'P0DT0H0M5.001S');
        C.Part('guid', '{00000000-0000-0000-0000-000000000009}');
        C.Part('option', 'C');
        C.Part('enum', 'One');
        C.Part('secretEmpty', 'Yes');
    end;

    [Test]
    procedure After_Collections()
    begin
        C.Part('arrText', 'a1,a2,a3');
        C.Part('arrInt', '11,22,33');
        C.Part('listInt', '7,8,9,');
        C.Part('listCode', 'C1,C2,');
        C.Part('listGuid', '{00000000-0000-0000-0000-000000000007},{00000000-0000-0000-0000-000000000008},');
        C.Part('listText', 't1,t2,');
        C.Part('dictText', 'k=v,k2=v2,');
        C.Part('dictList', 's1,s2,');
        C.Part('dictBool', '1=Yes,2=No,');
        C.Part('dictCode', 'C=2.5,D=3,');
    end;

    [Test]
    procedure After_Objects()
    begin
        C.Part('textbuilder', 'tb+');
        C.Part('bigtext', 'big+');
        C.Part('jsonobject', '2');
        C.Part('jsonarray', '[5,6]');
        C.Part('jsontokenIntoObject', '{"in":1}');
        C.Part('xml', 'r/1');
        C.Part('http', 'https://example.org/');
    end;

    [Test]
    procedure After_Records()
    begin
        C.Part('recordref', '50100/rrchanged/Yes');
        C.Part('fieldref', '2/rrchanged');
        C.Part('temprec', '4/3/t3/1..4');
        C.Part('blob', 'blob2');
        C.Part('variantText', 'vtext2');
        C.Part('variantRec', '2/t2');
    end;

    [Test]
    procedure After_FieldRefFollowsMovedRecordRef()
    var
        Hold: Codeunit "TY Hold";
    begin
        C.Same(Hold.MoveRef(), '');
    end;

    [Test]
    procedure After_Codeunits()
    begin
        C.Part('cuvar', '2');
        C.Part('cuvarSingle', '2');
        C.Part('faceSingle', '2');
        C.Part('faceNormal', '2');
    end;
}
