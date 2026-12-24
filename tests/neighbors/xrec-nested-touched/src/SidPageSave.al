// Neighbor rows of a row a test page saves while its OnModifyRecord assigns another SystemId: the SystemId error is a rule of
// a Modify or Rename statement of AL code, so a page save keeps main's answer (al-runner issue 11381 holds what BC shows).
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

// The same SystemId assigned by a table trigger, for the writes of AL code that are and are not a Modify or Rename statement.
table 50160 "XSP Trig Row"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; K; Code[20]) { }
        field(2; Val; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
    trigger OnModify()
    begin
        Rec.SystemId := CreateGuid();
    end;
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
    procedure CardNext_KeepsMain()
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
    procedure CardPrevious_KeepsMain()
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
    procedure CardAction_KeepsMain()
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
    procedure CardTypedKey_CloseKeepsMain()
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
    procedure ListNext_KeepsMain()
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

    local procedure SeedTrig(var Row: Record "XSP Trig Row")
    begin
        Row.DeleteAll();
        Row.K := 'R1';
        Row.Insert();
        Row.Get('R1');
    end;

    [Test]
    procedure ModifyAllTrue_KeepsMain()
    var
        Row: Record "XSP Trig Row";
    begin
        SeedTrig(Row);
        Row.ModifyAll(Val, 'all', true);
        Row.Get('R1');
        Error('OBS %1', Row.Val);
    end;

    [Test]
    procedure RecordRefModify_RaisesSystemId()
    var
        Row: Record "XSP Trig Row";
        Ref: RecordRef;
    begin
        SeedTrig(Row);
        Ref.GetTable(Row);
        Ref.Modify(true);
        Error('OBS no error');
    end;
}
