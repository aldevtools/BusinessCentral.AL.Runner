table 78620 "KD Blob"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// One InStream variable, two streams on a Blob. A step is an encoding (D default, 8 UTF-8, 6 UTF-16, M MS-DOS, W Windows)
// and a read: T ReadText, L ReadText(Text, 1), 2 ReadText(Text, 2), 9 ReadText(Text, 100), R Read(Text), N Read(Text, 5),
// S Read(Text, 2), K Read(Code), J Read(Code, 100), E Read(Byte), G BigText.Read, C CopyStream, Z nothing. P is
// ResetPosition and Q is Position := 3, without an answer. An answer is count:character codes, or ERR.
codeunit 78621 "KD Tests"
{
    Subtype = Test;

    var
        GlobalIn: InStream;

    // --- BC answers these and the runner keeps main's answer. First in the codeunit, before any test main refuses.

    [Test]
    procedure Main_SwitchedReadIntoCode()
    begin
        Same('4:101 769 120 |8:69 769 88 |', Chain('65CC8178', '8T6K'));
    end;

    [Test]
    procedure Main_SwitchedReadOfInvalidBytes()
    begin
        Same('ERR|ERR|', Chain('65D67878', '8T6R'));
        Same('ERR|ERR|', Chain('65D67878', '8T6N'));
    end;

    // A read whose data or length no case measures ends the keeping: the reads after it get main's answer, here on a
    // saved and fetched Blob. The Refused_After tests at the end are the same chains on a written Blob.
    [Test]
    procedure Main_AfterCutRead_8T6S6T()
    begin
        Same('8:97 98 99 100 101 102 103 104 |6:25185 25699 |8:25185 25699 26213 26727 |', StoredChain('6162636465666768', '8T6S6T'));
    end;

    [Test]
    procedure Main_AfterCutRead_8T6ST()
    begin
        Same('8:97 98 99 100 101 102 103 104 |6:25185 25699 |4:26213 26727 |', StoredChain('6162636465666768', '8T6ST'));
    end;

    [Test]
    procedure Main_AfterCutRead_8T8S6T()
    begin
        Same('8:97 98 99 100 101 102 103 104 |3:97 98 |8:25185 25699 26213 26727 |', StoredChain('6162636465666768', '8T8S6T'));
    end;

    [Test]
    procedure Main_AfterCutRead_6T8S8T()
    begin
        Same('8:25185 25699 26213 26727 |3:97 98 |8:97 98 99 100 101 102 103 104 |', StoredChain('6162636465666768', '6T8S8T'));
    end;

    [Test]
    procedure Main_AfterZeroByteRead_8T6R6T()
    begin
        Same('1:97 |10:97 98 99 100 |8:97 98 99 100 |', StoredChain('6100620063006400', '8T6R6T'));
    end;

    [Test]
    procedure Main_AfterZeroByteRead_8T8R6T()
    begin
        Same('1:97 |2:97 |8:97 98 99 100 |', StoredChain('6100620063006400', '8T8R6T'));
    end;

    [Test]
    procedure Main_AfterMovedStream_8T6PT6T()
    begin
        Same('4:97 98 99 100 |4:25185 25699 |4:25185 25699 |', StoredChain('61626364', '8T6PT6T'));
    end;

    [Test]
    procedure Main_AfterSwitchedReadIntoCode_8T6K6T()
    begin
        Same('8:97 98 99 100 101 102 103 104 |10:25185 25699 26213 26727 |8:25185 25699 26213 26727 |', StoredChain('6162636465666768', '8T6K6T'));
    end;

    [Test]
    procedure Main_AfterRaisingSwitchedRead_8T6RT()
    begin
        Same('ERR|6:54885 30840 |0:|', StoredChain('65D67878', '8T6RT'));
    end;

    [Test]
    procedure Main_AfterRaisingSwitchedRead_8T6NT()
    begin
        Same('ERR|6:54885 30840 |0:|', StoredChain('65D67878', '8T6NT'));
    end;

    // A later read that raises in the kept encoding: where BC leaves the stream is not measured.
    [Test]
    procedure Main_AfterSecondRaisingRead_8T8T6T()
    begin
        Same('ERR|ERR|4:54885 30840 |', StoredChain('65D67878', '8T8T6T'));
    end;

    // Through UTF-16 by a variable that keeps UTF-16, a zero byte is half of a character.
    [Test]
    procedure Served_AfterReadOfKeptUtf16Text()
    begin
        Same('8:97 98 99 100 |10:97 98 99 100 |4:97 98 99 100 |', StoredChain('6100620063006400', '6T6R8T'));
    end;

    [Test]
    procedure Main_AfterReadWithALengthOfKeptUtf16Text()
    begin
        Same('8:97 98 99 100 |10:97 98 99 100 |1:97 |', StoredChain('6100620063006400', '6T6N8T'));
    end;

    // BC is measured only for a BigText.Read that raises between two text reads, so the call takes the stream.
    [Test]
    procedure Main_BigTextReadTakesTheStream()
    begin
        Same('0:101 769 120 |4:52325 30849 |;4:101 769 120 |0:52325 30849 |;4:52325 30849 |0:101 769 120 |',
            Chain('65CC8178', '8G6T') + ';' + Chain('65CC8178', '8T6G') + ';' + Chain('65CC8178', '6T8G'));
    end;

    // --- BC decodes as the new stream says: main's answer is BC's.

    [Test]
    procedure Same_NoReadBetween()
    begin
        Same('-|2:54885 |', Chain('65D678', '8Z6T'));
        Same('-|ERR|', Chain('65D678', '6Z8T'));
    end;

    [Test]
    procedure Same_ReadByteAndCopyStreamDoNotSet()
    begin
        Same('101:|4:52325 30849 |', Chain('65CC8178', '8E6T'));
        Same('4:|4:52325 30849 |', Chain('65CC8178', '8C6T'));
    end;

    [Test]
    procedure Same_ReadByteAndCopyStreamDoNotUse()
    begin
        Same('4:101 769 120 |101:|', Chain('65CC8178', '8T6E'));
        Same('4:101 769 120 |4:|', Chain('65CC8178', '8T6C'));
    end;

    [Test]
    procedure Same_SingleByteStreams()
    begin
        Same('4:101 769 120 |4:101 339 252 120 |', Chain('65CC8178', '8TDT'));
        Same('4:52325 30849 |4:101 204 129 120 |', Chain('65CC8178', '6TWT'));
        Same('4:101 339 252 120 |4:52325 30849 |', Chain('65CC8178', 'DT6T'));
    end;

    [Test]
    procedure Same_FreshVariable()
    var
        Blob: Record "KD Blob";
        InS: InStream;
        InS2: InStream;
    begin
        Put(Blob, '65D678');
        Stored(Blob);
        Make(Blob, InS, '6');
        Same('2:54885 ', One(InS, 'T'));
        Make(Blob, InS2, '8');
        Same('ERR', One(InS2, 'T'));
    end;

    [Test]
    procedure Same_EmptyBlob()
    begin
        Same('0:|0:|', Chain('', '8T6T'));
    end;

    // --- The kept decoder serves: BC's measured answers.

    [Test]
    procedure Served_Utf8ThenUtf16_ReadText()
    begin
        Same('4:101 769 120 |6:101 769 120 |', Chain('65CC8178', '8T6T'));
    end;

    [Test]
    procedure Served_Utf8ThenUtf16_ReadText_InvalidUtf8()
    begin
        Same('ERR|ERR|', Chain('65D678', '8T6T'));
    end;

    [Test]
    procedure Served_Utf16ThenUtf8_ReadText()
    begin
        Same('4:52325 30849 |6:52325 30849 |', Chain('65CC8178', '6T8T'));
    end;

    [Test]
    procedure Served_Utf16ThenUtf8_ReadText_OddBytes()
    begin
        Same('2:54885 |3:54885 |', Chain('65D678', '6T8T'));
    end;

    [Test]
    procedure Served_FirstRead_ReadTextLength1()
    begin
        Same('1:101 |6:101 769 120 |', Chain('65CC8178', '8L6T'));
    end;

    [Test]
    procedure Served_FirstRead_ReadText_Length()
    begin
        Same('5:101 769 120 |6:101 769 120 |', Chain('65CC8178', '8R6T'));
        Same('5:101 769 120 |6:101 769 120 |', Chain('65CC8178', '8N6T'));
    end;

    [Test]
    procedure Served_FirstRead_Utf16_Read()
    begin
        Same('6:52325 30849 |6:52325 30849 |', Chain('65CC8178', '6R8T'));
        Same('6:52325 30849 |6:52325 30849 |', Chain('65CC8178', '6N8T'));
    end;

    [Test]
    procedure Served_SecondRead_ReadTextLength1()
    begin
        Same('4:101 769 120 |2:101 |', Chain('65CC8178', '8T6L'));
        Same('4:52325 30849 |3:52325 |', Chain('65CC8178', '6T8L'));
    end;

    [Test]
    procedure Served_SecondRead_Read()
    begin
        Same('4:101 769 120 |8:101 769 120 |', Chain('65CC8178', '8T6R'));
        Same('4:52325 30849 |7:52325 30849 |', Chain('65CC8178', '6T8R'));
    end;

    [Test]
    procedure Served_SecondRead_ReadLength5()
    begin
        Same('4:101 769 120 |8:101 769 120 |', Chain('65CC8178', '8T6N'));
        Same('4:52325 30849 |7:52325 30849 |', Chain('65CC8178', '6T8N'));
    end;

    [Test]
    procedure Served_FirstDecoderWins_Chains()
    begin
        Same('2:54885 |3:54885 |2:54885 |', Chain('65D678', '6T8T6T'));
        Same('3:101 180 120 |ERR|ERR|ERR|', Chain('65D678', 'DT8T6T6T'));
    end;

    [Test]
    procedure Served_SingleByteStreamBetween()
    begin
        Same('ERR|3:101 214 120 |ERR|', Chain('65D678', '8TWT6T'));
        Same('2:54885 |3:101 214 120 |2:54885 |3:54885 |', Chain('65D678', '6TWT6T8T'));
    end;

    [Test]
    procedure Served_LinesOfOneStream()
    begin
        Same('1:97 |2:97 |2:98 |0:|', Chain('610A62', '8T6TTT'));
        Same('2:97 |1:97 |1:98 |0:|', Chain('61000A006200', '6T8TTT'));
    end;

    [Test]
    procedure Served_ReadAfterARaisingRead()
    begin
        Same('ERR|ERR|2:104 |0:|', Chain('E9006800', '8T6TTT'));
    end;

    [Test]
    procedure Served_OneByteLeft()
    begin
        Same('0:|0:|0:|0:|', Chain('41', '6T8TTT'));
    end;

    [Test]
    procedure Served_OtherBlob()
    var
        First: Record "KD Blob";
        Second: Record "KD Blob";
        InS: InStream;
    begin
        Put(First, '65D678');
        Put(Second, '61006200');
        Make(First, InS, '8');
        Same('ERR', One(InS, 'T'));
        Make(Second, InS, '6');
        Same('2:97 ', One(InS, 'T'));
    end;

    [Test]
    procedure Served_TemporaryRecord()
    var
        TempBlob: Record "KD Blob" temporary;
        InS: InStream;
    begin
        Put(TempBlob, '65CC8178');
        TempBlob.Insert();
        TempBlob.CalcFields(Data);
        Make(TempBlob, InS, '8');
        Same('4:101 769 120 ', One(InS, 'T'));
        Make(TempBlob, InS, '6');
        Same('6:101 769 120 ', One(InS, 'T'));
    end;

    [Test]
    procedure Served_Parameters()
    var
        Blob: Record "KD Blob";
        InS: InStream;
        InS2: InStream;
    begin
        Put(Blob, '65D678');
        Make(Blob, InS, '8');
        Same('ERR', One(InS, 'T'));
        Same('ERR', ByVar(InS, Blob));
        Make(Blob, InS2, '8');
        Same('ERR', One(InS2, 'T'));
        Same('ERR', ByValue(InS2, Blob));
    end;

    [Test]
    procedure Served_GlobalVariable()
    var
        Blob: Record "KD Blob";
    begin
        Put(Blob, '65D678');
        Make(Blob, GlobalIn, '8');
        Same('ERR', One(GlobalIn, 'T'));
        Make(Blob, GlobalIn, '6');
        Same('ERR', One(GlobalIn, 'T'));
    end;

    // --- BC decodes as the new stream says: main's answer is BC's.

    [Test]
    procedure Same_HalfCharacterAtTheEnd()
    begin
        Same('0:|0:|0:|0:|', Chain('00D8', '8T6TTT'));
    end;

    [Test]
    procedure Same_OneAsciiCharacterAsUtf16()
    var
        First: Record "KD Blob";
        Second: Record "KD Blob";
        InS: InStream;
    begin
        Put(First, '6162');
        Put(Second, '6100');
        Make(First, InS, '8');
        Same('2:97 98 ', One(InS, 'T'));
        Make(Second, InS, '6');
        Same('2:97 ', One(InS, 'T'));
    end;

    // --- BC differs or was not measured: the head keeps main's answer, and no mark.

    [Test]
    procedure Main_Clear()
    begin
        Same('2:54885 ', AfterClear());
    end;

    [Test]
    procedure Main_ReadAfterClearDoesNotDecide()
    var
        Blob: Record "KD Blob";
        InS: InStream;
    begin
        Put(Blob, '65CC8178');
        Stored(Blob);
        Make(Blob, InS, '8');
        Same('4:101 769 120 ', One(InS, 'T'));
        Clear(InS);
        Make(Blob, InS, '6');
        Same('4:52325 30849 ', One(InS, 'T'));
        // BC keeps UTF-8 from before the Clear.
        Make(Blob, InS, '8');
        Same('4:101 769 120 ', One(InS, 'T'));
    end;

    [Test]
    procedure Main_Assignment()
    var
        Blob: Record "KD Blob";
        InS: InStream;
        InS2: InStream;
    begin
        Put(Blob, '65D678');
        Stored(Blob);
        Make(Blob, InS, '8');
        Same('ERR', One(InS, 'T'));
        InS2 := InS;
        Make(Blob, InS2, '6');
        Same('2:54885 ', One(InS2, 'T'));
    end;

    [Test]
    procedure Main_ByteOrderMark()
    begin
        Same('2:97 98 |4:48111 25023 |', StoredChain('EFBBBF6162', '8T6T'));
    end;

    [Test]
    procedure Main_ZeroByteRead()
    begin
        Same('2:97 |6:97 98 |', StoredChain('61006200', '8R6R'));
    end;

    [Test]
    procedure Served_ReadTextLengths()
    begin
        Same('4:97 98 99 100 |4:97 98 |4:99 100 |0:|', StoredChain('61626364', '8T62TT'));
        Same('4:25185 25699 |6:25185 25699 |0:|0:|', Chain('61626364', '6T82TT'));
        Same('4:101 769 120 |6:101 769 120 |', Chain('65CC8178', '8T69'));
    end;

    [Test]
    procedure Served_ReadTextLengthsWithTheSameAnswer()
    begin
        Same('0:|0:|0:|', Chain('41', '6T8T2'));
        Same('0:|0:|0:|', Chain('41', '6T8T9'));
        Same('1:97 |2:97 |0:|', Chain('6100', '8T62T'));
    end;

    [Test]
    procedure Served_FirstReadIntoCodeDecides()
    var
        Blob: Record "KD Blob";
        InS: InStream;
    begin
        Put(Blob, '65CC8178');
        Make(Blob, InS, '8');
        One(InS, 'K');
        Make(Blob, InS, '6');
        Same('6:101 769 120 ', One(InS, 'T'));
    end;

    [Test]
    procedure Main_FirstReadLengthIntoCode()
    var
        Blob: Record "KD Blob";
        InS: InStream;
    begin
        // BC keeps the decoder of this read too; the runner gives main's answer.
        Put(Blob, '65CC8178');
        Make(Blob, InS, '6');
        One(InS, 'J');
        Put(Blob, '65CC8178');
        Make(Blob, InS, '8');
        Same('4:101 769 120 ', One(InS, 'T'));
    end;

    [Test]
    procedure Served_EarlierStreamMovedAfterItsRead()
    begin
        Same('4:101 769 120 |6:101 769 120 |', Chain('65CC8178', '8TP6T'));
        Same('4:101 769 120 |6:101 769 120 |', Chain('65CC8178', '8TQ6T'));
        Same('4:52325 30849 |6:52325 30849 |', Chain('65CC8178', '6TP8T'));
    end;

    [Test]
    procedure Same_EarlierStreamMovedBeforeAnyRead()
    begin
        Same('4:52325 30849 |', Chain('65CC8178', '8P6T'));
    end;

    [Test]
    procedure Served_FromTheMiddleOfACharacter()
    begin
        Same('4:101 769 120 |101:|4:769 120 |', Chain('65CC8178', '8T6ET'));
        Same('4:101 769 120 |101:|204:|ERR|', Chain('65CC8178', '8T6EET'));
        Same('4:101 769 120 |101:|204:|129:|2:120 |', Chain('65CC8178', '8T6EEET'));
        Same('4:52325 30849 |101:|3:33228 |', Chain('65CC8178', '6T8ET'));
        Same('4:52325 30849 |101:|204:|3:30849 |', Chain('65CC8178', '6T8EET'));
    end;

    [Test]
    procedure Served_FirstReadFromTheMiddleOfACharacter()
    begin
        Same('101:|204:|ERR|6:101 769 120 |', Chain('65CC8178', '8EET6T'));
        Same('101:|2:33228 |6:52325 30849 |', Chain('65CC8178', '6ET8T'));
    end;

    [Test]
    procedure Served_FromTheMiddleOfASurrogatePair()
    begin
        Same('6:55357 56832 97 |61:|5:216 25054 |', Chain('3DD800DE6100', '6T8ET'));
    end;

    [Test]
    procedure Main_BetweenTheHalvesOfASurrogatePair()
    begin
        Same('6:55357 56832 97 |61:|216:|ERR|', Chain('3DD800DE6100', '6T8EET'));
    end;

    [Test]
    procedure Main_FreshVariableAfterAKeptRead()
    var
        First: Record "KD Blob";
        Second: Record "KD Blob";
        InS: InStream;
        Fresh: InStream;
    begin
        Put(First, '65CC8178');
        Put(Second, '65CC8178');
        Make(First, InS, '8');
        Same('4:101 769 120 ', One(InS, 'T'));
        Make(Second, InS, '6');
        Same('6:101 769 120 ', One(InS, 'T'));
        // BC answers this; the runner refuses it as without a kept decoder.
        Make(Second, Fresh, '8');
        Same('4:101 769 120 ', One(Fresh, 'T'));
    end;

    [Test]
    procedure Main_ReadLengthCutsTheText()
    begin
        Same('4:97 98 99 100 |6:25185 25699 |', StoredChain('61626364', '8T6S'));
    end;

    [Test]
    procedure Main_ResetPosition()
    var
        Blob: Record "KD Blob";
        InS: InStream;
    begin
        Put(Blob, '61626364');
        Stored(Blob);
        Make(Blob, InS, '8');
        Same('4:97 98 99 100 ', One(InS, 'T'));
        Make(Blob, InS, '6');
        InS.ResetPosition();
        Same('4:25185 25699 ', One(InS, 'T'));
    end;

    local procedure AfterClear(): Text
    var
        Blob: Record "KD Blob";
        InS: InStream;
    begin
        Put(Blob, '65D678');
        Stored(Blob);
        Make(Blob, InS, '8');
        Same('ERR', One(InS, 'T'));
        Clear(InS);
        Make(Blob, InS, '6');
        exit(One(InS, 'T'));
    end;

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1, got %2', Expected, Actual);
    end;

    local procedure ByVar(var InS: InStream; var Blob: Record "KD Blob"): Text
    begin
        Make(Blob, InS, '6');
        exit(One(InS, 'T'));
    end;

    local procedure ByValue(InS: InStream; var Blob: Record "KD Blob"): Text
    begin
        Make(Blob, InS, '6');
        exit(One(InS, 'T'));
    end;

    // A ReadText after the BigText.Read: main refuses it, so this test stands last.
    [Test]
    procedure Refused_ReadTextAfterABigTextRead()
    begin
        Same('ERR|ERR|2:120 |', Chain('65D67878', '8T6GT'));
        Same('ERR|ERR|120:|', Chain('65D67878', '8T6GE'));
        Same('ERR|ERR|8:100 101 102 103 |', Chain('6162E96364656667', '8T6GT'));
    end;

    [Test]
    procedure Refused_AfterCutRead_8T6S6T()
    begin
        Same('refused', Chain('6162636465666768', '8T6S6T'));
    end;

    [Test]
    procedure Refused_AfterCutRead_8T6ST()
    begin
        Same('refused', Chain('6162636465666768', '8T6ST'));
    end;

    [Test]
    procedure Refused_AfterCutRead_8T8S6T()
    begin
        Same('refused', Chain('6162636465666768', '8T8S6T'));
    end;

    [Test]
    procedure Refused_AfterCutRead_6T8S8T()
    begin
        Same('refused', Chain('6162636465666768', '6T8S8T'));
    end;

    [Test]
    procedure Refused_AfterZeroByteRead_8T6R6T()
    begin
        Same('refused', Chain('6100620063006400', '8T6R6T'));
    end;

    [Test]
    procedure Refused_AfterZeroByteRead_8T8R6T()
    begin
        Same('refused', Chain('6100620063006400', '8T8R6T'));
    end;

    [Test]
    procedure Refused_AfterMovedStream_8T6PT6T()
    begin
        Same('refused', Chain('61626364', '8T6PT6T'));
    end;

    [Test]
    procedure Refused_AfterSwitchedReadIntoCode_8T6K6T()
    begin
        Same('refused', Chain('6162636465666768', '8T6K6T'));
    end;

    [Test]
    procedure Refused_AfterRaisingSwitchedRead_8T6RT()
    begin
        Same('refused', Chain('65D67878', '8T6RT'));
    end;

    [Test]
    procedure Refused_AfterRaisingSwitchedRead_8T6NT()
    begin
        Same('refused', Chain('65D67878', '8T6NT'));
    end;

    // No case measures the decoder after a ReadText with a length of 0 or less, or after a read of a stream whose owner is gone.
    [Test]
    procedure Refused_AfterLengthZero_8T6O6T()
    begin
        Same('refused', Chain('61626364', '8T6O6T'));
    end;

    [Test]
    procedure Main_AfterLengthZero_8T6O6T()
    begin
        Same('4:97 98 99 100 |ERR|4:25185 25699 |', StoredChain('61626364', '8T6O6T'));
    end;

    [Test]
    procedure Refused_AfterLengthZero_8T6OT()
    begin
        Same('refused', Chain('61626364', '8T6OT'));
    end;

    [Test]
    procedure Main_AfterLengthZero_8T6OT()
    begin
        Same('4:97 98 99 100 |ERR|4:25185 25699 |', StoredChain('61626364', '8T6OT'));
    end;

    [Test]
    procedure Refused_AfterLengthZero_8T8O6T()
    begin
        Same('refused', Chain('61626364', '8T8O6T'));
    end;

    [Test]
    procedure Main_AfterLengthZero_8T8O6T()
    begin
        Same('4:97 98 99 100 |ERR|4:25185 25699 |', StoredChain('61626364', '8T8O6T'));
    end;

    [Test]
    procedure Refused_AfterFirstLengthZero_8O6T8T()
    begin
        Same('refused', Chain('61626364', '8O6T8T'));
    end;

    [Test]
    procedure Main_AfterFirstLengthZero_8O6T8T()
    begin
        Same('ERR|4:25185 25699 |4:97 98 99 100 |', StoredChain('61626364', '8O6T8T'));
    end;

    [Test]
    procedure Refused_AfterLengthBelowZero_8T6I6T()
    begin
        Same('refused', Chain('61626364', '8T6I6T'));
    end;

    [Test]
    procedure Main_AfterLengthBelowZero_8T6I6T()
    begin
        Same('4:97 98 99 100 |ERR|4:25185 25699 |', StoredChain('61626364', '8T6I6T'));
    end;

    [Test]
    procedure Main_AfterReadOfAGoneStream_8TVN6T()
    begin
        Same('4:97 98 99 100 |0:|4:25185 25699 |', StoredChain('61626364', '8TVN6T'));
    end;

    // An MS-DOS stream does not drop the decoder, also with this read.
    [Test]
    procedure Served_LengthZeroOnASingleByteStream_8TMO6T()
    begin
        Same('4:97 98 99 100 |ERR|8:97 98 99 100 |', StoredChain('61626364', '8TMO6T'));
    end;

    // A stream on a Blob of a temporary record that is gone when this returns.
    local procedure Gone(var InS: InStream)
    var
        Old: Record "KD Blob" temporary;
        OutS: OutStream;
    begin
        Old.Data.CreateOutStream(OutS);
        OutS.WriteText('abcd');
        Old.Data.CreateInStream(InS, TextEncoding::UTF8);
    end;

    // A saved and fetched Blob: main refuses a switch on one a stream just wrote.
    local procedure Stored(var Blob: Record "KD Blob")
    var
        Old: Record "KD Blob";
    begin
        Old.DeleteAll();
        Blob.Insert();
        Blob.CalcFields(Data);
    end;

    local procedure Chain(Hex: Text; Steps: Text): Text
    var
        Blob: Record "KD Blob";
    begin
        Put(Blob, Hex);
        exit(RunSteps(Blob, Steps));
    end;

    local procedure StoredChain(Hex: Text; Steps: Text): Text
    var
        Blob: Record "KD Blob";
    begin
        Put(Blob, Hex);
        Stored(Blob);
        exit(RunSteps(Blob, Steps));
    end;

    local procedure RunSteps(var Blob: Record "KD Blob"; Steps: Text): Text
    var
        InS: InStream;
        Step: Text;
        R: Text;
        i: Integer;
    begin
        for i := 1 to StrLen(Steps) do begin
            Step := CopyStr(Steps, i, 1);
            // A digit 2 is a read; an encoding letter opens the stream again.
            if StrPos('D86MW', Step) > 0 then
                Make(Blob, InS, Step)
            else
                if Step = 'P' then
                    InS.ResetPosition()
                else
                    if Step = 'Q' then
                        InS.Position := 3
                    else
                        if Step = 'V' then
                            Gone(InS)
                        else
                            R += One(InS, Step) + '|';
        end;
        exit(R);
    end;

    local procedure One(var InS: InStream; Kind: Text): Text
    var
        Res: Text;
    begin
        if Kind = 'Z' then
            exit('-');
        if not TryRead(InS, Kind, Res) then
            exit('ERR');
        exit(Res);
    end;

    [TryFunction]
    local procedure TryRead(var InS: InStream; Kind: Text; var Res: Text)
    var
        Blob: Record "KD Blob";
        Big: BigText;
        OutS: OutStream;
        Back: Text;
        Cd: Code[250];
        B: Byte;
        N: Integer;
    begin
        case Kind of
            'T':
                N := InS.ReadText(Back);
            'L':
                N := InS.ReadText(Back, 1);
            'O':
                N := InS.ReadText(Back, 0);
            'I':
                N := InS.ReadText(Back, -1);
            '2':
                N := InS.ReadText(Back, 2);
            '9':
                N := InS.ReadText(Back, 100);
            'K':
                begin
                    N := InS.Read(Cd);
                    Back := Cd;
                end;
            'J':
                begin
                    N := InS.Read(Cd, 100);
                    Back := Cd;
                end;
            'R':
                N := InS.Read(Back);
            'N':
                N := InS.Read(Back, 5);
            'S':
                N := InS.Read(Back, 2);
            'E':
                begin
                    InS.Read(B);
                    N := B;
                end;
            'G':
                begin
                    Big.Read(InS);
                    Big.GetSubText(Back, 1);
                end;
            'C':
                begin
                    Blob.Data.CreateOutStream(OutS);
                    CopyStream(OutS, InS);
                    N := Blob.Data.Length();
                end;
        end;
        Res := Format(N) + ':' + Codes(Back);
    end;

    local procedure Make(var Blob: Record "KD Blob"; var InS: InStream; Encoding: Text)
    begin
        case Encoding of
            'D':
                Blob.Data.CreateInStream(InS);
            '8':
                Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
            '6':
                Blob.Data.CreateInStream(InS, TextEncoding::UTF16);
            'M':
                Blob.Data.CreateInStream(InS, TextEncoding::MSDos);
            'W':
                Blob.Data.CreateInStream(InS, TextEncoding::Windows);
        end;
    end;

    local procedure Put(var Blob: Record "KD Blob"; Hex: Text)
    var
        OutS: OutStream;
        B: Byte;
        i: Integer;
    begin
        Clear(Blob);
        Blob.Data.CreateOutStream(OutS);
        for i := 1 to StrLen(Hex) div 2 do begin
            B := HexVal(CopyStr(Hex, 2 * i - 1, 1)) * 16 + HexVal(CopyStr(Hex, 2 * i, 1));
            OutS.Write(B);
        end;
    end;

    local procedure HexVal(C: Text): Integer
    var
        Digits: Text;
    begin
        Digits := '0123456789ABCDEF';
        exit(StrPos(Digits, C) - 1);
    end;

    local procedure Codes(T: Text): Text
    var
        R: Text;
        U: Integer;
        i: Integer;
    begin
        for i := 1 to StrLen(T) do begin
            U := T[i];
            R += Format(U) + ' ';
        end;
        exit(R);
    end;
}
