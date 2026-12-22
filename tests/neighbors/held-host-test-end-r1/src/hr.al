// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-events-in-al (IncludeSender)
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/triggers-auto/page/devenv-onqueryclosepage-page-trigger
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); own objects "HR *" (64000-64049)
// Probe (values from runs on BC 27.5, 28.5 and 29.0, the same on all three). Area: a page left open at the end of a test, or closed by
//   TestPage.Close(), and the procedure of its part called by a later test (al-runner issue 6924, runner pull request 11054 review round 1).
//   Follows PGAHAHolder.Codeunit.al (F01-F16) and PGAHDHeldDocumentHost.Codeunit.al. The host page raises an IncludeSender event in
//   OnOpenPage and OnAfterGetRecord; a holder keeps the sender. A procedure of the host calls a procedure of its CardPart; that
//   procedure runs one of CurrPage.Update(false), Update(true), SetRecord, SaveRecord, Close (ops 1 to 5) and logs the part's record.
//   The tests run in pairs in declaration order in one session: test A_<cell> opens the host and ends it one way and saves the log in the
//   SingleInstance codeunit "HR Subs" (it asserts nothing by design); test B_<cell> reads that log, then the log of what ran at the end of
//   test A, calls the part op and reads the rows of the table. Run alone, a B test fails. Z_ tests of codeunit "HR Held Host Sz" read cells
//   that codeunits "HR Held Host Sa" and "HR Held Host Sb" opened (a second test codeunit; the runner of these runs is the Microsoft
//   test runner with isolation Codeunit, which this app cannot vary). Each cell of the "HR Own nn" codeunits is alone in its codeunit
//   because it raises an error or a Confirm at the test end.
//   Cells: S1 the five part ops after a test-end close and after TestPage.Close() (Card and Document host); S2 the holder (SingleInstance
//   codeunit as TryFunction, global Page variable of the test codeunit, a Manual subscriber codeunit instance the test codeunit keeps);
//   S3 vetoes (OnQueryClosePage exit(false), page event AllowClose false); S5 page extension of the host with no close trigger, with
//   OnClosePage, with OnQueryClosePage, with both, and a host with its own triggers plus an extension with both; S6 a second test
//   codeunit reaches the page; S7 record state of the host (OpenEdit on an empty table, OpenNew, a new row keyed in, an edited row, a row
//   deleted while open); S9 Purchase Order, Sales Order, Purchase Invoice, Sales Invoice (header without lines) held; R: an Error or a
//   Confirm in OnQueryClosePage or in a page event subscriber at the test end (vetoing and not vetoing host, Confirm with no handler, with
//   ConfirmHandler No and Yes), and base pages whose header has a line.
// Observed: a.open (log of test A), a.end (what ran between the end of test A and the start of test B), b.op (result or error of the
//   part op), b.log (what the op logged), b.rows (rows of the table).
// local object: the page triggers, the page extensions and the SingleInstance holder are what the probe checks
// BC versions: 27, 28, 29

table 64000 "HR Doc"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[10]) { DataClassification = SystemMetadata; }
        field(2; Name; Text[30]) { DataClassification = SystemMetadata; }
        field(3; Qty; Integer) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

page 64001 "HR Part"
{
    PageType = CardPart;
    SourceTable = "HR Doc";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field("Name"; Rec."Name") { ApplicationArea = All; }
            field("Qty"; Rec."Qty") { ApplicationArea = All; }
        }
    }

    var
        Subs: Codeunit "HR Subs";

    trigger OnOpenPage()
    begin
        Subs.Add('p.open');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add('p.curr(' + Rec."No." + ',' + Format(Rec.Qty) + ')');
    end;

    trigger OnClosePage()
    begin
        Subs.Add('p.close');
    end;

    procedure Op(Which: Integer): Text
    begin
        Subs.Add('p.op' + Format(Which) + '(' + Rec."No." + ',' + Format(Rec.Qty) + ')');
        case Which of
            1:
                CurrPage.Update(false);
            2:
                CurrPage.Update(true);
            3:
                CurrPage.SetRecord(Rec);
            4:
                CurrPage.SaveRecord();
            5:
                CurrPage.Close();
        end;
        Subs.Add('p.done' + Format(Which) + '(' + Rec."No." + ',' + Format(Rec.Qty) + ')');
        exit(Rec."No.");
    end;
}

page 64002 "HR PH Part"
{
    PageType = CardPart;
    SourceTable = "Purchase Header";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }

    var
        Subs: Codeunit "HR Subs";

    trigger OnOpenPage()
    begin
        Subs.Add('p.open');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add('p.curr(' + Rec."No." + ')');
    end;

    trigger OnClosePage()
    begin
        Subs.Add('p.close');
    end;

    procedure Op(Which: Integer): Text
    begin
        Subs.Add('p.op' + Format(Which) + '(' + Rec."No." + ')');
        case Which of
            1:
                CurrPage.Update(false);
            2:
                CurrPage.Update(true);
            3:
                CurrPage.SetRecord(Rec);
            4:
                CurrPage.SaveRecord();
            5:
                CurrPage.Close();
        end;
        Subs.Add('p.done' + Format(Which) + '(' + Rec."No." + ')');
        exit(Rec."No.");
    end;
}

page 64003 "HR SH Part"
{
    PageType = CardPart;
    SourceTable = "Sales Header";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }

    var
        Subs: Codeunit "HR Subs";

    trigger OnOpenPage()
    begin
        Subs.Add('p.open');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add('p.curr(' + Rec."No." + ')');
    end;

    trigger OnClosePage()
    begin
        Subs.Add('p.close');
    end;

    procedure Op(Which: Integer): Text
    begin
        Subs.Add('p.op' + Format(Which) + '(' + Rec."No." + ')');
        case Which of
            1:
                CurrPage.Update(false);
            2:
                CurrPage.Update(true);
            3:
                CurrPage.SetRecord(Rec);
            4:
                CurrPage.SaveRecord();
            5:
                CurrPage.Close();
        end;
        Subs.Add('p.done' + Format(Which) + '(' + Rec."No." + ')');
        exit(Rec."No.");
    end;
}

page 64004 "HR Card"
{
    PageType = Card;
    SourceTable = "HR Doc";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Fact; "HR Part")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Subs: Codeunit "HR Subs";

    trigger OnOpenPage()
    begin
        Subs.Add('c.open');
        OnHostGotRecord();
    end;

    trigger OnAfterGetRecord()
    begin
        Subs.Add('c.getrec(' + Rec."No." + ')');
        OnHostGotRecord();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add('c.curr(' + Rec."No." + ',' + Format(Rec.Qty) + ')');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Subs.Add('c.qc(' + Format(CloseAction) + ')');
        exit(Subs.QcAnswer());
    end;

    trigger OnClosePage()
    begin
        Subs.Add('c.close(' + Rec."No." + ',' + Format(Rec.Qty) + ')');
    end;

    procedure PartOp(Which: Integer)
    begin
        Subs.Add('c.partop(' + Format(Which) + ')');
        Subs.SetResult(CurrPage.Fact.Page.Op(Which));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

page 64005 "HR Doc Host"
{
    PageType = Document;
    SourceTable = "HR Doc";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Fact; "HR Part")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Subs: Codeunit "HR Subs";

    trigger OnOpenPage()
    begin
        Subs.Add('d.open');
        OnHostGotRecord();
    end;

    trigger OnAfterGetRecord()
    begin
        Subs.Add('d.getrec(' + Rec."No." + ')');
        OnHostGotRecord();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add('d.curr(' + Rec."No." + ',' + Format(Rec.Qty) + ')');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Subs.Add('d.qc(' + Format(CloseAction) + ')');
        exit(Subs.QcAnswer());
    end;

    trigger OnClosePage()
    begin
        Subs.Add('d.close(' + Rec."No." + ',' + Format(Rec.Qty) + ')');
    end;

    procedure PartOp(Which: Integer)
    begin
        Subs.Add('d.partop(' + Format(Which) + ')');
        Subs.SetResult(CurrPage.Fact.Page.Op(Which));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

page 64006 "HR Bare0"
{
    PageType = Card;
    SourceTable = "HR Doc";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Fact; "HR Part")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Subs: Codeunit "HR Subs";

    trigger OnOpenPage()
    begin
        Subs.Add('b0.open');
        OnHostGotRecord();
    end;

    trigger OnAfterGetRecord()
    begin
        Subs.Add('b0.getrec(' + Rec."No." + ')');
        OnHostGotRecord();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add('b0.curr(' + Rec."No." + ',' + Format(Rec.Qty) + ')');
    end;

    procedure PartOp(Which: Integer)
    begin
        Subs.Add('b0.partop(' + Format(Which) + ')');
        Subs.SetResult(CurrPage.Fact.Page.Op(Which));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 64007 "HR Bare0 Ext" extends "HR Bare0"
{
    var
        Subs: Codeunit "HR Subs";

    trigger OnOpenPage()
    begin
        Subs.Add('e.open');
    end;
}

page 64008 "HR Bare1"
{
    PageType = Card;
    SourceTable = "HR Doc";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Fact; "HR Part")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Subs: Codeunit "HR Subs";

    trigger OnOpenPage()
    begin
        Subs.Add('b1.open');
        OnHostGotRecord();
    end;

    trigger OnAfterGetRecord()
    begin
        Subs.Add('b1.getrec(' + Rec."No." + ')');
        OnHostGotRecord();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add('b1.curr(' + Rec."No." + ',' + Format(Rec.Qty) + ')');
    end;

    procedure PartOp(Which: Integer)
    begin
        Subs.Add('b1.partop(' + Format(Which) + ')');
        Subs.SetResult(CurrPage.Fact.Page.Op(Which));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 64009 "HR Bare1 Ext" extends "HR Bare1"
{
    var
        Subs: Codeunit "HR Subs";

    trigger OnClosePage()
    begin
        Subs.Add('e.close');
    end;
}

page 64010 "HR Bare2"
{
    PageType = Card;
    SourceTable = "HR Doc";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Fact; "HR Part")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Subs: Codeunit "HR Subs";

    trigger OnOpenPage()
    begin
        Subs.Add('b2.open');
        OnHostGotRecord();
    end;

    trigger OnAfterGetRecord()
    begin
        Subs.Add('b2.getrec(' + Rec."No." + ')');
        OnHostGotRecord();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add('b2.curr(' + Rec."No." + ',' + Format(Rec.Qty) + ')');
    end;

    procedure PartOp(Which: Integer)
    begin
        Subs.Add('b2.partop(' + Format(Which) + ')');
        Subs.SetResult(CurrPage.Fact.Page.Op(Which));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 64011 "HR Bare2 Ext" extends "HR Bare2"
{
    var
        Subs: Codeunit "HR Subs";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Subs.Add('e.qc(' + Format(CloseAction) + ')');
        exit(Subs.QcAnswer());
    end;
}

page 64012 "HR Bare3"
{
    PageType = Card;
    SourceTable = "HR Doc";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Fact; "HR Part")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Subs: Codeunit "HR Subs";

    trigger OnOpenPage()
    begin
        Subs.Add('b3.open');
        OnHostGotRecord();
    end;

    trigger OnAfterGetRecord()
    begin
        Subs.Add('b3.getrec(' + Rec."No." + ')');
        OnHostGotRecord();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add('b3.curr(' + Rec."No." + ',' + Format(Rec.Qty) + ')');
    end;

    procedure PartOp(Which: Integer)
    begin
        Subs.Add('b3.partop(' + Format(Which) + ')');
        Subs.SetResult(CurrPage.Fact.Page.Op(Which));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 64013 "HR Bare3 Ext" extends "HR Bare3"
{
    var
        Subs: Codeunit "HR Subs";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Subs.Add('e.qc(' + Format(CloseAction) + ')');
        exit(Subs.QcAnswer());
    end;

    trigger OnClosePage()
    begin
        Subs.Add('e.close');
    end;
}

page 64014 "HR CardX"
{
    PageType = Card;
    SourceTable = "HR Doc";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
                field(Qty; Rec.Qty) { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Fact; "HR Part")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Subs: Codeunit "HR Subs";

    trigger OnOpenPage()
    begin
        Subs.Add('x.open');
        OnHostGotRecord();
    end;

    trigger OnAfterGetRecord()
    begin
        Subs.Add('x.getrec(' + Rec."No." + ')');
        OnHostGotRecord();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add('x.curr(' + Rec."No." + ',' + Format(Rec.Qty) + ')');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Subs.Add('x.qc(' + Format(CloseAction) + ')');
        exit(Subs.QcAnswer());
    end;

    trigger OnClosePage()
    begin
        Subs.Add('x.close(' + Rec."No." + ',' + Format(Rec.Qty) + ')');
    end;

    procedure PartOp(Which: Integer)
    begin
        Subs.Add('x.partop(' + Format(Which) + ')');
        Subs.SetResult(CurrPage.Fact.Page.Op(Which));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 64015 "HR CardX Ext" extends "HR CardX"
{
    var
        Subs: Codeunit "HR Subs";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Subs.Add('e.qc(' + Format(CloseAction) + ')');
        exit(Subs.QcAnswer());
    end;

    trigger OnClosePage()
    begin
        Subs.Add('e.close');
    end;
}

pageextension 64016 "HR Purchase Order Ext" extends "Purchase Order"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(HrFact; "HR PH Part")
            {
                ApplicationArea = All;
                SubPageLink = "Document Type" = field("Document Type"), "No." = field("No.");
            }
        }
    }

    var
        Subs: Codeunit "HR Subs";

    procedure PartOp(Which: Integer)
    begin
        Subs.Add('po.partop(' + Format(Which) + ')');
        Subs.SetResult(CurrPage.HrFact.Page.Op(Which));
    end;
}

pageextension 64017 "HR Sales Order Ext" extends "Sales Order"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(HrFact; "HR SH Part")
            {
                ApplicationArea = All;
                SubPageLink = "Document Type" = field("Document Type"), "No." = field("No.");
            }
        }
    }

    var
        Subs: Codeunit "HR Subs";

    procedure PartOp(Which: Integer)
    begin
        Subs.Add('so.partop(' + Format(Which) + ')');
        Subs.SetResult(CurrPage.HrFact.Page.Op(Which));
    end;
}

pageextension 64018 "HR Purchase Invoice Ext" extends "Purchase Invoice"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(HrFact; "HR PH Part")
            {
                ApplicationArea = All;
                SubPageLink = "Document Type" = field("Document Type"), "No." = field("No.");
            }
        }
    }

    var
        Subs: Codeunit "HR Subs";

    procedure PartOp(Which: Integer)
    begin
        Subs.Add('pi.partop(' + Format(Which) + ')');
        Subs.SetResult(CurrPage.HrFact.Page.Op(Which));
    end;
}

pageextension 64019 "HR Sales Invoice Ext" extends "Sales Invoice"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(HrFact; "HR SH Part")
            {
                ApplicationArea = All;
                SubPageLink = "Document Type" = field("Document Type"), "No." = field("No.");
            }
        }
    }

    var
        Subs: Codeunit "HR Subs";

    procedure PartOp(Which: Integer)
    begin
        Subs.Add('si.partop(' + Format(Which) + ')');
        Subs.SetResult(CurrPage.HrFact.Page.Op(Which));
    end;
}

codeunit 64020 "HR Subs"
{
    SingleInstance = true;

    var
        HeldCard1: Page "HR Card";
        HeldCard2: Page "HR Card";
        HeldDoc1: Page "HR Doc Host";
        HeldDoc2: Page "HR Doc Host";
        HeldB0: Page "HR Bare0";
        HeldB1: Page "HR Bare1";
        HeldB2: Page "HR Bare2";
        HeldB3: Page "HR Bare3";
        HeldX: Page "HR CardX";
        HeldPO: Page "Purchase Order";
        HeldSO: Page "Sales Order";
        HeldPI: Page "Purchase Invoice";
        HeldSI: Page "Sales Invoice";
        QcMode: Integer;
        EvMode: Integer;
        Slot: Integer;
        HoldBySubs: Boolean;
        OpKind: Integer;
        OpSlot: Integer;
        OpWhich: Integer;
        Result: Text;
        Counter: Integer;
        Log: Text;
        LastKey: Text;
        Saved: Dictionary of [Text, Text];
        Tails: Dictionary of [Text, Text];

    procedure Setup(NewKind: Integer; NewQc: Integer; NewEv: Integer; NewSlot: Integer; NewHold: Boolean)
    begin
        if LastKey <> '' then
            Tails.Set(LastKey, Log);
        Log := '';
        LastKey := '';
        QcMode := NewQc;
        EvMode := NewEv;
        Slot := NewSlot;
        HoldBySubs := NewHold;
        Result := '';
        Counter := 0;
        ForgetAll(NewKind, NewSlot);
    end;

    procedure TailLast()
    begin
        if LastKey <> '' then
            Tails.Set(LastKey, Log);
        Log := '';
        LastKey := '';
    end;

    local procedure ForgetAll(ForKind: Integer; ForSlot: Integer)
    begin
        if ForSlot = 2 then begin
            if ForKind = 1 then Clear(HeldCard2);
            if ForKind = 2 then Clear(HeldDoc2);
        end else begin
            if ForKind = 1 then Clear(HeldCard1);
            if ForKind = 2 then Clear(HeldDoc1);
            Clear(HeldB0);
            Clear(HeldB1);
            Clear(HeldB2);
            Clear(HeldB3);
            Clear(HeldX);
            Clear(HeldPO);
            Clear(HeldSO);
            Clear(HeldPI);
            Clear(HeldSI);
        end;
    end;

    procedure Add(T: Text)
    begin
        Log += T + ';';
    end;

    procedure Save(NewKey: Text)
    begin
        Saved.Set(NewKey, Log);
        LastKey := NewKey;
        Log := '';
    end;

    procedure TakeSaved(K: Text): Text
    begin
        if Saved.ContainsKey(K) then
            exit(Saved.Get(K));
        exit('<none>');
    end;

    procedure TakeEnd(K: Text): Text
    var
        R: Text;
    begin
        if Tails.ContainsKey(K) then
            exit(Tails.Get(K));
        R := Log;
        Log := '';
        exit(R);
    end;

    procedure TakeLog(): Text
    var
        R: Text;
    begin
        R := Log;
        Log := '';
        exit(R);
    end;

    procedure SetResult(T: Text)
    begin
        Result := T;
    end;

    procedure GetResult(): Text
    begin
        exit(Result);
    end;

    procedure QcAnswer(): Boolean
    var
        R: Boolean;
    begin
        case QcMode of
            1:
                begin
                    Add('qc=false');
                    exit(false);
                end;
            2:
                begin
                    R := Confirm('qc confirm?', false);
                    Add('qc.confirm=' + Format(R));
                    exit(R);
                end;
            3:
                Error('qc-error');
        end;
        Add('qc=true');
        exit(true);
    end;

    local procedure EvAnswer(var AllowClose: Boolean)
    var
        R: Boolean;
    begin
        Add('sub.qclose(allow=' + Format(AllowClose) + ')');
        case EvMode of
            1:
                AllowClose := false;
            2:
                Error('ev-error');
            3:
                begin
                    R := Confirm('ev confirm?', false);
                    Add('ev.confirm=' + Format(R));
                end;
        end;
    end;

    procedure SetOp(NewKind: Integer; NewSlot: Integer; NewWhich: Integer)
    begin
        OpKind := NewKind;
        OpSlot := NewSlot;
        OpWhich := NewWhich;
        Result := '';
    end;

    procedure RunOp()
    begin
        case OpKind of
            1:
                if OpSlot = 2 then HeldCard2.PartOp(OpWhich) else HeldCard1.PartOp(OpWhich);
            2:
                if OpSlot = 2 then HeldDoc2.PartOp(OpWhich) else HeldDoc1.PartOp(OpWhich);
            3:
                HeldB0.PartOp(OpWhich);
            4:
                HeldB1.PartOp(OpWhich);
            5:
                HeldB2.PartOp(OpWhich);
            6:
                HeldB3.PartOp(OpWhich);
            7:
                HeldX.PartOp(OpWhich);
            8:
                HeldPO.PartOp(OpWhich);
            9:
                HeldSO.PartOp(OpWhich);
            10:
                HeldPI.PartOp(OpWhich);
            11:
                HeldSI.PartOp(OpWhich);
        end;
    end;

    [TryFunction]
    procedure TryOp()
    begin
        RunOp();
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Card", OnHostGotRecord, '', false, false)]
    local procedure H1Hold(sender: Page "HR Card")
    begin
        Add('sub.hold');
        if not HoldBySubs then
            exit;
        if Slot = 2 then
            HeldCard2 := sender
        else
            HeldCard1 := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Card", OnOpenPageEvent, '', false, false)]
    local procedure H1Open()
    begin
        Add('sub.open');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Card", OnQueryClosePageEvent, '', false, false)]
    local procedure H1Qc(var Rec: Record "HR Doc"; var AllowClose: Boolean)
    begin
        EvAnswer(AllowClose);
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Card", OnClosePageEvent, '', false, false)]
    local procedure H1Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Doc Host", OnHostGotRecord, '', false, false)]
    local procedure H2Hold(sender: Page "HR Doc Host")
    begin
        Add('sub.hold');
        if not HoldBySubs then
            exit;
        if Slot = 2 then
            HeldDoc2 := sender
        else
            HeldDoc1 := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Doc Host", OnOpenPageEvent, '', false, false)]
    local procedure H2Open()
    begin
        Add('sub.open');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Doc Host", OnQueryClosePageEvent, '', false, false)]
    local procedure H2Qc(var Rec: Record "HR Doc"; var AllowClose: Boolean)
    begin
        EvAnswer(AllowClose);
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Doc Host", OnClosePageEvent, '', false, false)]
    local procedure H2Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare0", OnHostGotRecord, '', false, false)]
    local procedure H3Hold(sender: Page "HR Bare0")
    begin
        Add('sub.hold');
        if not HoldBySubs then
            exit;
        HeldB0 := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare0", OnOpenPageEvent, '', false, false)]
    local procedure H3Open()
    begin
        Add('sub.open');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare0", OnQueryClosePageEvent, '', false, false)]
    local procedure H3Qc(var Rec: Record "HR Doc"; var AllowClose: Boolean)
    begin
        EvAnswer(AllowClose);
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare0", OnClosePageEvent, '', false, false)]
    local procedure H3Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare1", OnHostGotRecord, '', false, false)]
    local procedure H4Hold(sender: Page "HR Bare1")
    begin
        Add('sub.hold');
        if not HoldBySubs then
            exit;
        HeldB1 := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare1", OnOpenPageEvent, '', false, false)]
    local procedure H4Open()
    begin
        Add('sub.open');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare1", OnQueryClosePageEvent, '', false, false)]
    local procedure H4Qc(var Rec: Record "HR Doc"; var AllowClose: Boolean)
    begin
        EvAnswer(AllowClose);
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare1", OnClosePageEvent, '', false, false)]
    local procedure H4Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare2", OnHostGotRecord, '', false, false)]
    local procedure H5Hold(sender: Page "HR Bare2")
    begin
        Add('sub.hold');
        if not HoldBySubs then
            exit;
        HeldB2 := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare2", OnOpenPageEvent, '', false, false)]
    local procedure H5Open()
    begin
        Add('sub.open');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare2", OnQueryClosePageEvent, '', false, false)]
    local procedure H5Qc(var Rec: Record "HR Doc"; var AllowClose: Boolean)
    begin
        EvAnswer(AllowClose);
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare2", OnClosePageEvent, '', false, false)]
    local procedure H5Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare3", OnHostGotRecord, '', false, false)]
    local procedure H6Hold(sender: Page "HR Bare3")
    begin
        Add('sub.hold');
        if not HoldBySubs then
            exit;
        HeldB3 := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare3", OnOpenPageEvent, '', false, false)]
    local procedure H6Open()
    begin
        Add('sub.open');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare3", OnQueryClosePageEvent, '', false, false)]
    local procedure H6Qc(var Rec: Record "HR Doc"; var AllowClose: Boolean)
    begin
        EvAnswer(AllowClose);
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Bare3", OnClosePageEvent, '', false, false)]
    local procedure H6Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR CardX", OnHostGotRecord, '', false, false)]
    local procedure H7Hold(sender: Page "HR CardX")
    begin
        Add('sub.hold');
        if not HoldBySubs then
            exit;
        HeldX := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR CardX", OnOpenPageEvent, '', false, false)]
    local procedure H7Open()
    begin
        Add('sub.open');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR CardX", OnQueryClosePageEvent, '', false, false)]
    local procedure H7Qc(var Rec: Record "HR Doc"; var AllowClose: Boolean)
    begin
        EvAnswer(AllowClose);
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR CardX", OnClosePageEvent, '', false, false)]
    local procedure H7Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"Purchase Order", OnAfterOnAfterGetRecord, '', false, false)]
    local procedure H8Hold(sender: Page "Purchase Order"; var PurchaseHeader: Record "Purchase Header")
    begin
        Add('sub.hold');
        if not HoldBySubs then
            exit;
        HeldPO := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"Purchase Order", OnOpenPageEvent, '', false, false)]
    local procedure H8Open()
    begin
        Add('sub.open');
    end;

    [EventSubscriber(ObjectType::Page, Page::"Purchase Order", OnQueryClosePageEvent, '', false, false)]
    local procedure H8Qc(var Rec: Record "Purchase Header"; var AllowClose: Boolean)
    begin
        EvAnswer(AllowClose);
    end;

    [EventSubscriber(ObjectType::Page, Page::"Purchase Order", OnClosePageEvent, '', false, false)]
    local procedure H8Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"Sales Order", OnAfterOnAfterGetRecord, '', false, false)]
    local procedure H9Hold(sender: Page "Sales Order"; var SalesHeader: Record "Sales Header")
    begin
        Add('sub.hold');
        if not HoldBySubs then
            exit;
        HeldSO := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"Sales Order", OnOpenPageEvent, '', false, false)]
    local procedure H9Open()
    begin
        Add('sub.open');
    end;

    [EventSubscriber(ObjectType::Page, Page::"Sales Order", OnQueryClosePageEvent, '', false, false)]
    local procedure H9Qc(var Rec: Record "Sales Header"; var AllowClose: Boolean)
    begin
        EvAnswer(AllowClose);
    end;

    [EventSubscriber(ObjectType::Page, Page::"Sales Order", OnClosePageEvent, '', false, false)]
    local procedure H9Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"Purchase Invoice", OnAfterOnAfterGetRecord, '', false, false)]
    local procedure H10Hold(sender: Page "Purchase Invoice"; var PurchaseHeader: Record "Purchase Header")
    begin
        Add('sub.hold');
        if not HoldBySubs then
            exit;
        HeldPI := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"Purchase Invoice", OnOpenPageEvent, '', false, false)]
    local procedure H10Open()
    begin
        Add('sub.open');
    end;

    [EventSubscriber(ObjectType::Page, Page::"Purchase Invoice", OnQueryClosePageEvent, '', false, false)]
    local procedure H10Qc(var Rec: Record "Purchase Header"; var AllowClose: Boolean)
    begin
        EvAnswer(AllowClose);
    end;

    [EventSubscriber(ObjectType::Page, Page::"Purchase Invoice", OnClosePageEvent, '', false, false)]
    local procedure H10Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"Sales Invoice", OnAfterOnAfterGetRecord, '', false, false)]
    local procedure H11Hold(sender: Page "Sales Invoice"; var SalesHeader: Record "Sales Header")
    begin
        Add('sub.hold');
        if not HoldBySubs then
            exit;
        HeldSI := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"Sales Invoice", OnOpenPageEvent, '', false, false)]
    local procedure H11Open()
    begin
        Add('sub.open');
    end;

    [EventSubscriber(ObjectType::Page, Page::"Sales Invoice", OnQueryClosePageEvent, '', false, false)]
    local procedure H11Qc(var Rec: Record "Sales Header"; var AllowClose: Boolean)
    begin
        EvAnswer(AllowClose);
    end;

    [EventSubscriber(ObjectType::Page, Page::"Sales Invoice", OnClosePageEvent, '', false, false)]
    local procedure H11Close()
    begin
        Add('sub.close');
    end;
}

codeunit 64021 "HR Keeper"
{
    EventSubscriberInstance = Manual;

    var
        HeldCard: Page "HR Card";
        HeldDoc: Page "HR Doc Host";
        Result: Text;

    [EventSubscriber(ObjectType::Page, Page::"HR Card", 'OnHostGotRecord', '', false, false)]
    local procedure HoldCard(sender: Page "HR Card")
    begin
        HeldCard := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"HR Doc Host", 'OnHostGotRecord', '', false, false)]
    local procedure HoldDoc(sender: Page "HR Doc Host")
    begin
        HeldDoc := sender;
    end;

    procedure GetCard(var P: Page "HR Card")
    begin
        P := HeldCard;
    end;

    procedure GetDoc(var P: Page "HR Doc Host")
    begin
        P := HeldDoc;
    end;

    procedure Forget()
    begin
        Clear(HeldCard);
        Clear(HeldDoc);
    end;

    [TryFunction]
    procedure TryCardOp(Which: Integer)
    begin
        HeldCard.PartOp(Which);
    end;

    [TryFunction]
    procedure TryDocOp(Which: Integer)
    begin
        HeldDoc.PartOp(Which);
    end;
}

codeunit 64022 "HR Op Runner"
{
    trigger OnRun()
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.RunOp();
    end;
}

// singleinstance-shared-on-purpose: the probe measures state that one test leaves in a SingleInstance codeunit for a later test, also in another test codeunit
codeunit 64023 "HR Held Host"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_S1_Card_open_Upd0()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S1_Card_open_Upd0');
    end;

    [Test]
    procedure B_S1_Card_open_Upd0()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Card_open_Upd0'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Card_open_Upd0'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Card_open_Upd1()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S1_Card_open_Upd1');
    end;

    [Test]
    procedure B_S1_Card_open_Upd1()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Card_open_Upd1'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Card_open_Upd1'));
        Subs.SetOp(1, 1, 2);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(2);p.op2(H1,1);p.done2(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Card_open_SetRec()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S1_Card_open_SetRec');
    end;

    [Test]
    procedure B_S1_Card_open_SetRec()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Card_open_SetRec'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Card_open_SetRec'));
        Subs.SetOp(1, 1, 3);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(3);p.op3(H1,1);p.done3(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Card_open_Save()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S1_Card_open_Save');
    end;

    [Test]
    procedure B_S1_Card_open_Save()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Card_open_Save'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Card_open_Save'));
        Subs.SetOp(1, 1, 4);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(4);p.op4(H1,1);p.done4(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Card_open_Close()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S1_Card_open_Close');
    end;

    [Test]
    procedure B_S1_Card_open_Close()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Card_open_Close'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Card_open_Close'));
        Subs.SetOp(1, 1, 5);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(5);p.op5(H1,1);p.done5(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Card_close_Upd0()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenView();
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S1_Card_close_Upd0');
    end;

    [Test]
    procedure B_S1_Card_close_Upd0()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Card_close_Upd0'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Card_close_Upd0'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Card_close_Upd1()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenView();
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S1_Card_close_Upd1');
    end;

    [Test]
    procedure B_S1_Card_close_Upd1()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Card_close_Upd1'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Card_close_Upd1'));
        Subs.SetOp(1, 1, 2);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(2);p.op2(H1,1);p.done2(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Card_close_SetRec()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenView();
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S1_Card_close_SetRec');
    end;

    [Test]
    procedure B_S1_Card_close_SetRec()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Card_close_SetRec'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Card_close_SetRec'));
        Subs.SetOp(1, 1, 3);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(3);p.op3(H1,1);p.done3(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Card_close_Save()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenView();
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S1_Card_close_Save');
    end;

    [Test]
    procedure B_S1_Card_close_Save()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Card_close_Save'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Card_close_Save'));
        Subs.SetOp(1, 1, 4);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(4);p.op4(H1,1);p.done4(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Card_close_Close()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenView();
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S1_Card_close_Close');
    end;

    [Test]
    procedure B_S1_Card_close_Close()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Card_close_Close'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Card_close_Close'));
        Subs.SetOp(1, 1, 5);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(5);p.op5(H1,1);p.done5(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Doc_open_Upd0()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S1_Doc_open_Upd0');
    end;

    [Test]
    procedure B_S1_Doc_open_Upd0()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Doc_open_Upd0'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Doc_open_Upd0'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Doc_open_Upd1()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S1_Doc_open_Upd1');
    end;

    [Test]
    procedure B_S1_Doc_open_Upd1()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Doc_open_Upd1'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Doc_open_Upd1'));
        Subs.SetOp(2, 1, 2);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(2);p.op2(H1,1);p.done2(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Doc_open_SetRec()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S1_Doc_open_SetRec');
    end;

    [Test]
    procedure B_S1_Doc_open_SetRec()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Doc_open_SetRec'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Doc_open_SetRec'));
        Subs.SetOp(2, 1, 3);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(3);p.op3(H1,1);p.done3(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Doc_open_Save()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S1_Doc_open_Save');
    end;

    [Test]
    procedure B_S1_Doc_open_Save()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Doc_open_Save'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Doc_open_Save'));
        Subs.SetOp(2, 1, 4);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(4);p.op4(H1,1);p.done4(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Doc_open_Close()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S1_Doc_open_Close');
    end;

    [Test]
    procedure B_S1_Doc_open_Close()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Doc_open_Close'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Doc_open_Close'));
        Subs.SetOp(2, 1, 5);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(5);p.op5(H1,1);p.done5(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Doc_close_Upd0()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenView();
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S1_Doc_close_Upd0');
    end;

    [Test]
    procedure B_S1_Doc_close_Upd0()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Doc_close_Upd0'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Doc_close_Upd0'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);d.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Doc_close_Upd1()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenView();
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S1_Doc_close_Upd1');
    end;

    [Test]
    procedure B_S1_Doc_close_Upd1()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Doc_close_Upd1'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Doc_close_Upd1'));
        Subs.SetOp(2, 1, 2);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);d.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(2);p.op2(H1,1);p.done2(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Doc_close_SetRec()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenView();
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S1_Doc_close_SetRec');
    end;

    [Test]
    procedure B_S1_Doc_close_SetRec()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Doc_close_SetRec'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Doc_close_SetRec'));
        Subs.SetOp(2, 1, 3);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);d.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(3);p.op3(H1,1);p.done3(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Doc_close_Save()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenView();
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S1_Doc_close_Save');
    end;

    [Test]
    procedure B_S1_Doc_close_Save()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Doc_close_Save'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Doc_close_Save'));
        Subs.SetOp(2, 1, 4);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);d.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(4);p.op4(H1,1);p.done4(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S1_Doc_close_Close()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenView();
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S1_Doc_close_Close');
    end;

    [Test]
    procedure B_S1_Doc_close_Close()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S1_Doc_close_Close'));
        Observer.Observe('a.end', Subs.TakeEnd('S1_Doc_close_Close'));
        Subs.SetOp(2, 1, 5);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);d.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(5);p.op5(H1,1);p.done5(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S2_Card_sitry_open()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S2_Card_sitry_open');
    end;

    [Test]
    procedure B_S2_Card_sitry_open()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S2_Card_sitry_open'));
        Observer.Observe('a.end', Subs.TakeEnd('S2_Card_sitry_open'));
        Subs.SetOp(1, 1, 1);
        if Subs.TryOp() then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S2_Card_sitry_close()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenView();
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S2_Card_sitry_close');
    end;

    [Test]
    procedure B_S2_Card_sitry_close()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S2_Card_sitry_close'));
        Observer.Observe('a.end', Subs.TakeEnd('S2_Card_sitry_close'));
        Subs.SetOp(1, 1, 1);
        if Subs.TryOp() then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S2_Card_var_open()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
        Keep: Codeunit "HR Keeper";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, false);
        BindSubscription(Keep);
        Host.OpenView();
        Keep.GetCard(HeldCardVar);
        UnbindSubscription(Keep);
        Keep.Forget();
        Subs.Add('T:end');
        Subs.Save('S2_Card_var_open');
    end;

    [Test]
    procedure B_S2_Card_var_open()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S2_Card_var_open'));
        Observer.Observe('a.end', Subs.TakeEnd('S2_Card_var_open'));
        if TryVarCard(HeldCardVar, 1) then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S2_Card_var_close()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
        Keep: Codeunit "HR Keeper";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, false);
        BindSubscription(Keep);
        Host.OpenView();
        Keep.GetCard(HeldCardVar);
        UnbindSubscription(Keep);
        Keep.Forget();
        if not TryCloseCard(Host) then begin
            Subs.Add('close.err=' + GetLastErrorText());
            ClearLastError();
        end;
        Subs.Add('T:end');
        Subs.Save('S2_Card_var_close');
    end;

    [Test]
    procedure B_S2_Card_var_close()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S2_Card_var_close'));
        Observer.Observe('a.end', Subs.TakeEnd('S2_Card_var_close'));
        if TryVarCard(HeldCardVar, 1) then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;close.err=The TestPage is not open.;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S2_Card_keeper_open()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, false);
        BindSubscription(KeeperVar);
        Host.OpenView();
        UnbindSubscription(KeeperVar);
        Subs.Add('T:end');
        Subs.Save('S2_Card_keeper_open');
    end;

    [Test]
    procedure B_S2_Card_keeper_open()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S2_Card_keeper_open'));
        Observer.Observe('a.end', Subs.TakeEnd('S2_Card_keeper_open'));
        if KeeperVar.TryCardOp(1) then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S2_Card_keeper_close()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, false);
        BindSubscription(KeeperVar);
        Host.OpenView();
        UnbindSubscription(KeeperVar);
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S2_Card_keeper_close');
    end;

    [Test]
    procedure B_S2_Card_keeper_close()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S2_Card_keeper_close'));
        Observer.Observe('a.end', Subs.TakeEnd('S2_Card_keeper_close'));
        if KeeperVar.TryCardOp(1) then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S2_Doc_var_open()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
        Keep: Codeunit "HR Keeper";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, false);
        BindSubscription(Keep);
        Host.OpenView();
        Keep.GetDoc(HeldDocVar);
        UnbindSubscription(Keep);
        Keep.Forget();
        Subs.Add('T:end');
        Subs.Save('S2_Doc_var_open');
    end;

    [Test]
    procedure B_S2_Doc_var_open()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S2_Doc_var_open'));
        Observer.Observe('a.end', Subs.TakeEnd('S2_Doc_var_open'));
        if TryVarDoc(HeldDocVar, 1) then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);d.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S2_Doc_var_close()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
        Keep: Codeunit "HR Keeper";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, false);
        BindSubscription(Keep);
        Host.OpenView();
        Keep.GetDoc(HeldDocVar);
        UnbindSubscription(Keep);
        Keep.Forget();
        if not TryCloseDoc(Host) then begin
            Subs.Add('close.err=' + GetLastErrorText());
            ClearLastError();
        end;
        Subs.Add('T:end');
        Subs.Save('S2_Doc_var_close');
    end;

    [Test]
    procedure B_S2_Doc_var_close()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S2_Doc_var_close'));
        Observer.Observe('a.end', Subs.TakeEnd('S2_Doc_var_close'));
        if TryVarDoc(HeldDocVar, 1) then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);d.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;close.err=The TestPage is not open.;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S2_Doc_keeper_open()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, false);
        BindSubscription(KeeperVar);
        Host.OpenView();
        UnbindSubscription(KeeperVar);
        Subs.Add('T:end');
        Subs.Save('S2_Doc_keeper_open');
    end;

    [Test]
    procedure B_S2_Doc_keeper_open()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S2_Doc_keeper_open'));
        Observer.Observe('a.end', Subs.TakeEnd('S2_Doc_keeper_open'));
        if KeeperVar.TryDocOp(1) then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S2_Doc_keeper_close()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, false);
        BindSubscription(KeeperVar);
        Host.OpenView();
        UnbindSubscription(KeeperVar);
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S2_Doc_keeper_close');
    end;

    [Test]
    procedure B_S2_Doc_keeper_close()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S2_Doc_keeper_close'));
        Observer.Observe('a.end', Subs.TakeEnd('S2_Doc_keeper_close'));
        if KeeperVar.TryDocOp(1) then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);d.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S3_Card_QcFalse()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 1, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S3_Card_QcFalse');
    end;

    [Test]
    procedure B_S3_Card_QcFalse()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S3_Card_QcFalse'));
        Observer.Observe('a.end', Subs.TakeEnd('S3_Card_QcFalse'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=false;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S3_Card_EvAllowFalse()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 1, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S3_Card_EvAllowFalse');
    end;

    [Test]
    procedure B_S3_Card_EvAllowFalse()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S3_Card_EvAllowFalse'));
        Observer.Observe('a.end', Subs.TakeEnd('S3_Card_EvAllowFalse'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S3_Doc_QcFalse()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 1, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S3_Doc_QcFalse');
    end;

    [Test]
    procedure B_S3_Doc_QcFalse()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S3_Doc_QcFalse'));
        Observer.Observe('a.end', Subs.TakeEnd('S3_Doc_QcFalse'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=false;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S3_Doc_EvAllowFalse()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 1, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S3_Doc_EvAllowFalse');
    end;

    [Test]
    procedure B_S3_Doc_EvAllowFalse()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S3_Doc_EvAllowFalse'));
        Observer.Observe('a.end', Subs.TakeEnd('S3_Doc_EvAllowFalse'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S5_Bare0()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Bare0";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(3, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S5_Bare0');
    end;

    [Test]
    procedure B_S5_Bare0()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S5_Bare0'));
        Observer.Observe('a.end', Subs.TakeEnd('S5_Bare0'));
        Subs.SetOp(3, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'b0.open;sub.hold;e.open;sub.open;p.open;b0.getrec(H1);sub.hold;b0.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'sub.qclose(allow=Yes);p.close;sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'b0.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S5_Bare1()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Bare1";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(4, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S5_Bare1');
    end;

    [Test]
    procedure B_S5_Bare1()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S5_Bare1'));
        Observer.Observe('a.end', Subs.TakeEnd('S5_Bare1'));
        Subs.SetOp(4, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'b1.open;sub.hold;sub.open;p.open;b1.getrec(H1);sub.hold;b1.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'sub.qclose(allow=Yes);p.close;e.close;sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'b1.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S5_Bare2()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Bare2";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(5, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S5_Bare2');
    end;

    [Test]
    procedure B_S5_Bare2()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S5_Bare2'));
        Observer.Observe('a.end', Subs.TakeEnd('S5_Bare2'));
        Subs.SetOp(5, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'b2.open;sub.hold;sub.open;p.open;b2.getrec(H1);sub.hold;b2.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'e.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'b2.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S5_Bare2Veto()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Bare2";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(5, 1, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S5_Bare2Veto');
    end;

    [Test]
    procedure B_S5_Bare2Veto()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S5_Bare2Veto'));
        Observer.Observe('a.end', Subs.TakeEnd('S5_Bare2Veto'));
        Subs.SetOp(5, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'b2.open;sub.hold;sub.open;p.open;b2.getrec(H1);sub.hold;b2.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'e.qc(OK);qc=false;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'b2.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S5_Bare3()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Bare3";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(6, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S5_Bare3');
    end;

    [Test]
    procedure B_S5_Bare3()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S5_Bare3'));
        Observer.Observe('a.end', Subs.TakeEnd('S5_Bare3'));
        Subs.SetOp(6, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'b3.open;sub.hold;sub.open;p.open;b3.getrec(H1);sub.hold;b3.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'e.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;e.close;sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'b3.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S5_Bare3Veto()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Bare3";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(6, 1, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S5_Bare3Veto');
    end;

    [Test]
    procedure B_S5_Bare3Veto()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S5_Bare3Veto'));
        Observer.Observe('a.end', Subs.TakeEnd('S5_Bare3Veto'));
        Subs.SetOp(6, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'b3.open;sub.hold;sub.open;p.open;b3.getrec(H1);sub.hold;b3.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'e.qc(OK);qc=false;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'b3.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S5_CardX()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR CardX";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(7, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S5_CardX');
    end;

    [Test]
    procedure B_S5_CardX()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S5_CardX'));
        Observer.Observe('a.end', Subs.TakeEnd('S5_CardX'));
        Subs.SetOp(7, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'x.open;sub.hold;sub.open;p.open;x.getrec(H1);sub.hold;x.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'x.qc(OK);qc=true;e.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;x.close(H1,1);e.close;sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'x.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S5_CardXVeto()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR CardX";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(7, 1, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S5_CardXVeto');
    end;

    [Test]
    procedure B_S5_CardXVeto()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S5_CardXVeto'));
        Observer.Observe('a.end', Subs.TakeEnd('S5_CardXVeto'));
        Subs.SetOp(7, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'x.open;sub.hold;sub.open;p.open;x.getrec(H1);sub.hold;x.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'x.qc(OK);qc=false;e.qc(OK);qc=false;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'x.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Card_empty_Upd0()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenEdit();
        Subs.Add('T:end');
        Subs.Save('S7_Card_empty_Upd0');
    end;

    [Test]
    procedure B_S7_Card_empty_Upd0()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Card_empty_Upd0'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Card_empty_Upd0'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.curr(,0);p.curr(,0);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(,0);sub.close;');
        Observer.Expect('b.op', 'ok:');
        Observer.Expect('b.log', 'c.partop(1);p.op1(,0);p.done1(,0);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Card_empty_Save()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenEdit();
        Subs.Add('T:end');
        Subs.Save('S7_Card_empty_Save');
    end;

    [Test]
    procedure B_S7_Card_empty_Save()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Card_empty_Save'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Card_empty_Save'));
        Subs.SetOp(1, 1, 4);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.curr(,0);p.curr(,0);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(,0);sub.close;');
        Observer.Expect('b.op', 'ok:');
        Observer.Expect('b.log', 'c.partop(4);p.op4(,0);p.done4(,0);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Card_new_Upd0()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenNew();
        Subs.Add('T:end');
        Subs.Save('S7_Card_new_Upd0');
    end;

    [Test]
    procedure B_S7_Card_new_Upd0()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Card_new_Upd0'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Card_new_Upd0'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.curr(,0);p.curr(,0);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(,0);sub.close;');
        Observer.Expect('b.op', 'ok:');
        Observer.Expect('b.log', 'c.partop(1);p.op1(,0);p.done1(,0);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Card_new_Save()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenNew();
        Subs.Add('T:end');
        Subs.Save('S7_Card_new_Save');
    end;

    [Test]
    procedure B_S7_Card_new_Save()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Card_new_Save'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Card_new_Save'));
        Subs.SetOp(1, 1, 4);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.curr(,0);p.curr(,0);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(,0);sub.close;');
        Observer.Expect('b.op', 'ok:');
        Observer.Expect('b.log', 'c.partop(4);p.op4(,0);p.done4(,0);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Card_newkey_Upd0()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenNew();
        Host."No.".SetValue('N1');
        Host.Qty.SetValue(3);
        Subs.Add('T:end');
        Subs.Save('S7_Card_newkey_Upd0');
    end;

    [Test]
    procedure B_S7_Card_newkey_Upd0()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Card_newkey_Upd0'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Card_newkey_Upd0'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.curr(,0);p.curr(,0);p.curr(,0);p.curr(N1,0);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(N1,3);sub.close;');
        Observer.Expect('b.op', 'ok:N1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(N1,0);p.done1(N1,0);');
        Observer.Expect('b.rows', 'H1=1;N1=3;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Card_newkey_Save()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenNew();
        Host."No.".SetValue('N1');
        Host.Qty.SetValue(3);
        Subs.Add('T:end');
        Subs.Save('S7_Card_newkey_Save');
    end;

    [Test]
    procedure B_S7_Card_newkey_Save()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Card_newkey_Save'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Card_newkey_Save'));
        Subs.SetOp(1, 1, 4);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.curr(,0);p.curr(,0);p.curr(,0);p.curr(N1,0);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(N1,3);sub.close;');
        Observer.Expect('b.op', 'ok:N1');
        Observer.Expect('b.log', 'c.partop(4);p.op4(N1,0);p.done4(N1,0);');
        Observer.Expect('b.rows', 'H1=1;N1=3;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Card_edit_Upd0()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenEdit();
        Host.Qty.SetValue(7);
        Subs.Add('T:end');
        Subs.Save('S7_Card_edit_Upd0');
    end;

    [Test]
    procedure B_S7_Card_edit_Upd0()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Card_edit_Upd0'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Card_edit_Upd0'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,7);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=7;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Card_edit_Save()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenEdit();
        Host.Qty.SetValue(7);
        Subs.Add('T:end');
        Subs.Save('S7_Card_edit_Save');
    end;

    [Test]
    procedure B_S7_Card_edit_Save()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Card_edit_Save'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Card_edit_Save'));
        Subs.SetOp(1, 1, 4);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,7);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(4);p.op4(H1,1);p.done4(H1,1);');
        Observer.Expect('b.rows', 'H1=7;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Card_del_Upd0()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenEdit();
        Doc.Get('H1');
        Doc.Delete();
        Subs.Add('T:end');
        Subs.Save('S7_Card_del_Upd0');
    end;

    [Test]
    procedure B_S7_Card_del_Upd0()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Card_del_Upd0'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Card_del_Upd0'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Card_del_Save()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenEdit();
        Doc.Get('H1');
        Doc.Delete();
        Subs.Add('T:end');
        Subs.Save('S7_Card_del_Save');
    end;

    [Test]
    procedure B_S7_Card_del_Save()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Card_del_Save'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Card_del_Save'));
        Subs.SetOp(1, 1, 4);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(4);p.op4(H1,1);p.done4(H1,1);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Doc_empty_Upd0()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenEdit();
        Subs.Add('T:end');
        Subs.Save('S7_Doc_empty_Upd0');
    end;

    [Test]
    procedure B_S7_Doc_empty_Upd0()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Doc_empty_Upd0'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Doc_empty_Upd0'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.curr(,0);p.curr(,0);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(,0);sub.close;');
        Observer.Expect('b.op', 'ok:');
        Observer.Expect('b.log', 'd.partop(1);p.op1(,0);p.done1(,0);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Doc_empty_Save()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenEdit();
        Subs.Add('T:end');
        Subs.Save('S7_Doc_empty_Save');
    end;

    [Test]
    procedure B_S7_Doc_empty_Save()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Doc_empty_Save'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Doc_empty_Save'));
        Subs.SetOp(2, 1, 4);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.curr(,0);p.curr(,0);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(,0);sub.close;');
        Observer.Expect('b.op', 'ok:');
        Observer.Expect('b.log', 'd.partop(4);p.op4(,0);p.done4(,0);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Doc_new_Upd0()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenNew();
        Subs.Add('T:end');
        Subs.Save('S7_Doc_new_Upd0');
    end;

    [Test]
    procedure B_S7_Doc_new_Upd0()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Doc_new_Upd0'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Doc_new_Upd0'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.curr(,0);p.curr(,0);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(,0);sub.close;');
        Observer.Expect('b.op', 'ok:');
        Observer.Expect('b.log', 'd.partop(1);p.op1(,0);p.done1(,0);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Doc_new_Save()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenNew();
        Subs.Add('T:end');
        Subs.Save('S7_Doc_new_Save');
    end;

    [Test]
    procedure B_S7_Doc_new_Save()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Doc_new_Save'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Doc_new_Save'));
        Subs.SetOp(2, 1, 4);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.curr(,0);p.curr(,0);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(,0);sub.close;');
        Observer.Expect('b.op', 'ok:');
        Observer.Expect('b.log', 'd.partop(4);p.op4(,0);p.done4(,0);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Doc_newkey_Upd0()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenNew();
        Host."No.".SetValue('N1');
        Host.Qty.SetValue(3);
        Subs.Add('T:end');
        Subs.Save('S7_Doc_newkey_Upd0');
    end;

    [Test]
    procedure B_S7_Doc_newkey_Upd0()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Doc_newkey_Upd0'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Doc_newkey_Upd0'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.curr(,0);p.curr(,0);p.curr(,0);p.curr(N1,0);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(N1,3);sub.close;');
        Observer.Expect('b.op', 'ok:N1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(N1,0);p.done1(N1,0);');
        Observer.Expect('b.rows', 'H1=1;N1=3;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Doc_newkey_Save()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenNew();
        Host."No.".SetValue('N1');
        Host.Qty.SetValue(3);
        Subs.Add('T:end');
        Subs.Save('S7_Doc_newkey_Save');
    end;

    [Test]
    procedure B_S7_Doc_newkey_Save()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Doc_newkey_Save'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Doc_newkey_Save'));
        Subs.SetOp(2, 1, 4);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.curr(,0);p.curr(,0);p.curr(,0);p.curr(N1,0);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(N1,3);sub.close;');
        Observer.Expect('b.op', 'ok:N1');
        Observer.Expect('b.log', 'd.partop(4);p.op4(N1,0);p.done4(N1,0);');
        Observer.Expect('b.rows', 'H1=1;N1=3;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Doc_edit_Upd0()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenEdit();
        Host.Qty.SetValue(7);
        Subs.Add('T:end');
        Subs.Save('S7_Doc_edit_Upd0');
    end;

    [Test]
    procedure B_S7_Doc_edit_Upd0()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Doc_edit_Upd0'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Doc_edit_Upd0'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,7);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=7;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Doc_edit_Save()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenEdit();
        Host.Qty.SetValue(7);
        Subs.Add('T:end');
        Subs.Save('S7_Doc_edit_Save');
    end;

    [Test]
    procedure B_S7_Doc_edit_Save()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Doc_edit_Save'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Doc_edit_Save'));
        Subs.SetOp(2, 1, 4);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,7);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(4);p.op4(H1,1);p.done4(H1,1);');
        Observer.Expect('b.rows', 'H1=7;');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Doc_del_Upd0()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenEdit();
        Doc.Get('H1');
        Doc.Delete();
        Subs.Add('T:end');
        Subs.Save('S7_Doc_del_Upd0');
    end;

    [Test]
    procedure B_S7_Doc_del_Upd0()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Doc_del_Upd0'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Doc_del_Upd0'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

    [Test]
    procedure A_S7_Doc_del_Save()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenEdit();
        Doc.Get('H1');
        Doc.Delete();
        Subs.Add('T:end');
        Subs.Save('S7_Doc_del_Save');
    end;

    [Test]
    procedure B_S7_Doc_del_Save()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S7_Doc_del_Save'));
        Observer.Observe('a.end', Subs.TakeEnd('S7_Doc_del_Save'));
        Subs.SetOp(2, 1, 4);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(4);p.op4(H1,1);p.done4(H1,1);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

    [Test]
    procedure A_S9_PO_open()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "Purchase Order";
    begin
        MsData(false);
        Subs.Setup(8, 0, 0, 1, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HRPO1');
        Subs.Add('T:end');
        Subs.Save('S9_PO_open');
    end;

    [Test]
    procedure B_S9_PO_open()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S9_PO_open'));
        Observer.Observe('a.end', Subs.TakeEnd('S9_PO_open'));
        Subs.SetOp(8, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'sub.open;p.open;sub.hold;p.curr(106001);sub.hold;p.curr(HRPO1);T:end;');
        Observer.Expect('a.end', 'sub.qclose(allow=Yes);p.close;sub.close;');
        Observer.Expect('b.op', 'ok:HRPO1');
        Observer.Expect('b.log', 'po.partop(1);p.op1(HRPO1);p.done1(HRPO1);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

    [Test]
    procedure A_S9_PO_close()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "Purchase Order";
    begin
        MsData(false);
        Subs.Setup(8, 0, 0, 1, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HRPO1');
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S9_PO_close');
    end;

    [Test]
    procedure B_S9_PO_close()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S9_PO_close'));
        Observer.Observe('a.end', Subs.TakeEnd('S9_PO_close'));
        Subs.SetOp(8, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'sub.open;p.open;sub.hold;p.curr(106001);sub.hold;p.curr(HRPO1);sub.qclose(allow=Yes);p.close;sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:HRPO1');
        Observer.Expect('b.log', 'po.partop(1);p.op1(HRPO1);p.done1(HRPO1);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

    [Test]
    procedure A_S9_SO_open()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "Sales Order";
    begin
        MsData(false);
        Subs.Setup(9, 0, 0, 1, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HRSO1');
        Subs.Add('T:end');
        Subs.Save('S9_SO_open');
    end;

    [Test]
    procedure B_S9_SO_open()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S9_SO_open'));
        Observer.Observe('a.end', Subs.TakeEnd('S9_SO_open'));
        Subs.SetOp(9, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'sub.open;p.open;sub.hold;p.curr(101001);sub.hold;p.curr(HRSO1);T:end;');
        Observer.Expect('a.end', 'sub.qclose(allow=Yes);p.close;sub.close;');
        Observer.Expect('b.op', 'ok:HRSO1');
        Observer.Expect('b.log', 'so.partop(1);p.op1(HRSO1);p.done1(HRSO1);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

    [Test]
    procedure A_S9_SO_close()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "Sales Order";
    begin
        MsData(false);
        Subs.Setup(9, 0, 0, 1, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HRSO1');
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S9_SO_close');
    end;

    [Test]
    procedure B_S9_SO_close()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S9_SO_close'));
        Observer.Observe('a.end', Subs.TakeEnd('S9_SO_close'));
        Subs.SetOp(9, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'sub.open;p.open;sub.hold;p.curr(101001);sub.hold;p.curr(HRSO1);sub.qclose(allow=Yes);p.close;sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:HRSO1');
        Observer.Expect('b.log', 'so.partop(1);p.op1(HRSO1);p.done1(HRSO1);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

    [Test]
    procedure A_S9_PI_open()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "Purchase Invoice";
    begin
        MsData(false);
        Subs.Setup(10, 0, 0, 1, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HRPI1');
        Subs.Add('T:end');
        Subs.Save('S9_PI_open');
    end;

    [Test]
    procedure B_S9_PI_open()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S9_PI_open'));
        Observer.Observe('a.end', Subs.TakeEnd('S9_PI_open'));
        Subs.SetOp(10, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'sub.open;p.open;sub.hold;p.curr(107209);sub.hold;p.curr(HRPI1);T:end;');
        Observer.Expect('a.end', 'sub.qclose(allow=Yes);p.close;sub.close;');
        Observer.Expect('b.op', 'ok:HRPI1');
        Observer.Expect('b.log', 'pi.partop(1);p.op1(HRPI1);p.done1(HRPI1);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

    [Test]
    procedure A_S9_PI_close()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "Purchase Invoice";
    begin
        MsData(false);
        Subs.Setup(10, 0, 0, 1, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HRPI1');
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S9_PI_close');
    end;

    [Test]
    procedure B_S9_PI_close()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S9_PI_close'));
        Observer.Observe('a.end', Subs.TakeEnd('S9_PI_close'));
        Subs.SetOp(10, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'sub.open;p.open;sub.hold;p.curr(107209);sub.hold;p.curr(HRPI1);sub.qclose(allow=Yes);p.close;sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:HRPI1');
        Observer.Expect('b.log', 'pi.partop(1);p.op1(HRPI1);p.done1(HRPI1);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

    [Test]
    procedure A_S9_SI_open()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "Sales Invoice";
    begin
        MsData(false);
        Subs.Setup(11, 0, 0, 1, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HRSI1');
        Subs.Add('T:end');
        Subs.Save('S9_SI_open');
    end;

    [Test]
    procedure B_S9_SI_open()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S9_SI_open'));
        Observer.Observe('a.end', Subs.TakeEnd('S9_SI_open'));
        Subs.SetOp(11, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'sub.open;p.open;sub.hold;p.curr(102199);sub.hold;p.curr(HRSI1);T:end;');
        Observer.Expect('a.end', 'sub.qclose(allow=Yes);p.close;sub.close;');
        Observer.Expect('b.op', 'ok:HRSI1');
        Observer.Expect('b.log', 'si.partop(1);p.op1(HRSI1);p.done1(HRSI1);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

    [Test]
    procedure A_S9_SI_close()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "Sales Invoice";
    begin
        MsData(false);
        Subs.Setup(11, 0, 0, 1, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HRSI1');
        Host.Close();
        Subs.Add('T:end');
        Subs.Save('S9_SI_close');
    end;

    [Test]
    procedure B_S9_SI_close()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S9_SI_close'));
        Observer.Observe('a.end', Subs.TakeEnd('S9_SI_close'));
        Subs.SetOp(11, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'sub.open;p.open;sub.hold;p.curr(102199);sub.hold;p.curr(HRSI1);sub.qclose(allow=Yes);p.close;sub.close;T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:HRSI1');
        Observer.Expect('b.log', 'si.partop(1);p.op1(HRSI1);p.done1(HRSI1);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

}

codeunit 64024 "HR Held Host Sa"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_S6_Card_Disabled()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S6_Card_Disabled');
    end;

    [Test]
    procedure A_S6_Doc_Disabled()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S6_Doc_Disabled');
    end;

}

codeunit 64025 "HR Held Host Sb"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_S6_Card_Codeunit()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 0, 2, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S6_Card_Codeunit');
    end;

    [Test]
    procedure A_S6_Doc_Codeunit()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 0, 2, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('S6_Doc_Codeunit');
    end;

}

codeunit 64026 "HR Held Host Sz"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";

    [Test]
    procedure Z00_Flush()
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.TailLast();
    end;

    [Test]
    procedure Z_S6_Card_Disabled()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S6_Card_Disabled'));
        Observer.Observe('a.end', Subs.TakeEnd('S6_Card_Disabled'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Verify();
    end;

    [Test]
    procedure Z_S6_Card_Codeunit()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S6_Card_Codeunit'));
        Observer.Observe('a.end', Subs.TakeEnd('S6_Card_Codeunit'));
        Subs.SetOp(1, 2, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Verify();
    end;

    [Test]
    procedure Z_S6_Doc_Disabled()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S6_Doc_Disabled'));
        Observer.Observe('a.end', Subs.TakeEnd('S6_Doc_Disabled'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Verify();
    end;

    [Test]
    procedure Z_S6_Doc_Codeunit()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('S6_Doc_Codeunit'));
        Observer.Observe('a.end', Subs.TakeEnd('S6_Doc_Codeunit'));
        Subs.SetOp(2, 2, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);p.close;d.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Verify();
    end;

}

codeunit 64027 "HR Own 01"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_Card_EvErrVeto()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 1, 2, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Card_EvErrVeto');
    end;

    [Test]
    procedure B_R_Card_EvErrVeto()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Card_EvErrVeto'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Card_EvErrVeto'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=false;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64028 "HR Own 02"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_Card_EvErrNoVeto()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 2, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Card_EvErrNoVeto');
    end;

    [Test]
    procedure B_R_Card_EvErrNoVeto()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Card_EvErrNoVeto'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Card_EvErrNoVeto'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64029 "HR Own 03"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_Card_QcErr()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 3, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Card_QcErr');
    end;

    [Test]
    procedure B_R_Card_QcErr()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Card_QcErr'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Card_QcErr'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64030 "HR Own 04"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_Card_QcConfirmNone()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 2, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Card_QcConfirmNone');
    end;

    [Test]
    procedure B_R_Card_QcConfirmNone()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Card_QcConfirmNone'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Card_QcConfirmNone'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64031 "HR Own 05"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_Card_EvConfirmNoneNoVeto()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 3, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Card_EvConfirmNoneNoVeto');
    end;

    [Test]
    procedure B_R_Card_EvConfirmNoneNoVeto()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Card_EvConfirmNoneNoVeto'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Card_EvConfirmNoneNoVeto'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64032 "HR Own 06"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_Card_EvConfirmNoneVeto()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 1, 3, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Card_EvConfirmNoneVeto');
    end;

    [Test]
    procedure B_R_Card_EvConfirmNoneVeto()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Card_EvConfirmNoneVeto'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Card_EvConfirmNoneVeto'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=false;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64033 "HR Own 07"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_Doc_EvErrVeto()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 1, 2, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Doc_EvErrVeto');
    end;

    [Test]
    procedure B_R_Doc_EvErrVeto()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Doc_EvErrVeto'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Doc_EvErrVeto'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=false;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64034 "HR Own 08"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_Doc_EvErrNoVeto()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 2, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Doc_EvErrNoVeto');
    end;

    [Test]
    procedure B_R_Doc_EvErrNoVeto()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Doc_EvErrNoVeto'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Doc_EvErrNoVeto'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64035 "HR Own 09"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_Doc_QcErr()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 3, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Doc_QcErr');
    end;

    [Test]
    procedure B_R_Doc_QcErr()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Doc_QcErr'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Doc_QcErr'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64036 "HR Own 10"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_Doc_QcConfirmNone()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 2, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Doc_QcConfirmNone');
    end;

    [Test]
    procedure B_R_Doc_QcConfirmNone()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Doc_QcConfirmNone'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Doc_QcConfirmNone'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64037 "HR Own 11"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_Doc_EvConfirmNoneNoVeto()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 0, 3, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Doc_EvConfirmNoneNoVeto');
    end;

    [Test]
    procedure B_R_Doc_EvConfirmNoneNoVeto()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Doc_EvConfirmNoneNoVeto'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Doc_EvConfirmNoneNoVeto'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=true;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64038 "HR Own 12"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_Doc_EvConfirmNoneVeto()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 1, 3, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Doc_EvConfirmNoneVeto');
    end;

    [Test]
    procedure B_R_Doc_EvConfirmNoneVeto()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Doc_EvConfirmNoneVeto'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Doc_EvConfirmNoneVeto'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);qc=false;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64039 "HR Own 13"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    [HandlerFunctions('CNo')]
    procedure A_R_Card_QcConfirmNo()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 2, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Card_QcConfirmNo');
    end;

    [Test]
    procedure B_R_Card_QcConfirmNo()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Card_QcConfirmNo'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Card_QcConfirmNo'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);handler.confirm(qc confirm?)=No;qc.confirm=No;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64040 "HR Own 14"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    [HandlerFunctions('CYes')]
    procedure A_R_Card_QcConfirmYes()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 2, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Card_QcConfirmYes');
    end;

    [Test]
    procedure B_R_Card_QcConfirmYes()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Card_QcConfirmYes'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Card_QcConfirmYes'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);handler.confirm(qc confirm?)=Yes;qc.confirm=Yes;sub.qclose(allow=Yes);p.close;c.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64041 "HR Own 15"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    [HandlerFunctions('CNo')]
    procedure A_R_Doc_QcConfirmNo()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Doc Host";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(2, 2, 0, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Doc_QcConfirmNo');
    end;

    [Test]
    procedure B_R_Doc_QcConfirmNo()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Doc_QcConfirmNo'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Doc_QcConfirmNo'));
        Subs.SetOp(2, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'd.open;sub.hold;sub.open;p.open;d.getrec(H1);sub.hold;d.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'd.qc(OK);handler.confirm(qc confirm?)=No;qc.confirm=No;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'd.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64042 "HR Own 16"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    [HandlerFunctions('CYes')]
    procedure A_R_Card_EvConfirmNoVetoYes()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "HR Card";
    begin
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Name := 'one';
        Doc.Qty := 1;
        Doc.Insert();
        Subs.Setup(1, 0, 3, 1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save('R_Card_EvConfirmNoVetoYes');
    end;

    [Test]
    procedure B_R_Card_EvConfirmNoVetoYes()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_Card_EvConfirmNoVetoYes'));
        Observer.Observe('a.end', Subs.TakeEnd('R_Card_EvConfirmNoVetoYes'));
        Subs.SetOp(1, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'c.open;sub.hold;sub.open;p.open;c.getrec(H1);sub.hold;c.curr(H1,1);p.curr(H1,1);T:end;');
        Observer.Expect('a.end', 'c.qc(OK);qc=true;sub.qclose(allow=Yes);handler.confirm(ev confirm?)=Yes;ev.confirm=Yes;p.close;c.close(H1,1);sub.close;');
        Observer.Expect('b.op', 'ok:H1');
        Observer.Expect('b.log', 'c.partop(1);p.op1(H1,1);p.done1(H1,1);');
        Observer.Expect('b.rows', 'H1=1;');
        Observer.Verify();
    end;

}

codeunit 64043 "HR Own 17"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_PO_LinesNone()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "Purchase Order";
    begin
        MsData(true);
        Subs.Setup(8, 0, 0, 1, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HRPO2');
        Subs.Add('T:end');
        Subs.Save('R_PO_LinesNone');
    end;

    [Test]
    procedure B_R_PO_LinesNone()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_PO_LinesNone'));
        Observer.Observe('a.end', Subs.TakeEnd('R_PO_LinesNone'));
        Subs.SetOp(8, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'sub.open;p.open;sub.hold;p.curr(106001);sub.hold;p.curr(HRPO2);T:end;');
        Observer.Expect('a.end', 'sub.qclose(allow=Yes);p.close;sub.close;');
        Observer.Expect('b.op', 'ok:HRPO2');
        Observer.Expect('b.log', 'po.partop(1);p.op1(HRPO2);p.done1(HRPO2);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

}

codeunit 64044 "HR Own 18"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_SO_LinesNone()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "Sales Order";
    begin
        MsData(true);
        Subs.Setup(9, 0, 0, 1, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HRSO2');
        Subs.Add('T:end');
        Subs.Save('R_SO_LinesNone');
    end;

    [Test]
    procedure B_R_SO_LinesNone()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_SO_LinesNone'));
        Observer.Observe('a.end', Subs.TakeEnd('R_SO_LinesNone'));
        Subs.SetOp(9, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'sub.open;p.open;sub.hold;p.curr(101001);sub.hold;p.curr(HRSO2);T:end;');
        Observer.Expect('a.end', 'sub.qclose(allow=Yes);p.close;sub.close;');
        Observer.Expect('b.op', 'ok:HRSO2');
        Observer.Expect('b.log', 'so.partop(1);p.op1(HRSO2);p.done1(HRSO2);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

}

codeunit 64045 "HR Own 19"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_PI_LinesNone()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "Purchase Invoice";
    begin
        MsData(true);
        Subs.Setup(10, 0, 0, 1, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HRPI2');
        Subs.Add('T:end');
        Subs.Save('R_PI_LinesNone');
    end;

    [Test]
    procedure B_R_PI_LinesNone()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_PI_LinesNone'));
        Observer.Observe('a.end', Subs.TakeEnd('R_PI_LinesNone'));
        Subs.SetOp(10, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'sub.open;p.open;sub.hold;p.curr(107209);sub.hold;p.curr(HRPI2);T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:HRPI2');
        Observer.Expect('b.log', 'pi.partop(1);p.op1(HRPI2);p.done1(HRPI2);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

}

codeunit 64046 "HR Own 20"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    procedure A_R_SI_LinesNone()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "Sales Invoice";
    begin
        MsData(true);
        Subs.Setup(11, 0, 0, 1, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HRSI2');
        Subs.Add('T:end');
        Subs.Save('R_SI_LinesNone');
    end;

    [Test]
    procedure B_R_SI_LinesNone()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_SI_LinesNone'));
        Observer.Observe('a.end', Subs.TakeEnd('R_SI_LinesNone'));
        Subs.SetOp(11, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'sub.open;p.open;sub.hold;p.curr(102199);sub.hold;p.curr(HRSI2);T:end;');
        Observer.Expect('a.end', '');
        Observer.Expect('b.op', 'ok:HRSI2');
        Observer.Expect('b.log', 'si.partop(1);p.op1(HRSI2);p.done1(HRSI2);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

}

codeunit 64047 "HR Own 21"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    [HandlerFunctions('CNo')]
    procedure A_R_PI_LinesNo()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "Purchase Invoice";
    begin
        MsData(true);
        Subs.Setup(10, 0, 0, 1, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HRPI2');
        Subs.Add('T:end');
        Subs.Save('R_PI_LinesNo');
    end;

    [Test]
    procedure B_R_PI_LinesNo()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_PI_LinesNo'));
        Observer.Observe('a.end', Subs.TakeEnd('R_PI_LinesNo'));
        Subs.SetOp(10, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'sub.open;p.open;sub.hold;p.curr(107209);sub.hold;p.curr(HRPI2);T:end;');
        Observer.Expect('a.end', 'handler.confirm(The document has been saved but is not yet posted.\\Are you sure you want to exit?)=No;sub.qclose(allow=Yes);');
        Observer.Expect('b.op', 'ok:HRPI2');
        Observer.Expect('b.log', 'pi.partop(1);p.op1(HRPI2);p.done1(HRPI2);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

}

codeunit 64048 "HR Own 22"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";
        KeeperVar: Codeunit "HR Keeper";
        HeldCardVar: Page "HR Card";
        HeldDocVar: Page "HR Doc Host";

    [TryFunction]
    local procedure TryVarCard(var P: Page "HR Card"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryVarDoc(var P: Page "HR Doc Host"; Which: Integer)
    begin
        P.PartOp(Which);
    end;

    [TryFunction]
    local procedure TryCloseCard(var Host: TestPage "HR Card")
    begin
        Host.Close();
    end;

    [TryFunction]
    local procedure TryCloseDoc(var Host: TestPage "HR Doc Host")
    begin
        Host.Close();
    end;

    local procedure Rows(): Text
    var
        Doc: Record "HR Doc";
        R: Text;
    begin
        if Doc.FindSet() then
            repeat
                R += Doc."No." + '=' + Format(Doc.Qty) + ';';
            until Doc.Next() = 0;
        if R = '' then
            R := '<no rows>';
        exit(R);
    end;

    local procedure MsData(WithLines: Boolean)
    var
        PH: Record "Purchase Header";
        SH: Record "Sales Header";
        PL: Record "Purchase Line";
        SL: Record "Sales Line";
    begin
        PH.SetFilter("No.", 'HR*');
        PH.DeleteAll();
        SH.SetFilter("No.", 'HR*');
        SH.DeleteAll();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO1';
        PH.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI1';
        PH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO1';
        SH.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI1';
        SH.Insert();
        if not WithLines then
            exit;
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'HRPO2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Order;
        PL."Document No." := 'HRPO2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Invoice;
        PH."No." := 'HRPI2';
        PH.Insert();
        PL.Init();
        PL."Document Type" := PL."Document Type"::Invoice;
        PL."Document No." := 'HRPI2';
        PL."Line No." := 10000;
        PL.Type := PL.Type::Item;
        PL.Quantity := 1;
        PL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'HRSO2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'HRSO2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Invoice;
        SH."No." := 'HRSI2';
        SH.Insert();
        SL.Init();
        SL."Document Type" := SL."Document Type"::Invoice;
        SL."Document No." := 'HRSI2';
        SL."Line No." := 10000;
        SL.Type := SL.Type::Item;
        SL.Quantity := 1;
        SL.Insert();
    end;

    [ConfirmHandler]
    procedure CNo(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=No');
        Reply := false;
    end;

    [ConfirmHandler]
    procedure CYes(Question: Text[1024]; var Reply: Boolean)
    var
        Subs: Codeunit "HR Subs";
    begin
        Subs.Add('handler.confirm(' + Question + ')=Yes');
        Reply := true;
    end;

    [Test]
    [HandlerFunctions('CYes')]
    procedure A_R_PI_LinesYes()
    var
        Subs: Codeunit "HR Subs";
        Doc: Record "HR Doc";
        Host: TestPage "Purchase Invoice";
    begin
        MsData(true);
        Subs.Setup(10, 0, 0, 1, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HRPI2');
        Subs.Add('T:end');
        Subs.Save('R_PI_LinesYes');
    end;

    [Test]
    procedure B_R_PI_LinesYes()
    var
        Subs: Codeunit "HR Subs";
    begin
        Observer.Observe('a.open', Subs.TakeSaved('R_PI_LinesYes'));
        Observer.Observe('a.end', Subs.TakeEnd('R_PI_LinesYes'));
        Subs.SetOp(10, 1, 1);
        if Codeunit.Run(Codeunit::"HR Op Runner") then
            Observer.Observe('b.op', 'ok:' + Subs.GetResult())
        else
            Observer.ObserveError('b.op');
        Observer.Observe('b.log', Subs.TakeLog());
        Observer.Observe('b.rows', Rows());
        Observer.Expect('a.open', 'sub.open;p.open;sub.hold;p.curr(107209);sub.hold;p.curr(HRPI2);T:end;');
        Observer.Expect('a.end', 'handler.confirm(The document has been saved but is not yet posted.\\Are you sure you want to exit?)=Yes;sub.qclose(allow=Yes);p.close;sub.close;');
        Observer.Expect('b.op', 'ok:HRPI2');
        Observer.Expect('b.log', 'pi.partop(1);p.op1(HRPI2);p.done1(HRPI2);');
        Observer.Expect('b.rows', '<no rows>');
        Observer.Verify();
    end;

}

