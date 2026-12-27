// Hosts with two more parts: a ListPart over the part's table (or another one) and a CardPart over the host's table.

table 85210 "NPX TP Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Total; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 85211 "NPX TP Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Item; Code[10]) { }
        field(4; Qty; Integer) { }
    }

    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NPX TP Log";
    begin
        Log.Add('T.INS(' + Format("Line No.") + ' ' + Item + ' q=' + Format(Qty) + ')');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NPX TP Log";
    begin
        Log.Add('T.MOD(' + Format("Line No.") + ' ' + Item + ' q=' + Format(Qty) + ')');
    end;
}

codeunit 85211 "NPX TP Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        SaveArg: Boolean;
        Caller: Text;

    procedure Setup(NewSaveArg: Boolean; NewCaller: Text)
    begin
        Clear(Lines);
        SaveArg := NewSaveArg;
        Caller := NewCaller;
    end;

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
    end;

    procedure Take(): Text
    var
        Line: Text;
        Result: Text;
    begin
        foreach Line in Lines do begin
            if Result <> '' then
                Result += ' ';
            Result += Line;
        end;
        Clear(Lines);
        exit(Result);
    end;

    procedure Save(): Boolean
    begin
        exit(SaveArg);
    end;

    procedure Is(Name: Text): Boolean
    begin
        exit(Caller = Name);
    end;
}

table 85212 "NPX TP Note"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Doc No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; Item; Code[10]) { }
        field(4; Qty; Integer) { }
    }

    keys
    {
        key(PK; "Doc No.", "Line No.") { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NPX TP Log";
    begin
        Log.Add('N.INS(' + Format("Line No.") + ' ' + Item + ' q=' + Format(Qty) + ')');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NPX TP Log";
    begin
        Log.Add('N.MOD(' + Format("Line No.") + ' ' + Item + ' q=' + Format(Qty) + ')');
    end;
}

page 85210 "NPX TP Lines"
{
    PageType = ListPart;
    SourceTable = "NPX TP Line";
    ApplicationArea = All;
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineNoF; Rec."Line No.") { ApplicationArea = All; }
                field(ItemF; Rec.Item)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    var
                        Head: Record "NPX TP Head";
                    begin
                        Log.Add('L.V(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' x=' + xRec.Item + ')');
                        if Log.Is('HOST') then begin
                            Head.Get('H1');
                            Head.Total += 1;
                            Head.Modify(false);
                        end;
                        CurrPage.Update(Log.Save());
                        Log.Add('L.V.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
                    end;
                }
                field(QtyF; Rec.Qty) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NPX TP Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('L.AGR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ' x=' + Format(xRec."Line No.") + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('L.AGCR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ' x=' + Format(xRec."Line No.") + ')');
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('L.INSR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('L.MODR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
    end;
}

page 85212 "NPX TP Other Lines"
{
    PageType = ListPart;
    SourceTable = "NPX TP Line";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineNoF; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NPX TP Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('O.AGR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' x=' + Format(xRec."Line No.") + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('O.AGCR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' x=' + Format(xRec."Line No.") + ')');
    end;
}

page 85213 "NPX TP Box"
{
    PageType = CardPart;
    SourceTable = "NPX TP Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(Main)
            {
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NPX TP Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('B.AGR(' + 't=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('B.AGCR(' + 't=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 85214 "NPX TP Notes"
{
    PageType = ListPart;
    SourceTable = "NPX TP Note";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineNoF; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "NPX TP Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('O.AGR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' x=' + Format(xRec."Line No.") + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('O.AGCR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' x=' + Format(xRec."Line No.") + ')');
    end;
}

page 85215 "NPX TP Two"
{
    PageType = Card;
    SourceTable = "NPX TP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
            part(Lines; "NPX TP Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Other; "NPX TP Other Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NPX TP Box")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "NPX TP Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 85216 "NPX TP TwoBoth"
{
    PageType = Card;
    SourceTable = "NPX TP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
            part(Lines; "NPX TP Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
            part(Other; "NPX TP Other Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NPX TP Box")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "NPX TP Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 85217 "NPX TP Front"
{
    PageType = Card;
    SourceTable = "NPX TP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
            part(Other; "NPX TP Other Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Lines; "NPX TP Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NPX TP Box")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "NPX TP Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 85219 "NPX TP Note"
{
    PageType = Card;
    SourceTable = "NPX TP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
            part(Lines; "NPX TP Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Other; "NPX TP Notes")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NPX TP Box")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "NPX TP Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 85220 "NPX TP NoteBoth"
{
    PageType = Card;
    SourceTable = "NPX TP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
            part(Lines; "NPX TP Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
            part(Other; "NPX TP Notes")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
        area(FactBoxes)
        {
            part(Box; "NPX TP Box")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "NPX TP Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}
