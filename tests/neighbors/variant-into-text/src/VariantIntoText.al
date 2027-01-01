table 50340 "VIT Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Cod; Code[20]) { }
        field(4; Flag; Boolean) { }
    }

    procedure SetTxt(V: Variant)
    begin
        Txt := V;
    end;
}

page 50341 "VIT Card"
{
    PageType = Card;
    SourceTable = "VIT Row";

    layout
    {
        area(Content)
        {
            field(Txt; Rec.Txt) { }
            field(Loose; LooseText) { }
        }
    }

    var
        LooseText: Text;
}

interface "VIT Taker"
{
    procedure Take(P: Text): Text;
}

codeunit 50342 "VIT Help" implements "VIT Taker"
{
    procedure Take(P: Text): Text
    begin
        exit(P);
    end;

    [IntegrationEvent(false, false)]
    procedure OnText(P: Text; var Seen: Text)
    begin
    end;
}

codeunit 50343 "VIT Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"VIT Help", OnText, '', false, false)]
    local procedure Hear(P: Text; var Seen: Text)
    begin
        Seen := P;
    end;
}

/// The cells of one content (a Variant variable `Held`) at every place the change reads.
codeunit 50344 "VIT Places"
{
    var
        GlobalText: Text;
        GlobalCode: Code[20];

    [TryFunction]
    procedure Put(Place: Text; V: Variant; var Result: Text)
    var
        Row: Record "VIT Row";
        Help: Codeunit "VIT Help";
        Taker: Interface "VIT Taker";
        FromRecord: RecordRef;
        Field: FieldRef;
        Held: Variant;
        Several: array[2] of Variant;
        AsText: Text;
        AsCode: Code[20];
        Texts: array[2] of Text;
    begin
        Held := V;
        case Place of
            'variable text':
                AsText := Held;
            'variable code':
                begin
                    AsCode := Held;
                    AsText := AsCode;
                end;
            'global text':
                begin
                    GlobalText := Held;
                    AsText := GlobalText;
                end;
            'global code':
                begin
                    GlobalCode := Held;
                    AsText := GlobalCode;
                end;
            'exit text':
                AsText := ExitText(Held);
            'exit code':
                AsText := ExitCode(Held);
            'named result':
                AsText := NamedText(Held);
            'argument text':
                AsText := TakeText(Held);
            'argument code':
                AsText := TakeCode(Held);
            'field text':
                begin
                    Row.Txt := Held;
                    AsText := Row.Txt;
                end;
            'field code':
                begin
                    Row.Cod := Held;
                    AsText := Row.Cod;
                end;
            'field in table procedure':
                begin
                    Row.SetTxt(Held);
                    AsText := Row.Txt;
                end;
            'validate':
                begin
                    Row.Validate(Txt, Held);
                    AsText := Row.Txt;
                end;
            'field ref':
                begin
                    FromRecord.GetTable(Row);
                    Field := FromRecord.Field(Row.FieldNo(Txt));
                    Field.Value := Held;
                    AsText := Field.Value();
                end;
            'array element':
                begin
                    Several[2] := Held;
                    AsText := Several[2];
                end;
            'function result':
                AsText := Echo(Held);
            'into array element':
                begin
                    Texts[2] := Held;
                    AsText := Texts[2];
                end;
            'interface argument':
                begin
                    Taker := Help;
                    AsText := Taker.Take(Held);
                end;
            'event argument':
                Help.OnText(Held, AsText);
            'format':
                AsText := Format(Held);
        end;
        Result := AsText;
    end;

    procedure FieldRefBoolean(Place: Text) Result: Text
    var
        Row: Record "VIT Row";
        FromRecord: RecordRef;
        Field: FieldRef;
    begin
        Row.Flag := true;
        FromRecord.GetTable(Row);
        Field := FromRecord.Field(Row.FieldNo(Flag));
        case Place of
            'variable text':
                Result := Field.Value();
            'exit text':
                exit(Field.Value());
            'argument text':
                Result := TakeText(Field.Value());
            'field text':
                begin
                    Row.Txt := Field.Value();
                    Result := Row.Txt;
                end;
        end;
    end;

    [TryFunction]
    procedure TryTake(P: Text)
    begin
    end;

    local procedure ExitText(V: Variant): Text
    begin
        exit(V);
    end;

    local procedure ExitCode(V: Variant): Code[20]
    begin
        exit(V);
    end;

    local procedure NamedText(V: Variant) Named: Text
    begin
        Named := V;
    end;

    local procedure TakeText(P: Text): Text
    begin
        exit(P);
    end;

    local procedure TakeCode(P: Code[20]): Text
    begin
        exit(P);
    end;

    local procedure Echo(V: Variant): Variant
    begin
        exit(V);
    end;
}

codeunit 50345 "VIT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Places: Codeunit "VIT Places";

    // Every content that is no text raises, at the places the corpus pins.
    [Test]
    procedure VariableText_EachContent()
    begin
        EachRaises('variable text', 'NavText');
    end;

    [Test]
    procedure VariableCode_EachContent()
    begin
        EachRaises('variable code', 'NavCode');
    end;

    [Test]
    procedure GlobalText_EachContent()
    begin
        EachRaises('global text', 'NavText');
    end;

    [Test]
    procedure GlobalCode_EachContent()
    begin
        EachRaises('global code', 'NavCode');
    end;

    [Test]
    procedure ExitText_EachContent()
    begin
        EachRaises('exit text', 'NavText');
    end;

    [Test]
    procedure ExitCode_EachContent()
    begin
        EachRaises('exit code', 'NavCode');
    end;

    [Test]
    procedure NamedResult_EachContent()
    begin
        EachRaises('named result', 'NavText');
    end;

    [Test]
    procedure ArgumentText_EachContent()
    begin
        EachRaises('argument text', 'NavText');
    end;

    [Test]
    procedure ArgumentCode_EachContent()
    begin
        EachRaises('argument code', 'NavCode');
    end;

    [Test]
    procedure FieldText_EachContent()
    begin
        EachRaises('field text', 'NavText');
    end;

    [Test]
    procedure FieldCode_EachContent()
    begin
        EachRaises('field code', 'NavCode');
    end;

    [Test]
    procedure FieldInTableProcedure_EachContent()
    begin
        EachRaises('field in table procedure', 'NavText');
    end;

    [Test]
    procedure VariableText_Byte()
    begin
        Gives('variable text', AByte(), 'A');
    end;

    [Test]
    procedure FieldText_Text()
    begin
        Gives('field text', 'abc', 'abc');
    end;

    [Test]
    procedure FieldCode_Text()
    begin
        Gives('field code', 'abc', 'ABC');
    end;

    [Test]
    procedure VariableCode_Text()
    begin
        Gives('variable code', 'abc', 'ABC');
    end;

    [Test]
    procedure ExitText_Text()
    begin
        Gives('exit text', 'abc', 'abc');
    end;

    [Test]
    procedure FieldText_TooLong()
    begin
        Fails('field text', '1234567890123456789012345678901', 'The length of the string is 31, but it must be less than or equal to 30 characters. Value: 1234567890123456789012345678901');
    end;

    // Unchanged: other conversions.
    [Test]
    procedure Validate_Boolean()
    begin
        Gives('validate', true, 'Yes');
    end;

    [Test]
    procedure FieldRef_Boolean()
    begin
        Gives('field ref', true, 'Yes');
    end;

    [Test]
    procedure Format_Boolean()
    begin
        Gives('format', true, 'Yes');
    end;

    [Test]
    procedure FieldRefValue_VariableText()
    begin
        Same(Places.FieldRefBoolean('variable text'), 'Yes');
    end;

    [Test]
    procedure FieldRefValue_ExitText()
    begin
        Same(Places.FieldRefBoolean('exit text'), 'Yes');
    end;

    [Test]
    procedure FieldRefValue_ArgumentText()
    begin
        Same(Places.FieldRefBoolean('argument text'), 'Yes');
    end;

    [Test]
    procedure FieldRefValue_FieldText()
    begin
        Same(Places.FieldRefBoolean('field text'), 'Yes');
    end;

    // The other sources and places raise too (assumption variant-no-text-into-text).
    [Test]
    procedure ArrayElement_Boolean()
    begin
        Raises('array element', true, 'NavText');
    end;

    [Test]
    procedure ArrayElement_Duration()
    begin
        Raises('array element', ADuration(), 'NavText');
    end;

    [Test]
    procedure FunctionResult_Boolean()
    begin
        Raises('function result', true, 'NavText');
    end;

    [Test]
    procedure FunctionResult_Duration()
    begin
        Raises('function result', ADuration(), 'NavText');
    end;

    [Test]
    procedure IntoArrayElement_Boolean()
    begin
        Raises('into array element', true, 'NavText');
    end;

    [Test]
    procedure IntoArrayElement_Duration()
    begin
        Raises('into array element', ADuration(), 'NavText');
    end;

    [Test]
    procedure InterfaceArgument_Boolean()
    begin
        Raises('interface argument', true, 'NavText');
    end;

    [Test]
    procedure InterfaceArgument_Duration()
    begin
        Raises('interface argument', ADuration(), 'NavText');
    end;

    [Test]
    procedure EventArgument_Boolean()
    begin
        Raises('event argument', true, 'NavText');
    end;

    [Test]
    procedure EventArgument_Duration()
    begin
        Raises('event argument', ADuration(), 'NavText');
    end;

    [Test]
    procedure FieldKeepsItsValueWhenTheAssignmentRaises()
    var
        Row: Record "VIT Row";
        V: Variant;
    begin
        Row.Txt := 'before';
        V := true;
        asserterror Row.Txt := V;
        Same(GetLastErrorCode(), 'TypeConversion');
        Same(Row.Txt, 'before');
    end;

    [Test]
    procedure TryFunctionArgument_Duration()
    var
        V: Variant;
    begin
        // The error is raised inside the TryFunction (assumption variant-no-text-into-text).
        V := ADuration();
        if Places.TryTake(V) then
            Error('no error');
        Same(GetLastErrorCode(), 'TypeConversion');
    end;

    [Test]
    procedure GermanArgument_Option()
    begin
        InLanguage(1031, 'argument text', AnOption(), 'Der Ausdruck Microsoft.Dynamics.Nav.Runtime.NavIndirectValue kann nicht in einen Microsoft.Dynamics.Nav.Runtime.NavText-Wert typkonvertiert werden.');
    end;

    [Test]
    procedure GermanVariable_Code()
    var
        OldLanguage: Integer;
        Result: Text;
    begin
        OldLanguage := GlobalLanguage();
        GlobalLanguage(1031);
        if Places.Put('variable code', true, Result) then;
        GlobalLanguage(OldLanguage);
        Same(GetLastErrorCode(), 'TypeConversion');
    end;

    [Test]
    procedure BritishVariable()
    begin
        InLanguage(2057, 'variable text', 3, 'The expression Microsoft.Dynamics.Nav.Runtime.NavIndirectValue cannot be type-converted to a Microsoft.Dynamics.Nav.Runtime.NavText value.');
    end;

    [Test]
    procedure BritishArgument_OptionAndDuration()
    begin
        InLanguage(2057, 'argument text', AnOption(), 'The expression Microsoft.Dynamics.Nav.Runtime.NavIndirectValue cannot be type-converted to a Microsoft.Dynamics.Nav.Runtime.NavText value.');
        InLanguage(2057, 'argument code', ADuration(), 'The expression Microsoft.Dynamics.Nav.Runtime.NavIndirectValue cannot be type-converted to a Microsoft.Dynamics.Nav.Runtime.NavCode value.');
    end;

    [Test]
    procedure PageField_SetBoolean()
    var
        Row: Record "VIT Row";
        Card: TestPage "VIT Card";
    begin
        Row.Id := 1;
        Row.Insert();
        Card.OpenEdit();
        Card.Txt.SetValue(true);
        Same(Card.Txt.Value(), 'Yes');
        Card.Loose.SetValue(true);
        Same(Card.Loose.Value(), 'Yes');
    end;

    // Refused on main or on the head: last, so that no other test runs after a refused one.
    [Test]
    procedure FieldText_Byte()
    begin
        Gives('field text', AByte(), 'A');
    end;

    [Test]
    procedure FieldCode_Byte()
    begin
        Gives('field code', AByte(), 'A');
    end;

    [Test]
    procedure GermanArgument_CodeInteger()
    begin
        InLanguage(1031, 'argument code', 3, 'Der Ausdruck Microsoft.Dynamics.Nav.Runtime.NavIndirectValue kann nicht in einen Microsoft.Dynamics.Nav.Runtime.NavCode-Wert typkonvertiert werden.');
    end;

    [Test]
    procedure FrenchArgument_Date()
    begin
        InLanguage(1036, 'argument text', 20260131D, 'L''expression Microsoft.Dynamics.Nav.Runtime.NavIndirectValue ne peut pas être convertie vers une valeur de type Microsoft.Dynamics.Nav.Runtime.NavText.');
    end;

    [Test]
    procedure GermanVariable_Text()
    begin
        InLanguage(1031, 'variable text', 3, 'Der Ausdruck Microsoft.Dynamics.Nav.Runtime.NavIndirectValue kann nicht in einen Microsoft.Dynamics.Nav.Runtime.NavText-Wert typkonvertiert werden.');
    end;

    local procedure InLanguage(Language: Integer; Place: Text; V: Variant; Expected: Text)
    var
        OldLanguage: Integer;
        Result: Text;
        Raised: Text;
    begin
        OldLanguage := GlobalLanguage();
        GlobalLanguage(Language);
        if Places.Put(Place, V, Result) then
            Error('no error, the result is <%1>', Result);
        Raised := GetLastErrorText();
        GlobalLanguage(OldLanguage);
        Same(Raised, Expected);
    end;

    local procedure EachRaises(Place: Text; Target: Text)
    begin
        Raises(Place, 3, Target);
        Raises(Place, 1.5, Target);
        Raises(Place, AnOption(), Target);
        Raises(Place, true, Target);
        Raises(Place, false, Target);
        Raises(Place, 20260131D, Target);
        Raises(Place, 0D, Target);
        Raises(Place, ClosingDate(20260131D), Target);
        Raises(Place, 120000T, Target);
        Raises(Place, 0T, Target);
        Raises(Place, CreateDateTime(20260131D, 120000T), Target);
        Raises(Place, 0DT, Target);
        Raises(Place, ADuration(), Target);
    end;

    local procedure Raises(Place: Text; V: Variant; Target: Text)
    begin
        Fails(Place, V, 'The expression Microsoft.Dynamics.Nav.Runtime.NavIndirectValue cannot be type-converted to a Microsoft.Dynamics.Nav.Runtime.' + Target + ' value.');
        Same(GetLastErrorCode(), 'TypeConversion');
    end;

    local procedure Fails(Place: Text; V: Variant; Expected: Text)
    var
        Result: Text;
    begin
        if Places.Put(Place, V, Result) then
            Error('no error for %1, the result is <%2>', Format(V), Result);
        Same(GetLastErrorText(), Expected);
    end;

    local procedure Gives(Place: Text; V: Variant; Expected: Text)
    var
        Result: Text;
    begin
        if not Places.Put(Place, V, Result) then
            Error('raised: %1', GetLastErrorText());
        Same(Result, Expected);
    end;

    local procedure Same(Got: Text; Expected: Text)
    begin
        if Got <> Expected then
            Error('got <%1>, expected <%2>', Got, Expected);
    end;

    local procedure ADuration() D: Duration
    begin
        D := 65;
    end;

    local procedure AnOption() O: Option A,B
    begin
        O := O::B;
    end;

    local procedure AByte() B: Byte
    begin
        B := 65;
    end;
}
