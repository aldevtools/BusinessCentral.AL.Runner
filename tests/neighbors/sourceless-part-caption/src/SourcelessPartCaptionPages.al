// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpart/testpart-caption-method
// Scope: in-scope (Cloud-compatible)
// Pages of SourcelessPartCaption.al. Used by codeunit 92482 only.
// local object: each page is one page type, source, caption source or trigger under test.

page 92440 "TP SPC Card"
{
    PageType = CardPart;
    ApplicationArea = All;
    Caption = 'Card Cap';

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    var
        V: Integer;
        N: Integer;
}

page 92441 "TP SPC Lines"
{
    PageType = ListPart;
    ApplicationArea = All;
    Caption = 'Lines Cap';

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    var
        V: Integer;
        N: Integer;
}

page 92442 "TP SPC List"
{
    PageType = List;
    ApplicationArea = All;
    Caption = 'List Cap';
    UsageCategory = None;

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    var
        V: Integer;
        N: Integer;
}

page 92443 "TP SPC Set Card"
{
    PageType = CardPart;
    ApplicationArea = All;
    Caption = 'Card Cap';

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Caption := 'Set Open';
    end;

    procedure SetIt()
    begin
        CurrPage.Caption := 'Set Proc';
    end;

    var
        V: Integer;
        N: Integer;
}

page 92444 "TP SPC Set Lines"
{
    PageType = ListPart;
    ApplicationArea = All;
    Caption = 'Lines Cap';

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Caption := 'Set Open';
    end;

    var
        V: Integer;
        N: Integer;
}

page 92445 "TP SPC Expr Card"
{
    PageType = CardPart;
    ApplicationArea = All;
    Caption = 'Card Cap';
    DataCaptionExpression = Expr();

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    local procedure Expr(): Text
    begin
        N += 1;
        exit(StrSubstNo('E%1-%2', V, N));
    end;

    var
        V: Integer;
        N: Integer;
}

page 92446 "TP SPC Bare Card"
{
    PageType = CardPart;
    ApplicationArea = All;

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    var
        V: Integer;
        N: Integer;
}

page 92447 "TP SPC Bare Lines"
{
    PageType = ListPart;
    ApplicationArea = All;

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    var
        V: Integer;
        N: Integer;
}

page 92448 "TP SPC ML Card"
{
    PageType = CardPart;
    ApplicationArea = All;
    CaptionML = ENU = 'ML Cap', DEU = 'Teil';

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    var
        V: Integer;
        N: Integer;
}

page 92449 "TP SPC Init Card"
{
    PageType = CardPart;
    ApplicationArea = All;
    Caption = 'Card Cap';

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    trigger OnInit()
    begin
        CurrPage.Caption := 'Set Init';
    end;

    var
        V: Integer;
        N: Integer;
}

page 92450 "TP SPC Curr Card"
{
    PageType = CardPart;
    ApplicationArea = All;
    Caption = 'Card Cap';

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
        CurrPage.Caption := 'Set Curr';
    end;

    var
        V: Integer;
        N: Integer;
}

page 92451 "TP SPC Aft Lines"
{
    PageType = ListPart;
    ApplicationArea = All;
    Caption = 'Lines Cap';

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    trigger OnAfterGetRecord()
    begin
        CurrPage.Caption := 'Set Aft';
    end;

    var
        V: Integer;
        N: Integer;
}

page 92452 "TP SPC Empty Card"
{
    PageType = CardPart;
    ApplicationArea = All;
    Caption = '';

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    var
        V: Integer;
        N: Integer;
}

page 92453 "TP SPC Empty Lines"
{
    PageType = ListPart;
    ApplicationArea = All;
    Caption = '';

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    var
        V: Integer;
        N: Integer;
}

page 92454 "TP SPC No Expr Card"
{
    PageType = CardPart;
    ApplicationArea = All;
    Caption = 'Card Cap';
    DataCaptionExpression = Expr();

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    local procedure Expr(): Text
    begin
        exit('');
    end;

    var
        V: Integer;
        N: Integer;
}

page 92455 "TP SPC Ext Card"
{
    PageType = CardPart;
    ApplicationArea = All;

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    var
        V: Integer;
        N: Integer;
}

page 92456 "TP SPC ExtSet Card"
{
    PageType = CardPart;
    ApplicationArea = All;
    Caption = 'Card Cap';

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    var
        V: Integer;
        N: Integer;
}

page 92457 "TP SPC ExtExpr Card"
{
    PageType = CardPart;
    ApplicationArea = All;
    Caption = 'Card Cap';

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; } } } }

    actions
    {
        area(Processing)
        {
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Set Action'; end; }
            action(Count) { ApplicationArea = All; trigger OnAction() begin V += 1; end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
        }
    }

    var
        V: Integer;
        N: Integer;
}

page 92458 "TP SPC Field Card"
{
    PageType = CardPart;
    Caption = 'Card Cap';
    ApplicationArea = All;

    layout { area(Content) { group(G) { field(VCtl; V) { ApplicationArea = All; trigger OnValidate() begin CurrPage.Caption := 'Set Field'; end; } } } }

    var
        V: Integer;
}

pageextension 92459 "TP SPC Ext Card Ext" extends "TP SPC Ext Card"
{
    Caption = 'Ext Cap';
}

pageextension 92460 "TP SPC ExtSet Card Ext" extends "TP SPC ExtSet Card"
{
    trigger OnOpenPage()
    begin
        CurrPage.Caption := 'Ext Set';
    end;

}

pageextension 92461 "TP SPC ExtExpr Card Ext" extends "TP SPC ExtExpr Card"
{
    DataCaptionExpression = XExpr();

    local procedure XExpr(): Text
    begin
        exit('XExpr');
    end;
}

page 92462 "TP SPC Card Host"
{
    PageType = Card;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(G) { field(WCtl; W) { ApplicationArea = All; } }
            part(PCard; "TP SPC Card") { ApplicationArea = All; }
            part(PLines; "TP SPC Lines") { ApplicationArea = All; }
            part(PList; "TP SPC List") { ApplicationArea = All; }
            part(PSet; "TP SPC Set Card") { ApplicationArea = All; }
            part(PSetLines; "TP SPC Set Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(FCard; "TP SPC Card") { ApplicationArea = All; }
            part(FSet; "TP SPC Set Card") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Plain) { ApplicationArea = All; trigger OnAction() begin end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Host Set'; end; }
            action(SetPartCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.PSet.Page.Caption := 'Host Sets Part'; end; }
            action(SetPart) { ApplicationArea = All; trigger OnAction() begin CurrPage.PSet.Page.SetIt(); end; }
        }
    }

    var
        W: Integer;
}

page 92463 "TP SPC Card Rec Host"
{
    PageType = Card;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "TP SPC Row";

    layout
    {
        area(Content)
        {
            group(G) { field(NoCtl; Rec."Entry No.") { ApplicationArea = All; } }
            part(PCard; "TP SPC Card") { ApplicationArea = All; }
            part(PLines; "TP SPC Lines") { ApplicationArea = All; }
            part(PList; "TP SPC List") { ApplicationArea = All; }
            part(PSet; "TP SPC Set Card") { ApplicationArea = All; }
            part(PSetLines; "TP SPC Set Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(FCard; "TP SPC Card") { ApplicationArea = All; }
            part(FSet; "TP SPC Set Card") { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Plain) { ApplicationArea = All; trigger OnAction() begin end; }
            action(Upd) { ApplicationArea = All; trigger OnAction() begin CurrPage.Update(false); end; }
            action(SetCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.Caption := 'Host Set'; end; }
            action(SetPartCap) { ApplicationArea = All; trigger OnAction() begin CurrPage.PSet.Page.Caption := 'Host Sets Part'; end; }
            action(SetPart) { ApplicationArea = All; trigger OnAction() begin CurrPage.PSet.Page.SetIt(); end; }
        }
    }
}

page 92464 "TP SPC Document Host"
{
    PageType = Document;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(G) { field(WCtl; W) { ApplicationArea = All; } }
            part(PCard; "TP SPC Card") { ApplicationArea = All; }
            part(PLines; "TP SPC Lines") { ApplicationArea = All; }
            part(PList; "TP SPC List") { ApplicationArea = All; }
            part(PSet; "TP SPC Set Card") { ApplicationArea = All; }
            part(PSetLines; "TP SPC Set Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(FCard; "TP SPC Card") { ApplicationArea = All; }
            part(FSet; "TP SPC Set Card") { ApplicationArea = All; }
        }
    }

    var
        W: Integer;
}

page 92465 "TP SPC Document Rec Host"
{
    PageType = Document;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "TP SPC Row";

    layout
    {
        area(Content)
        {
            group(G) { field(NoCtl; Rec."Entry No.") { ApplicationArea = All; } }
            part(PCard; "TP SPC Card") { ApplicationArea = All; }
            part(PLines; "TP SPC Lines") { ApplicationArea = All; }
            part(PList; "TP SPC List") { ApplicationArea = All; }
            part(PSet; "TP SPC Set Card") { ApplicationArea = All; }
            part(PSetLines; "TP SPC Set Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(FCard; "TP SPC Card") { ApplicationArea = All; }
            part(FSet; "TP SPC Set Card") { ApplicationArea = All; }
        }
    }
}

page 92466 "TP SPC ListPlus Host"
{
    PageType = ListPlus;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(G) { field(WCtl; W) { ApplicationArea = All; } }
            part(PCard; "TP SPC Card") { ApplicationArea = All; }
            part(PLines; "TP SPC Lines") { ApplicationArea = All; }
            part(PList; "TP SPC List") { ApplicationArea = All; }
            part(PSet; "TP SPC Set Card") { ApplicationArea = All; }
            part(PSetLines; "TP SPC Set Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(FCard; "TP SPC Card") { ApplicationArea = All; }
            part(FSet; "TP SPC Set Card") { ApplicationArea = All; }
        }
    }

    var
        W: Integer;
}

page 92467 "TP SPC ListPlus Rec Host"
{
    PageType = ListPlus;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "TP SPC Row";

    layout
    {
        area(Content)
        {
            group(G) { field(NoCtl; Rec."Entry No.") { ApplicationArea = All; } }
            part(PCard; "TP SPC Card") { ApplicationArea = All; }
            part(PLines; "TP SPC Lines") { ApplicationArea = All; }
            part(PList; "TP SPC List") { ApplicationArea = All; }
            part(PSet; "TP SPC Set Card") { ApplicationArea = All; }
            part(PSetLines; "TP SPC Set Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(FCard; "TP SPC Card") { ApplicationArea = All; }
            part(FSet; "TP SPC Set Card") { ApplicationArea = All; }
        }
    }
}

page 92468 "TP SPC List Host"
{
    PageType = List;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(G) { field(WCtl; W) { ApplicationArea = All; } }
            part(PCard; "TP SPC Card") { ApplicationArea = All; }
            part(PLines; "TP SPC Lines") { ApplicationArea = All; }
            part(PList; "TP SPC List") { ApplicationArea = All; }
            part(PSet; "TP SPC Set Card") { ApplicationArea = All; }
            part(PSetLines; "TP SPC Set Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(FCard; "TP SPC Card") { ApplicationArea = All; }
            part(FSet; "TP SPC Set Card") { ApplicationArea = All; }
        }
    }

    var
        W: Integer;
}

page 92469 "TP SPC List Rec Host"
{
    PageType = List;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "TP SPC Row";

    layout
    {
        area(Content)
        {
            repeater(R) { field(NoCtl; Rec."Entry No.") { ApplicationArea = All; } }
            part(PCard; "TP SPC Card") { ApplicationArea = All; }
            part(PLines; "TP SPC Lines") { ApplicationArea = All; }
            part(PList; "TP SPC List") { ApplicationArea = All; }
            part(PSet; "TP SPC Set Card") { ApplicationArea = All; }
            part(PSetLines; "TP SPC Set Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(FCard; "TP SPC Card") { ApplicationArea = All; }
            part(FSet; "TP SPC Set Card") { ApplicationArea = All; }
        }
    }
}

page 92470 "TP SPC Worksheet Host"
{
    PageType = Worksheet;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(G) { field(WCtl; W) { ApplicationArea = All; } }
            part(PCard; "TP SPC Card") { ApplicationArea = All; }
            part(PLines; "TP SPC Lines") { ApplicationArea = All; }
            part(PList; "TP SPC List") { ApplicationArea = All; }
            part(PSet; "TP SPC Set Card") { ApplicationArea = All; }
            part(PSetLines; "TP SPC Set Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(FCard; "TP SPC Card") { ApplicationArea = All; }
            part(FSet; "TP SPC Set Card") { ApplicationArea = All; }
        }
    }

    var
        W: Integer;
}

page 92471 "TP SPC Worksheet Rec Host"
{
    PageType = Worksheet;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "TP SPC Row";

    layout
    {
        area(Content)
        {
            repeater(R) { field(NoCtl; Rec."Entry No.") { ApplicationArea = All; } }
            part(PCard; "TP SPC Card") { ApplicationArea = All; }
            part(PLines; "TP SPC Lines") { ApplicationArea = All; }
            part(PList; "TP SPC List") { ApplicationArea = All; }
            part(PSet; "TP SPC Set Card") { ApplicationArea = All; }
            part(PSetLines; "TP SPC Set Lines") { ApplicationArea = All; }
        }
        area(FactBoxes)
        {
            part(FCard; "TP SPC Card") { ApplicationArea = All; }
            part(FSet; "TP SPC Set Card") { ApplicationArea = All; }
        }
    }
}

page 92472 "TP SPC NavigatePage Host"
{
    PageType = NavigatePage;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(G) { field(WCtl; W) { ApplicationArea = All; } }
            part(PCard; "TP SPC Card") { ApplicationArea = All; }
            part(PLines; "TP SPC Lines") { ApplicationArea = All; }
            part(PList; "TP SPC List") { ApplicationArea = All; }
            part(PSet; "TP SPC Set Card") { ApplicationArea = All; }
            part(PSetLines; "TP SPC Set Lines") { ApplicationArea = All; }
        }
    }

    var
        W: Integer;
}

page 92473 "TP SPC NavigatePage Rec Host"
{
    PageType = NavigatePage;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "TP SPC Row";

    layout
    {
        area(Content)
        {
            group(G) { field(NoCtl; Rec."Entry No.") { ApplicationArea = All; } }
            part(PCard; "TP SPC Card") { ApplicationArea = All; }
            part(PLines; "TP SPC Lines") { ApplicationArea = All; }
            part(PList; "TP SPC List") { ApplicationArea = All; }
            part(PSet; "TP SPC Set Card") { ApplicationArea = All; }
            part(PSetLines; "TP SPC Set Lines") { ApplicationArea = All; }
        }
    }
}

page 92474 "TP SPC StandardDialog Host"
{
    PageType = StandardDialog;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(G) { field(WCtl; W) { ApplicationArea = All; } }
            part(PCard; "TP SPC Card") { ApplicationArea = All; }
            part(PLines; "TP SPC Lines") { ApplicationArea = All; }
            part(PList; "TP SPC List") { ApplicationArea = All; }
            part(PSet; "TP SPC Set Card") { ApplicationArea = All; }
            part(PSetLines; "TP SPC Set Lines") { ApplicationArea = All; }
        }
    }

    var
        W: Integer;
}

page 92475 "TP SPC StandardDialog Rec Host"
{
    PageType = StandardDialog;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "TP SPC Row";

    layout
    {
        area(Content)
        {
            group(G) { field(NoCtl; Rec."Entry No.") { ApplicationArea = All; } }
            part(PCard; "TP SPC Card") { ApplicationArea = All; }
            part(PLines; "TP SPC Lines") { ApplicationArea = All; }
            part(PList; "TP SPC List") { ApplicationArea = All; }
            part(PSet; "TP SPC Set Card") { ApplicationArea = All; }
            part(PSetLines; "TP SPC Set Lines") { ApplicationArea = All; }
        }
    }
}

page 92476 "TP SPC Kinds Host"
{
    PageType = Card;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(G) { field(WCtl; W) { ApplicationArea = All; } }
            part(PBare; "TP SPC Bare Card") { ApplicationArea = All; }
            part(PBareLines; "TP SPC Bare Lines") { ApplicationArea = All; }
            part(PML; "TP SPC ML Card") { ApplicationArea = All; }
            part(PInit; "TP SPC Init Card") { ApplicationArea = All; }
            part(PCurr; "TP SPC Curr Card") { ApplicationArea = All; }
            part(PAft; "TP SPC Aft Lines") { ApplicationArea = All; }
            part(PEmpty; "TP SPC Empty Card") { ApplicationArea = All; }
            part(PEmptyLines; "TP SPC Empty Lines") { ApplicationArea = All; }
            part(PExt; "TP SPC Ext Card") { ApplicationArea = All; }
            part(PExtSet; "TP SPC ExtSet Card") { ApplicationArea = All; }
            part(PCtl; "TP SPC Card") { ApplicationArea = All; Caption = 'Ctl Cap'; }
            part(PCtlSet; "TP SPC Set Card") { ApplicationArea = All; Caption = 'Ctl Cap'; }
            part(PRo; "TP SPC Set Card") { ApplicationArea = All; Editable = false; }
            part(PDis; "TP SPC Set Card") { ApplicationArea = All; Enabled = false; }
            part(PUpd; "TP SPC Set Card") { ApplicationArea = All; UpdatePropagation = Both; }
            part(PField; "TP SPC Field Card") { ApplicationArea = All; }
        }
    }

    var
        W: Integer;
}

page 92477 "TP SPC Expr Host"
{
    PageType = Card;
    Caption = 'Host Cap';
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(G) { field(WCtl; W) { ApplicationArea = All; } }
            part(PExpr; "TP SPC Expr Card") { ApplicationArea = All; }
            part(PNoExpr; "TP SPC No Expr Card") { ApplicationArea = All; }
            part(PExtExpr; "TP SPC ExtExpr Card") { ApplicationArea = All; }
        }
    }

    var
        W: Integer;
}

page 92478 "TP SPC RoleCenter Host"
{
    PageType = RoleCenter;
    Caption = 'Host Cap';
    ApplicationArea = All;

    layout
    {
        area(RoleCenter)
        {
            part(PCard; "TP SPC Card") { ApplicationArea = All; }
            part(PLines; "TP SPC Lines") { ApplicationArea = All; }
            part(PSet; "TP SPC Set Card") { ApplicationArea = All; }
            part(PSetLines; "TP SPC Set Lines") { ApplicationArea = All; }
            part(PExpr; "TP SPC Expr Card") { ApplicationArea = All; }
        }
    }
}

table 92439 "TP SPC Row"
{
    DataClassification = CustomerContent;

    fields
    {
        field(1; "Entry No."; Integer) { }
    }

    keys
    {
        key(PK; "Entry No.") { }
    }
}
