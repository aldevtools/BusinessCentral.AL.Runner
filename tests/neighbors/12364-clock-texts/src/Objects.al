table 50000 "NB Clock"
{
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; T; Time) { }
        field(3; DT; DateTime) { }
        field(4; D; Date) { }
    }
    keys
    {
        key(PK; "Code") { }
    }
}

page 50000 "NB Clock Card"
{
    PageType = Card;
    SourceTable = "NB Clock";

    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(T; Rec.T) { ApplicationArea = All; }
            field(DT; Rec.DT) { ApplicationArea = All; }
            field(TVar; TVar) { ApplicationArea = All; }
            field(DTVar; DTVar) { ApplicationArea = All; }
            part(Lines; "NB Clock Part") { ApplicationArea = All; }
        }
    }

    var
        TVar: Time;
        DTVar: DateTime;
}

page 50001 "NB Clock Part"
{
    PageType = CardPart;

    layout
    {
        area(Content)
        {
            field(PartT; PartT) { ApplicationArea = All; }
        }
    }

    var
        PartT: Time;
}
