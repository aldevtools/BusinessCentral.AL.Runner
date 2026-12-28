codeunit 50111 "NB Kept Tests"
{
    // The shapes that answer as on main, first in the app: a test after a refused one is flagged.
    Subtype = Test;

    var
        Shape: Codeunit "NB Shape";

    [Test]
    procedure PreserveWhiteSpace_BlankTime()
    begin
        Shape.Check(Shape.Import(50132, '<Root><Row><Id>1</Id><Pln></Pln></Row></Root>', '', 0), 'Pln , ## 1//0///; ');
    end;

    [Test]
    procedure BlankTime_AttributeBelow()
    begin
        Shape.Check(Shape.Import(50133, '<Root><Row><Id>1</Id><Pln Unit="u"></Pln></Row></Root>', '', 0), 'Pln , ## 1//0///; ');
    end;

    [Test]
    procedure TextElementBreak_PlainFieldTrigger_ThenField()
    begin
        Shape.Check(Shape.Import(50134, '<Root><Row><Id>1</Id><Head>h</Head><Own>o</Own><Cnt>3</Cnt></Row></Root>', '', 0), 'A.Own o, ## 1//0///o; ');
    end;

    [Test]
    procedure BlankAttribute_PlainInteger()
    begin
        Shape.Check(Shape.Import(50135, '<Root><Row Cnt=""><Id>1</Id></Row></Root>', '', 0), 'A.Cnt 0, ## 1//0///; ');
    end;

    [Test]
    procedure Break_AttributeBelowField()
    begin
        Shape.Check(Shape.Import(50136, '<Root><Row><Id>1</Id><Own Unit="u">o</Own><Cnt>3</Cnt></Row></Root>', '', 0), 'A.Own o, A.Unit, A.Cnt 3, ## 1//0///o; ');
    end;

    [Test]
    procedure Break_ThenTextElement()
    begin
        Shape.Check(Shape.Import(50137, '<Root><Row><Id>1</Id><Own>o</Own><Tail>t</Tail></Row></Root>', '', 0), 'A.Own o, A.Tail, ## 1//0///o; ');
    end;

    [Test]
    procedure Break_OuterFieldInNestedRow_ThenField()
    begin
        Shape.Check(Shape.Import(50147, '<Root><Row><Id>1</Id><Inner><Code>I1</Code><Own>o</Own><Cnt>3</Cnt></Inner></Row></Root>', '', 0), 'A.Own o, ## 1//0///o; I1');
    end;

    [Test]
    procedure VariableText_BlankTime()
    begin
        Shape.Check(Shape.Import(50129, '"1",""', '', 0), 'Pln , ## 1//0///; ');
    end;

    [Test]
    procedure VariableText_TimeOfOneSpace()
    begin
        Shape.Check(Shape.Import(50129, '"1"," "', '', 0), 'Pln , ## 1//0///; ');
    end;

    [Test]
    procedure FixedText_BlankTime()
    begin
        Shape.Check(Shape.Import(50130, '1         ', '', 0), 'Pln , ## 1//0///; ');
    end;

    [Test]
    procedure Wrapped_BlankTime()
    begin
        Shape.Check(Shape.Import(50131, '<Root><Row><Id>1</Id><Wrap><Pln></Pln></Wrap></Row></Root>', '', 0), 'Pln , ## 1//0///; ');
    end;

    [Test]
    procedure Wrapped_TimeOfOneSpace()
    begin
        Shape.Check(Shape.Import(50131, '<Root><Row><Id>1</Id><Wrap><Pln> </Pln></Wrap></Row></Root>', '', 0), 'Pln , ## 1//0///; ');
    end;

    [Test]
    procedure Elem_BlankTime_TwoSpaces()
    begin
        Shape.Check(Shape.Import(50110, '<Root><Row><Id>1</Id><Tim>  </Tim></Row></Root>', '', 0), 'A.Id 1, V.Tim , ## 1//0///; ');
    end;

    [Test]
    procedure AttrPlain_Value()
    begin
        Shape.Check(Shape.Import(50112, '<Root><Row Id="1" Txt="a"></Row></Root>', '', 0), 'V.Txt a, ## 1/a/0///own; ');
    end;

    [Test]
    procedure AttrPlain_BlankRelation()
    begin
        Shape.Check(Shape.Import(50112, '<Root><Row Id="1" Rel=""></Row></Root>', '', 0), '## 1//0///; ');
    end;

    [Test]
    procedure NotValidated_BreakInLastField()
    begin
        Shape.Check(Shape.Import(50125, '<Root><Row><Id>1</Id><Txt>a</Txt></Row></Root>', 'Txt', 2), 'A.Txt a, ## 1/a/0///; ');
    end;

    [Test]
    procedure Issue11623_EmptyElement_PlainField()
    begin
        Shape.Check(Shape.Import(50127, '<Root><Row><Id>1</Id><Own></Own></Row></Root>', '', 0), 'A.Own , ## 1//0///; ');
    end;
}

codeunit 50112 "NB Tests"
{
    // One test per shape next to the pinned ones; the values follow corpus tests/al-language/xmlports/import/XpAfterAssignValidatedField.al.
    Subtype = Test;

    var
        Shape: Codeunit "NB Shape";

    [Test]
    procedure Elem_Value()
    begin
        Shape.Check(Shape.Import(50110, '<Root><Row><Id>1</Id><Txt>a</Txt><Num>2</Num></Row></Root>', '', 0), 'A.Id 1, A.Txt a, V.Txt a, A.Num 2, V.Num 2, ## 1/a/2///own; ');
    end;

    [Test]
    procedure Elem_TwoRows()
    begin
        Shape.Check(Shape.Import(50110, '<Root><Row><Id>1</Id><Txt>a</Txt><Num>2</Num></Row><Row><Id>2</Id><Txt>b</Txt></Row></Root>', '', 0), 'A.Id 1, A.Txt a, V.Txt a, A.Num 2, V.Num 2, A.Id 2, A.Txt b, V.Txt b, ## 1/a/2///own; 2/b/0///own; ');
    end;

    [Test]
    procedure Elem_BlankTime()
    begin
        Shape.Check(Shape.Import(50110, '<Root><Row><Id>1</Id><Tim></Tim></Row></Root>', '', 0), 'A.Id 1, V.Tim 00:00:00, ## 1//0/00:00:00//; ');
    end;

    [Test]
    procedure Elem_BlankTime_WhiteSpace()
    begin
        Shape.Check(Shape.Import(50110, '<Root><Row><Id>1</Id><Tim> </Tim></Row></Root>', '', -2), 'A.Id 1, false Imported XML cannot validate with the schema: The ''Tim'' element is invalid - The value '' '' is invalid according to its datatype ''http://www.w3.org/2001/XMLSchema:time'' - The string '' '' is not a valid Time value., ## ');
    end;

    [Test]
    procedure Elem_Skip()
    begin
        Shape.Check(Shape.Import(50110, '<Root><Row><Id>1</Id><Txt>a</Txt><Num>2</Num></Row></Root>', 'Txt', 1), 'A.Id 1, A.Txt a, V.Txt a, A.Num 2, V.Num 2, ## 1/a/2///own; ');
    end;

    [Test]
    procedure Elem_BreakInLastField()
    begin
        Shape.Check(Shape.Import(50110, '<Root><Row><Id>1</Id><Txt>a</Txt><Num>2</Num></Row></Root>', 'Num', 2), 'A.Id 1, A.Txt a, V.Txt a, A.Num 2, V.Num 2, ## 1/a/2///own; ');
    end;

    [Test]
    procedure Attr_Value()
    begin
        Shape.Check(Shape.Import(50111, '<Root><Row Id="1" Txt="a" Num="2"></Row></Root>', '', 0), 'A.Id 1, A.Txt a, V.Txt a, A.Num 2, V.Num 2, ## 1/a/2///own; ');
    end;

    [Test]
    procedure Attr_Blank()
    begin
        Shape.Check(Shape.Import(50111, '<Root><Row Id="1" Txt="" Num="2"></Row></Root>', '', 0), 'A.Id 1, A.Num 2, V.Num 2, ## 1//2///; ');
    end;

    [Test]
    procedure Attr_BreakInLastAttribute_ThenElement()
    begin
        Shape.Check(Shape.Import(50111, '<Root><Row Id="1" Txt="a" Num="2"><Tim>01:02:03</Tim></Row></Root>', 'Num', 2), 'A.Id 1, A.Txt a, V.Txt a, A.Num 2, V.Num 2, V.Tim 01:02:03, ## 1/a/2/01:02:03//own; ');
    end;

    [Test]
    procedure AttrPlain_BlankText()
    begin
        Shape.Check(Shape.Import(50112, '<Root><Row Id="1" Txt=""></Row></Root>', '', 0), '## 1//0///; ');
    end;

    [Test]
    procedure AttrPlain_BlankTime()
    begin
        Shape.Check(Shape.Import(50112, '<Root><Row Id="1" Tim=""></Row></Root>', '', 0), '## 1//0///; ');
    end;

    [Test]
    procedure TempPlain_Value()
    begin
        Shape.Check(Shape.Import(50113, '<Root><Row><Id>1</Id><Txt>a</Txt><Num>2</Num></Row></Root>', '', 0), 'row 1 a , ## ');
    end;

    [Test]
    procedure Legacy_Value()
    begin
        Shape.Check(Shape.Import(50117, '<Root><Row><Id>1</Id><Txt>a</Txt></Row></Root>', '', 0), 'A.Txt a, V.Txt a, ## 1/a/0///own; ');
    end;

    [Test]
    procedure Legacy_BlankTime()
    begin
        Shape.Check(Shape.Import(50117, '<Root><Row><Id>1</Id><Txt>a</Txt><Tim></Tim></Row></Root>', '', 0), 'A.Txt a, V.Txt a, V.Tim , ## 1/a/0///own; ');
    end;

    [Test]
    procedure ExtensionRelation_Value()
    begin
        Shape.Check(Shape.Import(50120, '<Root><Row><Id>1</Id><Rel>R1</Rel></Row></Root>', '', 0), 'A.Rel R1, ## 1//R1; ');
    end;

    [Test]
    procedure ExtensionRelation_Missing()
    begin
        Shape.Check(Shape.Import(50120, '<Root><Row><Id>1</Id><Rel>NO</Rel></Row></Root>', '', -2), 'A.Rel NO, false The field Rel of table NB Base Row contains a value (NO) that cannot be found in the related table (NB Rel)., ## ');
    end;

    [Test]
    procedure Nested_BreakWithoutNested()
    begin
        Shape.Check(Shape.Import(50123, '<Root><Row><Id>1</Id><Txt>a</Txt></Row></Root>', 'Txt', 2), 'A.Txt a, V.Txt a, ## 1/a/0///own; ');
    end;

    [Test]
    procedure Elem_Value_TryFunction()
    begin
        Shape.Check(Shape.Import(50110, '<Root><Row><Id>1</Id><Txt>a</Txt><Num>2</Num></Row></Root>', '', -2), 'A.Id 1, A.Txt a, V.Txt a, A.Num 2, V.Num 2, ## 1/a/2///own; ');
    end;

    [Test]
    procedure Issue11623_EmptyAttribute_PlainField()
    begin
        Shape.Check(Shape.Import(50126, '<Root><Row Own=""><Id>1</Id></Row></Root>', '', 0), '## 1//0///; ');
    end;

    [Test]
    procedure Issue11623_TemporaryElement_FieldValidateYes()
    begin
        Shape.Check(Shape.Import(50128, '<Root><Row Id="1" Rel="MISS"/></Root>', '', 0), 'row MISS, ## ');
    end;

    [Test]
    procedure LastNodeBreak_ThenTextAttributeAfterTheRows()
    begin
        Shape.Check(Shape.Import(50149, '<Root><Row><Id>1</Id><Txt>a</Txt></Row><Foot Note="n"/></Root>', '', 0), 'A.Txt a, V.Txt a, A.Note, ## 1/a/0///own; ');
    end;

    [Test]
    procedure NestedLastNodeBreak_ThenTextElementOfTheNextRow()
    begin
        Shape.Check(Shape.Import(50150, '<Root><Outer><Code>O1</Code><Row><Head>h</Head><Id>1</Id><Txt>a</Txt></Row><Row><Head>i</Head><Id>2</Id><Txt>b</Txt></Row></Outer></Root>', '', 0), 'A.Head, A.Txt a, V.Txt a, A.Head, A.Txt b, V.Txt b, ## 1/a/0///own; 2/b/0///own; ');
    end;

    [Test]
    procedure NestedLastNodeBreak_ThenTextElementOfTheOuterRow()
    begin
        Shape.Check(Shape.Import(50150, '<Root><Outer><Code>O1</Code><Row><Head>h</Head><Id>1</Id><Txt>a</Txt></Row><Tail>t</Tail></Outer></Root>', '', 0), 'A.Head, A.Txt a, V.Txt a, A.Tail, ## 1/a/0///own; ');
    end;

    [Test]
    procedure LastNodeBreak_ThenSecondImportOfTheVariable()
    var
        Docs: List of [Text];
    begin
        // A second Import of a port with a table element reads nothing (`xp_import`), so no mark of the first run reaches a node.
        Docs.Add('<Root><Pre Note="p"/><Row><Id>1</Id><Txt>a</Txt></Row></Root>');
        Docs.Add('<Root><Pre Note="q"/><Row><Id>2</Id><Txt>b</Txt></Row></Root>');
        Shape.Check(Shape.ImportAgain(Docs), 'A.Note, A.Txt a, V.Txt a, ## 1/a; ');
    end;
}

codeunit 50114 "NB Refused Tests"
{
    // The shapes the import refuses, last in the app: a test after a refused one is flagged.
    Subtype = Test;

    var
        Shape: Codeunit "NB Shape";

    [Test]
    procedure Elem_BreakMidRow()
    begin
        Shape.Check(Shape.Import(50110, '<Root><Row><Id>1</Id><Txt>a</Txt><Num>2</Num></Row></Root>', 'Txt', 2), 'refused');
    end;

    [Test]
    procedure ValidatedBreakInAttribute_ThenNestedRow_ThenTextElement()
    begin
        Shape.Check(Shape.Import(50152, '<Root><Row Id="1" Txt="a"><Inner><Code>I1</Code></Inner><Tail>t</Tail></Row></Root>', '', 0), 'refused');
    end;

    [Test]
    procedure Attr_BreakMidAttributes()
    begin
        Shape.Check(Shape.Import(50111, '<Root><Row Id="1" Txt="a" Num="2"></Row></Root>', 'Txt', 2), 'refused');
    end;

    [Test]
    procedure VariableText_Value()
    begin
        Shape.Check(Shape.Import(50114, '"1","a"', '', 0), 'refused');
    end;

    [Test]
    procedure FixedText_Value()
    begin
        Shape.Check(Shape.Import(50115, '1 a    ', '', 0), 'refused');
    end;

    [Test]
    procedure Wrapped_Value()
    begin
        Shape.Check(Shape.Import(50116, '<Root><Row><Id>1</Id><Wrap><Txt>a</Txt></Wrap></Row></Root>', '', 0), 'refused');
    end;

    [Test]
    procedure RecordId_Value()
    begin
        Shape.Check(Shape.Import(50118, '<Root><Row><Id>1</Id><Bin>NB Rel: R1</Bin></Row></Root>', '', 0), 'refused');
    end;

    [Test]
    procedure ExtensionTrigger_Value()
    begin
        Shape.Check(Shape.Import(50119, '<Root><Row><Id>1</Id><Txt>a</Txt></Row></Root>', '', 0), 'refused');
    end;

    [Test]
    procedure TemporaryRecord_Value()
    begin
        Shape.Check(Shape.Import(50121, '<Root><Row><Id>1</Id><Txt>a</Txt></Row></Root>', '', -1), 'refused');
    end;

    [Test]
    procedure OuterField_Value()
    begin
        Shape.Check(Shape.Import(50122, '<Root><Row><Id>1</Id><Inner><Code>I1</Code><Txt>a</Txt></Inner></Row></Root>', '', 0), 'refused');
    end;

    [Test]
    procedure Nested_BreakBefore()
    begin
        Shape.Check(Shape.Import(50123, '<Root><Row><Id>1</Id><Txt>a</Txt><Inner><Code>I1</Code></Inner></Row></Root>', 'Txt', 2), 'refused');
    end;

    [Test]
    procedure TextElementBreak_ThenField()
    begin
        Shape.Check(Shape.Import(50124, '<Root><Row><Id>1</Id><Head>h</Head><Txt>a</Txt></Row></Root>', '', 0), 'refused');
    end;

    [Test]
    procedure NotValidated_BreakMidRow()
    begin
        Shape.Check(Shape.Import(50125, '<Root><Row><Id>1</Id><Txt>a</Txt><Num>2</Num></Row></Root>', 'Txt', 2), 'A.Txt a, V.Num 2, ## 1/a/2///; ');
    end;

    [Test]
    procedure AutoUpdate_ExistingRow_OnValidateSetsOther()
    begin
        Shape.Check(Shape.Import(50138, '<Root><Row><Id>1</Id><Txt>a</Txt></Row><Row><Id>1</Id><Txt>b</Txt></Row></Root>', '', 0), '');
    end;

    [Test]
    procedure AutoUpdate_NewRow()
    begin
        Shape.Check(Shape.Import(50138, '<Root><Row><Id>1</Id><Txt>a</Txt></Row></Root>', '', 0), '');
    end;

    [Test]
    procedure InitSkip_PlainFieldTrigger_ThenValidated()
    begin
        Shape.Check(Shape.Import(50139, '<Root><Row><Id>1</Id><Own>o</Own><Txt>a</Txt></Row></Root>', '', 0), '');
    end;

    [Test]
    procedure Validated_AttributeBelowField()
    begin
        Shape.Check(Shape.Import(50140, '<Root><Row><Id>1</Id><Txt Unit="u">a</Txt></Row></Root>', '', 0), '');
    end;

    [Test]
    procedure ValidatedBreak_ThenTextElement()
    begin
        Shape.Check(Shape.Import(50141, '<Root><Row><Id>1</Id><Txt>a</Txt><Tail>t</Tail></Row></Root>', '', 0), '');
    end;

    [Test]
    procedure ValidatedBreak_ThenTextElementAroundField()
    begin
        Shape.Check(Shape.Import(50142, '<Root><Row><Id>1</Id><Txt>a</Txt><Wrap><Cnt>3</Cnt></Wrap></Row></Root>', '', 0), '');
    end;

    [Test]
    procedure ValidatedBreak_ThenTextElementAroundTable()
    begin
        Shape.Check(Shape.Import(50143, '<Root><Row><Id>1</Id><Txt>a</Txt><Wrap><Inner><Code>I1</Code></Inner></Wrap></Row></Root>', '', 0), '');
    end;

    [Test]
    procedure ValidatedBreak_ThenTextAttribute()
    begin
        Shape.Check(Shape.Import(50144, '<Root><Row Id="1" Txt="a" Tail="t" /></Root>', '', 0), '');
    end;

    [Test]
    procedure InitSkip_UsedBeforeLinkedRows_ThenValidated()
    begin
        Shape.Check(Shape.Import(50145, '<Root><Row><Inner></Inner><Txt>a</Txt></Row></Root>', '', 0), '');
    end;

    [Test]
    procedure TextElementSkip_UsedBeforeLinkedRows_ThenValidated()
    begin
        Shape.Check(Shape.Import(50146, '<Root><Row><Head>h</Head><Inner></Inner><Txt>a</Txt></Row></Root>', '', 0), '');
    end;

    [Test]
    procedure ValidatedBreakInAttribute_ThenTextElement()
    begin
        Shape.Check(Shape.Import(50148, '<Root><Row Id="1" Txt="a"><Tail>t</Tail></Row></Root>', '', 0), '');
    end;
}
