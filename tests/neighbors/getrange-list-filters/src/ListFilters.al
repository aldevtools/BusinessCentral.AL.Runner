// GetRangeMin and GetRangeMax of a filter that is a list (`4|2|3`): the shapes next to the ones corpus "LT P68 Range MinMax" (GetRange_*)
// measures. An expected value of a shape BC was asked is BC's; the comment "main's answer" marks a shape nobody measured.
enum 50100 "NB List Kind"
{
    Extensible = true;

    value(1; One) { Caption = 'First'; }
    value(2; Two) { Caption = 'Second'; }
    value(4; Four) { Caption = 'Fourth'; }
}

enumextension 50101 "NB List Kind Ext" extends "NB List Kind"
{
    value(50103; Extended) { Caption = 'Extended'; }
    value(50104; Next) { Caption = 'Next'; }
}

table 50100 "NB List Row"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(10; "Int"; Integer) { }
        field(11; "Big"; BigInteger) { }
        field(12; "Dec"; Decimal) { }
        field(13; "Dur"; Duration) { }
        field(14; "Day"; Date) { }
        field(15; "Hour"; Time) { }
        field(16; "Moment"; DateTime) { }
        field(17; "Letters"; Code[20]) { }
        field(18; "Words"; Text[50]) { }
        field(19; "Pick"; Option) { OptionMembers = Zero,One,Two,Three,Four; OptionCaption = 'None,First,Second,Third,Fourth'; }
        field(20; "Kind"; Enum "NB List Kind") { }
        field(21; "Flag"; Boolean) { }
        field(22; "Key Guid"; Guid) { }
        field(23; "Number Code"; Code[20]) { SQLDataType = Integer; }
    }

    keys
    {
        key(PK; "Entry No.") { }
    }
}

codeunit 50100 "NB List Tests"
{
    Subtype = Test;

    // `<min>/<max>`; '[<list>]' stands for the error of more than one range at both, '-' for the error of a missing side.
    local procedure Bounds(var Row: Record "NB List Row"; FieldNumber: Integer): Text
    var
        RowRef: RecordRef;
        Field: FieldRef;
        Low: Text;
        High: Text;
    begin
        RowRef.GetTable(Row);
        Field := RowRef.Field(FieldNumber);
        Low := Bound(Field, false);
        High := Bound(Field, true);
        if Low.StartsWith('[') and (Low = High) then
            exit(Low);
        exit(Low + '/' + High);
    end;

    [TryFunction]
    local procedure TryBound(var Field: FieldRef; Upper: Boolean; var Result: Text)
    begin
        if Upper then
            Result := Format(Field.GetRangeMax(), 0, 9)
        else
            Result := Format(Field.GetRangeMin(), 0, 9);
    end;

    local procedure Bound(var Field: FieldRef; Upper: Boolean): Text
    var
        Result: Text;
    begin
        if TryBound(Field, Upper, Result) then
            exit(Result);
        exit(Failure(Field.Name()));
    end;

    local procedure Failure(Name: Text): Text
    var
        Message: Text;
        Ending: Text;
    begin
        Message := GetLastErrorText();
        Ending := StrSubstNo('" applied to the field %1 in the NB List Row table results in more than one range.', Name);
        if Message.StartsWith('The filter expression "') and Message.EndsWith(Ending) then
            exit('[' + Message.Substring(24, StrLen(Message) - 23 - StrLen(Ending)) + ']');
        if Message.Contains(' bound.') then
            exit('-');
        exit(Message);
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected %1, got %2', Expected, Actual);
    end;

    [Test]
    procedure Integer_Neighbors()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '4|2|3');
        Check(Bounds(Row, Row.FieldNo("Int")), '2/4');
    end;

    [Test]
    procedure Integer_Gap()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '5|3');
        Check(Bounds(Row, Row.FieldNo("Int")), '[3|5]');
    end;

    [Test]
    procedure Integer_GapInOrder()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '3|5');
        Check(Bounds(Row, Row.FieldNo("Int")), '[3|5]');
    end;

    [Test]
    procedure Integer_FourRanges()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '1|3|5|7');
        Check(Bounds(Row, Row.FieldNo("Int")), '[1|3|(5|7)]');
    end;

    [Test]
    procedure Integer_NoUpperEnd()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '3..|5');
        Check(Bounds(Row, Row.FieldNo("Int")), '3/-');
    end;

    [Test]
    procedure Integer_EveryValue()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '<>3|3');
        Check(Bounds(Row, Row.FieldNo("Int")), '-/-');
    end;

    [Test]
    procedure Integer_NotEqualTwice()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '<>3|<>4');
        Check(Bounds(Row, Row.FieldNo("Int")), '[<4|>3]');
    end;

    [Test]
    procedure Integer_Reversed()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '4|4..2');
        Check(Bounds(Row, Row.FieldNo("Int")), '4/4');
    end;

    [Test]
    procedure Integer_BracketsAroundTwo()
    var
        Row: Record "NB List Row";
    begin
        // nobody measured it: main's answer
        Row.SetFilter("Int", '1|(2|3)');
        Check(Bounds(Row, Row.FieldNo("Int")), '[1|2|3]');
    end;

    [Test]
    procedure BigInteger_Neighbors()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Big", '3|2');
        Check(Bounds(Row, Row.FieldNo("Big")), '2/3');
    end;

    [Test]
    procedure Decimal_NeighborsStay()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Dec", '4|3');
        Check(Bounds(Row, Row.FieldNo("Dec")), '[3|4]');
    end;

    [Test]
    procedure Decimal_Overlap()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Dec", '3..5|2..4');
        Check(Bounds(Row, Row.FieldNo("Dec")), '2/5');
    end;

    [Test]
    procedure Duration_Neighbors()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Dur", '%1|%2', 3, 2);
        Check(Bounds(Row, Row.FieldNo("Dur")), 'P0DT0H0M0.002S/P0DT0H0M0.003S');
    end;

    [Test]
    procedure Date_ValueInsideRange()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Day", '%1..%2|%3', 20260111D, 20260114D, 20260112D);
        Check(Bounds(Row, Row.FieldNo("Day")), '2026-01-11/2026-01-14');
    end;

    [Test]
    procedure Date_ClosingDate()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Day", '%1..%2|%3', 20260111D, ClosingDate(20260113D), 20260113D);
        Check(Bounds(Row, Row.FieldNo("Day")), '2026-01-11/2026-01-13');
    end;

    [Test]
    procedure Time_ValueInsideRange()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Hour", '%1..%2|%3', 080001T, 080004T, 080002T);
        Check(Bounds(Row, Row.FieldNo("Hour")), '08:00:01/08:00:04');
    end;

    [Test]
    procedure DateTime_ValueInsideRange()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Moment", '%1..%2|%3', CreateDateTime(20260110D, 080000T), CreateDateTime(20260112D, 080000T), CreateDateTime(20260111D, 080000T));
        Check(Bounds(Row, Row.FieldNo("Moment")), '2026-01-10T08:00:00Z/2026-01-12T08:00:00Z');
    end;

    [Test]
    procedure Code_ValueInsideRange()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Letters", 'A2..A4|a3');
        Check(Bounds(Row, Row.FieldNo("Letters")), 'A2/A4');
    end;

    [Test]
    procedure Code_SortsAsText()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Letters", '9|10');
        Check(Bounds(Row, Row.FieldNo("Letters")), '[10|9]');
    end;

    [Test]
    procedure Code_OtherLetters()
    var
        Row: Record "NB List Row";
    begin
        // nobody measured it: main's answer
        Row.SetFilter("Letters", 'B_2|A_1');
        Check(Bounds(Row, Row.FieldNo("Letters")), '[B_2|A_1]');
    end;

    [Test]
    procedure Integer_GapAndAThird()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '<>3|<>4|7');
        Check(Bounds(Row, Row.FieldNo("Int")), '[<4|>3]');
    end;

    [Test]
    procedure Integer_GapClosedLater()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '<>3|<>4|4');
        Check(Bounds(Row, Row.FieldNo("Int")), '-/-');
    end;

    [Test]
    procedure Integer_GapStaysInOtherOrder()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '>3|4|<4');
        Check(Bounds(Row, Row.FieldNo("Int")), '[<4|>3]');
    end;

    [Test]
    procedure Integer_GapAndManyParts()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '<4|>3|20|30|1|2');
        Check(Bounds(Row, Row.FieldNo("Int")), '[<4|>3]');
    end;

    [Test]
    procedure Integer_SameEndFirstStays()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '<=3|<4');
        Check(Bounds(Row, Row.FieldNo("Int")), '-/3');
    end;

    [Test]
    procedure Option_GapAndAThird()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Pick", '<4|>3|4');
        Check(Bounds(Row, Row.FieldNo("Pick")), '-/-');
    end;

    [Test]
    procedure Integer_ReversedApart()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '3..1|2');
        Check(Bounds(Row, Row.FieldNo("Int")), '2/2');
    end;

    [Test]
    procedure Integer_ReversedAbove()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '5..3|4');
        Check(Bounds(Row, Row.FieldNo("Int")), '4/4');
    end;

    [Test]
    procedure Code_ReversedApart()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Letters", 'A3..A1|A2');
        Check(Bounds(Row, Row.FieldNo("Letters")), 'A2/A2');
    end;

    // The whole text of the "no bound" error of both sides.
    local procedure CheckNoBound(FieldNumber: Integer; FilterText: Text; Shown: Text)
    var
        Row: Record "NB List Row";
        RowRef: RecordRef;
        Field: FieldRef;
        Result: Text;
        Side: Text;
    begin
        RowRef.GetTable(Row);
        Field := RowRef.Field(FieldNumber);
        Field.SetFilter(FilterText);
        foreach Side in 'lower,upper'.Split(',') do begin
            if TryBound(Field, Side = 'upper', Result) then
                Error('expected an error, got %1', Result);
            Check(GetLastErrorText(), StrSubstNo('The filter "%1" on the %2 field in the NB List Row table has no %3 bound.', Shown, Field.Name(), Side));
        end;
    end;

    [Test]
    procedure Code_PatternFirst()
    begin
        CheckNoBound(17, 'A*|B3', 'A*|B3');
    end;

    [Test]
    procedure Code_PatternLast()
    begin
        CheckNoBound(17, 'B3|A*', 'B3|A*');
    end;

    [Test]
    procedure Code_TwoPatterns()
    begin
        CheckNoBound(17, 'B*|A*', 'B*|A*');
    end;

    [Test]
    procedure Code_NegatedPattern()
    begin
        CheckNoBound(17, '<>A*|B3', '<>A*|B3');
    end;

    [Test]
    procedure Code_AtPattern()
    begin
        CheckNoBound(17, '@b3|A3', '@B3|A3');
    end;

    [Test]
    procedure Code_PatternAndFourValues()
    begin
        CheckNoBound(17, 'A4|A3|A2|A1|B*', 'A4|A3|A2|A1|B*');
    end;

    [Test]
    procedure Code_PatternBesideRange()
    begin
        CheckNoBound(17, 'A*|B3..B4', 'A*|B3..B4');
    end;

    [Test]
    procedure Code_PatternBesideComparison()
    begin
        CheckNoBound(17, '<A3|B*', '<A3|B*');
    end;

    [Test]
    procedure Text_PatternFirst()
    begin
        CheckNoBound(18, 'a*|b3', 'a*|b3');
    end;

    [Test]
    procedure Text_PatternAndFourValues()
    begin
        CheckNoBound(18, 'a4|a3|a2|a1|b*', 'a4|a3|a2|a1|b*');
    end;

    [Test]
    procedure Text_NegatedPattern()
    begin
        CheckNoBound(18, '<>a*|b3', '<>a*|b3');
    end;

    [Test]
    procedure Code_PatternBesideBlank()
    begin
        CheckNoBound(17, '''''|A*', '''''|A*');
    end;

    [Test]
    procedure Code_PatternBesideNotBlank()
    begin
        CheckNoBound(17, '<>''''|A*', '<>''''|A*');
    end;

    [Test]
    procedure Text_PatternBesideBlank()
    begin
        CheckNoBound(18, 'a*|''''', 'a*|''''');
    end;

    [Test]
    procedure Text_PatternBesideApostrophe()
    begin
        CheckNoBound(18, '''a''''b''|c*', 'a''b|c*');
    end;

    [Test]
    procedure Text_PatternBesideBlankAtTheEnd()
    var
        Row: Record "NB List Row";
    begin
        // main's answer, known to be wrong: BC finds no bound and writes 'a ' in quotes
        Row.SetFilter("Words", '''a ''|c*');
        Check(Bounds(Row, Row.FieldNo("Words")), '[a |c*]');
    end;

    [Test]
    procedure Text_PatternBesideOtherSign()
    var
        Row: Record "NB List Row";
    begin
        // nobody measured it: main's answer
        Row.SetFilter("Words", 'a+b|c*');
        Check(Bounds(Row, Row.FieldNo("Words")), '[a+b|c*]');
    end;

    [Test]
    procedure Integer_SameLowerEnd()
    var
        Row: Record "NB List Row";
    begin
        // of two lower ends at the same place the one without its value stays
        Row.SetFilter("Int", '>=4|>3');
        Check(Bounds(Row, Row.FieldNo("Int")), '3/-');
    end;

    [Test]
    procedure Integer_SameLowerEndOtherOrder()
    var
        Row: Record "NB List Row";
    begin
        // of two lower ends at the same place the one without its value stays
        Row.SetFilter("Int", '>3|>=4');
        Check(Bounds(Row, Row.FieldNo("Int")), '3/-');
    end;

    [Test]
    procedure Integer_SameLowerEndAndAThird()
    var
        Row: Record "NB List Row";
    begin
        // of two lower ends at the same place the one without its value stays
        Row.SetFilter("Int", '>=4|1|>3');
        Check(Bounds(Row, Row.FieldNo("Int")), '[1|>3]');
    end;

    [Test]
    procedure Option_SameLowerEnd()
    var
        Row: Record "NB List Row";
    begin
        // of two lower ends at the same place the one without its value stays
        Row.SetFilter("Pick", '>=4|>3');
        Check(Bounds(Row, Row.FieldNo("Pick")), '3/-');
    end;

    [Test]
    procedure Enum_SameLowerEnd()
    var
        Row: Record "NB List Row";
    begin
        // of two lower ends at the same place the one without its value stays
        Row.SetFilter("Kind", '>=2|>1');
        Check(Bounds(Row, Row.FieldNo("Kind")), '1/-');
    end;

    [Test]
    procedure Code_PatternWithSign()
    begin
        CheckNoBound(17, '''B&*''|A3', '''B&*''|A3');
    end;

    [Test]
    procedure Code_PatternWithUnderscore()
    begin
        CheckNoBound(17, 'B_*|A3', 'B_*|A3');
    end;

    [Test]
    procedure Text_PatternWithOtherLetter()
    begin
        CheckNoBound(18, 'é*|a3', 'é*|a3');
    end;

    [Test]
    procedure Text_PatternWithParenthesis()
    begin
        CheckNoBound(18, '''b)*''|a3', '''b)*''|a3');
    end;

    [Test]
    procedure Text_PatternWithBlankAtTheEnd()
    var
        Row: Record "NB List Row";
    begin
        // main's answer, known to be wrong: BC finds no bound and writes 'a* ' in quotes
        Row.SetFilter("Words", '''a* ''|b3');
        Check(Bounds(Row, Row.FieldNo("Words")), '[a* |b3]');
    end;

    [Test]
    procedure Text_PatternWithBlankThroughArgument()
    var
        Row: Record "NB List Row";
    begin
        // main's answer, known to be wrong: BC finds no bound and writes ' a*' in quotes
        Row.SetFilter("Words", '%1|b3', ' a*');
        Check(Bounds(Row, Row.FieldNo("Words")), '[ a*|b3]');
    end;

    [Test]
    procedure Code_NegatedPatternWithSign()
    var
        Row: Record "NB List Row";
    begin
        // nobody measured it: main's answer
        Row.SetFilter("Letters", '<>B_*|A3');
        Check(Bounds(Row, Row.FieldNo("Letters")), '[<>B_*|A3]');
    end;

    [Test]
    procedure Code_PatternStartingWithSign()
    var
        Row: Record "NB List Row";
    begin
        // nobody measured it: main's answer
        Row.SetFilter("Letters", '_*|A3');
        Check(Bounds(Row, Row.FieldNo("Letters")), '[_*|A3]');
    end;

    [Test]
    procedure Code_WildcardBesideNestedList()
    var
        Row: Record "NB List Row";
    begin
        // nobody measured it: main's answer
        Row.SetFilter("Letters", 'A*|(B3|B4)');
        Check(Bounds(Row, Row.FieldNo("Letters")), '[A*|B3|B4]');
    end;

    [Test]
    procedure Code_WildcardStoredAsNumber()
    var
        Row: Record "NB List Row";
    begin
        // nobody measured it: main's answer
        Row.SetFilter("Number Code", '1*|3');
        Check(Bounds(Row, Row.FieldNo("Number Code")), '[1*|3]');
    end;

    [Test]
    procedure Text_CaseCounts()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Words", 'AX|ax');
        Check(Bounds(Row, Row.FieldNo("Words")), '[ax|AX]');
    end;

    [Test]
    procedure Text_OtherLetters()
    var
        Row: Record "NB List Row";
    begin
        // nobody measured it: main's answer
        Row.SetFilter("Words", 'x.y|a.b');
        Check(Bounds(Row, Row.FieldNo("Words")), '[x.y|a.b]');
    end;

    [Test]
    procedure Option_Neighbors()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Pick", 'Third|Second');
        Check(Bounds(Row, Row.FieldNo("Pick")), '2/3');
    end;

    [Test]
    procedure Option_GapShowsCaptions()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Pick", 'Fourth|First');
        Check(Bounds(Row, Row.FieldNo("Pick")), '[First|Fourth]');
    end;

    [Test]
    procedure Enum_ByOrdinal()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Kind", 'Second|First');
        Check(Bounds(Row, Row.FieldNo("Kind")), '1/2');
    end;

    [Test]
    procedure Enum_UndeclaredBetween()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Kind", '%1|%2', "NB List Kind"::Four, "NB List Kind"::Two);
        Check(Bounds(Row, Row.FieldNo("Kind")), '[Second|Fourth]');
    end;

    [Test]
    procedure Enum_ValuesOfAnExtension()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Kind", '%1|%2', "NB List Kind"::Next, "NB List Kind"::Extended);
        Check(Bounds(Row, Row.FieldNo("Kind")), '50103/50104');
    end;

    [Test]
    procedure Boolean_BothValues()
    var
        Row: Record "NB List Row";
    begin
        // nobody measured it: main's answer
        Row.SetFilter("Flag", '%1|%2', true, false);
        Check(Bounds(Row, Row.FieldNo("Flag")), '[Yes|No]');
    end;

    [Test]
    procedure Guid_TwoValues()
    var
        Row: Record "NB List Row";
        First: Guid;
        Second: Guid;
    begin
        // nobody measured it: main's answer
        Evaluate(First, '{11111111-1111-1111-1111-111111111111}');
        Evaluate(Second, '{22222222-2222-2222-2222-222222222222}');
        Row.SetFilter("Key Guid", '%1|%2', Second, First);
        Check(Bounds(Row, Row.FieldNo("Key Guid")), '[{22222222-2222-2222-2222-222222222222}|{11111111-1111-1111-1111-111111111111}]');
    end;

    [Test]
    procedure Code_StoredAsNumber()
    var
        Row: Record "NB List Row";
    begin
        // nobody measured it: main's answer
        Row.SetFilter("Number Code", '9|10');
        Check(Bounds(Row, Row.FieldNo("Number Code")), '[9|10]');
    end;

    [Test]
    procedure FourRangesOfText()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Words", 'ax|cx|ex|gx');
        Check(Bounds(Row, Row.FieldNo("Words")), '[ax|cx|(ex|gx)]');
    end;

    [Test]
    procedure Record_GetRangeMax()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter(Int, '4|2|3');
        Check(Format(Row.GetRangeMin(Int)) + '/' + Format(Row.GetRangeMax(Int)), '2/4');
    end;

    [Test]
    procedure Temporary_Record()
    var
        Row: Record "NB List Row";
        TempRow: Record "NB List Row" temporary;
    begin
        TempRow.SetFilter(Int, '4|3');
        Check(Bounds(TempRow, TempRow.FieldNo(Int)), '3/4');
    end;

    [Test]
    procedure FilterGroupTwoAlone()
    var
        Row: Record "NB List Row";
    begin
        Row.FilterGroup(2);
        Row.SetFilter(Int, '4|3');
        Row.FilterGroup(0);
        Check(Bounds(Row, Row.FieldNo(Int)), '3/4');
    end;

    [Test]
    procedure SetView_List()
    var
        Row: Record "NB List Row";
    begin
        Row.SetView('WHERE(Int=FILTER(4|3))');
        Check(Bounds(Row, Row.FieldNo(Int)), '3/4');
    end;

    [Test]
    procedure CopyFilter_List()
    var
        Row: Record "NB List Row";
        Other: Record "NB List Row";
    begin
        Row.SetFilter(Int, '4|3');
        Row.CopyFilter(Int, Other.Int);
        Check(Bounds(Other, Other.FieldNo(Int)), '3/4');
    end;

    [Test]
    procedure GetFilter_KeepsTheListAsSet()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter(Int, '4|2|3');
        if Row.GetRangeMax(Int) = 4 then;
        Check(Row.GetFilter(Int), '4|2|3');
    end;
}

// main refuses this one, so it has a session of its own.
codeunit 50101 "NB Same Range Alone Tests"
{
    Subtype = Test;

    [Test]
    procedure Integer_SameRangeAlone()
    var
        Row: Record "NB List Row";
    begin
        Row.SetFilter("Int", '3..3');
        if (Row.GetRangeMin("Int") <> 3) or (Row.GetRangeMax("Int") <> 3) then
            Error('expected 3/3');
    end;
}
