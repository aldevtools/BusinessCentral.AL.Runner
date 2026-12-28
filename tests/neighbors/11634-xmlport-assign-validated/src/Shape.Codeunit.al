codeunit 50113 "NB Shape"
{
    // One import into empty tables; the answer is the trace, then the rows.
    procedure Import(Port: Integer; Doc: Text; FieldName: Text; Mode: Integer): Text
    var
        Row: Record "NB Row";
        Rel: Record "NB Rel";
        BaseRow: Record "NB Base Row";
        TempRow: Record "NB Row" temporary;
        TempDoc: Record "NB Doc";
        Log: Codeunit "NB Log";
        OutS: OutStream;
        InS: InStream;
        Result: Text;
    begin
        Row.DeleteAll();
        BaseRow.DeleteAll();
        Rel.DeleteAll();
        Rel.Code := 'R1';
        Rel.Insert();
        TempDoc.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        OutS.WriteText(Doc);
        TempDoc.Data.CreateInStream(InS, TextEncoding::UTF8);
        Log.Reset(FieldName, Mode);
        case Mode of
            -1:
                Xmlport.Import(Port, InS, TempRow);
            -2:
                if not TryImport(Port, InS) then
                    Log.Add('false ' + GetLastErrorText());
            else
                Xmlport.Import(Port, InS);
        end;
        Result := Log.Get() + '## ';
        if Row.FindSet() then
            repeat
                Result += Format(Row.Id) + '/' + Row.Txt + '/' + Format(Row.Num) + '/' + Format(Row.Tim, 0, 9) + '/' + Row.Rel + '/' + Row.Own + '; ';
            until Row.Next() = 0;
        if BaseRow.FindSet() then
            repeat
                Result += Format(BaseRow.Id) + '/' + BaseRow.Txt + '/' + BaseRow.Rel + '; ';
            until BaseRow.Next() = 0;
        if Rel.Get('I1') then
            Result += 'I1';
        exit(Result);
    end;

    // The documents, one after the other, into one variable of "NB Break Again".
    procedure ImportAgain(Docs: List of [Text]): Text
    var
        Row: Record "NB Row";
        TempDoc: Record "NB Doc";
        Log: Codeunit "NB Log";
        Port: XmlPort "NB Break Again";
        OutS: OutStream;
        InS: InStream;
        Doc: Text;
        Result: Text;
    begin
        Row.DeleteAll();
        Log.Reset('', 0);
        foreach Doc in Docs do begin
            Clear(TempDoc.Data);
            TempDoc.Data.CreateOutStream(OutS, TextEncoding::UTF8);
            OutS.WriteText(Doc);
            TempDoc.Data.CreateInStream(InS, TextEncoding::UTF8);
            Port.SetSource(InS);
            Port.Import();
        end;
        Result := Log.Get() + '## ';
        if Row.FindSet() then
            repeat
                Result += Format(Row.Id) + '/' + Row.Txt + '; ';
            until Row.Next() = 0;
        exit(Result);
    end;

    [TryFunction]
    local procedure TryImport(Port: Integer; var InS: InStream)
    begin
        Xmlport.Import(Port, InS);
    end;

    procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('got <%1>', Actual);
    end;
}
