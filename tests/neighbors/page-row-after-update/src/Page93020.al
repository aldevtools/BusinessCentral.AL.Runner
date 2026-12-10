page 93020 "NB10563 P93020"
{
    PageType = List;
    SourceTable = Field;
    ApplicationArea = All;
    UsageCategory = Lists;

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(No; Rec."No.") { ApplicationArea = All; } }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.SetRange(TableNo, 93001);
                    CurrPage.Update(true);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(TableNo, 93001);
    end;
}
