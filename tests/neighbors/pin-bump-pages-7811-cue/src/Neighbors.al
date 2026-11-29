// Neighbors of two rules of the pin bump's PAGES group.
// 1. TestPage.OpenNew() of a NavigatePage whose OnOpenPage inserted the row Rec stands on (al-vm
//    pages/open/temp_navigate_new.rs, `pinned_page` and `assumed_page`; pinned by OpenNewTempOnOpenPageRow.al), and the
//    Close of a Card's OpenNew whose OnOpenPage inserted a blank row with the same key (close_save_failed.rs
//    `open_new_duplicate_pinned`, :407). Each test opens with OpenNew, sets Label to Draft, closes, and reports what it saw.
// 2. The Visible of a CardPart cuegroup's field control whose own Visible compares a field of Rec with a constant
//    (pages/cue_field_visible.rs, KeywordMemberExpressions.al:129-145 and :213-236, BC 29 only).
table 99580 "NB ON Setting"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Guid) { }
        field(2; Label; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 99581 "NB ON Trig Setting"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Guid) { }
        field(2; Label; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnInsert()
    begin
        Label := Label;
    end;
}

table 99582 "NB ON Numbered"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; No; Integer) { }
        field(2; Label; Text[30]) { }
    }
    keys { key(PK; No) { Clustered = true; } }
}

table 99583 "NB ON Smtp Setting"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Guid) { }
        field(2; Label; Text[30])
        {
            trigger OnValidate()
            begin
                Label := DelChr(Label, '<>');
            end;
        }
    }
    keys { key(PK; Id) { Clustered = true; } }

    trigger OnDelete()
    begin
    end;
}

table 99584 "NB CV Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
        field(2; Amount; Integer) { }
        field(3; Shown; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

// The pin's NavigatePage (page 64863 of OpenNewTempOnOpenPageRow.al).
page 99580 "NB ON Nav Temp"
{
    PageType = NavigatePage;
    SourceTable = "NB ON Setting";
    SourceTableTemporary = true;
    layout { area(Content) { field(Label; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Insert();
    end;
}

// The same over a table with an OnInsert trigger.
page 99581 "NB ON Nav Trig"
{
    PageType = NavigatePage;
    SourceTable = "NB ON Trig Setting";
    SourceTableTemporary = true;
    layout { area(Content) { field(Label; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Insert();
    end;
}

// Two rows inserted, Rec back on the first (the pin's page 64867 stands on the last).
page 99582 "NB ON Nav Two First"
{
    PageType = NavigatePage;
    SourceTable = "NB ON Numbered";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec.No) { ApplicationArea = All; } field(Label; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
        Rec.Init();
        Rec.No := 2;
        Rec.Insert();
        Rec.FindFirst();
    end;
}

// Three rows inserted, Rec on the last.
page 99583 "NB ON Nav Three"
{
    PageType = NavigatePage;
    SourceTable = "NB ON Numbered";
    SourceTableTemporary = true;
    layout { area(Content) { field(No; Rec.No) { ApplicationArea = All; } field(Label; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.No := 1;
        Rec.Insert();
        Rec.Init();
        Rec.No := 2;
        Rec.Insert();
        Rec.Init();
        Rec.No := 3;
        Rec.Insert();
    end;
}

// The SMTP Account Wizard's extras: Caption, Extensible = false, a table with a field OnValidate and OnDelete.
page 99584 "NB ON Nav Smtp"
{
    PageType = NavigatePage;
    Caption = 'Setup';
    Extensible = false;
    SourceTable = "NB ON Smtp Setting";
    SourceTableTemporary = true;
    layout { area(Content) { field(Label; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Insert();
    end;
}

// OnOpenPage and OnNewRecord: a trigger set the pin does not have.
page 99585 "NB ON Nav NewRec"
{
    PageType = NavigatePage;
    SourceTable = "NB ON Setting";
    SourceTableTemporary = true;
    layout { area(Content) { field(Label; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Insert();
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Label := 'new';
    end;
}

// The pin's Card (page 64865).
page 99586 "NB ON Card Temp"
{
    PageType = Card;
    SourceTable = "NB ON Setting";
    SourceTableTemporary = true;
    layout { area(Content) { field(Label; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Insert();
    end;
}

// The Card over a table with an OnInsert trigger.
page 99587 "NB ON Card Trig"
{
    PageType = Card;
    SourceTable = "NB ON Trig Setting";
    SourceTableTemporary = true;
    layout { area(Content) { field(Label; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Insert();
    end;
}

// The Card with OnOpenPage and OnClosePage (the pin's two-row NavigatePage's set, not a Card of the pin).
page 99588 "NB ON Card Close"
{
    PageType = Card;
    SourceTable = "NB ON Setting";
    SourceTableTemporary = true;
    layout { area(Content) { field(Label; Rec.Label) { ApplicationArea = All; } } }
    trigger OnOpenPage()
    begin
        Rec.Init();
        Rec.Insert();
    end;
    trigger OnClosePage()
    begin
        Rec.Label := Rec.Label;
    end;
}

// The pin's CardPart (page 75683): a cuegroup's field with Visible = Rec.Amount > 0, and = .
page 99590 "NB CV Part"
{
    PageType = CardPart;
    SourceTable = "NB CV Row";
    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(Gt; Rec.Shown) { ApplicationArea = All; Visible = Rec.Amount > 0; }
                field(Eq; Rec.Id) { ApplicationArea = All; Visible = Rec.Amount = 5; }
                field(Ge; Rec.Amount) { ApplicationArea = All; Visible = Rec.Amount >= 1; }
            }
            group(Plain)
            {
                field(InGroup; Rec.Shown) { ApplicationArea = All; Visible = Rec.Amount > 0; }
            }
        }
    }
}

// A Card with the same cuegroup (page 75685's shape keeps the open-time value).
page 99591 "NB CV Card"
{
    PageType = Card;
    SourceTable = "NB CV Row";
    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                field(Gt; Rec.Shown) { ApplicationArea = All; Visible = Rec.Amount > 0; }
            }
        }
    }
}

codeunit 99580 "NB ON Tests"
{
    Subtype = Test;

    var
        Seen: Text;

    local procedure Initialize()
    var
        Setting: Record "NB ON Setting";
        Trig: Record "NB ON Trig Setting";
        Numbered: Record "NB ON Numbered";
        Smtp: Record "NB ON Smtp Setting";
    begin
        Setting.DeleteAll();
        Trig.DeleteAll();
        Numbered.DeleteAll();
        Smtp.DeleteAll();
        Seen := '';
    end;

    local procedure Note(Step: Text; Ok: Boolean)
    begin
        if Ok then
            Seen += Step + ':ok;'
        else
            Seen += Step + ':' + GetLastErrorCode() + ';';
    end;

    local procedure Expect(Expected: Text)
    begin
        if Expected <> Seen then
            Error('Expected %1, got %2', Expected, Seen);
    end;

    [TryFunction]
    local procedure SetNavTemp(var P: TestPage "NB ON Nav Temp")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure CloseNavTemp(var P: TestPage "NB ON Nav Temp")
    begin
        P.Close();
    end;

    // The pin's shape (OpenNewTempOnOpenPageRow.al:306): the row OnOpenPage inserted is edited.
    [Test]
    procedure NavTemp_Pinned()
    var
        P: TestPage "NB ON Nav Temp";
    begin
        Initialize();
        P.OpenNew();
        Note('set', SetNavTemp(P));
        Seen += P.Label.Value() + ';';
        Note('close', CloseNavTemp(P));
        Expect('set:ok;Draft;close:ok;');
    end;

    [TryFunction]
    local procedure SetNavTrig(var P: TestPage "NB ON Nav Trig")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure CloseNavTrig(var P: TestPage "NB ON Nav Trig")
    begin
        P.Close();
    end;

    // A table with an OnInsert trigger: neither the pin nor the assumption; main's OpenNew.
    [Test]
    procedure NavTrigTable_MainOpenNew()
    var
        P: TestPage "NB ON Nav Trig";
    begin
        Initialize();
        P.OpenNew();
        Note('set', SetNavTrig(P));
        Seen += P.Label.Value() + ';';
        Note('close', CloseNavTrig(P));
        Expect('set:ok;Draft;close:DB:RecordExists;');
    end;

    [TryFunction]
    local procedure SetNavTwoFirst(var P: TestPage "NB ON Nav Two First")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure CloseNavTwoFirst(var P: TestPage "NB ON Nav Two First")
    begin
        P.Close();
    end;

    // Two rows, Rec on the first: not the pin's last row; main's OpenNew.
    [Test]
    procedure NavTwoRowsOnFirst_MainOpenNew()
    var
        P: TestPage "NB ON Nav Two First";
    begin
        Initialize();
        P.OpenNew();
        Seen += P.No.Value() + ';';
        Note('set', SetNavTwoFirst(P));
        Note('close', CloseNavTwoFirst(P));
        Expect('0;set:ok;close:ok;');
    end;

    [TryFunction]
    local procedure SetNavThree(var P: TestPage "NB ON Nav Three")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure CloseNavThree(var P: TestPage "NB ON Nav Three")
    begin
        P.Close();
    end;

    // Three rows: not measured; main's OpenNew.
    [Test]
    procedure NavThreeRows_MainOpenNew()
    var
        P: TestPage "NB ON Nav Three";
    begin
        Initialize();
        P.OpenNew();
        Seen += P.No.Value() + ';';
        Note('set', SetNavThree(P));
        Note('close', CloseNavThree(P));
        Expect('0;set:ok;close:ok;');
    end;

    [TryFunction]
    local procedure SetNavSmtp(var P: TestPage "NB ON Nav Smtp")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure CloseNavSmtp(var P: TestPage "NB ON Nav Smtp")
    begin
        P.Close();
    end;

    // The SMTP Account Wizard's extras: through the assumption.
    [Test]
    procedure NavSmtpExtras_Assumed()
    var
        P: TestPage "NB ON Nav Smtp";
    begin
        Initialize();
        P.OpenNew();
        Note('set', SetNavSmtp(P));
        Seen += P.Label.Value() + ';';
        Note('close', CloseNavSmtp(P));
        Expect('set:ok;Draft;close:ok;');
    end;

    [TryFunction]
    local procedure SetNavNewRec(var P: TestPage "NB ON Nav NewRec")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure CloseNavNewRec(var P: TestPage "NB ON Nav NewRec")
    begin
        P.Close();
    end;

    // OnOpenPage and OnNewRecord: another trigger set; main's OpenNew.
    [Test]
    procedure NavOnNewRecord_MainOpenNew()
    var
        P: TestPage "NB ON Nav NewRec";
    begin
        Initialize();
        P.OpenNew();
        Seen += P.Label.Value() + ';';
        Note('set', SetNavNewRec(P));
        Note('close', CloseNavNewRec(P));
        Expect('new;set:ok;close:DB:RecordExists;');
    end;

    [TryFunction]
    local procedure SetCardTemp(var P: TestPage "NB ON Card Temp")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure CloseCardTemp(var P: TestPage "NB ON Card Temp")
    begin
        P.Close();
    end;

    // The pin's Card (:407): Close fails with "already exists", code TestWrapped.
    [Test]
    procedure CardTemp_Pinned()
    var
        P: TestPage "NB ON Card Temp";
    begin
        Initialize();
        P.OpenNew();
        Note('set', SetCardTemp(P));
        Note('close', CloseCardTemp(P));
        Expect('set:ok;close:TestWrapped;');
    end;

    [TryFunction]
    local procedure SetCardTrig(var P: TestPage "NB ON Card Trig")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure CloseCardTrig(var P: TestPage "NB ON Card Trig")
    begin
        P.Close();
    end;

    // The Card over a table with a trigger: main's Close.
    [Test]
    procedure CardTrigTable_MainClose()
    var
        P: TestPage "NB ON Card Trig";
    begin
        Initialize();
        P.OpenNew();
        Note('set', SetCardTrig(P));
        Note('close', CloseCardTrig(P));
        Expect('set:ok;close:DB:RecordExists;');
    end;

    [TryFunction]
    local procedure SetCardClose(var P: TestPage "NB ON Card Close")
    begin
        P.Label.SetValue('Draft');
    end;

    [TryFunction]
    local procedure CloseCardClose(var P: TestPage "NB ON Card Close")
    begin
        P.Close();
    end;

    // The Card with OnClosePage: not a trigger set of the pin's Cards; main's Close.
    [Test]
    procedure CardOnClosePage_MainClose()
    var
        P: TestPage "NB ON Card Close";
    begin
        Initialize();
        P.OpenNew();
        Note('set', SetCardClose(P));
        Note('close', CloseCardClose(P));
        Expect('set:ok;close:DB:RecordExists;');
    end;
}

codeunit 99581 "NB CV Tests"
{
    Subtype = Test;

    local procedure Rows(var Row: Record "NB CV Row")
    begin
        Row.DeleteAll();
        Row.Init();
        Row.Id := 1;
        Row.Amount := 0;
        Row.Insert();
        Row.Init();
        Row.Id := 2;
        Row.Amount := 5;
        Row.Shown := 4;
        Row.Insert();
    end;

    local procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('Expected %1, got %2', Expected, Actual);
    end;

    // The pin's shape (:129-145): the page opens on the false row, the test goes to the true row: Yes (BC 29; BC 27 and 28
    // keep the value frozen at open).
    [Test]
    procedure CardPartCue_GtAndEq_Live()
    var
        Row: Record "NB CV Row";
        P: TestPage "NB CV Part";
    begin
        Rows(Row);
        P.OpenEdit();
        Row.Get(2);
        P.GoToRecord(Row);
        Expect('Yes|Yes', Format(P.Gt.Visible()) + '|' + Format(P.Eq.Visible()));
    end;

    // A Visible with >=: not a form the pin measured; main's frozen value.
    [Test]
    procedure CardPartCue_Ge_MainFrozen()
    var
        Row: Record "NB CV Row";
        P: TestPage "NB CV Part";
    begin
        Rows(Row);
        P.OpenEdit();
        Row.Get(2);
        P.GoToRecord(Row);
        Expect('No', Format(P.Ge.Visible()));
    end;

    // The same Visible on a field in a plain group: not a cuegroup; main's frozen value.
    [Test]
    procedure CardPartGroup_MainFrozen()
    var
        Row: Record "NB CV Row";
        P: TestPage "NB CV Part";
    begin
        Rows(Row);
        P.OpenEdit();
        Row.Get(2);
        P.GoToRecord(Row);
        Expect('No', Format(P.InGroup.Visible()));
    end;

    // OpenView instead of OpenEdit: not the pin's open; main's frozen value.
    [Test]
    procedure CardPartCue_OpenView_MainFrozen()
    var
        Row: Record "NB CV Row";
        P: TestPage "NB CV Part";
    begin
        Rows(Row);
        P.OpenView();
        Row.Get(2);
        P.GoToRecord(Row);
        Expect('No', Format(P.Gt.Visible()));
    end;

    // A Card's cuegroup (page 75685's shape, :340-372): the open-time value.
    [Test]
    procedure CardCue_MainFrozen()
    var
        Row: Record "NB CV Row";
        P: TestPage "NB CV Card";
    begin
        Rows(Row);
        P.OpenEdit();
        Row.Get(2);
        P.GoToRecord(Row);
        Expect('No', Format(P.Gt.Visible()));
    end;
}
