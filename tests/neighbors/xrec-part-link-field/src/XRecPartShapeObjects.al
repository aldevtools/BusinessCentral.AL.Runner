// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-table-ext-object
// Scope: in-scope
// Objects of codeunit "TBL QXS Tests" (XRecPartShapeTests.al). Host table: "TBL QXP Head" (XRecPartProcObjects.al).
// local object: the triggers, the keys and the part properties are the thing under test.

codeunit 79736 "TBL QXS Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        LastPayload: Text;

    procedure Reset()
    begin
        Clear(Lines);
        LastPayload := '';
    end;

    procedure Step(Name: Text)
    begin
        Lines.Add('#' + Name);
        LastPayload := '';
    end;

    // Consecutive triggers with the same Rec and xRec share one line.
    procedure Add(Tag: Text; Payload: Text)
    begin
        if Payload = LastPayload then
            Lines.Set(Lines.Count(), Lines.Get(Lines.Count()).Replace(' r=', ',' + Tag + ' r='))
        else
            Lines.Add(Tag + Payload);
        LastPayload := Payload;
    end;

    procedure Count(): Integer
    begin
        exit(Lines.Count());
    end;

    procedure Line(Index: Integer): Text
    begin
        exit(Lines.Get(Index));
    end;

    // Head Code|Line No.|Seq No.|Descr|Qty
    procedure Row(QxsLine: Record "TBL QXS Line"): Text
    begin
        exit(QxsLine."Head Code" + '|' + Format(QxsLine."Line No.", 0, 9) + '|' + Format(QxsLine."Seq No.", 0, 9) + '|' + QxsLine.Descr + '|' + Format(QxsLine.Qty, 0, 9));
    end;

    // Head Code|Parent Line|Line No.|Descr|Qty
    procedure SubRow(QxsSub: Record "TBL QXS Sub"): Text
    begin
        exit(QxsSub."Head Code" + '|' + Format(QxsSub."Parent Line", 0, 9) + '|' + Format(QxsSub."Line No.", 0, 9) + '|' + QxsSub.Descr + '|' + Format(QxsSub.Qty, 0, 9));
    end;
}

table 79709 "TBL QXS Line"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Head Code"; Code[10]) { }
        field(2; "Line No."; Integer) { }
        field(3; "Seq No."; Integer) { }
        field(4; Descr; Text[30]) { }
        field(5; Qty; Integer) { }
    }

    keys
    {
        key(PK; "Head Code", "Line No.") { Clustered = true; }
        key(Seq; "Head Code", "Seq No.") { }
    }

    trigger OnInsert()
    begin
        QxsLog.Add('TI', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
    end;

    trigger OnModify()
    begin
        QxsLog.Add('TM', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
    end;

    var
        QxsLog: Codeunit "TBL QXS Log";
}

tableextension 79709 "TBL QXS Line Ext" extends "TBL QXS Line"
{
    trigger OnInsert()
    begin
        QxsLog.Add('EI', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
    end;

    trigger OnModify()
    begin
        QxsLog.Add('EM', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
    end;

    var
        QxsLog: Codeunit "TBL QXS Log";
}

table 79712 "TBL QXS Sub"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Head Code"; Code[10]) { }
        field(2; "Parent Line"; Integer) { }
        field(3; "Line No."; Integer) { }
        field(4; Descr; Text[30]) { }
        field(5; Qty; Integer) { }
    }

    keys
    {
        key(PK; "Head Code", "Parent Line", "Line No.") { Clustered = true; }
    }

    trigger OnInsert()
    begin
        QxsLog.Add('STI', ' r=' + QxsLog.SubRow(Rec) + ' x=' + QxsLog.SubRow(xRec));
    end;

    trigger OnModify()
    begin
        QxsLog.Add('STM', ' r=' + QxsLog.SubRow(Rec) + ' x=' + QxsLog.SubRow(xRec));
    end;

    var
        QxsLog: Codeunit "TBL QXS Log";
}

tableextension 79712 "TBL QXS Sub Ext" extends "TBL QXS Sub"
{
    trigger OnInsert()
    begin
        QxsLog.Add('SEI', ' r=' + QxsLog.SubRow(Rec) + ' x=' + QxsLog.SubRow(xRec));
    end;

    trigger OnModify()
    begin
        QxsLog.Add('SEM', ' r=' + QxsLog.SubRow(Rec) + ' x=' + QxsLog.SubRow(xRec));
    end;

    var
        QxsLog: Codeunit "TBL QXS Log";
}

page 79710 "TBL QXS Plain Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXS Line";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.")
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VL', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(SeqF; Rec."Seq No.")
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VS', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(DescrF; Rec.Descr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VD', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(QtyF; Rec.Qty)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VQ', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(UpdNoF; Rec.Qty)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VQ', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                        CurrPage.Update(false);
                    end;
                }
                field(UpdYesF; Rec.Qty)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VQ', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                        CurrPage.Update(true);
                    end;
                }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        QxsLog.Add('IR', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        QxsLog.Add('MR', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
        exit(true);
    end;

    var
        QxsLog: Codeunit "TBL QXS Log";
}

page 79711 "TBL QXS Split Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXS Line";
    ApplicationArea = All;
    UsageCategory = None;
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.")
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VL', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(SeqF; Rec."Seq No.")
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VS', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(DescrF; Rec.Descr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VD', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(QtyF; Rec.Qty)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VQ', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        QxsLog.Add('IR', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        QxsLog.Add('MR', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
        exit(true);
    end;

    var
        QxsLog: Codeunit "TBL QXS Log";
}

page 79712 "TBL QXS OwnView Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXS Line";
    ApplicationArea = All;
    UsageCategory = None;
    AutoSplitKey = true;
    SourceTableView = sorting("Head Code", "Line No.");

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.")
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VL', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(SeqF; Rec."Seq No.")
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VS', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(DescrF; Rec.Descr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VD', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(QtyF; Rec.Qty)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VQ', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        QxsLog.Add('IR', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        QxsLog.Add('MR', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
        exit(true);
    end;

    var
        QxsLog: Codeunit "TBL QXS Log";
}

page 79713 "TBL QXS Save Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXS Line";
    ApplicationArea = All;
    UsageCategory = None;
    AutoSplitKey = true;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.")
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VL', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(SeqF; Rec."Seq No.")
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VS', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(DescrF; Rec.Descr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VD', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(QtyF; Rec.Qty)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VQ', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(SaveF; Rec.Qty)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VQ', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                        CurrPage.SaveRecord();
                    end;
                }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        QxsLog.Add('IR', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        QxsLog.Add('MR', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
        exit(true);
    end;

    var
        QxsLog: Codeunit "TBL QXS Log";
}

page 79714 "TBL QXS Sub Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXS Sub";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.")
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('SVL', ' r=' + QxsLog.SubRow(Rec) + ' x=' + QxsLog.SubRow(xRec));
                    end;
                }
                field(DescrF; Rec.Descr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('SVD', ' r=' + QxsLog.SubRow(Rec) + ' x=' + QxsLog.SubRow(xRec));
                    end;
                }
                field(QtyF; Rec.Qty)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('SVQ', ' r=' + QxsLog.SubRow(Rec) + ' x=' + QxsLog.SubRow(xRec));
                    end;
                }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        QxsLog.Add('SIR', ' r=' + QxsLog.SubRow(Rec) + ' x=' + QxsLog.SubRow(xRec));
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        QxsLog.Add('SMR', ' r=' + QxsLog.SubRow(Rec) + ' x=' + QxsLog.SubRow(xRec));
        exit(true);
    end;

    var
        QxsLog: Codeunit "TBL QXS Log";
}

page 79715 "TBL QXS SubSplit Lines"
{
    PageType = ListPart;
    SourceTable = "TBL QXS Sub";
    ApplicationArea = All;
    UsageCategory = None;
    AutoSplitKey = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.")
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('SVL', ' r=' + QxsLog.SubRow(Rec) + ' x=' + QxsLog.SubRow(xRec));
                    end;
                }
                field(DescrF; Rec.Descr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('SVD', ' r=' + QxsLog.SubRow(Rec) + ' x=' + QxsLog.SubRow(xRec));
                    end;
                }
                field(QtyF; Rec.Qty)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('SVQ', ' r=' + QxsLog.SubRow(Rec) + ' x=' + QxsLog.SubRow(xRec));
                    end;
                }
            }
        }
    }

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        QxsLog.Add('SIR', ' r=' + QxsLog.SubRow(Rec) + ' x=' + QxsLog.SubRow(xRec));
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        QxsLog.Add('SMR', ' r=' + QxsLog.SubRow(Rec) + ' x=' + QxsLog.SubRow(xRec));
        exit(true);
    end;

    var
        QxsLog: Codeunit "TBL QXS Log";
}

page 79716 "TBL QXS Temp Card"
{
    PageType = Card;
    SourceTable = "TBL QXS Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(LineF; Rec."Line No.")
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VL', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(DescrF; Rec.Descr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VD', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(QtyF; Rec.Qty)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VQ', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec."Head Code" := 'T';
        Rec."Line No." := 10000;
        Rec.Descr := 'ONE';
        Rec.Qty := 1;
        Rec.Insert(false);
        Rec."Line No." := 20000;
        Rec.Descr := 'TWO';
        Rec.Qty := 2;
        Rec.Insert(false);
        Rec.FindFirst();
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        QxsLog.Add('IR', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        QxsLog.Add('MR', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
        exit(true);
    end;

    var
        QxsLog: Codeunit "TBL QXS Log";
}

page 79717 "TBL QXS Temp List"
{
    PageType = List;
    SourceTable = "TBL QXS Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(LineF; Rec."Line No.")
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VL', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(DescrF; Rec.Descr)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VD', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
                field(QtyF; Rec.Qty)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        QxsLog.Add('VQ', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
                    end;
                }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec."Head Code" := 'T';
        Rec."Line No." := 10000;
        Rec.Descr := 'ONE';
        Rec.Qty := 1;
        Rec.Insert(false);
        Rec."Line No." := 20000;
        Rec.Descr := 'TWO';
        Rec.Qty := 2;
        Rec.Insert(false);
        Rec.FindFirst();
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        QxsLog.Add('IR', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
        exit(true);
    end;

    trigger OnModifyRecord(): Boolean
    begin
        QxsLog.Add('MR', ' r=' + QxsLog.Row(Rec) + ' x=' + QxsLog.Row(xRec));
        exit(true);
    end;

    var
        QxsLog: Codeunit "TBL QXS Log";
}

page 79720 "TBL QXS Plain Card"
{
    PageType = Card;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS Plain Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
        }
    }
}

page 79721 "TBL QXS Plain Doc"
{
    PageType = Document;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS Plain Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
        }
    }
}

page 79722 "TBL QXS Split Card"
{
    PageType = Card;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS Split Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
        }
    }
}

page 79723 "TBL QXS Split Doc"
{
    PageType = Document;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS Split Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
        }
    }
}

page 79724 "TBL QXS Desc Card"
{
    PageType = Card;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS Split Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
                SubPageView = sorting("Head Code", "Seq No.") order(descending);
            }
        }
    }
}

page 79725 "TBL QXS Desc Doc"
{
    PageType = Document;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS Split Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
                SubPageView = sorting("Head Code", "Seq No.") order(descending);
            }
        }
    }
}

page 79726 "TBL QXS Seq Card"
{
    PageType = Card;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS Split Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
                SubPageView = sorting("Head Code", "Seq No.");
            }
        }
    }
}

page 79727 "TBL QXS Seq Doc"
{
    PageType = Document;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS Split Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
                SubPageView = sorting("Head Code", "Seq No.");
            }
        }
    }
}

page 79728 "TBL QXS OwnView Card"
{
    PageType = Card;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS OwnView Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
        }
    }
}

page 79729 "TBL QXS OwnView Doc"
{
    PageType = Document;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS OwnView Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
        }
    }
}

page 79730 "TBL QXS Save Card"
{
    PageType = Card;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS Save Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
        }
    }
}

page 79731 "TBL QXS Save Doc"
{
    PageType = Document;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS Save Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
        }
    }
}

page 79732 "TBL QXS Prov Card"
{
    PageType = Card;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS Plain Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
            part(SubLines; "TBL QXS Sub Lines")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Head Code" = field("Head Code"), "Parent Line" = field("Line No.");
            }
        }
    }
}

page 79733 "TBL QXS Prov Doc"
{
    PageType = Document;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS Plain Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
            part(SubLines; "TBL QXS Sub Lines")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Head Code" = field("Head Code"), "Parent Line" = field("Line No.");
            }
        }
    }
}

page 79734 "TBL QXS ProvSplit Card"
{
    PageType = Card;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS Plain Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
            part(SubLines; "TBL QXS SubSplit Lines")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Head Code" = field("Head Code"), "Parent Line" = field("Line No.");
            }
        }
    }
}

page 79735 "TBL QXS ProvSplit Doc"
{
    PageType = Document;
    SourceTable = "TBL QXP Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(CodeF; Rec.Code) { ApplicationArea = All; }
            }
            part(Lines; "TBL QXS Plain Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Head Code" = field(Code);
            }
            part(SubLines; "TBL QXS SubSplit Lines")
            {
                ApplicationArea = All;
                Provider = Lines;
                SubPageLink = "Head Code" = field("Head Code"), "Parent Line" = field("Line No.");
            }
        }
    }
}
