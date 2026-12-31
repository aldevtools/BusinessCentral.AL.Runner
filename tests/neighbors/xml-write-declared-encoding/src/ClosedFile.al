// A File that Query.SaveAsCsv wrote into: content x OutStreams x InStream x the next call. A test name reads
// <content>_<streams>_<InStream>_<next call>: Empty or Filled File; One or Two OutStreams; NoIn, InBefore or InAfter the save.
// The next call goes through the first stream, with two streams through the second. Each test ends in an error that says what the
// File holds, so that main and head can be compared where no cell knows BC's bytes.
codeunit 79616 "WDE Closed File"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Writers: Codeunit "WDE Two Streams";

    [Test]
    procedure Empty_One_NoIn_Text() begin Run('C1,W1'); end;

    [Test]
    procedure Empty_One_NoIn_Document() begin Run('C1,D1'); end;

    [Test]
    procedure Empty_One_NoIn_Csv() begin Run('C1,C1'); end;

    [Test]
    procedure Empty_One_NoIn_Seek() begin Run('C1,S,W1'); end;

    [Test]
    procedure Empty_One_NoIn_Close() begin Run('C1,X,W1'); end;

    [Test]
    procedure Empty_One_InBefore_Text() begin Run('I,C1,W1'); end;

    [Test]
    procedure Empty_One_InBefore_Document() begin Run('I,C1,D1'); end;

    [Test]
    procedure Empty_One_InBefore_Csv() begin Run('I,C1,C1'); end;

    [Test]
    procedure Empty_One_InBefore_Seek() begin Run('I,C1,S,W1'); end;

    [Test]
    procedure Empty_One_InBefore_Close() begin Run('I,C1,X,W1'); end;

    [Test]
    procedure Empty_One_InBefore_Read() begin Run('I,C1,R'); end;

    [Test]
    procedure Empty_One_InAfter_Text() begin Run('C1,I,W1'); end;

    [Test]
    procedure Empty_One_InAfter_Document() begin Run('C1,I,D1'); end;

    [Test]
    procedure Empty_One_InAfter_Csv() begin Run('C1,I,C1'); end;

    [Test]
    procedure Empty_One_InAfter_Seek() begin Run('C1,I,S,W1'); end;

    [Test]
    procedure Empty_One_InAfter_Close() begin Run('C1,I,X,W1'); end;

    [Test]
    procedure Empty_One_InAfter_Read() begin Run('C1,I,R'); end;

    [Test]
    procedure Filled_One_NoIn_Text() begin Run('F,C1,W1'); end;

    [Test]
    procedure Filled_One_NoIn_Document() begin Run('F,C1,D1'); end;

    [Test]
    procedure Filled_One_NoIn_Seek() begin Run('F,C1,S,W1'); end;

    [Test]
    procedure Filled_One_NoIn_Close() begin Run('F,C1,X,W1'); end;

    [Test]
    procedure Filled_One_InBefore_Text() begin Run('F,I,C1,W1'); end;

    [Test]
    procedure Filled_One_InBefore_Document() begin Run('F,I,C1,D1'); end;

    [Test]
    procedure Filled_One_InBefore_Seek() begin Run('F,I,C1,S,W1'); end;

    [Test]
    procedure Filled_One_InBefore_Close() begin Run('F,I,C1,X,W1'); end;

    [Test]
    procedure Filled_One_InBefore_Read() begin Run('F,I,C1,R'); end;

    [Test]
    procedure Filled_One_InAfter_Text() begin Run('F,C1,I,W1'); end;

    [Test]
    procedure Filled_One_InAfter_Document() begin Run('F,C1,I,D1'); end;

    [Test]
    procedure Filled_One_InAfter_Seek() begin Run('F,C1,I,S,W1'); end;

    [Test]
    procedure Filled_One_InAfter_Close() begin Run('F,C1,I,X,W1'); end;

    [Test]
    procedure Filled_One_InAfter_Read() begin Run('F,C1,I,R'); end;

    [Test]
    procedure Empty_Two_NoIn_Text() begin Run('O,C1,W2'); end;

    [Test]
    procedure Empty_Two_NoIn_Document() begin Run('O,C1,D2'); end;

    [Test]
    procedure Empty_Two_NoIn_Csv() begin Run('O,C1,C2'); end;

    [Test]
    procedure Empty_Two_NoIn_Seek() begin Run('O,C1,S,W2'); end;

    [Test]
    procedure Empty_Two_NoIn_Close() begin Run('O,C1,X,W2'); end;

    [Test]
    procedure Empty_Two_InBefore_Text() begin Run('O,I,C1,W2'); end;

    [Test]
    procedure Empty_Two_InBefore_Document() begin Run('O,I,C1,D2'); end;

    [Test]
    procedure Empty_Two_InBefore_Csv() begin Run('O,I,C1,C2'); end;

    [Test]
    procedure Empty_Two_InBefore_Seek() begin Run('O,I,C1,S,W2'); end;

    [Test]
    procedure Empty_Two_InBefore_Close() begin Run('O,I,C1,X,W2'); end;

    [Test]
    procedure Empty_Two_InBefore_Read() begin Run('O,I,C1,R'); end;

    [Test]
    procedure Empty_Two_InAfter_Text() begin Run('O,C1,I,W2'); end;

    [Test]
    procedure Empty_Two_InAfter_Document() begin Run('O,C1,I,D2'); end;

    [Test]
    procedure Empty_Two_InAfter_Csv() begin Run('O,C1,I,C2'); end;

    [Test]
    procedure Empty_Two_InAfter_Seek() begin Run('O,C1,I,S,W2'); end;

    [Test]
    procedure Empty_Two_InAfter_Close() begin Run('O,C1,I,X,W2'); end;

    [Test]
    procedure Empty_Two_InAfter_Read() begin Run('O,C1,I,R'); end;

    [Test]
    procedure Filled_Two_NoIn_Text() begin Run('F,O,C1,W2'); end;

    [Test]
    procedure Filled_Two_NoIn_Document() begin Run('F,O,C1,D2'); end;

    [Test]
    procedure Filled_Two_NoIn_Seek() begin Run('F,O,C1,S,W2'); end;

    [Test]
    procedure Filled_Two_NoIn_Close() begin Run('F,O,C1,X,W2'); end;

    [Test]
    procedure Filled_Two_InBefore_Text() begin Run('F,O,I,C1,W2'); end;

    [Test]
    procedure Filled_Two_InBefore_Document() begin Run('F,O,I,C1,D2'); end;

    [Test]
    procedure Filled_Two_InBefore_Seek() begin Run('F,O,I,C1,S,W2'); end;

    [Test]
    procedure Filled_Two_InBefore_Close() begin Run('F,O,I,C1,X,W2'); end;

    [Test]
    procedure Filled_Two_InBefore_Read() begin Run('F,O,I,C1,R'); end;

    [Test]
    procedure Filled_Two_InAfter_Text() begin Run('F,O,C1,I,W2'); end;

    [Test]
    procedure Filled_Two_InAfter_Document() begin Run('F,O,C1,I,D2'); end;

    [Test]
    procedure Filled_Two_InAfter_Seek() begin Run('F,O,C1,I,S,W2'); end;

    [Test]
    procedure Filled_Two_InAfter_Close() begin Run('F,O,C1,I,X,W2'); end;

    [Test]
    procedure Filled_Two_InAfter_Read() begin Run('F,O,C1,I,R'); end;

    // A File closed by the save, then opened or created again: a new stream writes.
    [Test]
    procedure Reopened_Text() begin Run('C1,N,W1'); end;

    [Test]
    procedure Recreated_Text() begin Run('C1,Y,W1'); end;

    // The stream made before the save writes into the File opened again.
    [Test]
    procedure Reopened_OldStream() begin Run('C1,Q,W1'); end;

    // Main refuses the tests below.
    // A second save into a File with old content.
    [Test]
    procedure Filled_One_NoIn_Csv() begin Run('F,C1,C1'); end;

    [Test]
    procedure Filled_One_InBefore_Csv() begin Run('F,I,C1,C1'); end;

    [Test]
    procedure Filled_One_InAfter_Csv() begin Run('F,C1,I,C1'); end;

    [Test]
    procedure Filled_Two_NoIn_Csv() begin Run('F,O,C1,C2'); end;

    [Test]
    procedure Filled_Two_InBefore_Csv() begin Run('F,O,I,C1,C2'); end;

    [Test]
    procedure Filled_Two_InAfter_Csv() begin Run('F,O,C1,I,C2'); end;

    // Seek behind the save: main's answer from there on, also for a declaration main refuses (issue 12506).
    [Test]
    procedure Seeked_NewStream_Declared() begin Run('C1,S,O,Dw2'); end;

    [Test]
    procedure Seeked_OldStream_Declared() begin Run('C1,S,Dw1'); end;

    [Test]
    procedure Seeked_NewStream_SecondSave() begin Run('C1,S,O,C2,W2'); end;

    // The stream made before the save, behind Close and Open: main's answer (issue 12506).
    [Test]
    procedure Reopened_ReadOnly_OldStream() begin Run('C1,QR,W1,I,R'); end;

    [Test]
    procedure Reopened_OldStream_NewStream() begin Run('C1,Q,W1,O,W2'); end;

    [Test]
    procedure Reopened_NewStream_OldStream() begin Run('C1,Q,O,W2,W1'); end;

    [Test]
    procedure Reopened_OldStream_Integer() begin Run('C1,Q,B1'); end;

    [Test]
    procedure Reopened_OldStream_TextThenInteger() begin Run('C1,Q,W1,B1'); end;

    // A stream made after the save, and the length behind one. Main and head refuse both, so they stand
    // last: no other test runs behind them.
    [Test]
    procedure Closed_NewStream_Text() begin Run('C1,O,W2'); end;

    [Test]
    procedure Closed_NewStream_Len() begin Run('C1,O,L'); end;

    // A save behind written content is refused, so each use behind it does not run.
    [Test]
    procedure Written_Save_Integer() begin Run('W1,C1,B1'); end;

    [Test]
    procedure Written_Save_Len() begin Run('W1,C1,L'); end;

    [Test]
    procedure Written_Save_Seek() begin Run('W1,C1,S,W1'); end;

    [Test]
    procedure Written_Save_Close() begin Run('W1,C1,X,W1'); end;

    local procedure Run(Steps: Text)
    var
        F: File;
        First: OutStream;
        Second: OutStream;
        InS: InStream;
        Path: Text;
        Step: Text;
        Read: Text;
    begin
        Path := TemporaryPath() + 'wde-closed.bin';
        if File.Exists(Path) then
            File.Erase(Path);
        F.WriteMode(true);
        F.Create(Path);
        if Steps.StartsWith('F') then begin
            F.CreateOutStream(First);
            First.WriteText('OLD-CONTENT-OF-THE-FILE-THAT-IS-LONGER-THAN-THE-CSV');
            F.Close();
            F.Open(Path);
        end;
        F.CreateOutStream(First);
        foreach Step in Steps.Split(',') do
            case Step of
                'F':
                    ;
                'O':
                    F.CreateOutStream(Second);
                'I':
                    F.CreateInStream(InS);
                'S':
                    F.Seek(0);
                'X':
                    F.Close();
                'R':
                    InS.ReadText(Read);
                'N':
                    begin
                        F.Close();
                        F.Open(Path);
                        F.CreateOutStream(First);
                    end;
                'Y':
                    begin
                        F.Close();
                        F.Create(Path);
                        F.CreateOutStream(First);
                    end;
                'Q':
                    begin
                        F.Close();
                        F.Open(Path);
                    end;
                'QR':
                    begin
                        F.Close();
                        F.WriteMode(false);
                        F.Open(Path);
                    end;
                'B1':
                    Writers.Write('B', First);
                'Dw1':
                    Writers.Write('Dw', First);
                'Dw2':
                    Writers.Write('Dw', Second);
                'L':
                    Read := Format(F.Len);
                'W1':
                    Writers.Write('Z', First);
                'W2':
                    Writers.Write('Z', Second);
                'D1':
                    Writers.Write('D8', First);
                'D2':
                    Writers.Write('D8', Second);
                'C1':
                    Writers.Write('QC', First);
                'C2':
                    Writers.Write('QC', Second);
            end;
        // Closing a closed File does nothing.
        F.Close();
        F.Open(Path);
        F.CreateInStream(InS);
        Error('%1 gives read <<%2>> file <<%3>>', Steps, Read, Writers.Dump(InS));
    end;
}
