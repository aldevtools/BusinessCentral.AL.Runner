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

// Preview neighbors of path (18) (review round 1): the preview codeunit of corpus PR 1723 with one publisher per shape. Shape
// 1 raises the local integration event a StaticAutomatic subscriber listens to; 2 the local integration event of the manual
// subscriber bound on the caller's instance; 3 the public integration event of another codeunit; 4 a local business event.
codeunit 88446 "CNN Preview Shapes"
{
    procedure Preview(Subscriber: Variant; RecVar: Variant; Shape: Integer)
    begin
        PreviewStart(Subscriber, RecVar, Shape);
    end;

    [CommitBehavior(CommitBehavior::Error)]
    local procedure PreviewStart(Subscriber: Variant; RecVar: Variant; Shape: Integer)
    begin
        RunPreview(Subscriber, RecVar, Shape);
        Error('');
    end;

    local procedure RunPreview(Subscriber: Variant; RecVar: Variant; Shape: Integer): Boolean
    var
        Other: Codeunit "CNN Other Publisher";
        Result: Boolean;
    begin
        case Shape of
            1:
                OnRunPreviewStatic(Result, Subscriber, RecVar);
            2:
                OnRunPreviewCaller(Result, Subscriber, RecVar);
            3:
                Other.OnRunPreviewOther(Result, Subscriber, RecVar);
            4:
                OnRunPreviewBusiness(Result, Subscriber, RecVar);
        end;
        exit(Result);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRunPreviewStatic(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnRunPreviewCaller(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    begin
    end;

    [BusinessEvent(false)]
    local procedure OnRunPreviewBusiness(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    begin
    end;
}

// The publisher of shape 3: a public integration event of a codeunit other than the preview codeunit, raised by RunPreview.
codeunit 88447 "CNN Other Publisher"
{
    [IntegrationEvent(false, false)]
    procedure OnRunPreviewOther(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    begin
    end;
}

// The preview codeunit of corpus PR 1723 with [CommitBehavior(CommitBehavior::Ignore)] on RunPreview, and a second public
// entry PreviewIgnored with [CommitBehavior(CommitBehavior::Ignore)] itself.
codeunit 88439 "CNN Preview Ignore"
{
    procedure Preview(Subscriber: Variant; RecVar: Variant)
    begin
        PreviewStart(Subscriber, RecVar);
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
    procedure PreviewIgnored(Subscriber: Variant; RecVar: Variant)
    begin
        PreviewStart(Subscriber, RecVar);
    end;

    [CommitBehavior(CommitBehavior::Error)]
    local procedure PreviewStart(Subscriber: Variant; RecVar: Variant)
    begin
        RunPreview(Subscriber, RecVar);
        Error('');
    end;

    [CommitBehavior(CommitBehavior::Ignore)]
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

// The manual yes/no preview shape subscribed to shapes 2 to 4 and to "CNN Preview Ignore". Preview binds a new declared local,
// as in the corpus, except for shape 2, where the test bound the instance Preview runs on, and shape 6, where Preview binds a
// global. Shape 5 calls "CNN Preview Ignore".Preview, shape 7 its PreviewIgnored. Shape 8 binds the global while a local
// holds it too, shape 9 binds a local that a global holds too, shape 10 binds nothing and previews the instance BindKept
// bound in an earlier call.
codeunit 88448 "CNN YesNo Shapes"
{
    TableNo = "CKK Row";
    EventSubscriberInstance = Manual;

    var
        WhseActivityPost: Codeunit "CNC Holder Real";
        BoundYesNo: Codeunit "CNN YesNo Shapes";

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

    procedure Preview(var Row: Record "CKK Row"; Shape: Integer)
    var
        WhseActPostYesNo: Codeunit "CNN YesNo Shapes";
        GenJnlPostPreview: Codeunit "CNN Preview Shapes";
        IgnorePreview: Codeunit "CNN Preview Ignore";
    begin
        case Shape of
            2:
                GenJnlPostPreview.Preview(WhseActPostYesNo, Row, 2);
            5:
                begin
                    BindSubscription(WhseActPostYesNo);
                    IgnorePreview.Preview(WhseActPostYesNo, Row);
                end;
            6:
                begin
                    BindSubscription(BoundYesNo);
                    GenJnlPostPreview.Preview(BoundYesNo, Row, 2);
                end;
            8:
                begin
                    WhseActPostYesNo := BoundYesNo;
                    BindSubscription(BoundYesNo);
                    GenJnlPostPreview.Preview(BoundYesNo, Row, 2);
                end;
            9:
                begin
                    WhseActPostYesNo := BoundYesNo;
                    BindSubscription(WhseActPostYesNo);
                    GenJnlPostPreview.Preview(WhseActPostYesNo, Row, 2);
                end;
            10:
                GenJnlPostPreview.Preview(BoundYesNo, Row, 2);
            7:
                begin
                    BindSubscription(WhseActPostYesNo);
                    IgnorePreview.PreviewIgnored(WhseActPostYesNo, Row);
                end;
            else begin
                BindSubscription(WhseActPostYesNo);
                GenJnlPostPreview.Preview(WhseActPostYesNo, Row, Shape);
            end;
        end;
    end;

    // The measured Preview (CallPaths.al :398-405): its first statement binds a new declared local.
    procedure PreviewFirstBindsLocal(var Row: Record "CKK Row")
    var
        WhseActPostYesNo: Codeunit "CNN YesNo Shapes";
        GenJnlPostPreview: Codeunit "CNN Preview Shapes";
    begin
        BindSubscription(WhseActPostYesNo);
        GenJnlPostPreview.Preview(WhseActPostYesNo, Row, 2);
    end;

    // As PreviewFirstBindsLocal, but the first statement binds a global.
    procedure PreviewFirstBindsGlobal(var Row: Record "CKK Row")
    var
        GenJnlPostPreview: Codeunit "CNN Preview Shapes";
    begin
        BindSubscription(BoundYesNo);
        GenJnlPostPreview.Preview(BoundYesNo, Row, 2);
    end;

    // As PreviewFirstBindsLocal, but the binding of the new declared local is the second statement.
    procedure PreviewSecondBindsLocal(var Row: Record "CKK Row")
    var
        WhseActPostYesNo: Codeunit "CNN YesNo Shapes";
        GenJnlPostPreview: Codeunit "CNN Preview Shapes";
        Shape: Integer;
    begin
        Shape := 2;
        BindSubscription(WhseActPostYesNo);
        GenJnlPostPreview.Preview(WhseActPostYesNo, Row, Shape);
    end;

    // Binds a new declared local and keeps it in a global, so the binding outlives this call (shape 10 previews it).
    procedure BindKept()
    var
        WhseActPostYesNo: Codeunit "CNN YesNo Shapes";
    begin
        BindSubscription(WhseActPostYesNo);
        BoundYesNo := WhseActPostYesNo;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CNN Preview Shapes", 'OnRunPreviewCaller', '', false, false)]
    local procedure OnRunPreviewCaller(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    var
        Row: Record "CKK Row" temporary;
        WhseActPostYesNo: Codeunit "CNN YesNo Shapes";
    begin
        Row.Copy(RecVar, true);
        Result := WhseActPostYesNo.Run(Row);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CNN Other Publisher", 'OnRunPreviewOther', '', false, false)]
    local procedure OnRunPreviewOther(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    var
        Row: Record "CKK Row" temporary;
        WhseActPostYesNo: Codeunit "CNN YesNo Shapes";
    begin
        Row.Copy(RecVar, true);
        Result := WhseActPostYesNo.Run(Row);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CNN Preview Shapes", 'OnRunPreviewBusiness', '', false, false)]
    local procedure OnRunPreviewBusiness(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    var
        Row: Record "CKK Row" temporary;
        WhseActPostYesNo: Codeunit "CNN YesNo Shapes";
    begin
        Row.Copy(RecVar, true);
        Result := WhseActPostYesNo.Run(Row);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CNN Preview Ignore", 'OnRunPreview', '', false, false)]
    local procedure OnRunPreviewIgnore(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    var
        Row: Record "CKK Row" temporary;
        WhseActPostYesNo: Codeunit "CNN YesNo Shapes";
    begin
        Row.Copy(RecVar, true);
        Result := WhseActPostYesNo.Run(Row);
    end;
}

// The yes/no preview shape with a StaticAutomatic subscriber (no EventSubscriberInstance), subscribed to shape 1.
codeunit 88450 "CNN YesNo Static"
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
        SetParamsAndRunWhseActivityPost(Row);
    end;

    local procedure SetParamsAndRunWhseActivityPost(var Row: Record "CKK Row")
    begin
        WhseActivityPost.SetMode(1, false);
        WhseActivityPost.Run(Row);
    end;

    procedure Preview(var Row: Record "CKK Row")
    var
        WhseActPostYesNo: Codeunit "CNN YesNo Static";
        GenJnlPostPreview: Codeunit "CNN Preview Shapes";
    begin
        GenJnlPostPreview.Preview(WhseActPostYesNo, Row, 1);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CNN Preview Shapes", 'OnRunPreviewStatic', '', false, false)]
    local procedure OnRunPreviewStatic(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    var
        Row: Record "CKK Row" temporary;
        WhseActPostYesNo: Codeunit "CNN YesNo Static";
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

    // Path (18) with a StaticAutomatic subscriber: no BindSubscription, the subscriber runs on an instance of its own.
    [Test]
    procedure Preview_StaticSubscriber()
    var
        YesNo: Codeunit "CNN YesNo Static";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Commit();
        asserterror YesNo.Preview(Row);
    end;

    // Path (18) with the subscriber bound on the instance that calls the preview (the test binds it), not a new one.
    [Test]
    procedure Preview_SubscriberOnCallerInstance()
    var
        YesNo: Codeunit "CNN YesNo Shapes";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Commit();
        BindSubscription(YesNo);
        asserterror YesNo.Preview(Row, 2);
    end;

    // Path (18) with the event a public integration event of another codeunit, raised by RunPreview.
    [Test]
    procedure Preview_PublisherInOtherCodeunit()
    var
        YesNo: Codeunit "CNN YesNo Shapes";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Commit();
        asserterror YesNo.Preview(Row, 3);
    end;

    // Path (18) with the event a local business event of the preview codeunit.
    [Test]
    procedure Preview_BusinessEvent()
    var
        YesNo: Codeunit "CNN YesNo Shapes";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Commit();
        asserterror YesNo.Preview(Row, 4);
    end;

    // Path (18) with [CommitBehavior(CommitBehavior::Ignore)] on RunPreview.
    [Test]
    procedure Preview_RunPreviewCommitIgnore()
    var
        YesNo: Codeunit "CNN YesNo Shapes";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Commit();
        asserterror YesNo.Preview(Row, 5);
    end;

    // Path (18) with Preview binding a global of the yes/no codeunit, not a new declared local.
    [Test]
    procedure Preview_BindsGlobal()
    var
        YesNo: Codeunit "CNN YesNo Shapes";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Commit();
        asserterror YesNo.Preview(Row, 6);
    end;

    // Path (18) with [CommitBehavior(CommitBehavior::Ignore)] on the preview codeunit's public procedure.
    [Test]
    procedure Preview_PublicPreviewCommitIgnore()
    var
        YesNo: Codeunit "CNN YesNo Shapes";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Commit();
        asserterror YesNo.Preview(Row, 7);
    end;

    // Path (18) with Preview binding the global while a declared local holds the same instance.
    [Test]
    procedure Preview_BindsGlobalAlsoInLocal()
    var
        YesNo: Codeunit "CNN YesNo Shapes";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Commit();
        asserterror YesNo.Preview(Row, 8);
    end;

    // Path (18) with Preview binding a declared local whose instance a global of the yes/no codeunit holds too.
    [Test]
    procedure Preview_BindsLocalOfGlobal()
    var
        YesNo: Codeunit "CNN YesNo Shapes";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Commit();
        asserterror YesNo.Preview(Row, 9);
    end;

    // Path (18) with the binding made by an earlier call of the same instance at the same depth (BindKept), not by Preview.
    [Test]
    procedure Preview_BindingFromEarlierCall()
    var
        YesNo: Codeunit "CNN YesNo Shapes";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Commit();
        YesNo.BindKept();
        asserterror YesNo.Preview(Row, 10);
    end;

    // Path (18) in the codeunits of this app, as measured: Preview's first statement binds a new declared local.
    [Test]
    procedure Preview_FirstBindsLocal()
    var
        YesNo: Codeunit "CNN YesNo Shapes";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Commit();
        asserterror YesNo.PreviewFirstBindsLocal(Row);
    end;

    // Path (18) with Preview's first statement binding a global, not a declared local.
    [Test]
    procedure Preview_FirstBindsGlobal()
    var
        YesNo: Codeunit "CNN YesNo Shapes";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Commit();
        asserterror YesNo.PreviewFirstBindsGlobal(Row);
    end;

    // Path (18) with the binding of the new declared local as Preview's second statement.
    [Test]
    procedure Preview_SecondBindsLocal()
    var
        YesNo: Codeunit "CNN YesNo Shapes";
        Row: Record "CKK Row" temporary;
    begin
        Header(Row);
        Commit();
        asserterror YesNo.PreviewSecondBindsLocal(Row);
    end;
}
