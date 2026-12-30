// Where the own procedure is declared and with which access modifier. PL: page code, local.
page 65323 "OPM2 PL"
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
                    S: Text;
                    B: Boolean;
                begin
                    case Log.Which() of
                        1: CurrPage.SaveRecord();
                        2: CurrPage.SaveRecord;
                        3: CurrPage.Update();
                        4: CurrPage.Update;
                        5: CurrPage.Update(false);
                        6: CurrPage.Close();
                        7: CurrPage.Close;
                        8: CurrPage.SetSelectionFilter(R);
                        9: S := CurrPage.ObjectId();
                        10: S := CurrPage.ObjectId;
                        11: CurrPage.Run();
                        12: CurrPage.Run;
                        13: CurrPage.RunModal();
                        14: CurrPage.RunModal;
                        15: CurrPage.SetTableView(R);
                        16: CurrPage.SetRecord(R);
                        17: CurrPage.GetRecord(R);
                        18: CurrPage.Activate();
                        19: B := CurrPage.Editable();
                        20: B := CurrPage.LookupMode();
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SaveRecord() begin Log.Add('own'); end;
    local procedure Update() begin Log.Add('own'); end;
    local procedure Close() begin Log.Add('own'); end;
    local procedure SetSelectionFilter(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    local procedure ObjectId(): Text begin Log.Add('own'); end;
    local procedure Run() begin Log.Add('own'); end;
    local procedure RunModal() begin Log.Add('own'); end;
    local procedure SetTableView(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    local procedure SetRecord(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    local procedure GetRecord(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    local procedure Activate() begin Log.Add('own'); end;
}

page 65324 "OPM2 EL" { PageType = Card; SourceTable = "OPM2 Row"; }
page 65325 "OPM2 EP" { PageType = Card; SourceTable = "OPM2 Row"; }
page 65326 "OPM2 EI" { PageType = Card; SourceTable = "OPM2 Row"; }
page 65327 "OPM2 ET" { PageType = Card; SourceTable = "OPM2 Row"; }

pageextension 65324 "OPM2 EL Ext" extends "OPM2 EL"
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
                    S: Text;
                    B: Boolean;
                begin
                    case Log.Which() of
                        1: CurrPage.SaveRecord();
                        2: CurrPage.SaveRecord;
                        3: CurrPage.Update();
                        4: CurrPage.Update;
                        5: CurrPage.Update(false);
                        6: CurrPage.Close();
                        7: CurrPage.Close;
                        8: CurrPage.SetSelectionFilter(R);
                        9: S := CurrPage.ObjectId();
                        10: S := CurrPage.ObjectId;
                        11: CurrPage.Run();
                        12: CurrPage.Run;
                        13: CurrPage.RunModal();
                        14: CurrPage.RunModal;
                        15: CurrPage.SetTableView(R);
                        16: CurrPage.SetRecord(R);
                        17: CurrPage.GetRecord(R);
                        18: CurrPage.Activate();
                        19: B := CurrPage.Editable();
                        20: B := CurrPage.LookupMode();
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    local procedure SaveRecord() begin Log.Add('own'); end;
    local procedure Update() begin Log.Add('own'); end;
    local procedure Close() begin Log.Add('own'); end;
    local procedure SetSelectionFilter(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    local procedure ObjectId(): Text begin Log.Add('own'); end;
    local procedure Run() begin Log.Add('own'); end;
    local procedure RunModal() begin Log.Add('own'); end;
    local procedure SetTableView(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    local procedure SetRecord(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    local procedure GetRecord(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    local procedure Activate() begin Log.Add('own'); end;
}

pageextension 65325 "OPM2 EP Ext" extends "OPM2 EP"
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
                    S: Text;
                    B: Boolean;
                begin
                    case Log.Which() of
                        1: CurrPage.SaveRecord();
                        2: CurrPage.SaveRecord;
                        3: CurrPage.Update();
                        4: CurrPage.Update;
                        5: CurrPage.Update(false);
                        6: CurrPage.Close();
                        7: CurrPage.Close;
                        8: CurrPage.SetSelectionFilter(R);
                        9: S := CurrPage.ObjectId();
                        10: S := CurrPage.ObjectId;
                        11: CurrPage.Run();
                        12: CurrPage.Run;
                        13: CurrPage.RunModal();
                        14: CurrPage.RunModal;
                        15: CurrPage.SetTableView(R);
                        16: CurrPage.SetRecord(R);
                        17: CurrPage.GetRecord(R);
                        18: CurrPage.Activate();
                        19: B := CurrPage.Editable();
                        20: B := CurrPage.LookupMode();
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    procedure SaveRecord() begin Log.Add('own'); end;
    procedure Update() begin Log.Add('own'); end;
    procedure Close() begin Log.Add('own'); end;
    procedure SetSelectionFilter(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    procedure ObjectId(): Text begin Log.Add('own'); end;
    procedure Run() begin Log.Add('own'); end;
    procedure RunModal() begin Log.Add('own'); end;
    procedure SetTableView(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    procedure SetRecord(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    procedure GetRecord(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    procedure Activate() begin Log.Add('own'); end;
}

pageextension 65326 "OPM2 EI Ext" extends "OPM2 EI"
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
                    S: Text;
                    B: Boolean;
                begin
                    case Log.Which() of
                        1: CurrPage.SaveRecord();
                        2: CurrPage.SaveRecord;
                        3: CurrPage.Update();
                        4: CurrPage.Update;
                        5: CurrPage.Update(false);
                        6: CurrPage.Close();
                        7: CurrPage.Close;
                        8: CurrPage.SetSelectionFilter(R);
                        9: S := CurrPage.ObjectId();
                        10: S := CurrPage.ObjectId;
                        11: CurrPage.Run();
                        12: CurrPage.Run;
                        13: CurrPage.RunModal();
                        14: CurrPage.RunModal;
                        15: CurrPage.SetTableView(R);
                        16: CurrPage.SetRecord(R);
                        17: CurrPage.GetRecord(R);
                        18: CurrPage.Activate();
                        19: B := CurrPage.Editable();
                        20: B := CurrPage.LookupMode();
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    internal procedure SaveRecord() begin Log.Add('own'); end;
    internal procedure Update() begin Log.Add('own'); end;
    internal procedure Close() begin Log.Add('own'); end;
    internal procedure SetSelectionFilter(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    internal procedure ObjectId(): Text begin Log.Add('own'); end;
    internal procedure Run() begin Log.Add('own'); end;
    internal procedure RunModal() begin Log.Add('own'); end;
    internal procedure SetTableView(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    internal procedure SetRecord(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    internal procedure GetRecord(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    internal procedure Activate() begin Log.Add('own'); end;
}

pageextension 65327 "OPM2 ET Ext" extends "OPM2 ET"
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
                    S: Text;
                    B: Boolean;
                begin
                    case Log.Which() of
                        1: CurrPage.SaveRecord();
                        2: CurrPage.SaveRecord;
                        3: CurrPage.Update();
                        4: CurrPage.Update;
                        5: CurrPage.Update(false);
                        6: CurrPage.Close();
                        7: CurrPage.Close;
                        8: CurrPage.SetSelectionFilter(R);
                        9: S := CurrPage.ObjectId();
                        10: S := CurrPage.ObjectId;
                        11: CurrPage.Run();
                        12: CurrPage.Run;
                        13: CurrPage.RunModal();
                        14: CurrPage.RunModal;
                        15: CurrPage.SetTableView(R);
                        16: CurrPage.SetRecord(R);
                        17: CurrPage.GetRecord(R);
                        18: CurrPage.Activate();
                        19: B := CurrPage.Editable();
                        20: B := CurrPage.LookupMode();
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "OPM2 Log";

    protected procedure SaveRecord() begin Log.Add('own'); end;
    protected procedure Update() begin Log.Add('own'); end;
    protected procedure Close() begin Log.Add('own'); end;
    protected procedure SetSelectionFilter(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    protected procedure ObjectId(): Text begin Log.Add('own'); end;
    protected procedure Run() begin Log.Add('own'); end;
    protected procedure RunModal() begin Log.Add('own'); end;
    protected procedure SetTableView(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    protected procedure SetRecord(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    protected procedure GetRecord(var R: Record "OPM2 Row") begin Log.Add('own'); end;
    protected procedure Activate() begin Log.Add('own'); end;
}
