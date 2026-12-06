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

    local procedure Expect(Site: Text; Expected: Text)
    begin
        if Log.Get(Site) <> Expected then
            Error('%1: expected ''%2'', got ''%3''', Site, Expected, Log.Get(Site));
    end;
}
