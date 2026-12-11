// Neighbors of the InStream's place after a CopyStream with a Count from an InStream into an OutStream of the same Blob (corpus PR 1978
// ImageHandlerSelfCopyAfterCount.al, al-runner issue 10021): the Counts, the Blob lengths and the holders its cells measured, and one
// Blob length the cells did not measure (the rule extends across the lengths), and two Counts it did not (refused).
codeunit 72998 "NB10021 Count Position"
{
    Subtype = Test;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    // Seeds a temporary row's Blob, creates the InStream, then the OutStream, writes 'X' when asked and copies Count bytes.
    local procedure Temp(Content: Text; Written: Boolean; Count: Integer): Text
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
        Eos: Boolean;
        Position: Integer;
    begin
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText(Content);
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        if Written then
            OutStr.WriteText('X');
        CopyStream(OutStr, InStr, Count);
        Eos := InStr.EOS();
        Position := InStr.Position();
        exit(Format(Eos) + '|' + Format(Position) + '|' + Format(Holder.Data.Length()));
    end;

    // Measured (AfterCount_*, the 6-byte Blob, Count 4 and 5): the place is p + 2n, past the end of the Blob for both.
    [Test]
    procedure InStreamAfter_Count4_SixBytes()
    begin
        Expect('Yes|9|8', Temp('abcdef', false, 4));
    end;

    [Test]
    procedure InStreamAfter_Count5_SixBytes()
    begin
        Expect('Yes|11|10', Temp('abcdef', false, 5));
    end;

    // Measured: the 10-byte Blob, Counts 3 to 5, from 0, where the copy ends inside the Blob for 3 and 4.
    [Test]
    procedure InStreamAfter_Count3_TenBytes_EndsInside()
    begin
        Expect('No|7|10', Temp('abcdefghij', false, 3));
    end;

    [Test]
    procedure InStreamAfter_Count4_TenBytes_EndsInside()
    begin
        Expect('No|9|10', Temp('abcdefghij', false, 4));
    end;

    [Test]
    procedure InStreamAfter_Count5_TenBytes_EndsAtEnd()
    begin
        Expect('Yes|11|10', Temp('abcdefghij', false, 5));
    end;

    // Measured: after WriteText('X') the copy starts at 1 (the 10-byte Blob, Count 3: Xbcdbcdhij).
    [Test]
    procedure InStreamAfter_Count3_TenBytes_AfterWriteText_EndsInside()
    begin
        Expect('No|8|10', Temp('abcdefghij', true, 3));
    end;

    // Measured: the 6-byte Blob after WriteText('X'), Count 5: Xbcdefbcdef, 11 bytes.
    [Test]
    procedure InStreamAfter_Count5_SixBytes_AfterWriteText()
    begin
        Expect('Yes|12|11', Temp('abcdef', true, 5));
    end;

    // Not a cell: a Blob of 33 bytes, Count 3. The rule of the cells (the place is p + 2n whatever the Count and the length) is
    // served for it; the entry says so.
    [Test]
    procedure InStreamAfter_Count3_ThirtyThreeBytes_RuleNotCell()
    begin
        Expect('No|7|33', Temp('abcdefghijklmnopqrstuvwxyz0123456', false, 3));
    end;

    // Refused: Counts 3 to 5 are the cells'; where the copy writes and where the InStream stands for a Count of 2 or 6 within the Blob
    // is not measured (the entry says so).
    [Test]
    procedure InStreamAfter_Count2_SixBytes_NotMeasured()
    begin
        Expect('No|5|8', Temp('abcdef', false, 2));
    end;

    [Test]
    procedure InStreamAfter_Count6_TenBytes_NotMeasured()
    begin
        Expect('No|13|16', Temp('abcdefghij', false, 6));
    end;
}
