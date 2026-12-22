// Review round 1 (MED 2): Media.ImportFile and MediaSet.ImportFile read a file, as File does
// (al-language-onprem/streams/media/MediaFiles.al:92 Media_ImportFile_ExportFile, :216 MediaSet_ImportFile_ExportFile).
table 97920 "NBO Row"
{
    fields
    {
        field(1; K; Integer) { }
        field(2; Pic; Media) { }
        field(3; Pics; MediaSet) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

codeunit 97921 "NBO Refuse"
{
    procedure Stop()
    var
        D: Date;
    begin
        // A closing date plus 2 is refused mid-run by the runner (closing_date_days.rs); BC returns a date.
        D := ClosingDate(DMY2Date(31, 12, 2025));
        D := D + 2;
    end;

    procedure Path(): Text
    begin
        exit(TemporaryPath() + 'nbo-reach-file.jpg');
    end;

    procedure WriteFile()
    var
        F: File;
        OutS: OutStream;
    begin
        F.Create(Path());
        F.CreateOutStream(OutS);
        OutS.WriteText('not a picture');
        F.Close();
    end;
}

// The earlier test is stopped and then writes the file (BC writes it); the later test imports it into a Media.
codeunit 97922 "NBO File Then Media Import"
{
    Subtype = Test;

    [Test]
    procedure StoppedThenWritesTheFile()
    var
        Refuse: Codeunit "NBO Refuse";
    begin
        Refuse.Stop();
        Refuse.WriteFile();
    end;

    [Test]
    procedure ImportsTheFileIntoAMedia()
    var
        Row: Record "NBO Row";
        Refuse: Codeunit "NBO Refuse";
    begin
        Row.Pic.ImportFile(Refuse.Path(), 'desc');
    end;
}

// The same, into a MediaSet.
codeunit 97923 "NBO File Then MediaSet Import"
{
    Subtype = Test;

    [Test]
    procedure StoppedThenWritesTheFile()
    var
        Refuse: Codeunit "NBO Refuse";
    begin
        Refuse.Stop();
        Refuse.WriteFile();
    end;

    [Test]
    procedure ImportsTheFileIntoAMediaSet()
    var
        Row: Record "NBO Row";
        Refuse: Codeunit "NBO Refuse";
    begin
        Row.Pics.ImportFile(Refuse.Path(), 'desc');
    end;
}

// Control: the earlier test is stopped and writes no file; the later Media import fails as on main.
codeunit 97924 "NBO Nothing Then Media Import"
{
    Subtype = Test;

    [Test]
    procedure StoppedAndWritesNothing()
    var
        Refuse: Codeunit "NBO Refuse";
    begin
        Refuse.Stop();
    end;

    [Test]
    procedure ImportsAMissingFile()
    var
        Row: Record "NBO Row";
        Refuse: Codeunit "NBO Refuse";
    begin
        Row.Pic.ImportFile(Refuse.Path() + '.missing', 'desc');
    end;
}

// The earlier test is stopped and then exports a MediaSet to files (BC writes them); the later test looks for the file.
codeunit 97925 "NBO MediaSet Export Then File"
{
    Subtype = Test;

    [Test]
    procedure StoppedThenExportsTheSet()
    var
        Row: Record "NBO Row";
        Refuse: Codeunit "NBO Refuse";
    begin
        Refuse.Stop();
        if Row.Pics.ExportFile(Refuse.Path()) = 0 then;
    end;

    [Test]
    procedure FindsTheExportedFile()
    var
        Refuse: Codeunit "NBO Refuse";
    begin
        if not File.Exists(Refuse.Path() + '-1') then
            Error('no exported file');
    end;
}

// Passes on both binaries, so the two runs can be compared.
codeunit 97926 "NBO Passes"
{
    Subtype = Test;

    [Test]
    procedure Passes()
    begin
    end;
}
