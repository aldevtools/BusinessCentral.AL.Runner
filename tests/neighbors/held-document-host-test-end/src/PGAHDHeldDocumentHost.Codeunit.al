// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/devenv-events-in-al (IncludeSender)
//   https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/triggers-auto/page/devenv-onqueryclosepage-page-trigger
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); table 64730 "PGA HA Doc" (PGAHAHolder.Codeunit.al); own objects "PGA HD *" (80540-80599)
// Probe (values from the CI runs on BC 27.5, 28.5 and 29.0). Area: a page left open at the end of a test, reached from a later test.
//   Follows PGAHAHolder.Codeunit.al F01-F16 (al-runner issue 6924). There the held host is a Card with a CardPart. Here the held host
//   is a DOCUMENT page (or a List page) that gets its factbox part and a procedure through a PAGE EXTENSION, and the same shape on the
//   base pages Purchase Invoice / Purchase Order and Sales Invoice / Sales Order. A SingleInstance codeunit keeps the page (the
//   `sender` of an IncludeSender event raised in OnAfterGetRecord), sets a flag in the page events OnOpenPageEvent and
//   OnAfterGetCurrRecordEvent and clears it in OnQueryClosePageEvent. The factbox of a second host raises an event from
//   OnAfterGetCurrRecord; the subscriber calls (gated: only while the flag is set) the extension procedure of the held host, which
//   calls RefreshPageData of the held host's part. The tests run in pairs in declaration order in one session: the first test of a
//   pair opens the host with OpenView and leaves it open, saves the log in the SingleInstance codeunit (it asserts nothing by design);
//   the second test reads that log, opens the second host and calls the procedure of the held host again from the test body. Run
//   alone, the second test of a pair fails.
//   Hosts: D1 Document with OnQueryClosePage and OnClosePage, D2 only OnQueryClosePage, D3 only OnClosePage, D4 neither, D5 as D1 with
//   a ListPart, D6 as D4 with a ListPart, L1 a List page as D1, PI Purchase Invoice held / Purchase Order second, SI Sales Invoice
//   held / Sales Order second (header only, no lines). Each as G (gated) and U (ungated).
// Observed: a.open (log of the first test), a.end (what ran between the end of the first test and the start of the second),
//   b.enabled (the flag), b.second (log of opening the second host), b.direct (the direct call from the test body).
// local object: the page triggers, the page extension and the SingleInstance holder are what the probe checks
// BC versions: 27, 28, 29

page 80540 "PGA HD Card Fact"
{
    PageType = CardPart;
    SourceTable = "PGA HA Doc";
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
        Subs: Codeunit "PGA HD Subs";
        MyNo: Integer;
        Refreshes: Integer;

    trigger OnOpenPage()
    begin
        Subs.Add(Me() + '.open');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add(Me() + '.curr(' + Rec."No." + ')');
        OnFactRecord();
    end;

    trigger OnClosePage()
    begin
        Subs.Add(Me() + '.close');
    end;

    procedure RefreshPageData(): Integer
    begin
        Refreshes += 1;
        Subs.Add(Me() + '.refresh(' + Rec."No." + ',n=' + Format(Refreshes) + ')');
        exit(Refreshes);
    end;

    local procedure Me(): Text
    begin
        if MyNo = 0 then
            MyNo := Subs.NextNo();
        exit('f' + Format(MyNo));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnFactRecord()
    begin
    end;
}

page 80541 "PGA HD List Fact"
{
    PageType = ListPart;
    SourceTable = "PGA HA Doc";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    var
        Subs: Codeunit "PGA HD Subs";
        MyNo: Integer;
        Refreshes: Integer;

    trigger OnOpenPage()
    begin
        Subs.Add(Me() + '.open');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add(Me() + '.curr(' + Rec."No." + ')');
        OnFactRecord();
    end;

    trigger OnClosePage()
    begin
        Subs.Add(Me() + '.close');
    end;

    procedure RefreshPageData(): Integer
    begin
        Refreshes += 1;
        Subs.Add(Me() + '.refresh(' + Rec."No." + ',n=' + Format(Refreshes) + ')');
        exit(Refreshes);
    end;

    local procedure Me(): Text
    begin
        if MyNo = 0 then
            MyNo := Subs.NextNo();
        exit('f' + Format(MyNo));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnFactRecord()
    begin
    end;
}

page 80542 "PGA HD PH Fact"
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
        Subs: Codeunit "PGA HD Subs";
        MyNo: Integer;
        Refreshes: Integer;

    trigger OnOpenPage()
    begin
        Subs.Add(Me() + '.open');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add(Me() + '.curr(' + '' + ')');
        OnFactRecord();
    end;

    trigger OnClosePage()
    begin
        Subs.Add(Me() + '.close');
    end;

    procedure RefreshPageData(): Integer
    begin
        Refreshes += 1;
        Subs.Add(Me() + '.refresh(' + '' + ',n=' + Format(Refreshes) + ')');
        exit(Refreshes);
    end;

    local procedure Me(): Text
    begin
        if MyNo = 0 then
            MyNo := Subs.NextNo();
        exit('f' + Format(MyNo));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnFactRecord()
    begin
    end;
}

page 80543 "PGA HD SH Fact"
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
        Subs: Codeunit "PGA HD Subs";
        MyNo: Integer;
        Refreshes: Integer;

    trigger OnOpenPage()
    begin
        Subs.Add(Me() + '.open');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add(Me() + '.curr(' + '' + ')');
        OnFactRecord();
    end;

    trigger OnClosePage()
    begin
        Subs.Add(Me() + '.close');
    end;

    procedure RefreshPageData(): Integer
    begin
        Refreshes += 1;
        Subs.Add(Me() + '.refresh(' + '' + ',n=' + Format(Refreshes) + ')');
        exit(Refreshes);
    end;

    local procedure Me(): Text
    begin
        if MyNo = 0 then
            MyNo := Subs.NextNo();
        exit('f' + Format(MyNo));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnFactRecord()
    begin
    end;
}

page 80544 "PGA HD Doc QC"
{
    PageType = Document;
    SourceTable = "PGA HA Doc";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes) { ApplicationArea = All; }
        }
    }

    var
        Subs: Codeunit "PGA HD Subs";
        MyNo: Integer;

    trigger OnOpenPage()
    begin
        Subs.Add(Me() + '.open');
    end;

    trigger OnAfterGetRecord()
    begin
        Subs.Add(Me() + '.getrec(' + Rec."No." + ')');
        OnHostGotRecord();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add(Me() + '.curr(' + Rec."No." + ')');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Subs.Add(Me() + '.qc(' + Format(CloseAction) + ')');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Subs.Add(Me() + '.close');
    end;

    local procedure Me(): Text
    begin
        if MyNo = 0 then
            MyNo := Subs.NextNo();
        exit('h' + Format(MyNo));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 80545 "PGA HD Doc QC Ext" extends "PGA HD Doc QC"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(Fact; "PGA HD Card Fact")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    procedure UpdFact(): Integer
    begin
        Subs.Add('upd');
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    var
        Subs: Codeunit "PGA HD Subs";
}

page 80546 "PGA HD Doc QC Only"
{
    PageType = Document;
    SourceTable = "PGA HA Doc";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes) { ApplicationArea = All; }
        }
    }

    var
        Subs: Codeunit "PGA HD Subs";
        MyNo: Integer;

    trigger OnOpenPage()
    begin
        Subs.Add(Me() + '.open');
    end;

    trigger OnAfterGetRecord()
    begin
        Subs.Add(Me() + '.getrec(' + Rec."No." + ')');
        OnHostGotRecord();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add(Me() + '.curr(' + Rec."No." + ')');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Subs.Add(Me() + '.qc(' + Format(CloseAction) + ')');
        exit(true);
    end;

    local procedure Me(): Text
    begin
        if MyNo = 0 then
            MyNo := Subs.NextNo();
        exit('h' + Format(MyNo));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 80547 "PGA HD Doc QC Only Ext" extends "PGA HD Doc QC Only"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(Fact; "PGA HD Card Fact")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    procedure UpdFact(): Integer
    begin
        Subs.Add('upd');
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    var
        Subs: Codeunit "PGA HD Subs";
}

page 80548 "PGA HD Doc Close Only"
{
    PageType = Document;
    SourceTable = "PGA HA Doc";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes) { ApplicationArea = All; }
        }
    }

    var
        Subs: Codeunit "PGA HD Subs";
        MyNo: Integer;

    trigger OnOpenPage()
    begin
        Subs.Add(Me() + '.open');
    end;

    trigger OnAfterGetRecord()
    begin
        Subs.Add(Me() + '.getrec(' + Rec."No." + ')');
        OnHostGotRecord();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add(Me() + '.curr(' + Rec."No." + ')');
    end;

    trigger OnClosePage()
    begin
        Subs.Add(Me() + '.close');
    end;

    local procedure Me(): Text
    begin
        if MyNo = 0 then
            MyNo := Subs.NextNo();
        exit('h' + Format(MyNo));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 80549 "PGA HD Doc Close Only Ext" extends "PGA HD Doc Close Only"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(Fact; "PGA HD Card Fact")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    procedure UpdFact(): Integer
    begin
        Subs.Add('upd');
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    var
        Subs: Codeunit "PGA HD Subs";
}

page 80550 "PGA HD Doc Plain"
{
    PageType = Document;
    SourceTable = "PGA HA Doc";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes) { ApplicationArea = All; }
        }
    }

    var
        Subs: Codeunit "PGA HD Subs";
        MyNo: Integer;

    trigger OnOpenPage()
    begin
        Subs.Add(Me() + '.open');
    end;

    trigger OnAfterGetRecord()
    begin
        Subs.Add(Me() + '.getrec(' + Rec."No." + ')');
        OnHostGotRecord();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add(Me() + '.curr(' + Rec."No." + ')');
    end;

    local procedure Me(): Text
    begin
        if MyNo = 0 then
            MyNo := Subs.NextNo();
        exit('h' + Format(MyNo));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 80551 "PGA HD Doc Plain Ext" extends "PGA HD Doc Plain"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(Fact; "PGA HD Card Fact")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    procedure UpdFact(): Integer
    begin
        Subs.Add('upd');
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    var
        Subs: Codeunit "PGA HD Subs";
}

page 80552 "PGA HD Doc QC L"
{
    PageType = Document;
    SourceTable = "PGA HA Doc";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes) { ApplicationArea = All; }
        }
    }

    var
        Subs: Codeunit "PGA HD Subs";
        MyNo: Integer;

    trigger OnOpenPage()
    begin
        Subs.Add(Me() + '.open');
    end;

    trigger OnAfterGetRecord()
    begin
        Subs.Add(Me() + '.getrec(' + Rec."No." + ')');
        OnHostGotRecord();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add(Me() + '.curr(' + Rec."No." + ')');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Subs.Add(Me() + '.qc(' + Format(CloseAction) + ')');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Subs.Add(Me() + '.close');
    end;

    local procedure Me(): Text
    begin
        if MyNo = 0 then
            MyNo := Subs.NextNo();
        exit('h' + Format(MyNo));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 80553 "PGA HD Doc QC L Ext" extends "PGA HD Doc QC L"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(Fact; "PGA HD List Fact")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    procedure UpdFact(): Integer
    begin
        Subs.Add('upd');
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    var
        Subs: Codeunit "PGA HD Subs";
}

page 80554 "PGA HD Doc Plain L"
{
    PageType = Document;
    SourceTable = "PGA HA Doc";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes) { ApplicationArea = All; }
        }
    }

    var
        Subs: Codeunit "PGA HD Subs";
        MyNo: Integer;

    trigger OnOpenPage()
    begin
        Subs.Add(Me() + '.open');
    end;

    trigger OnAfterGetRecord()
    begin
        Subs.Add(Me() + '.getrec(' + Rec."No." + ')');
        OnHostGotRecord();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add(Me() + '.curr(' + Rec."No." + ')');
    end;

    local procedure Me(): Text
    begin
        if MyNo = 0 then
            MyNo := Subs.NextNo();
        exit('h' + Format(MyNo));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 80555 "PGA HD Doc Plain L Ext" extends "PGA HD Doc Plain L"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(Fact; "PGA HD List Fact")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    procedure UpdFact(): Integer
    begin
        Subs.Add('upd');
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    var
        Subs: Codeunit "PGA HD Subs";
}

page 80556 "PGA HD List QC"
{
    PageType = List;
    SourceTable = "PGA HA Doc";
    ApplicationArea = All;
    UsageCategory = None;
    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes) { ApplicationArea = All; }
        }
    }

    var
        Subs: Codeunit "PGA HD Subs";
        MyNo: Integer;

    trigger OnOpenPage()
    begin
        Subs.Add(Me() + '.open');
    end;

    trigger OnAfterGetRecord()
    begin
        Subs.Add(Me() + '.getrec(' + Rec."No." + ')');
        OnHostGotRecord();
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add(Me() + '.curr(' + Rec."No." + ')');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Subs.Add(Me() + '.qc(' + Format(CloseAction) + ')');
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Subs.Add(Me() + '.close');
    end;

    local procedure Me(): Text
    begin
        if MyNo = 0 then
            MyNo := Subs.NextNo();
        exit('h' + Format(MyNo));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 80557 "PGA HD List QC Ext" extends "PGA HD List QC"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(Fact; "PGA HD Card Fact")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    procedure UpdFact(): Integer
    begin
        Subs.Add('upd');
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    var
        Subs: Codeunit "PGA HD Subs";
}

page 80558 "PGA HD Other Card"
{
    PageType = Document;
    SourceTable = "PGA HA Doc";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Fact; "PGA HD Card Fact")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Subs: Codeunit "PGA HD Subs";
        MyNo: Integer;

    trigger OnOpenPage()
    begin
        Subs.Add(Me() + '.open');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add(Me() + '.curr(' + Rec."No." + ')');
    end;

    local procedure Me(): Text
    begin
        if MyNo = 0 then
            MyNo := Subs.NextNo();
        exit('o' + Format(MyNo));
    end;
}

page 80559 "PGA HD Other List"
{
    PageType = Document;
    SourceTable = "PGA HA Doc";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Fact; "PGA HD List Fact")
            {
                ApplicationArea = All;
                SubPageLink = "No." = field("No.");
            }
        }
    }

    var
        Subs: Codeunit "PGA HD Subs";
        MyNo: Integer;

    trigger OnOpenPage()
    begin
        Subs.Add(Me() + '.open');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Subs.Add(Me() + '.curr(' + Rec."No." + ')');
    end;

    local procedure Me(): Text
    begin
        if MyNo = 0 then
            MyNo := Subs.NextNo();
        exit('o' + Format(MyNo));
    end;
}

pageextension 80560 "PGA HD Purchase Invoice Ext" extends "Purchase Invoice"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(HdFact; "PGA HD PH Fact")
            {
                ApplicationArea = All;
                SubPageLink = "Document Type" = field("Document Type"), "No." = field("No.");
            }
        }
    }

    procedure UpdFact(): Integer
    begin
        Subs.Add('upd');
        exit(CurrPage.HdFact.Page.RefreshPageData());
    end;

    var
        Subs: Codeunit "PGA HD Subs";
}

pageextension 80561 "PGA HD Purchase Order Ext" extends "Purchase Order"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(HdFact; "PGA HD PH Fact")
            {
                ApplicationArea = All;
                SubPageLink = "Document Type" = field("Document Type"), "No." = field("No.");
            }
        }
    }
}

pageextension 80562 "PGA HD Sales Invoice Ext" extends "Sales Invoice"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(HdFact; "PGA HD SH Fact")
            {
                ApplicationArea = All;
                SubPageLink = "Document Type" = field("Document Type"), "No." = field("No.");
            }
        }
    }

    procedure UpdFact(): Integer
    begin
        Subs.Add('upd');
        exit(CurrPage.HdFact.Page.RefreshPageData());
    end;

    var
        Subs: Codeunit "PGA HD Subs";
}

pageextension 80563 "PGA HD Sales Order Ext" extends "Sales Order"
{
    layout
    {
        addlast(FactBoxes)
        {
            part(HdFact; "PGA HD SH Fact")
            {
                ApplicationArea = All;
                SubPageLink = "Document Type" = field("Document Type"), "No." = field("No.");
            }
        }
    }
}

codeunit 80564 "PGA HD Subs"
{
    SingleInstance = true;

    var
        Held1: Page "PGA HD Doc QC";
        Held2: Page "PGA HD Doc QC Only";
        Held3: Page "PGA HD Doc Close Only";
        Held4: Page "PGA HD Doc Plain";
        Held5: Page "PGA HD Doc QC L";
        Held6: Page "PGA HD Doc Plain L";
        Held7: Page "PGA HD List QC";
        HeldPI: Page "Purchase Invoice";
        HeldSI: Page "Sales Invoice";
        HeldKind: Integer;
        Gated: Boolean;
        Enabled: Boolean;
        Counter: Integer;
        Log: Text;
        Saved: Text;

    procedure Setup(NewHeldKind: Integer; NewGated: Boolean)
    begin
        Clear(Held1);
        Clear(Held2);
        Clear(Held3);
        Clear(Held4);
        Clear(Held5);
        Clear(Held6);
        Clear(Held7);
        Clear(HeldPI);
        Clear(HeldSI);
        HeldKind := NewHeldKind;
        Gated := NewGated;
        Enabled := false;
        Counter := 0;
        Log := '';
        Saved := '';
    end;

    procedure IsEnabled(): Boolean
    begin
        exit(Enabled);
    end;

    procedure NextNo(): Integer
    begin
        Counter += 1;
        exit(Counter);
    end;

    procedure Add(T: Text)
    begin
        Log += T + ';';
    end;

    procedure Take(): Text
    var
        R: Text;
    begin
        R := Log;
        Log := '';
        exit(R);
    end;

    procedure Save()
    begin
        Saved := Log;
        Log := '';
    end;

    procedure TakeSaved(): Text
    var
        R: Text;
    begin
        R := Saved;
        Saved := '';
        exit(R);
    end;

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        case HeldKind of
            1:
                Returned := Held1.UpdFact();
            2:
                Returned := Held2.UpdFact();
            3:
                Returned := Held3.UpdFact();
            4:
                Returned := Held4.UpdFact();
            5:
                Returned := Held5.UpdFact();
            6:
                Returned := Held6.UpdFact();
            7:
                Returned := Held7.UpdFact();
            8:
                Returned := HeldPI.UpdFact();
            9:
                Returned := HeldSI.UpdFact();
        end;
    end;

    local procedure OnFact()
    var
        Returned: Integer;
    begin
        Add('sub.fact(enabled=' + Format(Enabled) + ')');
        if Gated and not Enabled then
            exit;
        if TryUpd(Returned) then
            Add('ret=' + Format(Returned))
        else
            Add('err=' + GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc QC", OnHostGotRecord, '', false, false)]
    local procedure Held1Hold(sender: Page "PGA HD Doc QC")
    begin
        Add('sub.hold');
        Held1 := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc QC", OnOpenPageEvent, '', false, false)]
    local procedure Held1Open()
    begin
        Add('sub.open');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc QC", OnAfterGetCurrRecordEvent, '', false, false)]
    local procedure Held1Curr()
    begin
        Add('sub.curr');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc QC", OnQueryClosePageEvent, '', false, false)]
    local procedure Held1QueryClose()
    begin
        Add('sub.qclose');
        Enabled := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc QC", OnClosePageEvent, '', false, false)]
    local procedure Held1Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc QC Only", OnHostGotRecord, '', false, false)]
    local procedure Held2Hold(sender: Page "PGA HD Doc QC Only")
    begin
        Add('sub.hold');
        Held2 := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc QC Only", OnOpenPageEvent, '', false, false)]
    local procedure Held2Open()
    begin
        Add('sub.open');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc QC Only", OnAfterGetCurrRecordEvent, '', false, false)]
    local procedure Held2Curr()
    begin
        Add('sub.curr');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc QC Only", OnQueryClosePageEvent, '', false, false)]
    local procedure Held2QueryClose()
    begin
        Add('sub.qclose');
        Enabled := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc QC Only", OnClosePageEvent, '', false, false)]
    local procedure Held2Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc Close Only", OnHostGotRecord, '', false, false)]
    local procedure Held3Hold(sender: Page "PGA HD Doc Close Only")
    begin
        Add('sub.hold');
        Held3 := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc Close Only", OnOpenPageEvent, '', false, false)]
    local procedure Held3Open()
    begin
        Add('sub.open');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc Close Only", OnAfterGetCurrRecordEvent, '', false, false)]
    local procedure Held3Curr()
    begin
        Add('sub.curr');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc Close Only", OnQueryClosePageEvent, '', false, false)]
    local procedure Held3QueryClose()
    begin
        Add('sub.qclose');
        Enabled := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc Close Only", OnClosePageEvent, '', false, false)]
    local procedure Held3Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc Plain", OnHostGotRecord, '', false, false)]
    local procedure Held4Hold(sender: Page "PGA HD Doc Plain")
    begin
        Add('sub.hold');
        Held4 := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc Plain", OnOpenPageEvent, '', false, false)]
    local procedure Held4Open()
    begin
        Add('sub.open');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc Plain", OnAfterGetCurrRecordEvent, '', false, false)]
    local procedure Held4Curr()
    begin
        Add('sub.curr');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc Plain", OnQueryClosePageEvent, '', false, false)]
    local procedure Held4QueryClose()
    begin
        Add('sub.qclose');
        Enabled := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc Plain", OnClosePageEvent, '', false, false)]
    local procedure Held4Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc QC L", OnHostGotRecord, '', false, false)]
    local procedure Held5Hold(sender: Page "PGA HD Doc QC L")
    begin
        Add('sub.hold');
        Held5 := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc QC L", OnOpenPageEvent, '', false, false)]
    local procedure Held5Open()
    begin
        Add('sub.open');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc QC L", OnAfterGetCurrRecordEvent, '', false, false)]
    local procedure Held5Curr()
    begin
        Add('sub.curr');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc QC L", OnQueryClosePageEvent, '', false, false)]
    local procedure Held5QueryClose()
    begin
        Add('sub.qclose');
        Enabled := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc QC L", OnClosePageEvent, '', false, false)]
    local procedure Held5Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc Plain L", OnHostGotRecord, '', false, false)]
    local procedure Held6Hold(sender: Page "PGA HD Doc Plain L")
    begin
        Add('sub.hold');
        Held6 := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc Plain L", OnOpenPageEvent, '', false, false)]
    local procedure Held6Open()
    begin
        Add('sub.open');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc Plain L", OnAfterGetCurrRecordEvent, '', false, false)]
    local procedure Held6Curr()
    begin
        Add('sub.curr');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc Plain L", OnQueryClosePageEvent, '', false, false)]
    local procedure Held6QueryClose()
    begin
        Add('sub.qclose');
        Enabled := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Doc Plain L", OnClosePageEvent, '', false, false)]
    local procedure Held6Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD List QC", OnHostGotRecord, '', false, false)]
    local procedure Held7Hold(sender: Page "PGA HD List QC")
    begin
        Add('sub.hold');
        Held7 := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD List QC", OnOpenPageEvent, '', false, false)]
    local procedure Held7Open()
    begin
        Add('sub.open');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD List QC", OnAfterGetCurrRecordEvent, '', false, false)]
    local procedure Held7Curr()
    begin
        Add('sub.curr');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD List QC", OnQueryClosePageEvent, '', false, false)]
    local procedure Held7QueryClose()
    begin
        Add('sub.qclose');
        Enabled := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD List QC", OnClosePageEvent, '', false, false)]
    local procedure Held7Close()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"Purchase Invoice", OnAfterOnAfterGetRecord, '', false, false)]
    local procedure HeldPIHold(sender: Page "Purchase Invoice"; var PurchaseHeader: Record "Purchase Header")
    begin
        Add('sub.hold');
        HeldPI := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"Purchase Invoice", OnOpenPageEvent, '', false, false)]
    local procedure HeldPIOpen()
    begin
        Add('sub.open');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"Purchase Invoice", OnAfterGetCurrRecordEvent, '', false, false)]
    local procedure HeldPICurr()
    begin
        Add('sub.curr');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"Purchase Invoice", OnQueryClosePageEvent, '', false, false)]
    local procedure HeldPIQueryClose()
    begin
        Add('sub.qclose');
        Enabled := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"Purchase Invoice", OnClosePageEvent, '', false, false)]
    local procedure HeldPIClose()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"Sales Invoice", OnAfterOnAfterGetRecord, '', false, false)]
    local procedure HeldSIHold(sender: Page "Sales Invoice"; var SalesHeader: Record "Sales Header")
    begin
        Add('sub.hold');
        HeldSI := sender;
    end;

    [EventSubscriber(ObjectType::Page, Page::"Sales Invoice", OnOpenPageEvent, '', false, false)]
    local procedure HeldSIOpen()
    begin
        Add('sub.open');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"Sales Invoice", OnAfterGetCurrRecordEvent, '', false, false)]
    local procedure HeldSICurr()
    begin
        Add('sub.curr');
        Enabled := true;
    end;

    [EventSubscriber(ObjectType::Page, Page::"Sales Invoice", OnQueryClosePageEvent, '', false, false)]
    local procedure HeldSIQueryClose()
    begin
        Add('sub.qclose');
        Enabled := false;
    end;

    [EventSubscriber(ObjectType::Page, Page::"Sales Invoice", OnClosePageEvent, '', false, false)]
    local procedure HeldSIClose()
    begin
        Add('sub.close');
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD Card Fact", OnFactRecord, '', false, false)]
    local procedure OnCardFact()
    begin
        OnFact();
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD List Fact", OnFactRecord, '', false, false)]
    local procedure OnListFact()
    begin
        OnFact();
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD PH Fact", OnFactRecord, '', false, false)]
    local procedure OnPHFact()
    begin
        OnFact();
    end;

    [EventSubscriber(ObjectType::Page, Page::"PGA HD SH Fact", OnFactRecord, '', false, false)]
    local procedure OnSHFact()
    begin
        OnFact();
    end;
}

codeunit 80565 "PGA HD Held Document Host"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Observer: Codeunit "Probe Observer";

    local procedure Initialize(Fresh: Boolean)
    var
        Doc: Record "PGA HA Doc";
        PurchHeader: Record "Purchase Header";
        SalesHeader: Record "Sales Header";
    begin
        Observer.Discard();
        Doc.DeleteAll();
        Doc.Init();
        Doc."No." := 'H1';
        Doc.Insert();
        Doc.Init();
        Doc."No." := 'H2';
        Doc.Insert();
        if Fresh then begin
            PurchHeader.SetFilter("No.", 'HD*');
            PurchHeader.DeleteAll();
            SalesHeader.SetFilter("No.", 'HD*');
            SalesHeader.DeleteAll();
            PurchHeader.Init();
            PurchHeader."Document Type" := PurchHeader."Document Type"::Invoice;
            PurchHeader."No." := 'HDPI1';
            PurchHeader.Insert();
            PurchHeader.Init();
            PurchHeader."Document Type" := PurchHeader."Document Type"::Order;
            PurchHeader."No." := 'HDPO1';
            PurchHeader.Insert();
            SalesHeader.Init();
            SalesHeader."Document Type" := SalesHeader."Document Type"::Invoice;
            SalesHeader."No." := 'HDSI1';
            SalesHeader.Insert();
            SalesHeader.Init();
            SalesHeader."Document Type" := SalesHeader."Document Type"::Order;
            SalesHeader."No." := 'HDSO1';
            SalesHeader.Insert();
        end;
    end;

    local procedure Report(Subs: Codeunit "PGA HD Subs")
    begin
        Observer.Observe('a.open', Subs.TakeSaved());
        Observer.Observe('a.end', Subs.Take());
        Observer.Observe('b.enabled', Format(Subs.IsEnabled()));
    end;

    local procedure Direct(Subs: Codeunit "PGA HD Subs")
    var
        Returned: Integer;
    begin
        if Subs.TryUpd(Returned) then
            Observer.Observe('b.direct', Format(Returned))
        else
            Observer.ObserveError('b.direct');
        Observer.Observe('b.direct.log', Subs.Take());
    end;

    local procedure SecondCard()
    var
        Subs: Codeunit "PGA HD Subs";
        Other: TestPage "PGA HD Other Card";
    begin
        Report(Subs);
        Other.OpenView();
        Subs.Add('T:opened');
        Observer.Observe('b.second', Subs.Take());
        Direct(Subs);
        Other.Close();
        Observer.Observe('b.second.close', Subs.Take());
    end;

    local procedure SecondList()
    var
        Subs: Codeunit "PGA HD Subs";
        Other: TestPage "PGA HD Other List";
    begin
        Report(Subs);
        Other.OpenView();
        Subs.Add('T:opened');
        Observer.Observe('b.second', Subs.Take());
        Direct(Subs);
        Other.Close();
        Observer.Observe('b.second.close', Subs.Take());
    end;

    local procedure SecondPO()
    var
        Subs: Codeunit "PGA HD Subs";
        Other: TestPage "Purchase Order";
    begin
        Report(Subs);
        Other.OpenView();
        Other.Filter.SetFilter("No.", 'HDPO1');
        Subs.Add('T:opened');
        Observer.Observe('b.second', Subs.Take());
        Direct(Subs);
        Other.Close();
        Observer.Observe('b.second.close', Subs.Take());
    end;

    local procedure SecondSO()
    var
        Subs: Codeunit "PGA HD Subs";
        Other: TestPage "Sales Order";
    begin
        Report(Subs);
        Other.OpenView();
        Other.Filter.SetFilter("No.", 'HDSO1');
        Subs.Add('T:opened');
        Observer.Observe('b.second', Subs.Take());
        Direct(Subs);
        Other.Close();
        Observer.Observe('b.second.close', Subs.Take());
    end;

    [Test]
    procedure P01a_DocQC_OpenView_LeftOpen_Gated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "PGA HD Doc QC";
    begin
        Initialize(true);
        Subs.Setup(1, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Document host with OnQueryClosePage and OnClosePage (CardPart) opened with OpenView and left open (gated): closed at the test end; the next test factbox event does not reach it (the flag is off).
    [Test]
    procedure P01b_DocQC_NextTestSecondHost_Gated()
    begin
        Initialize(false);
        SecondCard();
        Observer.Expect('a.open', 'h1.open;sub.open;f2.open;h1.getrec(H1);sub.hold;h1.curr(H1);sub.curr;f2.curr(H1);sub.fact(enabled=Yes);upd;f2.refresh(H1,n=1);ret=1;T:end;');
        Observer.Expect('a.end', 'h1.qc(OK);sub.qclose;f2.close;h1.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'o3.open;f4.open;o3.curr(H1);f4.curr(H1);sub.fact(enabled=No);T:opened;');
        Observer.Expect('b.direct', '2');
        Observer.Expect('b.direct.log', 'upd;f2.refresh(H1,n=2);');
        Observer.Expect('b.second.close', 'f4.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P01c_DocQC_OpenView_LeftOpen_Ungated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "PGA HD Doc QC";
    begin
        Initialize(true);
        Subs.Setup(1, false);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Document host with OnQueryClosePage and OnClosePage (CardPart) opened with OpenView and left open (ungated): closed at the test end; the next test factbox event still reaches the closed host through the page extension procedure (refresh count continues), no error.
    [Test]
    procedure P01d_DocQC_NextTestSecondHost_Ungated()
    begin
        Initialize(false);
        SecondCard();
        Observer.Expect('a.open', 'h1.open;sub.open;f2.open;h1.getrec(H1);sub.hold;h1.curr(H1);sub.curr;f2.curr(H1);sub.fact(enabled=Yes);upd;f2.refresh(H1,n=1);ret=1;T:end;');
        Observer.Expect('a.end', 'h1.qc(OK);sub.qclose;f2.close;h1.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'o3.open;f4.open;o3.curr(H1);f4.curr(H1);sub.fact(enabled=No);upd;f2.refresh(H1,n=2);ret=2;T:opened;');
        Observer.Expect('b.direct', '3');
        Observer.Expect('b.direct.log', 'upd;f2.refresh(H1,n=3);');
        Observer.Expect('b.second.close', 'f4.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P02a_DocQCOnly_OpenView_LeftOpen_Gated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "PGA HD Doc QC Only";
    begin
        Initialize(true);
        Subs.Setup(2, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Document host with only OnQueryClosePage opened with OpenView and left open (gated): closed at the test end; the next test factbox event does not reach it (the flag is off).
    [Test]
    procedure P02b_DocQCOnly_NextTestSecondHost_Gated()
    begin
        Initialize(false);
        SecondCard();
        Observer.Expect('a.open', 'h1.open;sub.open;f2.open;h1.getrec(H1);sub.hold;h1.curr(H1);sub.curr;f2.curr(H1);sub.fact(enabled=Yes);upd;f2.refresh(H1,n=1);ret=1;T:end;');
        Observer.Expect('a.end', 'h1.qc(OK);sub.qclose;f2.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'o3.open;f4.open;o3.curr(H1);f4.curr(H1);sub.fact(enabled=No);T:opened;');
        Observer.Expect('b.direct', '2');
        Observer.Expect('b.direct.log', 'upd;f2.refresh(H1,n=2);');
        Observer.Expect('b.second.close', 'f4.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P02c_DocQCOnly_OpenView_LeftOpen_Ungated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "PGA HD Doc QC Only";
    begin
        Initialize(true);
        Subs.Setup(2, false);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Document host with only OnQueryClosePage opened with OpenView and left open (ungated): closed at the test end; the next test factbox event still reaches the closed host through the page extension procedure (refresh count continues), no error.
    [Test]
    procedure P02d_DocQCOnly_NextTestSecondHost_Ungated()
    begin
        Initialize(false);
        SecondCard();
        Observer.Expect('a.open', 'h1.open;sub.open;f2.open;h1.getrec(H1);sub.hold;h1.curr(H1);sub.curr;f2.curr(H1);sub.fact(enabled=Yes);upd;f2.refresh(H1,n=1);ret=1;T:end;');
        Observer.Expect('a.end', 'h1.qc(OK);sub.qclose;f2.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'o3.open;f4.open;o3.curr(H1);f4.curr(H1);sub.fact(enabled=No);upd;f2.refresh(H1,n=2);ret=2;T:opened;');
        Observer.Expect('b.direct', '3');
        Observer.Expect('b.direct.log', 'upd;f2.refresh(H1,n=3);');
        Observer.Expect('b.second.close', 'f4.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P03a_DocCloseOnly_OpenView_LeftOpen_Gated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "PGA HD Doc Close Only";
    begin
        Initialize(true);
        Subs.Setup(3, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Document host with only OnClosePage opened with OpenView and left open (gated): closed at the test end; the next test factbox event does not reach it (the flag is off).
    [Test]
    procedure P03b_DocCloseOnly_NextTestSecondHost_Gated()
    begin
        Initialize(false);
        SecondCard();
        Observer.Expect('a.open', 'h1.open;sub.open;f2.open;h1.getrec(H1);sub.hold;h1.curr(H1);sub.curr;f2.curr(H1);sub.fact(enabled=Yes);upd;f2.refresh(H1,n=1);ret=1;T:end;');
        Observer.Expect('a.end', 'sub.qclose;f2.close;h1.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'o3.open;f4.open;o3.curr(H1);f4.curr(H1);sub.fact(enabled=No);T:opened;');
        Observer.Expect('b.direct', '2');
        Observer.Expect('b.direct.log', 'upd;f2.refresh(H1,n=2);');
        Observer.Expect('b.second.close', 'f4.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P03c_DocCloseOnly_OpenView_LeftOpen_Ungated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "PGA HD Doc Close Only";
    begin
        Initialize(true);
        Subs.Setup(3, false);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Document host with only OnClosePage opened with OpenView and left open (ungated): closed at the test end; the next test factbox event still reaches the closed host through the page extension procedure (refresh count continues), no error.
    [Test]
    procedure P03d_DocCloseOnly_NextTestSecondHost_Ungated()
    begin
        Initialize(false);
        SecondCard();
        Observer.Expect('a.open', 'h1.open;sub.open;f2.open;h1.getrec(H1);sub.hold;h1.curr(H1);sub.curr;f2.curr(H1);sub.fact(enabled=Yes);upd;f2.refresh(H1,n=1);ret=1;T:end;');
        Observer.Expect('a.end', 'sub.qclose;f2.close;h1.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'o3.open;f4.open;o3.curr(H1);f4.curr(H1);sub.fact(enabled=No);upd;f2.refresh(H1,n=2);ret=2;T:opened;');
        Observer.Expect('b.direct', '3');
        Observer.Expect('b.direct.log', 'upd;f2.refresh(H1,n=3);');
        Observer.Expect('b.second.close', 'f4.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P04a_DocPlain_OpenView_LeftOpen_Gated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "PGA HD Doc Plain";
    begin
        Initialize(true);
        Subs.Setup(4, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Document host without OnQueryClosePage and OnClosePage opened with OpenView and left open (gated): closed at the test end; the next test factbox event does not reach it (the flag is off).
    [Test]
    procedure P04b_DocPlain_NextTestSecondHost_Gated()
    begin
        Initialize(false);
        SecondCard();
        Observer.Expect('a.open', 'h1.open;sub.open;f2.open;h1.getrec(H1);sub.hold;h1.curr(H1);sub.curr;f2.curr(H1);sub.fact(enabled=Yes);upd;f2.refresh(H1,n=1);ret=1;T:end;');
        Observer.Expect('a.end', 'sub.qclose;f2.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'o3.open;f4.open;o3.curr(H1);f4.curr(H1);sub.fact(enabled=No);T:opened;');
        Observer.Expect('b.direct', '2');
        Observer.Expect('b.direct.log', 'upd;f2.refresh(H1,n=2);');
        Observer.Expect('b.second.close', 'f4.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P04c_DocPlain_OpenView_LeftOpen_Ungated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "PGA HD Doc Plain";
    begin
        Initialize(true);
        Subs.Setup(4, false);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Document host without OnQueryClosePage and OnClosePage opened with OpenView and left open (ungated): closed at the test end; the next test factbox event still reaches the closed host through the page extension procedure (refresh count continues), no error.
    [Test]
    procedure P04d_DocPlain_NextTestSecondHost_Ungated()
    begin
        Initialize(false);
        SecondCard();
        Observer.Expect('a.open', 'h1.open;sub.open;f2.open;h1.getrec(H1);sub.hold;h1.curr(H1);sub.curr;f2.curr(H1);sub.fact(enabled=Yes);upd;f2.refresh(H1,n=1);ret=1;T:end;');
        Observer.Expect('a.end', 'sub.qclose;f2.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'o3.open;f4.open;o3.curr(H1);f4.curr(H1);sub.fact(enabled=No);upd;f2.refresh(H1,n=2);ret=2;T:opened;');
        Observer.Expect('b.direct', '3');
        Observer.Expect('b.direct.log', 'upd;f2.refresh(H1,n=3);');
        Observer.Expect('b.second.close', 'f4.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P05a_DocQCL_OpenView_LeftOpen_Gated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "PGA HD Doc QC L";
    begin
        Initialize(true);
        Subs.Setup(5, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Document host with OnQueryClosePage and OnClosePage (ListPart) opened with OpenView and left open (gated): closed at the test end; the next test factbox event does not reach it (the flag is off).
    [Test]
    procedure P05b_DocQCL_NextTestSecondHost_Gated()
    begin
        Initialize(false);
        SecondList();
        Observer.Expect('a.open', 'h1.open;sub.open;f2.open;h1.getrec(H1);sub.hold;h1.curr(H1);sub.curr;f2.curr(H1);sub.fact(enabled=Yes);upd;f2.refresh(H1,n=1);ret=1;T:end;');
        Observer.Expect('a.end', 'h1.qc(OK);sub.qclose;f2.close;h1.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'o3.open;f4.open;o3.curr(H1);f4.curr(H1);sub.fact(enabled=No);T:opened;');
        Observer.Expect('b.direct', '2');
        Observer.Expect('b.direct.log', 'upd;f2.refresh(H1,n=2);');
        Observer.Expect('b.second.close', 'f4.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P05c_DocQCL_OpenView_LeftOpen_Ungated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "PGA HD Doc QC L";
    begin
        Initialize(true);
        Subs.Setup(5, false);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Document host with OnQueryClosePage and OnClosePage (ListPart) opened with OpenView and left open (ungated): closed at the test end; the next test factbox event still reaches the closed host through the page extension procedure (refresh count continues), no error.
    [Test]
    procedure P05d_DocQCL_NextTestSecondHost_Ungated()
    begin
        Initialize(false);
        SecondList();
        Observer.Expect('a.open', 'h1.open;sub.open;f2.open;h1.getrec(H1);sub.hold;h1.curr(H1);sub.curr;f2.curr(H1);sub.fact(enabled=Yes);upd;f2.refresh(H1,n=1);ret=1;T:end;');
        Observer.Expect('a.end', 'h1.qc(OK);sub.qclose;f2.close;h1.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'o3.open;f4.open;o3.curr(H1);f4.curr(H1);sub.fact(enabled=No);upd;f2.refresh(H1,n=2);ret=2;T:opened;');
        Observer.Expect('b.direct', '3');
        Observer.Expect('b.direct.log', 'upd;f2.refresh(H1,n=3);');
        Observer.Expect('b.second.close', 'f4.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P06a_DocPlainL_OpenView_LeftOpen_Gated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "PGA HD Doc Plain L";
    begin
        Initialize(true);
        Subs.Setup(6, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Document host without close triggers (ListPart) opened with OpenView and left open (gated): closed at the test end; the next test factbox event does not reach it (the flag is off).
    [Test]
    procedure P06b_DocPlainL_NextTestSecondHost_Gated()
    begin
        Initialize(false);
        SecondList();
        Observer.Expect('a.open', 'h1.open;sub.open;f2.open;h1.getrec(H1);sub.hold;h1.curr(H1);sub.curr;f2.curr(H1);sub.fact(enabled=Yes);upd;f2.refresh(H1,n=1);ret=1;T:end;');
        Observer.Expect('a.end', 'sub.qclose;f2.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'o3.open;f4.open;o3.curr(H1);f4.curr(H1);sub.fact(enabled=No);T:opened;');
        Observer.Expect('b.direct', '2');
        Observer.Expect('b.direct.log', 'upd;f2.refresh(H1,n=2);');
        Observer.Expect('b.second.close', 'f4.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P06c_DocPlainL_OpenView_LeftOpen_Ungated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "PGA HD Doc Plain L";
    begin
        Initialize(true);
        Subs.Setup(6, false);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Document host without close triggers (ListPart) opened with OpenView and left open (ungated): closed at the test end; the next test factbox event still reaches the closed host through the page extension procedure (refresh count continues), no error.
    [Test]
    procedure P06d_DocPlainL_NextTestSecondHost_Ungated()
    begin
        Initialize(false);
        SecondList();
        Observer.Expect('a.open', 'h1.open;sub.open;f2.open;h1.getrec(H1);sub.hold;h1.curr(H1);sub.curr;f2.curr(H1);sub.fact(enabled=Yes);upd;f2.refresh(H1,n=1);ret=1;T:end;');
        Observer.Expect('a.end', 'sub.qclose;f2.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'o3.open;f4.open;o3.curr(H1);f4.curr(H1);sub.fact(enabled=No);upd;f2.refresh(H1,n=2);ret=2;T:opened;');
        Observer.Expect('b.direct', '3');
        Observer.Expect('b.direct.log', 'upd;f2.refresh(H1,n=3);');
        Observer.Expect('b.second.close', 'f4.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P07a_ListQC_OpenView_LeftOpen_Gated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "PGA HD List QC";
    begin
        Initialize(true);
        Subs.Setup(7, true);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: List host with OnQueryClosePage and OnClosePage (CardPart) opened with OpenView and left open (gated): closed at the test end; the next test factbox event does not reach it (the flag is off).
    [Test]
    procedure P07b_ListQC_NextTestSecondHost_Gated()
    begin
        Initialize(false);
        SecondCard();
        Observer.Expect('a.open', 'h1.open;sub.open;f2.open;h1.getrec(H1);sub.hold;h1.getrec(H2);sub.hold;h1.getrec(H1);sub.hold;h1.getrec(H1);sub.hold;h1.curr(H1);sub.curr;f2.curr(H1);sub.fact(enabled=Yes);upd;f2.refresh(H1,n=1);ret=1;T:end;');
        Observer.Expect('a.end', 'h1.qc(OK);sub.qclose;f2.close;h1.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'o3.open;f4.open;o3.curr(H1);f4.curr(H1);sub.fact(enabled=No);T:opened;');
        Observer.Expect('b.direct', '2');
        Observer.Expect('b.direct.log', 'upd;f2.refresh(H1,n=2);');
        Observer.Expect('b.second.close', 'f4.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P07c_ListQC_OpenView_LeftOpen_Ungated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "PGA HD List QC";
    begin
        Initialize(true);
        Subs.Setup(7, false);
        Host.OpenView();
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: List host with OnQueryClosePage and OnClosePage (CardPart) opened with OpenView and left open (ungated): closed at the test end; the next test factbox event still reaches the closed host through the page extension procedure (refresh count continues), no error.
    [Test]
    procedure P07d_ListQC_NextTestSecondHost_Ungated()
    begin
        Initialize(false);
        SecondCard();
        Observer.Expect('a.open', 'h1.open;sub.open;f2.open;h1.getrec(H1);sub.hold;h1.getrec(H2);sub.hold;h1.getrec(H1);sub.hold;h1.getrec(H1);sub.hold;h1.curr(H1);sub.curr;f2.curr(H1);sub.fact(enabled=Yes);upd;f2.refresh(H1,n=1);ret=1;T:end;');
        Observer.Expect('a.end', 'h1.qc(OK);sub.qclose;f2.close;h1.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'o3.open;f4.open;o3.curr(H1);f4.curr(H1);sub.fact(enabled=No);upd;f2.refresh(H1,n=2);ret=2;T:opened;');
        Observer.Expect('b.direct', '3');
        Observer.Expect('b.direct.log', 'upd;f2.refresh(H1,n=3);');
        Observer.Expect('b.second.close', 'f4.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P08a_PI_OpenView_LeftOpen_Gated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "Purchase Invoice";
    begin
        Initialize(true);
        Subs.Setup(8, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HDPI1');
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Purchase Invoice (base page, factbox added by a page extension) opened with OpenView and left open (gated): closed at the test end; the next test factbox event does not reach it (the flag is off).
    [Test]
    procedure P08b_PI_NextTestSecondHost_Gated()
    begin
        Initialize(false);
        SecondPO();
        Observer.Expect('a.open', 'sub.open;f1.open;sub.hold;sub.curr;f1.curr();sub.fact(enabled=Yes);upd;f1.refresh(,n=1);ret=1;sub.hold;sub.curr;f1.curr();sub.fact(enabled=Yes);upd;f1.refresh(,n=2);ret=2;T:end;');
        Observer.Expect('a.end', 'sub.qclose;f1.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'f2.open;f2.curr();sub.fact(enabled=No);f2.curr();sub.fact(enabled=No);T:opened;');
        Observer.Expect('b.direct', '3');
        Observer.Expect('b.direct.log', 'upd;f1.refresh(,n=3);');
        Observer.Expect('b.second.close', 'f2.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P08c_PI_OpenView_LeftOpen_Ungated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "Purchase Invoice";
    begin
        Initialize(true);
        Subs.Setup(8, false);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HDPI1');
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Purchase Invoice (base page, factbox added by a page extension) opened with OpenView and left open (ungated): closed at the test end; the next test factbox event still reaches the closed host through the page extension procedure (refresh count continues), no error.
    [Test]
    procedure P08d_PI_NextTestSecondHost_Ungated()
    begin
        Initialize(false);
        SecondPO();
        Observer.Expect('a.open', 'sub.open;f1.open;sub.hold;sub.curr;f1.curr();sub.fact(enabled=Yes);upd;f1.refresh(,n=1);ret=1;sub.hold;sub.curr;f1.curr();sub.fact(enabled=Yes);upd;f1.refresh(,n=2);ret=2;T:end;');
        Observer.Expect('a.end', 'sub.qclose;f1.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'f2.open;f2.curr();sub.fact(enabled=No);upd;f1.refresh(,n=3);ret=3;f2.curr();sub.fact(enabled=No);upd;f1.refresh(,n=4);ret=4;T:opened;');
        Observer.Expect('b.direct', '5');
        Observer.Expect('b.direct.log', 'upd;f1.refresh(,n=5);');
        Observer.Expect('b.second.close', 'f2.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P09a_SI_OpenView_LeftOpen_Gated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "Sales Invoice";
    begin
        Initialize(true);
        Subs.Setup(9, true);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HDSI1');
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Sales Invoice (base page, factbox added by a page extension) opened with OpenView and left open (gated): closed at the test end; the next test factbox event does not reach it (the flag is off).
    [Test]
    procedure P09b_SI_NextTestSecondHost_Gated()
    begin
        Initialize(false);
        SecondSO();
        Observer.Expect('a.open', 'sub.open;f1.open;sub.hold;sub.curr;f1.curr();sub.fact(enabled=Yes);upd;f1.refresh(,n=1);ret=1;sub.hold;sub.curr;f1.curr();sub.fact(enabled=Yes);upd;f1.refresh(,n=2);ret=2;T:end;');
        Observer.Expect('a.end', 'sub.qclose;f1.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'f2.open;f2.curr();sub.fact(enabled=No);f2.curr();sub.fact(enabled=No);T:opened;');
        Observer.Expect('b.direct', '3');
        Observer.Expect('b.direct.log', 'upd;f1.refresh(,n=3);');
        Observer.Expect('b.second.close', 'f2.close;');
        Observer.Verify();
    end;

    [Test]
    procedure P09c_SI_OpenView_LeftOpen_Ungated()
    var
        Subs: Codeunit "PGA HD Subs";
        Host: TestPage "Sales Invoice";
    begin
        Initialize(true);
        Subs.Setup(9, false);
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HDSI1');
        Subs.Add('T:end');
        Subs.Save();
        // no Close(): the page closes when the test ends
    end;

    // CLAIM: Sales Invoice (base page, factbox added by a page extension) opened with OpenView and left open (ungated): closed at the test end; the next test factbox event still reaches the closed host through the page extension procedure (refresh count continues), no error.
    [Test]
    procedure P09d_SI_NextTestSecondHost_Ungated()
    begin
        Initialize(false);
        SecondSO();
        Observer.Expect('a.open', 'sub.open;f1.open;sub.hold;sub.curr;f1.curr();sub.fact(enabled=Yes);upd;f1.refresh(,n=1);ret=1;sub.hold;sub.curr;f1.curr();sub.fact(enabled=Yes);upd;f1.refresh(,n=2);ret=2;T:end;');
        Observer.Expect('a.end', 'sub.qclose;f1.close;sub.close;');
        Observer.Expect('b.enabled', 'No');
        Observer.Expect('b.second', 'f2.open;f2.curr();sub.fact(enabled=No);upd;f1.refresh(,n=3);ret=3;f2.curr();sub.fact(enabled=No);upd;f1.refresh(,n=4);ret=4;T:opened;');
        Observer.Expect('b.direct', '5');
        Observer.Expect('b.direct.log', 'upd;f1.refresh(,n=5);');
        Observer.Expect('b.second.close', 'f2.close;');
        Observer.Verify();
    end;

}
