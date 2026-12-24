table 79930 "NSS Row"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Note; Text[100]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 79930 "NSS Part"
{
    PageType = CardPart;

    layout
    {
        area(Content)
        {
            field(Shown; Shown) { ApplicationArea = All; }
        }
    }

    var
        Shown: Text;

    procedure SetShown(Value: Text)
    begin
        Shown := Value;
    end;

    procedure SetShownAndUpdate(Value: Text)
    begin
        Shown := Value;
        CurrPage.Update(false);
    end;
}

page 79931 "NSS Row Part"
{
    PageType = CardPart;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field(Note; Rec.Note) { ApplicationArea = All; }
        }
    }
}

page 79932 "NSS Document"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79933 "NSS Card"
{
    PageType = Card;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79934 "NSS List"
{
    PageType = List;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            }
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79935 "NSS ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79936 "NSS Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            }
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}

page 79937 "NSS Document Upd"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShownAndUpdate(Rec.Note);
    end;
}

page 79938 "NSS Document AGR"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Msg.Page.SetShownAndUpdate(Rec.Note);
    end;
}

page 79939 "NSS Doc Saves"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.SaveRecord();
    end;
}

page 79941 "NSS Doc Updates"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;

    trigger OnAfterGetRecord()
    begin
        CurrPage.Update(false);
    end;
}

page 79942 "NSS Doc Modifies"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        exit(true);
    end;
}

page 79943 "NSS Doc Sets"
{
    PageType = Document;
    SourceTable = "NSS Row";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Note; Rec.Note) { ApplicationArea = All; }
            part(Msg; "NSS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Mark)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Msg.Page.SetShown('A');
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Msg.Page.SetShown(Rec.Note);
    end;
}
