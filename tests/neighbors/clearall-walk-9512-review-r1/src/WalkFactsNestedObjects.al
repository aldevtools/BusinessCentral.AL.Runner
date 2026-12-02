// The objects of ClearSharedCodeunitWalkFactsNested.al (corpus PR 1824), without its test codeunit.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); "WF View" (codeunit 54900) and the interface "WF Show" of ClearSharedCodeunitWalkFacts.al;
//   self-contained objects 54920 to 54929
// Probe: written against BC 27.5, 28.5 and 29.0 on Linux (al-runner issue 9512), observed first, then asserted.
// Facts: ClearAll() in a test codeunit whose ROOT global is held by nobody else (an unshared root) while a nested plain node of it is held
//   by something else. Root A ("WF Holder", or "WF Cell Root") is a test codeunit global; its nested node ("WF View" at depth 1, at
//   depth 2 under "WF Holder2", or "WF Cell" with one Integer) is also held by a test local, a SingleInstance codeunit or an Interface
//   variable. Each test starts with Clear() of the root, so no link from an earlier test is left.
//   Measured on BC 27.5, 28.5 and 29.0, the same on all three:
//   - The nested node is reset IN PLACE, and its other holder sees the reset: the local reads 0 (View[0|]; with one Integer: 0) after
//     ClearAll(), the root reads the same instance (a write through the local reads back through the root, and the other way).
//     Held at depth 1 (C9_UnsharedRoot_NestedHeldByLocal, C9_IntegerOnly_LocalWrote, C9_IntegerOnly_RootWrote), at depth 2 below another
//     nested node (C9_UnsharedRoot_DepthTwoHeldByLocal), as the middle node itself (C9_UnsharedRoot_MiddleHeldByLocal), by a
//     SingleInstance codeunit (C9_UnsharedRoot_NestedHeldBySingleInstance) and by an Interface variable
//     (C9_UnsharedRoot_NestedHeldByInterface).
//   - Control cells: a nested node nobody else holds is reset too, and a shared root (a local holds the root as well) gives the same
//     reset as the unshared root.
//   Not measured (a runner must refuse these): a nested node with a temporary record, a Record or any other global kind besides Integer
//   and Text, a nested node held through a Variant, List or Dictionary, a nested node held by a test codeunit global of another test
//   codeunit, ClearAll() in a helper procedure of the test.
// BC versions: 27, 28, 29

codeunit 54920 "WF Holder2"
{
    var
        V: Codeunit "WF View";

    procedure DirtyV(NewN: Integer)
    begin
        V.Dirty(NewN);
    end;

    procedure GetV(var ViewOut: Codeunit "WF View")
    begin
        ViewOut := V;
    end;

    procedure VState(): Text
    begin
        exit(V.State());
    end;
}

codeunit 54921 "WF Holder"
{
    var
        V: Codeunit "WF View";
        Sub: Codeunit "WF Holder2";
        N: Integer;

    procedure SetN(NewN: Integer)
    begin
        N := NewN;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;

    procedure DirtyV(NewN: Integer)
    begin
        V.Dirty(NewN);
    end;

    procedure GetV(var ViewOut: Codeunit "WF View")
    begin
        ViewOut := V;
    end;

    procedure VState(): Text
    begin
        exit(V.State());
    end;

    procedure DirtySub(NewN: Integer)
    begin
        Sub.DirtyV(NewN);
    end;

    procedure GetSub(var SubOut: Codeunit "WF Holder2")
    begin
        SubOut := Sub;
    end;

    procedure SubState(): Text
    begin
        exit(Sub.VState());
    end;
}

codeunit 54922 "WF Local SI"
{
    SingleInstance = true;

    var
        V: Codeunit "WF View";

    procedure Take(ViewIn: Codeunit "WF View")
    begin
        V := ViewIn;
    end;

    procedure VState(): Text
    begin
        exit(V.State());
    end;
}

codeunit 54924 "WF Cell"
{
    var
        N: Integer;

    procedure Set(NewN: Integer)
    begin
        N := NewN;
    end;

    procedure Get(): Integer
    begin
        exit(N);
    end;
}

codeunit 54925 "WF Cell Root"
{
    var
        B: Codeunit "WF Cell";

    procedure SetB(NewN: Integer)
    begin
        B.Set(NewN);
    end;

    procedure GetB(): Integer
    begin
        exit(B.Get());
    end;

    procedure GetCell(var CellOut: Codeunit "WF Cell")
    begin
        CellOut := B;
    end;
}

