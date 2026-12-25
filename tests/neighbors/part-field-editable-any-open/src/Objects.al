table 51700 "NB PFE Head"
{
    fields { field(1; "No."; Code[10]) { } field(2; Name; Text[30]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}
table 51701 "NB PFE Line"
{
    fields { field(1; Head; Code[10]) { } field(2; "Line No."; Integer) { } field(3; Qty; Decimal) { } }
    keys { key(PK; Head, "Line No.") { Clustered = true; } }
}
codeunit 51700 "NB PFE Setup"
{
    SingleInstance = true;
    procedure Set(NewFlag: Boolean; NewLock: Boolean) begin Flag := NewFlag; Lock := NewLock; end;
    procedure GetFlag(): Boolean begin exit(Flag); end;
    procedure GetLock(): Boolean begin exit(Lock); end;
    var
        Flag: Boolean;
        Lock: Boolean;
}
page 51701 "NB PFE Lines"
{
    PageType = ListPart;
    SourceTable = "NB PFE Line";
    layout { area(Content) { repeater(Rows) { field(Qty; Rec.Qty) { } field(Free; FreeValue) { } } } }
    actions { area(Processing) { action(Act) { trigger OnAction() begin end; } } }
    var
        FreeValue: Decimal;
}
page 51702 "NB PFE Card Part"
{
    PageType = CardPart;
    SourceTable = "NB PFE Line";
    layout { area(Content) { field(Qty; Rec.Qty) { } field(Free; FreeValue) { } } }
    actions { area(Processing) { action(Act) { trigger OnAction() begin end; } } }
    var
        FreeValue: Decimal;
}
page 51703 "NB PFE Card"
{
    PageType = Card;
    SourceTable = "NB PFE Head";
    
    layout { area(Content) { part(EdFlag; "NB PFE Lines") { Editable = Flag; SubPageLink = Head = field("No."); }
part(EnFlag; "NB PFE Lines") { Enabled = Flag; SubPageLink = Head = field("No."); }
part(EdLit; "NB PFE Lines") { Editable = false; SubPageLink = Head = field("No."); }
part(Both; "NB PFE Lines") { Editable = Flag; Enabled = Flag; SubPageLink = Head = field("No."); }
part(Unlinked; "NB PFE Lines") { Editable = Flag;  }
part(CardPartCtl; "NB PFE Card Part") { Editable = Flag; SubPageLink = Head = field("No."); }
group(TrueGroup) { Editable = true; part(Grouped; "NB PFE Lines") { Editable = Flag; SubPageLink = Head = field("No."); } } }
area(FactBoxes) { part(Box; "NB PFE Lines") { Enabled = Flag; SubPageLink = Head = field("No."); } } }
    trigger OnOpenPage()
    begin
        Flag := Setup.GetFlag();
        if Setup.GetLock() then
            CurrPage.Editable(false);
    end;

    var
        Setup: Codeunit "NB PFE Setup";
        Flag: Boolean;
}
page 51704 "NB PFE ReadOnly Card"
{
    PageType = Card;
    SourceTable = "NB PFE Head";
    Editable = false;
    layout { area(Content) { part(EdFlag; "NB PFE Lines") { Editable = Flag; SubPageLink = Head = field("No."); } } }
    trigger OnOpenPage()
    begin
        Flag := Setup.GetFlag();
        if Setup.GetLock() then
            CurrPage.Editable(false);
    end;

    var
        Setup: Codeunit "NB PFE Setup";
        Flag: Boolean;
}
page 51705 "NB PFE NoSource Card"
{
    PageType = Card;
    
    
    layout { area(Content) { part(EdFlag; "NB PFE Lines") { Editable = Flag;  } } }
    trigger OnOpenPage()
    begin
        Flag := Setup.GetFlag();
        if Setup.GetLock() then
            CurrPage.Editable(false);
    end;

    var
        Setup: Codeunit "NB PFE Setup";
        Flag: Boolean;
}
page 51706 "NB PFE Opener"
{
    PageType = Card;
    actions
    {
        area(Processing)
        {
            action(ViewCard)
            {
                RunObject = page "NB PFE Card";
                RunPageMode = View;
            }
        }
    }
}
