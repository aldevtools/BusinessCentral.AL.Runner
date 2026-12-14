// Neighbors of al-runner issue 10260: the logging cards of corpus PartRefillCurrRec.al (PR 1924 and its follow-up probe) under
// other names, and shapes next to them that keep main's path: the OpenEdit route for the link after a refill, a part the test
// typed into before the move, a host Next instead of GoToRecord, and a part whose refill runs no CurrPage.Update.
table 80260 "NPF Host"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Description; Text[30]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 80261 "NPF Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Item No."; Code[20]) { }
        field(2; "Line No."; Integer) { }
        field(3; "Show Line"; Boolean) { }
        field(4; "Show Component Line"; Boolean) { }
        field(5; "Hide Line by Filter"; Boolean) { }
    }

    keys
    {
        key(PK; "Item No.", "Line No.") { Clustered = true; }
    }
}

codeunit 80262 "NPF Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        Taken: Text;
    begin
        Taken := Entries;
        Entries := '';
        exit(Taken);
    end;
}

page 80263 "NPF Log Lines"
{
    PageType = ListPart;
    SourceTable = "NPF Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Item No."; Rec."Item No.") { ApplicationArea = All; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    procedure Refill(NPFHost: Record "NPF Host")
    var
        PGPRCLog: Codeunit "NPF Log";
    begin
        PGPRCLog.Add('RF(' + NPFHost."No." + ')' + LinkFilters());
        Rec.Reset();
        PGPRCLog.Add('reset' + LinkFilters());
        Rec.SetRange("Item No.", NPFHost."No.");
        Rec.DeleteAll();

        Rec.Init();
        Rec."Item No." := NPFHost."No.";
        Rec."Line No." := 10000;
        Rec."Show Line" := true;
        Rec."Show Component Line" := true;
        Rec."Hide Line by Filter" := false;
        Rec.Insert();

        Rec.SetRange("Show Line", true);
        Rec.SetRange("Show Component Line", true);
        Rec.SetRange("Hide Line by Filter", false);
        PGPRCLog.Add('n=' + Format(Rec.Count()));
        CurrPage.Update(false);
    end;

    local procedure LinkFilters(): Text
    var
        Group4: Text;
        Group0: Text;
    begin
        Rec.FilterGroup(4);
        Group4 := Rec.GetFilter("Item No.");
        Rec.FilterGroup(0);
        Group0 := Rec.GetFilter("Item No.");
        exit('[g4=' + Group4 + ',g0=' + Group0 + ']');
    end;
}

page 80264 "NPF Log Card"
{
    PageType = Card;
    SourceTable = "NPF Host";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = Documents;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(RequiredQty; RequiredQty)
                {
                    ApplicationArea = All;
                    Caption = 'Required Quantity';

                    trigger OnValidate()
                    var
                        PGPRCLog: Codeunit "NPF Log";
                    begin
                        PGPRCLog.Add('VAL(' + Rec."No." + ')');
                        CurrPage.Lines.Page.Refill(Rec);
                    end;
                }
            }
            part(Lines; "NPF Log Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."),
                              "Show Line" = const(true),
                              "Show Component Line" = const(true);
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        PGPRCLog: Codeunit "NPF Log";
    begin
        PGPRCLog.Add('AGR(' + Rec."No." + ')');
        if Rec."No." <> RefilledItemNo then begin
            RefilledItemNo := Rec."No.";
            CurrPage.Lines.Page.Refill(Rec);
        end;
    end;

    trigger OnAfterGetCurrRecord()
    var
        PGPRCLog: Codeunit "NPF Log";
    begin
        PGPRCLog.Add('AGCR(' + Rec."No." + ')');
    end;

    var
        RefilledItemNo: Code[20];
        RequiredQty: Decimal;
}

page 80265 "NPF Log Plain Card"
{
    PageType = Card;
    SourceTable = "NPF Host";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = Documents;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(RequiredQty; RequiredQty)
                {
                    ApplicationArea = All;
                    Caption = 'Required Quantity';

                    trigger OnValidate()
                    var
                        PGPRCLog: Codeunit "NPF Log";
                    begin
                        PGPRCLog.Add('VAL(' + Rec."No." + ')');
                        CurrPage.Lines.Page.Refill(Rec);
                    end;
                }
            }
            part(Lines; "NPF Log Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."),
                              "Show Line" = const(true),
                              "Show Component Line" = const(true);
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        PGPRCLog: Codeunit "NPF Log";
    begin
        PGPRCLog.Add('AGR(' + Rec."No." + ')');
        if Rec."No." <> RefilledItemNo then begin
            RefilledItemNo := Rec."No.";
            CurrPage.Lines.Page.Refill(Rec);
        end;
    end;

    var
        RefilledItemNo: Code[20];
        RequiredQty: Decimal;
}

page 80266 "NPF Quiet Log Lines"
{
    PageType = ListPart;
    SourceTable = "NPF Row";
    SourceTableTemporary = true;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("Item No."; Rec."Item No.") { ApplicationArea = All; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; }
            }
        }
    }

    procedure Refill(NPFHost: Record "NPF Host")
    var
        PGPRCLog: Codeunit "NPF Log";
    begin
        PGPRCLog.Add('RF(' + NPFHost."No." + ')' + LinkFilters());
        Rec.Reset();
        PGPRCLog.Add('reset' + LinkFilters());
        Rec.SetRange("Item No.", NPFHost."No.");
        Rec.DeleteAll();

        Rec.Init();
        Rec."Item No." := NPFHost."No.";
        Rec."Line No." := 10000;
        Rec."Show Line" := true;
        Rec."Show Component Line" := true;
        Rec."Hide Line by Filter" := false;
        Rec.Insert();

        Rec.SetRange("Show Line", true);
        Rec.SetRange("Show Component Line", true);
        Rec.SetRange("Hide Line by Filter", false);
        PGPRCLog.Add('n=' + Format(Rec.Count()));
    end;

    local procedure LinkFilters(): Text
    var
        Group4: Text;
        Group0: Text;
    begin
        Rec.FilterGroup(4);
        Group4 := Rec.GetFilter("Item No.");
        Rec.FilterGroup(0);
        Group0 := Rec.GetFilter("Item No.");
        exit('[g4=' + Group4 + ',g0=' + Group0 + ']');
    end;
}

page 80267 "NPF Quiet Log Card"
{
    PageType = Card;
    SourceTable = "NPF Host";
    InsertAllowed = false;
    ApplicationArea = All;
    UsageCategory = Documents;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(RequiredQty; RequiredQty)
                {
                    ApplicationArea = All;
                    Caption = 'Required Quantity';

                    trigger OnValidate()
                    var
                        PGPRCLog: Codeunit "NPF Log";
                    begin
                        PGPRCLog.Add('VAL(' + Rec."No." + ')');
                        CurrPage.Lines.Page.Refill(Rec);
                    end;
                }
            }
            part(Lines; "NPF Quiet Log Lines")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."),
                              "Show Line" = const(true),
                              "Show Component Line" = const(true);
            }
        }
    }

    trigger OnAfterGetRecord()
    var
        PGPRCLog: Codeunit "NPF Log";
    begin
        PGPRCLog.Add('AGR(' + Rec."No." + ')');
        if Rec."No." <> RefilledItemNo then begin
            RefilledItemNo := Rec."No.";
            CurrPage.Lines.Page.Refill(Rec);
        end;
    end;

    trigger OnAfterGetCurrRecord()
    var
        PGPRCLog: Codeunit "NPF Log";
    begin
        PGPRCLog.Add('AGCR(' + Rec."No." + ')');
    end;

    var
        RefilledItemNo: Code[20];
        RequiredQty: Decimal;
}

