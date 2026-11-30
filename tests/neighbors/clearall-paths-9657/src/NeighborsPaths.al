// Neighbors of the call paths (8) to (18) of assumption clear-all-uncalled-register-tree: each test changes one fact of a
// measured path (corpus PR 1723 ClearSharedCodeunitCallPaths.al, PR 1650 ClearSharedCodeunitNeverCalledShapes.al). Each
// reaches the same ClearAll of "CNC Owner Internal" over the never-called "CNC Reg" and refuses on main and on head.

codeunit 88440 "CNN Library"
{
    procedure PostLocal(var Row: Record "CKK Row")
    var
        WhseActivityPost: Codeunit "CNC Holder Real";
    begin
        WhseActivityPost.SetMode(1, false);
        WhseActivityPost.Run(Row);
    end;

    procedure PostGuardedViaPublic(var Row: Record "CKK Row")
    begin
        PostGuarded(Row);
    end;

    procedure PostGuarded(var Row: Record "CKK Row")
    var
        WhseActivityPost: Codeunit "CNC Holder Real";
    begin
        WhseActivityPost.SetMode(1, false);
        if WhseActivityPost.Run(Row) then;
    end;

    procedure PostViaLocal(var Row: Record "CKK Row")
    begin
        PostFromLocal(Row);
    end;

    local procedure PostFromLocal(var Row: Record "CKK Row")
    var
        WhseActivityPost: Codeunit "CNC Holder Real";
    begin
        WhseActivityPost.SetMode(1, false);
        WhseActivityPost.Run(Row);
    end;
}

// A plain codeunit, no test codeunit, calls the library.
codeunit 88441 "CNN Caller"
{
    procedure Post(var Row: Record "CKK Row")
    var
        LibraryWarehouse: Codeunit "CNN Library";
    begin
        LibraryWarehouse.PostLocal(Row);
    end;
}

// The yes/no shape with three local procedures between its OnRun and the Run of the holder.
codeunit 88442 "CNN YesNo Deep"
{
    TableNo = "CKK Row";

    var
        WhseActivityPost: Codeunit "CNC Holder Real";

    trigger OnRun()
    begin
        Code(Rec);
    end;

    local procedure Code(var Row: Record "CKK Row")
    begin
        Middle(Row);
    end;

    local procedure Middle(var Row: Record "CKK Row")
    begin
        SetParamsAndRunWhseActivityPost(Row);
    end;

    local procedure SetParamsAndRunWhseActivityPost(var Row: Record "CKK Row")
    begin
        WhseActivityPost.SetMode(1, false);
        WhseActivityPost.Run(Row);
    end;
}

// The yes/no shape with the holder in a local of SetParamsAndRunWhseActivityPost, not a global.
codeunit 88443 "CNN YesNo LocalHolder"
{
    TableNo = "CKK Row";

    trigger OnRun()
    begin
        Code(Rec);
    end;

    local procedure Code(var Row: Record "CKK Row")
    begin
        SetParamsAndRunWhseActivityPost(Row);
    end;

    local procedure SetParamsAndRunWhseActivityPost(var Row: Record "CKK Row")
    var
        WhseActivityPost: Codeunit "CNC Holder Real";
    begin
        WhseActivityPost.SetMode(1, false);
        WhseActivityPost.Run(Row);
    end;
}

// The preview codeunit of corpus PR 1723 without [CommitBehavior(CommitBehavior::Error)] on PreviewStart.
codeunit 88444 "CNN Preview NoCB"
{
    procedure Preview(Subscriber: Variant; RecVar: Variant)
    begin
        PreviewStart(Subscriber, RecVar);
    end;

    local procedure PreviewStart(Subscriber: Variant; RecVar: Variant)
    begin
        RunPreview(Subscriber, RecVar);
        Error('');
    end;

    local procedure RunPreview(Subscriber: Variant; RecVar: Variant): Boolean
    var
        Result: Boolean;
    begin
        OnRunPreview(Result, Subscriber, RecVar);
        exit(Result);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    begin
    end;
}

// The yes/no preview shape bound to "CNN Preview NoCB".
codeunit 88445 "CNN YesNo NoCB"
{
    TableNo = "CKK Row";
    EventSubscriberInstance = Manual;

    var
        WhseActivityPost: Codeunit "CNC Holder Real";

    trigger OnRun()
    begin
        Code(Rec);
    end;

    local procedure Code(var Row: Record "CKK Row")
    begin
        SetParamsAndRunWhseActivityPost(Row);
    end;

    local procedure SetParamsAndRunWhseActivityPost(var Row: Record "CKK Row")
    begin
        WhseActivityPost.SetMode(1, false);
        WhseActivityPost.Run(Row);
    end;

    procedure Preview(var Row: Record "CKK Row")
    var
        WhseActPostYesNo: Codeunit "CNN YesNo NoCB";
        GenJnlPostPreview: Codeunit "CNN Preview NoCB";
    begin
        BindSubscription(WhseActPostYesNo);
        GenJnlPostPreview.Preview(WhseActPostYesNo, Row);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CNN Preview NoCB", 'OnRunPreview', '', false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    var
        Row: Record "CKK Row" temporary;
        WhseActPostYesNo: Codeunit "CNN YesNo NoCB";
    begin
        Row.Copy(RecVar, true);
        Result := WhseActPostYesNo.Run(Row);
    end;
}

codeunit 88449 "CNN Path Neighbors"
{
    Subtype = Test;

    var
        LibraryWarehouse: Codeunit "CNP Library";

    local procedure Header(var Row: Record "CKK Row" temporary)
    begin
        Row.Reset();
        Row.DeleteAll();
        Row."No." := 1;
        Row.Insert();
    end;

    local procedure OneLocal(var Row: Record "CKK Row" temporary)
    begin
        LibraryWarehouse.PostInventoryActivity(Row, 1, false, false, 0);
    end;

    local procedure RunYesNoById(var Row: Record "CKK Row" temporary)
    begin
        Codeunit.Run(Codeunit::"CNP YesNo Run", Row);
    end;

    // Path (12) with one local procedure of the test instead of two.
    [Test]
    procedure Library_ViaOneTestLocal()
    var
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        OneLocal(Row);
    end;

    // Path (11) called by a plain codeunit, not by the test codeunit.
    [Test]
    procedure Library_FromPlainCodeunit()
    var
        Caller: Codeunit "CNN Caller";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Caller.Post(Row);
    end;

    // Path (15) reached through a public procedure of the library (guarded and via a public procedure together).
    [Test]
    procedure Library_GuardedViaPublic()
    var
        Lib: Codeunit "CNN Library";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Commit();
        Lib.PostGuardedViaPublic(Row);
    end;

    // Path (13) with the holder run from a local procedure of the library.
    [Test]
    procedure Library_HolderRunInLocal()
    var
        Lib: Codeunit "CNN Library";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Lib.PostViaLocal(Row);
    end;

    // Path (16) from a local procedure of the test, not the [Test] method.
    [Test]
    procedure CodeunitRun_FromTestLocal()
    var
        Spy: Codeunit "CNP Spy";
        Row: Record "CKK Row" temporary;
    begin
        Spy.Reset();
        Spy.Configure(1, false, false, 0, false);
        Header(Row);
        RunYesNoById(Row);
    end;

    // Path (10) with the Run's result used (`if Y.Run(Row) then`), after a Commit.
    [Test]
    procedure YesNo_VariableGuarded()
    var
        Y: Codeunit "CNC YesNo Real";
        Row: Record "CKK Row" temporary;
    begin
        Y.SetMode(1, false, false);
        Header(Row);
        Commit();
        if Y.Run(Row) then;
    end;

    // Path (10) with three local procedures in the yes/no codeunit.
    [Test]
    procedure YesNo_ThreeLocals()
    var
        Y: Codeunit "CNN YesNo Deep";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Y.Run(Row);
    end;

    // Path (10) with the holder in a local of the yes/no codeunit.
    [Test]
    procedure YesNo_LocalHolder()
    var
        Y: Codeunit "CNN YesNo LocalHolder";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Y.Run(Row);
    end;

    // The holder itself run by Codeunit.Run(Id, ...) from the test.
    [Test]
    procedure Holder_ById()
    var
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Codeunit.Run(Codeunit::"CNC Holder Real", Row);
    end;

    // Path (18) without CommitBehavior Error on the preview's PreviewStart.
    [Test]
    procedure Preview_NoCommitBehavior()
    var
        YesNo: Codeunit "CNN YesNo NoCB";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Commit();
        asserterror YesNo.Preview(Row);
    end;
}
