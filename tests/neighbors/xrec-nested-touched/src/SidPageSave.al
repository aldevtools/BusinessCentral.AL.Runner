// Neighbor rows of a test page save that raises the SystemId error (xrec-copy-at-call, corpus PR 2555 StepSave_*): a step
// or an action holds it, a typed key keeps main's refusal because the row of the save is not stored, and a List's Next is
// not a held step.
table 50150 "XSP Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; K; Code[20]) { }
        field(2; Val; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
}

page 50150 "XSP Card"
{
    PageType = Card;
    SourceTable = "XSP Row";
    layout
    {
        area(Content)
        {
            field(K; Rec.K) { ApplicationArea = All; }
            field(Val; Rec.Val) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Act)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Error('the action ran');
                end;
            }
        }
    }
    trigger OnModifyRecord(): Boolean
    begin
        Rec.SystemId := CreateGuid();
    end;
}

page 50151 "XSP List"
{
    PageType = List;
    SourceTable = "XSP Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(K; Rec.K) { ApplicationArea = All; }
                field(Val; Rec.Val) { ApplicationArea = All; }
            }
        }
    }
    trigger OnModifyRecord(): Boolean
    begin
        Rec.SystemId := CreateGuid();
    end;
}

codeunit 50150 "XSP Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        Row: Record "XSP Row";
    begin
        Row.DeleteAll();
        Row.K := 'R1';
        Row.Insert();
        Row.K := 'R3';
        Row.Insert();
    end;

    [Test]
    procedure CardNext_HoldsSystemIdError()
    var
        Card: TestPage "XSP Card";
        Answer: Boolean;
    begin
        Seed();
        Card.OpenEdit();
        Card.GoToKey('R1');
        Card.Val.SetValue('pg');
        Answer := Card.Next();
        Error('OBS %1 %2 %3', Answer, Card.ValidationErrorCount(), GetLastErrorCode());
    end;

    [Test]
    procedure CardPrevious_HoldsSystemIdError()
    var
        Card: TestPage "XSP Card";
        Answer: Boolean;
    begin
        Seed();
        Card.OpenEdit();
        Card.GoToKey('R3');
        Card.Val.SetValue('pg');
        Answer := Card.Previous();
        Error('OBS %1 %2 %3', Answer, Card.ValidationErrorCount(), GetLastErrorCode());
    end;

    [Test]
    procedure CardAction_HoldsSystemIdError()
    var
        Card: TestPage "XSP Card";
    begin
        Seed();
        Card.OpenEdit();
        Card.GoToKey('R1');
        Card.Val.SetValue('pg');
        Card.Act.Invoke();
        Error('OBS %1 %2', Card.ValidationErrorCount(), GetLastErrorCode());
    end;

    [Test]
    procedure CardTypedKey_CloseKeepsRefusal()
    var
        Card: TestPage "XSP Card";
    begin
        Seed();
        Card.OpenEdit();
        Card.GoToKey('R1');
        Card.Val.SetValue('pg');
        Card.K.SetValue('R2');
        Card.Close();
        Error('OBS %1', GetLastErrorCode());
    end;

    [Test]
    procedure ListNext_DoesNotHold()
    var
        List: TestPage "XSP List";
    begin
        Seed();
        List.OpenEdit();
        List.GoToKey('R1');
        List.Val.SetValue('pg');
        List.Next();
        Error('OBS %1 %2', List.ValidationErrorCount(), GetLastErrorCode());
    end;
}
