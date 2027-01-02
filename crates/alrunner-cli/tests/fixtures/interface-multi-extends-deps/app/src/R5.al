// Families with a list of bases that span another app: the shapes IxMultiExtendsCrossApp.al of the corpus measures run,
// the others do not (crates/alrunner-cli/tests/interface_multi_extends.rs).

// The shape of cell BaseFromAnotherApp: a dependency root as a direct base of a local list.
interface "R5 LocC" { procedure C(): Text; }
interface "R5 XTop" extends "R5 DTop", "R5 LocC" { }
codeunit 50160 "R5 XTopImpl" implements "R5 XTop"
{
    procedure Top(): Text begin exit('top'); end;
    procedure C(): Text begin exit('c'); end;
}

// A local codeunit implements the list declared in the dependency.
codeunit 50161 "R5 DLImpl" implements "R5 DLBoth"
{
    procedure L1(): Text begin exit('l1'); end;
    procedure L2(): Text begin exit('l2'); end;
    procedure LB(): Text begin exit('lb'); end;
}

// A local interface extends the dependency's list interface.
interface "R5 OverDL" extends "R5 DLBoth" { procedure O(): Text; }
codeunit 50162 "R5 OverDLImpl" implements "R5 OverDL"
{
    procedure L1(): Text begin exit('l1'); end;
    procedure L2(): Text begin exit('l2'); end;
    procedure LB(): Text begin exit('lb'); end;
    procedure O(): Text begin exit('o'); end;
}

// A dependency chain under a local list.
interface "R5 LocD" { procedure D(): Text; }
interface "R5 XChain" extends "R5 DB", "R5 LocD" { }
codeunit 50163 "R5 XChainImpl" implements "R5 XChain"
{
    procedure A(): Text begin exit('a'); end;
    procedure B(): Text begin exit('b'); end;
    procedure D(): Text begin exit('d'); end;
}

// A dependency root under a local interface with one base, which a local list extends.
interface "R5 YOne" extends "R5 DRoot" { }
interface "R5 LocE" { procedure E(): Text; }
interface "R5 XOne" extends "R5 YOne", "R5 LocE" { }
codeunit 50164 "R5 XOneImpl" implements "R5 XOne"
{
    procedure Root(): Text begin exit('root'); end;
    procedure E(): Text begin exit('e'); end;
}

// Review round 3: a base default called through the base variable, in a family with an interface of another app.
interface "R5 LDef" { procedure LReq(): Text; procedure LDefM(): Text begin exit('ldef'); end; }
interface "R5 XDef" extends "R5 DSolo", "R5 LDef" { }
codeunit 50166 "R5 XDefImpl" implements "R5 XDef"
{
    procedure Solo(): Text begin exit('solo'); end;
    procedure LReq(): Text begin exit('lreq'); end;
}

// Review round 3: a List of one base whose sibling base has a default member.
interface "R5 SF" { procedure SFirst(): Text; }
interface "R5 SS" { procedure SDef(): Text begin exit('sdef'); end; }
interface "R5 SBoth" extends "R5 SF", "R5 SS" { }
codeunit 50167 "R5 SBothImpl" implements "R5 SBoth"
{
    procedure SFirst(): Text begin exit('sf'); end;
}

// Review round 6: a root of another app with a default member, a direct base of a local list.
interface "R5 LocF" { procedure F(): Text; }
interface "R5 XDDef" extends "R5 DDef", "R5 LocF" { }
codeunit 50168 "R5 XDDefImpl" implements "R5 XDDef"
{
    procedure DReq(): Text begin exit('dreq'); end;
    procedure F(): Text begin exit('f'); end;
}

codeunit 50165 "R5 Tests"
{
    Subtype = Test;

    [Test] procedure CellShape_DepRootDirectBaseOfLocalList()
    var I: Codeunit "R5 XTopImpl"; X: Interface "R5 XTop"; T: Interface "R5 DTop";
    begin X := I; T := X; if T.Top() + X.C() <> 'topc' then Error('x'); end;

    [Test] procedure DepList_CallThroughDL1()
    var I: Codeunit "R5 DLImpl"; F: Interface "R5 DL1";
    begin F := I; if F.L1() <> 'l1' then Error('x'); end;

    [Test] procedure DepList_CallThroughDLBoth()
    var I: Codeunit "R5 DLImpl"; F: Interface "R5 DLBoth";
    begin F := I; if F.L2() <> 'l2' then Error('x'); end;

    [Test] procedure DepList_ListOfDLBoth()
    var I: Codeunit "R5 DLImpl"; F: Interface "R5 DLBoth"; L: List of [Interface "R5 DLBoth"];
    begin F := I; L.Add(F); L.Get(1, F); if F.LB() <> 'lb' then Error('x'); end;

    [Test] procedure DepList_CodeunitIntoListOfDLBoth()
    var I: Codeunit "R5 DLImpl"; L: List of [Interface "R5 DLBoth"];
    begin L.Add(I); if L.Count() <> 1 then Error('x'); end;

    [Test] procedure OverDL_CallThroughOverDL()
    var I: Codeunit "R5 OverDLImpl"; F: Interface "R5 OverDL";
    begin F := I; if F.L1() <> 'l1' then Error('x'); end;

    [Test] procedure OverDL_AssignToDL2()
    var I: Codeunit "R5 OverDLImpl"; F: Interface "R5 OverDL"; G: Interface "R5 DL2";
    begin F := I; G := F; if G.L2() <> 'l2' then Error('x'); end;

    [Test] procedure DepChain_UnderLocalList()
    var I: Codeunit "R5 XChainImpl"; X: Interface "R5 XChain";
    begin X := I; if X.D() <> 'd' then Error('x'); end;

    [Test] procedure DepRoot_UnderLocalOneBase()
    var I: Codeunit "R5 XOneImpl"; X: Interface "R5 XOne";
    begin X := I; if X.E() <> 'e' then Error('x'); end;

    [Test] procedure LocalList_CodeunitIntoList()
    var I: Codeunit "R5 XTopImpl"; L: List of [Interface "R5 XTop"];
    begin L.Add(I); if L.Count() <> 1 then Error('x'); end;

    [Test] procedure Round3_BaseDefaultThroughBaseBesideDepBase()
    var I: Codeunit "R5 XDefImpl"; B: Interface "R5 LDef";
    begin B := I; if B.LDefM() <> 'ldef' then Error('x'); end;

    [Test] procedure Round3_ListOfBaseWithSiblingDefault()
    var I: Codeunit "R5 SBothImpl"; F: Interface "R5 SF"; L: List of [Interface "R5 SF"];
    begin L.Add(I); L.Get(1, F); if F.SFirst() <> 'sf' then Error('x'); end;

    [Test] procedure Round6_BaseWithDefaultOfAnotherApp_CallReq()
    var I: Codeunit "R5 XDDefImpl"; X: Interface "R5 XDDef";
    begin X := I; if X.DReq() + X.F() <> 'dreqf' then Error('x'); end;

    [Test] procedure Round6_BaseWithDefaultOfAnotherApp_CallDefault()
    var I: Codeunit "R5 XDDefImpl"; X: Interface "R5 XDDef";
    begin X := I; if X.DDefM() <> 'ddef' then Error('x'); end;
}
