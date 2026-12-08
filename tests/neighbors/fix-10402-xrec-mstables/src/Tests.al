codeunit 70407 "NXT Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NXT Log";

    [Test]
    procedure SH_Insert_OneFieldExt()
    var
        SH: Record "Sales Header";
    begin
        Log.Reset();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH.Insert(true);
        Expect('SH.LOC', '');
    end;

    [Test]
    procedure SH_Delete_OneFieldExt()
    var
        SH: Record "Sales Header";
    begin
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH.Insert(true);
        SH."Applies-to ID" := 'NXTAPPLY';
        SH.Modify(false);
        Log.Reset();
        SH.Delete(true);
        Expect('SH.INC', 'NXTAPPLY');
    end;

    // A row of a DeleteAll(true): xRec is the row as DeleteAll read it, with the caller's filters (corpus PR 2010 at a4033236,
    // XRecOwnValidateTests.al SalesHeader_DeleteAll).
    [Test]
    procedure SH_DeleteAll_OneFieldExt()
    var
        SH: Record "Sales Header";
        Filters: Text;
    begin
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH.Insert(true);
        SH."Applies-to ID" := 'NXTAPPLY';
        SH.Modify(false);
        Log.Reset();
        SH.SetRange("Document Type", SH."Document Type");
        SH.SetRange("No.", SH."No.");
        Filters := SH.GetFilters();
        SH.DeleteAll(true);
        Expect('SH.INC', 'NXTAPPLY');
        Expect('SH.INCF', Filters);
    end;

    [Test]
    procedure PH_Insert_OneFieldExt()
    var
        PH: Record "Purchase Header";
    begin
        Log.Reset();
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH.Insert(true);
        Expect('PH.SELL', '');
    end;

    [Test]
    procedure PH_Delete_OneFieldExt()
    var
        PH: Record "Purchase Header";
    begin
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH.Insert(true);
        PH."Applies-to ID" := 'NXTAPPLY';
        PH.Modify(false);
        Log.Reset();
        PH.Delete(true);
        Expect('PH.INC', 'NXTAPPLY');
    end;

    [Test]
    procedure Job_Insert_ExtDeclaresOnBeforeInsert()
    var
        Jb: Record Job;
    begin
        Log.Reset();
        Jb.Init();
        Jb.Insert(true);
        Expect('JOB.WPM', '');
    end;

    // A Validate in an OnAfterInsertEvent subscriber is not in a trigger of the call: it keeps main's xRec, Rec before
    // the Validate.
    [Test]
    procedure SH_Insert_SubscriberValidates()
    var
        SH: Record "Sales Header";
    begin
        Log.Reset();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."Your Reference" := 'NXTSUB';
        SH."Applies-to ID" := 'NXTCALL';
        SH.Insert(true);
        Expect('SH.INC', 'NXTSUB');
    end;

    // A temporary Sales Header: the same copy at the call (corpus PR 2010 at a4033236, XRecOwnValidateTests.al
    // SalesHeader_Insert_Temporary).
    [Test]
    procedure SH_Insert_Temporary()
    var
        SH: Record "Sales Header" temporary;
    begin
        Log.Reset();
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH.Insert(true);
        Expect('SH.LOC', '');
    end;

    // DeleteAll(true) without filters, on the only Sales Header: xRec is the row as read (corpus PR 2010 at a4033236,
    // XRecOwnValidateTests.al T1_DeleteAll_NoFilter, an app table with one field-only extension).
    [Test]
    procedure SH_DeleteAll_NoFilter()
    var
        SH: Record "Sales Header";
    begin
        SH.DeleteAll(false);
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH.Insert(true);
        SH."Applies-to ID" := 'NXTAPPLY';
        SH.Modify(false);
        Log.Reset();
        SH.Reset();
        SH.DeleteAll(true);
        Expect('SH.INC', 'NXTAPPLY');
    end;

    // The extension's OnBeforeInsert runs TestField on Rec and then writes Description: part (2) of the assumption (xRec
    // after the extension's OnBeforeInsert) is not measured after TestField, so the call hands the trigger's xRec out to no
    // Validate, and the Validate of WIP Posting Method keeps main's xRec, Rec before the Validate. The No. is set by the
    // caller, so main's xRec and the record at the call agree on it.
    [Test]
    procedure Job_Insert_ExtRunsTestField()
    var
        Jb: Record Job;
    begin
        Log.Reset();
        Jb.Init();
        Jb."No." := 'NXTJOB1';
        Jb.Description := 'CHECK';
        Jb.Insert(true);
        Expect('JOB.WPM', 'NXTJOB1');
    end;

    // The copy at the call, BC's empty No. before the number series fills it: a temporary Job on the measured insert path
    // (extension 70404 declares OnBeforeInsert), the shape of XRecOwnValidateTests.al Job_Insert_Temporary.
    [Test]
    procedure Job_Insert_Temporary_ExtDeclares()
    var
        Jb: Record Job temporary;
    begin
        Log.Reset();
        Jb.Init();
        Jb.Insert(true);
        Expect('JOB.WPM', '');
    end;

    // The copy at the call: G/L Budget Entry's OnInsert raises OnInsertOnAfterUpdateDimSets before its Validate, and a
    // subscriber of this app runs LockTable on Rec there, the shape of XRecOwnValidateTests.al
    // GLBudgetEntry_Insert_SubscriberLocksRec.
    [Test]
    procedure GLBE_Insert_SubscriberLocksRec()
    begin
        InsertBudgetEntry('NXTB');
        Expect('GLBE.DIM', 'CALLER|Yes');
    end;

    // Keep-main neighbors: the shapes the cells do not measure keep main's answer.

    // A DeleteAll(true) on a temporary Sales Header, which no cell measures (XRecOwnValidateTests.al header, "Not
    // measured"): Sales Header's own Validate keeps main's xRec.
    [Test]
    procedure SH_DeleteAll_Temporary()
    var
        SH: Record "Sales Header" temporary;
    begin
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'NXTTMP1';
        SH."Applies-to ID" := 'NXTAPPLY';
        SH.Insert(false);
        Log.Reset();
        SH.SetRange("No.", 'NXTTMP1');
        SH.DeleteAll(true);
        Expect('SH.INC', '');
    end;

    // FieldNo on Rec in the subscriber of OnInsertOnAfterUpdateDimSets: the cell measures FieldNo by Microsoft's code only
    // (GLBudgetEntry_Insert :433), so the Validate keeps main's xRec.
    [Test]
    procedure GLBE_Insert_SubscriberFieldNo()
    begin
        InsertBudgetEntry('NXTF');
        Expect('GLBE.DIM', 'CALLER|No');
    end;

    // LockTable on Rec in a procedure the subscriber calls: the cell measures it in the subscriber's own body only
    // (GLBudgetEntry_Insert_SubscriberLocksRec :988), so the Validate keeps main's xRec.
    [Test]
    procedure GLBE_Insert_SubscriberProcLocksRec()
    begin
        InsertBudgetEntry('NXTP');
        Expect('GLBE.DIM', 'CALLER|No');
    end;

    // LockTable on Rec in a subscriber whose body differs from the cell's in its text only (it writes Rec first, and calls
    // no procedure): the cell measures its own body only (XRecOwnValidateObjects.al:624-627), so the Validate keeps main's
    // xRec.
    [Test]
    procedure GLBE_Insert_SubscriberOtherBody()
    begin
        InsertBudgetEntry('NXTW');
        Expect('GLBE.DIM', 'SUBS|No');
    end;

    // The cell's body in a subscriber that also subscribes to a second event: the cell's subscriber subscribes to
    // OnInsertOnAfterUpdateDimSets only (XRecOwnValidateObjects.al:622), so the Validate keeps main's xRec.
    [Test]
    procedure GLBE_Insert_SubscriberTwoEvents()
    begin
        InsertBudgetEntry('NXTS');
        Expect('GLBE.DIM', 'CALLER|No');
    end;

    // Delete(true) on a temporary Purchase Header, which no cell measures (OWN_VALIDATE_CELLS has Delete on a temporary
    // Sales Header only): Purchase Header's own Validate keeps main's xRec.
    [Test]
    procedure PH_Delete_Temporary()
    var
        PH: Record "Purchase Header" temporary;
    begin
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'NXTTMP1';
        PH."Applies-to ID" := 'NXTAPPLY';
        PH.Insert(false);
        Log.Reset();
        PH.Delete(true);
        Expect('PH.INC', '');
    end;

    // A Validate in the OnBeforeDelete of a table extension of this app on Standard Text, a Microsoft table, in a row of a
    // DeleteAll(true): the cells measure extensions in the table's own app on a table outside Microsoft's apps
    // (ER_DeleteAll_Range :1116), so the copy follows Rec's view, as on main.
    [Test]
    procedure ST_DeleteAll_ExtValidates()
    var
        ST: Record "Standard Text";
    begin
        ST.SetRange(Code, 'NXT1', 'NXT2');
        ST.DeleteAll(false);
        ST.Init();
        ST.Code := 'NXT1';
        ST.Description := 'ROW1';
        ST.Insert(false);
        Log.Reset();
        ST.DeleteAll(true);
        ExpectFields('ST.DESC', 'ROW1');
    end;

    // SB cell on Sales Header: an OnBeforeDeleteEvent subscriber of this app assigns Your Reference before the own OnDelete
    // of a DeleteAll(true) row; the Validate there still gets the row as read with the caller's filters (corpus PR 2010 at
    // a4033236 XRecOwnValidateTests.al:2557 SalesHeader_DeleteAll_SubscriberAssigns, `SH.INC r=XOV51| x=XOV51|XOVA1|`).
    [Test]
    procedure SH_DeleteAll_SubscriberAssigns()
    var
        Filters: Text;
    begin
        Filters := SHDeleteAllWithSubscriber('ASSIGN');
        Expect('SH.INC', 'NXTAPPLY');
        Expect('SH.INCF', Filters);
    end;

    // The subscriber validates Your Reference: the same (SalesHeader_DeleteAll_SubscriberValidates :2574).
    [Test]
    procedure SH_DeleteAll_SubscriberValidates()
    var
        Filters: Text;
    begin
        Filters := SHDeleteAllWithSubscriber('VALIDATE');
        Expect('SH.INC', 'NXTAPPLY');
        Expect('SH.INCF', Filters);
    end;

    // The subscriber only reads Rec: the same (SalesHeader_DeleteAll_SubscriberReads :2594).
    [Test]
    procedure SH_DeleteAll_SubscriberReads()
    var
        Filters: Text;
    begin
        Filters := SHDeleteAllWithSubscriber('READ');
        ExpectNoted('SH.S');
        Expect('SH.INC', 'NXTAPPLY');
        Expect('SH.INCF', Filters);
    end;

    // The assignment on Purchase Header: no SB cell runs that table (its DeleteAll cell, PurchaseHeader_DeleteAll :395, has
    // no subscriber), so its own Validate keeps main's xRec; the test reports that it ran.
    [Test]
    procedure PH_DeleteAll_SubscriberAssignsKeepsMain()
    var
        PH: Record "Purchase Header";
        Act: Codeunit "NXT Sub Act";
        Subs: Codeunit "NXT Delete Subs";
    begin
        PH.Init();
        PH."Document Type" := PH."Document Type"::Order;
        PH."No." := 'NXTSUB1';
        PH."Applies-to ID" := 'NXTAPPLY';
        PH.Insert(false);
        Log.Reset();
        PH.SetRange("Document Type", PH."Document Type");
        PH.SetRange("No.", PH."No.");
        Act.SetAct('ASSIGN');
        BindSubscription(Subs);
        PH.DeleteAll(true);
        UnbindSubscription(Subs);
        Act.SetAct('');
        ExpectNoted('PH.INC');
    end;

    // The extension's OnBeforeInsert runs SetFilter on Rec, which ends the measured shape: the run refuses on main and on the
    // head (neighbor-diff shows no difference), so the expectation is never reached.
    [Test]
    procedure Job_Insert_ExtTouchesRec()
    var
        Jb: Record Job;
    begin
        Log.Reset();
        Jb.Init();
        Jb.Description := 'TOUCH';
        Jb.Insert(true);
        Expect('JOB.WPM', '');
    end;

    local procedure InsertBudgetEntry(BudgetName: Code[10])
    var
        GLBN: Record "G/L Budget Name";
        GLBE: Record "G/L Budget Entry";
    begin
        GLBE.SetRange("Budget Name", BudgetName);
        GLBE.DeleteAll(false);
        if not GLBN.Get(BudgetName) then begin
            GLBN.Init();
            GLBN.Name := BudgetName;
            GLBN.Insert(false);
        end;
        Log.Reset();
        GLBE.Reset();
        GLBE.Init();
        GLBE."Budget Name" := BudgetName;
        GLBE."G/L Account No." := 'NXTACC';
        GLBE.Date := WorkDate();
        GLBE.Description := 'CALLER';
        GLBE.Insert(true);
    end;

    // One Sales Header with its Applies-to ID, inserted without its triggers and deleted by DeleteAll(true) under the SB
    // cells' caller, one wildcard filter on No. (SalesHeader_DeleteAll_Subscriber* :2557-:2594, `XOV5*`), while the
    // subscriber acts by SubAct; returns the caller's filters.
    local procedure SHDeleteAllWithSubscriber(SubAct: Code[20]) Filters: Text
    var
        SH: Record "Sales Header";
        Act: Codeunit "NXT Sub Act";
        Subs: Codeunit "NXT Delete Subs";
    begin
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'NXTSUB1';
        SH."Applies-to ID" := 'NXTAPPLY';
        SH.Insert(false);
        Log.Reset();
        SH.SetFilter("No.", 'NXTSUB*');
        Filters := SH.GetFilters();
        Act.SetAct(SubAct);
        BindSubscription(Subs);
        SH.DeleteAll(true);
        UnbindSubscription(Subs);
        Act.SetAct('');
    end;

    // For a shape no cell measures, where main's xRec may differ from BC's: reports only that the site ran.
    local procedure ExpectNoted(Site: Text)
    begin
        if Log.Get(Site) = '<not noted>' then
            Error('%1: not noted', Site);
    end;

    local procedure Expect(Site: Text; Expected: Text)
    begin
        if Log.Get(Site) <> Expected then
            Error('%1: expected ''%2'', got ''%3''', Site, Expected, Log.Get(Site));
    end;

    // For a layout no cell measures, where the Validate keeps main's xRec: reads xRec's fields only. Every measured layout
    // gives the row's fields with the caller's filters (T0_DeleteAll_Range :783 to T6_DeleteAll_Range :1855,
    // ER_DeleteAll_Range :1116), so main's empty filters there come from the bug and are not asserted.
    local procedure ExpectFields(Site: Text; Expected: Text)
    begin
        if FieldsOf(Log.Get(Site)) <> Expected then
            Error('%1: expected fields ''%2'', got ''%3''', Site, Expected, Log.Get(Site));
    end;

    local procedure FieldsOf(Logged: Text): Text
    begin
        if StrPos(Logged, '/') = 0 then
            exit(Logged);
        exit(CopyStr(Logged, 1, StrPos(Logged, '/') - 1));
    end;
}
