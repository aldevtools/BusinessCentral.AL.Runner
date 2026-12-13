table 70770 "N10770 Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Qty; Integer) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 70770 "N10770 Card Src"
{
    PageType = Card;
    SourceTable = "N10770 Head";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(NoteField; Note) { ApplicationArea = All; }
            }
        }
    }
    var
        Note: Text[30];
}

page 70771 "N10770 Card NoSrc"
{
    PageType = Card;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoteField; Note) { ApplicationArea = All; }
            }
        }
    }
    var
        Note: Text[30];
}

page 70775 "N10770 Card Act"
{
    PageType = Card;
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field(NoteField; Note) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Go) { ApplicationArea = All; }
        }
    }
    var
        Note: Text[30];
}

page 70772 "N10770 List"
{
    PageType = List;
    SourceTable = "N10770 Head";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }
}

page 70773 "N10770 Card Part"
{
    PageType = CardPart;
    SourceTable = "N10770 Head";
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }
}

page 70774 "N10770 Card Host"
{
    PageType = Card;
    SourceTable = "N10770 Head";
    ApplicationArea = All;
    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(P; "N10770 Card Part") { ApplicationArea = All; }
        }
    }
}

codeunit 70776 "N10770 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Text;

    local procedure Initialize()
    var
        Head: Record "N10770 Head";
    begin
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Head."No." := 'H2';
        Head.Insert();
    end;

    local procedure L(Value: Boolean): Text
    begin
        if Value then
            exit('Y');
        exit('N');
    end;

    local procedure Check(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1 got %2', Expected, Actual);
    end;

    // The shapes of the corpus PR 2209 cells.
    [Test]
    procedure Src_Trap()
    var
        Head: Record "N10770 Head";
        CardPage: Page "N10770 Card Src";
        TP: TestPage "N10770 Card Src";
    begin
        Initialize();
        Head.Get('H1');
        TP.Trap();
        CardPage.SetRecord(Head);
        CardPage.Editable(false);
        CardPage.Run();
        Check('NNN', L(TP.Editable()) + L(TP."No.".Editable()) + L(TP.NoteField.Editable()));
    end;

    [Test]
    procedure NoSrc_Trap()
    var
        CardPage: Page "N10770 Card NoSrc";
        TP: TestPage "N10770 Card NoSrc";
    begin
        TP.Trap();
        CardPage.Editable(false);
        CardPage.Run();
        Check('NN', L(TP.Editable()) + L(TP.NoteField.Editable()));
    end;

    [Test]
    procedure Src_Trap_NoEditableCall()
    var
        Head: Record "N10770 Head";
        CardPage: Page "N10770 Card Src";
        TP: TestPage "N10770 Card Src";
    begin
        Initialize();
        Head.Get('H1');
        TP.Trap();
        CardPage.SetRecord(Head);
        CardPage.Run();
        Check('YYY', L(TP.Editable()) + L(TP."No.".Editable()) + L(TP.NoteField.Editable()));
    end;

    [Test]
    [HandlerFunctions('SrcHandler')]
    procedure Src_Handler()
    var
        Head: Record "N10770 Head";
        CardPage: Page "N10770 Card Src";
    begin
        Initialize();
        Head.Get('H1');
        CardPage.SetRecord(Head);
        CardPage.Editable(false);
        CardPage.Run();
        Check('NNN', Row);
    end;

    [PageHandler]
    procedure SrcHandler(var TP: TestPage "N10770 Card Src")
    begin
        Row := L(TP.Editable()) + L(TP."No.".Editable()) + L(TP.NoteField.Editable());
    end;

    // Neighbors: the other facts of the pin the condition does not read.

    // Editable(false) before SetRecord (the cell calls SetRecord first).
    [Test]
    procedure Src_Trap_EditableBeforeSetRecord()
    var
        Head: Record "N10770 Head";
        CardPage: Page "N10770 Card Src";
        TP: TestPage "N10770 Card Src";
    begin
        Initialize();
        Head.Get('H1');
        TP.Trap();
        CardPage.Editable(false);
        CardPage.SetRecord(Head);
        CardPage.Run();
        Check('NNN', L(TP.Editable()) + L(TP."No.".Editable()) + L(TP.NoteField.Editable()));
    end;

    // The assignment form of the same call (pinned on a handler by corpus Probe Page Variable Editable).
    [Test]
    procedure NoSrc_Trap_AssignmentForm()
    var
        CardPage: Page "N10770 Card NoSrc";
        TP: TestPage "N10770 Card NoSrc";
    begin
        TP.Trap();
        CardPage.Editable := false;
        CardPage.Run();
        Check('NN', L(TP.Editable()) + L(TP.NoteField.Editable()));
    end;

    // Editable(true): not measured through Trap, main's answer stays.
    [Test]
    procedure NoSrc_Trap_EditableTrue()
    var
        CardPage: Page "N10770 Card NoSrc";
        TP: TestPage "N10770 Card NoSrc";
    begin
        TP.Trap();
        CardPage.Editable(true);
        CardPage.Run();
        Check('YY', L(TP.Editable()) + L(TP.NoteField.Editable()));
    end;

    // Editable(false) then Editable(true): the last call wins.
    [Test]
    procedure NoSrc_Trap_FalseThenTrue()
    var
        CardPage: Page "N10770 Card NoSrc";
        TP: TestPage "N10770 Card NoSrc";
    begin
        TP.Trap();
        CardPage.Editable(false);
        CardPage.Editable(true);
        CardPage.Run();
        Check('YY', L(TP.Editable()) + L(TP.NoteField.Editable()));
    end;

    // A List: only a Card is measured through Trap; main's answer stays.
    [Test]
    procedure List_Trap_EditableFalse()
    var
        ListPage: Page "N10770 List";
        TP: TestPage "N10770 List";
    begin
        Initialize();
        TP.Trap();
        ListPage.Editable(false);
        ListPage.Run();
        Check('YY', L(TP.Editable()) + L(TP."No.".Editable()));
    end;

    // A Card with a part is not measured through Trap: main's answer stays.
    [Test]
    procedure Host_Trap_EditableFalse()
    var
        HostPage: Page "N10770 Card Host";
        TP: TestPage "N10770 Card Host";
    begin
        Initialize();
        TP.Trap();
        HostPage.Editable(false);
        HostPage.Run();
        Check('YYY', L(TP.Editable()) + L(TP."No.".Editable()) + L(TP.P.Editable()));
    end;

    // A second trapped run of the same Page variable is not measured: main's answer stays.
    [Test]
    procedure NoSrc_Trap_SecondRunAfterClose()
    var
        CardPage: Page "N10770 Card NoSrc";
        TP: TestPage "N10770 Card NoSrc";
    begin
        TP.Trap();
        CardPage.Editable(false);
        CardPage.Run();
        TP.Close();
        TP.Trap();
        CardPage.Run();
        Check('YY', L(TP.Editable()) + L(TP.NoteField.Editable()));
    end;

    // The reader of the mark: setting a field on the read-only page, through Trap and through a handler.
    [Test]
    procedure NoSrc_Trap_SetValueOnReadOnlyPage()
    var
        CardPage: Page "N10770 Card NoSrc";
        TP: TestPage "N10770 Card NoSrc";
    begin
        TP.Trap();
        CardPage.Editable(false);
        CardPage.Run();
        TP.NoteField.SetValue('x');
        Check('x', TP.NoteField.Value());
    end;

    [Test]
    [HandlerFunctions('NoSrcSetValue')]
    procedure NoSrc_Handler_SetValueOnReadOnlyPage()
    var
        CardPage: Page "N10770 Card NoSrc";
    begin
        CardPage.Editable(false);
        CardPage.Run();
        Check('x', Row);
    end;

    [PageHandler]
    procedure NoSrcSetValue(var TP: TestPage "N10770 Card NoSrc")
    begin
        TP.NoteField.SetValue('x');
        Row := TP.NoteField.Value();
    end;

    // A Card with an action is not measured through Trap: main's answer stays.
    [Test]
    procedure Act_Trap_EditableFalse()
    var
        CardPage: Page "N10770 Card Act";
        TP: TestPage "N10770 Card Act";
    begin
        TP.Trap();
        CardPage.Editable(false);
        CardPage.Run();
        Check('YY', L(TP.Editable()) + L(TP.NoteField.Editable()));
    end;

    // The modal route: a RunModal is handled by a handler, never trapped.
    [Test]
    [HandlerFunctions('NoSrcModal')]
    procedure NoSrc_RunModal_EditableFalse()
    var
        CardPage: Page "N10770 Card NoSrc";
    begin
        CardPage.Editable(false);
        CardPage.RunModal();
        Check('NN', Row);
    end;

    [ModalPageHandler]
    procedure NoSrcModal(var TP: TestPage "N10770 Card NoSrc")
    begin
        Row := L(TP.Editable()) + L(TP.NoteField.Editable());
    end;

    // Page.Run with no trap and no handler: the unhandled-UI error, as before.
    [Test]
    procedure NoSrc_NoTrap_EditableFalse()
    var
        CardPage: Page "N10770 Card NoSrc";
    begin
        CardPage.Editable(false);
        asserterror CardPage.Run();
    end;
}
