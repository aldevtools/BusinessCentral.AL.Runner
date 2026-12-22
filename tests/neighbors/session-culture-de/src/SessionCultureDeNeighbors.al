// The measured de-DE cells of ADR-012 amendment 2026-12-08, run with `flags.txt` (`--culture de-DE`).
codeunit 50510 "NSCD Neighbors"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure Format_Decimal_De()
    begin
        Check(Format(1234.5), '1.234,5');
        Check(Format(-0.5), '-0,5');
        Check(Format(1234.5678, 0, 2), '1234.5678');
        Check(Format(1234.5, 0, 9), '1234.5');
        Check(Format(1.5, 8), '     1,5');
    end;

    [Test]
    procedure Format_Date_De()
    begin
        Check(Format(20240305D), '05.03.24');
        Check(Format(20240305D, 0, 2), '050324D');
        Check(Format(20240305D, 0, 4), '5. März 2024');
        Check(Format(20240305D, 0, 9), '2024-03-05');
        Check(Format(20240305D, 10), '  05.03.24');
    end;

    [Test]
    procedure Format_Time_DateTime_Boolean_De()
    var
        T: Time;
        DT: DateTime;
    begin
        T := 090507T;
        Check(Format(T), '09:05:07');
        Check(Format(T, 0, 2), '090507T');
        DT := CreateDateTime(20240305D, T);
        Check(Format(DT), '05.03.24 09:05');
        Check(Format(true), 'Ja');
        Check(Format(false), 'Nein');
    end;

    [Test]
    procedure Evaluate_Decimal_De()
    var
        D: Decimal;
    begin
        if not Evaluate(D, '-0,5') then
            Error('Evaluate returned false');
        Check(Format(D), '-0,5');
        if not Evaluate(D, '1.234,5') then
            Error('Evaluate returned false');
        Check(Format(D), '1.234,5');
    end;

    [Test]
    procedure Format_DateFormula_MeasuredCell()
    var
        F: DateFormula;
    begin
        Evaluate(F, '<14D>');
        Check(Format(F), '14T');
    end;

    [Test]
    procedure StrSubstNo_Text_AndHashWidth()
    begin
        Check(StrSubstNo('%1.%2', 'NS', 'Nop'), 'NS.Nop');
        Check(StrSubstNo('##1##', 'ABCDEF'), '*****');
    end;

    [Test]
    procedure Option_Caption_SessionStart()
    var
        O: Option "Red","Green";
    begin
        O := O::Red;
        Check(Format(O), 'Red');
    end;

    [Test]
    procedure Evaluate_Invalid_ErrorText()
    var
        D: Date;
    begin
        if Evaluate(D, '00.00.0000') then
            Error('Evaluate returned true');
        if StrPos(GetLastErrorText(), '00.00.0000') = 0 then
            Error('the error text does not name the value: %1', GetLastErrorText());
    end;

    [Test]
    procedure Evaluate_Date_TwoDigitYear_De()
    var
        D: Date;
    begin
        if not Evaluate(D, '01.10.22') then
            Error('Evaluate returned false');
        Check(Format(D), '01.10.22');
        if not Evaluate(D, '01.10.50') then
            Error('Evaluate returned false');
        Check(Format(D), '01.10.50');
        if Evaluate(D, '31.02.22') then
            Error('Evaluate returned true for an invalid date');
    end;

    [Test]
    procedure Format_Unassigned_Time_DateTime()
    var
        T: Time;
        DT: DateTime;
    begin
        Check(Format(T, 0, 0), '');
        Check(Format(T, 0, 2), '');
        Check(Format(T, 0, 9), '');
        Check(Format(T, 5, 0), '     ');
        Check(Format(DT, 0, 0), '');
        Check(Format(DT, 0, 2), '');
        Check(Format(DT, 0, 9), '');
    end;

    [Test]
    procedure Option_Nope_ResultUsed()
    var
        Opt: Option Draft,Active;
        Ok: Boolean;
    begin
        Opt := Opt::Draft;
        Ok := Evaluate(Opt, 'Nope');
        if Ok then
            Error('Evaluate returned true');
    end;
}

// An Integer placeholder is the measured en-US text (2026-12-12), with percent and hash placeholders.
codeunit 50511 "NSCD Placeholder Integer"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure StrSubstNo_Integer()
    var
        I: Integer;
    begin
        I := 10000;
        Check(StrSubstNo('%1', I), '10000');
        Check(StrSubstNo('##1##', I), '10000');
        Check(StrSubstNo('#1', I), '**');
    end;
}

// A Guid placeholder takes the measured canonical text, and a width the text exceeds gives `*`.
codeunit 50512 "NSCD Placeholder Guid"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure StrSubstNo_Guid()
    var
        G: Guid;
    begin
        G := '11223344-5566-7788-99aa-bbccddeeff00';
        Check(StrSubstNo('%1', G), '{11223344-5566-7788-99AA-BBCCDDEEFF00}');
        Check(StrSubstNo('#1#', G), '***');
    end;
}

// A BigInteger and a Char placeholder are the measured en-US text too (2026-12-12).
codeunit 50516 "NSCD Placeholder Other Kinds"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure StrSubstNo_BigInteger_Char()
    var
        BI: BigInteger;
        C: Char;
    begin
        BI := 10000;
        Check(StrSubstNo('%1', BI), '10000');
        C := 65;
        Check(StrSubstNo('%1', C), 'A');
    end;
}

// `Evaluate` into a Date of `T` (today) is a measured error the head does not serve: refused in a de-DE session.
codeunit 50513 "NSCD Evaluate Today"
{
    Subtype = Test;

    [Test]
    procedure Evaluate_Today_Text()
    var
        D: Date;
    begin
        Evaluate(D, 'T');
    end;
}


// The length is part of a format-string cell (ADR-012 amendment 2026-12-08): the measured `<@5,1@>` cell serves at
// length 0 and at the length of the text it writes.
codeunit 50514 "NSCD Format String Length"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got [%1], want [%2]', Got, Want);
    end;

    [Test]
    procedure Format_String_Length_Zero_And_Seven()
    begin
        Check(Format(13.5671, 0, '<@5,1@>'), '00013,6');
        Check(Format(13.5671, 7, '<@5,1@>'), '00013,6');
    end;
}

// Length 10 would write a ten-character text no probe measured; the head refuses it.
codeunit 50515 "NSCD Format String Length 10"
{
    Subtype = Test;

    [Test]
    procedure Format_String_Length_Ten()
    begin
        Format(13.5671, 10, '<@5,1@>');
    end;
}

// An Option field with and without an OptionCaption, read by `Evaluate` directly and through a FieldRef (review
// round 4). The field without a caption serves the measured cells at format 0 in the startup language; format 9, an
// ordinal past the members, an OptionCaption and a changed language refuse.
table 50517 "NSCD Opt"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; No; Integer) { }
        field(2; Status; Option) { OptionMembers = Draft,Active; }
        field(3; Capped; Option) { OptionMembers = Red,Green; OptionCaption = 'Rouge,Vert'; }
        field(4; Kind; Enum "NSCD Enum") { }
        field(5; Ok; Boolean) { }
        field(6; Ok2; Boolean) { }
    }

    keys
    {
        key(PK; No) { Clustered = true; }
    }
}

// The Enum whose caption equals another member's name (a caption-first reader names Alpha for `Beta`).
enum 50520 "NSCD Enum"
{
    Extensible = true;

    value(0; Alpha) { Caption = 'Beta'; }
    value(1; Beta) { }
}

codeunit 50518 "NSCD Option Eval"
{
    Subtype = Test;

    [Test]
    procedure Option_Variable()
    var
        O: Option Draft,Active;
    begin
        Evaluate(O, 'Draft');
    end;

    [Test]
    procedure Option_Field_Direct()
    var
        Rec: Record "NSCD Opt";
    begin
        Evaluate(Rec.Status, 'Draft');
    end;

    [Test]
    procedure Option_Field_Direct_Format9()
    var
        Rec: Record "NSCD Opt";
    begin
        Evaluate(Rec.Status, '1', 9);
    end;

    [Test]
    procedure Option_Field_PastEnd_Ordinal()
    var
        Rec: Record "NSCD Opt";
    begin
        Evaluate(Rec.Status, '3');
    end;

    [Test]
    procedure Option_Field_WithCaption()
    var
        Rec: Record "NSCD Opt";
    begin
        Evaluate(Rec.Capped, 'Red');
    end;

    [Test]
    procedure Option_FieldRef()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        RR.Open(Database::"NSCD Opt");
        FR := RR.Field(2);
        Evaluate(FR, 'Draft');
    end;

    [Test]
    procedure Option_ChangedLanguage()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1033);
        Evaluate(Rec.Status, 'Draft');
    end;

    [Test]
    procedure Option_PlusOne()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1031);
        Evaluate(Rec.Status, '+1');
    end;

    [Test]
    procedure Option_PlusThree()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1031);
        Evaluate(Rec.Status, '+3');
    end;

    [Test]
    procedure Option_ZeroPadded()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1031);
        Evaluate(Rec.Status, '01');
    end;

    [Test]
    procedure Option_FieldRef_ChangedLanguage()
    var
        RR: RecordRef;
        FR: FieldRef;
    begin
        GlobalLanguage(1033);
        RR.Open(Database::"NSCD Opt");
        FR := RR.Field(2);
        Evaluate(FR, 'Draft');
    end;
}

// The measured format-string lengths and the placeholder substitution routes (review round 4): an initialized Date and
// a closing Date take the measured date-code cell at length 0; the expanded Decimal template serves at length 0; a
// hash placeholder of a BigInteger and of a Char was not measured and refuses.
codeunit 50519 "NSCD Format And Placeholder"
{
    Subtype = Test;

    [Test]
    procedure Format_String_Initialized_Date()
    begin
        Format(20240305D, 0, '<Day,2><Month,2><Year><Closing>');
    end;

    [Test]
    procedure Format_String_Closing_Date()
    var
        D: Date;
    begin
        D := ClosingDate(20240305D);
        Format(D, 0, '<Day,2><Month,2><Year><Closing>');
    end;

    [Test]
    procedure Format_String_Expanded_Decimal()
    begin
        Format(13.5671, 0, '<Precision,1:1><Sign><Integer,5><Filler Character,0><Decimals>');
    end;

    [Test]
    procedure StrSubstNo_Hash_BigInteger()
    var
        BI: BigInteger;
    begin
        BI := 10000;
        StrSubstNo('#1', BI);
    end;

    [Test]
    procedure StrSubstNo_Hash_Char()
    var
        C: Char;
    begin
        C := 65;
        StrSubstNo('##1##', C);
    end;
}

// Enum filters: the caption-first reader is unmeasured in a culture session, so every Enum route refuses in the
// startup language 1031 and after GlobalLanguage(1033).
codeunit 50521 "NSCD Enum Filter"
{
    Subtype = Test;

    [Test]
    procedure Enum_SetFilter_Startup()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1031);
        Rec.SetFilter(Kind, 'Beta');
    end;

    [Test]
    procedure Enum_SetFilter_ChangedLanguage()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1033);
        Rec.SetFilter(Kind, 'Beta');
    end;

    [Test]
    procedure Enum_SetView_Startup()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1031);
        Rec.SetView('VERSION(1) SORTING(No) WHERE(Kind=FILTER(Beta))');
    end;

    [Test]
    procedure Enum_SetView_ChangedLanguage()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1033);
        Rec.SetView('VERSION(1) SORTING(No) WHERE(Kind=FILTER(Beta))');
    end;

    [Test]
    procedure Enum_GetView_Startup()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1031);
        Rec.SetView('VERSION(1) SORTING(No) WHERE(Kind=FILTER(Beta))');
        Rec.GetView();
    end;

    [Test]
    procedure Enum_GetView_ChangedLanguage()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1033);
        Rec.SetView('VERSION(1) SORTING(No) WHERE(Kind=FILTER(Beta))');
        Rec.GetView();
    end;

    [Test]
    procedure Enum_CopyFilters_Startup()
    var
        Rec: Record "NSCD Opt";
        Dst: Record "NSCD Opt";
    begin
        GlobalLanguage(1031);
        Rec.SetView('VERSION(1) SORTING(No) WHERE(Kind=FILTER(Beta))');
        Dst.CopyFilters(Rec);
    end;

    [Test]
    procedure Enum_CopyFilters_ChangedLanguage()
    var
        Rec: Record "NSCD Opt";
        Dst: Record "NSCD Opt";
    begin
        GlobalLanguage(1033);
        Rec.SetView('VERSION(1) SORTING(No) WHERE(Kind=FILTER(Beta))');
        Dst.CopyFilters(Rec);
    end;
}

// Boolean filters are measured only at session language 1031: after GlobalLanguage(1033) or GlobalLanguage(1036)
// every Boolean route refuses, and an unpinned language refuses too.
codeunit 50522 "NSCD Boolean GetFilters"
{
    Subtype = Test;

    [Test]
    procedure Boolean_SetFilter_ChangedLanguage()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1033);
        Rec.SetFilter(Ok, 'Yes');
    end;

    [Test]
    procedure Boolean_SetFilter_French()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1036);
        Rec.SetFilter(Ok, 'Oui');
    end;

    [Test]
    procedure Boolean_GetFilter_ChangedLanguage()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1031);
        Rec.SetFilter(Ok, 'Ja');
        GlobalLanguage(1033);
        Rec.GetFilter(Ok);
    end;

    [Test]
    procedure Boolean_GetFilters_ChangedLanguage()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1031);
        Rec.SetFilter(Ok, 'Ja');
        GlobalLanguage(1033);
        Rec.GetFilters();
    end;

    [Test]
    procedure Boolean_GetView_ChangedLanguage()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1031);
        Rec.SetFilter(Ok, 'Ja');
        GlobalLanguage(1033);
        Rec.GetView();
    end;

    [Test]
    procedure Boolean_CopyFilters_ChangedLanguage()
    var
        Rec: Record "NSCD Opt";
        Dst: Record "NSCD Opt";
    begin
        GlobalLanguage(1031);
        Rec.SetFilter(Ok, 'Ja');
        GlobalLanguage(1033);
        Dst.CopyFilters(Rec);
    end;

    [Test]
    procedure Boolean_CopyFilter_ChangedLanguage()
    var
        Rec: Record "NSCD Opt";
        Dst: Record "NSCD Opt";
    begin
        GlobalLanguage(1031);
        Rec.SetFilter(Ok, 'Ja');
        GlobalLanguage(1033);
        Rec.CopyFilter(Ok, Dst.Ok2);
    end;

    [Test]
    procedure Boolean_GetFilters_UnpinnedLanguage()
    var
        Rec: Record "NSCD Opt";
    begin
        GlobalLanguage(1031);
        Rec.SetFilter(Ok, 'Ja');
        GlobalLanguage(1030);
        Rec.GetFilters();
    end;
}

// The measured format-string outer lengths are 0 and 7 only: the shorthand `<@5,1@>` at 6 and 8 and the expanded
// template at 7 refuse.
codeunit 50523 "NSCD Format String Length Others"
{
    Subtype = Test;

    [Test]
    procedure Format_String_Shorthand_Length6()
    begin
        Format(13.5671, 6, '<@5,1@>');
    end;

    [Test]
    procedure Format_String_Shorthand_Length8()
    begin
        Format(13.5671, 8, '<@5,1@>');
    end;

    [Test]
    procedure Format_String_Expanded_Length7()
    begin
        Format(13.5671, 7, '<Precision,1:1><Sign><Integer,5><Filler Character,0><Decimals>');
    end;

    [Test]
    procedure Format_String_Shorthand_Length7_Value13_6()
    begin
        Format(13.6, 7, '<@5,1@>');
    end;

    [Test]
    procedure Format_String_Shorthand_Length7_Value13_56()
    begin
        Format(13.56, 7, '<@5,1@>');
    end;
}
