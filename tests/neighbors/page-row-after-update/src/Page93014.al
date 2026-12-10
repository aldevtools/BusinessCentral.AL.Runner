page 93014 "NB10563 NonKeyChanged_View"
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
                    Rec.Id := 3; Rec.Name := 'X';
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Grp, 1);
    end;

    
}
