// Neighbors of al-runner issue 10340 (pages/part_kept_view.rs, pages/no_source_events.rs): a FactBox part without a source
// table whose procedure, called from its host, runs CurrPage.Update. The first test is the reporter's shape. The shapes the
// corpus probe measures (the Update's argument, the route, a Card host with OnAfterGetCurrRecord and a host move) are
// served under assumption sourceless-part-own-update; a host on a route the probe does not measure (a Page variable's Run,
// trapped) is refused; the controls never reach the gate.
table 79900 "NSP Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Message; Text[100]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 79901 "NSP Message Part"
{
    PageType = CardPart;
    Editable = false;

    layout
    {
        area(Content)
        {
            field(MessageText; MessageText) { ApplicationArea = All; }
        }
    }

    procedure SetMessage(NewMessage: Text)
    begin
        MessageText := NewMessage;
        CurrPage.Update(false);
    end;

    procedure SetMessageSaved(NewMessage: Text)
    begin
        MessageText := NewMessage;
        CurrPage.Update(true);
    end;

    procedure SetMessageQuiet(NewMessage: Text)
    begin
        MessageText := NewMessage;
    end;

    var
        MessageText: Text;
}

page 79902 "NSP Row List"
{
    PageType = List;
    SourceTable = "NSP Row";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Message; Rec.Message) { ApplicationArea = All; }
                field(Note; NoteText)
                {
                    ApplicationArea = All;
                    trigger OnValidate()
                    begin
                        CurrPage.MessagePart.Page.SetMessage(NoteText);
                    end;
                }
            }
        }
        area(FactBoxes)
        {
            part(MessagePart; "NSP Message Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowMessage)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.MessagePart.Page.SetMessage(Rec.Message);
                end;
            }
            action(ShowMessageSaved)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.MessagePart.Page.SetMessageSaved(Rec.Message);
                end;
            }
            action(ShowMessageQuiet)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.MessagePart.Page.SetMessageQuiet(Rec.Message);
                end;
            }
        }
    }

    var
        NoteText: Text;
}

page 79903 "NSP Row Part"
{
    PageType = ListPart;
    SourceTable = "NSP Row";
    Editable = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Message; Rec.Message) { ApplicationArea = All; }
            }
        }
    }

    procedure Refresh()
    begin
        CurrPage.Update(false);
    end;
}

page 79904 "NSP Row Card"
{
    PageType = Card;
    SourceTable = "NSP Row";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Sourced; "NSP Row Part")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
        area(FactBoxes)
        {
            part(MessagePart; "NSP Message Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowMessage)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.MessagePart.Page.SetMessage(Rec.Message);
                end;
            }
            action(RefreshSourced)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Sourced.Page.Refresh();
                end;
            }
        }
    }

    // Declared only so the host has OnAfterGetCurrRecord, the trigger whose host move sets a part's kept view back.
    trigger OnAfterGetCurrRecord()
    begin
        CurrRecordNo := Rec."No.";
    end;

    var
        CurrRecordNo: Code[20];
}
