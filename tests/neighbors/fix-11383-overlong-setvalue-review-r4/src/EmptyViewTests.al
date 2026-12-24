// A card with no row, a value that is no Text and is too long (al-runner 11383). BC 28.5 raises the missing row at
// SetValue; main held the value.
table 78630 "NB OVE Row"
{
    fields { field(1; "No."; Code[20]) { } field(2; T; Text[5]) { } field(3; C; Code[5]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 78631 "NB OVE Card"
{
    PageType = Card;
    SourceTable = "NB OVE Row";
    layout { area(Content) { group(G) { field("No."; Rec."No.") { } field(T; Rec.T) { } field(C; Rec.C) { } } } }
}

codeunit 78632 "NB OVE Tests"
{
    Subtype = Test;

    local procedure Open(var Card: TestPage "NB OVE Card"; Filtered: Boolean)
    var
        Row: Record "NB OVE Row";
    begin
        Row.DeleteAll();
        if Filtered then begin
            Row."No." := 'A';
            Row.Insert();
        end;
        Card.OpenEdit();
        if Filtered then
            Card.Filter.SetFilter("No.", 'ZZ');
    end;

    local procedure RowMissing()
    begin
        if GetLastErrorText() <> 'The row does not exist on the TestPage.' then
            Error('%1', GetLastErrorText());
    end;

    [Test]
    procedure Main_Filtered_Integer_Text()
    var
        Card: TestPage "NB OVE Card";
    begin
        Open(Card, true);
        asserterror Card.T.SetValue(1234567);
        RowMissing();
    end;

    [Test]
    procedure Main_Filtered_Integer_Code()
    var
        Card: TestPage "NB OVE Card";
    begin
        Open(Card, true);
        asserterror Card.C.SetValue(1234567);
        RowMissing();
    end;

    [Test]
    procedure Main_EmptyTable_Integer_Text()
    var
        Card: TestPage "NB OVE Card";
    begin
        Open(Card, false);
        asserterror Card.T.SetValue(1234567);
        RowMissing();
    end;

    [Test]
    procedure Main_EmptyTable_Integer_Code()
    var
        Card: TestPage "NB OVE Card";
    begin
        Open(Card, false);
        asserterror Card.C.SetValue(1234567);
        RowMissing();
    end;
}
