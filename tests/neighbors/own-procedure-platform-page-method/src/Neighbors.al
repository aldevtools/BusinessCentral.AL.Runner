// Shapes next to the measured ones: each keeps the procedure lookup unless a comment says it is measured or pinned.

page 50105 "NB12339 Other Signature"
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
                begin
                    CurrPage.SaveRecord();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB12339 Log";

    local procedure SaveRecord(Number: Integer)
    begin
        Log.Add('own');
    end;
}

page 50106 "NB12339 Two Procedures"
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
                begin
                    CurrPage.SaveRecord();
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

    local procedure SaveRecord(Number: Integer)
    begin
        Log.Add('other');
    end;
}

page 50107 "NB12339 Attributed"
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
                begin
                    CurrPage.SaveRecord();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB12339 Log";

    [NonDebuggable]
    local procedure SaveRecord()
    begin
        Log.Add('own');
    end;
}

page 50108 "NB12339 Base Access"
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

    procedure SaveRecord()
    begin
        Log.Add('base');
    end;

    internal procedure Update()
    begin
        Log.Add('base');
    end;
}

pageextension 50108 "NB12339 Base Access Ext" extends "NB12339 Base Access"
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
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "NB12339 Log";

    procedure Close()
    begin
        Log.Add('own');
    end;
}

page 50109 "NB12339 Part Lines"
{
    PageType = ListPart;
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
                begin
                    CurrPage.SaveRecord();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB12339 Log";

    internal procedure SaveRecord()
    begin
        Log.Add('own');
    end;
}

page 50110 "NB12339 Part Host"
{
    PageType = Card;
    SourceTable = "NB12339 Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(PK; Rec.PK) { ApplicationArea = All; }
            part(Lines; "NB12339 Part Lines") { ApplicationArea = All; }
        }
    }
}

page 50111 "NB12339 Integer Argument"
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
                begin
                    case Log.GetCell() of
                        1:
                            CurrPage.Update(5);
                        2:
                            Update(5);
                    end;
                end;
            }
        }
    }

    var
        Log: Codeunit "NB12339 Log";

    local procedure Update(Number: Integer)
    begin
        Log.Add('own');
    end;
}

// The internal SaveRecord forms outside the measured signature keep what the runner did before: the platform method
// on a ListPart, a refusal on any other page type.
page 50112 "NB12339 Return Lines"
{
    PageType = ListPart;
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
                begin
                    CurrPage.SaveRecord();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB12339 Log";

    internal procedure SaveRecord(): Boolean
    begin
        Log.Add('own');
    end;
}

page 50113 "NB12339 Return Host"
{
    PageType = Card;
    SourceTable = "NB12339 Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(PK; Rec.PK) { ApplicationArea = All; }
            part(Lines; "NB12339 Return Lines") { ApplicationArea = All; }
        }
    }
}

page 50114 "NB12339 Two Lines"
{
    PageType = ListPart;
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
                begin
                    CurrPage.SaveRecord();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB12339 Log";

    internal procedure SaveRecord()
    begin
        Log.Add('own');
    end;

    internal procedure SaveRecord(Number: Integer)
    begin
        Log.Add('own');
    end;
}

page 50115 "NB12339 Two Host"
{
    PageType = Card;
    SourceTable = "NB12339 Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(PK; Rec.PK) { ApplicationArea = All; }
            part(Lines; "NB12339 Two Lines") { ApplicationArea = All; }
        }
    }
}

page 50116 "NB12339 Return Card"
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
                begin
                    CurrPage.SaveRecord();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB12339 Log";

    internal procedure SaveRecord(): Boolean
    begin
        Log.Add('own');
    end;
}
