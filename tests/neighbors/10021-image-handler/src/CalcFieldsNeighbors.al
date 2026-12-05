// Neighbors of CopyStream into the same Blob when CalcFields or Modify of the record runs at one place between the streams (corpus
// PR 1978 ImageHandlerSelfCopyCalcFields.al, al-runner issue 10021). Kind: 1 a temporary row, 2 a stored row read with Get and
// CalcFields, 3 a stored row read with Get only. Place: 1 CalcFields before CreateInStream, 2 between the streams, 3 after
// CreateOutStream, 4 after WriteText('X'), 5 Modify after CreateOutStream (the cells' places; a test says when it is none of them).
// A test that is no cell raises an error naming what it saw, so a difference to main shows in the table.
codeunit 72999 "NB10021 Calc Fields"
{
    Subtype = Test;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;

    local procedure Seed(Kind: Integer; var TempRow: Record "NB10021 Holder" temporary; var DbRow: Record "NB10021 Stored")
    var
        Stored: Record "NB10021 Stored";
        OutStr: OutStream;
    begin
        if Kind = 1 then begin
            TempRow.Data.CreateOutStream(OutStr);
            OutStr.WriteText('abcdef');
            TempRow.Insert();
            exit;
        end;
        Stored.DeleteAll();
        Stored.Code := 'A';
        Stored.Data.CreateOutStream(OutStr);
        OutStr.WriteText('abcdef');
        Stored.Insert();
        DbRow.Get('A');
        if Kind = 2 then
            DbRow.CalcFields(Data);
    end;

    local procedure CalcRow(Kind: Integer; var TempRow: Record "NB10021 Holder" temporary; var DbRow: Record "NB10021 Stored")
    begin
        if Kind = 1 then
            TempRow.CalcFields(Data)
        else
            DbRow.CalcFields(Data);
    end;

    local procedure Run(Kind: Integer; Place: Integer; Count: Integer): Text
    var
        TempRow: Record "NB10021 Holder" temporary;
        DbRow: Record "NB10021 Stored";
        InStr: InStream;
        Check: InStream;
        OutStr: OutStream;
        Text: Text;
        Eos: Boolean;
        Position: Integer;
        Length: Integer;
    begin
        Seed(Kind, TempRow, DbRow);
        if Place = 1 then
            CalcRow(Kind, TempRow, DbRow);
        if Kind = 1 then
            TempRow.Data.CreateInStream(InStr)
        else
            DbRow.Data.CreateInStream(InStr);
        if Place = 2 then
            CalcRow(Kind, TempRow, DbRow);
        if Kind = 1 then
            TempRow.Data.CreateOutStream(OutStr)
        else
            DbRow.Data.CreateOutStream(OutStr);
        if Place = 3 then
            CalcRow(Kind, TempRow, DbRow);
        if Place = 5 then
            if Kind = 1 then
                TempRow.Modify()
            else
                DbRow.Modify();
        if Place = 4 then begin
            OutStr.WriteText('X');
            CalcRow(Kind, TempRow, DbRow);
        end;
        if Count = 0 then
            CopyStream(OutStr, InStr)
        else
            CopyStream(OutStr, InStr, Count);
        Eos := InStr.EOS();
        Position := InStr.Position();
        if Kind = 1 then begin
            Length := TempRow.Data.Length();
            TempRow.Data.CreateInStream(Check);
        end else begin
            Length := DbRow.Data.Length();
            DbRow.Data.CreateInStream(Check);
        end;
        Check.ReadText(Text);
        exit(Format(Eos) + '|' + Format(Position) + '|' + Format(Length) + '|' + Text);
    end;

    // Measured (CalcFieldsAfterOutStream_Copy_TempRow, CalcFieldsAfterWriteText_Copy_TempRow): the temporary row's CalcFields after
    // the OutStream leaves the Blob as it is and the InStream where the copy would have left it.
    [Test]
    procedure TempRow_CalcFieldsAfterOutStream_Whole()
    begin
        Expect('Yes|13|6|abcdef', Run(1, 3, 0));
    end;

    [Test]
    procedure TempRow_CalcFieldsAfterOutStream_Count3()
    begin
        Expect('Yes|7|6|abcdef', Run(1, 3, 3));
    end;

    [Test]
    procedure TempRow_CalcFieldsAfterWriteText_Whole()
    begin
        Expect('Yes|12|6|Xbcdef', Run(1, 4, 0));
    end;

    [Test]
    procedure TempRow_CalcFieldsAfterWriteText_Count3()
    begin
        Expect('Yes|8|6|Xbcdef', Run(1, 4, 3));
    end;

    // Main's result kept: the temporary row's CalcFields after an InStream that was created after the OutStream (no cell: the cells
    // create it first). The shared position stays the one the OutStream set; the copy is main's.
    [Test]
    procedure TempRow_InStreamAfterOutStream_CalcFields_KeepsMain()
    var
        TempRow: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
        Text: Text;
    begin
        TempRow.Data.CreateOutStream(OutStr);
        OutStr.WriteText('abcdef');
        TempRow.Insert();
        TempRow.Data.CreateOutStream(OutStr);
        TempRow.Data.CreateInStream(InStr);
        TempRow.CalcFields(Data);
        CopyStream(OutStr, InStr);
        TempRow.Data.CreateInStream(InStr);
        InStr.ReadText(Text);
        Error('%1|%2', Text, TempRow.Data.Length());
    end;

    // Main's result kept: FieldRef.CalcField of the temporary row after the OutStream (the cells call Record.CalcFields).
    [Test]
    procedure TempRow_FieldRefCalcField_AfterOutStream_KeepsMain()
    var
        TempRow: Record "NB10021 Holder" temporary;
        RecRef: RecordRef;
        FldRef: FieldRef;
        InStr: InStream;
        OutStr: OutStream;
        Text: Text;
    begin
        TempRow.Data.CreateOutStream(OutStr);
        OutStr.WriteText('abcdef');
        TempRow.Insert();
        TempRow.Data.CreateInStream(InStr);
        TempRow.Data.CreateOutStream(OutStr);
        RecRef.GetTable(TempRow);
        FldRef := RecRef.Field(2);
        FldRef.CalcField();
        CopyStream(OutStr, InStr);
        TempRow.Data.CreateInStream(InStr);
        InStr.ReadText(Text);
        Error('%1|%2|%3', Text, TempRow.Data.Length(), InStr.Position());
    end;

    // Measured (CalcFieldsAfterWriteText_Copy_StoredRowGetCalcFields): the CalcFields reads the row again, the X is gone.
    [Test]
    procedure StoredRowGetCalcFields_CalcFieldsAfterWriteText_Whole()
    begin
        Expect('Yes|12|11|abcdefbcdef', Run(2, 4, 0));
    end;

    [Test]
    procedure StoredRowGetCalcFields_CalcFieldsAfterWriteText_Count3()
    begin
        Expect('Yes|8|7|abcdbcd', Run(2, 4, 3));
    end;

    // Measured (CalcFieldsAfterOutStream_Copy_StoredRowGet, CalcFieldsAfterWriteText_Copy_StoredRowGet): the CalcFields loads the Blob.
    [Test]
    procedure StoredRowGet_CalcFieldsAfterOutStream_Whole()
    begin
        Expect('Yes|13|12|abcdefabcdef', Run(3, 3, 0));
    end;

    [Test]
    procedure StoredRowGet_CalcFieldsAfterWriteText_Whole()
    begin
        Expect('Yes|12|11|abcdefbcdef', Run(3, 4, 0));
    end;

    [Test]
    procedure StoredRowGet_CalcFieldsAfterWriteText_Count3()
    begin
        Expect('Yes|8|7|abcdbcd', Run(3, 4, 3));
    end;

    // Measured (ModifyAfterOutStream_Copy_StoredRowGetCalcFields): Modify after the OutStream of a stored row read with Get and
    // CalcFields changes nothing.
    [Test]
    procedure StoredRowGetCalcFields_ModifyAfterOutStream_Whole()
    begin
        Expect('Yes|13|12|abcdefabcdef', Run(2, 5, 0));
    end;

    // Measured (ModifyAfterOutStream_Copy_StoredRowGet): a stored row read with Get only has no bytes after Modify; the whole copy
    // writes nothing and ends at Position 1.
    [Test]
    procedure StoredRowGet_ModifyAfterOutStream_Whole()
    begin
        Expect('Yes|1|0|', Run(3, 5, 0));
    end;

    // Measured (ModifyAfterOutStream_Copy_StoredRowGet, count 3): the copy of 3 bytes raises the invalid length error.
    [Test]
    procedure StoredRowGet_ModifyAfterOutStream_Count3_Error()
    begin
        asserterror Run(3, 5, 3);
        Expect('An invalid length 3 was specified in stream function. 0 was expected.', GetLastErrorText());
    end;

    // Refused: the Blob length after that error. BC gives 12 with no bytes, a Linux host effect that the Windows nightly check has
    // not measured. The test is no Expect: on main it fails with what main saw, on head the runner refuses the shape.
    [Test]
    procedure StoredRowGet_ModifyAfterOutStream_Count3_LengthAfterError_Refused()
    var
        DbRow: Record "NB10021 Stored";
        TempRow: Record "NB10021 Holder" temporary;
        InStr: InStream;
        OutStr: OutStream;
    begin
        Seed(3, TempRow, DbRow);
        DbRow.Data.CreateInStream(InStr);
        DbRow.Data.CreateOutStream(OutStr);
        DbRow.Modify();
        asserterror CopyStream(OutStr, InStr, 3);
        Error('%1|%2', GetLastErrorText(), DbRow.Data.Length());
    end;
}
