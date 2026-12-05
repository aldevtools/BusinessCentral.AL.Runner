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
}
