// Neighbors of records/xrec_route_cells.rs `codeunit_validate_steps`: a codeunit the field trigger calls with Rec by var runs
// completed Validates of other fields (whatever their triggers ran), a table procedure below it validates and assigns Rec,
// then the codeunit calls a table procedure that reads xRec. Each other own-level step keeps main's answer.
table 51740 "NWX Steps"
{
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Ref; Text[30])
        {
            trigger OnValidate()
            var
                Mgt: Codeunit "NWX Steps Mgt";
            begin
                Mgt.Run(Rec);
            end;
        }
        field(3; Item; Text[30])
        {
            trigger OnValidate()
            var
                Tmp: Record "NWX Steps";
            begin
                Tmp := Rec;
                Rec := Tmp;
                Validate(Price, 7);
            end;
        }
        field(4; Price; Decimal) { }
        field(5; Mode; Integer) { }
    }

    procedure UpdatePrice()
    var
        Tmp: Record "NWX Steps";
    begin
        Validate(Price);
        Tmp := Rec;
        Rec := Tmp;
    end;

    procedure ReadX()
    var
        Log: Codeunit "NWX Log";
    begin
        Log.Put(xRec.Ref + '/' + xRec.Item);
    end;
}

tableextension 51741 "NWX Steps Ext" extends "NWX Steps"
{
    procedure ExtValidate()
    begin
        Validate(Price, 3);
    end;
}

codeunit 51742 "NWX Steps Mgt"
{
    procedure Run(var R: Record "NWX Steps")
    var
        Tmp: Record "NWX Steps";
    begin
        case R.Mode of
            1:
                R.Validate(Item, 'i1');
            2:
                begin
                    R.Validate(Item, 'i1');
                    R.UpdatePrice();
                end;
            3:
                begin
                    Tmp := R;
                    R := Tmp;
                end;
            4:
                begin
                    R.Validate(Item, 'i1');
                    R.Modify();
                end;
            5:
                begin
                    R.Validate(Item, 'i1');
                    R.ExtValidate();
                end;
            6:
                R.Validate(Item);
        end;
        R.ReadX();
    end;
}

codeunit 51743 "NWX Steps Help"
{
    var
        Log: Codeunit "NWX Log";

    procedure Row(var R: Record "NWX Steps"; Mode: Integer)
    begin
        Log.Reset();
        R.DeleteAll();
        R.Init();
        R."No." := 'A';
        R.Ref := 'r0';
        R.Item := 'i0';
        R.Mode := Mode;
        R.Insert();
    end;

    procedure ResetLog()
    begin
        Log.Reset();
    end;

    procedure Expect(Want: Text)
    begin
        if Log.Value() <> Want then
            Error('xRec read %1, expected %2', Log.Value(), Want);
    end;
}

codeunit 51739 "NWX Steps Inner Nests"
{
    Subtype = Test;

    var
        H: Codeunit "NWX Steps Help";

    [Test]
    procedure CodeunitValidate_InnerTriggerAssignsRecAndNests()
    var
        R: Record "NWX Steps";
    begin
        H.Row(R, 1);
        R.Validate(Ref, 'r1');
        H.Expect('r0/i0');
    end;
}

codeunit 51744 "NWX Steps Table Proc"
{
    Subtype = Test;

    var
        H: Codeunit "NWX Steps Help";

    [Test]
    procedure CodeunitValidate_ThenTableProcValidatesAndAssigns()
    var
        R: Record "NWX Steps";
    begin
        H.Row(R, 2);
        R.Validate(Ref, 'r1');
        H.Expect('r0/i0');
    end;
}

codeunit 51745 "NWX Steps Assigns"
{
    Subtype = Test;

    var
        H: Codeunit "NWX Steps Help";

    [Test]
    procedure CodeunitAssignsRec()
    var
        R: Record "NWX Steps";
    begin
        H.Row(R, 3);
        R.Validate(Ref, 'r1');
        H.Expect('r0/i0');
    end;
}

codeunit 51746 "NWX Steps Modify"
{
    Subtype = Test;

    var
        H: Codeunit "NWX Steps Help";

    [Test]
    procedure CodeunitValidate_ThenModify()
    var
        R: Record "NWX Steps";
    begin
        H.Row(R, 4);
        R.Validate(Ref, 'r1');
        H.Expect('r0/i0');
    end;
}

codeunit 51747 "NWX Steps Ext Proc"
{
    Subtype = Test;

    var
        H: Codeunit "NWX Steps Help";

    [Test]
    procedure CodeunitValidate_ThenExtProcValidates()
    var
        R: Record "NWX Steps";
    begin
        H.Row(R, 5);
        R.Validate(Ref, 'r1');
        H.Expect('r0/i0');
    end;
}

codeunit 51748 "NWX Steps No Value"
{
    Subtype = Test;

    var
        H: Codeunit "NWX Steps Help";

    [Test]
    procedure CodeunitValidateWithoutValue()
    var
        R: Record "NWX Steps";
    begin
        H.Row(R, 6);
        R.Validate(Ref, 'r1');
        H.Expect('r0/i0');
    end;
}

codeunit 51749 "NWX Steps Try"
{
    Subtype = Test;

    var
        H: Codeunit "NWX Steps Help";

    [TryFunction]
    local procedure TryValidate(var R: Record "NWX Steps")
    begin
        R.Validate(Ref, 'r1');
    end;

    [Test]
    procedure CodeunitValidate_FromTryFunction()
    var
        R: Record "NWX Steps";
    begin
        H.Row(R, 1);
        if not TryValidate(R) then
            Error(GetLastErrorText());
        H.Expect('r0/i0');
    end;
}
