// Neighbors of al-runner issue 10340 (pages/part_kept_view.rs, pages/no_source_part_pins.rs): a FactBox part without a
// source table whose procedure, called from its host, runs CurrPage.Update. Table 79900, page 79901 and page 79902 are the
// reporter's repro of the issue under other names, served under assumption sourceless-part-own-update. The Card host and
// the other routes on the reporter's host are next to it and refused; the controls never reach the gate.
table 79900 "NSP Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Message; Text[100]) { }
        field(3; Flag; Boolean) { }
        field(4; Extra; Code[10]) { }
        field(5; Num; Integer) { }
        field(6; Day; Date) { }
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
            field(MessageText; MessageText)
            {
                ApplicationArea = All;
                Caption = 'Message Text';
            }
        }
    }

    procedure SetMessage(NewMessage: Text)
    begin
        MessageText := NewMessage;
        CurrPage.Update(false);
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
            }
        }
        area(FactBoxes)
        {
            part(MessagePart; "NSP Message Part")
            {
                ApplicationArea = All;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ShowMessage)
            {
                ApplicationArea = All;
                Caption = 'Show Message';

                trigger OnAction()
                begin
                    CurrPage.MessagePart.Page.SetMessage(Rec.Message);
                end;
            }
        }
    }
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
            part(QuietPart; "NSP Quiet Part") { ApplicationArea = All; }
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
            action(ShowQuiet)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.QuietPart.Page.SetMessage(Rec.Message);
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

// A part without a source table whose procedure runs no Update: never asked to keep a view.
page 79905 "NSP Quiet Part"
{
    PageType = CardPart;
    Editable = false;

    layout
    {
        area(Content)
        {
            field(QuietText; QuietText) { ApplicationArea = All; }
        }
    }

    procedure SetMessage(NewMessage: Text)
    begin
        QuietText := NewMessage;
    end;

    var
        QuietText: Text;
}
