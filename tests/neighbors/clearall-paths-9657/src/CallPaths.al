// Copies of corpus files (NeverCalledTree.al and NeverCalledShapes.al of corpus PR 1650 at its merge; CallPaths.al of open
// corpus PR 1723 at 4767ac94, ClearSharedCodeunitCallPaths.al), unchanged: line numbers below are the corpus file's plus 2.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); "CKK Row" (table 86270) of ClearSharedCodeunitGlobalKinds.al; "CNC Reg Entry",
// "CNC U", "CNC I" and "CNC Reg" (86890 to 86897) of ClearSharedCodeunitNeverCalledTree.al; "CNC Owner Internal" (86901) and
// "CNC Holder Real" (86910) of ClearSharedCodeunitNeverCalledShapes.al; own objects 88416 to 88422
// Probe: the call paths that reach the RealPath ClearAll of ClearSharedCodeunitNeverCalledShapes.al ("Sales-Post" ClearAll below
// "Whse.-Activity-Post", BC 29.0). The RealPath cells there run the holder from "CNC YesNo Real", itself run by Run on a codeunit
// variable of the test. These cells run the same holder ("CNC Holder Real") and owner ("CNC Owner Internal") on three other paths
// that Microsoft's tests take:
// - Library: a plain codeunit ("Library - Warehouse" shape, a global of the test) whose public PostInventoryActivity calls its public
//   PostAndPrintInventoryActivity, which holds the holder in a LOCAL variable: SetMode, Run, then Clear of the holder. Called from
//   the test directly, and through two local procedures of the test. Neighbors: the library as a local of the test, the holder
//   in a global of the library, a guarded `if Holder.Run(Row)`.
// - CodeunitRun: `Codeunit.Run(Codeunit::"CNP YesNo Run", Row)` from the test ("Whse.-Act.-Post (Yes/No)" shape: global holder,
//   local Code, local SetParamsAndRunWhseActivityPost, Run, then Clear). The settings and the views go through the
//   SingleInstance "CNP Spy", since the codeunit runs on a new instance. Neighbor: the guarded `if Codeunit.Run(...)`.
// - Preview: "CNP YesNo Prev".Preview binds a new instance of itself and calls "CNP Preview".Preview ("Gen. Jnl.-Post Preview"
//   shape: Preview, local PreviewStart with CommitBehavior Error, local RunPreview, integration event OnRunPreview); the bound
//   subscriber runs a new "CNP YesNo Prev" by `Result := YesNo.Run(Row)` (a guarded run), whose holder "CNP Holder Prev" raises
//   'Preview mode.' after PostWhseActivityLine (before its end-of-Code Clear), as "Whse.-Activity-Post" does in preview. Then
//   PreviewStart raises Error(''). Neighbor: the holder does not raise, so the guarded run succeeds and PreviewStart raises its
//   exit-state error.
// Readings (the register views of "CNC Holder Real"): owner = the owner's view right after its Run; inside = the holder's view
// after its own register run in PostWhseJnlLine; end = the holder's view at the end of Code before its Clear; after = the
// holder's view after Run returned; second = after the caller ran the register through the holder once more; cleared = the
// caller's holder variable after its Clear. Mode 1: the owner writes Cnt 21 right after its ClearAll; mode 2: the owner runs the
// register right after its ClearAll (entry row 5 after row 4). al-runner issue 9657.
// Cells named <name>_AfterCommit run the same steps with Commit() right after Header(Row), before the guarded run (Microsoft's
// preview test commits right before the preview; the guarded library and guarded Codeunit.Run cells are neighbors).
// What BC did (observed on local BC 27.5, 28.5 and 29.0, the same values on all three):
// - Library and CodeunitRun paths: the owner's ClearAll clears the one shared register; the holder sees the owner's Cnt 21 write
//   (end = reg[0,0,0,,,21,...]); A and B below read defaults; the SingleInstance U and C/I keep their values; after the holder's
//   end-of-Code Clear the caller reads reg[0,0,0,,,0,...,false]. Mode 2: entry 5 with counter 1; the caller's second run inserts
//   entry 6. The same values as the RealPath cells of ClearSharedCodeunitNeverCalledShapes.al.
// - Every guarded run with a write transaction open (no Commit before it) fails with 'An error occurred and the transaction is
//   stopped. Contact your administrator or partner for further assistance.' (code DB:Ok); the run never starts (spy views
//   '<none>') and the asserterror rolls back the test's own writes back to the committed entry row 4 (entries[4:0;]). This holds
//   for the guarded library, the guarded Codeunit.Run and all five Preview cells.
// - After a Commit the guarded library and guarded Codeunit.Run return true with the unguarded values.
// - Preview after a Commit: the guarded run returns false with GetLastErrorText 'Preview mode.'; the holder's views up to the
//   error hold the unguarded values, 'end' is never reached; the preview ends with Error('') (empty text, code Dialog) and its
//   entries are rolled back. Without the holder's error the guarded run returns true and the preview raises 'The posting preview
//   has stopped because of a state that is not valid.' (code Dialog), the owner view is empty, and entry 5 stays
//   (entries[4:0;5:1;]).
// BC versions: 27, 28, 29
codeunit 88416 "CNP Spy"
{
    SingleInstance = true;

    var
        Views: Dictionary of [Text, Text];
        RunMode: Integer;
        RegisterInside: Boolean;
        RegisterAfter: Boolean;
        WriteBefore: Integer;
        HolderRaises: Boolean;

    procedure Reset()
    begin
        Clear(Views);
        RunMode := 0;
        RegisterInside := false;
        RegisterAfter := false;
        WriteBefore := 0;
        HolderRaises := false;
    end;

    procedure Configure(M: Integer; Inside: Boolean; After: Boolean; WriteV: Integer; Raises: Boolean)
    begin
        RunMode := M;
        RegisterInside := Inside;
        RegisterAfter := After;
        WriteBefore := WriteV;
        HolderRaises := Raises;
    end;

    procedure Mode(): Integer
    begin
        exit(RunMode);
    end;

    procedure Inside(): Boolean
    begin
        exit(RegisterInside);
    end;

    procedure After(): Boolean
    begin
        exit(RegisterAfter);
    end;

    procedure WriteValue(): Integer
    begin
        exit(WriteBefore);
    end;

    procedure Raises(): Boolean
    begin
        exit(HolderRaises);
    end;

    procedure Put(Name: Text; Value: Text)
    begin
        Views.Set(Name, Value);
    end;

    procedure View(Name: Text): Text
    begin
        if Views.ContainsKey(Name) then
            exit(Views.Get(Name));
        exit('<none>');
    end;
}

// "Library - Warehouse" shape: PostInventoryActivity -> PostAndPrintInventoryActivity, holder in a local, Run, Clear.
codeunit 88417 "CNP Library"
{
    var
        Views: Dictionary of [Text, Text];
        GlobalHolder: Codeunit "CNC Holder Real";

    procedure PostInventoryActivity(var Row: Record "CKK Row"; Mode: Integer; Inside: Boolean; After: Boolean; WriteV: Integer)
    begin
        PostAndPrintInventoryActivity(Row, Mode, Inside, After, WriteV);
    end;

    procedure PostAndPrintInventoryActivity(var Row: Record "CKK Row"; Mode: Integer; Inside: Boolean; After: Boolean; WriteV: Integer)
    var
        WhseActivityPost: Codeunit "CNC Holder Real";
    begin
        Clear(Views);
        if WriteV <> 0 then
            WhseActivityPost.WriteRegister(WriteV);
        WhseActivityPost.SetMode(Mode, Inside);
        WhseActivityPost.Run(Row);
        Views.Set('owner', WhseActivityPost.OwnerState());
        Views.Set('inside', WhseActivityPost.InsideState());
        Views.Set('end', WhseActivityPost.EndState());
        Views.Set('end.a', WhseActivityPost.EndStateA());
        Views.Set('end.b', WhseActivityPost.EndStateB());
        Views.Set('end.si', WhseActivityPost.EndStateSI());
        Views.Set('after', WhseActivityPost.State());
        if After then begin
            WhseActivityPost.RunReg();
            Views.Set('second', WhseActivityPost.State());
        end;
        Clear(WhseActivityPost);
        Views.Set('cleared', WhseActivityPost.State());
    end;

    procedure PostWithGlobalHolder(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        Clear(Views);
        GlobalHolder.SetMode(Mode, false);
        GlobalHolder.Run(Row);
        Views.Set('owner', GlobalHolder.OwnerState());
        Views.Set('end', GlobalHolder.EndState());
        Views.Set('after', GlobalHolder.State());
        if After then begin
            GlobalHolder.RunReg();
            Views.Set('second', GlobalHolder.State());
        end;
        Clear(GlobalHolder);
        Views.Set('cleared', GlobalHolder.State());
    end;

    procedure PostGuarded(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    var
        WhseActivityPost: Codeunit "CNC Holder Real";
    begin
        Clear(Views);
        WhseActivityPost.SetMode(Mode, false);
        if WhseActivityPost.Run(Row) then
            Views.Set('result', 'true')
        else
            Views.Set('result', 'false');
        Views.Set('owner', WhseActivityPost.OwnerState());
        Views.Set('end', WhseActivityPost.EndState());
        Views.Set('after', WhseActivityPost.State());
        if After then begin
            WhseActivityPost.RunReg();
            Views.Set('second', WhseActivityPost.State());
        end;
        Clear(WhseActivityPost);
    end;

    procedure View(Name: Text): Text
    begin
        if Views.ContainsKey(Name) then
            exit(Views.Get(Name));
        exit('<none>');
    end;
}

// "Whse.-Act.-Post (Yes/No)" shape run by Codeunit.Run: global holder, local Code, local SetParamsAndRunWhseActivityPost.
codeunit 88418 "CNP YesNo Run"
{
    TableNo = "CKK Row";

    var
        WhseActivityPost: Codeunit "CNC Holder Real";
        Spy: Codeunit "CNP Spy";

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
        if Spy.WriteValue() <> 0 then
            WhseActivityPost.WriteRegister(Spy.WriteValue());
        WhseActivityPost.SetMode(Spy.Mode(), Spy.Inside());
        WhseActivityPost.Run(Row);
        Spy.Put('owner', WhseActivityPost.OwnerState());
        Spy.Put('inside', WhseActivityPost.InsideState());
        Spy.Put('end', WhseActivityPost.EndState());
        Spy.Put('end.a', WhseActivityPost.EndStateA());
        Spy.Put('end.b', WhseActivityPost.EndStateB());
        Spy.Put('end.si', WhseActivityPost.EndStateSI());
        Spy.Put('after', WhseActivityPost.State());
        if Spy.After() then begin
            WhseActivityPost.RunReg();
            Spy.Put('second', WhseActivityPost.State());
        end;
        Clear(WhseActivityPost);
        Spy.Put('cleared', WhseActivityPost.State());
    end;
}

// "Whse.-Activity-Post" of the preview path: "CNC Holder Real" plus IsPreview, which raises 'Preview mode.' after
// PostWhseActivityLine, before the end-of-Code views and Clear.
codeunit 88419 "CNP Holder Prev"
{
    TableNo = "CKK Row";

    var
        WhseJnlRegisterLine: Codeunit "CNC Reg";
        Mode: Integer;
        RegisterInside: Boolean;
        IsPreview: Boolean;
        OwnerView: Text;
        InsideView: Text;
        BeforeErrorView: Text;
        EndView: Text;
        PreviewModeErr: Label 'Preview mode.';

    trigger OnRun()
    begin
        Code();
    end;

    local procedure Code()
    begin
        PostWhseActivityLine();
        if IsPreview then begin
            BeforeErrorView := WhseJnlRegisterLine.State();
            Error(PreviewModeErr);
        end;
        EndView := WhseJnlRegisterLine.State();
        Clear(WhseJnlRegisterLine);
    end;

    local procedure PostWhseActivityLine()
    begin
        PostSourceDoc();
        if RegisterInside then begin
            PostWhseJnlLine();
            InsideView := WhseJnlRegisterLine.State();
        end;
    end;

    local procedure PostSourceDoc()
    begin
        PostSourceDocument();
    end;

    local procedure PostSourceDocument()
    var
        SalesHeader: Record "CKK Row" temporary;
        SalesPost: Codeunit "CNC Owner Internal";
    begin
        SalesHeader."No." := 1;
        SalesHeader.Insert();
        Clear(SalesPost);
        SalesPost.SetWhseJnlRegisterCU(WhseJnlRegisterLine);
        SalesPost.SetMode(Mode);
        SalesPost.Run(SalesHeader);
        OwnerView := SalesPost.State();
    end;

    local procedure PostWhseJnlLine()
    var
        TempWhseJnlLine: Record "CKK Row" temporary;
    begin
        TempWhseJnlLine."No." := 7;
        TempWhseJnlLine.Insert();
        WhseJnlRegisterLine.Run(TempWhseJnlLine);
    end;

    procedure SetMode(M: Integer; RunInside: Boolean)
    begin
        Mode := M;
        RegisterInside := RunInside;
    end;

    procedure SetIsPreview(NewIsPreview: Boolean)
    begin
        IsPreview := NewIsPreview;
    end;

    procedure WriteRegister(V: Integer)
    begin
        WhseJnlRegisterLine.SetAll(V);
    end;

    procedure State(): Text
    begin
        exit(WhseJnlRegisterLine.State());
    end;

    procedure StateA(): Text
    begin
        exit(WhseJnlRegisterLine.StateA());
    end;

    procedure StateSI(): Text
    begin
        exit(WhseJnlRegisterLine.StateSI());
    end;

    procedure OwnerState(): Text
    begin
        exit(OwnerView);
    end;

    procedure InsideState(): Text
    begin
        exit(InsideView);
    end;

    procedure BeforeErrorState(): Text
    begin
        exit(BeforeErrorView);
    end;

    procedure EndState(): Text
    begin
        exit(EndView);
    end;
}

// "Whse.-Act.-Post (Yes/No)" of the preview path: Preview binds a new instance and calls "CNP Preview"; the bound subscriber runs
// a new instance by `Result := YesNo.Run(Row)`; OnRun -> local Code -> local SetParamsAndRunWhseActivityPost -> global holder.
codeunit 88420 "CNP YesNo Prev"
{
    TableNo = "CKK Row";
    EventSubscriberInstance = Manual;

    var
        WhseActivityPost: Codeunit "CNP Holder Prev";
        Spy: Codeunit "CNP Spy";
        IsPreview: Boolean;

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
        if Spy.WriteValue() <> 0 then
            WhseActivityPost.WriteRegister(Spy.WriteValue());
        WhseActivityPost.SetMode(Spy.Mode(), Spy.Inside());
        WhseActivityPost.SetIsPreview(IsPreview and Spy.Raises());
        WhseActivityPost.Run(Row);
        Spy.Put('end', WhseActivityPost.EndState());
        Spy.Put('after', WhseActivityPost.State());
        Clear(WhseActivityPost);
        Spy.Put('cleared', WhseActivityPost.State());
    end;

    procedure SetPreviewMode(NewPreviewMode: Boolean)
    begin
        IsPreview := NewPreviewMode;
    end;

    procedure Preview(var Row: Record "CKK Row")
    var
        WhseActPostYesNo: Codeunit "CNP YesNo Prev";
        GenJnlPostPreview: Codeunit "CNP Preview";
    begin
        BindSubscription(WhseActPostYesNo);
        GenJnlPostPreview.Preview(WhseActPostYesNo, Row);
    end;

    procedure HolderOwnerState(): Text
    begin
        exit(WhseActivityPost.OwnerState());
    end;

    procedure HolderInsideState(): Text
    begin
        exit(WhseActivityPost.InsideState());
    end;

    procedure HolderBeforeErrorState(): Text
    begin
        exit(WhseActivityPost.BeforeErrorState());
    end;

    procedure HolderState(): Text
    begin
        exit(WhseActivityPost.State());
    end;

    procedure HolderStateA(): Text
    begin
        exit(WhseActivityPost.StateA());
    end;

    procedure HolderStateSI(): Text
    begin
        exit(WhseActivityPost.StateSI());
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CNP Preview", 'OnRunPreview', '', false, false)]
    local procedure OnRunPreview(var Result: Boolean; Subscriber: Variant; RecVar: Variant)
    var
        Row: Record "CKK Row" temporary;
        WhseActPostYesNo: Codeunit "CNP YesNo Prev";
    begin
        Row.Copy(RecVar, true);
        WhseActPostYesNo.SetPreviewMode(true);
        Result := WhseActPostYesNo.Run(Row);
        Spy.Put('run.result', Format(Result, 0, 9));
        Spy.Put('run.error', GetLastErrorText());
        Spy.Put('owner', WhseActPostYesNo.HolderOwnerState());
        Spy.Put('inside', WhseActPostYesNo.HolderInsideState());
        Spy.Put('beforeerror', WhseActPostYesNo.HolderBeforeErrorState());
        Spy.Put('holder.afterrun', WhseActPostYesNo.HolderState());
        Spy.Put('holder.afterrun.a', WhseActPostYesNo.HolderStateA());
        Spy.Put('holder.afterrun.si', WhseActPostYesNo.HolderStateSI());
    end;
}

// "Gen. Jnl.-Post Preview" shape: Preview -> local PreviewStart (CommitBehavior Error) -> local RunPreview -> OnRunPreview.
codeunit 88421 "CNP Preview"
{
    var
        Spy: Codeunit "CNP Spy";
        PreviewExitStateErr: Label 'The posting preview has stopped because of a state that is not valid.';

    procedure Preview(Subscriber: Variant; RecVar: Variant)
    begin
        PreviewStart(Subscriber, RecVar);
    end;

    [CommitBehavior(CommitBehavior::Error)]
    local procedure PreviewStart(Subscriber: Variant; RecVar: Variant)
    var
        RunResult: Boolean;
    begin
        RunResult := RunPreview(Subscriber, RecVar);
        Spy.Put('preview.result', Format(RunResult, 0, 9));
        Spy.Put('preview.lasterror', GetLastErrorText());
        if RunResult or (GetLastErrorCallStack() = '') then
            Error(PreviewExitStateErr);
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

codeunit 88422 "CNP Path Test"
{
    Subtype = Test;

    var
        LibraryWarehouse: Codeunit "CNP Library";

    local procedure Prime(Seed: Integer)
    var
        UomMgt: Codeunit "CNC U";
        Impl: Codeunit "CNC I";
        Spy: Codeunit "CNP Spy";
    begin
        UomMgt.Set(Seed);
        Impl.SetFlag(true);
        Spy.Reset();
    end;

    local procedure CommitKnownEntries()
    begin
        // Commits entry row 4, so a rolled-back write of this test reads the same entries whatever ran before.
        ResetEntries(true);
        Commit();
    end;

    local procedure ResetEntries(WithRow: Boolean)
    var
        Entry: Record "CNC Reg Entry";
    begin
        Entry.DeleteAll();
        if WithRow then begin
            Entry."No." := 4;
            Entry.Runs := 0;
            Entry.Insert();
        end;
    end;

    local procedure Entries(): Text
    var
        Entry: Record "CNC Reg Entry";
        Result: Text;
    begin
        if Entry.FindSet() then
            repeat
                Result += StrSubstNo('%1:%2;', Entry."No.", Entry.Runs);
            until Entry.Next() = 0;
        exit('entries[' + Result + ']');
    end;

    local procedure Header(var Row: Record "CKK Row" temporary)
    begin
        Row."No." := 1;
        Row.Insert();
    end;

    local procedure RunYesNoGuarded(var Row: Record "CKK Row" temporary): Boolean
    begin
        exit(Codeunit.Run(Codeunit::"CNP YesNo Run", Row));
    end;

    local procedure ObserveLibrary(var Observer: Codeunit "Probe Observer"; Lib: Codeunit "CNP Library"; Names: Text)
    var
        Name: Text;
    begin
        foreach Name in Names.Split(',') do
            Observer.Observe(Name, Lib.View(Name));
    end;

    local procedure ObserveSpy(var Observer: Codeunit "Probe Observer"; Names: Text)
    var
        Spy: Codeunit "CNP Spy";
        Name: Text;
    begin
        foreach Name in Names.Split(',') do
            Observer.Observe(Name, Spy.View(Name));
    end;

    // Library: the holder in a local of the library's public procedure, called from the test.

    [Test]
    procedure Library_NeverCalled_OwnerWritesInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(201);
        Header(Row);
        LibraryWarehouse.PostInventoryActivity(Row, 1, false, false, 0);
        ObserveLibrary(Observer, LibraryWarehouse, 'owner,end,end.a,end.b,end.si,after,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end.a', 'a[0,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('end.b', 'b[0,,,0,,0,falsefalse,0,b label,b plain]w[w label,w plain]a[0,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('end.si', 'ci[Yes]u[201,No.: 201,u201,u label,u plain]|u[201,No.: 201,u201,u label,u plain]ci[Yes]u[201,No.: 201,u201,u label,u plain]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure Library_WrittenBefore_OwnerWritesInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(202);
        Header(Row);
        LibraryWarehouse.PostInventoryActivity(Row, 1, false, false, 5);
        ObserveLibrary(Observer, LibraryWarehouse, 'owner,end,end.a,end.b,end.si,after,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end.a', 'a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('end.b', 'b[0,,,0,,1,falsefalse,0,b label,b plain]w[w label,w plain]a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('end.si', 'ci[Yes]u[202,No.: 202,u202,u label,u plain]|u[202,No.: 202,u202,u label,u plain]ci[Yes]u[202,No.: 202,u202,u label,u plain]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure Library_NeverCalled_OwnerRunsInOnRun_ThenLibraryRuns()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(203);
        Header(Row);
        LibraryWarehouse.PostInventoryActivity(Row, 2, false, true, 0);
        ObserveLibrary(Observer, LibraryWarehouse, 'owner,end,after,second,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('end', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('second', 'reg[6,1,7,,,1,reg label,reg plain,true]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[4:0;5:1;6:1;]');
        Observer.Verify();
    end;

    [Test]
    procedure Library_NeverCalled_OwnerRunsInOnRun_HolderRunsInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(204);
        Header(Row);
        LibraryWarehouse.PostInventoryActivity(Row, 2, true, false, 0);
        ObserveLibrary(Observer, LibraryWarehouse, 'owner,inside,end,end.si,after,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('inside', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('end', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('end.si', 'ci[Yes]u[204,No.: 204,u204,u label,u plain]|u[204,No.: 204,u204,u label,u plain]ci[Yes]u[204,No.: 204,u204,u label,u plain]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[4:0;5:2;]');
        Observer.Verify();
    end;

    [Test]
    procedure Library_PostAndPrintDirect_OwnerWritesInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(205);
        Header(Row);
        LibraryWarehouse.PostAndPrintInventoryActivity(Row, 1, false, false, 0);
        ObserveLibrary(Observer, LibraryWarehouse, 'owner,end,after,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    // Library reached through two local procedures of the test ("SCM Orders IV" shape).

    local procedure CreateAndPostInventoryActivity(var Row: Record "CKK Row" temporary; Mode: Integer; Inside: Boolean; After: Boolean)
    begin
        PostInventoryActivity(Row, Mode, Inside, After);
    end;

    local procedure PostInventoryActivity(var Row: Record "CKK Row" temporary; Mode: Integer; Inside: Boolean; After: Boolean)
    begin
        LibraryWarehouse.PostInventoryActivity(Row, Mode, Inside, After, 0);
    end;

    [Test]
    procedure LibraryViaLocals_NeverCalled_OwnerWritesInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(206);
        Header(Row);
        CreateAndPostInventoryActivity(Row, 1, false, false);
        ObserveLibrary(Observer, LibraryWarehouse, 'owner,end,end.si,after,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end.si', 'ci[Yes]u[206,No.: 206,u206,u label,u plain]|u[206,No.: 206,u206,u label,u plain]ci[Yes]u[206,No.: 206,u206,u label,u plain]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure LibraryViaLocals_NeverCalled_OwnerRunsInOnRun_ThenLibraryRuns()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(207);
        Header(Row);
        CreateAndPostInventoryActivity(Row, 2, false, true);
        ObserveLibrary(Observer, LibraryWarehouse, 'owner,end,after,second,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('end', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('second', 'reg[6,1,7,,,1,reg label,reg plain,true]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[4:0;5:1;6:1;]');
        Observer.Verify();
    end;

    [Test]
    procedure LibraryViaLocals_NeverCalled_OwnerRunsInOnRun_HolderRunsInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(208);
        Header(Row);
        CreateAndPostInventoryActivity(Row, 2, true, false);
        ObserveLibrary(Observer, LibraryWarehouse, 'owner,inside,end,after,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('inside', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('end', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[4:0;5:2;]');
        Observer.Verify();
    end;

    // Library neighbors: the library in a local of the test; the holder in a global of the library; a guarded Run.

    [Test]
    procedure LibraryLocal_NeverCalled_OwnerRunsInOnRun_ThenLibraryRuns()
    var
        Observer: Codeunit "Probe Observer";
        Lib: Codeunit "CNP Library";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(209);
        Header(Row);
        Lib.PostInventoryActivity(Row, 2, false, true, 0);
        ObserveLibrary(Observer, Lib, 'owner,end,after,second,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('end', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('second', 'reg[6,1,7,,,1,reg label,reg plain,true]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[4:0;5:1;6:1;]');
        Observer.Verify();
    end;

    [Test]
    procedure LibraryGlobalHolder_NeverCalled_OwnerWritesInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(210);
        Header(Row);
        LibraryWarehouse.PostWithGlobalHolder(Row, 1, false);
        ObserveLibrary(Observer, LibraryWarehouse, 'owner,end,after,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure LibraryGlobalHolder_NeverCalled_OwnerRunsInOnRun_ThenLibraryRuns()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(211);
        Header(Row);
        LibraryWarehouse.PostWithGlobalHolder(Row, 2, true);
        ObserveLibrary(Observer, LibraryWarehouse, 'owner,end,after,second,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('end', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('second', 'reg[6,1,7,,,1,reg label,reg plain,true]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[4:0;5:1;6:1;]');
        Observer.Verify();
    end;

    [Test]
    procedure LibraryGuarded_NeverCalled_OwnerWritesInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CKK Row" temporary;
    begin
        CommitKnownEntries();
        ResetEntries(false);
        Prime(212);
        Header(Row);
        asserterror LibraryWarehouse.PostGuarded(Row, 1, false);
        Observer.ObserveError('run');
        ObserveLibrary(Observer, LibraryWarehouse, 'result,owner,end,after');
        Observer.Observe('entries', Entries());
        Observer.Expect('run|text', 'An error occurred and the transaction is stopped. Contact your administrator or partner for further assistance.');
        Observer.Expect('run|code', 'DB:Ok');
        Observer.Expect('result', '<none>');
        Observer.Expect('owner', '<none>');
        Observer.Expect('end', '<none>');
        Observer.Expect('after', '<none>');
        Observer.Expect('entries', 'entries[4:0;]');
        Observer.Verify();
    end;

    [Test]
    procedure LibraryGuarded_NeverCalled_OwnerRunsInOnRun_ThenLibraryRuns()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CKK Row" temporary;
    begin
        CommitKnownEntries();
        ResetEntries(true);
        Prime(213);
        Header(Row);
        asserterror LibraryWarehouse.PostGuarded(Row, 2, true);
        Observer.ObserveError('run');
        ObserveLibrary(Observer, LibraryWarehouse, 'result,owner,end,after,second');
        Observer.Observe('entries', Entries());
        Observer.Expect('run|text', 'An error occurred and the transaction is stopped. Contact your administrator or partner for further assistance.');
        Observer.Expect('run|code', 'DB:Ok');
        Observer.Expect('result', '<none>');
        Observer.Expect('owner', '<none>');
        Observer.Expect('end', '<none>');
        Observer.Expect('after', '<none>');
        Observer.Expect('second', '<none>');
        Observer.Expect('entries', 'entries[4:0;]');
        Observer.Verify();
    end;

    // CodeunitRun: Codeunit.Run(Codeunit::"CNP YesNo Run", Row) from the test.

    [Test]
    procedure CodeunitRun_NeverCalled_OwnerWritesInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(221);
        Spy.Configure(1, false, false, 0, false);
        Header(Row);
        Codeunit.Run(Codeunit::"CNP YesNo Run", Row);
        ObserveSpy(Observer, 'owner,end,end.a,end.b,end.si,after,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end.a', 'a[0,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('end.b', 'b[0,,,0,,0,falsefalse,0,b label,b plain]w[w label,w plain]a[0,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('end.si', 'ci[Yes]u[221,No.: 221,u221,u label,u plain]|u[221,No.: 221,u221,u label,u plain]ci[Yes]u[221,No.: 221,u221,u label,u plain]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure CodeunitRun_WrittenBefore_OwnerWritesInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(222);
        Spy.Configure(1, false, false, 5, false);
        Header(Row);
        Codeunit.Run(Codeunit::"CNP YesNo Run", Row);
        ObserveSpy(Observer, 'owner,end,end.a,end.b,end.si,after,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end.a', 'a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('end.b', 'b[0,,,0,,1,falsefalse,0,b label,b plain]w[w label,w plain]a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('end.si', 'ci[Yes]u[222,No.: 222,u222,u label,u plain]|u[222,No.: 222,u222,u label,u plain]ci[Yes]u[222,No.: 222,u222,u label,u plain]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure CodeunitRun_NeverCalled_OwnerRunsInOnRun_ThenYesNoRuns()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(223);
        Spy.Configure(2, false, true, 0, false);
        Header(Row);
        Codeunit.Run(Codeunit::"CNP YesNo Run", Row);
        ObserveSpy(Observer, 'owner,end,after,second,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('end', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('second', 'reg[6,1,7,,,1,reg label,reg plain,true]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[4:0;5:1;6:1;]');
        Observer.Verify();
    end;

    [Test]
    procedure CodeunitRun_NeverCalled_OwnerRunsInOnRun_HolderRunsInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(224);
        Spy.Configure(2, true, false, 0, false);
        Header(Row);
        Codeunit.Run(Codeunit::"CNP YesNo Run", Row);
        ObserveSpy(Observer, 'owner,inside,end,end.si,after,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('inside', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('end', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('end.si', 'ci[Yes]u[224,No.: 224,u224,u label,u plain]|u[224,No.: 224,u224,u label,u plain]ci[Yes]u[224,No.: 224,u224,u label,u plain]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[4:0;5:2;]');
        Observer.Verify();
    end;

    [Test]
    procedure CodeunitRunGuarded_NeverCalled_OwnerRunsInOnRun_ThenYesNoRuns()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        Row: Record "CKK Row" temporary;
    begin
        CommitKnownEntries();
        ResetEntries(true);
        Prime(225);
        Spy.Configure(2, false, true, 0, false);
        Header(Row);
        asserterror RunYesNoGuarded(Row);
        Observer.ObserveError('run');
        ObserveSpy(Observer, 'owner,end,after,second,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('run|text', 'An error occurred and the transaction is stopped. Contact your administrator or partner for further assistance.');
        Observer.Expect('run|code', 'DB:Ok');
        Observer.Expect('owner', '<none>');
        Observer.Expect('end', '<none>');
        Observer.Expect('after', '<none>');
        Observer.Expect('second', '<none>');
        Observer.Expect('cleared', '<none>');
        Observer.Expect('entries', 'entries[4:0;]');
        Observer.Verify();
    end;

    // Preview: YesNo.Preview -> "CNP Preview" -> OnRunPreview subscriber -> guarded Run of a new "CNP YesNo Prev".

    [Test]
    procedure Preview_NeverCalled_OwnerWritesInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        YesNo: Codeunit "CNP YesNo Prev";
        Row: Record "CKK Row" temporary;
    begin
        CommitKnownEntries();
        ResetEntries(false);
        Prime(231);
        Spy.Configure(1, false, false, 0, true);
        Header(Row);
        asserterror YesNo.Preview(Row);
        Observer.ObserveError('preview');
        ObserveSpy(Observer, 'run.result,run.error,owner,beforeerror,holder.afterrun,holder.afterrun.si,end,after,cleared,preview.result,preview.lasterror');
        Observer.Observe('entries', Entries());
        Observer.Expect('preview|text', 'An error occurred and the transaction is stopped. Contact your administrator or partner for further assistance.');
        Observer.Expect('preview|code', 'DB:Ok');
        Observer.Expect('run.result', '<none>');
        Observer.Expect('run.error', '<none>');
        Observer.Expect('owner', '<none>');
        Observer.Expect('beforeerror', '<none>');
        Observer.Expect('holder.afterrun', '<none>');
        Observer.Expect('holder.afterrun.si', '<none>');
        Observer.Expect('end', '<none>');
        Observer.Expect('after', '<none>');
        Observer.Expect('cleared', '<none>');
        Observer.Expect('preview.result', '<none>');
        Observer.Expect('preview.lasterror', '<none>');
        Observer.Expect('entries', 'entries[4:0;]');
        Observer.Verify();
    end;

    [Test]
    procedure Preview_WrittenBefore_OwnerWritesInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        YesNo: Codeunit "CNP YesNo Prev";
        Row: Record "CKK Row" temporary;
    begin
        CommitKnownEntries();
        ResetEntries(false);
        Prime(232);
        Spy.Configure(1, false, false, 5, true);
        Header(Row);
        asserterror YesNo.Preview(Row);
        Observer.ObserveError('preview');
        ObserveSpy(Observer, 'run.result,owner,beforeerror,holder.afterrun,holder.afterrun.a,holder.afterrun.si,end,preview.result');
        Observer.Observe('entries', Entries());
        Observer.Expect('preview|text', 'An error occurred and the transaction is stopped. Contact your administrator or partner for further assistance.');
        Observer.Expect('preview|code', 'DB:Ok');
        Observer.Expect('run.result', '<none>');
        Observer.Expect('owner', '<none>');
        Observer.Expect('beforeerror', '<none>');
        Observer.Expect('holder.afterrun', '<none>');
        Observer.Expect('holder.afterrun.a', '<none>');
        Observer.Expect('holder.afterrun.si', '<none>');
        Observer.Expect('end', '<none>');
        Observer.Expect('preview.result', '<none>');
        Observer.Expect('entries', 'entries[4:0;]');
        Observer.Verify();
    end;

    [Test]
    procedure Preview_NeverCalled_OwnerRunsInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        YesNo: Codeunit "CNP YesNo Prev";
        Row: Record "CKK Row" temporary;
    begin
        CommitKnownEntries();
        ResetEntries(true);
        Prime(233);
        Spy.Configure(2, false, false, 0, true);
        Header(Row);
        asserterror YesNo.Preview(Row);
        Observer.ObserveError('preview');
        ObserveSpy(Observer, 'run.result,run.error,owner,beforeerror,holder.afterrun,end,preview.result');
        Observer.Observe('entries', Entries());
        Observer.Expect('preview|text', 'An error occurred and the transaction is stopped. Contact your administrator or partner for further assistance.');
        Observer.Expect('preview|code', 'DB:Ok');
        Observer.Expect('run.result', '<none>');
        Observer.Expect('run.error', '<none>');
        Observer.Expect('owner', '<none>');
        Observer.Expect('beforeerror', '<none>');
        Observer.Expect('holder.afterrun', '<none>');
        Observer.Expect('end', '<none>');
        Observer.Expect('preview.result', '<none>');
        Observer.Expect('entries', 'entries[4:0;]');
        Observer.Verify();
    end;

    [Test]
    procedure Preview_NeverCalled_OwnerRunsInOnRun_HolderRunsInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        YesNo: Codeunit "CNP YesNo Prev";
        Row: Record "CKK Row" temporary;
    begin
        CommitKnownEntries();
        ResetEntries(true);
        Prime(234);
        Spy.Configure(2, true, false, 0, true);
        Header(Row);
        asserterror YesNo.Preview(Row);
        Observer.ObserveError('preview');
        ObserveSpy(Observer, 'run.result,owner,inside,beforeerror,holder.afterrun,holder.afterrun.si,end,preview.result');
        Observer.Observe('entries', Entries());
        Observer.Expect('preview|text', 'An error occurred and the transaction is stopped. Contact your administrator or partner for further assistance.');
        Observer.Expect('preview|code', 'DB:Ok');
        Observer.Expect('run.result', '<none>');
        Observer.Expect('owner', '<none>');
        Observer.Expect('inside', '<none>');
        Observer.Expect('beforeerror', '<none>');
        Observer.Expect('holder.afterrun', '<none>');
        Observer.Expect('holder.afterrun.si', '<none>');
        Observer.Expect('end', '<none>');
        Observer.Expect('preview.result', '<none>');
        Observer.Expect('entries', 'entries[4:0;]');
        Observer.Verify();
    end;

    [Test]
    procedure PreviewNoRaise_NeverCalled_OwnerRunsInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        YesNo: Codeunit "CNP YesNo Prev";
        Row: Record "CKK Row" temporary;
    begin
        CommitKnownEntries();
        ResetEntries(true);
        Prime(235);
        Spy.Configure(2, false, false, 0, false);
        Header(Row);
        asserterror YesNo.Preview(Row);
        Observer.ObserveError('preview');
        ObserveSpy(Observer, 'run.result,owner,holder.afterrun,end,after,cleared,preview.result,preview.lasterror');
        Observer.Observe('entries', Entries());
        Observer.Expect('preview|text', 'An error occurred and the transaction is stopped. Contact your administrator or partner for further assistance.');
        Observer.Expect('preview|code', 'DB:Ok');
        Observer.Expect('run.result', '<none>');
        Observer.Expect('owner', '<none>');
        Observer.Expect('holder.afterrun', '<none>');
        Observer.Expect('end', '<none>');
        Observer.Expect('after', '<none>');
        Observer.Expect('cleared', '<none>');
        Observer.Expect('preview.result', '<none>');
        Observer.Expect('preview.lasterror', '<none>');
        Observer.Expect('entries', 'entries[4:0;]');
        Observer.Verify();
    end;

    // AfterCommit: the same cells with Commit() right before the guarded run. Microsoft's preview test
    // (PreviewInventoryPickPost_SalesOrder) commits right before Preview, so no write transaction is open there.

    [Test]
    procedure LibraryGuarded_NeverCalled_OwnerWritesInOnRun_AfterCommit()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(212);
        Header(Row);
        Commit();
        LibraryWarehouse.PostGuarded(Row, 1, false);
        ObserveLibrary(Observer, LibraryWarehouse, 'result,owner,end,after');
        Observer.Observe('entries', Entries());
        Observer.Expect('result', 'true');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure LibraryGuarded_NeverCalled_OwnerRunsInOnRun_ThenLibraryRuns_AfterCommit()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(213);
        Header(Row);
        Commit();
        LibraryWarehouse.PostGuarded(Row, 2, true);
        ObserveLibrary(Observer, LibraryWarehouse, 'result,owner,end,after,second');
        Observer.Observe('entries', Entries());
        Observer.Expect('result', 'true');
        Observer.Expect('owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('end', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('second', 'reg[6,1,7,,,1,reg label,reg plain,true]');
        Observer.Expect('entries', 'entries[4:0;5:1;6:1;]');
        Observer.Verify();
    end;

    [Test]
    procedure CodeunitRunGuarded_NeverCalled_OwnerRunsInOnRun_ThenYesNoRuns_AfterCommit()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(225);
        Spy.Configure(2, false, true, 0, false);
        Header(Row);
        Commit();
        if Codeunit.Run(Codeunit::"CNP YesNo Run", Row) then
            Observer.Observe('result', 'true')
        else
            Observer.Observe('result', 'false');
        ObserveSpy(Observer, 'owner,end,after,second,cleared');
        Observer.Observe('entries', Entries());
        Observer.Expect('result', 'true');
        Observer.Expect('owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('end', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('second', 'reg[6,1,7,,,1,reg label,reg plain,true]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[4:0;5:1;6:1;]');
        Observer.Verify();
    end;

    [Test]
    procedure Preview_NeverCalled_OwnerWritesInOnRun_AfterCommit()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        YesNo: Codeunit "CNP YesNo Prev";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(231);
        Spy.Configure(1, false, false, 0, true);
        Header(Row);
        Commit();
        asserterror YesNo.Preview(Row);
        Observer.ObserveError('preview');
        ObserveSpy(Observer, 'run.result,run.error,owner,beforeerror,holder.afterrun,holder.afterrun.si,end,after,cleared,preview.result,preview.lasterror');
        Observer.Observe('entries', Entries());
        Observer.Expect('preview|text', '');
        Observer.Expect('preview|code', 'Dialog');
        Observer.Expect('run.result', 'false');
        Observer.Expect('run.error', 'Preview mode.');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('beforeerror', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('holder.afterrun', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('holder.afterrun.si', 'ci[Yes]u[231,No.: 231,u231,u label,u plain]|u[231,No.: 231,u231,u label,u plain]ci[Yes]u[231,No.: 231,u231,u label,u plain]');
        Observer.Expect('end', '<none>');
        Observer.Expect('after', '<none>');
        Observer.Expect('cleared', '<none>');
        Observer.Expect('preview.result', 'false');
        Observer.Expect('preview.lasterror', 'Preview mode.');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure Preview_WrittenBefore_OwnerWritesInOnRun_AfterCommit()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        YesNo: Codeunit "CNP YesNo Prev";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(232);
        Spy.Configure(1, false, false, 5, true);
        Header(Row);
        Commit();
        asserterror YesNo.Preview(Row);
        Observer.ObserveError('preview');
        ObserveSpy(Observer, 'run.result,owner,beforeerror,holder.afterrun,holder.afterrun.a,holder.afterrun.si,end,preview.result');
        Observer.Observe('entries', Entries());
        Observer.Expect('preview|text', '');
        Observer.Expect('preview|code', 'Dialog');
        Observer.Expect('run.result', 'false');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('beforeerror', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('holder.afterrun', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('holder.afterrun.a', 'a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('holder.afterrun.si', 'ci[Yes]u[232,No.: 232,u232,u label,u plain]|u[232,No.: 232,u232,u label,u plain]ci[Yes]u[232,No.: 232,u232,u label,u plain]');
        Observer.Expect('end', '<none>');
        Observer.Expect('preview.result', 'false');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure Preview_NeverCalled_OwnerRunsInOnRun_AfterCommit()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        YesNo: Codeunit "CNP YesNo Prev";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(233);
        Spy.Configure(2, false, false, 0, true);
        Header(Row);
        Commit();
        asserterror YesNo.Preview(Row);
        Observer.ObserveError('preview');
        ObserveSpy(Observer, 'run.result,run.error,owner,beforeerror,holder.afterrun,end,preview.result');
        Observer.Observe('entries', Entries());
        Observer.Expect('preview|text', '');
        Observer.Expect('preview|code', 'Dialog');
        Observer.Expect('run.result', 'false');
        Observer.Expect('run.error', 'Preview mode.');
        Observer.Expect('owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('beforeerror', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('holder.afterrun', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('end', '<none>');
        Observer.Expect('preview.result', 'false');
        Observer.Expect('entries', 'entries[4:0;]');
        Observer.Verify();
    end;

    [Test]
    procedure Preview_NeverCalled_OwnerRunsInOnRun_HolderRunsInOnRun_AfterCommit()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        YesNo: Codeunit "CNP YesNo Prev";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(234);
        Spy.Configure(2, true, false, 0, true);
        Header(Row);
        Commit();
        asserterror YesNo.Preview(Row);
        Observer.ObserveError('preview');
        ObserveSpy(Observer, 'run.result,owner,inside,beforeerror,holder.afterrun,holder.afterrun.si,end,preview.result');
        Observer.Observe('entries', Entries());
        Observer.Expect('preview|text', '');
        Observer.Expect('preview|code', 'Dialog');
        Observer.Expect('run.result', 'false');
        Observer.Expect('owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('inside', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('beforeerror', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('holder.afterrun', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('holder.afterrun.si', 'ci[Yes]u[234,No.: 234,u234,u label,u plain]|u[234,No.: 234,u234,u label,u plain]ci[Yes]u[234,No.: 234,u234,u label,u plain]');
        Observer.Expect('end', '<none>');
        Observer.Expect('preview.result', 'false');
        Observer.Expect('entries', 'entries[4:0;]');
        Observer.Verify();
    end;

    [Test]
    procedure PreviewNoRaise_NeverCalled_OwnerRunsInOnRun_AfterCommit()
    var
        Observer: Codeunit "Probe Observer";
        Spy: Codeunit "CNP Spy";
        YesNo: Codeunit "CNP YesNo Prev";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(235);
        Spy.Configure(2, false, false, 0, false);
        Header(Row);
        Commit();
        asserterror YesNo.Preview(Row);
        Observer.ObserveError('preview');
        ObserveSpy(Observer, 'run.result,owner,holder.afterrun,end,after,cleared,preview.result,preview.lasterror');
        Observer.Observe('entries', Entries());
        Observer.Expect('preview|text', 'The posting preview has stopped because of a state that is not valid.');
        Observer.Expect('preview|code', 'Dialog');
        Observer.Expect('run.result', 'true');
        Observer.Expect('owner', '');
        Observer.Expect('holder.afterrun', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('end', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('cleared', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('preview.result', 'true');
        Observer.Expect('preview.lasterror', '');
        Observer.Expect('entries', 'entries[4:0;5:1;]');
        Observer.Verify();
    end;
}
