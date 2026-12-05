// Neighbors of CopyStream from an InStream into an OutStream of the same Blob for the holders and the InStream afterwards
// (corpus PR 1978 ImageHandlerSelfCopyHolders.al, al-runner issue 10021). A stored row (read with and without CalcFields), a
// temporary row, CalcFields between CreateInStream and CreateOutStream, and the copied-from InStream after the copy. A test
// that checks a measured value raises an error naming the value it saw, so a difference to main shows in the table.
codeunit 72994 "NB10021 Holders"
{
    Subtype = Test;

    local procedure Seed(var Row: Record "NB10021 Stored"; CalcFirst: Boolean)
    var
        Stored: Record "NB10021 Stored";
        OutStr: OutStream;
    begin
        Stored.DeleteAll();
        Stored.Code := 'A';
        Stored.Data.CreateOutStream(OutStr);
        OutStr.WriteText('abcdef');
        Stored.Insert();
        Row.Get('A');
        if CalcFirst then
            Row.CalcFields(Data);
    end;

    local procedure Content(var Row: Record "NB10021 Stored"): Text
    var
        InStr: InStream;
        Text: Text;
    begin
        Row.CalcFields(Data);
        Row.Data.CreateInStream(InStr);
        InStr.ReadText(Text);
        exit(Format(Row.Data.Length()) + ':' + Text);
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    // Measured (ImageHandlerSelfCopyHolders.al StoredRows_Copy): a stored row read with CalcFields doubles its bytes.
    [Test]
    procedure StoredRow_CalcFields_Copy()
    var
        Row: Record "NB10021 Stored";
        InStr: InStream;
        OutStr: OutStream;
    begin
        Seed(Row, true);
        Row.Data.CreateInStream(InStr);
        Row.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Expect('12:abcdefabcdef', Content(Row));
    end;

    // Measured (StoredRows_CopyCount3): 3 bytes written at 3.
    [Test]
    procedure StoredRow_CalcFields_CopyCount3()
    var
        Row: Record "NB10021 Stored";
        InStr: InStream;
        OutStr: OutStream;
    begin
        Seed(Row, true);
        Row.Data.CreateInStream(InStr);
        Row.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr, 3);
        Expect('6:abcabc', Content(Row));
    end;

    // Measured (StoredRowGet_CopyCount3_Error): a stored row read without CalcFields holds no bytes; a count of 3 raises.
    [Test]
    procedure StoredRow_Get_CopyCount3_Error()
    var
        Row: Record "NB10021 Stored";
        InStr: InStream;
        OutStr: OutStream;
    begin
        Seed(Row, false);
        Row.Data.CreateInStream(InStr);
        Row.Data.CreateOutStream(OutStr);
        asserterror CopyStream(OutStr, InStr, 3);
        Expect('An invalid length 3 was specified in stream function. 0 was expected.', GetLastErrorText());
    end;

    // Measured (CalcFieldsBetween_Copy, the stored rows): CalcFields between CreateInStream and CreateOutStream, the Blob doubles.
    [Test]
    procedure StoredRow_CalcFieldsBetween_Copy()
    var
        Row: Record "NB10021 Stored";
        InStr: InStream;
        OutStr: OutStream;
    begin
        Seed(Row, true);
        Row.Data.CreateInStream(InStr);
        Row.CalcFields(Data);
        Row.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Expect('12:abcdefabcdef', Content(Row));
    end;

    // Measured (CalcFieldsBetween_Copy, the temporary row): the temporary row's CalcFields leaves the position behind, 6 bytes.
    [Test]
    procedure TempRow_CalcFieldsBetween_Copy()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
        Text: Text;
    begin
        Holder.Insert();
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText('abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.CalcFields(Data);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        Holder.CalcFields(Data);
        Holder.Data.CreateInStream(InStr);
        InStr.ReadText(Text);
        Expect('6:abcdef', Format(Holder.Data.Length()) + ':' + Text);
    end;

    // Measured (InStreamAfter_FullCopy_TempHolders): the copied-from InStream stands at the end of the Blob after a full copy.
    [Test]
    procedure InStreamAfter_FullCopy_AtEnd()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
        Text: Text;
    begin
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText('abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr);
        InStr.ReadText(Text);
        Expect('Yes||13', Format(InStr.EOS) + '|' + Text + '|' + Format(InStr.Position));
    end;

    // Measured (InStreamAfter_CopyCount3_TempHolders): after a count of 3 that wrote up to the end, EOS Yes, Position 7.
    [Test]
    procedure InStreamAfter_CopyCount3_AtEnd()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
        Text: Text;
    begin
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText('abcdef');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        CopyStream(OutStr, InStr, 3);
        InStr.ReadText(Text);
        Expect('Yes||7', Format(InStr.EOS) + '|' + Text + '|' + Format(InStr.Position));
    end;

    // Main's result kept: a count copy that ends inside the Blob (WriteText('X') first) is measured for the Blob, not for the
    // InStream's place afterwards; it moves on by the count as on main.
    [Test]
    procedure InStreamAfter_CopyCount3_EndsInside_KeepsMain()
    var
        Holder: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
        Text: Text;
    begin
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText('abcdefghij');
        Holder.Data.CreateInStream(InStr);
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText('X');
        CopyStream(OutStr, InStr, 3);
        InStr.ReadText(Text);
        Error('%1|%2|%3', Format(InStr.EOS), Text, Holder.Data.Length());
    end;
}
