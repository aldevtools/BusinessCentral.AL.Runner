// Query.SaveAsCsv against main: OutStreams 1 or 2 x the stream of each save (older 1, newer 2) x Blob or File x saves before the
// last one x a write, a File.Seek or a new CreateOutStream between. S<n> saves and W<n> writes through stream n, N<n> creates
// stream n anew, K is File.Seek(0). A test name reads <B|F><streams>_<steps>. Each test ends in an error with the length. The
// rows main refuses run last: a refused test flags every later test of its codeunit.
codeunit 79617 "WDE Two Saves"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test] procedure B1_S1() begin Blob(1, 'S1'); end;
    [Test] procedure B1_S1_S1() begin Blob(1, 'S1,S1'); end;
    [Test] procedure B1_S1_S1_S1() begin Blob(1, 'S1,S1,S1'); end;
    [Test] procedure B1_S1_N1_S1() begin Blob(1, 'S1,N1,S1'); end;
    [Test] procedure B1_S1_N1_W1_S1() begin Blob(1, 'S1,N1,W1,S1'); end;
    [Test] procedure B1_S1_W1_N1_S1() begin Blob(1, 'S1,W1,N1,S1'); end;
    [Test] procedure B2_S1() begin Blob(2, 'S1'); end;
    [Test] procedure B2_S2() begin Blob(2, 'S2'); end;
    [Test] procedure B2_S1_S1() begin Blob(2, 'S1,S1'); end;
    [Test] procedure B2_S1_S2() begin Blob(2, 'S1,S2'); end;
    [Test] procedure B2_S2_S1() begin Blob(2, 'S2,S1'); end;
    [Test] procedure B2_S2_S2() begin Blob(2, 'S2,S2'); end;
    [Test] procedure B2_S1_S1_S1() begin Blob(2, 'S1,S1,S1'); end;
    [Test] procedure B2_S1_S2_S1() begin Blob(2, 'S1,S2,S1'); end;
    [Test] procedure B2_S2_S1_S2() begin Blob(2, 'S2,S1,S2'); end;
    [Test] procedure B2_S2_S2_S1() begin Blob(2, 'S2,S2,S1'); end;
    [Test] procedure B2_S1_S1_S2() begin Blob(2, 'S1,S1,S2'); end;
    [Test] procedure B2_S2_S1_S1() begin Blob(2, 'S2,S1,S1'); end;
    [Test] procedure B2_S1_N2_S2() begin Blob(2, 'S1,N2,S2'); end;
    [Test] procedure B2_S1_N2_S1() begin Blob(2, 'S1,N2,S1'); end;
    [Test] procedure B2_S1_N2_W2_S2() begin Blob(2, 'S1,N2,W2,S2'); end;
    [Test] procedure B2_S1_N2_W2_S1() begin Blob(2, 'S1,N2,W2,S1'); end;
    [Test] procedure B2_S1_W1_N2_S2() begin Blob(2, 'S1,W1,N2,S2'); end;
    [Test] procedure F1_S1() begin OnFile(1, 'S1'); end;
    [Test] procedure F1_K_S1() begin OnFile(1, 'K,S1'); end;
    [Test] procedure F1_S1_S1() begin OnFile(1, 'S1,S1'); end;
    [Test] procedure F1_S1_K_S1() begin OnFile(1, 'S1,K,S1'); end;
    [Test] procedure F1_S1_K_S1_S1() begin OnFile(1, 'S1,K,S1,S1'); end;
    [Test] procedure F2_S1_S2() begin OnFile(2, 'S1,S2'); end;
    [Test] procedure F2_S2_S1() begin OnFile(2, 'S2,S1'); end;
    [Test] procedure F2_S1_K_S2() begin OnFile(2, 'S1,K,S2'); end;
    [Test] procedure F2_S2_K_S1() begin OnFile(2, 'S2,K,S1'); end;
    [Test] procedure B1_W1_S1() begin Blob(1, 'W1,S1'); end;
    [Test] procedure B1_S1_W1_S1() begin Blob(1, 'S1,W1,S1'); end;
    [Test] procedure B1_S1_S1_W1_S1() begin Blob(1, 'S1,S1,W1,S1'); end;
    [Test] procedure B2_W1_S2() begin Blob(2, 'W1,S2'); end;
    [Test] procedure B2_W2_S1() begin Blob(2, 'W2,S1'); end;
    [Test] procedure B2_S1_W1_S1() begin Blob(2, 'S1,W1,S1'); end;
    [Test] procedure B2_S1_W1_S2() begin Blob(2, 'S1,W1,S2'); end;
    [Test] procedure B2_S1_W2_S1() begin Blob(2, 'S1,W2,S1'); end;
    [Test] procedure B2_S1_W2_S2() begin Blob(2, 'S1,W2,S2'); end;
    [Test] procedure B2_S2_W1_S1() begin Blob(2, 'S2,W1,S1'); end;
    [Test] procedure B2_S2_W1_S2() begin Blob(2, 'S2,W1,S2'); end;
    [Test] procedure B2_S2_W2_S1() begin Blob(2, 'S2,W2,S1'); end;
    [Test] procedure B2_S2_W2_S2() begin Blob(2, 'S2,W2,S2'); end;
    [Test] procedure B2_S1_S2_W1_S2() begin Blob(2, 'S1,S2,W1,S2'); end;
    [Test] procedure B2_S2_S1_W2_S1() begin Blob(2, 'S2,S1,W2,S1'); end;
    [Test] procedure B2_S1_S2_W2_S2() begin Blob(2, 'S1,S2,W2,S2'); end;
    [Test] procedure F1_W1_S1() begin OnFile(1, 'W1,S1'); end;
    [Test] procedure F1_S1_W1_S1() begin OnFile(1, 'S1,W1,S1'); end;
    [Test] procedure F1_S1_K_W1_S1() begin OnFile(1, 'S1,K,W1,S1'); end;
    [Test] procedure F2_W2_S1() begin OnFile(2, 'W2,S1'); end;
    [Test] procedure F2_S1_K_W2_S1() begin OnFile(2, 'S1,K,W2,S1'); end;

    local procedure Blob(Streams: Integer; Steps: Text)
    var
        Rec: Record "WDE Rec" temporary;
        Q: Query "WDE Query";
        First: OutStream;
        Second: OutStream;
        Step: Text;
    begin
        Rec.Data.CreateOutStream(First);
        if Streams = 2 then
            Rec.Data.CreateOutStream(Second);
        foreach Step in Steps.Split(',') do
            case Step of
                'S1':
                    Q.SaveAsCsv(First);
                'S2':
                    Q.SaveAsCsv(Second);
                'W1':
                    First.WriteText('Z');
                'W2':
                    Second.WriteText('Z');
                'N1':
                    Rec.Data.CreateOutStream(First);
                'N2':
                    Rec.Data.CreateOutStream(Second);
            end;
        Error('served, length %1', Rec.Data.Length);
    end;

    local procedure OnFile(Streams: Integer; Steps: Text)
    var
        Q: Query "WDE Query";
        F: File;
        First: OutStream;
        Second: OutStream;
        Path: Text;
        Step: Text;
    begin
        Path := TemporaryPath() + 'wde-two-saves.bin';
        if File.Exists(Path) then
            File.Erase(Path);
        F.WriteMode(true);
        F.Create(Path);
        F.CreateOutStream(First);
        if Streams = 2 then
            F.CreateOutStream(Second);
        foreach Step in Steps.Split(',') do
            case Step of
                'S1':
                    Q.SaveAsCsv(First);
                'S2':
                    Q.SaveAsCsv(Second);
                'W1':
                    First.WriteText('Z');
                'W2':
                    Second.WriteText('Z');
                'K':
                    F.Seek(0);
            end;
        Error('served, length %1', F.Len);
    end;
}
