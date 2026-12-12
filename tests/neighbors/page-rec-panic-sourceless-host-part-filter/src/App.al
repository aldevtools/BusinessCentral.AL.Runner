table 50800 "PRP Row" { fields { field(1; Id; Integer) { } field(2; Msg; Text[30]) { } } keys { key(PK; Id) { } } }

page 50801 "PRP Lines Part"
{
    PageType = ListPart; SourceTable = "PRP Row"; UsageCategory = None;
    layout { area(Content) { repeater(R) { field(IdCtl; Rec.Id) { ApplicationArea = All; trigger OnValidate() begin Rec.SetFilter(Id, '>=2'); CurrPage.Update(false); end; } field(MsgCtl; Rec.Msg) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(Narrow) { ApplicationArea = All; trigger OnAction() begin Rec.SetFilter(Id, '>=2'); CurrPage.Update(false); end; } } }
}

page 50802 "PRP Sourceless Host"
{
    PageType = Card; UsageCategory = None;
    layout { area(Content) { part(Lines; "PRP Lines Part") { ApplicationArea = All; } } }
}

page 50803 "PRP Sourceless Plain Host"
{
    PageType = Card; UsageCategory = None;
    layout { area(Content) { part(Lines; "PRP Lines Part") { ApplicationArea = All; } } }
}

codeunit 50805 "PRP Part Filter Tests"
{
    Subtype = Test;

    local procedure Seed()
    var Row: Record "PRP Row";
    begin
        Row.DeleteAll(); Row.Id := 1; Row.Msg := 'a'; Row.Insert(); Row.Id := 2; Row.Msg := 'b'; Row.Insert(); Row.Id := 3; Row.Msg := 'c'; Row.Insert();
    end;

    [Test]
    procedure PartAction_Update_ThenTestFilter()
    var Host: TestPage "PRP Sourceless Host";
    begin
        Seed(); Host.OpenEdit(); Host.Lines.Narrow.Invoke(); Host.Lines.Filter.SetFilter(Id, '1..2'); Host.Close();
    end;

    [Test]
    procedure PartOnValidate_Update_ThenTestFilter()
    var Host: TestPage "PRP Sourceless Host";
    begin
        Seed(); Host.OpenEdit(); Host.Lines.First(); Host.Lines.IdCtl.SetValue(2); Host.Lines.Filter.SetFilter(Id, '1..2'); Host.Close();
    end;

    [Test]
    procedure TestFilterOnly_NoPartUpdate()
    var Host: TestPage "PRP Sourceless Plain Host";
    begin
        Seed(); Host.OpenEdit(); Host.Lines.Filter.SetFilter(Id, '1..2'); Host.Close();
    end;

    [Test]
    procedure PartAction_Update_NoTestFilter()
    var Host: TestPage "PRP Sourceless Host";
    begin
        Seed(); Host.OpenEdit(); Host.Lines.Narrow.Invoke(); Host.Close();
    end;
}
