// SetTableView, SetRecord and GetRecord from extension code: the own parameter's table and `temporary` (one extension
// each) against the argument's (cells 0..3: Row, Row temporary, Other, Other temporary).
page 65370 "OPR2 M0" { PageType = Card; SourceTable = "OPR2 Row"; }
page 65371 "OPR2 M1" { PageType = Card; SourceTable = "OPR2 Row"; }
page 65372 "OPR2 M2" { PageType = Card; SourceTable = "OPR2 Row"; }
page 65373 "OPR2 M3" { PageType = Card; SourceTable = "OPR2 Row"; }

pageextension 65370 "OPR2 M0 Ext" extends "OPR2 M0"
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
                    A0: Record "OPR2 Row";
                    A1: Record "OPR2 Row" temporary;
                    A2: Record "OPR2 Other";
                    A3: Record "OPR2 Other" temporary;
                begin
                    case Log.Which() of
                        0: CurrPage.SetTableView(A0);
                        1: CurrPage.SetTableView(A1);
                        2: CurrPage.SetTableView(A2);
                        3: CurrPage.SetTableView(A3);
                        10: CurrPage.SetRecord(A0);
                        11: CurrPage.SetRecord(A1);
                        12: CurrPage.SetRecord(A2);
                        13: CurrPage.SetRecord(A3);
                        20: CurrPage.GetRecord(A0);
                        21: CurrPage.GetRecord(A1);
                        22: CurrPage.GetRecord(A2);
                        23: CurrPage.GetRecord(A3);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPR2 Log";

    local procedure SetTableView(var R: Record "OPR2 Row") begin Log.Add('own'); end;
    local procedure SetRecord(var R: Record "OPR2 Row") begin Log.Add('own'); end;
    local procedure GetRecord(var R: Record "OPR2 Row") begin Log.Add('own'); end;
}

pageextension 65371 "OPR2 M1 Ext" extends "OPR2 M1"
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
                    A0: Record "OPR2 Row";
                    A1: Record "OPR2 Row" temporary;
                    A2: Record "OPR2 Other";
                    A3: Record "OPR2 Other" temporary;
                begin
                    case Log.Which() of
                        0: CurrPage.SetTableView(A0);
                        1: CurrPage.SetTableView(A1);
                        2: CurrPage.SetTableView(A2);
                        3: CurrPage.SetTableView(A3);
                        10: CurrPage.SetRecord(A0);
                        11: CurrPage.SetRecord(A1);
                        12: CurrPage.SetRecord(A2);
                        13: CurrPage.SetRecord(A3);
                        20: CurrPage.GetRecord(A0);
                        21: CurrPage.GetRecord(A1);
                        22: CurrPage.GetRecord(A2);
                        23: CurrPage.GetRecord(A3);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPR2 Log";

    local procedure SetTableView(var R: Record "OPR2 Row" temporary) begin Log.Add('own'); end;
    local procedure SetRecord(var R: Record "OPR2 Row" temporary) begin Log.Add('own'); end;
    local procedure GetRecord(var R: Record "OPR2 Row" temporary) begin Log.Add('own'); end;
}

pageextension 65372 "OPR2 M2 Ext" extends "OPR2 M2"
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
                    A0: Record "OPR2 Row";
                    A1: Record "OPR2 Row" temporary;
                    A2: Record "OPR2 Other";
                    A3: Record "OPR2 Other" temporary;
                begin
                    case Log.Which() of
                        0: CurrPage.SetTableView(A0);
                        1: CurrPage.SetTableView(A1);
                        2: CurrPage.SetTableView(A2);
                        3: CurrPage.SetTableView(A3);
                        10: CurrPage.SetRecord(A0);
                        11: CurrPage.SetRecord(A1);
                        12: CurrPage.SetRecord(A2);
                        13: CurrPage.SetRecord(A3);
                        20: CurrPage.GetRecord(A0);
                        21: CurrPage.GetRecord(A1);
                        22: CurrPage.GetRecord(A2);
                        23: CurrPage.GetRecord(A3);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPR2 Log";

    local procedure SetTableView(var R: Record "OPR2 Other") begin Log.Add('own'); end;
    local procedure SetRecord(var R: Record "OPR2 Other") begin Log.Add('own'); end;
    local procedure GetRecord(var R: Record "OPR2 Other") begin Log.Add('own'); end;
}

pageextension 65373 "OPR2 M3 Ext" extends "OPR2 M3"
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
                    A0: Record "OPR2 Row";
                    A1: Record "OPR2 Row" temporary;
                    A2: Record "OPR2 Other";
                    A3: Record "OPR2 Other" temporary;
                begin
                    case Log.Which() of
                        0: CurrPage.SetTableView(A0);
                        1: CurrPage.SetTableView(A1);
                        2: CurrPage.SetTableView(A2);
                        3: CurrPage.SetTableView(A3);
                        10: CurrPage.SetRecord(A0);
                        11: CurrPage.SetRecord(A1);
                        12: CurrPage.SetRecord(A2);
                        13: CurrPage.SetRecord(A3);
                        20: CurrPage.GetRecord(A0);
                        21: CurrPage.GetRecord(A1);
                        22: CurrPage.GetRecord(A2);
                        23: CurrPage.GetRecord(A3);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPR2 Log";

    local procedure SetTableView(var R: Record "OPR2 Other" temporary) begin Log.Add('own'); end;
    local procedure SetRecord(var R: Record "OPR2 Other" temporary) begin Log.Add('own'); end;
    local procedure GetRecord(var R: Record "OPR2 Other" temporary) begin Log.Add('own'); end;
}

// The argument is a global or a parameter; the own procedure of the name takes no argument.
page 65374 "OPR2 Glob" { PageType = Card; SourceTable = "OPR2 Row"; }

pageextension 65374 "OPR2 Glob Ext" extends "OPR2 Glob"
{
    actions
    {
        addlast(Processing)
        {
            action(Go)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    case Log.Which() of
                        0: CurrPage.GetRecord(G);
                        1: Call(G);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPR2 Log";
        G: Record "OPR2 Row";

    local procedure Call(var P: Record "OPR2 Row")
    begin
        CurrPage.GetRecord(P);
    end;

    local procedure GetRecord(var R: Record "OPR2 Row") begin Log.Add('own'); end;
}

page 65376 "OPR2 Zero" { PageType = Card; SourceTable = "OPR2 Row"; }

pageextension 65376 "OPR2 Zero Ext" extends "OPR2 Zero"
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
                    R: Record "OPR2 Row";
                begin
                    CurrPage.GetRecord(R);
                end;
            }
        }
    }

    var
        Log: Codeunit "OPR2 Log";

    local procedure GetRecord() begin Log.Add('own'); end;
}
