table 50361 "VTP Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Txt; Text[30]) { }
        field(3; Flag; Boolean) { }
    }
}

table 50362 "VTP Coded"
{
    fields
    {
        field(1; Cod; Code[20]) { }
    }
}

interface "VTP Taker"
{
    procedure Take(P: Text): Text;
}

codeunit 50363 "VTP Help" implements "VTP Taker"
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

codeunit 50364 "VTP Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"VTP Help", OnText, '', false, false)]
    local procedure Hear(P: Text; var Seen: Text)
    begin
        Seen := P;
    end;
}

codeunit 50365 "VTP Places"
{
    [TryFunction]
    procedure Put(Place: Text; V: Variant; var AsText: Text)
    var
        Row: Record "VTP Row";
        Coded: Record "VTP Coded";
        Help: Codeunit "VTP Help";
        Taker: Interface "VTP Taker";
        FromRecord: RecordRef;
        Field: FieldRef;
        Held: Variant;
        Other: Variant;
        Several: array[2] of Variant;
        Texts: List of [Text];
        Codes: List of [Code[20]];
        Pairs: Dictionary of [Text, Text];
        CodePairs: Dictionary of [Code[20], Text];
        Builder: TextBuilder;
        Json: JsonObject;
    begin
        Held := V;
        Row.Flag := true;
        case Place of
            // Places the probe of assumption variant-no-text-into-text measured.
            'variable into field':
                begin
                    Row.Txt := Held;
                    AsText := Row.Txt;
                end;
            'variable into code':
                begin
                    Coded.Cod := Held;
                    AsText := Coded.Cod;
                end;
            'variable into variable':
                AsText := Held;
            'array element into text':
                begin
                    Several[2] := Held;
                    AsText := Several[2];
                end;
            'function result into field':
                begin
                    Row.Txt := Echo(Held);
                    AsText := Row.Txt;
                end;
            'interface argument':
                begin
                    Taker := Help;
                    AsText := Taker.Take(Held);
                end;
            'event argument':
                Help.OnText(Held, AsText);
            'try argument':
                if TryTake(Held) then AsText := 'yes' else AsText := 'no';
            'list add':
                begin
                    Texts.Add(Held);
                    AsText := Texts.Get(1);
                end;
            'dictionary key':
                begin
                    Pairs.Add(Held, 'x');
                    AsText := Pairs.Keys.Get(1);
                end;
            'conditional':
                AsText := Row.IsEmpty() ? Held : Other;
            'strlen':
                AsText := Format(StrLen(Held));
            'text builder append':
                begin
                    Builder.Append(Held);
                    AsText := Builder.ToText();
                end;
            // Places and sources it did not measure: the result of main stays.
            'conditional field ref first':
                begin
                    FromRecord.GetTable(Row);
                    Field := FromRecord.Field(3);
                    AsText := Row.IsEmpty() ? Field.Value() : Held;
                end;
            'conditional field ref second':
                begin
                    FromRecord.GetTable(Row);
                    Field := FromRecord.Field(3);
                    AsText := (not Row.IsEmpty()) ? Held : Field.Value();
                end;
            'conditional other type':
                AsText := (not Row.IsEmpty()) ? Held : Row.Id;
            'var argument':
                begin
                    ChangeText(Held);
                    AsText := Format(Held);
                end;
            'validate':
                begin
                    Row.Validate(Txt, Held);
                    AsText := Row.Txt;
                end;
            'field ref value':
                begin
                    FromRecord.GetTable(Row);
                    FromRecord.Field(2).Value := Held;
                    AsText := FromRecord.Field(2).Value();
                end;
            'set range':
                begin
                    Row.SetRange(Txt, Held);
                    AsText := Row.GetFilters();
                end;
            'set filter':
                begin
                    Row.SetFilter(Txt, '%1', Held);
                    AsText := Row.GetFilters();
                end;
            'get':
                AsText := Format(Coded.Get(Held));
            'list add range':
                begin
                    Texts.Add('a');
                    AsText := Format(Texts.LastIndexOf(Held));
                end;
            'code list add':
                begin
                    Codes.Add(Held);
                    AsText := Codes.Get(1);
                end;
            'code list contains':
                AsText := Format(Codes.Contains(Held));
            'code dictionary key':
                begin
                    CodePairs.Add(Held, 'x');
                    AsText := CodePairs.Keys.Get(1);
                end;
            'dictionary get':
                AsText := Pairs.Get(Held);
            'dictionary remove':
                AsText := Format(Pairs.Remove(Held));
            'text builder append line':
                begin
                    Builder.AppendLine(Held);
                    AsText := Builder.ToText();
                end;
            'text builder insert':
                begin
                    Builder.Append('a');
                    Builder.Insert(1, Held);
                    AsText := Builder.ToText();
                end;
            'text builder append result':
                begin
                    Builder.Append(Echo(Held));
                    AsText := Builder.ToText();
                end;
            'text builder append element':
                begin
                    Several[2] := Held;
                    Builder.Append(Several[2]);
                    AsText := Builder.ToText();
                end;
            'strlen of result':
                AsText := Format(StrLen(Echo(Held)));
            'lowercase':
                AsText := LowerCase(Held);
            'strpos second':
                AsText := Format(StrPos('abc', Held));
            'delchr':
                AsText := DelChr(Held);
            'strsubstno':
                AsText := StrSubstNo('%1', Held);
            'strsubstno text':
                AsText := StrSubstNo(Held);
            'json object add':
                begin
                    Json.Add('a', Echo(Held));
                    Json.WriteTo(AsText);
                end;
            'compare':
                AsText := Format(Held = 'a');
            'error text':
                Error(Held);
            'german text':
                begin
                    GlobalLanguage(1031);
                    AsText := Held;
                end;
            'german argument':
                begin
                    GlobalLanguage(1031);
                    AsText := Help.Take(Held);
                end;
            'german field':
                begin
                    GlobalLanguage(1031);
                    Row.Txt := Held;
                    AsText := Row.Txt;
                end;
            'german array element':
                begin
                    Several[2] := Held;
                    GlobalLanguage(1031);
                    AsText := Several[2];
                end;
            'australian text':
                begin
                    GlobalLanguage(3081);
                    AsText := Held;
                end;
            'swedish text':
                begin
                    GlobalLanguage(1053);
                    AsText := Echo(Held);
                end;
            'korean text':
                begin
                    GlobalLanguage(1042);
                    AsText := Echo(Held);
                end;
            'arabic text':
                begin
                    GlobalLanguage(1025);
                    AsText := Echo(Held);
                end;
        end;
    end;

    [TryFunction]
    local procedure TryTake(P: Text)
    begin
    end;

    local procedure ChangeText(var P: Text)
    begin
        P := P + 'x';
    end;

    local procedure Echo(V: Variant): Variant
    begin
        exit(V);
    end;
}

/// Each test ends in an error that shows what its cell gave, so a changed value or error text is a difference.
codeunit 50366 "VTP Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Places: Codeunit "VTP Places";

    [Test]
    procedure VariableIntoField_Integer()
    begin
        Show('variable into field', 3);
    end;

    [Test]
    procedure VariableIntoField_Unassigned()
    begin
        Show('variable into field', Nothing());
    end;

    [Test]
    procedure VariableIntoCode_Integer()
    begin
        Show('variable into code', 3);
    end;

    [Test]
    procedure VariableIntoCode_Unassigned()
    begin
        Show('variable into code', Nothing());
    end;

    [Test]
    procedure VariableIntoVariable_Integer()
    begin
        Show('variable into variable', 3);
    end;

    [Test]
    procedure VariableIntoVariable_Duration()
    begin
        Show('variable into variable', ADuration());
    end;

    [Test]
    procedure VariableIntoVariable_RecordId()
    begin
        Show('variable into variable', ARecordId());
    end;

    [Test]
    procedure VariableIntoVariable_Unassigned()
    begin
        Show('variable into variable', Nothing());
    end;

    [Test]
    procedure VariableIntoVariable_Record()
    begin
        Show('variable into variable', ARecord());
    end;

    [Test]
    procedure VariableIntoVariable_TransactionType()
    begin
        Show('variable into variable', TransactionType::Update);
    end;

    [Test]
    procedure ArrayElementIntoText_Integer()
    begin
        Show('array element into text', 3);
    end;

    [Test]
    procedure ArrayElementIntoText_Duration()
    begin
        Show('array element into text', ADuration());
    end;

    [Test]
    procedure ArrayElementIntoText_RecordId()
    begin
        Show('array element into text', ARecordId());
    end;

    [Test]
    procedure ArrayElementIntoText_Unassigned()
    begin
        Show('array element into text', Nothing());
    end;

    [Test]
    procedure ArrayElementIntoText_Record()
    begin
        Show('array element into text', ARecord());
    end;

    [Test]
    procedure ArrayElementIntoText_TransactionType()
    begin
        Show('array element into text', TransactionType::Update);
    end;

    [Test]
    procedure FunctionResultIntoField_Integer()
    begin
        Show('function result into field', 3);
    end;

    [Test]
    procedure FunctionResultIntoField_Duration()
    begin
        Show('function result into field', ADuration());
    end;

    [Test]
    procedure FunctionResultIntoField_RecordId()
    begin
        Show('function result into field', ARecordId());
    end;

    [Test]
    procedure FunctionResultIntoField_Unassigned()
    begin
        Show('function result into field', Nothing());
    end;

    [Test]
    procedure FunctionResultIntoField_Record()
    begin
        Show('function result into field', ARecord());
    end;

    [Test]
    procedure FunctionResultIntoField_TransactionType()
    begin
        Show('function result into field', TransactionType::Update);
    end;

    [Test]
    procedure InterfaceArgument_Integer()
    begin
        Show('interface argument', 3);
    end;

    [Test]
    procedure InterfaceArgument_Duration()
    begin
        Show('interface argument', ADuration());
    end;

    [Test]
    procedure InterfaceArgument_RecordId()
    begin
        Show('interface argument', ARecordId());
    end;

    [Test]
    procedure InterfaceArgument_Unassigned()
    begin
        Show('interface argument', Nothing());
    end;

    [Test]
    procedure InterfaceArgument_Record()
    begin
        Show('interface argument', ARecord());
    end;

    [Test]
    procedure InterfaceArgument_TransactionType()
    begin
        Show('interface argument', TransactionType::Update);
    end;

    [Test]
    procedure EventArgument_Integer()
    begin
        Show('event argument', 3);
    end;

    [Test]
    procedure EventArgument_Duration()
    begin
        Show('event argument', ADuration());
    end;

    [Test]
    procedure EventArgument_RecordId()
    begin
        Show('event argument', ARecordId());
    end;

    [Test]
    procedure EventArgument_Unassigned()
    begin
        Show('event argument', Nothing());
    end;

    [Test]
    procedure EventArgument_Record()
    begin
        Show('event argument', ARecord());
    end;

    [Test]
    procedure EventArgument_TransactionType()
    begin
        Show('event argument', TransactionType::Update);
    end;

    [Test]
    procedure TryArgument_Integer()
    begin
        Show('try argument', 3);
    end;

    [Test]
    procedure TryArgument_Duration()
    begin
        Show('try argument', ADuration());
    end;

    [Test]
    procedure TryArgument_RecordId()
    begin
        Show('try argument', ARecordId());
    end;

    [Test]
    procedure TryArgument_Unassigned()
    begin
        Show('try argument', Nothing());
    end;

    [Test]
    procedure TryArgument_Record()
    begin
        Show('try argument', ARecord());
    end;

    [Test]
    procedure TryArgument_TransactionType()
    begin
        Show('try argument', TransactionType::Update);
    end;

    [Test]
    procedure ListAdd_Integer()
    begin
        Show('list add', 3);
    end;

    [Test]
    procedure ListAdd_Unassigned()
    begin
        Show('list add', Nothing());
    end;

    [Test]
    procedure DictionaryKey_Integer()
    begin
        Show('dictionary key', 3);
    end;

    [Test]
    procedure DictionaryKey_Unassigned()
    begin
        Show('dictionary key', Nothing());
    end;

    [Test]
    procedure Conditional_Integer()
    begin
        Show('conditional', 3);
    end;

    [Test]
    procedure Conditional_Duration()
    begin
        Show('conditional', ADuration());
    end;

    [Test]
    procedure Conditional_RecordId()
    begin
        Show('conditional', ARecordId());
    end;

    [Test]
    procedure Conditional_Unassigned()
    begin
        Show('conditional', Nothing());
    end;

    [Test]
    procedure Conditional_Record()
    begin
        Show('conditional', ARecord());
    end;

    [Test]
    procedure Conditional_TransactionType()
    begin
        Show('conditional', TransactionType::Update);
    end;

    [Test]
    procedure TextBuilderAppend_Integer()
    begin
        Show('text builder append', 3);
    end;

    [Test]
    procedure ConditionalFieldRefFirst_Integer()
    begin
        Show('conditional field ref first', 3);
    end;

    [Test]
    procedure ConditionalFieldRefFirst_Duration()
    begin
        Show('conditional field ref first', ADuration());
    end;

    [Test]
    procedure ConditionalFieldRefSecond_Integer()
    begin
        Show('conditional field ref second', 3);
    end;

    [Test]
    procedure ConditionalFieldRefSecond_Duration()
    begin
        Show('conditional field ref second', ADuration());
    end;

    [Test]
    procedure ConditionalOtherType_Integer()
    begin
        Show('conditional other type', 3);
    end;

    [Test]
    procedure ConditionalOtherType_Duration()
    begin
        Show('conditional other type', ADuration());
    end;

    [Test]
    procedure Validate_Integer()
    begin
        Show('validate', 3);
    end;

    [Test]
    procedure Validate_Duration()
    begin
        Show('validate', ADuration());
    end;

    [Test]
    procedure FieldRefValue_Integer()
    begin
        Show('field ref value', 3);
    end;

    [Test]
    procedure FieldRefValue_Duration()
    begin
        Show('field ref value', ADuration());
    end;

    [Test]
    procedure SetRange_Integer()
    begin
        Show('set range', 3);
    end;

    [Test]
    procedure SetFilter_Integer()
    begin
        Show('set filter', 3);
    end;

    [Test]
    procedure Get_Integer()
    begin
        Show('get', 3);
    end;

    [Test]
    procedure ListAddRange_Integer()
    begin
        Show('list add range', 3);
    end;

    [Test]
    procedure CodeListAdd_Integer()
    begin
        Show('code list add', 3);
    end;

    [Test]
    procedure CodeListContains_Integer()
    begin
        Show('code list contains', 3);
    end;

    [Test]
    procedure CodeDictionaryKey_Integer()
    begin
        Show('code dictionary key', 3);
    end;

    [Test]
    procedure DictionaryGet_Integer()
    begin
        Show('dictionary get', 3);
    end;

    [Test]
    procedure DictionaryRemove_Integer()
    begin
        Show('dictionary remove', 3);
    end;

    [Test]
    procedure Strsubstno_Integer()
    begin
        Show('strsubstno', 3);
    end;

    [Test]
    procedure Strsubstno_Duration()
    begin
        Show('strsubstno', ADuration());
    end;

    [Test]
    procedure JsonObjectAdd_Integer()
    begin
        Show('json object add', 3);
    end;

    [Test]
    procedure JsonObjectAdd_Duration()
    begin
        Show('json object add', ADuration());
    end;

    [Test]
    procedure GermanText_Integer()
    begin
        Show('german text', 3);
    end;

    [Test]
    procedure GermanText_Duration()
    begin
        Show('german text', ADuration());
    end;

    [Test]
    procedure GermanArgument_Integer()
    begin
        Show('german argument', 3);
    end;

    [Test]
    procedure GermanArgument_Duration()
    begin
        Show('german argument', ADuration());
    end;

    [Test]
    procedure GermanField_Integer()
    begin
        Show('german field', 3);
    end;

    [Test]
    procedure GermanArrayElement_Integer()
    begin
        Show('german array element', 3);
    end;

    [Test]
    procedure GermanArrayElement_Duration()
    begin
        Show('german array element', ADuration());
    end;

    [Test]
    procedure AustralianText_Integer()
    begin
        Show('australian text', 3);
    end;

    [Test]
    procedure AustralianText_Duration()
    begin
        Show('australian text', ADuration());
    end;

    [Test]
    procedure SwedishText_Integer()
    begin
        Show('swedish text', 3);
    end;

    [Test]
    procedure SwedishText_Duration()
    begin
        Show('swedish text', ADuration());
    end;

    [Test]
    procedure KoreanText_Integer()
    begin
        Show('korean text', 3);
    end;

    [Test]
    procedure KoreanText_Duration()
    begin
        Show('korean text', ADuration());
    end;

    [Test]
    procedure ArabicText_Integer()
    begin
        Show('arabic text', 3);
    end;

    [Test]
    procedure ArabicText_Duration()
    begin
        Show('arabic text', ADuration());
    end;

    [Test]
    procedure VariableIntoVariable_RecordRef()
    begin
        Show('variable into variable', ARecordRef());
    end;

    [Test]
    procedure GermanText_RecordRef()
    begin
        Show('german text', ARecordRef());
    end;

    [Test]
    procedure GermanArgument_RecordRef()
    begin
        Show('german argument', ARecordRef());
    end;

    [Test]
    procedure GermanArrayElement_RecordRef()
    begin
        Show('german array element', ARecordRef());
    end;

    [Test]
    procedure AustralianText_RecordRef()
    begin
        Show('australian text', ARecordRef());
    end;

    [Test]
    procedure VariableIntoField_Duration()
    begin
        Show('variable into field', ADuration());
    end;

    [Test]
    procedure VariableIntoField_RecordId()
    begin
        Show('variable into field', ARecordId());
    end;

    [Test]
    procedure VariableIntoField_DateFormula()
    begin
        Show('variable into field', AFormula());
    end;

    [Test]
    procedure VariableIntoField_Record()
    begin
        Show('variable into field', ARecord());
    end;

    [Test]
    procedure VariableIntoField_TransactionType()
    begin
        Show('variable into field', TransactionType::Update);
    end;

    [Test]
    procedure VariableIntoCode_Duration()
    begin
        Show('variable into code', ADuration());
    end;

    [Test]
    procedure VariableIntoCode_RecordId()
    begin
        Show('variable into code', ARecordId());
    end;

    [Test]
    procedure VariableIntoCode_DateFormula()
    begin
        Show('variable into code', AFormula());
    end;

    [Test]
    procedure VariableIntoCode_Record()
    begin
        Show('variable into code', ARecord());
    end;

    [Test]
    procedure VariableIntoCode_TransactionType()
    begin
        Show('variable into code', TransactionType::Update);
    end;

    [Test]
    procedure VariableIntoVariable_DateFormula()
    begin
        Show('variable into variable', AFormula());
    end;

    [Test]
    procedure ArrayElementIntoText_DateFormula()
    begin
        Show('array element into text', AFormula());
    end;

    [Test]
    procedure FunctionResultIntoField_DateFormula()
    begin
        Show('function result into field', AFormula());
    end;

    [Test]
    procedure InterfaceArgument_DateFormula()
    begin
        Show('interface argument', AFormula());
    end;

    [Test]
    procedure EventArgument_DateFormula()
    begin
        Show('event argument', AFormula());
    end;

    [Test]
    procedure TryArgument_DateFormula()
    begin
        Show('try argument', AFormula());
    end;

    [Test]
    procedure ListAdd_Duration()
    begin
        Show('list add', ADuration());
    end;

    [Test]
    procedure ListAdd_RecordId()
    begin
        Show('list add', ARecordId());
    end;

    [Test]
    procedure ListAdd_DateFormula()
    begin
        Show('list add', AFormula());
    end;

    [Test]
    procedure ListAdd_Record()
    begin
        Show('list add', ARecord());
    end;

    [Test]
    procedure ListAdd_TransactionType()
    begin
        Show('list add', TransactionType::Update);
    end;

    [Test]
    procedure DictionaryKey_Duration()
    begin
        Show('dictionary key', ADuration());
    end;

    [Test]
    procedure DictionaryKey_RecordId()
    begin
        Show('dictionary key', ARecordId());
    end;

    [Test]
    procedure DictionaryKey_DateFormula()
    begin
        Show('dictionary key', AFormula());
    end;

    [Test]
    procedure DictionaryKey_Record()
    begin
        Show('dictionary key', ARecord());
    end;

    [Test]
    procedure DictionaryKey_TransactionType()
    begin
        Show('dictionary key', TransactionType::Update);
    end;

    [Test]
    procedure Conditional_DateFormula()
    begin
        Show('conditional', AFormula());
    end;

    [Test]
    procedure Strlen_Integer()
    begin
        Show('strlen', 3);
    end;

    [Test]
    procedure Strlen_Duration()
    begin
        Show('strlen', ADuration());
    end;

    [Test]
    procedure Strlen_RecordId()
    begin
        Show('strlen', ARecordId());
    end;

    [Test]
    procedure Strlen_DateFormula()
    begin
        Show('strlen', AFormula());
    end;

    [Test]
    procedure Strlen_Unassigned()
    begin
        Show('strlen', Nothing());
    end;

    [Test]
    procedure Strlen_Record()
    begin
        Show('strlen', ARecord());
    end;

    [Test]
    procedure Strlen_TransactionType()
    begin
        Show('strlen', TransactionType::Update);
    end;

    [Test]
    procedure TextBuilderAppend_Duration()
    begin
        Show('text builder append', ADuration());
    end;

    [Test]
    procedure TextBuilderAppend_RecordId()
    begin
        Show('text builder append', ARecordId());
    end;

    [Test]
    procedure TextBuilderAppend_DateFormula()
    begin
        Show('text builder append', AFormula());
    end;

    [Test]
    procedure TextBuilderAppend_Unassigned()
    begin
        Show('text builder append', Nothing());
    end;

    [Test]
    procedure TextBuilderAppend_Record()
    begin
        Show('text builder append', ARecord());
    end;

    [Test]
    procedure TextBuilderAppend_TransactionType()
    begin
        Show('text builder append', TransactionType::Update);
    end;

    [Test]
    procedure GermanField_Duration()
    begin
        Show('german field', ADuration());
    end;

    [Test]
    procedure ListAdd_RecordRef()
    begin
        Show('list add', ARecordRef());
    end;

    [Test]
    procedure Strlen_RecordRef()
    begin
        Show('strlen', ARecordRef());
    end;

    [Test]
    procedure GermanField_RecordRef()
    begin
        Show('german field', ARecordRef());
    end;

    [Test]
    procedure VarArgument_Integer()
    begin
        Show('var argument', 3);
    end;

    [Test]
    procedure VarArgument_Duration()
    begin
        Show('var argument', ADuration());
    end;

    [Test]
    procedure SetRange_Duration()
    begin
        Show('set range', ADuration());
    end;

    [Test]
    procedure SetFilter_Duration()
    begin
        Show('set filter', ADuration());
    end;

    [Test]
    procedure Get_Duration()
    begin
        Show('get', ADuration());
    end;

    [Test]
    procedure ListAddRange_Duration()
    begin
        Show('list add range', ADuration());
    end;

    [Test]
    procedure CodeListAdd_Duration()
    begin
        Show('code list add', ADuration());
    end;

    [Test]
    procedure CodeListContains_Duration()
    begin
        Show('code list contains', ADuration());
    end;

    [Test]
    procedure CodeDictionaryKey_Duration()
    begin
        Show('code dictionary key', ADuration());
    end;

    [Test]
    procedure DictionaryGet_Duration()
    begin
        Show('dictionary get', ADuration());
    end;

    [Test]
    procedure DictionaryRemove_Duration()
    begin
        Show('dictionary remove', ADuration());
    end;

    [Test]
    procedure TextBuilderAppendLine_Integer()
    begin
        Show('text builder append line', 3);
    end;

    [Test]
    procedure TextBuilderAppendLine_Duration()
    begin
        Show('text builder append line', ADuration());
    end;

    [Test]
    procedure TextBuilderInsert_Integer()
    begin
        Show('text builder insert', 3);
    end;

    [Test]
    procedure TextBuilderInsert_Duration()
    begin
        Show('text builder insert', ADuration());
    end;

    [Test]
    procedure TextBuilderAppendResult_Integer()
    begin
        Show('text builder append result', 3);
    end;

    [Test]
    procedure TextBuilderAppendResult_Duration()
    begin
        Show('text builder append result', ADuration());
    end;

    [Test]
    procedure TextBuilderAppendElement_Integer()
    begin
        Show('text builder append element', 3);
    end;

    [Test]
    procedure TextBuilderAppendElement_Duration()
    begin
        Show('text builder append element', ADuration());
    end;

    [Test]
    procedure StrlenOfResult_Integer()
    begin
        Show('strlen of result', 3);
    end;

    [Test]
    procedure StrlenOfResult_Duration()
    begin
        Show('strlen of result', ADuration());
    end;

    [Test]
    procedure Lowercase_Integer()
    begin
        Show('lowercase', 3);
    end;

    [Test]
    procedure Lowercase_Duration()
    begin
        Show('lowercase', ADuration());
    end;

    [Test]
    procedure StrposSecond_Integer()
    begin
        Show('strpos second', 3);
    end;

    [Test]
    procedure StrposSecond_Duration()
    begin
        Show('strpos second', ADuration());
    end;

    [Test]
    procedure Delchr_Integer()
    begin
        Show('delchr', 3);
    end;

    [Test]
    procedure Delchr_Duration()
    begin
        Show('delchr', ADuration());
    end;

    [Test]
    procedure StrsubstnoText_Integer()
    begin
        Show('strsubstno text', 3);
    end;

    [Test]
    procedure StrsubstnoText_Duration()
    begin
        Show('strsubstno text', ADuration());
    end;

    [Test]
    procedure Compare_Integer()
    begin
        Show('compare', 3);
    end;

    [Test]
    procedure Compare_Duration()
    begin
        Show('compare', ADuration());
    end;

    [Test]
    procedure ErrorText_Integer()
    begin
        Show('error text', 3);
    end;

    [Test]
    procedure ErrorText_Duration()
    begin
        Show('error text', ADuration());
    end;

    local procedure Show(Place: Text; V: Variant)
    var
        Result: Text;
        Raised: Boolean;
    begin
        Raised := not Places.Put(Place, V, Result);
        GlobalLanguage(1033);
        if Raised then
            Result := GetLastErrorCode() + ': ' + GetLastErrorText();
        Error('%1', Result);
    end;

    local procedure ADuration() D: Duration
    begin
        D := 65;
    end;

    local procedure ARecordId(): RecordId
    var
        Row: Record "VTP Row";
    begin
        Row.Id := 7;
        exit(Row.RecordId());
    end;

    local procedure ARecord() Row: Record "VTP Row"
    begin
        Row.Id := 7;
    end;

    local procedure ARecordRef() FromRecord: RecordRef
    begin
        FromRecord.Open(Database::"VTP Row");
    end;

    local procedure AFormula() Formula: DateFormula
    begin
        Evaluate(Formula, '<1D>');
    end;

    local procedure Nothing() Empty: Variant
    begin
    end;
}
