table 58770 "NB FC Base Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
}

page 58770 "NB FC Base Card"
{
    PageType = Card;
    ApplicationArea = All;
    SourceTable = "NB FC Base Row";

    layout
    {
        area(Content)
        {
            field(IdCtl; Rec.Id) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Delete)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Delete(true);
                end;
            }
        }
    }
}
