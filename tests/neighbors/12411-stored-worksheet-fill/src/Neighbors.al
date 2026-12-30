// The neighbors of the served shape: each differs from page A by one fact.
page 50125 "Repro Curr Only"
{
    PageType = Worksheet;
    SourceTable = "Repro Line";
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(Preset; Preset)
            {
                ApplicationArea = All;

                trigger OnValidate()
                var
                    ReproFill: Codeunit "Repro Fill";
                begin
                    ReproFill.Fill();
                    if Rec.FindFirst() then;
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;

    var
        Preset: Text[80];
}

page 50126 "Repro Allowed"
{
    PageType = Worksheet;
    SourceTable = "Repro Line";

    layout
    {
        area(Content)
        {
            field(Preset; Preset)
            {
                ApplicationArea = All;

                trigger OnValidate()
                var
                    ReproFill: Codeunit "Repro Fill";
                begin
                    ReproFill.Fill();
                    if Rec.FindFirst() then;
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    var
        Preset: Text[80];
}

page 50127 "Repro Flat Saved"
{
    PageType = Worksheet;
    SourceTable = "Repro Line";
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(Preset; Preset)
            {
                ApplicationArea = All;

                trigger OnValidate()
                var
                    ReproFill: Codeunit "Repro Fill";
                begin
                    ReproFill.Fill();
                    if Rec.FindFirst() then;
                    CurrPage.Update(true);
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Preset: Text[80];
}

page 50129 "Repro Var Column"
{
    PageType = Worksheet;
    SourceTable = "Repro Line";
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(Preset; Preset)
            {
                ApplicationArea = All;

                trigger OnValidate()
                var
                    ReproFill: Codeunit "Repro Fill";
                begin
                    ReproFill.Fill();
                    if Rec.FindFirst() then;
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field(Noted; Noted) { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        Noted := Rec."Line No.";
    end;

    var
        Preset: Text[80];
        Noted: Integer;
}

page 50128 "Repro Indented Saved"
{
    PageType = Worksheet;
    SourceTable = "Repro Line";
    InsertAllowed = false;
    ModifyAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field(Preset; Preset)
            {
                ApplicationArea = All;

                trigger OnValidate()
                var
                    ReproFill: Codeunit "Repro Fill";
                begin
                    ReproFill.Fill();
                    if Rec.FindFirst() then;
                    CurrPage.Update(true);
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                IndentationColumn = Rec.Indent;
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;

    var
        Preset: Text[80];
}
