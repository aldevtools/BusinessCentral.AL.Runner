// Document hosts over a line table whose key is the line number alone: D1 has lines 10, 20, 30 and D2 has 15, 25, 35.
// Trace: R/C host OnAfterGetRecord/OnAfterGetCurrRecord, r/c and s the parts, f the FactBox, F the host's OnFindRecord,
// A/E start and end of the action.
codeunit 80600 "NB SR Log"
{
    SingleInstance = true;

    var
        Trace: Text;
        LineToDelete: Integer;

    procedure Add(Entry: Text)
    begin
        if Trace <> '' then
            Trace += ' ';
        Trace += Entry;
    end;

    procedure Take() Result: Text
    begin
        Result := Trace;
        Trace := '';
    end;

    procedure SetDelete(LineNo: Integer)
    begin
        LineToDelete := LineNo;
    end;

    procedure Act()
    var
        Line: Record "NB SR Line";
    begin
        Add('A');
        if LineToDelete <> 0 then begin
            Line.Get(LineToDelete);
            Line.Delete();
        end;
        Add('E');
    end;
}

table 80600 "NB SR Doc"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Descr; Text[30]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 80601 "NB SR Line"
{
    fields
    {
        field(1; "Line No."; Integer) { }
        field(2; "Doc No."; Code[10]) { }
    }
    keys
    {
        key(PK; "Line No.") { Clustered = true; }
        key(ByDoc; "Doc No.", "Line No.") { }
    }
}

page 80600 "NB SR Both"
{
    PageType = ListPart;
    SourceTable = "NB SR Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('r' + Format(Rec."Line No."));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('c' + Format(Rec."Line No."));
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80601 "NB SR Read"
{
    PageType = ListPart;
    SourceTable = "NB SR Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('r' + Format(Rec."Line No."));
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80602 "NB SR Read 2"
{
    PageType = ListPart;
    SourceTable = "NB SR Line";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('s' + Format(Rec."Line No."));
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80603 "NB SR Fact"
{
    PageType = CardPart;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field(Descr; Rec.Descr) { ApplicationArea = All; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('f' + Rec."No.");
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80610 "NB SR Read Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                end;
            }
            action(ActUpdate)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                    CurrPage.Update();
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80611 "NB SR Siblings Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB SR Read") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
            part(Lines2; "NB SR Read 2") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80612 "NB SR Fact Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB SR Both") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
        area(FactBoxes)
        {
            part(Fact; "NB SR Fact") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80613 "NB SR Silent Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB SR Both") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                end;
            }
        }
    }

    var
        Log: Codeunit "NB SR Log";
}

page 80614 "NB SR Find Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB SR Both") { ApplicationArea = All; SubPageLink = "Doc No." = field("No."); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Act();
                end;
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        Log.Add('F' + Which);
        exit(Rec.Find(Which));
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80615 "NB SR Const Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB SR Both") { ApplicationArea = All; SubPageLink = "Doc No." = const('D1'); }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    var
        Log: Codeunit "NB SR Log";
}

page 80616 "NB SR Filter Doc"
{
    PageType = Document;
    SourceTable = "NB SR Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "NB SR Both") { ApplicationArea = All; SubPageLink = "Doc No." = filter('D1'); }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Act();
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Log.Add('R' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;

    var
        Log: Codeunit "NB SR Log";
}
