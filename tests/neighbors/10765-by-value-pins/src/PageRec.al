// A page's own Rec handed to its local procedure: the list shape of corpus:"REC BVPage Tests" and the same with an attribute.
page 50730 "BP List"
{
    PageType = List;
    SourceTable = "BP Entry";
    layout { area(Content) { repeater(Lines) { field("Entry No."; Rec."Entry No.") { } } } }

    trigger OnAfterGetRecord()
    begin
        Rec.Expect(OwnLocal(Rec));
    end;

    local procedure OwnLocal(Copy: Record "BP Entry"): Text
    begin
        exit(Copy.View());
    end;
}

page 50731 "BP List Attribute"
{
    PageType = List;
    SourceTable = "BP Entry";
    layout { area(Content) { repeater(Lines) { field("Entry No."; Rec."Entry No.") { } } } }

    trigger OnAfterGetRecord()
    begin
        Rec.Expect(OwnLocal(Rec));
    end;

    [Obsolete('A neighbor: an attribute.', '1.0')]
    local procedure OwnLocal(Copy: Record "BP Entry"): Text
    begin
        exit(Copy.View());
    end;
}

codeunit 50732 "BP Page Tests"
{
    Subtype = Test;

    [Test]
    procedure List_OwnLocalProcedure()
    var
        Entry: Record "BP Entry";
        List: TestPage "BP List";
    begin
        Entry.Seed();
        Entry.SetCurrentKey(Kind);
        Entry.SetRange("Entry No.", 1, 3);
        List.Trap();
        Page.Run(Page::"BP List", Entry);
        List.Close();
    end;
}

codeunit 50733 "BP N15"
{
    Subtype = Test;

    [Test]
    procedure List_OwnLocalProcedureObsolete()
    var
        Entry: Record "BP Entry";
        List: TestPage "BP List Attribute";
    begin
        Entry.Seed();
        Entry.SetCurrentKey(Kind);
        Entry.SetRange("Entry No.", 1, 3);
        List.Trap();
        Page.Run(Page::"BP List Attribute", Entry);
        List.Close();
    end;
}
