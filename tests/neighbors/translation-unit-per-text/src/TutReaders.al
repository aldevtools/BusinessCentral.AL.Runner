// Every reader of a caption with an en-US unit only (E), a de-DE unit only (D) and both (B), under 1031.
enum 52110 "TUT E Enum"
{
    value(0; Ma) { Caption = 'E one'; }
    value(1; Mb) { Caption = 'E two'; }
}

enum 52111 "TUT D Enum"
{
    value(0; Ma) { Caption = 'D one'; }
    value(1; Mb) { Caption = 'D two'; }
}

enum 52112 "TUT B Enum"
{
    value(0; Ma) { Caption = 'B one'; }
    value(1; Mb) { Caption = 'B two'; }
}

// A de-DE unit of `Ma` and an en-US unit of `Mb`.
enum 52113 "TUT M Enum"
{
    value(0; Ma) { Caption = 'M one'; }
    value(1; Mb) { Caption = 'M two'; }
}

// The de-DE file has a unit of `Mb` and, under the extension's name, one of `Added`.
enum 52114 "TUT S Enum"
{
    Extensible = true;

    value(0; Ma) { Caption = 'S one'; }
    value(1; Mb) { Caption = 'S two'; }
}

enumextension 52114 "TUT S Enum Ext" extends "TUT S Enum"
{
    value(52114; Added) { Caption = 'S added'; }
}

// The de-DE file of this app has a unit of another enum extension.
enumextension 52102 "TUT Enu Base Ext" extends "TUT Enu Base Enum"
{
    value(52102; Five) { Caption = 'Added five'; }
}

table 52112 "TUT Reader Row"
{
    Caption = 'Reader tab';
    fields
    {
        field(1; "No."; Integer) { }
        field(2; E; Enum "TUT E Enum") { }
        field(3; B; Enum "TUT B Enum") { }
        field(4; D; Enum "TUT D Enum") { }
    }
    keys { key(PK; "No.") { } }
}

page 52112 "TUT Reader Card"
{
    PageType = Card;
    SourceTable = "TUT Reader Row";
    Caption = 'Reader page';
}

// Reads that main answers, with the same answer and the same marks (main marks the tests `_MainMarks`).
codeunit 52105 "TUT Readers Same"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure FieldCaption_FieldOfOtherExtension_IrregularBodyOfExtension()
    var
        R: Record "TUT Two Ext Row";
    begin
        GlobalLanguage(1031);
        Same('Declared by one', R.FieldCaption(Declared));
    end;

    [Test]
    procedure Evaluate_SameAppExtension_MainMarks()
    var
        E: Enum "TUT S Enum";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(E, 'S added');
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, 'S added DE');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('true52114|false52114|', A);
    end;

    [Test]
    procedure Evaluate_UnitOfSiblingCulture_MainMarks()
    var
        E: Enum "TUT Own Sibling Enum";
        Ok: Boolean;
    begin
        GlobalLanguage(1031);
        E := E::Mb;
        Ok := Evaluate(E, 'Sibling one');
        Same('true0', Format(Ok, 0, 9) + Format(E.AsInteger()));
    end;

    [Test]
    procedure Enum_OwnFile_Unit_ExtensionFileWithIrregularBody()
    var
        E: Enum "TUT Own Base Enum";
    begin
        GlobalLanguage(1031);
        Same('Own base two DE', Format(E::Two));
    end;

    [Test]
    procedure Evaluate_DeDeCaption_OtherValueEnUs()
    var
        E: Enum "TUT M Enum";
        Ok: Boolean;
    begin
        GlobalLanguage(1031);
        E := E::Mb;
        Ok := Evaluate(E, 'M one DE');
        Same('true0', Format(Ok, 0, 9) + Format(E.AsInteger()));
    end;

    [Test]
    procedure Evaluate_OrdinalOfNoValue_EnUsUnitOnly()
    var
        E: Enum "TUT E Enum";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(E, '11');
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, '+5');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('true11|true5|', A);
    end;

    [Test]
    procedure Evaluate_MemberNameAndValueOrdinal_EnUsUnitOnly()
    var
        E: Enum "TUT E Enum";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(E, 'mb');
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, 'Ma');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, '+1');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('true1|true0|true1|', A);
    end;

    [Test]
    procedure Evaluate_MemberNameAndValueOrdinal_DeDeUnitOnly()
    var
        E: Enum "TUT D Enum";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(E, 'mb');
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, 'Ma');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, '+1');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('true1|true0|true1|', A);
    end;

    [Test]
    procedure Evaluate_MemberNameAndValueOrdinal_BothUnits()
    var
        E: Enum "TUT B Enum";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(E, 'mb');
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, 'Ma');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, '+1');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('true1|true0|true1|', A);
    end;

    [Test]
    procedure Evaluate_Captions_BothUnits()
    var
        E: Enum "TUT B Enum";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        E := E::Mb;
        Ok := Evaluate(E, 'B one');
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, 'B one US');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, 'B one DE');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, 'B two');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('false1|false1|true0|true1|', A);
    end;

    [Test]
    procedure Evaluate_Statement_RejectedText_EnUsUnitOnly()
    var
        E: Enum "TUT E Enum";
        A: Text;
    begin
        GlobalLanguage(1031);
        asserterror Evaluate(E, 'nonsense');
        A := Format(StrPos(GetLastErrorText(), 'nonsense') > 0, 0, 9);
        Same('true', A);
    end;

    [Test]
    procedure Evaluate_BlankText_EnUsUnitOnly()
    var
        E: Enum "TUT E Enum";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(E, '');
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('false0|', A);
    end;

    [Test]
    procedure Evaluate_OrdinalOfNoValue_EnUsUnitOnly_Statement()
    var
        E: Enum "TUT E Enum";
    begin
        GlobalLanguage(1031);
        Evaluate(E, '11');
        Same('11', Format(E.AsInteger()));
    end;

    [Test]
    procedure Evaluate_OrdinalOfNoValue_EnUsUnitOnly_Field()
    var
        R: Record "TUT Reader Row";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(R.E, '11');
        A := Format(Ok, 0, 9) + Format(R.E.AsInteger()) + '|';
        Same('true11|', A);
    end;

    [Test]
    procedure Enum_EnUsFileOfBase_ExtensionFileWithoutEnumUnit()
    var
        E: Enum "TUT Enu Base Enum 2";
    begin
        GlobalLanguage(1031);
        Same('Enu base two', Format(E::One));
    end;

    [Test]
    procedure FieldCaption_ExtensionFileWithIrregularBody_NoUnit()
    var
        R: Record "TUT Empty Base Row";
    begin
        GlobalLanguage(1031);
        Same('Empty base plain', R.FieldCaption(Plain));
    end;

    [Test]
    procedure Evaluate_OrdinalOfNoValue_BothUnits_1033()
    var
        E: Enum "TUT B Enum";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1033);
        Ok := Evaluate(E, '11');
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('true11|', A);
    end;

    [Test]
    procedure FieldCaption_ExtensionFileWithIrregularBody_ModifiedCaption()
    var
        R: Record "TUT Empty Base Row";
    begin
        GlobalLanguage(1031);
        Same('Empty ext changed', R.FieldCaption(Changed));
    end;

    [Test]
    procedure Enum_AddedValue_ExtensionFileWithIrregularBody_NoUnit()
    var
        E: Enum "TUT Enu Base Enum 2";
    begin
        GlobalLanguage(1031);
        Same('Added six', Format(E::Six));
    end;

    [Test]
    procedure Enum_OwnFile_ExtensionFileWithIrregularBody_NoUnit()
    var
        E: Enum "TUT Own Base Enum";
    begin
        GlobalLanguage(1031);
        Same('Own base one', Format(E::One));
    end;

    [Test]
    procedure FieldCaption_OwnFile_ExtensionFileWithIrregularBody_NoUnit()
    var
        R: Record "TUT Own Base Row";
    begin
        GlobalLanguage(1031);
        Same('Own base plain', R.FieldCaption(Plain));
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}

// Values: a BC 28.5 container (2026-12-25), but for the statement form (a chain: Evaluate answers false) and the test
// `Evaluate_OwnFile_ExtensionFileWithIrregularBody` (its row in differences.tsv names the pin).
codeunit 52107 "TUT Readers"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_OrdinalOfNoValue_DeDeUnitOnly()
    var
        E: Enum "TUT D Enum";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(E, '11');
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, '+5');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('true11|true5|', A);
    end;

    [Test]
    procedure Evaluate_OrdinalOfNoValue_BothUnits()
    var
        E: Enum "TUT B Enum";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(E, '11');
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, '+5');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('true11|true5|', A);
    end;

    [Test]
    procedure Evaluate_Captions_EnUsUnitOnly()
    var
        E: Enum "TUT E Enum";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        E := E::Mb;
        Ok := Evaluate(E, 'E one');
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, 'E one US');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, 'E two');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('false1|true0|true1|', A);
    end;

    [Test]
    procedure Evaluate_Statement_ReplacedSourceCaption_EnUsUnitOnly()
    var
        E: Enum "TUT E Enum";
        A: Text;
    begin
        GlobalLanguage(1031);
        E := E::Mb;
        asserterror Evaluate(E, 'E one');
        A := GetLastErrorCode() + Format(E.AsInteger());
        Same('InvalidOptionString1', A);
    end;

    [Test]
    procedure ClosedPageCaption_EnUsUnitOnly()
    var
        P: Page "TUT Enu Card";
    begin
        GlobalLanguage(1031);
        Same('Enu page US', P.Caption());
    end;

    [Test]
    procedure ClosedPageCaption_BothUnits()
    var
        P: Page "TUT Reader Card";
    begin
        GlobalLanguage(1031);
        Same('Reader page DE', P.Caption());
    end;

    [Test]
    procedure GetEnumValueCaption_EnUsUnitOnly()
    var
        Ref: RecordRef;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ref.Open(Database::"TUT Reader Row");
        A := Ref.Field(2).GetEnumValueCaption(1);
        Same('E one US', A);
    end;

    [Test]
    procedure GetEnumValueCaptionFromOrdinalValue_EnUsUnitOnly()
    var
        Ref: RecordRef;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ref.Open(Database::"TUT Reader Row");
        A := Ref.Field(2).GetEnumValueCaptionFromOrdinalValue(0);
        Same('E one US', A);
    end;

    [Test]
    procedure OptionCaption_EnUsUnitOnly()
    var
        Ref: RecordRef;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ref.Open(Database::"TUT Reader Row");
        A := Ref.Field(2).OptionCaption();
        Same('E one US,E two', A);
    end;

    [Test]
    procedure GetEnumValueCaption_BothUnits()
    var
        Ref: RecordRef;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ref.Open(Database::"TUT Reader Row");
        A := Ref.Field(3).GetEnumValueCaption(1);
        Same('B one DE', A);
    end;

    [Test]
    procedure GetEnumValueCaptionFromOrdinalValue_BothUnits()
    var
        Ref: RecordRef;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ref.Open(Database::"TUT Reader Row");
        A := Ref.Field(3).GetEnumValueCaptionFromOrdinalValue(0);
        Same('B one DE', A);
    end;

    [Test]
    procedure OptionCaption_BothUnits()
    var
        Ref: RecordRef;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ref.Open(Database::"TUT Reader Row");
        A := Ref.Field(3).OptionCaption();
        Same('B one DE,B two', A);
    end;

    [Test]
    procedure RecordIdFormat_BothUnits()
    var
        R: Record "TUT Reader Row";
    begin
        GlobalLanguage(1031);
        R."No." := 1;
        Same('Reader tab US: 1', Format(R.RecordId(), 0, 1));
    end;

    // Main refuses this `Evaluate` for the added value `Six`.
    [Test]
    procedure Evaluate_OwnFile_ExtensionFileWithIrregularBody()
    var
        E: Enum "TUT Own Base Enum";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(E, 'Own base two DE');
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Ok := Evaluate(E, 'Own base one');
        A += Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('true1|true0|', A);
    end;

    [Test]
    procedure Enum_OwnFile_AddedValue_IrregularBodyOfExtension()
    var
        E: Enum "TUT Own Base Enum";
    begin
        GlobalLanguage(1031);
        Same('Own added six', Format(E::Six));
    end;

    [Test]
    procedure FieldCaption_OwnFile_ModifiedCaption_IrregularBodyOfExtension()
    var
        R: Record "TUT Own Base Row";
    begin
        GlobalLanguage(1031);
        Same('Own ext changed', R.FieldCaption(Changed));
    end;

    [Test]
    procedure FieldCaption_AddedField_IrregularBodyOfExtension()
    var
        R: Record "TUT Empty Base Row";
    begin
        GlobalLanguage(1031);
        Same('Empty ext note', R.FieldCaption(Note));
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}

// Reads the runner refuses.
codeunit 52108 "TUT Readers Refused"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Evaluate_OrdinalOfNoValue_DeDeUnit_Statement()
    var
        E: Enum "TUT D Enum";
    begin
        GlobalLanguage(1031);
        Evaluate(E, '11');
        Same('11', Format(E.AsInteger()));
    end;

    [Test]
    procedure Evaluate_OrdinalOfNoValue_DeDeUnit_Format9()
    var
        E: Enum "TUT D Enum";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(E, '11', 9);
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('true11|', A);
    end;

    [Test]
    procedure Evaluate_OrdinalOfNoValue_DeDeUnit_Field()
    var
        R: Record "TUT Reader Row";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(R.D, '11');
        A := Format(Ok, 0, 9) + Format(R.D.AsInteger()) + '|';
        Same('true11|', A);
    end;

    [Test]
    procedure Evaluate_Statement_ReplacedSourceCaption_ErrorText()
    var
        E: Enum "TUT E Enum";
    begin
        GlobalLanguage(1031);
        asserterror Evaluate(E, 'E one');
        Same('never read', GetLastErrorText());
    end;

    [Test]
    procedure Evaluate_Statement_ReplacedSourceCaption_OtherValueDeDe()
    var
        E: Enum "TUT Enum";
    begin
        GlobalLanguage(1031);
        asserterror Evaluate(E, 'Enum one');
        Same('never read', GetLastErrorCode());
    end;

    [Test]
    procedure Enum_EnUsFileOfBase_ExtensionFileWithEnumUnit()
    var
        E: Enum "TUT Enu Base Enum";
    begin
        GlobalLanguage(1031);
        Same('never read', Format(E::One));
    end;

    [Test]
    procedure Evaluate_EnUsFileOfBase_ExtensionFileWithEnumUnit()
    var
        E: Enum "TUT Enu Base Enum";
        Ok: Boolean;
        A: Text;
    begin
        GlobalLanguage(1031);
        Ok := Evaluate(E, 'Enu base one');
        A := Format(Ok, 0, 9) + Format(E.AsInteger()) + '|';
        Same('never read', A);
    end;

    [Test]
    procedure PageCaption_ExtensionFileWithUnreadBody()
    var
        P: TestPage "TUT Unread Ext Card";
        A: Text;
    begin
        GlobalLanguage(1031);
        P.OpenView();
        A := P.Caption();
        P.Close();
        Same('never read', A);
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;
}
