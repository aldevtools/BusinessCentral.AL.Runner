table 50100 "ANS Row"
{
    fields
    {
        field(1; "Head Code"; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; Name; Text[30])
        {
            trigger OnValidate()
            var
                Hook: Codeunit "ANS Hook";
            begin
                Change(Hook.Take());
            end;
        }
        field(4; Shown; Code[10]) { InitValue = 'X'; }
    }

    keys
    {
        key(PK; "Head Code", "Line No.") { Clustered = true; }
    }

    /// <summary>Stores or deletes rows through another record variable: `+16000` stores one, `-14000` deletes one.</summary>
    procedure Change(Steps: Text)
    var
        Other: Record "ANS Row";
        Step: Text;
        No: Integer;
    begin
        foreach Step in Steps.Split(' ') do
            if Step <> '' then begin
                Evaluate(No, CopyStr(Step, 2));
                if Step[1] = '+' then
                    Other.Put(No, 'i', 'X')
                else begin
                    Other.Get('', No);
                    Other.Delete();
                end;
            end;
    end;

    /// <summary>Stores the lines 10 and `Last` of head H1: a List shows them, and a line typed there has no head.</summary>
    procedure PutOfHead(Last: Integer)
    var
        Other: Record "ANS Row";
    begin
        Other."Head Code" := 'H1';
        Other."Line No." := 10;
        Other.Name := 'i';
        Other.Insert();
        Other."Line No." := Last;
        Other.Insert();
    end;

    procedure Put(No: Integer; NewName: Text[30]; NewShown: Code[10])
    begin
        Init();
        "Line No." := No;
        Name := NewName;
        Shown := NewShown;
        Insert();
    end;
}

table 50101 "ANS Decimal"
{
    fields
    {
        field(1; "Line No."; Decimal) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

table 50102 "ANS Head"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Code; Code[10]) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50100 "ANS Hook"
{
    SingleInstance = true;

    var
        Steps: Text;

    procedure Set(NewSteps: Text)
    begin
        Steps := NewSteps;
    end;

    procedure Take() Result: Text
    begin
        Result := Steps;
        Steps := '';
    end;
}

page 50100 "ANS List"
{
    PageType = List;
    SourceTable = "ANS Row";
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Shown; Rec.Shown) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Load)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Change('+10000 +20000');
                end;
            }
            action(LoadFindSet)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Change('+10000 +20000');
                    Rec.FindSet();
                end;
            }
            action(LoadFindLast)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Change('+10000 +20000');
                    Rec.FindLast();
                end;
            }
            action(Refresh)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(false);
                end;
            }
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 50106 "ANS Delayed List"
{
    PageType = List;
    SourceTable = "ANS Row";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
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
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }
}

page 50101 "ANS Worksheet"
{
    PageType = Worksheet;
    SourceTable = "ANS Row";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Load)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Change('+10000 +20000');
                end;
            }
            action(LoadFindSet)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Change('+10000 +20000');
                    Rec.FindSet();
                end;
            }
        }
    }
}

page 50102 "ANS Worksheet With Trigger"
{
    PageType = Worksheet;
    SourceTable = "ANS Row";
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Load)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Change('+10000 +20000');
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Reads += 1;
    end;

    var
        Reads: Integer;
}

page 50103 "ANS Part"
{
    PageType = ListPart;
    SourceTable = "ANS Row";
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Load)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Change('+10000 +20000');
                end;
            }
        }
    }
}

page 50104 "ANS Card"
{
    PageType = Card;
    SourceTable = "ANS Head";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            part(Lines; "ANS Part")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
        }
    }
}

page 50105 "ANS Decimal List"
{
    PageType = List;
    SourceTable = "ANS Decimal";
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

table 50103 "ANS Big"
{
    fields
    {
        field(1; "Line No."; BigInteger) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; "Line No.") { Clustered = true; }
    }
}

page 50107 "ANS Big List"
{
    PageType = List;
    SourceTable = "ANS Big";
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

page 50108 "ANS Desc List"
{
    PageType = List;
    SourceTable = "ANS Row";
    AutoSplitKey = true;
    SourceTableView = sorting("Head Code", "Line No.") order(descending);

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Shown; Rec.Shown) { ApplicationArea = All; }
            }
        }
    }
}

page 50109 "ANS Desc Worksheet"
{
    PageType = Worksheet;
    SourceTable = "ANS Row";
    AutoSplitKey = true;
    SourceTableView = sorting("Head Code", "Line No.") order(descending);

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }
}

page 50110 "ANS Desc Card"
{
    PageType = Card;
    SourceTable = "ANS Head";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            part(Lines; "ANS Part")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
                SubPageView = sorting("Head Code", "Line No.") order(descending);
            }
        }
    }
}

page 50111 "ANS Desc Host List"
{
    PageType = List;
    SourceTable = "ANS Head";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
            part(Lines; "ANS Part")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
                SubPageView = sorting("Head Code", "Line No.") order(descending);
            }
        }
    }
}

page 50112 "ANS Desc Document"
{
    PageType = Document;
    SourceTable = "ANS Head";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            part(Lines; "ANS Part")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
                SubPageView = sorting("Head Code", "Line No.") order(descending);
            }
        }
    }
}
