page 93023 "NB10563 P93023"
{
    PageType = List;
    SourceTable = "NB10563 Row";
    ApplicationArea = All;
    UsageCategory = Lists;

    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { ApplicationArea = All; } field(Name; Rec.Name) { ApplicationArea = All; } }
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
                var
                    Other: Record "NB10563 Row";
                begin
                    Other.Get(3); Rec.TransferFields(Other, true);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
    end;


}
