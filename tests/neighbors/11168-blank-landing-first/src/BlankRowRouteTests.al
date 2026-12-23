// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpage/testpage-first-method
// Scope: in-scope
// Fixtures used: Assert (60021); own objects: BlankRowRouteObjects.al
// What First() answers, the Id the page then shows and the rows in the table, after page code or the test changed the rows of a page
// that opened over an empty view (or with rows outside its filters). Area: a host page with a part, filters (OnOpenPage, SourceTableView,
// TestPage filter, set by a field), RunModal and OpenView, InsertAllowed and SourceTableTemporary, failed calls and RunObject actions.
// Continues "BLP Tests" (BlankRowPageCode.al).
// Probe: al-runner issue 11168; every literal is measured on BC 28.5 only (standalone app) until the CI of corpus PR 2554 (27.5, 28.5, 29.0) is green.
codeunit 52613 "BLPR Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Assert: Codeunit Assert;
        Log: Codeunit "BLPR Log";
        B: Codeunit "BLPR Fill B";
        PendingSteps: Text;
        ShownId: Text;
        Trail: Text;
        RowCount: Integer;
        FirstAnswer: Boolean;

    [Test]
    procedure HostWithPart_FieldFills_First()
    // CLAIM: a Worksheet with a ListPart, InsertAllowed = false, OpenEdit; a field OnValidate inserts 3 rows into Rec, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunHostWithPart('V');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure HostWithPart_ActionFills_First()
    // CLAIM: a Worksheet with a ListPart, InsertAllowed = false, OpenEdit; an action inserts 3 rows into Rec, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunHostWithPart('A');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure HostWithPart_PartFieldFills_First()
    // CLAIM: a Worksheet with a ListPart, InsertAllowed = false, OpenEdit; a field OnValidate of the part inserts 3 rows, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunHostWithPart('p');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure HostWithPart_PartActionFills_First()
    // CLAIM: a Worksheet with a ListPart, InsertAllowed = false, OpenEdit; an action of the part inserts 3 rows, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunHostWithPart('q');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure HostWithPart_TestInserts_First()
    // CLAIM: a Worksheet with a ListPart, InsertAllowed = false, OpenEdit; the test inserts 3 rows, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunHostWithPart('T');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure HostWithPart_PartFieldFills_TestInserts_Error()
    // CLAIM: a Worksheet with a ListPart, InsertAllowed = false, OpenEdit; a field OnValidate of the part inserts 3 rows, then the test inserts 3 rows: the test's insert finds the rows already there.
    begin
        Initialize();
        asserterror RunHostWithPart('pT');
        Assert.ExpectedError('already exists');
    end;

    [Test]
    procedure HostWithPart_PartActionFills_TestInserts_Error()
    // CLAIM: a Worksheet with a ListPart, InsertAllowed = false, OpenEdit; an action of the part inserts 3 rows, then the test inserts 3 rows: the test's insert finds the rows already there.
    begin
        Initialize();
        asserterror RunHostWithPart('qT');
        Assert.ExpectedError('already exists');
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Modal_FieldFills_First()
    // CLAIM: a Worksheet with InsertAllowed = false run with RunModal and a ModalPageHandler; a field OnValidate inserts 3 rows into Rec, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunModal('V');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Modal_ActionFills_First()
    // CLAIM: a Worksheet with InsertAllowed = false run with RunModal and a ModalPageHandler; an action inserts 3 rows into Rec, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunModal('A');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    [HandlerFunctions('ModalHandler')]
    procedure Modal_TestInserts_First()
    // CLAIM: a Worksheet with InsertAllowed = false run with RunModal and a ModalPageHandler; the test inserts 3 rows, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunModal('T');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    [HandlerFunctions('ModalOnFindHandler')]
    procedure ModalOnFind_FieldFills_First()
    // CLAIM: a Worksheet with OnFindRecord and OnNextRecord run with RunModal and a ModalPageHandler; a field OnValidate inserts 3 rows into Rec, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunModalOnFind('V');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    [HandlerFunctions('ModalOnFindHandler')]
    procedure ModalOnFind_ActionFills_First()
    // CLAIM: a Worksheet with OnFindRecord and OnNextRecord run with RunModal and a ModalPageHandler; an action inserts 3 rows into Rec, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunModalOnFind('A');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    [HandlerFunctions('ModalOnFindHandler')]
    procedure ModalOnFind_TestInserts_First()
    // CLAIM: a Worksheet with OnFindRecord and OnNextRecord run with RunModal and a ModalPageHandler; the test inserts 3 rows, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunModalOnFind('T');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OpenView_FieldFills_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenView; a field OnValidate inserts 3 rows into Rec, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunOpenView('V');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OpenView_ActionFills_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenView; an action inserts 3 rows into Rec, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunOpenView('A');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OpenView_TestInserts_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenView; the test inserts 3 rows, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunOpenView('T');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure InsertAllowed_FieldFills_First()
    // CLAIM: a Worksheet with InsertAllowed = true and a non-editable Id column; a field OnValidate inserts 3 rows into Rec, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunInsertAllowed('V');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure InsertAllowed_ActionFills_First()
    // CLAIM: a Worksheet with InsertAllowed = true and a non-editable Id column; an action inserts 3 rows into Rec, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunInsertAllowed('A');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure InsertAllowed_TestInserts_First()
    // CLAIM: a Worksheet with InsertAllowed = true and a non-editable Id column; the test inserts 3 rows, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunInsertAllowed('T');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Temporary_FieldFills_First()
    // CLAIM: a Worksheet with SourceTableTemporary and InsertAllowed = false; a field OnValidate inserts 3 rows into Rec, then First(): it answers Yes, the page shows Id 1, the table holds 0 rows.
    begin
        Initialize();
        RunTemporary('V');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(0, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Temporary_ActionFills_First()
    // CLAIM: a Worksheet with SourceTableTemporary and InsertAllowed = false; an action inserts 3 rows into Rec, then First(): it answers Yes, the page shows Id 1, the table holds 0 rows.
    begin
        Initialize();
        RunTemporary('A');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(0, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Temporary_TestInserts_First()
    // CLAIM: a Worksheet with SourceTableTemporary and InsertAllowed = false; the test inserts 3 rows, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunTemporary('T');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure TemporaryInsertAllowed_FieldFills_First()
    // CLAIM: a Worksheet with SourceTableTemporary, InsertAllowed = true and a non-editable Id column; a field OnValidate inserts 3 rows into Rec, then First(): it answers Yes, the page shows Id 1, the table holds 0 rows.
    begin
        Initialize();
        RunTemporaryInsertAllowed('V');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(0, RowCount, 'rows in the table');
    end;

    [Test]
    procedure TemporaryInsertAllowed_ActionFills_First()
    // CLAIM: a Worksheet with SourceTableTemporary, InsertAllowed = true and a non-editable Id column; an action inserts 3 rows into Rec, then First(): it answers Yes, the page shows Id 1, the table holds 0 rows.
    begin
        Initialize();
        RunTemporaryInsertAllowed('A');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(0, RowCount, 'rows in the table');
    end;

    [Test]
    procedure TemporaryInsertAllowed_TestInserts_First()
    // CLAIM: a Worksheet with SourceTableTemporary, InsertAllowed = true and a non-editable Id column; the test inserts 3 rows, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunTemporaryInsertAllowed('T');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_FieldFills_FailedFieldCall_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; a field OnValidate inserts 3 rows into Rec, then a field OnValidate raises an error (asserterror), then First(): it answers Yes, the page shows Id 1, the table holds 0 rows.
    begin
        Initialize();
        RunCalls('Ve');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(0, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_FieldFills_FailedActionCall_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; a field OnValidate inserts 3 rows into Rec, then an action raises an error (asserterror), then First(): it answers Yes, the page shows no Id, the table holds 0 rows.
    begin
        Initialize();
        RunCalls('Vf');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(0, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_ActionFills_FailedFieldCall_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; an action inserts 3 rows into Rec, then a field OnValidate raises an error (asserterror), then First(): it answers No, the page shows no Id, the table holds 0 rows.
    begin
        Initialize();
        RunCalls('Ae');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(0, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_ActionFills_FailedActionCall_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; an action inserts 3 rows into Rec, then an action raises an error (asserterror), then First(): it answers No, the page shows no Id, the table holds 0 rows.
    begin
        Initialize();
        RunCalls('Af');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(0, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_FieldFills_FailedFieldCall_TestInserts_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; a field OnValidate inserts 3 rows into Rec, then a field OnValidate raises an error (asserterror), then the test inserts 3 rows, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunCalls('VeT');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_FieldFills_FailedActionCall_TestInserts_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; a field OnValidate inserts 3 rows into Rec, then an action raises an error (asserterror), then the test inserts 3 rows, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunCalls('VfT');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_ActionFills_FailedFieldCall_TestInserts_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; an action inserts 3 rows into Rec, then a field OnValidate raises an error (asserterror), then the test inserts 3 rows, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunCalls('AeT');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_ActionFills_FailedActionCall_TestInserts_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; an action inserts 3 rows into Rec, then an action raises an error (asserterror), then the test inserts 3 rows, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunCalls('AfT');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_TestInserts_FailedFieldCall_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; the test inserts 3 rows, then a field OnValidate raises an error (asserterror), then First(): it answers No, the page shows no Id, the table holds 0 rows.
    begin
        Initialize();
        RunCalls('Te');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(0, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_TestInserts_FailedActionCall_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; the test inserts 3 rows, then an action raises an error (asserterror), then First(): it answers No, the page shows no Id, the table holds 0 rows.
    begin
        Initialize();
        RunCalls('Tf');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(0, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_FailedFieldCall_TestInserts_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; a field OnValidate raises an error (asserterror), then the test inserts 3 rows, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunCalls('eT');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_FailedActionCall_TestInserts_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; an action raises an error (asserterror), then the test inserts 3 rows, then First(): it answers No, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunCalls('fT');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_FieldFills_TestDeletes_IdleAction_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; a field OnValidate inserts 3 rows into Rec, then the test deletes the rows, then an action with an empty OnAction runs, then First(): it answers No, the page shows no Id, the table holds 0 rows.
    begin
        Initialize();
        RunCalls('VDO');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(0, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_ActionFills_TestDeletes_IdleAction_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; an action inserts 3 rows into Rec, then the test deletes the rows, then an action with an empty OnAction runs, then First(): it answers No, the page shows no Id, the table holds 0 rows.
    begin
        Initialize();
        RunCalls('ADO');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(0, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_FieldFills_TestDeletes_IdleAction_TestInserts_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; a field OnValidate inserts 3 rows into Rec, then the test deletes the rows, then an action with an empty OnAction runs, then the test inserts 3 rows, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunCalls('VDOT');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_ActionFills_TestDeletes_IdleAction_TestInserts_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; an action inserts 3 rows into Rec, then the test deletes the rows, then an action with an empty OnAction runs, then the test inserts 3 rows, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunCalls('ADOT');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Calls_FieldFills_TestInserts_Error()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; a field OnValidate inserts 3 rows into Rec, then the test inserts 3 rows: the test's insert finds the rows already there.
    begin
        Initialize();
        asserterror RunCalls('VT');
        Assert.ExpectedError('already exists');
    end;

    [Test]
    procedure Calls_ActionFills_TestInserts_Error()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; an action inserts 3 rows into Rec, then the test inserts 3 rows: the page has to close.
    begin
        Initialize();
        asserterror RunCalls('AT');
        Assert.ExpectedError('has to close');
    end;

    [Test]
    [HandlerFunctions('TargetHandler')]
    procedure Calls_FieldFills_RunObject_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; a field OnValidate inserts 3 rows into Rec, then a RunObject action opens a Card, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunCalls('Vr');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    [HandlerFunctions('TargetHandler')]
    procedure Calls_ActionFills_RunObject_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; an action inserts 3 rows into Rec, then a RunObject action opens a Card, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunCalls('Ar');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    [HandlerFunctions('TargetHandler')]
    procedure Calls_FieldFills_TestDeletes_RunObject_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; a field OnValidate inserts 3 rows into Rec, then the test deletes the rows, then a RunObject action opens a Card, then First(): it answers Yes, the page shows Id 1, the table holds 0 rows.
    begin
        Initialize();
        RunCalls('VDr');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(0, RowCount, 'rows in the table');
    end;

    [Test]
    [HandlerFunctions('TargetHandler')]
    procedure Calls_ActionFills_TestDeletes_RunObject_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; an action inserts 3 rows into Rec, then the test deletes the rows, then a RunObject action opens a Card, then First(): it answers No, the page shows no Id, the table holds 0 rows.
    begin
        Initialize();
        RunCalls('ADr');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(0, RowCount, 'rows in the table');
    end;

    [Test]
    [HandlerFunctions('TargetHandler')]
    procedure Calls_FieldFills_TestDeletes_RunObject_TestInserts_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; a field OnValidate inserts 3 rows into Rec, then the test deletes the rows, then a RunObject action opens a Card, then the test inserts 3 rows, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunCalls('VDrT');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    [HandlerFunctions('TargetHandler')]
    procedure Calls_ActionFills_TestDeletes_RunObject_TestInserts_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; an action inserts 3 rows into Rec, then the test deletes the rows, then a RunObject action opens a Card, then the test inserts 3 rows, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunCalls('ADrT');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    [HandlerFunctions('TargetHandler')]
    procedure Calls_TestInserts_RunObject_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; the test inserts 3 rows, then a RunObject action opens a Card, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunCalls('Tr');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    [HandlerFunctions('TargetHandler')]
    procedure Calls_RunObject_TestInserts_First()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; a RunObject action opens a Card, then the test inserts 3 rows, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunCalls('rT');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    [HandlerFunctions('TargetHandler')]
    procedure Calls_FieldFills_RunObject_TestInserts_Error()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; a field OnValidate inserts 3 rows into Rec, then a RunObject action opens a Card, then the test inserts 3 rows: the test's insert finds the rows already there.
    begin
        Initialize();
        asserterror RunCalls('VrT');
        Assert.ExpectedError('already exists');
    end;

    [Test]
    [HandlerFunctions('TargetHandler')]
    procedure Calls_ActionFills_RunObject_TestInserts_Error()
    // CLAIM: a Worksheet with InsertAllowed = false, OpenEdit; an action inserts 3 rows into Rec, then a RunObject action opens a Card, then the test inserts 3 rows: the page has to close.
    begin
        Initialize();
        asserterror RunCalls('ArT');
        Assert.ExpectedError('has to close');
    end;

    [Test]
    procedure OnOpenPageGrp_FieldFillsInside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Grp, 1); a field OnValidate inserts 3 rows inside the filter, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageGrp(false, 'Vin');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageGrp_FieldFillsOutside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Grp, 1); a field OnValidate inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageGrp(false, 'Vout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageGrp_FieldFillsFirstOutside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Grp, 1); a field OnValidate inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageGrp(false, 'Vmix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageGrp_ActionFillsInside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Grp, 1); an action inserts 3 rows inside the filter, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageGrp(false, 'Ain');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageGrp_ActionFillsOutside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Grp, 1); an action inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageGrp(false, 'Aout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageGrp_ActionFillsFirstOutside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Grp, 1); an action inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageGrp(false, 'Amix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageGrp_TestInsertsInside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Grp, 1); the test inserts 3 rows inside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageGrp(false, 'Tin');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageGrp_TestInsertsOutside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Grp, 1); the test inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageGrp(false, 'Tout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageGrp_TestInsertsFirstOutside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Grp, 1); the test inserts 3 rows, the first outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageGrp(false, 'Tmix');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageCode_FieldFillsInside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Cd, 'A'); a field OnValidate inserts 3 rows inside the filter, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageCode(false, 'Vin');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageCode_FieldFillsOutside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Cd, 'A'); a field OnValidate inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageCode(false, 'Vout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageCode_FieldFillsFirstOutside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Cd, 'A'); a field OnValidate inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageCode(false, 'Vmix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageCode_ActionFillsInside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Cd, 'A'); an action inserts 3 rows inside the filter, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageCode(false, 'Ain');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageCode_ActionFillsOutside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Cd, 'A'); an action inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageCode(false, 'Aout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageCode_ActionFillsFirstOutside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Cd, 'A'); an action inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageCode(false, 'Amix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageCode_TestInsertsInside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Cd, 'A'); the test inserts 3 rows inside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageCode(false, 'Tin');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageCode_TestInsertsOutside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Cd, 'A'); the test inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageCode(false, 'Tout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure OnOpenPageCode_TestInsertsFirstOutside_First()
    // CLAIM: OnOpenPage does Rec.SetRange(Cd, 'A'); the test inserts 3 rows, the first outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunOnOpenPageCode(false, 'Tmix');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewGrp_FieldFillsInside_First()
    // CLAIM: SourceTableView = where(Grp = const(1)); a field OnValidate inserts 3 rows inside the filter, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewGrp(false, 'Vin');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewGrp_FieldFillsOutside_First()
    // CLAIM: SourceTableView = where(Grp = const(1)); a field OnValidate inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewGrp(false, 'Vout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewGrp_FieldFillsFirstOutside_First()
    // CLAIM: SourceTableView = where(Grp = const(1)); a field OnValidate inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewGrp(false, 'Vmix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewGrp_ActionFillsInside_First()
    // CLAIM: SourceTableView = where(Grp = const(1)); an action inserts 3 rows inside the filter, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewGrp(false, 'Ain');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewGrp_ActionFillsOutside_First()
    // CLAIM: SourceTableView = where(Grp = const(1)); an action inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewGrp(false, 'Aout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewGrp_ActionFillsFirstOutside_First()
    // CLAIM: SourceTableView = where(Grp = const(1)); an action inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewGrp(false, 'Amix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewGrp_TestInsertsInside_First()
    // CLAIM: SourceTableView = where(Grp = const(1)); the test inserts 3 rows inside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewGrp(false, 'Tin');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewGrp_TestInsertsOutside_First()
    // CLAIM: SourceTableView = where(Grp = const(1)); the test inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewGrp(false, 'Tout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewGrp_TestInsertsFirstOutside_First()
    // CLAIM: SourceTableView = where(Grp = const(1)); the test inserts 3 rows, the first outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewGrp(false, 'Tmix');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewCode_FieldFillsInside_First()
    // CLAIM: SourceTableView = where(Cd = const('A')); a field OnValidate inserts 3 rows inside the filter, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewCode(false, 'Vin');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewCode_FieldFillsOutside_First()
    // CLAIM: SourceTableView = where(Cd = const('A')); a field OnValidate inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewCode(false, 'Vout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewCode_FieldFillsFirstOutside_First()
    // CLAIM: SourceTableView = where(Cd = const('A')); a field OnValidate inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewCode(false, 'Vmix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewCode_ActionFillsInside_First()
    // CLAIM: SourceTableView = where(Cd = const('A')); an action inserts 3 rows inside the filter, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewCode(false, 'Ain');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewCode_ActionFillsOutside_First()
    // CLAIM: SourceTableView = where(Cd = const('A')); an action inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewCode(false, 'Aout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewCode_ActionFillsFirstOutside_First()
    // CLAIM: SourceTableView = where(Cd = const('A')); an action inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewCode(false, 'Amix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewCode_TestInsertsInside_First()
    // CLAIM: SourceTableView = where(Cd = const('A')); the test inserts 3 rows inside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewCode(false, 'Tin');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewCode_TestInsertsOutside_First()
    // CLAIM: SourceTableView = where(Cd = const('A')); the test inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewCode(false, 'Tout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure SourceTableViewCode_TestInsertsFirstOutside_First()
    // CLAIM: SourceTableView = where(Cd = const('A')); the test inserts 3 rows, the first outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunSourceTableViewCode(false, 'Tmix');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterGrp_FieldFillsInside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Grp = 1, then a field OnValidate inserts 3 rows inside the filter, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltI,Vin');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterGrp_FieldFillsOutside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Grp = 1, then a field OnValidate inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltI,Vout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterGrp_FieldFillsFirstOutside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Grp = 1, then a field OnValidate inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltI,Vmix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterGrp_ActionFillsInside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Grp = 1, then an action inserts 3 rows inside the filter, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltI,Ain');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterGrp_ActionFillsOutside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Grp = 1, then an action inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltI,Aout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterGrp_ActionFillsFirstOutside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Grp = 1, then an action inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltI,Amix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterGrp_TestInsertsInside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Grp = 1, then the test inserts 3 rows inside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltI,Tin');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterGrp_TestInsertsOutside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Grp = 1, then the test inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltI,Tout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterGrp_TestInsertsFirstOutside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Grp = 1, then the test inserts 3 rows, the first outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltI,Tmix');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterCode_FieldFillsInside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Cd = A, then a field OnValidate inserts 3 rows inside the filter, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltC,Vin');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterCode_FieldFillsOutside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Cd = A, then a field OnValidate inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltC,Vout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterCode_FieldFillsFirstOutside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Cd = A, then a field OnValidate inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltC,Vmix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterCode_ActionFillsInside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Cd = A, then an action inserts 3 rows inside the filter, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltC,Ain');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterCode_ActionFillsOutside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Cd = A, then an action inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltC,Aout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterCode_ActionFillsFirstOutside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Cd = A, then an action inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltC,Amix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterCode_TestInsertsInside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Cd = A, then the test inserts 3 rows inside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltC,Tin');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterCode_TestInsertsOutside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Cd = A, then the test inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltC,Tout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_PageFilterCode_TestInsertsFirstOutside_First()
    // CLAIM: a Worksheet without filters at open; the test sets the page filter Cd = A, then the test inserts 3 rows, the first outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'FltC,Tmix');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_SetRangeGrp_ActionFillsInside_First()
    // CLAIM: a Worksheet without filters at open; a field OnValidate does Rec.SetRange(Grp, 1), then an action inserts 3 rows inside the filter, then First(): it answers Yes, the page shows Id 1, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'SetI,Ain');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('1', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_SetRangeGrp_ActionFillsOutside_First()
    // CLAIM: a Worksheet without filters at open; a field OnValidate does Rec.SetRange(Grp, 1), then an action inserts 3 rows outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'SetI,Aout');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_SetRangeGrp_ActionFillsFirstOutside_First()
    // CLAIM: a Worksheet without filters at open; a field OnValidate does Rec.SetRange(Grp, 1), then an action inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'SetI,Amix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_SetRangeGrp_TestInsertsFirstOutside_First()
    // CLAIM: a Worksheet without filters at open; a field OnValidate does Rec.SetRange(Grp, 1), then the test inserts 3 rows, the first outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'SetI,Tmix');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_SetRangeGrp_FieldFillsFirstOutside_First()
    // CLAIM: a Worksheet without filters at open; a field OnValidate does Rec.SetRange(Grp, 1), then a field OnValidate inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'SetI,Vmix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_SetRangeCode_ActionFillsFirstOutside_First()
    // CLAIM: a Worksheet without filters at open; a field OnValidate does Rec.SetRange(Cd, 'A'), then an action inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'SetC,Amix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_SetRangeCode_TestInsertsFirstOutside_First()
    // CLAIM: a Worksheet without filters at open; a field OnValidate does Rec.SetRange(Cd, 'A'), then the test inserts 3 rows, the first outside the filter, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'SetC,Tmix');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_SetRangeCode_FieldFillsFirstOutside_First()
    // CLAIM: a Worksheet without filters at open; a field OnValidate does Rec.SetRange(Cd, 'A'), then a field OnValidate inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'SetC,Vmix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_SetRangeAndFill_First()
    // CLAIM: a Worksheet without filters at open; a field OnValidate does Rec.SetRange(Grp, 1) and inserts 3 rows, the first outside, then First(): it answers Yes, the page shows Id 2, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(false, 'SetFillI');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('2', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_SetRangeGrp_First()
    // CLAIM: a Worksheet without filters at open; a field OnValidate does Rec.SetRange(Grp, 1), then First(): it answers No, the page shows no Id, the table holds 0 rows.
    begin
        Initialize();
        RunFilter(false, 'SetI');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(0, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_AfterRowsOutside_PageFilterGrp_FieldFillsInside_First()
    // CLAIM: a Worksheet without filters at open; 3 rows outside the filter exist before the open; the test sets the page filter Grp = 1, then a field OnValidate inserts 3 rows inside the filter, then First(): it answers Yes, the page shows Id 4, the table holds 6 rows.
    begin
        Initialize();
        RunFilter(true, 'FltI,Vin');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('4', ShownId, 'Id');
        Assert.AreEqual(6, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_AfterRowsOutside_PageFilterGrp_ActionFillsInside_First()
    // CLAIM: a Worksheet without filters at open; 3 rows outside the filter exist before the open; the test sets the page filter Grp = 1, then an action inserts 3 rows inside the filter, then First(): it answers Yes, the page shows Id 4, the table holds 6 rows.
    begin
        Initialize();
        RunFilter(true, 'FltI,Ain');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('4', ShownId, 'Id');
        Assert.AreEqual(6, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_AfterRowsOutside_PageFilterGrp_TestInsertsInside_First()
    // CLAIM: a Worksheet without filters at open; 3 rows outside the filter exist before the open; the test sets the page filter Grp = 1, then the test inserts 3 rows inside the filter, then First(): it answers No, the page shows no Id, the table holds 6 rows.
    begin
        Initialize();
        RunFilter(true, 'FltI,Tin');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(6, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_AfterRowsOutside_PageFilterGrp_FieldFillsFirstOutside_First()
    // CLAIM: a Worksheet without filters at open; 3 rows outside the filter exist before the open; the test sets the page filter Grp = 1, then a field OnValidate inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 5, the table holds 6 rows.
    begin
        Initialize();
        RunFilter(true, 'FltI,Vmix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('5', ShownId, 'Id');
        Assert.AreEqual(6, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_AfterRowsOutside_PageFilterGrp_ActionFillsFirstOutside_First()
    // CLAIM: a Worksheet without filters at open; 3 rows outside the filter exist before the open; the test sets the page filter Grp = 1, then an action inserts 3 rows, the first outside the filter, then First(): it answers Yes, the page shows Id 5, the table holds 6 rows.
    begin
        Initialize();
        RunFilter(true, 'FltI,Amix');
        Assert.IsTrue(FirstAnswer, 'First');
        Assert.AreEqual('5', ShownId, 'Id');
        Assert.AreEqual(6, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_AfterRowsOutside_PageFilterGrp_TestInsertsFirstOutside_First()
    // CLAIM: a Worksheet without filters at open; 3 rows outside the filter exist before the open; the test sets the page filter Grp = 1, then the test inserts 3 rows, the first outside the filter, then First(): it answers No, the page shows no Id, the table holds 6 rows.
    begin
        Initialize();
        RunFilter(true, 'FltI,Tmix');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(6, RowCount, 'rows in the table');
    end;

    [Test]
    procedure Filter_AfterRowsOutside_PageFilterGrp_First()
    // CLAIM: a Worksheet without filters at open; 3 rows outside the filter exist before the open; the test sets the page filter Grp = 1, then First(): it answers No, the page shows no Id, the table holds 3 rows.
    begin
        Initialize();
        RunFilter(true, 'FltI');
        Assert.IsFalse(FirstAnswer, 'First');
        Assert.AreEqual('', ShownId, 'Id');
        Assert.AreEqual(3, RowCount, 'rows in the table');
    end;

    local procedure StepsHostWithPart(var P: TestPage "BLPR Host"; Steps: Text)
    var
        R: Record "BLPR Row";
        I: Integer;
    begin
        Log.Add('|');
        for I := 1 to StrLen(Steps) do
            case Steps[I] of
                'V':
                    P.Hdr.SetValue('x');
                'A':
                    P.Fill.Invoke();
                'T':
                    Log.Fill(R);
                'p':
                    P.Sub.PHdr.SetValue('x');
                'q':
                    P.Sub.PFill.Invoke();
            end;
        Log.Add('|');
        FirstAnswer := P.First();
        ShownId := P.Id.Value();
        Trail := Log.Get();
        RowCount := R.Count();
    end;

    local procedure RunHostWithPart(Steps: Text)
    var
        P: TestPage "BLPR Host";
    begin
        P.OpenEdit();
        StepsHostWithPart(P, Steps);
    end;

    local procedure StepsModal(var P: TestPage "BLPR Ws"; Steps: Text)
    var
        R: Record "BLPR Row";
        I: Integer;
    begin
        Log.Add('|');
        for I := 1 to StrLen(Steps) do
            case Steps[I] of
                'V':
                    P.Hdr.SetValue('x');
                'A':
                    P.Fill.Invoke();
                'T':
                    Log.Fill(R);
            end;
        Log.Add('|');
        FirstAnswer := P.First();
        ShownId := P.Id.Value();
        Trail := Log.Get();
        RowCount := R.Count();
    end;

    local procedure RunModal(Steps: Text)
    begin
        PendingSteps := Steps;
        Page.RunModal(Page::"BLPR Ws");
    end;

    [ModalPageHandler]
    procedure ModalHandler(var P: TestPage "BLPR Ws")
    begin
        StepsModal(P, PendingSteps);
    end;

    local procedure StepsModalOnFind(var P: TestPage "BLPR Find Ws"; Steps: Text)
    var
        R: Record "BLPR Row";
        I: Integer;
    begin
        Log.Add('|');
        for I := 1 to StrLen(Steps) do
            case Steps[I] of
                'V':
                    P.Hdr.SetValue('x');
                'A':
                    P.Fill.Invoke();
                'T':
                    Log.Fill(R);
            end;
        Log.Add('|');
        FirstAnswer := P.First();
        ShownId := P.Id.Value();
        Trail := Log.Get();
        RowCount := R.Count();
    end;

    local procedure RunModalOnFind(Steps: Text)
    begin
        PendingSteps := Steps;
        Page.RunModal(Page::"BLPR Find Ws");
    end;

    [ModalPageHandler]
    procedure ModalOnFindHandler(var P: TestPage "BLPR Find Ws")
    begin
        StepsModalOnFind(P, PendingSteps);
    end;

    local procedure StepsOpenView(var P: TestPage "BLPR Ws"; Steps: Text)
    var
        R: Record "BLPR Row";
        I: Integer;
    begin
        Log.Add('|');
        for I := 1 to StrLen(Steps) do
            case Steps[I] of
                'V':
                    P.Hdr.SetValue('x');
                'A':
                    P.Fill.Invoke();
                'T':
                    Log.Fill(R);
            end;
        Log.Add('|');
        FirstAnswer := P.First();
        ShownId := P.Id.Value();
        Trail := Log.Get();
        RowCount := R.Count();
    end;

    local procedure RunOpenView(Steps: Text)
    var
        P: TestPage "BLPR Ws";
    begin
        P.OpenView();
        StepsOpenView(P, Steps);
    end;

    local procedure StepsInsertAllowed(var P: TestPage "BLPR Insert Ws"; Steps: Text)
    var
        R: Record "BLPR Row";
        I: Integer;
    begin
        Log.Add('|');
        for I := 1 to StrLen(Steps) do
            case Steps[I] of
                'V':
                    P.Hdr.SetValue('x');
                'A':
                    P.Fill.Invoke();
                'T':
                    Log.Fill(R);
            end;
        Log.Add('|');
        FirstAnswer := P.First();
        ShownId := P.Id.Value();
        Trail := Log.Get();
        RowCount := R.Count();
    end;

    local procedure RunInsertAllowed(Steps: Text)
    var
        P: TestPage "BLPR Insert Ws";
    begin
        P.OpenEdit();
        StepsInsertAllowed(P, Steps);
    end;

    local procedure StepsTemporary(var P: TestPage "BLPR Temp Ws"; Steps: Text)
    var
        R: Record "BLPR Row";
        I: Integer;
    begin
        Log.Add('|');
        for I := 1 to StrLen(Steps) do
            case Steps[I] of
                'V':
                    P.Hdr.SetValue('x');
                'A':
                    P.Fill.Invoke();
                'T':
                    Log.Fill(R);
            end;
        Log.Add('|');
        FirstAnswer := P.First();
        ShownId := P.Id.Value();
        Trail := Log.Get();
        RowCount := R.Count();
    end;

    local procedure RunTemporary(Steps: Text)
    var
        P: TestPage "BLPR Temp Ws";
    begin
        P.OpenEdit();
        StepsTemporary(P, Steps);
    end;

    local procedure StepsTemporaryInsertAllowed(var P: TestPage "BLPR Insert Temp Ws"; Steps: Text)
    var
        R: Record "BLPR Row";
        I: Integer;
    begin
        Log.Add('|');
        for I := 1 to StrLen(Steps) do
            case Steps[I] of
                'V':
                    P.Hdr.SetValue('x');
                'A':
                    P.Fill.Invoke();
                'T':
                    Log.Fill(R);
            end;
        Log.Add('|');
        FirstAnswer := P.First();
        ShownId := P.Id.Value();
        Trail := Log.Get();
        RowCount := R.Count();
    end;

    local procedure RunTemporaryInsertAllowed(Steps: Text)
    var
        P: TestPage "BLPR Insert Temp Ws";
    begin
        P.OpenEdit();
        StepsTemporaryInsertAllowed(P, Steps);
    end;

    local procedure StepsCalls(var P: TestPage "BLPR Fail Ws"; Steps: Text)
    var
        R: Record "BLPR Row";
        I: Integer;
    begin
        Log.Add('|');
        for I := 1 to StrLen(Steps) do
            case Steps[I] of
                'V':
                    P.Hdr.SetValue('x');
                'A':
                    P.Fill.Invoke();
                'O':
                    P.Idle.Invoke();
                'T':
                    Log.Fill(R);
                'D':
                    R.DeleteAll();
                'e':
                    asserterror P.Err.SetValue('x');
                'f':
                    asserterror P.ErrAct.Invoke();
                'r':
                    P.RunObj.Invoke();
            end;
        Log.Add('|');
        FirstAnswer := P.First();
        ShownId := P.Id.Value();
        Trail := Log.Get();
        RowCount := R.Count();
    end;

    local procedure RunCalls(Steps: Text)
    var
        P: TestPage "BLPR Fail Ws";
    begin
        P.OpenEdit();
        StepsCalls(P, Steps);
    end;

    local procedure StepsOnOpenPageGrp(var P: TestPage "BLPR Open Grp"; Steps: Text)
    var
        R: Record "BLPR Row B";
        Token: Text;
    begin
        Log.Add('|');
        foreach Token in Steps.Split(',') do
            case Token of
                'Vin':
                    P.Vin.SetValue('x');
                'Ain':
                    P.Ain.Invoke();
                'Tin':
                    B.Fill(R, 1);
                'Vout':
                    P.Vout.SetValue('x');
                'Aout':
                    P.Aout.Invoke();
                'Tout':
                    B.Fill(R, 2);
                'Vmix':
                    P.Vmix.SetValue('x');
                'Amix':
                    P.Amix.Invoke();
                'Tmix':
                    B.Fill(R, 3);
            end;
        Log.Add('|');
        FirstAnswer := P.First();
        ShownId := P.Id.Value();
        Trail := Log.Get();
        RowCount := R.Count();
    end;

    local procedure RunOnOpenPageGrp(Pre: Boolean; Steps: Text)
    var
        P: TestPage "BLPR Open Grp";
        R: Record "BLPR Row B";
    begin
        if Pre then
            B.Fill(R, 2);
        P.OpenEdit();
        StepsOnOpenPageGrp(P, Steps);
    end;

    local procedure StepsOnOpenPageCode(var P: TestPage "BLPR Open Code"; Steps: Text)
    var
        R: Record "BLPR Row B";
        Token: Text;
    begin
        Log.Add('|');
        foreach Token in Steps.Split(',') do
            case Token of
                'Vin':
                    P.Vin.SetValue('x');
                'Ain':
                    P.Ain.Invoke();
                'Tin':
                    B.Fill(R, 1);
                'Vout':
                    P.Vout.SetValue('x');
                'Aout':
                    P.Aout.Invoke();
                'Tout':
                    B.Fill(R, 2);
                'Vmix':
                    P.Vmix.SetValue('x');
                'Amix':
                    P.Amix.Invoke();
                'Tmix':
                    B.Fill(R, 3);
            end;
        Log.Add('|');
        FirstAnswer := P.First();
        ShownId := P.Id.Value();
        Trail := Log.Get();
        RowCount := R.Count();
    end;

    local procedure RunOnOpenPageCode(Pre: Boolean; Steps: Text)
    var
        P: TestPage "BLPR Open Code";
        R: Record "BLPR Row B";
    begin
        if Pre then
            B.Fill(R, 2);
        P.OpenEdit();
        StepsOnOpenPageCode(P, Steps);
    end;

    local procedure StepsSourceTableViewGrp(var P: TestPage "BLPR View Grp"; Steps: Text)
    var
        R: Record "BLPR Row B";
        Token: Text;
    begin
        Log.Add('|');
        foreach Token in Steps.Split(',') do
            case Token of
                'Vin':
                    P.Vin.SetValue('x');
                'Ain':
                    P.Ain.Invoke();
                'Tin':
                    B.Fill(R, 1);
                'Vout':
                    P.Vout.SetValue('x');
                'Aout':
                    P.Aout.Invoke();
                'Tout':
                    B.Fill(R, 2);
                'Vmix':
                    P.Vmix.SetValue('x');
                'Amix':
                    P.Amix.Invoke();
                'Tmix':
                    B.Fill(R, 3);
            end;
        Log.Add('|');
        FirstAnswer := P.First();
        ShownId := P.Id.Value();
        Trail := Log.Get();
        RowCount := R.Count();
    end;

    local procedure RunSourceTableViewGrp(Pre: Boolean; Steps: Text)
    var
        P: TestPage "BLPR View Grp";
        R: Record "BLPR Row B";
    begin
        if Pre then
            B.Fill(R, 2);
        P.OpenEdit();
        StepsSourceTableViewGrp(P, Steps);
    end;

    local procedure StepsSourceTableViewCode(var P: TestPage "BLPR View Code"; Steps: Text)
    var
        R: Record "BLPR Row B";
        Token: Text;
    begin
        Log.Add('|');
        foreach Token in Steps.Split(',') do
            case Token of
                'Vin':
                    P.Vin.SetValue('x');
                'Ain':
                    P.Ain.Invoke();
                'Tin':
                    B.Fill(R, 1);
                'Vout':
                    P.Vout.SetValue('x');
                'Aout':
                    P.Aout.Invoke();
                'Tout':
                    B.Fill(R, 2);
                'Vmix':
                    P.Vmix.SetValue('x');
                'Amix':
                    P.Amix.Invoke();
                'Tmix':
                    B.Fill(R, 3);
            end;
        Log.Add('|');
        FirstAnswer := P.First();
        ShownId := P.Id.Value();
        Trail := Log.Get();
        RowCount := R.Count();
    end;

    local procedure RunSourceTableViewCode(Pre: Boolean; Steps: Text)
    var
        P: TestPage "BLPR View Code";
        R: Record "BLPR Row B";
    begin
        if Pre then
            B.Fill(R, 2);
        P.OpenEdit();
        StepsSourceTableViewCode(P, Steps);
    end;

    local procedure StepsFilter(var P: TestPage "BLPR Plain Ws"; Steps: Text)
    var
        R: Record "BLPR Row B";
        Token: Text;
    begin
        Log.Add('|');
        foreach Token in Steps.Split(',') do
            case Token of
                'Vin':
                    P.Vin.SetValue('x');
                'Ain':
                    P.Ain.Invoke();
                'Tin':
                    B.Fill(R, 1);
                'Vout':
                    P.Vout.SetValue('x');
                'Aout':
                    P.Aout.Invoke();
                'Tout':
                    B.Fill(R, 2);
                'Vmix':
                    P.Vmix.SetValue('x');
                'Amix':
                    P.Amix.Invoke();
                'Tmix':
                    B.Fill(R, 3);
                'FltI':
                    P.Filter.SetFilter(Grp, '1');
                'FltC':
                    P.Filter.SetFilter(Cd, 'A');
                'SetI':
                    P.SetI.SetValue('x');
                'SetC':
                    P.SetC.SetValue('x');
                'SetFillI':
                    P.SetFillI.SetValue('x');
            end;
        Log.Add('|');
        FirstAnswer := P.First();
        ShownId := P.Id.Value();
        Trail := Log.Get();
        RowCount := R.Count();
    end;

    local procedure RunFilter(Pre: Boolean; Steps: Text)
    var
        P: TestPage "BLPR Plain Ws";
        R: Record "BLPR Row B";
    begin
        if Pre then
            B.Fill(R, 2);
        P.OpenEdit();
        StepsFilter(P, Steps);
    end;

    [PageHandler]
    procedure TargetHandler(var P: TestPage "BLPR Target")
    begin
    end;

    local procedure Initialize()
    var
        R: Record "BLPR Row";
        Sub: Record "BLPR Sub Row";
        RowB: Record "BLPR Row B";
    begin
        R.DeleteAll();
        Sub.DeleteAll();
        RowB.DeleteAll();
        // A failed call (asserterror) rolls back to the last commit: commit the empty tables, or it brings back an earlier test's rows.
        Commit();
        Log.Reset();
    end;
}
