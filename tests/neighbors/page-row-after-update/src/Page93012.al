page 93012 "NB10563 P93012"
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
                    Other.Get(3); Rec := Other;
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Grp, 1);
    end;

    trigger OnAfterGetRecord() begin end; trigger OnAfterGetCurrRecord() begin end;
}
