table 50101 "EER TF Row"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Note; Text[30]) { }
        field(3; Filt; TableFilter) { }
        field(4; Quiet; Boolean)
        {
            trigger OnValidate()
            begin
                Error('');
            end;
        }
        field(5; WrFilt; Boolean)
        {
            trigger OnValidate()
            var
                Db: Record "EER TF Row";
            begin
                Db.Get("Code");
                Evaluate(Db.Filt, 'EER TF Row: Note=b*');
                Db.Modify();
                Error('');
            end;
        }
    }
    keys { key(PK; "Code") { } }
}

page 50101 "EER TF Doc"
{
    PageType = Document;
    SourceTable = "EER TF Row";

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { }
            field(Note; Rec.Note) { }
            field(Quiet; Rec.Quiet) { }
            field(WrFilt; Rec.WrFilt) { }
        }
    }
}

codeunit 50101 "EER TF Tests"
{
    Subtype = Test;

    var
        NotStored: Label 'stored: %1', Locked = true;

    local procedure OpenOnFirst(var Doc: TestPage "EER TF Doc")
    var
        Row: Record "EER TF Row";
        No: Integer;
    begin
        Row.DeleteAll();
        for No := 1 to 2 do begin
            Row.Init();
            Row."Code" := Format(No);
            Evaluate(Row.Filt, 'EER TF Row: Note=a*');
            Row.Insert();
        end;
        Doc.OpenEdit();
        Doc.First();
    end;

    local procedure CheckNote(Expected: Text)
    var
        Row: Record "EER TF Row";
    begin
        Row.Get('1');
        if Row.Note <> Expected then
            Error(NotStored, Row.Note);
        if Format(Row.Filt) = '' then
            Error(NotStored, 'no filter');
    end;

    [Test]
    procedure TableFilterRow_QuietEnd_NoWrite_NextEditSaved()
    var
        Doc: TestPage "EER TF Doc";
    begin
        OpenOnFirst(Doc);
        Doc.Quiet.SetValue(true);
        Doc.Note.SetValue('typed');
        Doc.Close();
        CheckNote('typed');
    end;

    [Test]
    procedure TableFilterRow_QuietEnd_OnlyFilterModified_SaveRefused()
    var
        Doc: TestPage "EER TF Doc";
    begin
        OpenOnFirst(Doc);
        Doc.WrFilt.SetValue(true);
        Doc.Note.SetValue('typed');
        Doc.Close();
        CheckNote('typed');
    end;
}
