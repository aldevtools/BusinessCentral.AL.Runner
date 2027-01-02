// InStream globals, and locals of triggers and tables, whose kept decoder the runner does not follow: each test has main's
// answer on both sides. The bytes are 65 CC 81 78: UTF-8 reads 101 769 120, UTF-16 reads 52325 30849.
tableextension 78624 "KD Blob Ext" extends "KD Blob"
{
    procedure Utf16ThenUtf8() Res: Text
    var
        InS: InStream;
    begin
        Data.CreateInStream(InS, TextEncoding::UTF16);
        InS.ReadText(Res);
        CalcFields(Data);
        Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(Res);
    end;
}

codeunit 78622 "KD Store"
{
    trigger OnRun()
    var
        Blob: Record "KD Blob";
        LocalIn: InStream;
    begin
        Blob.Get(1);
        Blob.CalcFields(Data);
        Blob.Data.CreateInStream(LocalIn, TextEncoding::UTF16);
        LocalIn.ReadText(LastText);
        Blob.Get(1);
        Blob.CalcFields(Data);
        Blob.Data.CreateInStream(LocalIn, TextEncoding::UTF8);
        LocalIn.ReadText(LastText);
    end;

    var
        InS: InStream;
        LastText: Text;

    procedure Last(): Text
    begin
        exit(LastText);
    end;

    procedure Read(Utf16: Boolean): Text
    var
        Blob: Record "KD Blob";
        Res: Text;
    begin
        Blob.Get(1);
        Blob.CalcFields(Data);
        if Utf16 then
            Blob.Data.CreateInStream(InS, TextEncoding::UTF16)
        else
            Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
        InS.ReadText(Res);
        exit(Res);
    end;
}

codeunit 78623 "KD Global Tests"
{
    Subtype = Test;

    var
        Store: Codeunit "KD Store";
        A: InStream;
        B: InStream;
        Several: array[2] of InStream;
        Blob: Record "KD Blob";

    [Test]
    procedure Main_AfterClearAll()
    begin
        Save();
        Same('101 769 120 ', Read(A, false));
        ClearAll();
        Same('52325 30849 ', Read(A, true));
        Same('101 769 120 ', Read(A, false));
    end;

    [Test]
    procedure Main_OtherGlobalAfterClearAll()
    begin
        Save();
        Same('101 769 120 ', Read(A, false));
        ClearAll();
        Same('52325 30849 ', Read(B, true));
        Same('101 769 120 ', Read(B, false));
    end;

    [Test]
    procedure Main_ArrayElement()
    begin
        Save();
        Same('52325 30849 ', Read(Several[1], true));
        Same('101 769 120 ', Read(Several[1], false));
    end;

    [Test]
    procedure Main_GlobalOfAHeldCodeunit()
    var
        Shared: Codeunit "KD Store";
    begin
        Save();
        Shared := Store;
        Same('101 769 120 ', Codes(Store.Read(false)));
        ClearAll();
        Same('52325 30849 ', Codes(Shared.Read(true)));
        Same('101 769 120 ', Codes(Shared.Read(false)));
    end;

    [Test]
    procedure Main_SwitchedReadTextIntoCode()
    var
        InS: InStream;
        C: Code[20];
    begin
        Save();
        Same('101 769 120 ', Read(InS, false));
        Open(InS, true);
        InS.ReadText(C);
        Same('52325 30849 ', Codes(C));
        Open(InS, true);
        InS.ReadText(C);
        Same('52325 30849 ', Codes(C));
    end;

    [Test]
    procedure Main_FirstReadTextIntoCode()
    var
        InS: InStream;
        C: Code[20];
    begin
        Save();
        Open(InS, false);
        InS.ReadText(C);
        Same('52325 30849 ', Read(InS, true));
    end;

    [Test]
    procedure Main_LocalOfATrigger()
    var
        Runs: Codeunit "KD Store";
    begin
        Save();
        Runs.Run();
        Same('101 769 120 ', Codes(Runs.Last()));
    end;

    [Test]
    procedure Main_LocalOfATableProcedure()
    var
        Blob: Record "KD Blob";
    begin
        Save();
        Blob.Get(1);
        Blob.CalcFields(Data);
        Same('101 769 120 ', Codes(Blob.Utf16ThenUtf8()));
    end;

    [Test]
    procedure Main_XmlReadFromAfterClearAll()
    var
        Doc: XmlDocument;
    begin
        Save();
        Same('101 769 120 ', Read(A, false));
        ClearAll();
        if XmlDocument.ReadFrom(A, Doc) then
            Error('read a document');
    end;

    [Test]
    procedure Main_HttpContentAfterClearAll()
    var
        Content: HttpContent;
    begin
        Save();
        Same('101 769 120 ', Read(A, false));
        ClearAll();
        asserterror Content.WriteFrom(A);
    end;

    local procedure Save()
    var
        Blob: Record "KD Blob";
        OutS: OutStream;
        C: Text;
    begin
        Blob.DeleteAll();
        Blob.Id := 1;
        Blob.Data.CreateOutStream(OutS, TextEncoding::UTF8);
        C := 'e x';
        C[2] := 769;
        OutS.WriteText(C);
        Blob.Insert();
    end;

    local procedure Read(var InS: InStream; Utf16: Boolean): Text
    var
        Res: Text;
    begin
        Open(InS, Utf16);
        InS.ReadText(Res);
        exit(Codes(Res));
    end;

    local procedure Open(var InS: InStream; Utf16: Boolean)
    begin
        Blob.Get(1);
        Blob.CalcFields(Data);
        if Utf16 then
            Blob.Data.CreateInStream(InS, TextEncoding::UTF16)
        else
            Blob.Data.CreateInStream(InS, TextEncoding::UTF8);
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

    local procedure Same(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1, got %2', Expected, Actual);
    end;
}
