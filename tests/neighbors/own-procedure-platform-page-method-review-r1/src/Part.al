// An internal SaveRecord of the page itself, on a CardPart. Cell 1 as in "OPM2 PL".
page 65350 "OPM2 IS"
{
    PageType = CardPart;
    SourceTable = "OPM2 Row";

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    case Log.Which() of
                        1:
                            CurrPage.SaveRecord();
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    internal procedure SaveRecord()
    begin
        Log.Add('own');
    end;
}
