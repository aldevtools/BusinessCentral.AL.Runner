table 50100 "EER Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Note; Text[30]) { }
        field(3; Data; Blob) { }
        field(4; Quiet; Boolean)
        {
            trigger OnValidate()
            begin
                Error('');
            end;
        }
        field(5; WrNote; Boolean)
        {
            trigger OnValidate()
            var
                Db: Record "EER Row";
            begin
                Db.Get("Code");
                Db.Note := 'trigger';
                Db.Modify();
                Error('');
            end;
        }
        field(6; WrData; Boolean)
        {
            trigger OnValidate()
            var
                Db: Record "EER Row";
                Out: OutStream;
            begin
                Db.Get("Code");
                Db.Data.CreateOutStream(Out);
                Out.WriteText('changed');
                Db.Modify();
                Error('');
            end;
        }
    }
    keys { key(PK; "Code") { } }
}

page 50100 "EER Doc"
{
    PageType = Document;
    SourceTable = "EER Row";

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { }
            field(Note; Rec.Note) { }
            field(Quiet; Rec.Quiet) { }
            field(WrNote; Rec.WrNote) { }
            field(WrData; Rec.WrData) { }
        }
    }
}

codeunit 50100 "EER Tests"
{
    Subtype = Test;

    var
        NotStored: Label 'stored: %1', Locked = true;

    local procedure Seed()
    var
        Row: Record "EER Row";
        Out: OutStream;
        No: Integer;
    begin
        Row.DeleteAll();
        for No := 1 to 2 do begin
            Row.Init();
            Row."Code" := Format(No);
            Row.Data.CreateOutStream(Out);
            Out.WriteText('seed');
            Row.Insert();
        end;
    end;

    local procedure OpenOnFirst(var Doc: TestPage "EER Doc")
    begin
        Seed();
        Doc.OpenEdit();
        Doc.First();
    end;

    local procedure CheckNote(Expected: Text)
    var
        Row: Record "EER Row";
    begin
        Row.Get('1');
        if Row.Note <> Expected then
            Error(NotStored, Row.Note);
    end;

    [Test]
    procedure BlobRow_QuietEnd_NoWrite_NextEditSaved()
    var
        Doc: TestPage "EER Doc";
    begin
        OpenOnFirst(Doc);
        Doc.Quiet.SetValue(true);
        Doc.Note.SetValue('typed');
        Doc.Close();
        CheckNote('typed');
    end;

    [Test]
    procedure BlobRow_QuietEnd_RowModified_SaveRefused()
    var
        Doc: TestPage "EER Doc";
    begin
        OpenOnFirst(Doc);
        Doc.WrNote.SetValue(true);
        Doc.Note.SetValue('typed');
        Doc.Close();
        CheckNote('typed');
    end;

    [Test]
    procedure BlobRow_QuietEnd_OnlyBlobModified_SaveRefused()
    var
        Doc: TestPage "EER Doc";
    begin
        OpenOnFirst(Doc);
        Doc.WrData.SetValue(true);
        Doc.Note.SetValue('typed');
        Doc.Close();
        CheckNote('typed');
    end;

    [Test]
    procedure BlobRow_RowModified_LeftAndReadAgain_EditSaved()
    var
        Doc: TestPage "EER Doc";
    begin
        OpenOnFirst(Doc);
        Doc.WrNote.SetValue(true);
        Doc.Next();
        Doc.Previous();
        Doc.Note.SetValue('typed');
        Doc.Close();
        CheckNote('typed');
    end;
}
