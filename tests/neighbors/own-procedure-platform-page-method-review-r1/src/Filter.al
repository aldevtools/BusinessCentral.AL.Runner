// SetSelectionFilter: the own parameter's table and `temporary`, in page code and page extension code.
page 65315 "OPM2 F Src"
{
    PageType = Card;
    SourceTable = "OPM2 Row";

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    A: Record "OPM2 Row";
                    AT: Record "OPM2 Row" temporary;
                    B: Record "OPM2 Other";
                    BT: Record "OPM2 Other" temporary;
                begin
                    case Log.Which() of
                        1: CurrPage.SetSelectionFilter(A);
                        2: CurrPage.SetSelectionFilter(AT);
                        3: CurrPage.SetSelectionFilter(B);
                        4: CurrPage.SetSelectionFilter(BT);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SetSelectionFilter(var R: Record "OPM2 Row") begin Log.Add('own'); end;
}

page 65316 "OPM2 F SrcTemp"
{
    PageType = Card;
    SourceTable = "OPM2 Row";

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    A: Record "OPM2 Row";
                    AT: Record "OPM2 Row" temporary;
                begin
                    case Log.Which() of
                        1: CurrPage.SetSelectionFilter(A);
                        2: CurrPage.SetSelectionFilter(AT);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SetSelectionFilter(var R: Record "OPM2 Row" temporary) begin Log.Add('own'); end;
}

page 65317 "OPM2 F Other"
{
    PageType = Card;
    SourceTable = "OPM2 Row";

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    B: Record "OPM2 Other";
                    BT: Record "OPM2 Other" temporary;
                begin
                    case Log.Which() of
                        3: CurrPage.SetSelectionFilter(B);
                        4: CurrPage.SetSelectionFilter(BT);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SetSelectionFilter(var R: Record "OPM2 Other") begin Log.Add('own'); end;
}

page 65318 "OPM2 F OtherTemp"
{
    PageType = Card;
    SourceTable = "OPM2 Row";

    actions
    {
        area(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    B: Record "OPM2 Other";
                    BT: Record "OPM2 Other" temporary;
                begin
                    case Log.Which() of
                        3: CurrPage.SetSelectionFilter(B);
                        4: CurrPage.SetSelectionFilter(BT);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SetSelectionFilter(var R: Record "OPM2 Other" temporary) begin Log.Add('own'); end;
}

page 65319 "OPM2 X Src" { PageType = Card; SourceTable = "OPM2 Row"; }
page 65320 "OPM2 X SrcTemp" { PageType = Card; SourceTable = "OPM2 Row"; }
page 65321 "OPM2 X Other" { PageType = Card; SourceTable = "OPM2 Row"; }
page 65322 "OPM2 X OtherTemp" { PageType = Card; SourceTable = "OPM2 Row"; }

pageextension 65319 "OPM2 X Src Ext" extends "OPM2 X Src"
{
    actions
    {
        addlast(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    A: Record "OPM2 Row";
                    AT: Record "OPM2 Row" temporary;
                    B: Record "OPM2 Other";
                    BT: Record "OPM2 Other" temporary;
                begin
                    case Log.Which() of
                        1: CurrPage.SetSelectionFilter(A);
                        2: CurrPage.SetSelectionFilter(AT);
                        3: CurrPage.SetSelectionFilter(B);
                        4: CurrPage.SetSelectionFilter(BT);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SetSelectionFilter(var R: Record "OPM2 Row") begin Log.Add('own'); end;
}

pageextension 65320 "OPM2 X SrcTemp Ext" extends "OPM2 X SrcTemp"
{
    actions
    {
        addlast(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    A: Record "OPM2 Row";
                    AT: Record "OPM2 Row" temporary;
                begin
                    case Log.Which() of
                        1: CurrPage.SetSelectionFilter(A);
                        2: CurrPage.SetSelectionFilter(AT);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SetSelectionFilter(var R: Record "OPM2 Row" temporary) begin Log.Add('own'); end;
}

pageextension 65321 "OPM2 X Other Ext" extends "OPM2 X Other"
{
    actions
    {
        addlast(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    B: Record "OPM2 Other";
                    BT: Record "OPM2 Other" temporary;
                begin
                    case Log.Which() of
                        3: CurrPage.SetSelectionFilter(B);
                        4: CurrPage.SetSelectionFilter(BT);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SetSelectionFilter(var R: Record "OPM2 Other") begin Log.Add('own'); end;
}

pageextension 65322 "OPM2 X OtherTemp Ext" extends "OPM2 X OtherTemp"
{
    actions
    {
        addlast(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    B: Record "OPM2 Other";
                    BT: Record "OPM2 Other" temporary;
                begin
                    case Log.Which() of
                        3: CurrPage.SetSelectionFilter(B);
                        4: CurrPage.SetSelectionFilter(BT);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SetSelectionFilter(var R: Record "OPM2 Other" temporary) begin Log.Add('own'); end;
}
