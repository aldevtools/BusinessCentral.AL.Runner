// Shapes at the gates of new-part-row-update. Each test raises what it observed, so the main run and the head run differ
// as soon as one value differs. A `Keeps_` name says what the row was written for; a later review round measured some of
// these shapes and the head now serves them (differences.tsv).
// BC versions: 27, 28, 29

page 53140 "NPX KM Lines Plain"
{
    PageType = ListPart;
    SourceTable = "NPX R2 Line";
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
                        Head: Record "NPX R2 Head";
                    begin
                        Log.Add('L.V(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' x=' + xRec.Item + ')');
                        if Log.Is('HOST') then begin
                            Head.Get('H1');
                            Head.Total += 1;
                            Head.Modify(false);
                        end;
                        if Log.Is('ITEM') then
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
                    end;
                }
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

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
            Log.Add('L.ARM.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
        end;
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('L.INSR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
        exit(not Log.Is('DENY'));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('L.MODR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
    end;
}

page 53141 "NPX KM Lines OnNew"
{
    PageType = ListPart;
    SourceTable = "NPX R2 Line";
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
                        Head: Record "NPX R2 Head";
                    begin
                        Log.Add('L.V(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' x=' + xRec.Item + ')');
                        if Log.Is('HOST') then begin
                            Head.Get('H1');
                            Head.Total += 1;
                            Head.Modify(false);
                        end;
                        if Log.Is('ITEM') then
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
                    end;
                }
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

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
            Log.Add('L.ARM.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
        end;
    end;

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
        Log.Add('L.NEW(below=' + Format(BelowxRec, 0, 9) + ' x=' + Format(xRec."Line No.") + ')');
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('L.INSR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
        exit(not Log.Is('DENY'));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('L.MODR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
    end;
}

page 53142 "NPX KM Lines Find"
{
    PageType = ListPart;
    SourceTable = "NPX R2 Line";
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
                        Head: Record "NPX R2 Head";
                    begin
                        Log.Add('L.V(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' x=' + xRec.Item + ')');
                        if Log.Is('HOST') then begin
                            Head.Get('H1');
                            Head.Total += 1;
                            Head.Modify(false);
                        end;
                        if Log.Is('ITEM') then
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
                    end;
                }
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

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
            Log.Add('L.ARM.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
        end;
    end;

    trigger OnFindRecord(Which: Text): Boolean
    var
        Found: Boolean;
    begin
        Found := Rec.Find(Which);
        Log.Add('O.FIND(' + Which + ' ' + Format(Found, 0, 9) + ' ' + Format(Rec."Line No.") + ')');
        exit(Found);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('L.INSR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
        exit(not Log.Is('DENY'));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('L.MODR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
    end;
}

page 53143 "NPX KM Lines Next"
{
    PageType = ListPart;
    SourceTable = "NPX R2 Line";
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
                        Head: Record "NPX R2 Head";
                    begin
                        Log.Add('L.V(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' x=' + xRec.Item + ')');
                        if Log.Is('HOST') then begin
                            Head.Get('H1');
                            Head.Total += 1;
                            Head.Modify(false);
                        end;
                        if Log.Is('ITEM') then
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
                    end;
                }
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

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
            Log.Add('L.ARM.end(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
        end;
    end;

    trigger OnNextRecord(Steps: Integer): Integer
    var
        Moved: Integer;
    begin
        Moved := Rec.Next(Steps);
        Log.Add('O.NEXT(' + Format(Steps) + ' ' + Format(Moved) + ' ' + Format(Rec."Line No.") + ')');
        exit(Moved);
    end;

    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('L.INSR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
        exit(not Log.Is('DENY'));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('L.MODR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
    end;
}

page 53144 "NPX KM Lines NoAGCR"
{
    PageType = ListPart;
    SourceTable = "NPX R2 Line";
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
                        Head: Record "NPX R2 Head";
                    begin
                        Log.Add('L.V(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' x=' + xRec.Item + ')');
                        if Log.Is('HOST') then begin
                            Head.Get('H1');
                            Head.Total += 1;
                            Head.Modify(false);
                        end;
                        if Log.Is('ITEM') then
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
                    end;
                }
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('L.AGR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ' x=' + Format(xRec."Line No.") + ')');
    end;


    trigger OnInsertRecord(BelowxRec: Boolean): Boolean
    begin
        Log.Add('L.INSR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
        exit(not Log.Is('DENY'));
    end;

    trigger OnModifyRecord(): Boolean
    begin
        Log.Add('L.MODR(' + Format(Rec."Line No.") + ' ' + Rec.Item + ' q=' + Format(Rec.Qty) + ')');
    end;
}

page 53145 "NPX KM OnNewRecord Denied"
{
    PageType = Card;
    SourceTable = "NPX R2 Head";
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
            part(Lines; "NPX KM Lines OnNew")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 53146 "NPX KM OnFindRecord Denied"
{
    PageType = Card;
    SourceTable = "NPX R2 Head";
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
            part(Lines; "NPX KM Lines Find")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 53147 "NPX KM OnNextRecord Denied"
{
    PageType = Card;
    SourceTable = "NPX R2 Head";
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
            part(Lines; "NPX KM Lines Next")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 53148 "NPX KM NoAGCR Denied"
{
    PageType = Card;
    SourceTable = "NPX R2 Head";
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
            part(Lines; "NPX KM Lines NoAGCR")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 53149 "NPX KM NoRowBelow Denied"
{
    PageType = Card;
    SourceTable = "NPX R2 Head";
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
            part(Lines; "NPX KM Lines Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 53150 "NPX KM WorksheetTwoRows Updat"
{
    PageType = Worksheet;
    SourceTable = "NPX R2 Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
            part(Lines; "NPX KM Lines Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 53151 "NPX KM ListTwoRows Denied"
{
    PageType = List;
    SourceTable = "NPX R2 Head";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(General)
            {
                field(NoF; Rec."No.") { ApplicationArea = All; }
                field(TotalF; Rec.Total) { ApplicationArea = All; }
            }
            part(Lines; "NPX KM Lines Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
                UpdatePropagation = Both;
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 53152 "NPX KM WithoutBoth Denied"
{
    PageType = Card;
    SourceTable = "NPX R2 Head";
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
            part(Lines; "NPX KM Lines Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 53153 "NPX KM TwoParts Denied"
{
    PageType = Card;
    SourceTable = "NPX R2 Head";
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
            part(Lines; "NPX KM Lines Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Other; "NPX KM Lines Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

page 53154 "NPX KM TwoParts Worksheet"
{
    PageType = Worksheet;
    SourceTable = "NPX R2 Head";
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
            part(Lines; "NPX KM Lines Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
            part(Other; "NPX KM Lines Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Doc No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "NPX R2 Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('H.AGR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('H.AGCR(t=' + Format(Rec.Total) + ' x.t=' + Format(xRec.Total) + ')');
    end;
}

codeunit 53130 "NPX KM Keeps Main Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NPX R2 Log";
        Observer: Codeunit "Probe Observer";

    local procedure Initialize(Rows: Integer; Heads: Integer; SaveArg: Boolean; Flags: Text)
    var
        Head: Record "NPX R2 Head";
        Line: Record "NPX R2 Line";
        i: Integer;
    begin
        Clear(Observer);
        Line.DeleteAll(false);
        Head.DeleteAll(false);
        for i := 1 to Heads do begin
            Head."No." := 'H' + Format(i);
            Head.Total := 1;
            Head.Insert(false);
        end;
        for i := 1 to Rows do begin
            Line.Init();
            Line."Doc No." := 'H1';
            Line."Line No." := i * 10000;
            Line.Item := 'R' + Format(i);
            Line.Qty := i;
            Line.Insert(false);
        end;
        Log.Setup(SaveArg, Flags);
    end;

    local procedure Stored(): Text
    var
        Line: Record "NPX R2 Line";
        Result: Text;
    begin
        if Line.FindSet() then
            repeat
                Result += ' ' + Format(Line."Line No.") + ':' + Line.Item + ':' + Format(Line.Qty);
            until Line.Next() = 0;
        exit('rows' + Result);
    end;

    local procedure ObserveStep(Step: Text; Succeeded: Boolean)
    begin
        Observer.Observe(Step + ' ok', Format(Succeeded, 0, 9));
        if not Succeeded then
            Observer.ObserveError(Step);
        Observer.Observe(Step + ' log', Log.Take());
        Observer.Observe(Step + ' stored', Stored());
    end;

    [TryFunction]
    local procedure TryNew9(var Host: TestPage "NPX KM TwoParts Denied")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItem9(var Host: TestPage "NPX KM TwoParts Denied")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQty9(var Host: TestPage "NPX KM TwoParts Denied")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryClose9(var Host: TestPage "NPX KM TwoParts Denied")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryNew10(var Host: TestPage "NPX KM TwoParts Worksheet")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItem10(var Host: TestPage "NPX KM TwoParts Worksheet")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQty10(var Host: TestPage "NPX KM TwoParts Worksheet")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryClose10(var Host: TestPage "NPX KM TwoParts Worksheet")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryNew1(var Host: TestPage "NPX KM OnNewRecord Denied")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItem1(var Host: TestPage "NPX KM OnNewRecord Denied")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQty1(var Host: TestPage "NPX KM OnNewRecord Denied")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryClose1(var Host: TestPage "NPX KM OnNewRecord Denied")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryNew2(var Host: TestPage "NPX KM OnFindRecord Denied")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItem2(var Host: TestPage "NPX KM OnFindRecord Denied")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQty2(var Host: TestPage "NPX KM OnFindRecord Denied")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryClose2(var Host: TestPage "NPX KM OnFindRecord Denied")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryNew3(var Host: TestPage "NPX KM OnNextRecord Denied")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItem3(var Host: TestPage "NPX KM OnNextRecord Denied")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQty3(var Host: TestPage "NPX KM OnNextRecord Denied")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryClose3(var Host: TestPage "NPX KM OnNextRecord Denied")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryNew4(var Host: TestPage "NPX KM NoAGCR Denied")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItem4(var Host: TestPage "NPX KM NoAGCR Denied")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQty4(var Host: TestPage "NPX KM NoAGCR Denied")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryClose4(var Host: TestPage "NPX KM NoAGCR Denied")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryNew5(var Host: TestPage "NPX KM NoRowBelow Denied")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItem5(var Host: TestPage "NPX KM NoRowBelow Denied")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQty5(var Host: TestPage "NPX KM NoRowBelow Denied")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryClose5(var Host: TestPage "NPX KM NoRowBelow Denied")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryNew6(var Host: TestPage "NPX KM WorksheetTwoRows Updat")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItem6(var Host: TestPage "NPX KM WorksheetTwoRows Updat")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQty6(var Host: TestPage "NPX KM WorksheetTwoRows Updat")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryClose6(var Host: TestPage "NPX KM WorksheetTwoRows Updat")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryNew7(var Host: TestPage "NPX KM ListTwoRows Denied")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItem7(var Host: TestPage "NPX KM ListTwoRows Denied")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQty7(var Host: TestPage "NPX KM ListTwoRows Denied")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryClose7(var Host: TestPage "NPX KM ListTwoRows Denied")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryNew8(var Host: TestPage "NPX KM WithoutBoth Denied")
    begin
        Host.Lines.New();
    end;

    [TryFunction]
    local procedure TryItem8(var Host: TestPage "NPX KM WithoutBoth Denied")
    begin
        Host.Lines.ItemF.SetValue('NEW');
    end;

    [TryFunction]
    local procedure TryQty8(var Host: TestPage "NPX KM WithoutBoth Denied")
    begin
        Host.Lines.QtyF.SetValue(7);
    end;

    [TryFunction]
    local procedure TryClose8(var Host: TestPage "NPX KM WithoutBoth Denied")
    begin
        Host.Close();
    end;

    [Test]
    procedure Keeps_OnNewRecord_Denied()
    var
        Host: TestPage "NPX KM OnNewRecord Denied";
    begin
        Initialize(3, 1, true, 'ITEM,DENY,HOST');
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Next();
        Log.Take();
        ObserveStep('new', TryNew1(Host));
        ObserveStep('item', TryItem1(Host));
        ObserveStep('qty', TryQty1(Host));
        ObserveStep('close', TryClose1(Host));
        Observer.Finish();
    end;

    [Test]
    procedure Keeps_OnFindRecord_Denied()
    var
        Host: TestPage "NPX KM OnFindRecord Denied";
    begin
        Initialize(3, 1, true, 'ITEM,DENY,HOST');
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Next();
        Log.Take();
        ObserveStep('new', TryNew2(Host));
        ObserveStep('item', TryItem2(Host));
        ObserveStep('qty', TryQty2(Host));
        ObserveStep('close', TryClose2(Host));
        Observer.Finish();
    end;

    [Test]
    procedure Keeps_OnNextRecord_Denied()
    var
        Host: TestPage "NPX KM OnNextRecord Denied";
    begin
        Initialize(3, 1, true, 'ITEM,DENY,HOST');
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Next();
        Log.Take();
        ObserveStep('new', TryNew3(Host));
        ObserveStep('item', TryItem3(Host));
        ObserveStep('qty', TryQty3(Host));
        ObserveStep('close', TryClose3(Host));
        Observer.Finish();
    end;

    [Test]
    procedure Keeps_NoAfterGetCurrRecord_Denied()
    var
        Host: TestPage "NPX KM NoAGCR Denied";
    begin
        Initialize(3, 1, true, 'ITEM,DENY,HOST');
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Next();
        Log.Take();
        ObserveStep('new', TryNew4(Host));
        ObserveStep('item', TryItem4(Host));
        ObserveStep('qty', TryQty4(Host));
        ObserveStep('close', TryClose4(Host));
        Observer.Finish();
    end;

    [Test]
    procedure Keeps_NoRowBelow_Denied()
    var
        Host: TestPage "NPX KM NoRowBelow Denied";
    begin
        Initialize(3, 1, true, 'ITEM,DENY,HOST');
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Next();
        Host.Lines.Next();
        Log.Take();
        ObserveStep('new', TryNew5(Host));
        ObserveStep('item', TryItem5(Host));
        ObserveStep('qty', TryQty5(Host));
        ObserveStep('close', TryClose5(Host));
        Observer.Finish();
    end;

    [Test]
    procedure Keeps_WorksheetTwoHostRows_UpdateFalse()
    var
        Host: TestPage "NPX KM WorksheetTwoRows Updat";
    begin
        Initialize(3, 2, false, 'ITEM,HOST');
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Next();
        Log.Take();
        ObserveStep('new', TryNew6(Host));
        ObserveStep('item', TryItem6(Host));
        ObserveStep('qty', TryQty6(Host));
        ObserveStep('close', TryClose6(Host));
        Observer.Finish();
    end;

    [Test]
    procedure Keeps_ListTwoHostRows_Denied()
    var
        Host: TestPage "NPX KM ListTwoRows Denied";
    begin
        Initialize(3, 2, true, 'ITEM,DENY,HOST');
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Next();
        Log.Take();
        ObserveStep('new', TryNew7(Host));
        ObserveStep('item', TryItem7(Host));
        ObserveStep('qty', TryQty7(Host));
        ObserveStep('close', TryClose7(Host));
        Observer.Finish();
    end;

    [Test]
    procedure Keeps_WithoutBoth_Denied()
    var
        Host: TestPage "NPX KM WithoutBoth Denied";
    begin
        Initialize(3, 1, true, 'ITEM,DENY,HOST');
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Next();
        Log.Take();
        ObserveStep('new', TryNew8(Host));
        ObserveStep('item', TryItem8(Host));
        ObserveStep('qty', TryQty8(Host));
        ObserveStep('close', TryClose8(Host));
        Observer.Finish();
    end;

    [Test]
    procedure Keeps_TwoPartsWithoutBoth_Denied()
    var
        Host: TestPage "NPX KM TwoParts Denied";
    begin
        Initialize(3, 1, true, 'ITEM,DENY');
        Host.OpenEdit();
        Host.GoToKey('H1');
        Host.Lines.Next();
        Log.Take();
        ObserveStep('new', TryNew9(Host));
        ObserveStep('item', TryItem9(Host));
        ObserveStep('qty', TryQty9(Host));
        ObserveStep('close', TryClose9(Host));
        Observer.Finish();
    end;

    [Test]
    procedure Keeps_WorksheetTwoPartsWithoutBoth_UpdateTrue()
    var
        Host: TestPage "NPX KM TwoParts Worksheet";
    begin
        Initialize(3, 1, true, 'ITEM');
        Host.OpenEdit();
        Host.GoToKey('H1');
        Log.Take();
        ObserveStep('new', TryNew10(Host));
        ObserveStep('item', TryItem10(Host));
        ObserveStep('qty', TryQty10(Host));
        ObserveStep('close', TryClose10(Host));
        Observer.Finish();
    end;

    [Test]
    procedure Keeps_NoAfterGetCurrRecord_UpdateTrue()
    var
        Host: TestPage "NPX KM NoAGCR Denied";
    begin
        Initialize(3, 1, true, 'ITEM');
        Host.OpenEdit();
        Host.GoToKey('H1');
        Log.Take();
        ObserveStep('new', TryNew4(Host));
        ObserveStep('item', TryItem4(Host));
        ObserveStep('qty', TryQty4(Host));
        ObserveStep('close', TryClose4(Host));
        Observer.Finish();
    end;
}
