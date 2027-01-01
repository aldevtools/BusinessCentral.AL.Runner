// Search terms on host and target: measured for a Create action with a RunPageLink alone (corpus-pr3246:"RPM Create Search Terms").
// With RunPageOnRec or a RunPageView no cell measured them: main's answer stays.
table 54785 "N12785 STDoc"
{
    fields
    {
        field(1; "Doc Type"; Option) { OptionMembers = Quote,Order; }
        field(2; "No."; Code[10]) { }
        field(3; "Sell-to No."; Code[10]) { }
    }
    keys { key(PK; "Doc Type", "No.") { } }
}

page 54788 "N12785 STHost"
{
    PageType = Card;
    SourceTable = "N12785 STDoc";
    AdditionalSearchTerms = 'host';
    layout { area(Content) { field("No."; Rec."No.") { } } }
    actions
    {
        area(Processing)
        {
            action(Linked) { RunObject = page "N12785 STCard"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
            action(OnRec) { RunObject = page "N12785 STCard"; RunPageOnRec = true; RunPageMode = Create; }
            action(Viewed) { RunObject = page "N12785 STCard"; RunPageView = where("No." = filter(A)); RunPageMode = Create; }
        }
    }
}

page 54789 "N12785 STCard"
{
    PageType = Card;
    SourceTable = "N12785 STDoc";
    SourceTableView = where("Doc Type" = filter(Order));
    AdditionalSearchTerms = 'target';
    layout { area(Content) { field("No."; Rec."No.") { } } }
}

codeunit 54785 "N12785 Search Terms"
{
    Subtype = Test;

    [Test]
    procedure Terms_Link()
    var
        Host: TestPage "N12785 STHost";
        Card: TestPage "N12785 STCard";
    begin
        Open(Host);
        Card.Trap();
        Host.Linked.Invoke();
        Error('no <%1>', Card."No.".Value());
    end;

    [Test]
    procedure Terms_OnRec()
    var
        Host: TestPage "N12785 STHost";
        Card: TestPage "N12785 STCard";
    begin
        Open(Host);
        Card.Trap();
        Host.OnRec.Invoke();
        Error('no <%1>', Card."No.".Value());
    end;

    [Test]
    procedure Terms_View()
    var
        Host: TestPage "N12785 STHost";
        Card: TestPage "N12785 STCard";
    begin
        Open(Host);
        Card.Trap();
        Host.Viewed.Invoke();
        Error('no <%1>', Card."No.".Value());
    end;

    local procedure Open(var Host: TestPage "N12785 STHost")
    var
        Doc: Record "N12785 STDoc";
    begin
        Doc."Doc Type" := Doc."Doc Type"::Order;
        Doc."No." := 'A';
        Doc.Insert();
        Host.OpenEdit();
        Host.GoToRecord(Doc);
    end;
}
