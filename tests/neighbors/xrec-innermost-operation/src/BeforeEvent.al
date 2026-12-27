// A subscriber of the table's OnBeforeValidateEvent calls the table procedure (al-runner issue 10591): of the one Validate, and of
// one that another field's OnValidate starts. Both pass on BC 28.5 (standalone app, the same objects).
table 50114 "XN Before Line"
{
    DataClassification = CustomerContent;
    InherentPermissions = RIMD;
    InherentEntitlements = RIMD;
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; Quantity; Decimal) { }
        field(3; "Seen xRec Quantity"; Decimal) { }
        field(4; "Unit Code"; Code[10])
        {
            trigger OnValidate()
            begin
                Validate(Quantity, 7);
            end;
        }
    }
    keys { key(PK; "Entry No.") { Clustered = true; } }

    procedure ReadXRec()
    begin
        "Seen xRec Quantity" := xRec.Quantity;
    end;
}

codeunit 50115 "XN Before Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"XN Before Line", 'OnBeforeValidateEvent', Quantity, false, false)]
    local procedure OnBeforeValidateQuantity(var Rec: Record "XN Before Line"; var xRec: Record "XN Before Line"; CurrFieldNo: Integer)
    begin
        Rec.ReadXRec();
    end;
}

codeunit 50116 "XN Before Tests"
{
    Subtype = Test;

    [Test]
    procedure B1_ValidateFromTest()
    var
        Line: Record "XN Before Line";
    begin
        Prepare(Line);
        Line.Validate(Quantity, 7);
        Check(Line);
    end;

    [Test]
    procedure B2_ValidateFromAnotherFieldTrigger()
    var
        Line: Record "XN Before Line";
    begin
        Prepare(Line);
        Line.Validate("Unit Code", 'PCS');
        Check(Line);
    end;

    local procedure Prepare(var Line: Record "XN Before Line")
    begin
        Line.DeleteAll();
        Line.Init();
        Line."Entry No." := 1;
        Line.Quantity := 5;
        Line.Insert();
    end;

    local procedure Check(Line: Record "XN Before Line")
    begin
        if Line."Seen xRec Quantity" <> 5 then
            Error('xRec.Quantity inside the procedure: %1 (expected 5)', Line."Seen xRec Quantity");
    end;
}
