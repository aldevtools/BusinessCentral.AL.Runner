tableextension 54930 "NB92 Row Ext" extends "NB92 Row"
{
    fields
    {
        modify(M)
        {
            trigger OnBeforeValidate()
            begin
                Trace += '(';
            end;

            trigger OnAfterValidate()
            begin
                Trace += ')';
            end;
        }
        field(54930; X; Integer)
        {
            trigger OnValidate()
            begin
                Trace += 'T';
            end;
        }
    }
}

page 54931 "NB92 Card"
{
    PageType = Card;
    SourceTable = "NB92 Row";

    layout
    {
        area(Content)
        {
            field(K; Rec.K) { ApplicationArea = All; }
            field(LongName; Rec.Q) { ApplicationArea = All; }
            field(Trace; Rec.Trace) { ApplicationArea = All; }
        }
    }
}

// Its own table: the only validate subscriber is on a one-character field.
table 54936 "NB92 Filter Row"
{
    fields
    {
        field(1; K; Code[10]) { }
        field(2; Q; Integer) { }
        field(3; Name; Text[20]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

codeunit 54937 "NB92 Filter Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"NB92 Filter Row", 'OnBeforeValidateEvent', 'Q', false, false)]
    local procedure BeforeQ(var Rec: Record "NB92 Filter Row")
    begin
        Error('one-char subscriber ran');
    end;
}

page 54935 "NB92 List"
{
    PageType = List;
    SourceTable = "NB92 Filter Row";
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(NameFilter; NameFilter)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        Rec.SetRange(Name, NameFilter);
                        // A header filter on a field outside the key, then a fresh line of the new view.
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Rows)
            {
                field(K; Rec.K) { ApplicationArea = All; }
                field(LongName; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Name, 'NONE');
    end;

    trigger OnAfterGetRecord()
    begin
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    var
        NameFilter: Code[10];
}

codeunit 54932 "NB92 Static Subscribers"
{
    [EventSubscriber(ObjectType::Table, Database::"NB92 Row", 'OnBeforeValidateEvent', 'Q', false, false)]
    local procedure BeforeQ(var Rec: Record "NB92 Row"; var xRec: Record "NB92 Row"; CurrFieldNo: Integer)
    begin
        Rec.Trace += 'B' + Format(CurrFieldNo);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NB92 Row", 'OnAfterValidateEvent', 'Q', false, false)]
    local procedure AfterQ(var Rec: Record "NB92 Row")
    begin
        Rec.Trace += 'A';
    end;

    [EventSubscriber(ObjectType::Table, Database::"NB92 Row", 'OnBeforeValidateEvent', 'QQ', false, false)]
    local procedure BeforeQQ(var Rec: Record "NB92 Row")
    begin
        Rec.Trace += 'B';
    end;

    [EventSubscriber(ObjectType::Table, Database::"NB92 Row", 'OnBeforeValidateEvent', 'X', false, false)]
    local procedure BeforeX(var Rec: Record "NB92 Row")
    begin
        Rec.Trace += 'B';
    end;

    [EventSubscriber(ObjectType::Table, Database::"NB92 Row", 'OnBeforeValidateEvent', '𝔸', false, false)]
    local procedure BeforeSupplementary(var Rec: Record "NB92 Row")
    begin
        Rec.Trace += 'B';
    end;
}

codeunit 54933 "NB92 Manual Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"NB92 Row", 'OnAfterValidateEvent', 'X', false, false)]
    local procedure AfterX(var Rec: Record "NB92 Row")
    begin
        Error('one-char subscriber ran');
    end;
}

codeunit 54934 "NB92 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure CodeValidateValueOneChar()
    var
        Row: Record "NB92 Row";
    begin
        Row.Validate(Q, 7);
        Check(Row, 'T');
    end;

    [Test]
    procedure CodeValidateNoValueOneChar()
    var
        Row: Record "NB92 Row";
    begin
        Row.Validate(Q);
        Check(Row, 'T');
    end;

    [Test]
    procedure CodeValidateTwoChars()
    var
        Row: Record "NB92 Row";
    begin
        Row.Validate(QQ, 7);
        Check(Row, 'BT');
    end;

    [Test]
    procedure FieldRefValidateValueOneChar()
    var
        Row: Record "NB92 Row";
        Ref: RecordRef;
        FldRef: FieldRef;
    begin
        Ref.GetTable(Row);
        FldRef := Ref.Field(Row.FieldNo(Q));
        FldRef.Validate(7);
        Ref.SetTable(Row);
        Check(Row, 'T');
    end;

    [Test]
    procedure FieldRefValidateNoValueOneChar()
    var
        Row: Record "NB92 Row";
        Ref: RecordRef;
        FldRef: FieldRef;
    begin
        Ref.GetTable(Row);
        FldRef := Ref.Field(Row.FieldNo(Q));
        FldRef.Validate();
        Ref.SetTable(Row);
        Check(Row, 'T');
    end;

    [Test]
    procedure TemporaryRecordOneChar()
    var
        Row: Record "NB92 Row" temporary;
    begin
        Row.Validate(Q, 7);
        if Row.Trace <> 'T' then
            Error('trace %1', Row.Trace);
    end;

    [Test]
    procedure TestPageSetValueOneCharLongControlName()
    var
        Card: TestPage "NB92 Card";
    begin
        Card.OpenNew();
        Card.K.SetValue('A');
        Card.LongName.SetValue(7);
        if Card.Trace.Value() <> 'T' then
            Error('trace %1', Card.Trace.Value());
        Card.Close();
    end;

    [Test]
    procedure ExtensionFieldOfAnotherAppsTableOneChar()
    var
        Row: Record "NB92 Row";
    begin
        Row.Validate(X, 7);
        Check(Row, 'T');
    end;

    [Test]
    procedure BoundManualSubscriberOneChar()
    var
        Row: Record "NB92 Row";
        Manual: Codeunit "NB92 Manual Subscriber";
    begin
        BindSubscription(Manual);
        Row.Validate(X, 7);
        Check(Row, 'T');
    end;

    [Test]
    procedure ModifyTriggersOneCharNoSubscriber()
    var
        Row: Record "NB92 Row";
    begin
        Row.Validate(M, 7);
        Check(Row, '(T)');
    end;

    [Test]
    procedure SupplementaryPlaneNameKeepsTheEvents()
    var
        Row: Record "NB92 Row";
    begin
        Row.Validate("𝔸", 7);
        Check(Row, 'BT');
    end;

    [Test]
    procedure TypeIntoAnotherFieldAfterAHeaderFilter()
    var
        Row: Record "NB92 Filter Row";
        List: TestPage "NB92 List";
    begin
        Row.K := 'F';
        Row.Name := 'F';
        Row.Insert();
        List.OpenEdit();
        List.NameFilter.SetValue('F');
        List.K.SetValue('x');
        List.Close();
    end;

    local procedure Check(Row: Record "NB92 Row"; Expected: Text)
    begin
        if Row.Trace <> Expected then
            Error('trace %1, expected %2', Row.Trace, Expected);
    end;
}
