// The mark of a dialog's blank landing is recorded where its answer is read (assumption open-new-dialog-first-row).
table 50100 "POM Mark Row"
{
    fields
    {
        field(1; "No."; Code[20]) { }
    }
}

page 50100 "POM Mark Dialog"
{
    PageType = StandardDialog;
    SourceTable = "POM Mark Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }
}

codeunit 50100 "POM Mark Tests"
{
    Subtype = Test;

    [Test]
    procedure Mark_FieldEditableRead()
    var
        Dialog: TestPage "POM Mark Dialog";
    begin
        Dialog.OpenEdit();
        if Dialog."No.".Editable() then
            Error('OBS editable=Yes');
        Dialog.Close();
    end;

    [Test]
    procedure Mark_NothingRead()
    var
        Dialog: TestPage "POM Mark Dialog";
    begin
        Dialog.OpenEdit();
        Dialog.Close();
    end;
}
