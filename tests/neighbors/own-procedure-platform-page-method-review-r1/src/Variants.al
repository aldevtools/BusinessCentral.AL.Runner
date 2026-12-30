// Attributes, return values and two procedures of the name, in page code.
page 65331 "OPM2 VA"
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
                    R: Record "OPM2 Row";
                begin
                    case Log.Which() of
                        1: CurrPage.SaveRecord();
                        3: CurrPage.Update();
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

    [NonDebuggable]
    local procedure SaveRecord() begin Log.Add('own'); end;
    [TryFunction]
    local procedure Update() begin Log.Add('own'); end;
    [Scope('OnPrem')]
    procedure ObjectId(): Text begin Log.Add('own'); end;
    [Obsolete('probe', '1.0')]
    local procedure Run() begin Log.Add('own'); end;
    [IntegrationEvent(false, false)]
    local procedure RunModal() begin end;
    [IntegrationEvent(false, false)]
    local procedure SetSelectionFilter(var R: Record "OPM2 Row") begin end;
}

page 65332 "OPM2 VB"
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
                    R: Record "OPM2 Row";
                begin
                    case Log.Which() of
                        1: CurrPage.SaveRecord();
                        3: CurrPage.Update();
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

    [IntegrationEvent(false, false)]
    local procedure SaveRecord() begin end;
    [NonDebuggable]
    local procedure Update() begin Log.Add('own'); end;
    [TryFunction]
    local procedure RunModal() begin Log.Add('own'); end;
    [NonDebuggable]
    local procedure SetSelectionFilter(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    [IntegrationEvent(false, false)]
    local procedure Run() begin end;
}

page 65333 "OPM2 VR"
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

page 65334 "OPM2 VS"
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
                begin
                    case Log.Which() of
                        1: CurrPage.SaveRecord();
                        3: CurrPage.Update();
                        9: Log.Use(CurrPage.ObjectId());
                        13: CurrPage.RunModal();
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SaveRecord(): Text begin Log.Add('own'); end;
    local procedure Update(): Integer begin Log.Add('own'); end;
    local procedure ObjectId(): Integer begin Log.Add('own'); end;
    local procedure RunModal(): Boolean begin Log.Add('own'); end;
}

page 65335 "OPM2 VO"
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
    local procedure Update(T: Text) begin Log.Add('own2'); end;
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

codeunit 65316 "OPM2 Subscribers"
{
    var
        Log: Codeunit "OPM2 Log";

    [EventSubscriber(ObjectType::Page, Page::"OPM2 VA", 'RunModal', '', true, true)]
    local procedure VARunModal()
    begin
        Log.Add('own');
    end;

    [EventSubscriber(ObjectType::Page, Page::"OPM2 VA", 'SetSelectionFilter', '', true, true)]
    local procedure VASetSelectionFilter()
    begin
        Log.Add('own');
    end;

    [EventSubscriber(ObjectType::Page, Page::"OPM2 VB", 'SaveRecord', '', true, true)]
    local procedure VBSaveRecord()
    begin
        Log.Add('own');
    end;

    [EventSubscriber(ObjectType::Page, Page::"OPM2 VB", 'Run', '', true, true)]
    local procedure VBRun()
    begin
        Log.Add('own');
    end;
}
