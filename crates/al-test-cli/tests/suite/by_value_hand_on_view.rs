//! A record handed by value inside its own table (al-runner issue 8973), assumption `by-value-hand-on-view` (corpus PR 1604
//! record/filters/ByValueHandOnView.al and corpus PR 1729, open). Group A: Rec to a procedure of its own table. Group E: a
//! plain local of another table to a procedure of the same object. The views and callers these cells do not measure run
//! through `by-value-record-copy` where Business Central of the 27 and 28 series was measured for them, else they keep
//! main's refusal. Rec or xRec handed on from an OnValidate a `Record.Validate` statement started runs
//! on assumption `by-value-validate-hand-on` (corpus PRs 1604 and 2060; al-runner issue 10500), whatever code runs that
//! statement and whatever row the record holds.
//!
//! A test name that ends in `_Refused` or `_KeepsMain` is older than the measurement. The expected value is what counts.

use crate::record_copy_reports::{PASS, VIEW_REFUSED, check, run};

/// The refusal of two handlers of one kind on a test method.
const NOT_RUN_HANDLERS: &str = "are both Confirm handlers";

const HAND_ON: &str = r##"
table 50180 "HV Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Status; Integer) { }
        field(4; Mode; Integer)
        {
            trigger OnValidate()
            begin
                Helper();
            end;
        }
        field(5; Code; Code[10])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
        field(6; Code2; Code[10])
        {
            trigger OnValidate()
            begin
                TestField(Code2);
                Check(Rec);
            end;
        }
        field(7; Code3; Code[10])
        {
            trigger OnValidate()
            begin
                Check(xRec);
            end;
        }
        field(8; Code4; Code[10])
        {
            trigger OnValidate()
            begin
                if Confirm('Change?') then
                    Check(Rec);
            end;
        }
        field(9; "Attribute ID"; Integer) { }
        field(10; Code5; Code[10])
        {
            trigger OnValidate()
            begin
                TestField(Name);
                Check(Rec);
            end;
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByName; Name) { }
    }

    trigger OnInsert()
    begin
        Check(Rec);
    end;

    trigger OnModify()
    begin
        Check(xRec);
    end;

    procedure CallOwn()
    begin
        Check(Rec);
    end;

    procedure CallOwnXRec()
    begin
        Check(xRec);
    end;

    local procedure Helper()
    begin
        Check(Rec);
    end;

    local procedure Check(R: Record "HV Row")
    var
        Log: Codeunit "HV Log";
    begin
        Log.Put(Describe(R));
    end;

    procedure Describe(R: Record "HV Row"): Text
    begin
        exit('f={' + R.GetFilters() + '} n=' + Format(R.Count()) + ' key=' + R.CurrentKey() + ' asc=' + Format(R.Ascending()));
    end;

    // Group E from a table procedure: a local line in the view `Shape` names, handed to GetNext.
    procedure ApplyLocal(Shape: Integer): Text
    var
        L: Record "HV Line";
    begin
        case Shape of
            1:
                L.SetCurrentKey(Kind);
            2:
                L.Ascending(false);
            3:
                begin
                    L.SetCurrentKey(Kind);
                    L.Ascending(false);
                end;
        end;
        L.SetRange(Doc, 'D1');
        exit(GetNext(L));
    end;

    local procedure GetNext(L: Record "HV Line"): Text
    begin
        exit('f={' + L.GetFilters() + '} n=' + Format(L.Count()) + ' key=' + L.CurrentKey() + ' asc=' + Format(L.Ascending()));
    end;

    // An attribute on the caller or the callee: no cell has one (review of PR 9775, round 5).
    [TryFunction]
    procedure TryCallOwn()
    begin
        Check(Rec);
    end;

    procedure CallOwnTryCallee()
    begin
        if TryCheck(Rec) then;
    end;

    [TryFunction]
    local procedure TryCheck(R: Record "HV Row")
    var
        Log: Codeunit "HV Log";
    begin
        Log.Put('f={' + R.GetFilters() + '} n=' + Format(R.Count()) + ' key=' + R.CurrentKey() + ' asc=' + Format(R.Ascending()));
    end;

    [TryFunction]
    procedure TryApplyLocal()
    var
        L: Record "HV Line";
        Log: Codeunit "HV Log";
    begin
        L.SetRange(Doc, 'D1');
        Log.Put(GetNext(L));
    end;

    procedure ApplyLocalTryCallee()
    var
        L: Record "HV Line";
    begin
        L.SetRange(Doc, 'D1');
        if TryGetNext(L) then;
    end;

    [TryFunction]
    local procedure TryGetNext(L: Record "HV Line")
    var
        Log: Codeunit "HV Log";
    begin
        Log.Put('f={' + L.GetFilters() + '} n=' + Format(L.Count()) + ' key=' + L.CurrentKey() + ' asc=' + Format(L.Ascending()));
    end;
}

table 50181 "HV Line"
{
    fields { field(1; Doc; Code[10]) { } field(2; "Line No."; Integer) { } field(3; Kind; Code[10]) { } }
    keys
    {
        key(PK; Doc, "Line No.") { Clustered = true; }
        key(ByKind; Kind) { }
    }
}

tableextension 50182 "HV Row Ext" extends "HV Row"
{
    // Group E from a table extension procedure: a local line in the view `Shape` names, handed to ExtNext.
    procedure ExtApply(Shape: Integer): Text
    var
        L: Record "HV Line";
    begin
        case Shape of
            0:
                begin
                    L.SetRange(Doc, 'D1');
                    L.SetRange(Kind, 'K1');
                    L.Init();
                end;
            1:
                begin
                    L.FilterGroup(2);
                    L.SetRange(Doc, 'D1');
                    L.FilterGroup(0);
                end;
            2:
                begin
                    L.SetRange(Doc, 'D1');
                    L.FindFirst();
                end;
            3:
                begin
                    L.SetCurrentKey(Kind);
                    L.Ascending(false);
                    L.SetRange(Doc, 'D1');
                end;
        end;
        exit(ExtNext(L));
    end;

    local procedure ExtNext(L: Record "HV Line"): Text
    begin
        exit('f={' + L.GetFilters() + '} n=' + Format(L.Count()) + ' key=' + L.CurrentKey() + ' asc=' + Format(L.Ascending()));
    end;
}

table 50192 "HV Attr Row"
{
    fields
    {
        field(1; "Attribute ID"; Integer) { }
        field(2; Id; Integer) { }
        field(3; Name; Text[20]) { }
        field(4; Status; Integer) { }
        field(5; Code; Code[10])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
    }
    keys
    {
        key(PK; "Attribute ID", Id) { Clustered = true; }
    }

    trigger OnInsert()
    begin
        if Name = '' then
            Name := 'I';
    end;

    local procedure Check(R: Record "HV Attr Row")
    var
        Log: Codeunit "HV Log";
    begin
        Log.Put('f={' + R.GetFilters() + '} n=' + Format(R.Count()) + ' key=' + R.CurrentKey() + ' asc=' + Format(R.Ascending()));
    end;
}

page 50185 "HV Rows"
{
    PageType = List;
    SourceTable = "HV Attr Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Id; Rec.Id) { }
                field(Code; Rec.Code) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        AttributeID: Integer;
    begin
        if Rec.GetFilter("Attribute ID") <> '' then
            AttributeID := Rec.GetRangeMin("Attribute ID");
        if AttributeID <> 0 then begin
            Rec.FilterGroup(2);
            Rec.SetRange("Attribute ID", AttributeID);
            Rec.FilterGroup(0);
        end;
    end;
}

page 50193 "HV Rows Other Key"
{
    PageType = List;
    SourceTable = "HV Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Id; Rec.Id) { }
                field(Code; Rec.Code) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        AttributeID: Integer;
    begin
        if Rec.GetFilter("Attribute ID") <> '' then
            AttributeID := Rec.GetRangeMin("Attribute ID");
        if AttributeID <> 0 then begin
            Rec.FilterGroup(2);
            Rec.SetRange("Attribute ID", AttributeID);
            Rec.FilterGroup(0);
        end;
    end;
}

page 50191 "HV Rows Wider"
{
    PageType = List;
    SourceTable = "HV Attr Row";
    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(Id; Rec.Id) { }
                field(Code; Rec.Code) { }
            }
        }
    }

    trigger OnOpenPage()
    var
        AttributeID: Integer;
    begin
        if Rec.GetFilter("Attribute ID") <> '' then
            AttributeID := Rec.GetRangeMin("Attribute ID");
        if AttributeID <> 0 then begin
            Rec.FilterGroup(2);
            Rec.SetRange("Attribute ID", AttributeID);
            Rec.SetRange(Status, 0);
            Rec.FilterGroup(0);
        end;
    end;
}

codeunit 50186 "HV Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnRead(var R: Record "HV Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnValidateCode(var R: Record "HV Row")
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnCallOwn(var R: Record "HV Row")
    begin
    end;
}

codeunit 50187 "HV Subscriber"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"HV Publisher", 'OnRead', '', false, false)]
    local procedure ReadIn(var R: Record "HV Row")
    begin
        R.FindFirst();
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"HV Publisher", 'OnValidateCode', '', false, false)]
    local procedure ValidateIn(var R: Record "HV Row")
    begin
        R.Validate(Code, 'X');
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"HV Publisher", 'OnCallOwn', '', false, false)]
    local procedure CallOwnIn(var R: Record "HV Row")
    begin
        R.CallOwn();
    end;
}

// Raises the platform's OnAfterInsertEvent and OnAfterValidateEvent: their subscribers stand on no event frame.
table 50188 "HV Ev"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Note; Text[20]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

codeunit 50189 "HV Table Subscriber"
{
    [EventSubscriber(ObjectType::Table, Database::"HV Ev", 'OnAfterInsertEvent', '', false, false)]
    local procedure ValidateOnAfterInsert(var Rec: Record "HV Ev"; RunTrigger: Boolean)
    begin
        ReadAndValidate();
    end;

    [EventSubscriber(ObjectType::Table, Database::"HV Ev", 'OnAfterValidateEvent', 'Note', false, false)]
    local procedure ValidateOnAfterValidateNote(var Rec: Record "HV Ev"; var xRec: Record "HV Ev"; CurrFieldNo: Integer)
    var
        Row: Record "HV Row";
    begin
        Row.SetRange(Status, 0);
        Row.FindFirst();
        Row.Validate(Code, 'X');
    end;

    // A helper of a subscriber: the subscriber's frame is one below.
    local procedure ReadAndValidate()
    var
        Row: Record "HV Row";
    begin
        Row.SetRange(Status, 0);
        Row.FindFirst();
        Row.Validate(Code, 'X');
    end;
}

// A codeunit other than the test codeunit, called from the test method.
codeunit 50190 "HV Other"
{
    procedure ReadAndValidate()
    var
        Row: Record "HV Row";
    begin
        Row.SetRange(Status, 0);
        Row.FindFirst();
        Row.Validate(Code, 'X');
    end;
}

codeunit 50183 "HV Log"
{
    SingleInstance = true;
    var
        Last: Text;

    procedure Put(Value: Text)
    begin
        Last := Value;
    end;

    procedure Take(): Text
    begin
        exit(Last);
    end;
}

codeunit 50184 "HV Test"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HV Row";
        L: Record "HV Line";
        AR: Record "HV Attr Row";
    begin
        R.DeleteAll();
        L.DeleteAll();
        AR.DeleteAll();
        AddAttrRow(1);
        AddAttrRow(2);
        AddAttrRow(3);
        AddRow(1, 'C', 0);
        AddRow(2, 'B', 0);
        AddRow(3, 'A', 1);
        AddLine('D1', 10000, 'K1');
        AddLine('D1', 20000, 'K2');
        AddLine('D2', 10000, 'K1');
    end;

    local procedure AddRow(NewId: Integer; NewName: Text[20]; NewStatus: Integer)
    var
        R: Record "HV Row";
    begin
        R.Id := NewId;
        R.Name := NewName;
        R.Status := NewStatus;
        R."Attribute ID" := 1;
        R.Insert();
    end;

    local procedure AddAttrRow(NewId: Integer)
    var
        AR: Record "HV Attr Row";
    begin
        AR."Attribute ID" := 1;
        AR.Id := NewId;
        AR.Insert();
    end;

    local procedure AddLine(NewDoc: Code[10]; NewLineNo: Integer; NewKind: Code[10])
    var
        L: Record "HV Line";
    begin
        L.Doc := NewDoc;
        L."Line No." := NewLineNo;
        L.Kind := NewKind;
        L.Insert();
    end;

    local procedure Expect(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('%1', Got);
    end;

    local procedure ExpectLogged(Want: Text)
    var
        Log: Codeunit "HV Log";
    begin
        Expect(Log.Take(), Want);
    end;

    // Group A, measured: a global procedure of the table called from a codeunit (A_OwnProcedure_Proc_Group0FindFirst).
    [Test]
    procedure A_CallOwn_Group0_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.CallOwn();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [Test]
    procedure A_TryFunctionCaller_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.TryCallOwn();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [Test]
    procedure A_TryFunctionCallee_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.CallOwnTryCallee();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [Test]
    procedure E_TryFunctionCaller_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        R.TryApplyLocal();
        ExpectLogged('f={} n=3 key=Doc,Line No. asc=Yes');
    end;

    [Test]
    procedure E_TryFunctionCallee_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        R.ApplyLocalTryCallee();
        ExpectLogged('f={} n=3 key=Doc,Line No. asc=Yes');
    end;

    // xRec handed on from the field's own OnValidate (probe cell R02 of runner issue 8973, assumption `by-value-hand-on-view`).
    [Test]
    procedure A_XRecHandOn_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Code3, 'X');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [Test]
    [HandlerFunctions('Confirm')]
    [Scope('OnPrem')]
    procedure A_HandlerAndScope_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Code4, 'X');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [Test]
    [HandlerFunctions('Confirm,Confirm2')]
    procedure A_TwoHandlers_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Code4, 'X');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [Test]
    [HandlerFunctions('Confirm')]
    [TransactionModel(TransactionModel::AutoCommit)]
    procedure A_OtherTestAttribute_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Code4, 'X');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    // TestField on the record before the Validate: corpus PR 2060 at c8127ce14,
    // `A_Validate_Proc_HelperCodeunit_TestFieldBeforeFailedFindInit` :2858 and `_TestFieldBeforeGroup0FindFirst` :2876.
    [Test]
    procedure A_TestFieldFromTestCodeunit_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.TestField(Id);
        R.Validate(Code, 'X');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [ConfirmHandler]
    procedure Confirm(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    [ConfirmHandler]
    procedure Confirm2(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;

    // Group A, measured: a declared secondary key descending (A_Validate_Proc_SecondaryKeyDescending).
    [Test]
    procedure A_SecondaryKeyDescending_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetCurrentKey(Name);
        R.Ascending(false);
        R.SetRange(Status, 0);
        R.FindFirst();
        R.CallOwn();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    // Group A, measured: the codeunit's record reads a row, then Validate (A_Validate_Proc_Group0FindFirst) or
    // Insert(true) (A_Insert_Proc_Group0FindFirst) of AL code.
    [Test]
    procedure A_Validate_Group0FindFirst_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Code, 'X');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [Test]
    procedure A_Insert_Group0FindFirst_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Id := 9;
        R.Insert(true);
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [Test]
    procedure A_SecondaryKeyAscending_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetCurrentKey(Name);
        R.SetRange(Status, 0);
        R.FindFirst();
        R.CallOwn();
        ExpectLogged('');
    end;

    [Test]
    procedure A_PrimaryKeyDescending_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Ascending(false);
        R.SetRange(Status, 0);
        R.FindFirst();
        R.CallOwn();
        ExpectLogged('');
    end;

    // A local procedure of the table called from its own OnValidate hands Rec on to a local procedure.
    // Served: cell `OwnTableRec_ToOwn_UpdLock` of tests/neighbors/by-value-isolation-6924-callees.
    [Test]
    procedure A_LocalHelperFromTrigger_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Mode, 2);
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    // Init after a read by Get before the Validate: `A_Validate_Proc_HelperCodeunit_ReadThenInit` :1702 and `_GetRow`
    // :2636 of corpus PR 2060. Before Insert(true) no cell has Init between the read and the hand-on (review of PR 9775,
    // round 2).
    [Test]
    procedure A_InitAfterRead_Validate_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.Get(1);
        R.Init();
        R.Validate(Code, 'X');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [Test]
    procedure A_InitAfterRead_Insert_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Init();
        R.Id := 9;
        R.Insert(true);
        ExpectLogged('');
    end;

    // An event subscriber reads the row, or runs the Validate or the procedure that hands Rec on: in every cell of group A
    // the test codeunit's own method does both. The read and the Validate statement of a subscriber on the test method's
    // local are steps of corpus PR 2060 (FindFirst, a Validate statement in a codeunit's routine): served on
    // `by-value-validate-hand-on`; CallOwn from a subscriber keeps main's answer.
    [Test]
    procedure A_ReadInSubscriber_Validate_Flagged()
    var
        R: Record "HV Row";
        Pub: Codeunit "HV Publisher";
    begin
        Seed();
        R.SetRange(Status, 0);
        Pub.OnRead(R);
        R.Validate(Code, 'X');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [Test]
    procedure A_ValidateInSubscriber_Flagged()
    var
        R: Record "HV Row";
        Pub: Codeunit "HV Publisher";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        Pub.OnValidateCode(R);
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    // Served: cell `OwnTableRec_ToOwn_UpdLock` of tests/neighbors/by-value-isolation-6924-callees.
    [Test]
    procedure A_CallOwnInSubscriber_Flagged()
    var
        R: Record "HV Row";
        Pub: Codeunit "HV Publisher";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        Pub.OnCallOwn(R);
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    // Code that is not the test codeunit's own procedures (review of PR 9775, round 3): in every cell of group A the test
    // method, with the one attribute [Test], and its local procedures read and validate. A Validate statement of any code
    // is the step of corpus PR 2060: served on `by-value-validate-hand-on`.
    [Test]
    procedure A_ValidateInTableEventSubscriber_Flagged()
    var
        Ev: Record "HV Ev";
    begin
        Seed();
        Ev.DeleteAll();
        Ev.Id := 1;
        Ev.Insert(true);
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [Test]
    procedure A_ValidateInOnAfterValidateEventSubscriber_Flagged()
    var
        Ev: Record "HV Ev";
    begin
        Seed();
        Ev.Validate(Note, 'N');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [Test]
    procedure A_ValidateInOtherCodeunit_Flagged()
    var
        Other: Codeunit "HV Other";
    begin
        Seed();
        Other.ReadAndValidate();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [Test]
    [HandlerFunctions('ReadAndValidateHandler')]
    procedure A_ValidateInModalPageHandler_Flagged()
    begin
        Seed();
        Page.RunModal(Page::"HV Rows");
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [ModalPageHandler]
    procedure ReadAndValidateHandler(var P: TestPage "HV Rows")
    var
        R: Record "HV Row";
    begin
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Code, 'X');
        P.OK().Invoke();
    end;

    // TestField(Field) on Rec in the field's own OnValidate before the hand-on (table 7501 Value, SCM 137413): served, see the
    // assumption `by-value-hand-on-view` (local probe cells R01 to R06).
    [Test]
    procedure A_TestFieldInTrigger_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Code2, 'X');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    // A whole record written into the variable after its read: corpus PR 2060 `A_Validate_Proc_HelperCodeunit_AssignFromFiltered`
    // :2170.
    [Test]
    procedure A_AssignAfterRead_Validate_Flagged()
    var
        R: Record "HV Row";
        Other: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        Other.Get(2);
        R := Other;
        R.Validate(Code, 'X');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    // A list page opened by Page.Run(Id, Rec) and trapped, a new line validated from a TestPage field (SCM 137413 drilldown
    // tests): served for the pinned page shape (assumption `by-value-hand-on-view`, A2).
    [Test]
    procedure A_PageNewLine_SetValue_Flagged()
    var
        R: Record "HV Attr Row";
        Rows: TestPage "HV Rows";
    begin
        Seed();
        R.SetRange("Attribute ID", 1);
        Rows.Trap();
        Page.Run(Page::"HV Rows", R);
        Rows.New();
        Rows.Code.SetValue('X');
        ExpectLogged('f={} n=3 key=Attribute ID,Id asc=Yes');
    end;

    [Test]
    procedure A_PageNewLine_InsertUnrelatedBetween_Flagged()
    var
        R: Record "HV Attr Row";
        L: Record "HV Line";
        Rows: TestPage "HV Rows";
    begin
        Seed();
        R.SetRange("Attribute ID", 1);
        Rows.Trap();
        Page.Run(Page::"HV Rows", R);
        Rows.New();
        AddLine('D9', 10000, 'K9');
        Rows.Code.SetValue('X');
        ExpectLogged('f={} n=3 key=Attribute ID,Id asc=Yes');
    end;

    // An Insert into the page's table of a row outside the page's filters: cell Page_List_DrillDown_Full_SameTableWrite.
    [Test]
    procedure A_PageNewLine_InsertSameTableOutsideBetween_Flagged()
    var
        R: Record "HV Attr Row";
        Rows: TestPage "HV Rows";
    begin
        Seed();
        R.SetRange("Attribute ID", 1);
        Rows.Trap();
        Page.Run(Page::"HV Rows", R);
        Rows.New();
        R.Reset();
        R.Id := 9;
        R."Attribute ID" := 2;
        R.Insert(false);
        Rows.Code.SetValue('X');
        ExpectLogged('f={} n=4 key=Attribute ID,Id asc=Yes');
    end;

    // The same Insert with RunTrigger true: the table's OnInsert runs, no cell has that (review of PR 9888, round 1).
    [Test]
    procedure A_PageNewLine_InsertTrueBetween_Refused()
    var
        R: Record "HV Attr Row";
        Rows: TestPage "HV Rows";
    begin
        Seed();
        R.SetRange("Attribute ID", 1);
        Rows.Trap();
        Page.Run(Page::"HV Rows", R);
        Rows.New();
        R.Reset();
        R.Id := 9;
        R."Attribute ID" := 2;
        R.Insert(true);
        Rows.Code.SetValue('X');
        ExpectLogged('f={} n=4 key=Attribute ID,Id asc=Yes');
    end;

    // An OnOpenPage that also sets another filter in group 2: not the cells' body (review of PR 9888, round 1).
    [Test]
    procedure A_PageNewLine_OtherOpenPageBody_Refused()
    var
        R: Record "HV Attr Row";
        Rows: TestPage "HV Rows Wider";
    begin
        Seed();
        R.SetRange("Attribute ID", 1);
        Rows.Trap();
        Page.Run(Page::"HV Rows Wider", R);
        Rows.New();
        Rows.Code.SetValue('X');
        ExpectLogged('f={} n=3 key=Attribute ID,Id asc=Yes');
    end;

    // The cells' OnOpenPage on a table whose primary key does not start with `Attribute ID` (review of PR 9888, round 1).
    [Test]
    procedure A_PageNewLine_AttributeIdNotFirstKeyField_Refused()
    var
        R: Record "HV Row";
        Rows: TestPage "HV Rows Other Key";
    begin
        Seed();
        R.SetRange("Attribute ID", 1);
        Rows.Trap();
        Page.Run(Page::"HV Rows Other Key", R);
        Rows.New();
        Rows.Code.SetValue('X');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    // xRec handed on from OnModify and from a global procedure: the cells hand xRec on from OnValidate only.
    [Test]
    procedure A_XRecFromOnModify_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Modify(true);
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [Test]
    procedure A_XRecFromProcedure_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.CallOwnXRec();
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    // TestField of another field than the one validated, in the OnValidate before the hand-on: corpus PR 2060
    // `A_Validate_Proc_OwnTable_TestFieldGroup0FindFirst` :2834.
    [Test]
    procedure A_TestFieldOtherFieldInTrigger_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.SetRange(Status, 0);
        R.FindFirst();
        R.Validate(Code5, 'X');
        ExpectLogged('f={} n=3 key=Id asc=Yes');
    end;

    [Test]
    procedure A_PageNewLine_InsertSameTableBetween_Refused()
    var
        R: Record "HV Attr Row";
        L: Record "HV Line";
        Rows: TestPage "HV Rows";
    begin
        Seed();
        R.SetRange("Attribute ID", 1);
        Rows.Trap();
        Page.Run(Page::"HV Rows", R);
        Rows.New();
        AddAttrRow(9);
        Rows.Code.SetValue('X');
        ExpectLogged('f={} n=4 key=Attribute ID,Id asc=Yes');
    end;

    [Test]
    procedure A_PageNewLine_TwoInsertsBetween_Refused()
    var
        R: Record "HV Attr Row";
        L: Record "HV Line";
        Rows: TestPage "HV Rows";
    begin
        Seed();
        R.SetRange("Attribute ID", 1);
        Rows.Trap();
        Page.Run(Page::"HV Rows", R);
        Rows.New();
        AddLine('D9', 10000, 'K9');
        AddLine('D9', 20000, 'K9');
        Rows.Code.SetValue('X');
        ExpectLogged('');
    end;

    [Test]
    procedure A_PageNewLine_ModifyBetween_Refused()
    var
        R: Record "HV Attr Row";
        L: Record "HV Line";
        Rows: TestPage "HV Rows";
    begin
        Seed();
        R.SetRange("Attribute ID", 1);
        Rows.Trap();
        Page.Run(Page::"HV Rows", R);
        Rows.New();
        L.Get('D1', 10000);
        L.Kind := 'ZZ';
        L.Modify();
        Rows.Code.SetValue('X');
        ExpectLogged('');
    end;

    [Test]
    procedure A_PageNewLine_ModifySameTableBetween_Refused()
    var
        R: Record "HV Attr Row";
        L: Record "HV Line";
        Rows: TestPage "HV Rows";
    begin
        Seed();
        R.SetRange("Attribute ID", 1);
        Rows.Trap();
        Page.Run(Page::"HV Rows", R);
        Rows.New();
        R.Get(1, 3);
        R.Name := 'Q';
        R.Modify();
        Rows.Code.SetValue('X');
        ExpectLogged('');
    end;

    [Test]
    procedure A_PageNewLine_DeleteBetween_Refused()
    var
        R: Record "HV Attr Row";
        L: Record "HV Line";
        Rows: TestPage "HV Rows";
    begin
        Seed();
        R.SetRange("Attribute ID", 1);
        Rows.Trap();
        Page.Run(Page::"HV Rows", R);
        Rows.New();
        L.Get('D1', 10000);
        L.Delete();
        Rows.Code.SetValue('X');
        ExpectLogged('');
    end;

    [Test]
    procedure A_PageNewLine_InsertThenModifyBetween_Refused()
    var
        R: Record "HV Attr Row";
        L: Record "HV Line";
        Rows: TestPage "HV Rows";
    begin
        Seed();
        R.SetRange("Attribute ID", 1);
        Rows.Trap();
        Page.Run(Page::"HV Rows", R);
        Rows.New();
        AddLine('D9', 10000, 'K9');
        L.Get('D9', 10000);
        L.Kind := 'ZZ';
        L.Modify();
        Rows.Code.SetValue('X');
        ExpectLogged('');
    end;

    [Test]
    procedure A_MarkedOnly_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(3);
        R.Mark(true);
        R.Get(1);
        R.Mark(true);
        R.MarkedOnly(true);
        R.CallOwn();
        ExpectLogged('');
    end;

    // Group E from a table, measured: a group 0 filter on the primary key ascending, and a declared key descending.
    [Test]
    procedure E_Table_Group0_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ApplyLocal(0), 'f={} n=3 key=Doc,Line No. asc=Yes');
    end;

    [Test]
    procedure E_Table_SecondaryKeyDescending_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ApplyLocal(3), 'f={} n=3 key=Doc,Line No. asc=Yes');
    end;

    [Test]
    procedure E_Table_SecondaryKeyAscending_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ApplyLocal(1), '');
    end;

    [Test]
    procedure E_Table_PrimaryKeyDescending_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ApplyLocal(2), '');
    end;

    // Group E from a table extension, measured: two group 0 filters and Init (TableExtProc_TwoGroup0Filters_Init).
    [Test]
    procedure E_Ext_TwoGroup0FiltersInit_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ExtApply(0), 'f={} n=3 key=Doc,Line No. asc=Yes');
    end;

    [Test]
    procedure E_Ext_Group2Filter_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ExtApply(1), '');
    end;

    // Served: cell `TableExtCaller_UpdLock` of tests/neighbors/by-value-isolation-6924-callees.
    [Test]
    procedure E_Ext_FindFirst_Flagged()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ExtApply(2), 'f={} n=3 key=Doc,Line No. asc=Yes');
    end;

    [Test]
    procedure E_Ext_SecondaryKeyDescending_Refused()
    var
        R: Record "HV Row";
    begin
        Seed();
        R.Get(1);
        Expect(R.ExtApply(3), '');
    end;
}
"##;

#[test]
fn by_value_hand_on_serves_only_the_measured_views_and_callers() {
    let o = run(HAND_ON, "HV Test");
    // The page cells (A_PageNewLine_*) run `New()` on a list whose filter on the key field `Attribute ID` stands in groups 0
    // and 2, as page 7501 does: that runs through assumption `new-row-equal-filters-several-groups`, so a refused page cell
    // is flagged too.
    let want = [
        ("A_CallOwn_Group0_Flagged", PASS, true),
        ("A_SecondaryKeyDescending_Flagged", PASS, true),
        ("A_XRecHandOn_Flagged", PASS, true),
        ("A_HandlerAndScope_Flagged", PASS, true),
        ("A_TwoHandlers_Refused", NOT_RUN_HANDLERS, false),
        ("A_OtherTestAttribute_Flagged", PASS, true),
        ("A_TestFieldFromTestCodeunit_Flagged", PASS, true),
        ("A_TryFunctionCaller_Refused", PASS, true),
        ("A_TryFunctionCallee_Refused", PASS, true),
        ("E_TryFunctionCaller_Refused", PASS, true),
        ("E_TryFunctionCallee_Refused", PASS, true),
        (
            "A_SecondaryKeyAscending_Refused",
            r#"Fail("f={} n=3 key=Id asc=Yes")"#,
            true,
        ),
        (
            "A_PrimaryKeyDescending_Refused",
            r#"Fail("f={} n=3 key=Id asc=Yes")"#,
            true,
        ),
        ("A_LocalHelperFromTrigger_Flagged", PASS, true),
        ("A_Validate_Group0FindFirst_Flagged", PASS, true),
        ("A_Insert_Group0FindFirst_Flagged", PASS, true),
        ("A_InitAfterRead_Validate_Flagged", PASS, true),
        (
            "A_InitAfterRead_Insert_Refused",
            r#"Fail("f={} n=3 key=Id asc=Yes")"#,
            true,
        ),
        ("A_PageNewLine_SetValue_Flagged", PASS, true),
        ("A_PageNewLine_InsertUnrelatedBetween_Flagged", PASS, true),
        ("A_PageNewLine_InsertSameTableBetween_Refused", PASS, true),
        ("A_PageNewLine_InsertSameTableOutsideBetween_Flagged", PASS, true),
        ("A_PageNewLine_InsertTrueBetween_Refused", PASS, true),
        ("A_PageNewLine_OtherOpenPageBody_Refused", PASS, true),
        ("A_PageNewLine_AttributeIdNotFirstKeyField_Refused", PASS, true),
        ("A_XRecFromOnModify_Refused", PASS, true),
        ("A_XRecFromProcedure_Refused", PASS, true),
        ("A_TestFieldOtherFieldInTrigger_Flagged", PASS, true),
        (
            "A_PageNewLine_TwoInsertsBetween_Refused",
            r#"Fail("f={} n=3 key=Attribute ID,Id asc=Yes")"#,
            true,
        ),
        (
            "A_PageNewLine_ModifyBetween_Refused",
            r#"Fail("f={} n=3 key=Attribute ID,Id asc=Yes")"#,
            true,
        ),
        (
            "A_PageNewLine_ModifySameTableBetween_Refused",
            r#"Fail("f={} n=3 key=Attribute ID,Id asc=Yes")"#,
            true,
        ),
        (
            "A_PageNewLine_DeleteBetween_Refused",
            r#"Fail("f={} n=3 key=Attribute ID,Id asc=Yes")"#,
            true,
        ),
        (
            "A_PageNewLine_InsertThenModifyBetween_Refused",
            r#"Fail("f={} n=3 key=Attribute ID,Id asc=Yes")"#,
            true,
        ),
        ("A_ReadInSubscriber_Validate_Flagged", PASS, true),
        ("A_ValidateInSubscriber_Flagged", PASS, true),
        ("A_CallOwnInSubscriber_Flagged", PASS, true),
        ("A_ValidateInTableEventSubscriber_Flagged", PASS, true),
        ("A_ValidateInOnAfterValidateEventSubscriber_Flagged", PASS, true),
        ("A_ValidateInOtherCodeunit_Flagged", PASS, true),
        ("A_ValidateInModalPageHandler_Flagged", PASS, true),
        ("A_AssignAfterRead_Validate_Flagged", PASS, true),
        ("A_TestFieldInTrigger_Flagged", PASS, true),
        ("A_MarkedOnly_Refused", r#"Fail("f={} n=3 key=Id asc=Yes")"#, true),
        ("E_Table_Group0_Flagged", PASS, true),
        ("E_Table_SecondaryKeyDescending_Flagged", PASS, true),
        (
            "E_Table_SecondaryKeyAscending_Refused",
            r#"Fail("f={} n=3 key=Doc,Line No. asc=Yes")"#,
            true,
        ),
        (
            "E_Table_PrimaryKeyDescending_Refused",
            r#"Fail("f={} n=3 key=Doc,Line No. asc=Yes")"#,
            true,
        ),
        ("E_Ext_TwoGroup0FiltersInit_Flagged", PASS, true),
        (
            "E_Ext_Group2Filter_Refused",
            r#"Fail("f={} n=3 key=Doc,Line No. asc=Yes")"#,
            true,
        ),
        ("E_Ext_FindFirst_Flagged", PASS, true),
        (
            "E_Ext_SecondaryKeyDescending_Refused",
            r#"Fail("f={} n=3 key=Doc,Line No. asc=Yes")"#,
            true,
        ),
    ];
    check(&o, &want);
}
