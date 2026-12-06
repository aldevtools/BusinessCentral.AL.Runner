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

    // A row of a DeleteAll(true): xRec is the row as DeleteAll read it (corpus PR CORPUSPR, XRecOwnValidateTests.al
    // SalesHeader_DeleteAll).
    [Test]
    procedure SH_DeleteAll_OneFieldExt()
    var
        SH: Record "Sales Header";
    begin
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH.Insert(true);
        SH."Applies-to ID" := 'NXTAPPLY';
        SH.Modify(false);
        Log.Reset();
        SH.SetRange("Document Type", SH."Document Type");
        SH.SetRange("No.", SH."No.");
        SH.DeleteAll(true);
        Expect('SH.INC', 'NXTAPPLY');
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

    // A temporary Sales Header: the same copy at the call (corpus PR CORPUSPR, XRecOwnValidateTests.al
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

    // DeleteAll(true) without filters, on the only Sales Header: xRec is the row as read (corpus PR CORPUSPR,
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

    [Test]
    procedure Own_Insert_ExtDeclaresOnBeforeInsert()
    var
        R: Record "NXT Own";
    begin
        Log.Reset();
        R.DeleteAll(false);
        R.Init();
        R."Entry No." := 1;
        R.Note := 'CALL';
        R.Insert(true);
        Expect('OWN.AUX', 'CALL');
    end;

    // The refused runs come last: a test after a refused one is flagged ran-after-refused-step.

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

    // The extension's OnBeforeInsert runs TestField on Rec and then writes Description: the call keeps its measured shape,
    // but part (2) of the assumption (xRec after the extension's OnBeforeInsert) is not measured after TestField, so the
    // trigger's xRec refuses its reads and so does the OnValidate's copy of the call. The No. is set, so Job's OnInsert
    // reads no xRec before the Validate. Main gives Rec before the Validate ('CHECKED').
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
        Expect('JOB.DESC', 'CHECK');
    end;

    local procedure Expect(Site: Text; Expected: Text)
    begin
        if Log.Get(Site) <> Expected then
            Error('%1: expected ''%2'', got ''%3''', Site, Expected, Log.Get(Site));
    end;
}
