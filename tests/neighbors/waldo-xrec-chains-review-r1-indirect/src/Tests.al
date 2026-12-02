// Review round 1 of the xRec chains (al-runner issue 6924): A_ExtAppNotDeclaredByTestApp keeps main's answer. The extension and
// the codeunit are in an app the test app declares only through a middle app (deps/nwi-m); in corpus PR 1837 the test app
// declares XApp A itself (tests/al-language/app.json:22-27).
codeunit 54980 "NWI Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure NewLine(var SL: Record "Sales Line")
    var
        SH: Record "Sales Header";
    begin
        SL.SetFilter("Document No.", 'XWI*');
        SL.DeleteAll(false);
        SH.SetFilter("No.", 'XWI*');
        SH.DeleteAll(false);
        SH.Init();
        SH."Document Type" := SH."Document Type"::Order;
        SH."No." := 'XWI100';
        SH.Insert(false);
        SL.Init();
        SL."Document Type" := SL."Document Type"::Order;
        SL."Document No." := 'XWI100';
        SL."Line No." := 10000;
        SL.Type := SL.Type::"G/L Account";
        SL."No." := 'XWIGL';
        SL.Quantity := 5;
        SL."Description 2" := 'CALLER';
    end;

    [Test]
    procedure A_ExtAppNotDeclaredByTestApp()
    var
        SL: Record "Sales Line";
        Mode: Codeunit "NWI Mode";
    begin
        NewLine(SL);
        Mode.Start('varchg');
        SL.Insert(true);
        if Mode.Stop() = 0 then
            Error('the chain did not run');
    end;

    // A control that passes on both binaries, so the app is compared: the extension does nothing while the mode is empty.
    [Test]
    procedure Control_InsertWithoutChain()
    var
        SL: Record "Sales Line";
        Mode: Codeunit "NWI Mode";
    begin
        NewLine(SL);
        SL.Insert(true);
        if Mode.Stop() <> 0 then
            Error('the chain ran');
    end;
}
