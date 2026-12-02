tableextension 50410 "Repro XRec Line Ext" extends "Repro XRec Line"
{
    fields
    {
        field(50410; "Ext Profile Code"; Code[20])
        {
            DataClassification = CustomerContent;
        }
    }

    procedure ExtProc()
    begin
        Rec."Proc Ran" := true;
        Rec."Seen xRec Profile" := xRec."Profile Code";
    end;

    procedure ExtProcReadsExtField()
    begin
        Rec."Proc Ran" := true;
        Rec."Seen xRec Profile" := xRec."Ext Profile Code";
    end;

    procedure SetExtProfileThroughCodeunit()
    var
        Setter: Codeunit "Repro XRec Setter";
    begin
        Setter.SetExtProfile(Rec);
    end;
}

codeunit 50413 "Repro XRec Setter"
{
    procedure SetExtProfile(var Line: Record "Repro XRec Line")
    begin
        Line."Ext Profile Code" := 'NEW';
    end;

    procedure ValidateQty(var Line: Record "Repro XRec Line")
    begin
        Line.Validate(Qty, 2);
    end;
}

codeunit 50411 "Repro XRec Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"Repro XRec Line", 'OnAfterValidateEvent', 'No.', false, false)]
    local procedure OnAfterValidateNo(var Rec: Record "Repro XRec Line"; var xRec: Record "Repro XRec Line"; CurrFieldNo: Integer)
    begin
        Helper(Rec, xRec);
    end;

    local procedure Helper(var Line: Record "Repro XRec Line"; var xLine: Record "Repro XRec Line")
    var
        Setter: Codeunit "Repro XRec Setter";
    begin
        case Line.Route of
            4:
                // baseline: the shape that runs on edge since PR 9063
                Line.ExtProc();
            5:
                // the procedure reads a table extension field of xRec
                begin
                    Line."Ext Profile Code" := 'NEW';
                    Line.ExtProcReadsExtField();
                end;
            6:
                // a codeunit changes the record (var) before the call
                begin
                    Setter.SetExtProfile(Line);
                    Line.ExtProc();
                end;
            7:
                // another table extension procedure passes Rec to a codeunit before the call
                begin
                    Line.SetExtProfileThroughCodeunit();
                    Line.ExtProc();
                end;
            8:
                // a codeunit validates another field of the record before the call
                begin
                    Setter.ValidateQty(Line);
                    Line.ExtProc();
                end;
            9:
                // 7 and 5 together
                begin
                    Line.SetExtProfileThroughCodeunit();
                    Line.ExtProcReadsExtField();
                end;
            10:
                // neighbor: Init then Modify, an order no cell measures
                begin
                    Line.Init();
                    Line.Modify();
                    Line.ExtProc();
                end;
            11:
                // neighbor: Validate, Modify, Get, a measured order (AssignValidateModifyGet)
                begin
                    Setter.ValidateQty(Line);
                    Line.Modify();
                    Line.Get(Line."Entry No.");
                    Line.ExtProc();
                end;
            12:
                // neighbor: Find, a touch no cell measures
                begin
                    Line.Find('=');
                    Line.ExtProc();
                end;
            13:
                // neighbor: Delete then Insert, a measured two-step sequence
                begin
                    Line.Delete();
                    Line.Insert();
                    Line.ExtProc();
                end;
            14:
                // neighbor: a Validate without a value
                begin
                    Line.Validate(Qty);
                    Line.ExtProc();
                end;
            15:
                // neighbor: Modify then Init, an order no cell measures
                begin
                    Line.Modify();
                    Line.Init();
                    Line.ExtProc();
                end;
            16:
                // neighbor: three Validates, a count no cell measures
                begin
                    Setter.ValidateQty(Line);
                    Setter.ValidateQty(Line);
                    Setter.ValidateQty(Line);
                    Line.ExtProc();
                end;
            17:
                // neighbor: Init, Modify, Validate, a measured order
                begin
                    Line.Init();
                    Line.Modify();
                    Setter.ValidateQty(Line);
                    Line.ExtProc();
                end;
        end;
    end;
}

codeunit 50412 "Repro XRec Variant Tests"
{
    Subtype = Test;

    [Test]
    procedure V0_Baseline()
    begin
        RunRoute(4, 0);
    end;

    [Test]
    procedure V1_ProcReadsExtFieldOfXRec()
    begin
        RunRoute(5, 0);
    end;

    [Test]
    procedure V2_CodeunitChangesRecordFirst()
    begin
        RunRoute(6, 0);
    end;

    [Test]
    procedure V3_ExtProcPassesRecToCodeunitFirst()
    begin
        RunRoute(7, 0);
    end;

    [Test]
    procedure V4_CodeunitValidatesOtherFieldFirst()
    begin
        RunRoute(8, 0);
    end;

    [Test]
    procedure V5_FieldTriggerCallsInit()
    begin
        RunRoute(4, 1);
    end;

    [Test]
    procedure V6_FieldTriggerValidatesOtherField()
    begin
        RunRoute(4, 2);
    end;

    [Test]
    procedure V7_ExtProcPassesRecThenReadsExtField()
    begin
        RunRoute(9, 0);
    end;

    [Test]
    procedure N1_InitThenModify()
    begin
        RunRoute(10, 0);
    end;

    [Test]
    procedure N2_ValidateModifyGet()
    begin
        RunRoute(11, 0);
    end;

    [Test]
    procedure N3_Find()
    begin
        RunRoute(12, 0);
    end;

    [Test]
    procedure N4_DeleteThenInsert()
    begin
        RunRoute(13, 0);
    end;

    [Test]
    procedure N5_ValidateWithoutValue()
    begin
        RunRoute(14, 0);
    end;

    [Test]
    procedure N6_ModifyThenInit()
    begin
        RunRoute(15, 0);
    end;

    [Test]
    procedure N7_ThreeValidates()
    begin
        RunRoute(16, 0);
    end;

    [Test]
    procedure N8_InitModifyValidate()
    begin
        RunRoute(17, 0);
    end;

    local procedure RunRoute(NewRoute: Integer; TriggerMode: Integer)
    var
        Line: Record "Repro XRec Line";
    begin
        Line.DeleteAll();
        Line.Init();
        Line."Entry No." := 1;
        Line."No." := 'X';
        Line."Profile Code" := 'OLD';
        Line."Ext Profile Code" := 'OLD';
        Line.Route := NewRoute;
        Line."Trigger Mode" := TriggerMode;
        Line.Insert();

        Line.Validate("No.", 'Y');

        if not Line."Proc Ran" then
            Error('The procedure did not run.');
        if Line."Seen xRec Profile" <> 'OLD' then
            Error('xRec value inside the procedure: ''%1'' (expected OLD, the before-image of the running Validate)', Line."Seen xRec Profile");
    end;
}
