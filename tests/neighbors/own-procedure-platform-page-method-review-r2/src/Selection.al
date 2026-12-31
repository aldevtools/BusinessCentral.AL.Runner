// SetSelectionFilter into a record of another table, with and without an own declaration.
page 65361 "OPR2 SelOwn"
{
    PageType = Card;
    SourceTable = "OPR2 Row";

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    if not Try() then
                        Log.Add(GetLastErrorCode() + ' ' + GetLastErrorText());
                end;
            }
        }
    }

    var
        Log: Codeunit "OPR2 Log";

    [TryFunction]
    local procedure Try()
    var
        B: Record "OPR2 Other";
    begin
        CurrPage.SetSelectionFilter(B);
    end;

    local procedure SetSelectionFilter(var R: Record "OPR2 Row") begin Log.Add('own'); end;
}

page 65362 "OPR2 SelNone"
{
    PageType = Card;
    SourceTable = "OPR2 Row";

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    if not Try() then
                        Log.Add(GetLastErrorCode() + ' ' + GetLastErrorText());
                end;
            }
        }
    }

    var
        Log: Codeunit "OPR2 Log";

    [TryFunction]
    local procedure Try()
    var
        B: Record "OPR2 Other";
    begin
        CurrPage.SetSelectionFilter(B);
    end;
}

// Zero- and one-parameter own declarations beside the same one-argument call, on a list standing on a row.
page 65380 "OPR2 L0"
{
    PageType = List;
    SourceTable = "OPR2 Row";

    layout { area(Content) { repeater(R) { field(PK; Rec.PK) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    S: Record "OPR2 Row";
                begin
                    CurrPage.SetSelectionFilter(S);
                    Log.Add(Format(S.Count()) + ' ' + S.GetFilters());
                end;
            }
        }
    }

    var
        Log: Codeunit "OPR2 Log";

    local procedure SetSelectionFilter() begin Log.Add('own0'); end;
}

page 65381 "OPR2 L01"
{
    PageType = List;
    SourceTable = "OPR2 Row";

    layout { area(Content) { repeater(R) { field(PK; Rec.PK) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    S: Record "OPR2 Row";
                begin
                    CurrPage.SetSelectionFilter(S);
                    Log.Add(Format(S.Count()) + ' ' + S.GetFilters());
                end;
            }
        }
    }

    var
        Log: Codeunit "OPR2 Log";

    local procedure SetSelectionFilter() begin Log.Add('own0'); end;
    local procedure SetSelectionFilter(var R: Record "OPR2 Row") begin Log.Add('own1'); end;
}
