// The temporary row's CalcFields between CreateInStream and CreateOutStream (corpus PR 1978 ImageHandlerSelfCopyHolders.al).
// Its own codeunit: no refused test runs before it on main, so main's result of this clean pass is not flagged.
codeunit 72995 "NB10021 Temp Row"
{
    Subtype = Test;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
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

    // Not served (review r7 H1): the cells of the ReadText-to-end rule measure a Temp Blob codeunit and a NavApp.GetResource stream.
    // The Blob field of a temporary record that is no Temp Blob is another source: main's result stays, the first Read at the end
    // answers 0.
    [Test]
    procedure TemporaryRecordBlob_ReadText_ThenReadByte_NotServed()
    var
        Holder: Record "NB10021 Holder" temporary;
        OutStr: OutStream;
        InStr: InStream;
        Line: Text;
        B: Byte;
    begin
        Holder.Data.CreateOutStream(OutStr);
        OutStr.WriteText('Hello from packaged resource');
        Holder.Data.CreateInStream(InStr);
        InStr.ReadText(Line);
        Expect('Yes', Format(InStr.EOS()));
        Expect('29', Format(InStr.Position()));
        B := 77;
        InStr.Read(B);
        Expect('0', Format(B));
        Expect('Yes', Format(InStr.EOS()));
    end;
}
