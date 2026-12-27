// Scope: in-scope. Objects of codeunit 85152 "NPX Tests" (NewPartRowCallersTests.Codeunit.al).
// local object: the host page type, UpdatePropagation, DelayedInsert and the caller of CurrPage.Update are the thing under test.

table 85130 "NPX Head"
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

table 85131 "NPX Line"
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
        Log: Codeunit "NPX Log";
    begin
        Log.Add('T.INS(' + Format("Line No.") + ' ' + Item + ' q=' + Format(Qty) + ')');
    end;

    trigger OnModify()
    var
        Log: Codeunit "NPX Log";
    begin
        Log.Add('T.MOD(' + Format("Line No.") + ' ' + Item + ' q=' + Format(Qty) + ')');
    end;
}

codeunit 85150 "NPX Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        SaveArg: Boolean;
        Caller: Text;
        Armed: Boolean;

    procedure Setup(NewSaveArg: Boolean; NewCaller: Text)
    begin
        Clear(Lines);
        SaveArg := NewSaveArg;
        Caller := NewCaller;
        Armed := false;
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

    procedure Arm()
    begin
        Armed := true;
    end;

    // One shot: true on the first OnAfterGetCurrRecord of a blank row after Arm().
    procedure Fire(Item: Code[10]): Boolean
    begin
        if not Armed or (Item <> '') then
            exit(false);
        Armed := false;
        exit(true);
    end;
}

page 85135 "NPX Lines Plain"
{
    PageType = ListPart;
    SourceTable = "NPX Line";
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
                    begin
                        Log.Add('L.V(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' x=' + xRec.Item + ')');
                        if Log.Is('item') then
                            CurrPage.Update(Log.Save());
                        Log.Add('L.V.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
                    end;
                }
                field(QtyF; Rec.Qty)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('L.Q(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
                        if Log.Is('qty') then
                            CurrPage.Update(Log.Save());
                        Log.Add('L.Q.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
                    end;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('L.ACT(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
                    CurrPage.Update(Log.Save());
                    Log.Add('L.ACT.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
                end;
            }
        }
    }

    var
        Log: Codeunit "NPX Log";

    procedure DoUpdate()
    begin
        Log.Add('L.PROC(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
        CurrPage.Update(Log.Save());
        Log.Add('L.PROC.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('L.AGR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ' x=' + Format(xRec."Line No.") + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('L.AGCR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ' x=' + Format(xRec."Line No.") + ')');
        if Log.Fire(Rec.Item) then begin
            Log.Add('L.ARM');
            CurrPage.Update(Log.Save());
            Log.Add('L.ARM.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
        end;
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

page 85136 "NPX Lines New"
{
    PageType = ListPart;
    SourceTable = "NPX Line";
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
                    begin
                        Log.Add('L.V(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' x=' + xRec.Item + ')');
                        if Log.Is('item') then
                            CurrPage.Update(Log.Save());
                        Log.Add('L.V.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
                    end;
                }
                field(QtyF; Rec.Qty)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('L.Q(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
                        if Log.Is('qty') then
                            CurrPage.Update(Log.Save());
                        Log.Add('L.Q.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
                    end;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('L.ACT(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
                    CurrPage.Update(Log.Save());
                    Log.Add('L.ACT.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
                end;
            }
        }
    }

    var
        Log: Codeunit "NPX Log";

    procedure DoUpdate()
    begin
        Log.Add('L.PROC(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
        CurrPage.Update(Log.Save());
        Log.Add('L.PROC.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('L.AGR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ' x=' + Format(xRec."Line No.") + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('L.AGCR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ' x=' + Format(xRec."Line No.") + ')');
        if Log.Fire(Rec.Item) then begin
            Log.Add('L.ARM');
            CurrPage.Update(Log.Save());
            Log.Add('L.ARM.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
        end;
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Rec.Qty := 9;
        Log.Add('L.NEW(below=' + Format(BelowxRec, 0, 9) + ' x=' + Format(xRec."Line No.") + ')');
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

page 85137 "NPX Lines NoDI"
{
    PageType = ListPart;
    SourceTable = "NPX Line";
    ApplicationArea = All;
    AutoSplitKey = true;
    DelayedInsert = false;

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
                    begin
                        Log.Add('L.V(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' x=' + xRec.Item + ')');
                        if Log.Is('item') then
                            CurrPage.Update(Log.Save());
                        Log.Add('L.V.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
                    end;
                }
                field(QtyF; Rec.Qty)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Log.Add('L.Q(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
                        if Log.Is('qty') then
                            CurrPage.Update(Log.Save());
                        Log.Add('L.Q.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
                    end;
                }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(DoUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('L.ACT(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
                    CurrPage.Update(Log.Save());
                    Log.Add('L.ACT.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
                end;
            }
        }
    }

    var
        Log: Codeunit "NPX Log";

    procedure DoUpdate()
    begin
        Log.Add('L.PROC(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
        CurrPage.Update(Log.Save());
        Log.Add('L.PROC.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add('L.AGR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ' x=' + Format(xRec."Line No.") + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('L.AGCR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ' x=' + Format(xRec."Line No.") + ')');
        if Log.Fire(Rec.Item) then begin
            Log.Add('L.ARM');
            CurrPage.Update(Log.Save());
            Log.Add('L.ARM.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ')');
        end;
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

page 85140 "NPX Host CardPlain"
{
    PageType = Card;
    SourceTable = "NPX Head";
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
            part(Lines; "NPX Lines Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(HostUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('H.ACT');
                    CurrPage.Lines.Page.DoUpdate();
                    Log.Add('H.ACT.end');
                end;
            }
        }
    }

    var
        Log: Codeunit "NPX Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 85141 "NPX Host CardNew"
{
    PageType = Card;
    SourceTable = "NPX Head";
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
            part(Lines; "NPX Lines New")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(HostUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('H.ACT');
                    CurrPage.Lines.Page.DoUpdate();
                    Log.Add('H.ACT.end');
                end;
            }
        }
    }

    var
        Log: Codeunit "NPX Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 85142 "NPX Host CardNoDI"
{
    PageType = Card;
    SourceTable = "NPX Head";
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
            part(Lines; "NPX Lines NoDI")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(HostUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('H.ACT');
                    CurrPage.Lines.Page.DoUpdate();
                    Log.Add('H.ACT.end');
                end;
            }
        }
    }

    var
        Log: Codeunit "NPX Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 85143 "NPX Host BothPlain"
{
    PageType = Card;
    SourceTable = "NPX Head";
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
            part(Lines; "NPX Lines Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(HostUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('H.ACT');
                    CurrPage.Lines.Page.DoUpdate();
                    Log.Add('H.ACT.end');
                end;
            }
        }
    }

    var
        Log: Codeunit "NPX Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 85144 "NPX Host BothNoDI"
{
    PageType = Card;
    SourceTable = "NPX Head";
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
            part(Lines; "NPX Lines NoDI")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(HostUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('H.ACT');
                    CurrPage.Lines.Page.DoUpdate();
                    Log.Add('H.ACT.end');
                end;
            }
        }
    }

    var
        Log: Codeunit "NPX Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 85145 "NPX Host DocPlain"
{
    PageType = Document;
    SourceTable = "NPX Head";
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
            part(Lines; "NPX Lines Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(HostUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('H.ACT');
                    CurrPage.Lines.Page.DoUpdate();
                    Log.Add('H.ACT.end');
                end;
            }
        }
    }

    var
        Log: Codeunit "NPX Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 85146 "NPX Host PlusPlain"
{
    PageType = ListPlus;
    SourceTable = "NPX Head";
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
            part(Lines; "NPX Lines Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(HostUpd)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Log.Add('H.ACT');
                    CurrPage.Lines.Page.DoUpdate();
                    Log.Add('H.ACT.end');
                end;
            }
        }
    }

    var
        Log: Codeunit "NPX Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}
