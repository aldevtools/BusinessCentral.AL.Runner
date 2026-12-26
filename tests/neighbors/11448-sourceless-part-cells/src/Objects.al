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
    procedure Empty()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        CurrPage.Update(false);
    end;

    procedure Forty()
    var
        I: Integer;
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        for I := 1 to 40 do begin
            Rec."Line No." := I;
            Rec."Component No." := 'P' + Format(141 - I);
            Rec.Insert();
        end;
        CurrPage.Update(false);
    end;

    procedure Late()
    begin
        Rec.Reset();
        Rec.DeleteAll();
        Rec.Init();
        Rec."Line No." := 1;
        Rec."Component No." := 'WHEEL';
        Rec.Insert();
        CurrPage.Update(false);
        Rec."Line No." := 2;
        Rec."Component No." := 'SADDLE';
        Rec.Insert();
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

            action(Empty)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Lines.Page.Empty();
                end;
            }

            action(Forty)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Lines.Page.Forty();
                end;
            }

            action(Late)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Lines.Page.Late();
                end;
            }
        }
    }
}
