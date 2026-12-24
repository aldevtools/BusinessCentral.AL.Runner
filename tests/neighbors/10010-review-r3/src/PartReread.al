table 50102 "EER Head"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Saves; Boolean) { }
    }
    keys { key(PK; "Code") { } }
}

table 50103 "EER Line"
{
    fields
    {
        field(1; "Head Code"; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Note; Text[30]) { }
        field(4; WrNote; Boolean)
        {
            trigger OnValidate()
            var
                Db: Record "EER Line";
            begin
                Db.Get("Head Code", "Line No.");
                Db.Note := 'trigger';
                Db.Modify();
                Error('');
            end;
        }
    }
    keys { key(PK; "Head Code", "Line No.") { } }
}

page 50102 "EER Lines"
{
    PageType = ListPart;
    SourceTable = "EER Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { }
                field(Note; Rec.Note) { }
                field(WrNote; Rec.WrNote) { }
            }
        }
    }
}

page 50103 "EER Head Doc"
{
    PageType = Document;
    SourceTable = "EER Head";

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { }
            field(Saves; Rec.Saves)
            {
                trigger OnValidate()
                begin
                    CurrPage.SaveRecord();
                end;
            }
            part(Lines; "EER Lines")
            {
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }
}

codeunit 50102 "EER Part Tests"
{
    Subtype = Test;

    var
        NotStored: Label 'stored: %1', Locked = true;

    [Test]
    procedure PartRowModified_HostSaveRecordReadsAgain_EditSaved()
    var
        Head: Record "EER Head";
        Line: Record "EER Line";
        Doc: TestPage "EER Head Doc";
        No: Integer;
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Head."Code" := 'H';
        Head.Insert();
        for No := 1 to 2 do begin
            Line.Init();
            Line."Head Code" := 'H';
            Line."Line No." := No;
            Line.Insert();
        end;
        Doc.OpenEdit();
        Doc.First();
        Doc.Lines.First();
        Doc.Lines.WrNote.SetValue(true);
        Doc.Saves.SetValue(true);
        Doc.Lines.Note.SetValue('typed');
        Doc.Close();
        Line.Get('H', 1);
        if Line.Note <> 'typed' then
            Error(NotStored, Line.Note);
    end;
}
