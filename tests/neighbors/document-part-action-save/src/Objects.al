table 55210 "Neutral Action Header"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Description; Text[50]) { }
        field(3; Saves; Integer) { }
        field(4; "Related Code"; Code[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("Neutral Action Detail"."Related Code" where(Id = field(Id)));
        }
        field(5; Total; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("Neutral Action Detail".Amount where(Id = field(Id)));
        }
    }

    keys { key(PK; Id) { Clustered = true; } }

    trigger OnModify()
    begin
        Saves += 1;
    end;
}

table 55211 "Neutral Action Detail"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Related Code"; Code[20]) { }
        field(3; Amount; Integer) { }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

table 55212 "Neutral Renamed Header"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Title; Text[80]) { }
        field(3; "Write Count"; Integer) { }
        field(4; "Linked Code"; Code[20])
        {
            FieldClass = FlowField;
            CalcFormula = lookup("Neutral Renamed Line"."Linked Code" where("No." = field("No.")));
        }
    }

    keys { key(PK; "No.") { Clustered = true; } }

    trigger OnModify()
    begin
        "Write Count" += 1;
    end;
}

table 55213 "Neutral Renamed Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; "Linked Code"; Code[20]) { }
    }

    keys { key(PK; "No.") { Clustered = true; } }
}

codeunit 55214 "Neutral Action Writer"
{
    procedure Write(Id: Integer)
    var
        Writer: Record "Neutral Action Header";
    begin
        Writer.Get(Id);
        Writer.Description := 'Stored by action';
        Writer.Modify(true);
        Commit();
    end;
}

page 55215 "Neutral Action Lines"
{
    PageType = ListPart;
    SourceTable = "Neutral Action Detail";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Amount; Rec.Amount) { }
            }
        }
    }
}

page 55216 "Neutral Action Facts"
{
    PageType = CardPart;
    SourceTable = "Neutral Action Detail";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field(Amount; Rec.Amount) { }
        }
    }
}

page 55217 "Neutral Action Host"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Id; Rec.Id) { }
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Facts; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                trigger OnAction()
                var
                    Writer: Codeunit "Neutral Action Writer";
                begin
                    Rec.CalcFields("Related Code");
                    Writer.Write(Rec.Id);
                end;
            }
            action(WriteRestored)
            {
                trigger OnAction()
                var
                    Writer: Codeunit "Neutral Action Writer";
                    Previous: Text[50];
                begin
                    Previous := Rec.Description;
                    Rec.Description := 'Temporary';
                    Rec.Description := Previous;
                    Rec.CalcFields("Related Code");
                    Writer.Write(Rec.Id);
                end;
            }
            action(WriteAssigned)
            {
                trigger OnAction()
                var
                    Writer: Codeunit "Neutral Action Writer";
                begin
                    Rec."Related Code" := 'ASSIGNED';
                    Writer.Write(Rec.Id);
                end;
            }
            action(WriteTwo)
            {
                trigger OnAction()
                var
                    Writer: Codeunit "Neutral Action Writer";
                begin
                    Rec.CalcFields("Related Code", Total);
                    Writer.Write(Rec.Id);
                end;
            }
        }
    }
}

page 55218 "Neutral Action Hidden Host"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Description; Rec.Description) { }
            }
            part(Lines; "Neutral Action Lines")
            {
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            part(Facts; "Neutral Action Facts")
            {
                SubPageLink = Id = field(Id);
                Visible = ShowFacts;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteHeader)
            {
                trigger OnAction()
                var
                    Writer: Codeunit "Neutral Action Writer";
                begin
                    Rec.CalcFields("Related Code");
                    Writer.Write(Rec.Id);
                end;
            }
        }
    }

    var
        ShowFacts: Boolean;
}

page 55219 "Neutral Action Plain Host"
{
    PageType = Document;
    SourceTable = "Neutral Action Header";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(Description; Rec.Description) { }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(WriteAssigned)
            {
                trigger OnAction()
                var
                    Writer: Codeunit "Neutral Action Writer";
                begin
                    Rec."Related Code" := 'ASSIGNED';
                    Writer.Write(Rec.Id);
                end;
            }
        }
    }
}

page 55220 "Neutral Renamed Lines"
{
    PageType = ListPart;
    SourceTable = "Neutral Renamed Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Linked Code"; Rec."Linked Code") { }
            }
        }
    }
}

page 55221 "Neutral Renamed Host"
{
    PageType = Document;
    SourceTable = "Neutral Renamed Header";
    ApplicationArea = All;
    Caption = 'Renamed host';

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field("No."; Rec."No.")
                {
                    ToolTip = 'The number.';
                }
                field(Title; Rec.Title)
                {
                    Caption = 'Title';
                    ToolTip = 'The title.';
                }
            }
            part(Lines; "Neutral Renamed Lines")
            {
                SubPageLink = "No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Publish)
            {
                Caption = 'Publish';
                ToolTip = 'Stores a title.';
                Image = Post;

                trigger OnAction()
                var
                    Writer: Record "Neutral Renamed Header";
                begin
                    Rec.CalcFields("Linked Code");
                    Writer.Get(Rec."No.");
                    Writer.Title := 'Stored by action';
                    Writer.Modify(true);
                    Commit();
                end;
            }
        }
    }
}
