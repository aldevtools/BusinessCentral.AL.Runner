// Attributes, return values and overloads in page extension code; one overload across the page and its extension.
page 65336 "OPM2 WA" { PageType = Card; SourceTable = "OPM2 Row"; }
page 65337 "OPM2 WR" { PageType = Card; SourceTable = "OPM2 Row"; }
page 65338 "OPM2 WO" { PageType = Card; SourceTable = "OPM2 Row"; }
page 65339 "OPM2 WC"
{
    PageType = Card;
    SourceTable = "OPM2 Row";

    var
        Log: Codeunit "OPM2 Log";

    protected procedure SaveRecord(I: Integer) begin Log.Add('own2'); end;
}

pageextension 65336 "OPM2 WA Ext" extends "OPM2 WA"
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
                    R: Record "OPM2 Row";
                begin
                    case Log.Which() of
                        1: CurrPage.SaveRecord();
                        3: CurrPage.Update();
                        6: CurrPage.Close();
                        8: CurrPage.SetSelectionFilter(R);
                        11: CurrPage.Run();
                        13: CurrPage.RunModal();
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    [NonDebuggable]
    local procedure SaveRecord() begin Log.Add('own'); end;
    [TryFunction]
    local procedure Update() begin Log.Add('own'); end;
    [NonDebuggable]
    local procedure Close() begin Log.Add('own'); end;
    [Obsolete('probe', '1.0')]
    local procedure SetSelectionFilter(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    [TryFunction]
    local procedure Run() begin Log.Add('own'); end;
    [NonDebuggable]
    local procedure RunModal() begin Log.Add('own'); end;
}

pageextension 65337 "OPM2 WR Ext" extends "OPM2 WR"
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
                    R: Record "OPM2 Row";
                begin
                    case Log.Which() of
                        1: CurrPage.SaveRecord();
                        3: CurrPage.Update();
                        6: CurrPage.Close();
                        8: CurrPage.SetSelectionFilter(R);
                        9: Log.Use(CurrPage.ObjectId());
                        11: CurrPage.Run();
                        13: CurrPage.RunModal();
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SaveRecord(): Boolean begin Log.Add('own'); end;
    local procedure Update(): Boolean begin Log.Add('own'); end;
    local procedure Close(): Boolean begin Log.Add('own'); end;
    local procedure SetSelectionFilter(var R: Record "OPM2 Row"): Boolean begin Log.Add('own'); end;
    local procedure ObjectId() begin Log.Add('own'); end;
    local procedure Run(): Boolean begin Log.Add('own'); end;
    local procedure RunModal(): Action begin Log.Add('own'); end;
}

pageextension 65338 "OPM2 WO Ext" extends "OPM2 WO"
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
                    R: Record "OPM2 Row";
                begin
                    case Log.Which() of
                        1: CurrPage.SaveRecord();
                        3: CurrPage.Update();
                        5: CurrPage.Update(false);
                        6: CurrPage.Close();
                        8: CurrPage.SetSelectionFilter(R);
                        9: Log.Use(CurrPage.ObjectId());
                        11: CurrPage.Run();
                        13: CurrPage.RunModal();
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SaveRecord() begin Log.Add('own'); end;
    local procedure SaveRecord(I: Integer) begin Log.Add('own2'); end;
    local procedure Update() begin Log.Add('own'); end;
    local procedure Update(I: Integer) begin Log.Add('own2'); end;
    local procedure Close() begin Log.Add('own'); end;
    local procedure Close(I: Integer) begin Log.Add('own2'); end;
    local procedure SetSelectionFilter(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    local procedure SetSelectionFilter(var R: Record "OPM2 Row"; I: Integer) begin Log.Add('own2'); end;
    local procedure ObjectId(): Text begin Log.Add('own'); end;
    local procedure ObjectId(I: Integer): Text begin Log.Add('own2'); end;
    local procedure Run() begin Log.Add('own'); end;
    local procedure Run(I: Integer) begin Log.Add('own2'); end;
    local procedure RunModal() begin Log.Add('own'); end;
    local procedure RunModal(I: Integer) begin Log.Add('own2'); end;
}

pageextension 65339 "OPM2 WC Ext" extends "OPM2 WC"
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
                        1: CurrPage.SaveRecord();
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SaveRecord() begin Log.Add('own'); end;
}
