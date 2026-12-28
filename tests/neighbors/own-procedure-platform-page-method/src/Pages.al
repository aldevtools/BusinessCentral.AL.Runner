table 50100 "NB12339 Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; PK; Integer) { }
    }

    keys
    {
        key(PK; PK) { Clustered = true; }
    }
}

codeunit 50100 "NB12339 Log"
{
    SingleInstance = true;

    var
        Logged: Text;
        Cell: Integer;

    procedure Add(Value: Text)
    begin
        Logged += Value;
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Logged;
        Logged := '';
        exit(Result);
    end;

    procedure SetCell(Value: Integer)
    begin
        Cell := Value;
    end;

    procedure GetCell(): Integer
    begin
        exit(Cell);
    end;
}

page 50100 "NB12339 Local"
{
    PageType = Card;
    SourceTable = "NB12339 Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(PK; Rec.PK) { ApplicationArea = All; }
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
                    Row: Record "NB12339 Row";
                    Id: Text;
                begin
                    case Log.GetCell() of
                        1:
                            CurrPage.SaveRecord();
                        2:
                            CurrPage.Update();
                        4:
                            CurrPage.SetSelectionFilter(Row);
                        5:
                            Id := CurrPage.ObjectId();
                        6:
                            CurrPage.Run();
                        7:
                            CurrPage.RunModal();
                        8:
                            CurrPage.Close();
                        9:
                            CurrPage.SetTableView(Row);
                        10:
                            CurrPage.SetRecord(Row);
                        11:
                            CurrPage.GetRecord(Row);
                        12:
                            SaveRecord();
                        13:
                            Update();
                        15:
                            Close();
                        16:
                            SetSelectionFilter(Row);
                        17:
                            Id := ObjectId();
                        18:
                            Run();
                        19:
                            RunModal();
                    end;
                end;
            }
            action(GoFalse)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
            action(GoBareFalse)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Update(false);
                end;
            }
        }
    }

    var
        Log: Codeunit "NB12339 Log";

    local procedure SaveRecord()
    begin
        Log.Add('own');
    end;

    local procedure Update()
    begin
        Log.Add('own');
    end;

    local procedure Close()
    begin
        Log.Add('own');
    end;

    local procedure SetSelectionFilter(var Row: Record "NB12339 Row")
    begin
        Log.Add('own');
    end;

    local procedure ObjectId(): Text
    begin
        Log.Add('own');
    end;

    local procedure SetTableView(var Row: Record "NB12339 Row")
    begin
        Log.Add('own');
    end;

    local procedure SetRecord(var Row: Record "NB12339 Row")
    begin
        Log.Add('own');
    end;

    local procedure GetRecord(var Row: Record "NB12339 Row")
    begin
        Log.Add('own');
    end;

    local procedure Run()
    begin
        Log.Add('own');
    end;

    local procedure RunModal()
    begin
        Log.Add('own');
    end;
}

page 50101 "NB12339 Access"
{
    PageType = CardPart;
    SourceTable = "NB12339 Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(PK; Rec.PK) { ApplicationArea = All; }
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
                    Row: Record "NB12339 Row";
                begin
                    case Log.GetCell() of
                        1:
                            CurrPage.SaveRecord();
                        2:
                            CurrPage.Update();
                        3:
                            CurrPage.SetSelectionFilter(Row);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "NB12339 Log";

    procedure SaveRecord()
    begin
        Log.Add('own');
    end;

    internal procedure Update()
    begin
        Log.Add('own');
    end;

    protected procedure SetSelectionFilter(var Row: Record "NB12339 Row")
    begin
        Log.Add('own');
    end;
}

page 50102 "NB12339 List"
{
    PageType = List;
    SourceTable = "NB12339 Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(PK; Rec.PK) { ApplicationArea = All; }
            }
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
                    Id: Text;
                begin
                    case Log.GetCell() of
                        1:
                            CurrPage.SaveRecord;
                        2:
                            CurrPage.Update;
                        3:
                            Id := CurrPage.ObjectId;
                        4:
                            CurrPage.Close;
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "NB12339 Log";

    local procedure SaveRecord()
    begin
        Log.Add('own');
    end;

    local procedure Update()
    begin
        Log.Add('own');
    end;

    local procedure ObjectId(): Text
    begin
        Log.Add('own');
    end;

    local procedure Close()
    begin
        Log.Add('own');
    end;
}

page 50103 "NB12339 In Extension"
{
    PageType = Card;
    SourceTable = "NB12339 Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(PK; Rec.PK) { ApplicationArea = All; }
        }
    }
}

pageextension 50103 "NB12339 In Extension Ext" extends "NB12339 In Extension"
{
    actions
    {
        addlast(Processing)
        {
            action(GoExt)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Row: Record "NB12339 Row";
                    Id: Text;
                begin
                    case Log.GetCell() of
                        1:
                            CurrPage.SaveRecord();
                        2:
                            CurrPage.Update();
                        4:
                            CurrPage.Close();
                        5:
                            CurrPage.SetSelectionFilter(Row);
                        6:
                            Id := CurrPage.ObjectId();
                        7:
                            CurrPage.Run();
                        8:
                            SaveRecord();
                    end;
                end;
            }
            action(GoExtFalse)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }

    var
        Log: Codeunit "NB12339 Log";

    local procedure SaveRecord()
    begin
        Log.Add('own');
    end;

    local procedure Update()
    begin
        Log.Add('own');
    end;

    local procedure Close()
    begin
        Log.Add('own');
    end;

    local procedure SetSelectionFilter(var Row: Record "NB12339 Row")
    begin
        Log.Add('own');
    end;

    local procedure ObjectId(): Text
    begin
        Log.Add('own');
    end;

    local procedure Run()
    begin
        Log.Add('own');
    end;
}

page 50104 "NB12339 Protected In Base"
{
    PageType = Card;
    SourceTable = "NB12339 Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(PK; Rec.PK) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
        }
    }

    var
        Log: Codeunit "NB12339 Log";

    protected procedure SaveRecord()
    begin
        Log.Add('base');
    end;

    protected procedure Update()
    begin
        Log.Add('base');
    end;

    protected procedure Close()
    begin
        Log.Add('base');
    end;
}

pageextension 50104 "NB12339 Protected In Base Ext" extends "NB12339 Protected In Base"
{
    actions
    {
        addlast(Processing)
        {
            action(GoExt)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    case Log.GetCell() of
                        1:
                            CurrPage.SaveRecord();
                        2:
                            CurrPage.Update();
                        3:
                            CurrPage.Close();
                        4:
                            SaveRecord();
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "NB12339 Log";
}
