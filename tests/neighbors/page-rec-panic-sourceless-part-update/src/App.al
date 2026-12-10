table 50800 "PRP Row" { fields { field(1; Id; Integer) { } field(2; Msg; Text[30]) { } } keys { key(PK; Id) { } } }

page 50801 "PRP Fact Part"
{
    PageType = CardPart; UsageCategory = None;
    layout { area(Content) { field(NoteCtl; Note) { ApplicationArea = All; } } }
    var Note: Text[30];
    procedure Bump() begin Note := 'bumped'; CurrPage.Update(false); end;
}

page 50802 "PRP Host Card"
{
    PageType = Card; SourceTable = "PRP Row"; UsageCategory = None;
    layout
    {
        area(Content)
        {
            field(MsgCtl; Rec.Msg) { ApplicationArea = All; trigger OnValidate() begin CurrPage.Fact.Page.Bump(); end; }
        }
        area(FactBoxes) { part(Fact; "PRP Fact Part") { ApplicationArea = All; } }
    }
    actions { area(Processing) { action(CallPart) { ApplicationArea = All; trigger OnAction() begin CurrPage.Fact.Page.Bump(); end; } } }
}

page 50803 "PRP Host Seen"
{
    PageType = Card; SourceTable = "PRP Row"; UsageCategory = None;
    layout { area(Content) { field(MsgCtl; Rec.Msg) { ApplicationArea = All; } } area(FactBoxes) { part(Fact; "PRP Fact Part") { ApplicationArea = All; } } }
    actions { area(Processing) { action(Plain) { ApplicationArea = All; trigger OnAction() begin end; } } }
}

pageextension 50804 "PRP Host Seen Ext" extends "PRP Host Seen"
{
    actions { addlast(Processing) { action(Arm) { ApplicationArea = All; trigger OnAction() begin Ran := true; CurrPage.Update(false); end; } } }
    var Ran: Boolean;
    trigger OnAfterGetCurrRecord() begin if Ran then CurrPage.Fact.Page.Bump(); end;
}

codeunit 50805 "PRP Part Update Tests 1"
{
    Subtype = Test;

    local procedure Seed()
    var Row: Record "PRP Row";
    begin
        Row.DeleteAll(); Row.Id := 1; Row.Msg := 'a'; Row.Insert();
    end;

    [Test]
    procedure HostAction_PartProcedure_UpdateFalse()
    var Host: TestPage "PRP Host Card";
    begin
        Seed(); Host.OpenEdit(); Host.CallPart.Invoke(); Host.Close();
    end;
}

codeunit 50806 "PRP Part Update Tests 2"
{
    Subtype = Test;

    local procedure Seed()
    var Row: Record "PRP Row";
    begin
        Row.DeleteAll(); Row.Id := 1; Row.Msg := 'a'; Row.Insert();
    end;

    [Test]
    procedure HostControlOnValidate_PartProcedure_UpdateFalse()
    var Host: TestPage "PRP Host Card";
    begin
        Seed(); Host.OpenEdit(); Host.MsgCtl.SetValue('b'); Host.Close();
    end;
}

codeunit 50807 "PRP Part Update Tests 3"
{
    Subtype = Test;

    local procedure Seed()
    var Row: Record "PRP Row";
    begin
        Row.DeleteAll(); Row.Id := 1; Row.Msg := 'a'; Row.Insert();
    end;

    [Test]
    procedure HostOnAfterGetCurrRecord_PartProcedure_WhileActionRuns()
    var Host: TestPage "PRP Host Seen";
    begin
        Seed(); Host.OpenEdit(); Host.Arm.Invoke(); Host.Close();
    end;
}

codeunit 50808 "PRP Part Update Tests 4"
{
    Subtype = Test;

    local procedure Seed()
    var Row: Record "PRP Row";
    begin
        Row.DeleteAll(); Row.Id := 1; Row.Msg := 'a'; Row.Insert();
    end;

    [Test]
    procedure HostAction_NoPartCall_NoUpdate()
    var Host: TestPage "PRP Host Seen";
    begin
        Seed(); Host.OpenEdit(); Host.Plain.Invoke(); Host.Close();
    end;
}

