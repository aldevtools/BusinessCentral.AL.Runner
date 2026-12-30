// The five pages of al-runner issue 12411: A as reported, B to E as the issue describes them.
table 50120 "Repro Line"
{
    fields
    {
        field(1; "User ID"; Code[50]) { }
        field(2; "Line No."; Integer) { }
        field(3; Sort; Integer) { }
        field(4; Indent; Integer) { }
        field(5; "Zone Filter"; Code[10]) { FieldClass = FlowFilter; }
        field(6; "Lines In Zone"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = count("Repro Line" where("User ID" = field("Zone Filter")));
        }
    }
    keys
    {
        key(PK; "User ID", "Line No.") { Clustered = true; }
        key(BySort; Sort) { }
    }
}

codeunit 50120 "Repro Fill"
{
    procedure Fill()
    var
        ReproLine: Record "Repro Line";
    begin
        ReproLine.SetRange("User ID", 'U');
        ReproLine.DeleteAll(false);
        ReproLine."User ID" := 'U';
        ReproLine."Line No." := 1;
        ReproLine.Sort := 2;
        ReproLine.Insert(false);
        ReproLine."Line No." := 2;
        ReproLine.Sort := 1;
        ReproLine.Indent := 1;
        ReproLine.Insert(false);
    end;
}

page 50120 "Repro A"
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
            field(NoUpdate; NoUpdate)
            {
                ApplicationArea = All;

                trigger OnValidate()
                var
                    ReproFill: Codeunit "Repro Fill";
                begin
                    ReproFill.Fill();
                    if Rec.FindFirst() then;
                end;
            }
            field(SavedPreset; SavedPreset)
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
            field(Changed; Changed)
            {
                ApplicationArea = All;

                trigger OnValidate()
                var
                    ReproLine: Record "Repro Line";
                    ReproFill: Codeunit "Repro Fill";
                begin
                    ReproFill.Fill();
                    ReproLine.Get('U', 1);
                    ReproLine.Sort := 7;
                    ReproLine.Modify(false);
                    if Rec.FindFirst() then;
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Idle)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                end;
            }
            action(UpdateSaving)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.Update(true);
                end;
            }
            action(SaveRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    CurrPage.SaveRecord();
                end;
            }
            action(Assign)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Rec.Sort := 9;
                end;
            }
        }
    }

    var
        Preset: Text[80];
        NoUpdate: Text[80];
        SavedPreset: Text[80];
        Changed: Text[80];
}

page 50121 "Repro B"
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
                    Rec.Reset();
                    Rec.SetRange("User ID", 'U');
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

    trigger OnOpenPage()
    begin
        Rec.SetRange("User ID", 'U');
    end;

    var
        Preset: Text[80];
}

page 50122 "Repro C"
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
                    Rec.Reset();
                    Rec.SetRange("User ID", 'U');
                    ReproFill.Fill();
                    Rec.SetCurrentKey(Sort);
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

    trigger OnOpenPage()
    begin
        Rec.SetRange("User ID", 'U');
    end;

    var
        Preset: Text[80];
}

page 50123 "Repro D"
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
                    Rec.Reset();
                    Rec.SetRange("User ID", 'U');
                    ReproFill.Fill();
                    if Rec.FindFirst() then;
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                ShowAsTree = true;
                IndentationColumn = Rec.Indent;
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange("User ID", 'U');
    end;

    var
        Preset: Text[80];
}

page 50124 "Repro E"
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
                    Rec.Reset();
                    Rec.SetRange("User ID", 'U');
                    ReproFill.Fill();
                    Rec.SetRange("Zone Filter", 'U');
                    if Rec.FindFirst() then;
                    CurrPage.Update(false);
                end;
            }
            repeater(Lines)
            {
                Editable = false;
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
                field(Shown; Shown) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange("User ID", 'U');
    end;

    trigger OnAfterGetRecord()
    begin
        Rec.CalcFields("Lines In Zone");
        Shown := Rec."Line No." * 10 + Rec."Lines In Zone";
    end;

    var
        Preset: Text[80];
        Shown: Integer;
}
