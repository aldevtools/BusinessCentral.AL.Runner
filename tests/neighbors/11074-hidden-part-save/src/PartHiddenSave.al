// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpart/testpart-data-type
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160)
// Probe: first measured as a standalone app on a local BC 28.5 service tier; the corpus CI runs all versions.
// Facts: a TestPage types into a part whose Visible expression (on the part control, or on a group around it) was false as the
// page opened; the typed row is stored at Close, OK, a host action, a host SetValue and a write into another part, whether the
// expression has turned true since (al-runner issue 11074) or is still false.

table 68090 "LT PHS Head"
{
    fields
    {
        field(1; "Code"; Code[20]) { }
        field(2; "Show On"; Option) { OptionMembers = Never,CurrRecord,AfterGetRecord; }
        field(3; Seen; Text[50]) { }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 68091 "LT PHS Line"
{
    fields
    {
        field(1; "Head Code"; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Note; Text[50]) { }
    }
    keys { key(PK; "Head Code", "Line No.") { Clustered = true; } }
}

table 68092 "LT PHS Other"
{
    fields
    {
        field(1; "Head Code"; Code[20]) { }
        field(3; Note; Text[50]) { }
    }
    keys { key(PK; "Head Code") { Clustered = true; } }
}

page 68090 "LT PHS Lines"
{
    PageType = ListPart;
    SourceTable = "LT PHS Line";
    AutoSplitKey = true;
    layout { area(Content) { repeater(Rows) { field(NoteCtl; Rec.Note) { ApplicationArea = All; } } } }
}

page 68091 "LT PHS Card Lines"
{
    PageType = CardPart;
    SourceTable = "LT PHS Line";
    layout { area(Content) { field(NoteCtl; Rec.Note) { ApplicationArea = All; } } }
}

page 68092 "LT PHS Others"
{
    PageType = ListPart;
    SourceTable = "LT PHS Other";
    layout { area(Content) { repeater(Rows) { field(NoteCtl; Rec.Note) { ApplicationArea = All; } } } }
}

page 68093 "LT PHS Card"
{
    PageType = Card;
    SourceTable = "LT PHS Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(Poke; Poke)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        NoteSeen();
                    end;
                }
            }
            part(Lines; "LT PHS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field("Code");
                Visible = ShowLines;
            }
            part(Others; "LT PHS Others")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Look)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    NoteSeen();
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        if Rec."Show On" = Rec."Show On"::AfterGetRecord then
            ShowLines := true;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        if Rec."Show On" = Rec."Show On"::CurrRecord then
            ShowLines := true;
    end;

    // Stores what the first line holds in the table at this moment.
    local procedure NoteSeen()
    var
        Line: Record "LT PHS Line";
        Head: Record "LT PHS Head";
    begin
        Line.SetRange("Head Code", Rec."Code");
        Line.FindFirst();
        Head.Get(Rec."Code");
        Head.Seen := Line.Note;
        Head.Modify();
    end;

    var
        ShowLines: Boolean;
        Poke: Text[10];
}

page 68094 "LT PHS Doc"
{
    PageType = Document;
    SourceTable = "LT PHS Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(Poke; Poke)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        NoteSeen();
                    end;
                }
            }
            part(Lines; "LT PHS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field("Code");
                Visible = ShowLines;
            }
            part(Others; "LT PHS Others")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Look)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    NoteSeen();
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        if Rec."Show On" = Rec."Show On"::AfterGetRecord then
            ShowLines := true;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        if Rec."Show On" = Rec."Show On"::CurrRecord then
            ShowLines := true;
    end;

    // Stores what the first line holds in the table at this moment.
    local procedure NoteSeen()
    var
        Line: Record "LT PHS Line";
        Head: Record "LT PHS Head";
    begin
        Line.SetRange("Head Code", Rec."Code");
        Line.FindFirst();
        Head.Get(Rec."Code");
        Head.Seen := Line.Note;
        Head.Modify();
    end;

    var
        ShowLines: Boolean;
        Poke: Text[10];
}

page 68095 "LT PHS List Plus"
{
    PageType = ListPlus;
    SourceTable = "LT PHS Head";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(Poke; Poke)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        NoteSeen();
                    end;
                }
            }
            part(Lines; "LT PHS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field("Code");
                Visible = ShowLines;
            }
            part(Others; "LT PHS Others")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Look)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    NoteSeen();
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        if Rec."Show On" = Rec."Show On"::AfterGetRecord then
            ShowLines := true;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        if Rec."Show On" = Rec."Show On"::CurrRecord then
            ShowLines := true;
    end;

    // Stores what the first line holds in the table at this moment.
    local procedure NoteSeen()
    var
        Line: Record "LT PHS Line";
        Head: Record "LT PHS Head";
    begin
        Line.SetRange("Head Code", Rec."Code");
        Line.FindFirst();
        Head.Get(Rec."Code");
        Head.Seen := Line.Note;
        Head.Modify();
    end;

    var
        ShowLines: Boolean;
        Poke: Text[10];
}

page 68096 "LT PHS Card Part Host"
{
    PageType = Card;
    SourceTable = "LT PHS Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(Poke; Poke)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        NoteSeen();
                    end;
                }
            }
            part(Lines; "LT PHS Card Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field("Code");
                Visible = ShowLines;
            }
            part(Others; "LT PHS Others")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Look)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    NoteSeen();
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        if Rec."Show On" = Rec."Show On"::AfterGetRecord then
            ShowLines := true;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        if Rec."Show On" = Rec."Show On"::CurrRecord then
            ShowLines := true;
    end;

    // Stores what the first line holds in the table at this moment.
    local procedure NoteSeen()
    var
        Line: Record "LT PHS Line";
        Head: Record "LT PHS Head";
    begin
        Line.SetRange("Head Code", Rec."Code");
        Line.FindFirst();
        Head.Get(Rec."Code");
        Head.Seen := Line.Note;
        Head.Modify();
    end;

    var
        ShowLines: Boolean;
        Poke: Text[10];
}

page 68097 "LT PHS Group Host"
{
    PageType = Card;
    SourceTable = "LT PHS Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(Poke; Poke)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        NoteSeen();
                    end;
                }
            }
            group(Hidden)
            {
                Visible = ShowLines;

                part(Lines; "LT PHS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field("Code");
            }
            }
            part(Others; "LT PHS Others")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Look)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    NoteSeen();
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        if Rec."Show On" = Rec."Show On"::AfterGetRecord then
            ShowLines := true;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        if Rec."Show On" = Rec."Show On"::CurrRecord then
            ShowLines := true;
    end;

    // Stores what the first line holds in the table at this moment.
    local procedure NoteSeen()
    var
        Line: Record "LT PHS Line";
        Head: Record "LT PHS Head";
    begin
        Line.SetRange("Head Code", Rec."Code");
        Line.FindFirst();
        Head.Get(Rec."Code");
        Head.Seen := Line.Note;
        Head.Modify();
    end;

    var
        ShowLines: Boolean;
        Poke: Text[10];
}

page 68098 "LT PHS Literal Host"
{
    PageType = Card;
    SourceTable = "LT PHS Head";

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeCtl; Rec."Code") { ApplicationArea = All; }
                field(Poke; Poke)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        NoteSeen();
                    end;
                }
            }
            part(Lines; "LT PHS Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field("Code");
                Visible = false;
            }
            part(Others; "LT PHS Others")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field("Code");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Look)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    NoteSeen();
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        if Rec."Show On" = Rec."Show On"::AfterGetRecord then
            ShowLines := true;
    end;

    trigger OnAfterGetCurrRecord()
    begin
        if Rec."Show On" = Rec."Show On"::CurrRecord then
            ShowLines := true;
    end;

    // Stores what the first line holds in the table at this moment.
    local procedure NoteSeen()
    var
        Line: Record "LT PHS Line";
        Head: Record "LT PHS Head";
    begin
        Line.SetRange("Head Code", Rec."Code");
        Line.FindFirst();
        Head.Get(Rec."Code");
        Head.Seen := Line.Note;
        Head.Modify();
    end;

    var
        ShowLines: Boolean;
        Poke: Text[10];
}

codeunit 68090 "LT Part Hidden Save Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Seed(ShowOn: Option Never,CurrRecord,AfterGetRecord)
    var
        Head: Record "LT PHS Head";
        Line: Record "LT PHS Line";
        Other: Record "LT PHS Other";
    begin
        Head.DeleteAll();
        Line.DeleteAll();
        Other.DeleteAll();
        Head."Code" := 'H1';
        Head."Show On" := ShowOn;
        Head.Insert();
        Line."Head Code" := 'H1';
        Line."Line No." := 10000;
        Line.Insert();
        Line."Line No." := 20000;
        Line.Insert();
        Other."Head Code" := 'H1';
        Other.Insert();
    end;

    local procedure Stored(LineNo: Integer): Text
    var
        Line: Record "LT PHS Line";
    begin
        Line.Get('H1', LineNo);
        exit(Line.Note);
    end;

    local procedure Seen(): Text
    var
        Head: Record "LT PHS Head";
    begin
        Head.Get('H1');
        exit(Head.Seen);
    end;

    local procedure Check(Label: Text; Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1: [%2], expected [%3]', Label, Actual, Expected);
    end;

    local procedure CountAdded(): Text
    var
        Line: Record "LT PHS Line";
    begin
        Line.SetRange(Note, 'added');
        exit(Format(Line.Count()));
    end;

    [Test]
    procedure ShownByCurrRecord_Close()
    var
        Card: TestPage "LT PHS Card";
    begin
        Seed(1);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Close();
        Check('stored', Stored(10000), 'typed');
    end;

    [Test]
    procedure ShownByCurrRecord_Ok()
    var
        Card: TestPage "LT PHS Card";
    begin
        Seed(1);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.OK().Invoke();
        Check('stored', Stored(10000), 'typed');
    end;

    [Test]
    procedure ShownByAfterGetRecord_Close()
    var
        Card: TestPage "LT PHS Card";
    begin
        Seed(2);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Close();
        Check('stored', Stored(10000), 'typed');
    end;

    [Test]
    procedure NeverShown_Close()
    var
        Card: TestPage "LT PHS Card";
    begin
        Seed(0);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Close();
        Check('stored', Stored(10000), 'typed');
    end;

    [Test]
    procedure NeverShown_Ok()
    var
        Card: TestPage "LT PHS Card";
    begin
        Seed(0);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.OK().Invoke();
        Check('stored', Stored(10000), 'typed');
    end;

    [Test]
    procedure ShownByCurrRecord_OtherPartWrite()
    var
        Card: TestPage "LT PHS Card";
    begin
        Seed(1);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Others.First();
        Card.Others.NoteCtl.SetValue('other');
        Check('stored', Stored(10000), 'typed');
        Card.Close();
    end;

    [Test]
    procedure NeverShown_OtherPartWrite()
    var
        Card: TestPage "LT PHS Card";
    begin
        Seed(0);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Others.First();
        Card.Others.NoteCtl.SetValue('other');
        Check('stored', Stored(10000), 'typed');
        Card.Close();
    end;

    [Test]
    procedure ShownByCurrRecord_HostSetValue()
    var
        Card: TestPage "LT PHS Card";
    begin
        Seed(1);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Poke.SetValue('x');
        Check('seen-by-validate', Seen(), 'typed');
        Card.Close();
    end;

    [Test]
    procedure NeverShown_HostSetValue()
    var
        Card: TestPage "LT PHS Card";
    begin
        Seed(0);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Poke.SetValue('x');
        Check('seen-by-validate', Seen(), 'typed');
        Card.Close();
    end;

    [Test]
    procedure NeverShown_HostSetValue_Document()
    var
        Card: TestPage "LT PHS Doc";
    begin
        Seed(0);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Poke.SetValue('x');
        Check('seen-by-validate', Seen(), 'typed');
        Card.Close();
    end;

    [Test]
    procedure ShownByCurrRecord_Action()
    var
        Card: TestPage "LT PHS Card";
    begin
        Seed(1);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Look.Invoke();
        Check('seen-by-action', Seen(), 'typed');
        Card.Close();
    end;

    [Test]
    procedure NeverShown_Action()
    var
        Card: TestPage "LT PHS Card";
    begin
        Seed(0);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Look.Invoke();
        Check('seen-by-action', Seen(), 'typed');
        Card.Close();
    end;

    [Test]
    procedure ShownByCurrRecord_TwoRows()
    var
        Card: TestPage "LT PHS Card";
    begin
        Seed(1);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Lines.Next();
        Card.Lines.NoteCtl.SetValue('second');
        Card.Close();
        Check('stored', Stored(10000) + '|' + Stored(20000), 'typed|second');
    end;

    [Test]
    procedure NeverShown_TwoRows()
    var
        Card: TestPage "LT PHS Card";
    begin
        Seed(0);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Lines.Next();
        Card.Lines.NoteCtl.SetValue('second');
        Card.Close();
        Check('stored', Stored(10000) + '|' + Stored(20000), 'typed|second');
    end;

    [Test]
    procedure ShownByCurrRecord_NewLine_Document()
    var
        Card: TestPage "LT PHS Doc";
    begin
        Seed(1);
        Card.OpenEdit();
        Card.Lines.New();
        Card.Lines.NoteCtl.SetValue('added');
        Card.OK().Invoke();
        Check('rows-added', CountAdded(), '1');
    end;

    [Test]
    procedure NeverShown_NewLine_Document()
    var
        Card: TestPage "LT PHS Doc";
    begin
        Seed(0);
        Card.OpenEdit();
        Card.Lines.New();
        Card.Lines.NoteCtl.SetValue('added');
        Card.OK().Invoke();
        Check('rows-added', CountAdded(), '1');
    end;

    [Test]
    procedure ShownByCurrRecord_Close_ListPlus()
    var
        Card: TestPage "LT PHS List Plus";
    begin
        Seed(1);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Close();
        Check('stored', Stored(10000), 'typed');
    end;

    [Test]
    procedure ShownByCurrRecord_Close_CardPart()
    var
        Card: TestPage "LT PHS Card Part Host";
    begin
        Seed(1);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Close();
        Check('stored', Stored(10000), 'typed');
    end;

    [Test]
    procedure HiddenGroup_NeverShown_Close()
    var
        Card: TestPage "LT PHS Group Host";
    begin
        Seed(0);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Close();
        Check('stored', Stored(10000), 'typed');
    end;

    [Test]
    procedure HiddenGroup_ShownByCurrRecord_Close()
    var
        Card: TestPage "LT PHS Group Host";
    begin
        Seed(1);
        Card.OpenEdit();
        Card.Lines.First();
        Card.Lines.NoteCtl.SetValue('typed');
        Card.Close();
        Check('stored', Stored(10000), 'typed');
    end;

    [Test]
    procedure LiteralInvisible_NotOnPage()
    var
        Card: TestPage "LT PHS Literal Host";
    begin
        Seed(0);
        Commit();
        Card.OpenEdit();
        asserterror Card.Lines.NoteCtl.SetValue('typed');
        Card.Close();
        Check('stored', Stored(10000), '');
    end;

    [Test]
    procedure NeverShown_NothingTyped_Close()
    var
        Card: TestPage "LT PHS Card";
    begin
        Seed(0);
        Card.OpenEdit();
        Card.Close();
        Check('stored', Stored(10000), '');
    end;
}
