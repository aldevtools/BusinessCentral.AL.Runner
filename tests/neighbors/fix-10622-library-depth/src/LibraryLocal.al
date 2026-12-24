// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: "CKK Row" (table 86270) of ClearSharedCodeunitGlobalKinds.al; "CNC Holder Real" (86910) of
// ClearSharedCodeunitNeverCalledShapes.al; "CNP Spy" (88416) of ClearSharedCodeunitCallPaths.al; own objects 76030, 76031 and the
// interface "CNP Post InvtPick"
// Probe: the library path of ClearSharedCodeunitCallPaths.al with the holder run two local procedures below the library's public
// entry, the way a partner app runs "Whse.-Activity-Post": public PostInvtPick calls local DoPostInvtPick, which calls local
// PostPick; PostPick holds the holder in a local variable and does Clear(Holder); Commit(); Success := Holder.Run(Row). The test
// codeunit is "CNP Path Test" (88422); its cells LibraryLocalDepth_* reach PostInvtPick directly, through an interface variable,
// through a table procedure, and through a table procedure that calls the interface (the partner app's route).
// local object: the library commits before it runs the holder (standing rule 2: the test must commit), and the interface and the
// table procedure are the frames under test.
// Readings go through the SingleInstance "CNP Spy": result = the value of the guarded run; owner, end, after, second as in
// ClearSharedCodeunitCallPaths.al; cleared = the library's holder variable after its Clear.
// BC versions: 27, 28, 29
interface "CNP Post InvtPick"
{
    procedure PostInvtPick(var Row: Record "CKK Row"; Mode: Integer; After: Boolean);
}

codeunit 76031 "CNP Library Local" implements "CNP Post InvtPick"
{
    procedure PostInvtPick(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    begin
        DoPostInvtPick(Row, Mode, After);
    end;

    local procedure DoPostInvtPick(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    var
        Spy: Codeunit "CNP Spy";
    begin
        if PostPick(Row, Mode, After) then
            Spy.Put('result', 'true')
        else
            Spy.Put('result', 'false');
    end;

    local procedure PostPick(var Row: Record "CKK Row"; Mode: Integer; After: Boolean) Success: Boolean
    var
        WhseActivityPost: Codeunit "CNC Holder Real";
        Spy: Codeunit "CNP Spy";
    begin
        Clear(WhseActivityPost);
        WhseActivityPost.SetMode(Mode, false);
        Commit();
        Success := WhseActivityPost.Run(Row);
        Spy.Put('owner', WhseActivityPost.OwnerState());
        Spy.Put('end', WhseActivityPost.EndState());
        Spy.Put('after', WhseActivityPost.State());
        if After then begin
            WhseActivityPost.RunReg();
            Spy.Put('second', WhseActivityPost.State());
        end;
        Clear(WhseActivityPost);
        Spy.Put('cleared', WhseActivityPost.State());
    end;
}

table 76030 "CNP Pick Journal"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Integer) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }

    procedure PostInvtPick(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    var
        Library: Codeunit "CNP Library Local";
    begin
        Library.PostInvtPick(Row, Mode, After);
    end;

    procedure PostInvtPickViaInterface(var Row: Record "CKK Row"; Mode: Integer; After: Boolean)
    var
        Library: Codeunit "CNP Library Local";
        Poster: Interface "CNP Post InvtPick";
    begin
        Poster := Library;
        Poster.PostInvtPick(Row, Mode, After);
    end;
}
