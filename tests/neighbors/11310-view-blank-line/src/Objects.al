table 79820 "NB SL Row"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; "Component No."; Code[20]) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
        key(Component; "Component No.") { }
    }
}

page 79821 "NB SL Part"
{
    PageType = ListPart;
    SourceTable = "NB SL Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ComponentNo; Rec."Component No.") { ApplicationArea = All; }
            }
        }
    }

    procedure Refill()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
        Rec."Line No." := 2;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
        CurrPage.Update(false);
    end;
}

page 79822 "NB SL Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB SL Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Build)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Lines.Page.Refill();
                end;
            }
        }
    }
}

page 79823 "NB SL Stored Part"
{
    PageType = ListPart;
    SourceTable = "NB SL Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(ComponentNo; Rec."Component No.") { ApplicationArea = All; }
            }
        }
    }

    procedure Refill()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
        Rec."Line No." := 2;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
        CurrPage.Update(false);
    end;
}

page 79824 "NB SL Stored Host"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(Lines; "NB SL Stored Part") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Build)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Lines.Page.Refill();
                end;
            }
        }
    }
}
