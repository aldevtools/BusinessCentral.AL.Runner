// The shapes next to the ones the corpus measures for SetFilter with a value that is no member of an Enum or Option field
// (al-runner issue 10919). Each test ends in the error text and code, or in `ok` with the filter and the count.

enum 70340 "NM Kind"
{
    Extensible = true;
    value(0; Red) { }
    value(1; Green) { Caption = 'Verde'; }
    value(2; Blue) { }
}

enum 70341 "NM Extended"
{
    Extensible = true;
    value(0; Red) { }
    value(1; Green) { }
}

enumextension 70342 "NM Extension" extends "NM Extended"
{
    value(70342; Extra) { }
}

enum 70343 "NM Gap"
{
    Extensible = true;
    value(0; Red) { }
    value(5; Green) { }
}

enum 70344 "NM Blank"
{
    Extensible = true;
    value(0; " ") { }
    value(1; Green) { }
}

enum 70345 "NM Comma"
{
    Extensible = true;
    value(0; Red) { }
    value(1; Green) { Caption = 'Green, dark'; }
}

enum 70346 "NM Ml"
{
    Extensible = true;
    value(0; Open) { CaptionML = ENU = 'Open cap', NLB = 'Open BE'; }
    value(1; Closed) { CaptionML = ENU = 'Closed cap', NLB = 'Gesloten BE'; }
}

enum 70347 "NM Plain"
{
    Extensible = true;
    value(0; Alpha) { }
    value(1; Beta) { }
}

enum 70348 "NM Odd"
{
    Extensible = true;

    value(0; Red) { Caption = 'Painter''s Red'; }
    value(1; Blue) { }
}

// Translations/*.da-DK.xlf holds a unit for its value Red, for the field UnitField, for the
// OptionCaption of the field UnitOpt and for the table "NM Unit Table".
enum 70349 "NM Unit"
{
    Extensible = true;

    value(0; Red) { }
    value(1; Blue) { }
}

// Translations/*.da-GL.xlf, the file of another Danish culture, holds a unit for its value Red, for the field SiblingField and
// for the OptionCaption of the field SiblingOpt. BothOpt has one in both files.
enum 70350 "NM Sibling"
{
    Extensible = true;

    value(0; Red) { }
    value(1; Blue) { }
}

table 70340 "NM Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Enum "NM Kind") { }
        field(3; Extended; Enum "NM Extended") { }
        field(4; Gap; Enum "NM Gap") { }
        field(5; BlankKind; Enum "NM Blank") { }
        field(6; Comma; Enum "NM Comma") { }
        field(7; Ml; Enum "NM Ml") { }
        field(8; Plain; Enum "NM Plain") { }
        field(9; Opt; Option) { OptionMembers = Alpha,Beta,Gamma; }
        field(10; OptCap; Option) { OptionMembers = S,M; OptionCaption = 'Small,Medium'; }
        field(11; FlowKind; Enum "NM Kind") { FieldClass = FlowFilter; }
        field(12; CaptionField; Enum "NM Kind") { Caption = 'Shown Kind'; }
        field(13; MlField; Enum "NM Kind") { CaptionML = ENU = 'Ml Kind', DAN = 'Ml Slags'; }
        field(14; LookedUp; Enum "NM Kind")
        {
            FieldClass = FlowField;
            CalcFormula = lookup("NM Row".Kind where(Id = field(Id)));
        }
        field(15; Numbered; Option) { OptionMembers = M0,M1,M2; }
        field(16; MlNumbered; Option) { OptionMembers = M0,M1,M2; CaptionML = ENU = 'Ml Numbered', DAN = 'Ml Nummer'; }
        field(17; ModKind; Enum "NM Kind") { }
        field(18; ModOpt; Option) { OptionMembers = Alpha,Beta,Gamma; }
        field(19; ModNumbered; Option) { OptionMembers = M0,M1,M2; }
        field(20; Gapped; Option) { OptionMembers = M0,M2,M3; }
        field(21; Reordered; Option) { OptionMembers = M2,M0,M1; }
        field(22; FromOne; Option) { OptionMembers = M1,M2,M3; }
        field(23; SameCaption; Enum "NM Kind") { Caption = 'SameCaption'; }
        field(24; "Dot. Kind"; Enum "NM Kind") { }
        field(25; OddOpt; Option) { OptionMembers = Alpha,"Be-ta"; }
        field(26; OddKind; Enum "NM Odd") { }
        field(27; UnitField; Enum "NM Kind") { }
        field(28; UnitKind; Enum "NM Unit") { }
        field(29; UnitOpt; Option) { OptionMembers = Alpha,Beta,Gamma; }
        field(30; SiblingOpt; Option) { OptionMembers = Alpha,Beta,Gamma; }
        field(31; BothOpt; Option) { OptionMembers = Alpha,Beta,Gamma; }
        field(32; SiblingField; Enum "NM Kind") { }
        field(33; SiblingKind; Enum "NM Sibling") { }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 70341 "NM Row Ext" extends "NM Row"
{
    fields
    {
        field(70341; ExtKind; Enum "NM Kind") { }
        field(70342; ExtOpt; Option) { OptionMembers = Alpha,Beta,Gamma; }
        field(70343; ExtNumbered; Option) { OptionMembers = M0,M1,M2; }
        modify(ModKind) { Caption = 'Changed Kind'; }
        modify(ModOpt) { Caption = 'Changed Opt'; }
        modify(ModNumbered) { Caption = 'Changed Numbered'; }
    }
}

table 70342 "NM No Caption"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Enum "NM Kind") { }
        field(3; Opt; Option) { OptionMembers = Alpha,Beta,Gamma; }
        field(4; Numbered; Option) { OptionMembers = M0,M1,M2; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 70342 "NM No Caption Ext" extends "NM No Caption"
{
    Caption = 'Extension Caption';
}

table 70343 "NM Own Caption"
{
    DataClassification = SystemMetadata;
    Caption = 'Own Caption';

    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Enum "NM Kind") { }
        field(3; Opt; Option) { OptionMembers = Alpha,Beta,Gamma; }
        field(4; Numbered; Option) { OptionMembers = M0,M1,M2; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

tableextension 70343 "NM Own Caption Ext" extends "NM Own Caption"
{
    Caption = 'Extension Caption';
}

table 70344 "NM Apostrophe"
{
    DataClassification = SystemMetadata;
    Caption = 'Customer''s Row';

    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Enum "NM Kind") { }
        field(3; Opt; Option) { OptionMembers = Alpha,Beta,Gamma; }
        field(4; Numbered; Option) { OptionMembers = M0,M1,M2; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

table 70345 "NM Captioned"
{
    DataClassification = SystemMetadata;
    Caption = 'Shown Table';

    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Enum "NM Kind") { }
        field(3; Opt; Option) { OptionMembers = Alpha,Beta,Gamma; }
        field(4; Numbered; Option) { OptionMembers = M0,M1,M2; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

table 70346 "NM Unit Table"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Kind; Enum "NM Kind") { }
        field(3; Opt; Option) { OptionMembers = Alpha,Beta,Gamma; }
        field(4; Numbered; Option) { OptionMembers = M0,M1,M2; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 70340 "NM Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Verify(Want: Text)
    var
        Got: Text;
    begin
        GlobalLanguage(1033);
        Got := GetLastErrorText() + '|' + GetLastErrorCode();
        if Got <> Want then
            Error('want [%1] got [%2]', Want, Got);
    end;

    local procedure Shown(Got: Text; Want: Text)
    begin
        GlobalLanguage(1033);
        if Got <> Want then
            Error('want [%1] got [%2]', Want, Got);
    end;

    local procedure English(Shown: Text; FieldName: Text; Value: Text; List: Text): Text
    begin
        exit('The filter "' + Shown + '" is not valid for the ' + FieldName + ' field on the NM Row table. ''' + Value + ''' is not an option. The existing options are: ' + List + '|Filter:CSide');
    end;

    local procedure Danish(Shown: Text; FieldName: Text; Value: Text; List: Text): Text
    begin
        exit('Filteret "' + Shown + '" er ikke gyldigt for feltet ' + FieldName + ' i tabellen NM Row. ''' + Value + ''' er ikke en indstilling. De tilgængelige indstillinger er: ' + List + '|Filter:CSide');
    end;

    [Test]
    procedure Record_Word()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'Purple');
        Verify(English('Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Record_StartOfAMember()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'Ver');
        Verify(English('Ver', 'Kind', 'Ver', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Record_Star()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'Ver*');
        Verify(English('Ver*', 'Kind', 'Ver*', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Record_OrMember()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'Red|Purple');
        Verify(English('Red|Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Record_NotEqual()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, '<>Purple');
        Verify(English('<>Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Record_Danish()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(Kind, 'Purple');
        Verify(Danish('Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Record_FlowFilterField()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(FlowKind, 'Purple');
        Verify(English('Purple', 'FlowKind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Option_Danish()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(Opt, 'Delta');
        Verify(Danish('Delta', 'Opt', 'Delta', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Option_DanishNegative()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(Opt, '-1');
        Verify(Danish('-1', 'Opt', '-1', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure FieldRef_Word()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(2);
        asserterror Ref.SetFilter('Purple');
        Verify(English('Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure FieldRef_Star()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(8);
        asserterror Ref.SetFilter('*');
        Verify(English('*', 'Plain', '*', 'Alpha,Beta'));
    end;

    [Test]
    procedure FieldRef_AtMember()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(8);
        asserterror Ref.SetFilter('@Alpha');
        Verify(English('@Alpha', 'Plain', '@Alpha', 'Alpha,Beta'));
    end;

    [Test]
    procedure FieldRef_OptionAtMember()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(9);
        asserterror Ref.SetFilter('@Alpha');
        Verify(English('@Alpha', 'Opt', '@Alpha', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure FieldRef_OptionStar()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(9);
        asserterror Ref.SetFilter('Alpha*');
        Verify(English('Alpha*', 'Opt', 'Alpha*', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Record_TableWithCaption()
    var
        Row: Record "NM Captioned";
    begin
        asserterror Row.SetFilter(Kind, 'Purple');
        Verify(English('Purple', 'Kind', 'Purple', 'Red,Verde,Blue').Replace('NM Row', 'Shown Table'));
    end;

    [Test]
    procedure FieldRef_TableWithCaption()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Captioned");
        Ref := RecRef.Field(3);
        asserterror Ref.SetFilter('*');
        Verify(English('*', 'Opt', '*', 'Alpha,Beta,Gamma').Replace('NM Row', 'Shown Table'));
    end;

    [Test]
    procedure Record_FieldCaptionIsTheName()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(SameCaption, 'Purple');
        Verify(English('Purple', 'SameCaption', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Record_OrCaptionedMember()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'Green|Purple');
        Verify(English('Green|Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_FieldWithCaption()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(CaptionField, 'Purple');
        Verify(English('Purple', 'Shown Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_Range()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'Purple..Red');
        Verify(English('Purple..Red', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_RangeEnd()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'Red..Purple');
        Verify(English('Red..Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_OrFirst()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'Purple|Red');
        Verify(English('Purple|Red', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_OrThree()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'Red|Blue|Purple');
        Verify(English('Red|Blue|Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_OrCaption()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'Verde|Purple');
        Verify(English('Verde|Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_And()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, '<>Red&<>Purple');
        Verify(English('<>Red&<>Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_NotEqualStartOfAMember()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, '<>Gre');
        Verify(English('<>Gre', 'Kind', 'Gre', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_Greater()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, '>Purple');
        Verify(English('>Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_WordWithDigit()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'M9');
        Verify(English('M9', 'Kind', 'M9', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_BlankAround()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, ' Purple ');
        Verify(English(' Purple ', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_Quoted()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, '''Purple''');
        Verify(English('''Purple''', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_EmptyQuotes()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, '''''');
        Verify(English('''''', 'Kind', '', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_StarAlone()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, '*');
        Verify(English('*', 'Kind', '*', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_StarBothEnds()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, '*een*');
        Verify(English('*een*', 'Kind', '*een*', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_Question()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'Re?');
        Verify(English('Re?', 'Kind', 'Re?', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_Placeholder()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, '%1', 'Purple');
        Verify(English('%1', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_German()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1031);
        asserterror Row.SetFilter(Kind, 'Purple');
        Verify(English('Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_DutchBelgiumWithoutCaptionML()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(2067);
        asserterror Row.SetFilter(Kind, 'Purple');
        Verify(English('Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_DanishCaptionML()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(Ml, 'Purple');
        Verify(Danish('Purple', 'Ml', 'Purple', 'Open cap,Closed cap'));
    end;

    [Test]
    procedure Kept_DanishStartOfAMember()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(Kind, 'Gre');
        Verify(Danish('Gre', 'Kind', 'Gre', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_DanishStar()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(Kind, 'Gre*');
        Verify(Danish('Gre*', 'Kind', 'Gre*', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_DanishTwoWords()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(Kind, 'Dark Purple');
        Verify(Danish('Dark Purple', 'Kind', 'Dark Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_DanishFieldWithCaption()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(CaptionField, 'Purple');
        Verify(Danish('Purple', 'Shown Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_FieldWithCaptionML()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(MlField, 'Purple');
        Verify(English('Purple', 'Ml Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_FlowField()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(LookedUp, 'Purple');
        Verify(English('Purple', 'LookedUp', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_FlowFilterStar()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(FlowKind, 'Gre*');
        Verify(English('Gre*', 'FlowKind', 'Gre*', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_FieldOfTableExtension()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(ExtKind, 'Purple');
        Verify(English('Purple', 'ExtKind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_ExtensionOptionDanish()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(ExtOpt, 'Delta');
        Verify(Danish('Delta', 'ExtOpt', 'Delta', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_ExtensionOptionDanishNotEqual()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(ExtOpt, '<>Delta');
        Verify(Danish('<>Delta', 'ExtOpt', 'Delta', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_ExtensionOptionDanishNegative()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(ExtOpt, '-1');
        Verify(Danish('-1', 'ExtOpt', '-1', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_ExtensionOptionLettersThenDigit()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(ExtNumbered, 'M9');
        Verify(English('M9', 'ExtNumbered', 'M9', 'M0,M1,M2'));
    end;

    [Test]
    procedure Kept_OptionLettersThenDigitWithCaptionML()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(MlNumbered, 'M9');
        Verify(English('M9', 'Ml Numbered', 'M9', 'M0,M1,M2'));
    end;

    [Test]
    procedure Kept_ExtensionFieldRefStar()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(70342);
        asserterror Ref.SetFilter('*');
        Verify(English('*', 'ExtOpt', '*', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_ExtensionFieldRefQuestion()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(70342);
        asserterror Ref.SetFilter('?');
        Verify(English('?', 'ExtOpt', '?', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_ExtensionFieldRefMemberStar()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(70342);
        asserterror Ref.SetFilter('Alpha*');
        Verify(English('Alpha*', 'ExtOpt', 'Alpha*', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Same_ExtensionOption()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(ExtOpt, 'Delta');
        Verify(English('Delta', 'ExtOpt', 'Delta', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Same_ExtensionOptionNegative()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(ExtOpt, '-1');
        Verify(English('-1', 'ExtOpt', '-1', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Same_ExtensionFieldRefAtMember()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(70342);
        Ref.SetFilter('@Alpha');
        Shown(Ref.GetFilter(), 'Alpha');
    end;

    [Test]
    procedure Kept_ModifiedCaptionEnum()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(ModKind, 'Purple');
        Verify(English('Purple', 'Changed Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_ModifiedCaptionLettersThenDigit()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(ModNumbered, 'M9');
        Verify(English('M9', 'Changed Numbered', 'M9', 'M0,M1,M2'));
    end;

    [Test]
    procedure Kept_ModifiedCaptionFieldRefStar()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(18);
        asserterror Ref.SetFilter('*');
        Verify(English('*', 'Changed Opt', '*', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Same_ModifiedCaptionOption()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(ModOpt, 'Delta');
        Verify(English('Delta', 'Changed Opt', 'Delta', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_TableCaptionOfExtensionEnum()
    var
        Row: Record "NM No Caption";
    begin
        asserterror Row.SetFilter(Kind, 'Purple');
        Verify(English('Purple', 'Kind', 'Purple', 'Red,Verde,Blue').Replace('NM Row', 'Extension Caption'));
    end;

    [Test]
    procedure Kept_TableCaptionOfExtensionLettersThenDigit()
    var
        Row: Record "NM No Caption";
    begin
        asserterror Row.SetFilter(Numbered, 'M9');
        Verify(English('M9', 'Numbered', 'M9', 'M0,M1,M2').Replace('NM Row', 'Extension Caption'));
    end;

    [Test]
    procedure Kept_TableCaptionOfExtensionFieldRefStar()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM No Caption");
        Ref := RecRef.Field(3);
        asserterror Ref.SetFilter('*');
        Verify(English('*', 'Opt', '*', 'Alpha,Beta,Gamma').Replace('NM Row', 'Extension Caption'));
    end;

    [Test]
    procedure Same_TableCaptionOfExtensionOption()
    var
        Row: Record "NM No Caption";
    begin
        asserterror Row.SetFilter(Opt, 'Delta');
        Verify(English('Delta', 'Opt', 'Delta', 'Alpha,Beta,Gamma').Replace('NM Row', 'Extension Caption'));
    end;

    [Test]
    procedure Kept_TableCaptionOverOwnEnum()
    var
        Row: Record "NM Own Caption";
    begin
        asserterror Row.SetFilter(Kind, 'Purple');
        Verify(English('Purple', 'Kind', 'Purple', 'Red,Verde,Blue').Replace('NM Row', 'Extension Caption'));
    end;

    [Test]
    procedure Kept_TableCaptionOverOwnLettersThenDigit()
    var
        Row: Record "NM Own Caption";
    begin
        asserterror Row.SetFilter(Numbered, 'M9');
        Verify(English('M9', 'Numbered', 'M9', 'M0,M1,M2').Replace('NM Row', 'Extension Caption'));
    end;

    [Test]
    procedure Kept_TableCaptionOverOwnFieldRefStar()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Own Caption");
        Ref := RecRef.Field(3);
        asserterror Ref.SetFilter('*');
        Verify(English('*', 'Opt', '*', 'Alpha,Beta,Gamma').Replace('NM Row', 'Extension Caption'));
    end;

    [Test]
    procedure Same_TableCaptionOverOwnOption()
    var
        Row: Record "NM Own Caption";
    begin
        asserterror Row.SetFilter(Opt, 'Delta');
        Verify(English('Delta', 'Opt', 'Delta', 'Alpha,Beta,Gamma').Replace('NM Row', 'Extension Caption'));
    end;

    [Test]
    procedure Kept_ApostropheEnum()
    var
        Row: Record "NM Apostrophe";
    begin
        asserterror Row.SetFilter(Kind, 'Purple');
        Verify(English('Purple', 'Kind', 'Purple', 'Red,Verde,Blue').Replace('NM Row', 'Customer''s Row'));
    end;

    [Test]
    procedure Kept_ApostropheLettersThenDigit()
    var
        Row: Record "NM Apostrophe";
    begin
        asserterror Row.SetFilter(Numbered, 'M9');
        Verify(English('M9', 'Numbered', 'M9', 'M0,M1,M2').Replace('NM Row', 'Customer''s Row'));
    end;

    [Test]
    procedure Kept_ApostropheFieldRefStar()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Apostrophe");
        Ref := RecRef.Field(3);
        asserterror Ref.SetFilter('*');
        Verify(English('*', 'Opt', '*', 'Alpha,Beta,Gamma').Replace('NM Row', 'Customer''s Row'));
    end;

    [Test]
    procedure Same_ApostropheFieldRefAtMember()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Apostrophe");
        Ref := RecRef.Field(3);
        Ref.SetFilter('@Alpha');
        Shown(Ref.GetFilter(), 'Alpha');
    end;

    [Test]
    procedure Kept_GappedInside()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Gapped, 'M1');
        Verify(English('M1', 'Gapped', 'M1', 'M0,M2,M3'));
    end;

    [Test]
    procedure Kept_GappedBeyond()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Gapped, 'M9');
        Verify(English('M9', 'Gapped', 'M9', 'M0,M2,M3'));
    end;

    [Test]
    procedure Kept_ReorderedBeyond()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Reordered, 'M9');
        Verify(English('M9', 'Reordered', 'M9', 'M2,M0,M1'));
    end;

    [Test]
    procedure Kept_ReorderedNext()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Reordered, 'M3');
        Verify(English('M3', 'Reordered', 'M3', 'M2,M0,M1'));
    end;

    [Test]
    procedure Kept_FromOneInside()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(FromOne, 'M0');
        Verify(English('M0', 'FromOne', 'M0', 'M1,M2,M3'));
    end;

    [Test]
    procedure Kept_FromOneBeyond()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(FromOne, 'M9');
        Verify(English('M9', 'FromOne', 'M9', 'M1,M2,M3'));
    end;

    [Test]
    procedure Kept_NumberedLeadingZero()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Numbered, 'M09');
        Verify(English('M09', 'Numbered', 'M09', 'M0,M1,M2'));
    end;

    [Test]
    procedure Kept_StartInOtherCase()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'ver');
        Verify(English('ver', 'Kind', 'ver', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_StartOfNameOnly()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'Gre');
        Verify(English('Gre', 'Kind', 'Gre', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_StarOfNameOnly()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'Gre*');
        Verify(English('Gre*', 'Kind', 'Gre*', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_StarOfWholeCaption()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'Verde*');
        Verify(English('Verde*', 'Kind', 'Verde*', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_StarOfOtherWord()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Kind, 'Pur*');
        Verify(English('Pur*', 'Kind', 'Pur*', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_FieldNameWithDot()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter("Dot. Kind", 'Purple');
        Verify(English('Purple', 'Dot. Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_EnumCaptionWithApostrophe()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(OddKind, 'Purple');
        Verify(English('Purple', 'OddKind', 'Purple', 'Painter''s Red,Blue'));
    end;

    [Test]
    procedure Kept_FieldRefOptionMemberWithHyphen()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(25);
        asserterror Ref.SetFilter('*');
        Verify(English('*', 'OddOpt', '*', 'Alpha,Be-ta'));
    end;

    [Test]
    procedure Kept_OptionDanishMemberWithHyphen()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(OddOpt, 'Delta');
        Verify(Danish('Delta', 'OddOpt', 'Delta', 'Alpha,Be-ta'));
    end;

    [Test]
    procedure Kept_OptionDanishOrOtherCase()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(Opt, 'alpha|Delta');
        Verify(Danish('alpha|Delta', 'Opt', 'Delta', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_EnumDanishOrCaptionedMember()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(Kind, 'Green|Purple');
        Verify(Danish('Green|Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_DanishUnitOfField()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(UnitField, 'Purple');
        Verify(Danish('Purple', 'UnitField', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_DanishUnitOfValue()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(UnitKind, 'Purple');
        Verify(Danish('Purple', 'UnitKind', 'Purple', 'Red,Blue'));
    end;

    [Test]
    procedure Kept_DanishUnitOfTable()
    var
        Row: Record "NM Unit Table";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(Kind, 'Purple');
        Verify(Danish('Purple', 'Kind', 'Purple', 'Red,Verde,Blue').Replace('NM Row', 'NM Unit Table'));
    end;

    [Test]
    procedure Kept_DanishUnitOfTableOption()
    var
        Row: Record "NM Unit Table";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(Opt, '-1');
        Verify(Danish('-1', 'Opt', '-1', 'Alpha,Beta,Gamma').Replace('NM Row', 'NM Unit Table'));
    end;

    [Test]
    procedure Kept_DanishUnitOfOptionCaption()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(UnitOpt, 'Delta');
        Verify(Danish('Delta', 'UnitOpt', 'Delta', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_DanishUnitOfOptionCaptionNegative()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(UnitOpt, '-1');
        Verify(Danish('-1', 'UnitOpt', '-1', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_OptionLettersThenDigit()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Numbered, 'M9');
        Verify(English('M9', 'Numbered', 'M9', 'M0,M1,M2'));
    end;

    [Test]
    procedure Kept_OptionNextNumber()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Numbered, 'M3');
        Verify(English('M3', 'Numbered', 'M3', 'M0,M1,M2'));
    end;

    [Test]
    procedure Kept_DanishSiblingUnit()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(SiblingOpt, 'Delta');
        Verify(Danish('Delta', 'SiblingOpt', 'Delta', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_DanishSiblingUnitNegative()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(SiblingOpt, '-1');
        Verify(Danish('-1', 'SiblingOpt', '-1', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_DanishUnitInBothFiles()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(BothOpt, 'Delta');
        Verify(Danish('Delta', 'BothOpt', 'Delta', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_DanishUnitInBothFilesNegative()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(BothOpt, '-1');
        Verify(Danish('-1', 'BothOpt', '-1', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_DanishSiblingUnitOfField()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(SiblingField, 'Purple');
        Verify(Danish('Purple', 'SiblingField', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_DanishSiblingUnitOfValue()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(SiblingKind, 'Purple');
        Verify(Danish('Purple', 'SiblingKind', 'Purple', 'Red,Blue'));
    end;

    [Test]
    procedure Kept_PlatformTable()
    var
        Fields: Record Field;
    begin
        GlobalLanguage(1030);
        asserterror Fields.SetFilter(Class, 'Delta');
        Verify(Danish('Delta', 'Class', 'Delta', 'Normal,FlowField,FlowFilter').Replace('NM Row', 'Field'));
    end;

    [Test]
    procedure Kept_ExtendedEnum()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Extended, 'Purple');
        Verify(English('Purple', 'Extended', 'Purple', 'Red,Green,Extra'));
    end;

    [Test]
    procedure Kept_OrdinalGap()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Gap, 'Purple');
        Verify(English('Purple', 'Gap', 'Purple', 'Red,Green'));
    end;

    [Test]
    procedure Kept_BlankMember()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(BlankKind, 'Purple');
        Verify(English('Purple', 'BlankKind', 'Purple', ' ,Green'));
    end;

    [Test]
    procedure Kept_CommaInCaption()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Comma, 'Purple');
        Verify(English('Purple', 'Comma', 'Purple', 'Red,Green, dark'));
    end;

    [Test]
    procedure Kept_Temporary()
    var
        Row: Record "NM Row" temporary;
    begin
        asserterror Row.SetFilter(Kind, 'Purple');
        Verify(English('Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_FilterGroup()
    var
        Row: Record "NM Row";
    begin
        Row.FilterGroup(2);
        asserterror Row.SetFilter(Kind, 'Purple');
        Verify(English('Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_SetView()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetView('WHERE(Kind=FILTER(Purple))');
        Verify('''Purple'' is not an option. The existing options are: Red,Verde,Blue|InvalidFilterExpression:InvalidOptionString');
    end;

    [Test]
    procedure Kept_FieldRefOrMember()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(2);
        asserterror Ref.SetFilter('Red|Purple');
        Verify(English('Red|Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_FieldRefStartOfAMember()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(2);
        asserterror Ref.SetFilter('Gre');
        Verify(English('Gre', 'Kind', 'Gre', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_FieldRefStarOfWord()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(8);
        asserterror Ref.SetFilter('Alp*');
        Verify(English('Alp*', 'Plain', 'Alp*', 'Alpha,Beta'));
    end;

    [Test]
    procedure Kept_FieldRefStarWithCaptions()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(2);
        asserterror Ref.SetFilter('*');
        Verify(English('*', 'Kind', '*', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_FieldRefDanish()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(2);
        GlobalLanguage(1030);
        asserterror Ref.SetFilter('Purple');
        Verify(Danish('Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_FieldRefEmptyQuotes()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(8);
        asserterror Ref.SetFilter('''''');
        Verify(English('''''', 'Plain', '', 'Alpha,Beta'));
    end;

    [Test]
    procedure Kept_FieldRefFilterGroup()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        RecRef.FilterGroup(2);
        Ref := RecRef.Field(2);
        asserterror Ref.SetFilter('Purple');
        Verify(English('Purple', 'Kind', 'Purple', 'Red,Verde,Blue'));
    end;

    [Test]
    procedure Kept_OptionStar()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Opt, '*');
        Verify(English('*', 'Opt', '*', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_OptionLettersThenDigitOnWords()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Opt, 'M9');
        Verify(English('M9', 'Opt', 'M9', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_OptionOtherLettersThenDigit()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Numbered, 'X9');
        Verify(English('X9', 'Numbered', 'X9', 'M0,M1,M2'));
    end;

    [Test]
    procedure Same_OptionLettersOnNumbered()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Numbered, 'Delta');
        Verify(English('Delta', 'Numbered', 'Delta', 'M0,M1,M2'));
    end;

    [Test]
    procedure Kept_OptionDanishLettersThenDigit()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(Numbered, 'M9');
        Verify(Danish('M9', 'Numbered', 'M9', 'M0,M1,M2'));
    end;

    [Test]
    procedure Kept_OptionStartOfAMember()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(Opt, 'Alp');
        Verify(English('Alp', 'Opt', 'Alp', 'Alpha,Beta,Gamma'));
    end;

    [Test]
    procedure Kept_OptionCaptionDanish()
    var
        Row: Record "NM Row";
    begin
        GlobalLanguage(1030);
        asserterror Row.SetFilter(OptCap, 'XL');
        Verify(Danish('XL', 'OptCap', 'XL', 'Small,Medium'));
    end;

    [Test]
    procedure Kept_OptionCaptionLettersThenDigit()
    var
        Row: Record "NM Row";
    begin
        asserterror Row.SetFilter(OptCap, 'M9');
        Verify(English('M9', 'OptCap', 'M9', 'Small,Medium'));
    end;

    [Test]
    procedure Same_Name()
    var
        Row: Record "NM Row";
    begin
        Row.SetFilter(Kind, 'Green');
        Shown(Row.GetFilter(Kind), 'Verde');
    end;

    [Test]
    procedure Same_Caption()
    var
        Row: Record "NM Row";
    begin
        Row.SetFilter(Kind, 'verde');
        Shown(Row.GetFilter(Kind), 'Verde');
    end;

    [Test]
    procedure Same_Ordinal()
    var
        Row: Record "NM Row";
    begin
        Row.SetFilter(Kind, '9');
        Shown(Row.GetFilter(Kind), '9');
    end;

    [Test]
    procedure Same_Negative()
    var
        Row: Record "NM Row";
    begin
        Row.SetFilter(Kind, '-1');
        Shown(Row.GetFilter(Kind), '-1');
    end;

    [Test]
    procedure Same_RecordAtMember()
    var
        Row: Record "NM Row";
    begin
        Row.SetFilter(Plain, '@Alpha');
        Shown(Row.GetFilter(Plain), 'Alpha');
    end;

    [Test]
    procedure Same_FieldRefAtCaptionedMember()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(2);
        Ref.SetFilter('@Red');
        Shown(Ref.GetFilter(), 'Red');
    end;

    [Test]
    procedure Same_FieldRefAtOtherCase()
    var
        RecRef: RecordRef;
        Ref: FieldRef;
    begin
        RecRef.Open(Database::"NM Row");
        Ref := RecRef.Field(8);
        Ref.SetFilter('@alpha');
        Shown(Ref.GetFilter(), 'Alpha');
    end;

    [Test]
    procedure Same_OptionRecordAtMember()
    var
        Row: Record "NM Row";
    begin
        Row.SetFilter(Opt, '@Alpha');
        Shown(Row.GetFilter(Opt), 'Alpha');
    end;
}
