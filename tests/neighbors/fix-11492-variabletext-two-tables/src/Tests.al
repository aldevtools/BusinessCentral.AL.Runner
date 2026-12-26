codeunit 78950 "NB XT Tests"
{
    Subtype = Test;

    local procedure Seed(Heads: Integer; Lines: Integer)
    var
        H: Record "PR Head";
        C: Record "PR Line";
        i: Integer;
    begin
        H.DeleteAll();
        C.DeleteAll();
        for i := 1 to Heads do begin
            H.Id := i;
            H.Name := 'N' + Format(i);
            H.Insert();
            if i <= Lines then begin
            C.Id := i * 10;
            C.ParentId := i;
            C.Note := 'a';
            C.Insert();
            C.Id := i * 10 + 1;
            C.Note := 'b';
            C.Insert();
            end;
        end;
    end;

    local procedure Show(T: Text): Text
    var
        Cr: Text[1];
        Lf: Text[1];
    begin
        Cr[1] := 13;
        Lf[1] := 10;
        exit(T.Replace(Cr, '\r').Replace(Lf, '\n'));
    end;

    [Test]
    procedure EqualFieldRecordSep()
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(2, 2);
        TempBlob.CreateOutStream(O);
        Xmlport.Export(Xmlport::"PR EqualFieldRecordSep", O);
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 bytes=%2', All, TempBlob.Length());
    end;

    [Test]
    procedure OneBadTableSeparator()
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(2, 0);
        TempBlob.CreateOutStream(O);
        Xmlport.Export(Xmlport::"PR OneBadTableSeparator", O);
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 bytes=%2', All, TempBlob.Length());
    end;

    [Test]
    procedure OneOnceText()
    var
        P: XmlPort "PR OneOnceText";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 3);
        TempBlob.CreateOutStream(O);
        P.SetDestination(O);
        P.Export();
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 log=%2', All, P.GetLog());
    end;

    [Test]
    procedure LinkedOnceField()
    var
        P: XmlPort "PR LinkedOnceField";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 3);
        TempBlob.CreateOutStream(O);
        P.SetDestination(O);
        P.Export();
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 log=%2', All, P.GetLog());
    end;

    [Test]
    procedure UnlinkedOnceField()
    var
        P: XmlPort "PR UnlinkedOnceField";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 3);
        TempBlob.CreateOutStream(O);
        P.SetDestination(O);
        P.Export();
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 log=%2', All, P.GetLog());
    end;

    [Test]
    procedure LineOnceField()
    var
        P: XmlPort "PR LineOnceField";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 3);
        TempBlob.CreateOutStream(O);
        P.SetDestination(O);
        P.Export();
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 log=%2', All, P.GetLog());
    end;

    [Test]
    procedure BothOnceField()
    var
        P: XmlPort "PR BothOnceField";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 3);
        TempBlob.CreateOutStream(O);
        P.SetDestination(O);
        P.Export();
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 log=%2', All, P.GetLog());
    end;

    [Test]
    procedure NestedHeadOnce()
    var
        P: XmlPort "PR NestedHeadOnce";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 3);
        TempBlob.CreateOutStream(O);
        P.SetDestination(O);
        P.Export();
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 log=%2', All, P.GetLog());
    end;

    [Test]
    procedure NestedLineOnce()
    var
        P: XmlPort "PR NestedLineOnce";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 3);
        TempBlob.CreateOutStream(O);
        P.SetDestination(O);
        P.Export();
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 log=%2', All, P.GetLog());
    end;

    [Test]
    procedure SkipFirst()
    var
        P: XmlPort "PR SkipFirst";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 3);
        TempBlob.CreateOutStream(O);
        P.SetDestination(O);
        P.Export();
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 log=%2', All, P.GetLog());
    end;

    [Test]
    procedure BreakFirst()
    var
        P: XmlPort "PR BreakFirst";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 3);
        TempBlob.CreateOutStream(O);
        P.SetDestination(O);
        P.Export();
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 log=%2', All, P.GetLog());
    end;

    [Test]
    procedure FixedOne()
    var
        P: XmlPort "PR FixedOne";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 3);
        TempBlob.CreateOutStream(O);
        P.SetDestination(O);
        P.Export();
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 log=%2', All, P.GetLog());
    end;

    [Test]
    procedure FixedLinked()
    var
        P: XmlPort "PR FixedLinked";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 3);
        TempBlob.CreateOutStream(O);
        P.SetDestination(O);
        P.Export();
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 log=%2', All, P.GetLog());
    end;

    [Test]
    procedure FixedSkip()
    var
        P: XmlPort "PR FixedSkip";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 3);
        TempBlob.CreateOutStream(O);
        P.SetDestination(O);
        P.Export();
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 log=%2', All, P.GetLog());
    end;

    [Test]
    procedure NestedChildless()
    var
        P: XmlPort "PR NestedChildless";
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 2);
        TempBlob.CreateOutStream(O);
        P.SetDestination(O);
        P.Export();
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 log=%2', All, P.GetLog());
    end;

    [Test]
    procedure TextColumnSkip()
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 3);
        TempBlob.CreateOutStream(O);
        Xmlport.Export(Xmlport::"PR TextColumnSkip", O);
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 bytes=%2', All, TempBlob.Length());
    end;

    [Test]
    procedure TextColumnBreak()
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 3);
        TempBlob.CreateOutStream(O);
        Xmlport.Export(Xmlport::"PR TextColumnBreak", O);
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 bytes=%2', All, TempBlob.Length());
    end;

    [Test]
    procedure TextColumnQuit()
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(3, 3);
        TempBlob.CreateOutStream(O);
        Xmlport.Export(Xmlport::"PR TextColumnQuit", O);
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 bytes=%2', All, TempBlob.Length());
    end;

    [Test]
    procedure NestedOmittedColumn()
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(2, 2);
        TempBlob.CreateOutStream(O);
        Xmlport.Export(Xmlport::"PR NestedOmittedColumn", O);
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 bytes=%2', All, TempBlob.Length());
    end;

    [Test]
    procedure EqualSepEmptyPair()
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(0, 0);
        TempBlob.CreateOutStream(O);
        Xmlport.Export(Xmlport::"PR EqualSepEmptyPair", O);
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 bytes=%2', All, TempBlob.Length());
    end;

    [Test]
    procedure SecondEmpty()
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(2, 0);
        TempBlob.CreateOutStream(O);
        Xmlport.Export(Xmlport::"PR SecondEmpty", O);
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 bytes=%2', All, TempBlob.Length());
    end;

    [Test]
    procedure SetTableSepSibling()
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(2, 2);
        TempBlob.CreateOutStream(O);
        Xmlport.Export(Xmlport::"PR SetTableSepSibling", O);
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 bytes=%2', All, TempBlob.Length());
    end;

    [Test]
    procedure SetTableSepNested()
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(1, 1);
        TempBlob.CreateOutStream(O);
        Xmlport.Export(Xmlport::"PR SetTableSepNested", O);
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 bytes=%2', All, TempBlob.Length());
    end;

    [Test]
    procedure ChildlessRecordSepSet()
    var
        TempBlob: Codeunit "Temp Blob";
        O: OutStream;
        I: InStream;
        L: Text;
        All: Text;
    begin
        Seed(2, 1);
        TempBlob.CreateOutStream(O);
        Xmlport.Export(Xmlport::"PR ChildlessRecordSepSet", O);
        TempBlob.CreateInStream(I, TextEncoding::UTF8);
        while not I.EOS do begin
            I.ReadText(L);
            All += L + '|';
        end;
        Error('data=%1 bytes=%2', All, TempBlob.Length());
    end;
}
