table 71000 "PFN Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 71001 "PFN Line"
{
    fields
    {
        field(1; "Head No."; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Name; Text[30]) { }
    }
    keys
    {
        key(PK; "Head No.", "Line No.") { Clustered = true; }
        key(ByName; Name) { }
    }
}

codeunit 71002 "PFN Log"
{
    SingleInstance = true;

    var
        Text: Text;

    procedure Add(T: Text)
    begin
        Text += T + ';';
    end;

    procedure Take() R: Text
    begin
        R := Text;
        Text := '';
    end;
}

codeunit 71003 "PFN Seed"
{
    procedure Lines(HeadNo: Code[10]; Count: Integer)
    var
        Head: Record "PFN Head";
        Line: Record "PFN Line";
        i: Integer;
    begin
        Head."No." := HeadNo;
        Head.Insert();
        for i := 1 to Count do begin
            Line.Init();
            Line."Head No." := HeadNo;
            Line."Line No." := i;
            Line.Name := HeadNo + Format(i);
            Line.Insert();
        end;
    end;
}

page 71011 "PFN F"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71012 "PFN GC"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('G:' + Format(Rec."Line No."));
    end;
    trigger OnAfterGetCurrRecord()
    begin
        L.Add('C:' + Format(Rec."Line No."));
    end;

    var
        L: Codeunit "PFN Log";
}

page 71013 "PFN Temp"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;
    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        L.Add('N' + Format(Steps) + ':' + Format(Rec."Line No."));
        exit(Moved);
    end;
    trigger OnOpenPage()
    var
        i: Integer;
    begin
        for i := 1 to 3 do begin
            Rec.Init();
            Rec."Head No." := 'A';
            Rec."Line No." := i;
            Rec.Name := 'T' + Format(i);
            Rec.Insert();
        end;
        Rec.FindFirst();
    end;

    var
        L: Codeunit "PFN Log";
}

page 71014 "PFN No Insert"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71015 "PFN Skipping"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    begin
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        if not Rec.Find(Which) then
            exit(false);
        if Rec."Line No." = 2 then
            exit(Rec.Next() <> 0);
        exit(true);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71016 "PFN Ext"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71017 "PFN Sub"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71018 "PFN Viewed"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableView = where("Line No." = filter(> 0));

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71019 "PFN NewRec"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;
    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        L.Add('NEW');
    end;

    var
        L: Codeunit "PFN Log";
}

page 71020 "PFN OpenStored"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;
    trigger OnOpenPage()
    begin
        L.Add('O');
    end;

    var
        L: Codeunit "PFN Log";
}

page 71021 "PFN G Only"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        L.Add('G:' + Format(Rec."Line No."));
    end;

    var
        L: Codeunit "PFN Log";
}

page 71022 "PFN N Only"
{
    PageType = Worksheet;
    SourceTable = "PFN Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        L.Add('N' + Format(Steps) + ':' + Format(Rec."Line No."));
        exit(Moved);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71023 "PFN Part F"
{
    PageType = ListPart;
    SourceTable = "PFN Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        L.Add('F' + Which + ':' + Format(Rec."Line No."));
        exit(Found);
    end;

    var
        L: Codeunit "PFN Log";
}

page 71024 "PFN Card"
{
    PageType = Card;
    SourceTable = "PFN Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Lines; "PFN Part F")
            {
                ApplicationArea = All;
                SubPageLink = "Head No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Refresh)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
        }
    }
}

pageextension 71030 "PFN Ext Ext" extends "PFN Ext"
{
    layout
    {
        addlast(Rows)
        {
            field("Head No."; Rec."Head No.") { ApplicationArea = All; }
        }
    }
}

codeunit 71004 "PFN Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"PFN Sub", 'OnOpenPageEvent', '', false, false)]
    local procedure OnOpenSub(var Rec: Record "PFN Line")
    begin
    end;
}
