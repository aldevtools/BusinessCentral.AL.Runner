// The row holds 0.000000000000000013. A RunPageLink hands its 19-decimal value rounded to 18 decimals and finds it; a SubPageLink
// part compares its 28-decimal value cut to 20 decimals and finds 0.00000000000000001267.
table 97994 "NB DKY Link Target"
{
    fields { field(1; Id; Integer) { } field(2; V; Decimal) { } }
    keys { key(PK; Id) { } }
}
page 97995 "NB DKY Link List"
{
    PageType = List;
    SourceTable = "NB DKY Link Target";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
}
page 97996 "NB DKY Link Part"
{
    PageType = ListPart;
    SourceTable = "NB DKY Link Target";
    layout { area(Content) { repeater(R) { field(Id; Rec.Id) { ApplicationArea = All; } } } }
}
page 97997 "NB DKY Link Host"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            part(Lines; "NB DKY Link Part") { ApplicationArea = All; SubPageLink = V = const(0.0000000000000000126799999999); }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Show) { ApplicationArea = All; RunObject = page "NB DKY Link List"; RunPageLink = V = const(0.0000000000000000126); }
        }
    }
}
codeunit 97998 "NB DKY Link Tests"
{
    Subtype = Test;

    local procedure Seed()
    var T: Record "NB DKY Link Target";
    begin
        T.DeleteAll();
        T.Id := 2; T.V := 0.000000000000000013; T.Insert();
        T.Id := 4; T.V := 0.00000000000000001267; T.Insert();
        Commit();
    end;

    [Test]
    procedure RunPageLink_NineteenDecimals_ReadAsEighteen()
    var Host: TestPage "NB DKY Link Host"; List: TestPage "NB DKY Link List";
    begin
        Seed();
        Host.OpenView();
        List.Trap();
        Host.Show.Invoke();
        if not List.First() then Error('no row');
        if List.Id.Value() <> '2' then Error('row %1', List.Id.Value());
    end;

    [Test]
    procedure SubPageLink_TwentyEightDecimals_NoKey()
    var Host: TestPage "NB DKY Link Host";
    begin
        Seed();
        Host.OpenView();
        if not Host.Lines.First() then Error('no row');
        if Host.Lines.Id.Value() <> '4' then Error('row %1', Host.Lines.Id.Value());
    end;
}
