// Neighbor shapes of runner issue 11168: First() after page code gave rows to the view of a page that shows its blank record.
table 79600 "NBL Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 79601 "NBL Log"
{
    SingleInstance = true;

    var
        Trail: Text;
        Rows: Integer;
        Stand: Option First,Last;
        OpenFilter: Boolean;
        ActionFilter: Boolean;

    procedure Start(NewRows: Integer)
    begin
        Trail := '';
        Rows := NewRows;
        Stand := Stand::First;
        OpenFilter := false;
        ActionFilter := false;
    end;

    procedure StandOnLast()
    begin
        Stand := Stand::Last;
    end;

    procedure FilterAtOpen()
    begin
        OpenFilter := true;
    end;

    procedure FilterInAction()
    begin
        ActionFilter := true;
    end;

    procedure Add(Step: Text)
    begin
        if Trail <> '' then
            Trail += ' ';
        Trail += Step;
    end;

    procedure Get(): Text
    begin
        exit(Trail);
    end;

    procedure Fill(var R: Record "NBL Row")
    var
        I: Integer;
    begin
        for I := 1 to Rows do begin
            R.Init();
            R.Id := I;
            R.Name := 'r' + Format(I);
            R.Insert();
        end;
    end;

    procedure AtOpen(var R: Record "NBL Row")
    begin
        if OpenFilter then
            R.SetFilter(Name, 'r*');
    end;

    procedure Validated(var R: Record "NBL Row")
    begin
        Fill(R);
        if Rows = 0 then
            exit;
        if Stand = Stand::Last then
            R.FindLast()
        else
            R.FindFirst();
    end;

    procedure Found(var R: Record "NBL Row")
    begin
        R.Reset();
        R.DeleteAll();
        Fill(R);
        if OpenFilter or ActionFilter then
            R.SetFilter(Name, 'r*');
        if R.FindFirst() then;
    end;
}

page 79602 "NBL Ws Temp"
{
    PageType = Worksheet;
    SourceTable = "NBL Row";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Hdr; Hdr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Validated(Rec);
                    end;
                }
            }
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Find)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Found(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.AtOpen(Rec);
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Format(Rec.Id));
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Format(Rec.Id));
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('N' + Format(Rec.Id));
    end;

    var
        Log: Codeunit "NBL Log";
        Hdr: Text[10];
}

page 79603 "NBL Ws Db"
{
    PageType = Worksheet;
    SourceTable = "NBL Row";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;

    layout
    {
        area(Content)
        {
            group(Head)
            {
                field(Hdr; Hdr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Validated(Rec);
                    end;
                }
            }
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
        }
    }

    var
        Log: Codeunit "NBL Log";
        Hdr: Text[10];
}

page 79604 "NBL Card"
{
    PageType = Card;
    SourceTable = "NBL Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Hdr; Hdr)
            {
                ApplicationArea = All;

                trigger OnValidate()
                begin
                    Log.Validated(Rec);
                end;
            }
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    var
        Log: Codeunit "NBL Log";
        Hdr: Text[10];
}

page 79605 "NBL Part"
{
    PageType = ListPart;
    SourceTable = "NBL Row";
    ApplicationArea = All;
    InsertAllowed = false;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Find)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Found(Rec);
                    CurrPage.Update(false);
                end;
            }
        }
    }

    var
        Log: Codeunit "NBL Log";
}

page 79606 "NBL Host"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            part(Lines; "NBL Part") { ApplicationArea = All; }
        }
    }
}
