// A text without a unit in the file of the language reads as it does without a file.
codeunit 52100 "TUT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure RecordIdFormat_EnUsUnitOnly_1031()
    var
        R: Record "TUT Enu Only";
    begin
        GlobalLanguage(1031);
        R."No." := 1;
        Same('Enu tab US: 1', Format(R.RecordId(), 0, 1));
    end;

    [Test]
    procedure FieldCaption_NoUnit()
    var
        R: Record "TUT Row";
        Ref: RecordRef;
        A: Text;
        B: Text;
    begin
        Ref.GetTable(R);
        GlobalLanguage(1031);
        A := R.FieldCaption(Plain);
        B := Ref.Field(2).Caption();
        Same('Plain caption|Plain caption', A + '|' + B);
    end;

    [Test]
    procedure FieldCaption_NoUnit_OtherCulture()
    var
        R: Record "TUT Row";
        A: Text;
    begin
        GlobalLanguage(3079);
        A := R.FieldCaption(Plain);
        Same('Plain caption', A);
    end;

    [Test]
    procedure FieldCaption_WithUnit()
    var
        R: Record "TUT Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption("With Unit");
        Same('Mit Einheit', A);
    end;

    [Test]
    procedure TableCaption_NoUnit()
    var
        R: Record "TUT Row";
        Ref: RecordRef;
        A: Text;
    begin
        Ref.GetTable(R);
        GlobalLanguage(1031);
        A := R.TableCaption() + '|' + Ref.Caption();
        Same('TUT Row caption|TUT Row caption', A);
    end;

    [Test]
    procedure TableCaption_WithUnit()
    var
        R: Record "TUT Row Unit";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.TableCaption();
        Same('Zeile mit Einheit', A);
    end;

    [Test]
    procedure TableCaption_ForeignExtension_NoUnit()
    var
        R: Record "TUT Base Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.TableCaption() + '|' + R.FieldCaption(Plain) + '|' + R.FieldCaption(Extra);
        Same('Base row caption|Base plain caption|Extra caption', A);
    end;

    [Test]
    procedure OptionCaption_NoUnit()
    var
        R: Record "TUT Row";
        Ref: RecordRef;
        A: Text;
        Ok: Boolean;
    begin
        GlobalLanguage(1031);
        Ref.GetTable(R);
        Ok := Evaluate(R.Opt, 'Second');
        A := Ref.Field(5).OptionCaption() + '|' + Format(R.Opt) + '|' + Format(Ok, 0, 9);
        Same('First,Second|Second|true', A);
    end;

    [Test]
    procedure VariantOfOptionField_1033_NoUnit()
    var
        R: Record "TUT Row";
        V: Variant;
        A: Text;
    begin
        GlobalLanguage(1033);
        R.Opt := R.Opt::Two;
        V := R.Opt;
        A := Format(V);
        Same('Second', A);
    end;

    [Test]
    procedure Enum_NoUnit()
    var
        E: Enum "TUT Enum";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := Format(E::One) + '|' + Format(E::Two);
        Same('Enum one US|Aufzaehlung zwei', A);
    end;

    [Test]
    procedure Enum_ForeignExtension_NoUnit()
    var
        E: Enum "TUT Base Enum";
        A: Text;
        Ok: Boolean;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(E, 'Added three');
        A := Format(E::One) + '|' + Format(E) + '|' + Format(Ok, 0, 9);
        Same('Base one|Added three|true', A);
    end;

    [Test]
    procedure Enum_ForeignExtension_UnitOfAnotherValue()
    var
        E: Enum "TUT Base Enum Unit";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := Format(E::One);
        Same('Base unit one', A);
    end;

    [Test]
    procedure PageCaption_NoUnit()
    var
        P: TestPage "TUT Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('TUT card caption', A);
    end;

    [Test]
    procedure ControlCaptions_NoUnit()
    var
        P: TestPage "TUT Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Plain.Caption() + '|' + P.Own.Caption() + '|' + P.WithUnit.Caption();
        P.Close();
        Same('Plain caption|Own control caption|Mit Einheit', A);
    end;

    [Test]
    procedure ControlCaptionClass_NoUnit()
    var
        P: TestPage "TUT Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.ClassText.Caption();
        P.Close();
        Same('Class caption', A);
    end;

    [Test]
    procedure TableCaption_EmptyFileExtension_NoUnit()
    var
        R: Record "TUT Empty Base Row";
        Ref: RecordRef;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ref.Open(Database::"TUT Empty Base Row");
        A := R.TableCaption() + '|' + Ref.Caption();
        Same('Empty base row caption|Empty base row caption', A);
    end;

    [Test]
    procedure PageCaption_SetByForeignPageExtension()
    var
        P: TestPage "TUT Own Cap Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('Caption of the page extension', A);
    end;

    [Test]
    procedure PageCaption_TwoPageExtensionCaptions()
    var
        P: TestPage "TUT Two Cap Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('Caption of extension B', A);
    end;

    [Test]
    procedure PageCaption_CurrPageReadOfExtendedPage()
    var
        P: TestPage "TUT Own Cap Card";
        A: Text;
    begin
        GlobalLanguage(1033);
        P.OpenView();
        A := P.Seen.Value();
        P.Close();
        Same('Caption of the page extension', A);
    end;

    [Test]
    procedure PageCaption_ExtendedPageAsPart()
    var
        P: TestPage "TUT Host";
        A: Text;
    begin
        GlobalLanguage(1033);
        P.OpenView();
        A := P.OwnCap.Caption();
        P.Close();
        Same('Caption of the page extension', A);
    end;

    [Test]
    procedure PageCaption_TwoCaptions_1033()
    var
        P: TestPage "TUT Two Cap Card";
        A: Text;
    begin
        GlobalLanguage(1033);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('Caption of extension B', A);
    end;

    [Test]
    procedure PageCaption_CaptionAndNoCaptionExtension()
    var
        P: TestPage "TUT Cap None Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('Cap none ext caption', A);
    end;

    [Test]
    procedure PageCaption_OwnAppExtensionOfUncaptionedPage()
    var
        P: TestPage "TUT Uncap Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('Own app ext caption', A);
    end;

    [Test]
    procedure PageCaption_ExtensionUnit_1033()
    var
        P: TestPage "TUT Unit Cap Card";
        A: Text;
    begin
        GlobalLanguage(1033);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('Unit ext caption US', A);
    end;

    [Test]
    procedure PageCaption_ExtensionUnit_1031()
    var
        P: TestPage "TUT Unit Cap Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('Unit ext caption DE', A);
    end;

    [Test]
    procedure PageCaption_PageUnit_ExtensionNoUnit_1031()
    var
        P: TestPage "TUT Page Unit Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('Page unit caption DE', A);
    end;

    [Test]
    procedure PageCaption_PageUnit_ExtensionNoUnit_1033()
    var
        P: TestPage "TUT Page Unit Card";
        A: Text;
    begin
        GlobalLanguage(1033);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('Ext over page unit', A);
    end;

    [Test]
    procedure TableCaption_TwoExtensions_NoUnit()
    var
        R: Record "TUT Empty Base Row";
        Ref: RecordRef;
    begin
        GlobalLanguage(1031);
        Ref.Open(Database::"TUT Empty Base Row");
        Same('Empty base row caption|Empty base row caption', R.TableCaption() + '|' + Ref.Caption());
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        GlobalLanguage(1033);
        if Expected <> Actual then
            Error('Expected <%1>, actual <%2>', Expected, Actual);
    end;
}

// Reads the runner refuses, on main and on head: in a codeunit of their own, so that no test above runs after one.
codeunit 52101 "TUT Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ExtendedPage_NoUnit()
    var
        P: TestPage "TUT Ext Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Other.Caption() + '|' + P.Added.Caption();
        P.Close();
        Same('Ext other control|Added control', A);
    end;

    [Test]
    procedure ExtendedPage_PageCaption_NoUnit()
    var
        P: TestPage "TUT Ext Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('Ext card caption', A);
    end;

    [Test]
    procedure ControlCaptionClass_FieldWithCaption_NoUnit()
    var
        P: TestPage "TUT Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.ClassOnCaption.Caption();
        P.Close();
        Same('Class on captioned field', A);
    end;

    [Test]
    procedure PageCaption_ForeignPageExtension_OtherLanguage()
    var
        P: TestPage "TUT Own Cap Card";
        A: Text;
    begin
        GlobalLanguage(1043);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('Caption of the page extension', A);
    end;

    [Test]
    procedure FieldCaptionML_NoUnit()
    var
        R: Record "TUT Row";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := R.FieldCaption(ML);
        Same('ML Deutsch', A);
    end;

    [Test]
    procedure ControlOfCaptionMLField_NoUnit()
    var
        P: TestPage "TUT Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.MlField.Caption();
        P.Close();
        Same('ML Deutsch', A);
    end;

    [Test]
    procedure PageCaptionML_NoUnit()
    var
        P: TestPage "TUT Card ML";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('Card ML Deutsch', A);
    end;

    [Test]
    procedure PageCaption_WithUnit()
    var
        P: TestPage "TUT Card Unit";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('Karte mit Einheit', A);
    end;

    [Test]
    procedure ControlCaptionClass_WithUnit()
    var
        P: TestPage "TUT Card Unit";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Own.Caption();
        P.Close();
        Same('Class unit caption', A);
    end;

    [Test]
    procedure ModifyInAnotherCase_NoUnit()
    var
        P: TestPage "TUT Ext Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Own.Caption();
        P.Close();
        Same('Modified control', A);
    end;

    [Test]
    procedure Enum_ForeignExtension_WithUnit()
    var
        E: Enum "TUT Base Enum Unit";
        A: Text;
    begin
        GlobalLanguage(1031);
        A := Format(E::Four);
        Same('Vier mit Einheit', A);
    end;

    [Test]
    procedure VariantOfOptionField_1033_WithUnit()
    var
        R: Record "TUT Row";
        V: Variant;
        A: Text;
    begin
        GlobalLanguage(1033);
        R."Opt Unit" := R."Opt Unit"::Two;
        V := R."Opt Unit";
        A := Format(V);
        // Local BC 28.5 gives the en-US file's unit here (2026-12-25).
        Same('US second', A);
    end;

    [Test]
    procedure TableFilterName_CaptionML_NoUnit()
    var
        R: Record "TUT Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(R.Tf, 'TUT Row: ML Deutsch=X');
        Same('true', Format(Ok, 0, 9));
    end;

    [Test]
    procedure TableFilterName_CaptionML_WithUnit()
    var
        R: Record "TUT Row";
        Ok: Boolean;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(R.Tf, 'TUT Row: ML unit Deutsch=X');
        Same('true', Format(Ok, 0, 9));
    end;

    [Test]
    procedure ErrorText_EnUsUnitOnly_1031()
    var
        R: Record "TUT Enu Only";
    begin
        GlobalLanguage(1031);
        asserterror R.TestField(Fld);
        Same('never read', GetLastErrorText());
    end;

    [Test]
    procedure ErrorText_FieldUnitTableWithout_1031()
    var
        R: Record "TUT Field Unit";
    begin
        GlobalLanguage(1031);
        asserterror R.TestField(Fld);
        Same('never read', GetLastErrorText());
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        GlobalLanguage(1033);
        if Expected <> Actual then
            Error('Expected <%1>, actual <%2>', Expected, Actual);
    end;

    [Test]
    procedure ControlCaptionClass_PageWithoutCaption()
    var
        P: TestPage "TUT No Caption Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.ClassText.Caption();
        P.Close();
        GlobalLanguage(1033);
        if A = '' then
            Error('empty');
    end;

    [Test]
    procedure ControlCaptionClass_OnPart()
    var
        P: TestPage "TUT Host";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Class.ClassText.Caption();
        P.Close();
        GlobalLanguage(1033);
        if A = '' then
            Error('empty');
    end;

    [Test]
    procedure PageCaption_ExtendedPageAsPart_1031()
    var
        P: TestPage "TUT Host";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.OwnCap.Caption();
        P.Close();
        GlobalLanguage(1033);
        if A = '' then
            Error('empty');
    end;

    [Test]
    procedure PageCaption_CloseTextOfOnNextRecord()
    var
        Row: Record "TUT Base Row";
        P: TestPage "TUT Close Card";
        A: Text;
    begin
        GlobalLanguage(1033);
        Row.DeleteAll();
        Row."Entry No." := 1;
        Row.Insert();
        P.OpenEdit();
        asserterror P.Next();
        A := GetLastErrorText();
        Same('Page TUT Close Card - 1 has to close.', A);
    end;
}

// A read al-runner answers differently from BC, on main and on head (issue 11834). In a codeunit of its own, so that no
// refusal before it flags the result.
codeunit 52102 "TUT Known Wrong"
{
    Subtype = Test;

    [Test]
    procedure PageAndTableCaption_EnUsUnit_1033()
    var
        P: TestPage "TUT Enu Card";
        Row: Record "TUT Enu Only";
        A: Text;
    begin
        GlobalLanguage(1033);
        P.OpenView();
        A := P.Caption() + '|' + Row.TableCaption() + '|' + Row.FieldCaption(Fld);
        P.Close();
        // Local BC 28.5: the en-US unit stands under 1033 too (issue 11834).
        Same('Enu page US|Enu tab US|Enu fld US', A);
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        GlobalLanguage(1033);
        if Expected <> Actual then
            Error('Expected <%1>, actual <%2>', Expected, Actual);
    end;
}

// A text with an en-US unit and no de-DE unit, under 1031.
codeunit 52103 "TUT Enu Unit"
{
    Subtype = Test;

    [Test]
    procedure PageCaption_EnUsUnitOnly()
    var
        P: TestPage "TUT Enu Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('Enu page US', A);
    end;

    [Test]
    procedure ControlCaptions_EnUsUnitOnly()
    var
        P: TestPage "TUT Enu Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.OwnCaption.Caption() + '|' + P.SourceCaption.Caption() + '|' + P.ClassText.Caption();
        P.Close();
        Same('Enu ctl US|Enu fld US|Enu class', A);
    end;

    [Test]
    procedure TableAndFieldCaption_EnUsUnitOnly()
    var
        Row: Record "TUT Enu Only";
        Ref: RecordRef;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ref.Open(Database::"TUT Enu Only");
        A := Row.TableCaption() + '|' + Ref.Caption() + '|' + Row.FieldCaption(Fld) + '|' + Ref.Field(2).Caption();
        Same('Enu tab US|Enu tab US|Enu fld US|Enu fld US', A);
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}

// A caption that reads the same with and without the files: a read main serves carries no assumption. In a codeunit of its
// own, so that no refused test before it leaves a mark.
codeunit 52104 "TUT Same Text"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CurrPage_UnitRepeatsSource()
    var
        P: TestPage "TUT Same Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Seen.Value();
        P.Close();
        Same('Same caption', A);
    end;

    [Test]
    procedure ClosedPage_UnitRepeatsSource()
    var
        P: Page "TUT Same Card";
    begin
        GlobalLanguage(1031);
        Same('Same caption', P.Caption());
    end;

    [Test]
    procedure ExtensionRepeatsPageCaption_1033()
    var
        P: TestPage "TUT Same Ext Card";
        A: Text;
    begin
        GlobalLanguage(1033);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('Same ext caption', A);
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}
