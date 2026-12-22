// Copies of corpus files (NeverCalledTree.al and NeverCalledShapes.al of corpus PR 1650 at its merge; CallPaths.al of open
// corpus PR 1723 at 4767ac94, ClearSharedCodeunitCallPaths.al), unchanged: line numbers below are the corpus file's plus 2.
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); "CKK Row" (table 86270) of ClearSharedCodeunitGlobalKinds.al; "CNC Reg Entry",
// "CNC U", "CNC I", "CNC Reg" and "CNC Owner" (86890 to 86898) of ClearSharedCodeunitNeverCalledTree.al; own objects 86901 to 86911
// Probe: the call shapes around the ClearAll of ClearSharedCodeunitNeverCalledTree.al. There a plain holder ("CNC Holder") holds
// the register and the owner in globals and runs the owner from a public procedure; the owner's OnRun reaches ClearAll through
// a local RunWithCheck. "Whse.-Activity-Post" running "Sales-Post" (Base Application 29.0) differs in more facts. The cells up to
// Activity change the four below; the review round 1 cells at the end of codeunit 86907 add the rest (list and results there):
// - TableNo: the holder has a TableNo (called through its public procedure, and entered through its own OnRun by Run).
// - LocalProc: the holder runs the owner from a local procedure (PostSourceDocument).
// - LocalOwner: the holder holds the owner in a local variable of the procedure that runs it.
// - Internal: the owner's RunWithCheck is `internal`, not local.
// - Activity: all four together, entered by Run on the holder; OnRun -> local Code -> local PostSourceDoc -> local
//   PostSourceDocument (owner in a local) -> owner Run -> OnRun -> internal RunWithCheck -> local ClearAllVariables -> ClearAll.
// Each cell observes what the holder (the later reader of the shared register) sees after the owner's ClearAll:
// a register never called before, with a write by the owner right after its ClearAll (Cnt := 21); a register written before
// (every global set through the holder), with the same write; and a register run by the owner right after its ClearAll, then by
// the holder. "ClearAll clears the shared instance" and "ClearAll only drops the owner's reference" predict different values
// in every one of these cells. al-runner issue 8964.
// BC versions: 27, 28, 29
// What BC did (the same in all six shapes: TableNo, TableNoRun, LocalProc, LocalOwner, Internal, Activity):
// - The ClearAll clears the one shared register instance; the owner's variable stays bound to it. Never called before: the
//   owner's write right after its ClearAll (Cnt 21) is read through the holder's variable, every other global reads its default.
// - Written before through the holder (every global set): after the owner's ClearAll the holder reads every plain global reset
//   (field values, filters, Integer, Date, Booleans) except the owner's write (Cnt 21); temporary records keep their rows
//   (Count 1); Labels keep their text; the SingleInstance U and C/I keep the values primed through other variables.
// - The owner runs the register right after its ClearAll (inserts entry row 5, counter 1); the holder's later run (by the test
//   after the holder returns, or by the holder itself inside its own OnRun after PostSourceDocument) uses the same instance:
//   counter 2, row 5 modified (Runs 2), no second row. With the owner in a local, its view read right after Run is the same.
codeunit 86901 "CNC Owner Internal"
{
    TableNo = "CKK Row";

    var
        WhseJnlPostLine: Codeunit "CNC Reg";
        Mode: Integer;

    trigger OnRun()
    begin
        RunWithCheck(Rec);
    end;

    internal procedure RunWithCheck(var Header: Record "CKK Row")
    var
        M: Integer;
    begin
        M := Mode;
        ClearAllVariables();
        case M of
            1:
                WhseJnlPostLine.SetCnt(21);
            2:
                RunReg();
        end;
    end;

    local procedure ClearAllVariables()
    begin
        ClearAll();
    end;

    procedure SetWhseJnlRegisterCU(var R: Codeunit "CNC Reg")
    begin
        WhseJnlPostLine := R;
    end;

    procedure SetMode(M: Integer)
    begin
        Mode := M;
    end;

    procedure State(): Text
    begin
        exit(WhseJnlPostLine.State());
    end;

    procedure RunReg()
    var
        TempRow: Record "CKK Row" temporary;
    begin
        TempRow."No." := 8;
        TempRow.Insert();
        WhseJnlPostLine.Run(TempRow);
    end;
}

codeunit 86902 "CNC Holder TableNo"
{
    TableNo = "CKK Row";

    var
        WhseJnlRegisterLine: Codeunit "CNC Reg";
        SalesPost: Codeunit "CNC Owner";
        Mode: Integer;

    trigger OnRun()
    begin
        Post(Mode);
    end;

    procedure SetMode(M: Integer)
    begin
        Mode := M;
    end;

    procedure Post(M: Integer)
    var
        TempHeader: Record "CKK Row" temporary;
    begin
        SalesPost.SetWhseJnlRegisterCU(WhseJnlRegisterLine);
        SalesPost.SetMode(M);
        TempHeader."No." := 1;
        TempHeader.Insert();
        SalesPost.Run(TempHeader);
    end;

    procedure WriteRegister(V: Integer)
    begin
        WhseJnlRegisterLine.SetAll(V);
    end;

    procedure RunReg()
    var
        TempRow: Record "CKK Row" temporary;
    begin
        TempRow."No." := 7;
        TempRow.Insert();
        WhseJnlRegisterLine.Run(TempRow);
    end;

    procedure State(): Text
    begin
        exit(WhseJnlRegisterLine.State());
    end;

    procedure OwnerState(): Text
    begin
        exit(SalesPost.State());
    end;

    procedure StateA(): Text
    begin
        exit(WhseJnlRegisterLine.StateA());
    end;

    procedure StateB(): Text
    begin
        exit(WhseJnlRegisterLine.StateB());
    end;

    procedure StateSI(): Text
    begin
        exit(WhseJnlRegisterLine.StateSI());
    end;
}

codeunit 86903 "CNC Holder LocalProc"
{
    var
        WhseJnlRegisterLine: Codeunit "CNC Reg";
        SalesPost: Codeunit "CNC Owner";

    procedure Post(M: Integer)
    begin
        PostSourceDocument(M);
    end;

    local procedure PostSourceDocument(M: Integer)
    var
        TempHeader: Record "CKK Row" temporary;
    begin
        SalesPost.SetWhseJnlRegisterCU(WhseJnlRegisterLine);
        SalesPost.SetMode(M);
        TempHeader."No." := 1;
        TempHeader.Insert();
        SalesPost.Run(TempHeader);
    end;

    procedure WriteRegister(V: Integer)
    begin
        WhseJnlRegisterLine.SetAll(V);
    end;

    procedure RunReg()
    var
        TempRow: Record "CKK Row" temporary;
    begin
        TempRow."No." := 7;
        TempRow.Insert();
        WhseJnlRegisterLine.Run(TempRow);
    end;

    procedure State(): Text
    begin
        exit(WhseJnlRegisterLine.State());
    end;

    procedure OwnerState(): Text
    begin
        exit(SalesPost.State());
    end;

    procedure StateA(): Text
    begin
        exit(WhseJnlRegisterLine.StateA());
    end;

    procedure StateB(): Text
    begin
        exit(WhseJnlRegisterLine.StateB());
    end;

    procedure StateSI(): Text
    begin
        exit(WhseJnlRegisterLine.StateSI());
    end;
}

codeunit 86904 "CNC Holder LocalOwner"
{
    var
        WhseJnlRegisterLine: Codeunit "CNC Reg";
        OwnerView: Text;

    procedure Post(M: Integer)
    var
        TempHeader: Record "CKK Row" temporary;
        SalesPost: Codeunit "CNC Owner";
    begin
        SalesPost.SetWhseJnlRegisterCU(WhseJnlRegisterLine);
        SalesPost.SetMode(M);
        TempHeader."No." := 1;
        TempHeader.Insert();
        SalesPost.Run(TempHeader);
        OwnerView := SalesPost.State();
    end;

    procedure WriteRegister(V: Integer)
    begin
        WhseJnlRegisterLine.SetAll(V);
    end;

    procedure RunReg()
    var
        TempRow: Record "CKK Row" temporary;
    begin
        TempRow."No." := 7;
        TempRow.Insert();
        WhseJnlRegisterLine.Run(TempRow);
    end;

    procedure State(): Text
    begin
        exit(WhseJnlRegisterLine.State());
    end;

    procedure OwnerState(): Text
    begin
        exit(OwnerView);
    end;

    procedure StateA(): Text
    begin
        exit(WhseJnlRegisterLine.StateA());
    end;

    procedure StateB(): Text
    begin
        exit(WhseJnlRegisterLine.StateB());
    end;

    procedure StateSI(): Text
    begin
        exit(WhseJnlRegisterLine.StateSI());
    end;
}

codeunit 86905 "CNC Holder Internal"
{
    var
        WhseJnlRegisterLine: Codeunit "CNC Reg";
        SalesPost: Codeunit "CNC Owner Internal";

    procedure Post(M: Integer)
    var
        TempHeader: Record "CKK Row" temporary;
    begin
        SalesPost.SetWhseJnlRegisterCU(WhseJnlRegisterLine);
        SalesPost.SetMode(M);
        TempHeader."No." := 1;
        TempHeader.Insert();
        SalesPost.Run(TempHeader);
    end;

    procedure WriteRegister(V: Integer)
    begin
        WhseJnlRegisterLine.SetAll(V);
    end;

    procedure RunReg()
    var
        TempRow: Record "CKK Row" temporary;
    begin
        TempRow."No." := 7;
        TempRow.Insert();
        WhseJnlRegisterLine.Run(TempRow);
    end;

    procedure State(): Text
    begin
        exit(WhseJnlRegisterLine.State());
    end;

    procedure OwnerState(): Text
    begin
        exit(SalesPost.State());
    end;

    procedure StateA(): Text
    begin
        exit(WhseJnlRegisterLine.StateA());
    end;

    procedure StateB(): Text
    begin
        exit(WhseJnlRegisterLine.StateB());
    end;

    procedure StateSI(): Text
    begin
        exit(WhseJnlRegisterLine.StateSI());
    end;
}

codeunit 86906 "CNC Holder Activity"
{
    TableNo = "CKK Row";

    var
        WhseJnlRegisterLine: Codeunit "CNC Reg";
        Mode: Integer;
        RegisterAfter: Boolean;
        OwnerView: Text;
        InsideView: Text;

    trigger OnRun()
    begin
        Code();
    end;

    local procedure Code()
    begin
        PostSourceDoc();
        if RegisterAfter then begin
            RunReg();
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
        SalesPost.SetWhseJnlRegisterCU(WhseJnlRegisterLine);
        SalesPost.SetMode(Mode);
        SalesPost.Run(SalesHeader);
        OwnerView := SalesPost.State();
    end;

    procedure SetMode(M: Integer; RunAfter: Boolean)
    begin
        Mode := M;
        RegisterAfter := RunAfter;
    end;

    procedure WriteRegister(V: Integer)
    begin
        WhseJnlRegisterLine.SetAll(V);
    end;

    procedure RunReg()
    var
        TempRow: Record "CKK Row" temporary;
    begin
        TempRow."No." := 7;
        TempRow.Insert();
        WhseJnlRegisterLine.Run(TempRow);
    end;

    procedure State(): Text
    begin
        exit(WhseJnlRegisterLine.State());
    end;

    procedure OwnerState(): Text
    begin
        exit(OwnerView);
    end;

    procedure InsideState(): Text
    begin
        exit(InsideView);
    end;

    procedure StateA(): Text
    begin
        exit(WhseJnlRegisterLine.StateA());
    end;

    procedure StateB(): Text
    begin
        exit(WhseJnlRegisterLine.StateB());
    end;

    procedure StateSI(): Text
    begin
        exit(WhseJnlRegisterLine.StateSI());
    end;
}

codeunit 86907 "CNC Shape Test"
{
    Subtype = Test;

    var
        Observer: Codeunit "Probe Observer";

    local procedure Prime(Seed: Integer)
    var
        UomMgt: Codeunit "CNC U";
        Impl: Codeunit "CNC I";
    begin
        UomMgt.Set(Seed);
        Impl.SetFlag(true);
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

    // TableNo holder, called through its public procedure

    [Test]
    procedure TableNo_NeverCalled_OwnerWritesInOnRun()
    var
        H: Codeunit "CNC Holder TableNo";
    begin
        ResetEntries(false);
        Prime(71);
        H.Post(1);
        Observer.Observe('holder', H.State());
        Observer.Observe('owner', H.OwnerState());
        Observer.Observe('si', H.StateSI());
        Observer.Observe('entries', Entries());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('si', 'ci[Yes]u[71,No.: 71,u71,u label,u plain]|u[71,No.: 71,u71,u label,u plain]ci[Yes]u[71,No.: 71,u71,u label,u plain]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure TableNo_WrittenBefore_OwnerWritesInOnRun()
    var
        H: Codeunit "CNC Holder TableNo";
    begin
        ResetEntries(false);
        Prime(72);
        H.WriteRegister(5);
        H.Post(1);
        Observer.Observe('holder', H.State());
        Observer.Observe('a', H.StateA());
        Observer.Observe('b', H.StateB());
        Observer.Observe('si', H.StateSI());
        Observer.Observe('owner', H.OwnerState());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('a', 'a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('b', 'b[0,,,0,,1,falsefalse,0,b label,b plain]w[w label,w plain]a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('si', 'ci[Yes]u[72,No.: 72,u72,u label,u plain]|u[72,No.: 72,u72,u label,u plain]ci[Yes]u[72,No.: 72,u72,u label,u plain]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Verify();
    end;

    [Test]
    procedure TableNo_NeverCalled_OwnerRunsInOnRun_ThenHolderRuns()
    var
        H: Codeunit "CNC Holder TableNo";
    begin
        ResetEntries(true);
        Prime(73);
        H.Post(2);
        Observer.Observe('first.holder', H.State());
        Observer.Observe('first.entries', Entries());
        H.RunReg();
        Observer.Observe('second.holder', H.State());
        Observer.Observe('second.owner', H.OwnerState());
        Observer.Observe('second.entries', Entries());
        Observer.Expect('first.holder', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('first.entries', 'entries[4:0;5:1;]');
        Observer.Expect('second.holder', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('second.owner', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('second.entries', 'entries[4:0;5:2;]');
        Observer.Verify();
    end;

    // TableNo holder, entered through its own OnRun by Run

    [Test]
    procedure TableNoRun_NeverCalled_OwnerWritesInOnRun()
    var
        H: Codeunit "CNC Holder TableNo";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(74);
        H.SetMode(1);
        Header(Row);
        H.Run(Row);
        Observer.Observe('holder', H.State());
        Observer.Observe('owner', H.OwnerState());
        Observer.Observe('si', H.StateSI());
        Observer.Observe('entries', Entries());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('si', 'ci[Yes]u[74,No.: 74,u74,u label,u plain]|u[74,No.: 74,u74,u label,u plain]ci[Yes]u[74,No.: 74,u74,u label,u plain]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure TableNoRun_WrittenBefore_OwnerWritesInOnRun()
    var
        H: Codeunit "CNC Holder TableNo";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(75);
        H.WriteRegister(5);
        H.SetMode(1);
        Header(Row);
        H.Run(Row);
        Observer.Observe('holder', H.State());
        Observer.Observe('a', H.StateA());
        Observer.Observe('b', H.StateB());
        Observer.Observe('si', H.StateSI());
        Observer.Observe('owner', H.OwnerState());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('a', 'a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('b', 'b[0,,,0,,1,falsefalse,0,b label,b plain]w[w label,w plain]a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('si', 'ci[Yes]u[75,No.: 75,u75,u label,u plain]|u[75,No.: 75,u75,u label,u plain]ci[Yes]u[75,No.: 75,u75,u label,u plain]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Verify();
    end;

    [Test]
    procedure TableNoRun_NeverCalled_OwnerRunsInOnRun_ThenHolderRuns()
    var
        H: Codeunit "CNC Holder TableNo";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(76);
        H.SetMode(2);
        Header(Row);
        H.Run(Row);
        Observer.Observe('first.holder', H.State());
        Observer.Observe('first.entries', Entries());
        H.RunReg();
        Observer.Observe('second.holder', H.State());
        Observer.Observe('second.owner', H.OwnerState());
        Observer.Observe('second.entries', Entries());
        Observer.Expect('first.holder', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('first.entries', 'entries[4:0;5:1;]');
        Observer.Expect('second.holder', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('second.owner', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('second.entries', 'entries[4:0;5:2;]');
        Observer.Verify();
    end;

    // Holder runs the owner from a local procedure

    [Test]
    procedure LocalProc_NeverCalled_OwnerWritesInOnRun()
    var
        H: Codeunit "CNC Holder LocalProc";
    begin
        ResetEntries(false);
        Prime(77);
        H.Post(1);
        Observer.Observe('holder', H.State());
        Observer.Observe('owner', H.OwnerState());
        Observer.Observe('si', H.StateSI());
        Observer.Observe('entries', Entries());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('si', 'ci[Yes]u[77,No.: 77,u77,u label,u plain]|u[77,No.: 77,u77,u label,u plain]ci[Yes]u[77,No.: 77,u77,u label,u plain]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure LocalProc_WrittenBefore_OwnerWritesInOnRun()
    var
        H: Codeunit "CNC Holder LocalProc";
    begin
        ResetEntries(false);
        Prime(78);
        H.WriteRegister(5);
        H.Post(1);
        Observer.Observe('holder', H.State());
        Observer.Observe('a', H.StateA());
        Observer.Observe('b', H.StateB());
        Observer.Observe('si', H.StateSI());
        Observer.Observe('owner', H.OwnerState());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('a', 'a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('b', 'b[0,,,0,,1,falsefalse,0,b label,b plain]w[w label,w plain]a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('si', 'ci[Yes]u[78,No.: 78,u78,u label,u plain]|u[78,No.: 78,u78,u label,u plain]ci[Yes]u[78,No.: 78,u78,u label,u plain]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Verify();
    end;

    [Test]
    procedure LocalProc_NeverCalled_OwnerRunsInOnRun_ThenHolderRuns()
    var
        H: Codeunit "CNC Holder LocalProc";
    begin
        ResetEntries(true);
        Prime(79);
        H.Post(2);
        Observer.Observe('first.holder', H.State());
        Observer.Observe('first.entries', Entries());
        H.RunReg();
        Observer.Observe('second.holder', H.State());
        Observer.Observe('second.owner', H.OwnerState());
        Observer.Observe('second.entries', Entries());
        Observer.Expect('first.holder', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('first.entries', 'entries[4:0;5:1;]');
        Observer.Expect('second.holder', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('second.owner', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('second.entries', 'entries[4:0;5:2;]');
        Observer.Verify();
    end;

    // Holder holds the owner in a local variable (owner view read right after Run, inside that procedure)

    [Test]
    procedure LocalOwner_NeverCalled_OwnerWritesInOnRun()
    var
        H: Codeunit "CNC Holder LocalOwner";
    begin
        ResetEntries(false);
        Prime(81);
        H.Post(1);
        Observer.Observe('holder', H.State());
        Observer.Observe('owner', H.OwnerState());
        Observer.Observe('si', H.StateSI());
        Observer.Observe('entries', Entries());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('si', 'ci[Yes]u[81,No.: 81,u81,u label,u plain]|u[81,No.: 81,u81,u label,u plain]ci[Yes]u[81,No.: 81,u81,u label,u plain]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure LocalOwner_WrittenBefore_OwnerWritesInOnRun()
    var
        H: Codeunit "CNC Holder LocalOwner";
    begin
        ResetEntries(false);
        Prime(82);
        H.WriteRegister(5);
        H.Post(1);
        Observer.Observe('holder', H.State());
        Observer.Observe('a', H.StateA());
        Observer.Observe('b', H.StateB());
        Observer.Observe('si', H.StateSI());
        Observer.Observe('owner', H.OwnerState());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('a', 'a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('b', 'b[0,,,0,,1,falsefalse,0,b label,b plain]w[w label,w plain]a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('si', 'ci[Yes]u[82,No.: 82,u82,u label,u plain]|u[82,No.: 82,u82,u label,u plain]ci[Yes]u[82,No.: 82,u82,u label,u plain]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Verify();
    end;

    [Test]
    procedure LocalOwner_NeverCalled_OwnerRunsInOnRun_ThenHolderRuns()
    var
        H: Codeunit "CNC Holder LocalOwner";
    begin
        ResetEntries(true);
        Prime(83);
        H.Post(2);
        Observer.Observe('first.holder', H.State());
        Observer.Observe('first.owner', H.OwnerState());
        Observer.Observe('first.entries', Entries());
        H.RunReg();
        Observer.Observe('second.holder', H.State());
        Observer.Observe('second.entries', Entries());
        Observer.Expect('first.holder', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('first.owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('first.entries', 'entries[4:0;5:1;]');
        Observer.Expect('second.holder', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('second.entries', 'entries[4:0;5:2;]');
        Observer.Verify();
    end;

    // Owner's RunWithCheck is internal

    [Test]
    procedure Internal_NeverCalled_OwnerWritesInOnRun()
    var
        H: Codeunit "CNC Holder Internal";
    begin
        ResetEntries(false);
        Prime(84);
        H.Post(1);
        Observer.Observe('holder', H.State());
        Observer.Observe('owner', H.OwnerState());
        Observer.Observe('si', H.StateSI());
        Observer.Observe('entries', Entries());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('si', 'ci[Yes]u[84,No.: 84,u84,u label,u plain]|u[84,No.: 84,u84,u label,u plain]ci[Yes]u[84,No.: 84,u84,u label,u plain]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure Internal_WrittenBefore_OwnerWritesInOnRun()
    var
        H: Codeunit "CNC Holder Internal";
    begin
        ResetEntries(false);
        Prime(85);
        H.WriteRegister(5);
        H.Post(1);
        Observer.Observe('holder', H.State());
        Observer.Observe('a', H.StateA());
        Observer.Observe('b', H.StateB());
        Observer.Observe('si', H.StateSI());
        Observer.Observe('owner', H.OwnerState());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('a', 'a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('b', 'b[0,,,0,,1,falsefalse,0,b label,b plain]w[w label,w plain]a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('si', 'ci[Yes]u[85,No.: 85,u85,u label,u plain]|u[85,No.: 85,u85,u label,u plain]ci[Yes]u[85,No.: 85,u85,u label,u plain]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Verify();
    end;

    [Test]
    procedure Internal_NeverCalled_OwnerRunsInOnRun_ThenHolderRuns()
    var
        H: Codeunit "CNC Holder Internal";
    begin
        ResetEntries(true);
        Prime(86);
        H.Post(2);
        Observer.Observe('first.holder', H.State());
        Observer.Observe('first.entries', Entries());
        H.RunReg();
        Observer.Observe('second.holder', H.State());
        Observer.Observe('second.owner', H.OwnerState());
        Observer.Observe('second.entries', Entries());
        Observer.Expect('first.holder', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('first.entries', 'entries[4:0;5:1;]');
        Observer.Expect('second.holder', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('second.owner', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('second.entries', 'entries[4:0;5:2;]');
        Observer.Verify();
    end;

    // All four facts: the "Whse.-Activity-Post" -> "Sales-Post" shape

    [Test]
    procedure Activity_NeverCalled_OwnerWritesInOnRun()
    var
        H: Codeunit "CNC Holder Activity";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(87);
        H.SetMode(1, false);
        Header(Row);
        H.Run(Row);
        Observer.Observe('holder', H.State());
        Observer.Observe('owner', H.OwnerState());
        Observer.Observe('si', H.StateSI());
        Observer.Observe('entries', Entries());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('si', 'ci[Yes]u[87,No.: 87,u87,u label,u plain]|u[87,No.: 87,u87,u label,u plain]ci[Yes]u[87,No.: 87,u87,u label,u plain]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure Activity_WrittenBefore_OwnerWritesInOnRun()
    var
        H: Codeunit "CNC Holder Activity";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(88);
        H.WriteRegister(5);
        H.SetMode(1, false);
        Header(Row);
        H.Run(Row);
        Observer.Observe('holder', H.State());
        Observer.Observe('a', H.StateA());
        Observer.Observe('b', H.StateB());
        Observer.Observe('si', H.StateSI());
        Observer.Observe('owner', H.OwnerState());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('a', 'a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('b', 'b[0,,,0,,1,falsefalse,0,b label,b plain]w[w label,w plain]a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('si', 'ci[Yes]u[88,No.: 88,u88,u label,u plain]|u[88,No.: 88,u88,u label,u plain]ci[Yes]u[88,No.: 88,u88,u label,u plain]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Verify();
    end;

    [Test]
    procedure Activity_NeverCalled_OwnerRunsInOnRun_ThenHolderRuns()
    var
        H: Codeunit "CNC Holder Activity";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(89);
        H.SetMode(2, false);
        Header(Row);
        H.Run(Row);
        Observer.Observe('first.holder', H.State());
        Observer.Observe('first.owner', H.OwnerState());
        Observer.Observe('first.entries', Entries());
        H.RunReg();
        Observer.Observe('second.holder', H.State());
        Observer.Observe('second.entries', Entries());
        Observer.Expect('first.holder', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('first.owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('first.entries', 'entries[4:0;5:1;]');
        Observer.Expect('second.holder', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('second.entries', 'entries[4:0;5:2;]');
        Observer.Verify();
    end;

    [Test]
    procedure Activity_NeverCalled_OwnerRunsInOnRun_HolderRunsInOnRun()
    var
        H: Codeunit "CNC Holder Activity";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(90);
        H.SetMode(2, true);
        Header(Row);
        H.Run(Row);
        Observer.Observe('owner', H.OwnerState());
        Observer.Observe('inside', H.InsideState());
        Observer.Observe('holder', H.State());
        Observer.Observe('si', H.StateSI());
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('inside', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('holder', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('si', 'ci[Yes]u[90,No.: 90,u90,u label,u plain]|u[90,No.: 90,u90,u label,u plain]ci[Yes]u[90,No.: 90,u90,u label,u plain]');
        Observer.Expect('entries', 'entries[4:0;5:2;]');
        Observer.Verify();
    end;

    // Cells added in review round 1 (the real BC 29 path). New tests from here on, so the lines above stay where they are.
    // More facts of the real path, each with its cells:
    // - Activity4: Activity plus a fourth local, PostWhseActivityLine, between Code and PostSourceDoc.
    // - YesNo: Activity, with the holder in a global of a non-test codeunit ("Whse.-Act.-Post (Yes/No)") that runs it from its
    //   local SetParamsAndRunWhseActivityPost, reached from its OnRun; the test runs that codeunit by Run.
    // - RealPath: Activity4 and YesNo together, plus Clear(SalesPost) right before SetWhseJnlRegisterCU, the holder's own
    //   register run in the local PostWhseJnlLine below PostWhseActivityLine (on a local temporary record), and the Clear of the
    //   register at the end of Code and of the holder in the Yes/No codeunit.
    // What BC did:
    // - Activity4 and YesNo: the same values as Activity in all three cells.
    // - RealPath: the owner's view and the holder's view at the end of Code are the same as in Activity, also when the holder
    //   runs the register itself in PostWhseJnlLine (counter 2, row 5 Runs 2). After the holder's Clear of the register at the
    //   end of Code, the holder's view after Run returned reads every global at its default (Cnt 0). The Yes/No codeunit's next
    //   run of the register through the holder uses a new instance: a new entry row 6 with counter 1, row 5 unchanged.
    // Measured: the cells above on BC 27.5, 28.5 and 29.0 (corpus CI); these cells on local BC 29.0 and by the corpus CI of
    //   the final commit.
    // Not measured: two or three of the Activity facts together without the rest; a guarded `if Owner.Run(..) then`;
    //   `Codeunit.Run(Codeunit::...)` on the owner or the holder; the owner local declared elsewhere or passed by var; another
    //   ClearAll path; a register written before together with RegisterAfter.

    // Activity4: as Activity, with a fourth local (PostWhseActivityLine) between Code and PostSourceDoc.

    [Test]
    procedure Activity4_NeverCalled_OwnerWritesInOnRun()
    var
        H: Codeunit "CNC Holder Activity4";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(91);
        H.SetMode(1);
        Header(Row);
        H.Run(Row);
        Observer.Observe('holder', H.State());
        Observer.Observe('owner', H.OwnerState());
        Observer.Observe('si', H.StateSI());
        Observer.Observe('entries', Entries());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('si', 'ci[Yes]u[91,No.: 91,u91,u label,u plain]|u[91,No.: 91,u91,u label,u plain]ci[Yes]u[91,No.: 91,u91,u label,u plain]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure Activity4_WrittenBefore_OwnerWritesInOnRun()
    var
        H: Codeunit "CNC Holder Activity4";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(92);
        H.WriteRegister(5);
        H.SetMode(1);
        Header(Row);
        H.Run(Row);
        Observer.Observe('holder', H.State());
        Observer.Observe('a', H.StateA());
        Observer.Observe('b', H.StateB());
        Observer.Observe('si', H.StateSI());
        Observer.Observe('owner', H.OwnerState());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('a', 'a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('b', 'b[0,,,0,,1,falsefalse,0,b label,b plain]w[w label,w plain]a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('si', 'ci[Yes]u[92,No.: 92,u92,u label,u plain]|u[92,No.: 92,u92,u label,u plain]ci[Yes]u[92,No.: 92,u92,u label,u plain]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Verify();
    end;

    [Test]
    procedure Activity4_NeverCalled_OwnerRunsInOnRun_ThenHolderRuns()
    var
        H: Codeunit "CNC Holder Activity4";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(93);
        H.SetMode(2);
        Header(Row);
        H.Run(Row);
        Observer.Observe('first.holder', H.State());
        Observer.Observe('first.owner', H.OwnerState());
        Observer.Observe('first.entries', Entries());
        H.RunReg();
        Observer.Observe('second.holder', H.State());
        Observer.Observe('second.entries', Entries());
        Observer.Expect('first.holder', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('first.owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('first.entries', 'entries[4:0;5:1;]');
        Observer.Expect('second.holder', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('second.entries', 'entries[4:0;5:2;]');
        Observer.Verify();
    end;

    // YesNo: "CNC Holder Activity" held in a global of "CNC YesNo" and run by its local SetParamsAndRunWhseActivityPost,
    // reached from its OnRun; the test runs "CNC YesNo" by Run on a codeunit variable.

    [Test]
    procedure YesNo_NeverCalled_OwnerWritesInOnRun()
    var
        Y: Codeunit "CNC YesNo";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(94);
        Y.SetMode(1);
        Header(Row);
        Y.Run(Row);
        Observer.Observe('holder', Y.State());
        Observer.Observe('owner', Y.OwnerState());
        Observer.Observe('si', Y.StateSI());
        Observer.Observe('entries', Entries());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('si', 'ci[Yes]u[94,No.: 94,u94,u label,u plain]|u[94,No.: 94,u94,u label,u plain]ci[Yes]u[94,No.: 94,u94,u label,u plain]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure YesNo_WrittenBefore_OwnerWritesInOnRun()
    var
        Y: Codeunit "CNC YesNo";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(95);
        Y.WriteRegister(5);
        Y.SetMode(1);
        Header(Row);
        Y.Run(Row);
        Observer.Observe('holder', Y.State());
        Observer.Observe('a', Y.StateA());
        Observer.Observe('b', Y.StateB());
        Observer.Observe('si', Y.StateSI());
        Observer.Observe('owner', Y.OwnerState());
        Observer.Expect('holder', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('a', 'a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('b', 'b[0,,,0,,1,falsefalse,0,b label,b plain]w[w label,w plain]a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('si', 'ci[Yes]u[95,No.: 95,u95,u label,u plain]|u[95,No.: 95,u95,u label,u plain]ci[Yes]u[95,No.: 95,u95,u label,u plain]');
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Verify();
    end;

    [Test]
    procedure YesNo_NeverCalled_OwnerRunsInOnRun_ThenHolderRuns()
    var
        Y: Codeunit "CNC YesNo";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(96);
        Y.SetMode(2);
        Header(Row);
        Y.Run(Row);
        Observer.Observe('first.holder', Y.State());
        Observer.Observe('first.owner', Y.OwnerState());
        Observer.Observe('first.entries', Entries());
        Y.RunReg();
        Observer.Observe('second.holder', Y.State());
        Observer.Observe('second.entries', Entries());
        Observer.Expect('first.holder', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('first.owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('first.entries', 'entries[4:0;5:1;]');
        Observer.Expect('second.holder', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('second.entries', 'entries[4:0;5:2;]');
        Observer.Verify();
    end;

    // RealPath: "CNC YesNo Real" runs "CNC Holder Real" as "Whse.-Act.-Post (Yes/No)" runs "Whse.-Activity-Post" (BC 29.0):
    // global holder, local SetParamsAndRunWhseActivityPost, Run, then Clear of the holder. The holder: OnRun -> local Code ->
    // local PostWhseActivityLine -> local PostSourceDoc -> local PostSourceDocument (owner in a local, Clear(SalesPost) right
    // before SetWhseJnlRegisterCU, then Run); the holder's own register run in the local PostWhseJnlLine below
    // PostWhseActivityLine, on a local temporary record; Clear(WhseJnlRegisterLine) at the end of Code.
    // Readings: owner = the owner's view right after its Run; inside = the holder's view right after PostWhseJnlLine;
    // end = the holder's view at the end of Code, before its Clear; after = the holder's view after Run returned (after
    // the Clear); second = after the Yes/No codeunit ran the register through the holder once more (before its own Clear).

    [Test]
    procedure RealPath_NeverCalled_OwnerWritesInOnRun()
    var
        Y: Codeunit "CNC YesNo Real";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(97);
        Y.SetMode(1, false, false);
        Header(Row);
        Y.Run(Row);
        Observer.Observe('owner', Y.OwnerState());
        Observer.Observe('end', Y.EndState());
        Observer.Observe('end.si', Y.EndStateSI());
        Observer.Observe('after', Y.AfterState());
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end.si', 'ci[Yes]u[97,No.: 97,u97,u label,u plain]|u[97,No.: 97,u97,u label,u plain]ci[Yes]u[97,No.: 97,u97,u label,u plain]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[]');
        Observer.Verify();
    end;

    [Test]
    procedure RealPath_WrittenBefore_OwnerWritesInOnRun()
    var
        Y: Codeunit "CNC YesNo Real";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(false);
        Prime(98);
        Y.WriteRegister(5);
        Y.SetMode(1, false, false);
        Header(Row);
        Y.Run(Row);
        Observer.Observe('owner', Y.OwnerState());
        Observer.Observe('end', Y.EndState());
        Observer.Observe('end.a', Y.EndStateA());
        Observer.Observe('end.b', Y.EndStateB());
        Observer.Observe('end.si', Y.EndStateSI());
        Observer.Observe('after', Y.AfterState());
        Observer.Expect('owner', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end', 'reg[0,0,0,,,21,reg label,reg plain,false]');
        Observer.Expect('end.a', 'a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('end.b', 'b[0,,,0,,1,falsefalse,0,b label,b plain]w[w label,w plain]a[1,0,,,0,,,0,,falsefalsefalsefalse,a label,a plain]');
        Observer.Expect('end.si', 'ci[Yes]u[98,No.: 98,u98,u label,u plain]|u[98,No.: 98,u98,u label,u plain]ci[Yes]u[98,No.: 98,u98,u label,u plain]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Verify();
    end;

    [Test]
    procedure RealPath_NeverCalled_OwnerRunsInOnRun_ThenHolderRuns()
    var
        Y: Codeunit "CNC YesNo Real";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(99);
        Y.SetMode(2, false, true);
        Header(Row);
        Y.Run(Row);
        Observer.Observe('owner', Y.OwnerState());
        Observer.Observe('end', Y.EndState());
        Observer.Observe('after', Y.AfterState());
        Observer.Observe('second', Y.SecondState());
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('end', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('second', 'reg[6,1,7,,,1,reg label,reg plain,true]');
        Observer.Expect('entries', 'entries[4:0;5:1;6:1;]');
        Observer.Verify();
    end;

    [Test]
    procedure RealPath_NeverCalled_OwnerRunsInOnRun_HolderRunsInOnRun()
    var
        Y: Codeunit "CNC YesNo Real";
        Row: Record "CKK Row" temporary;
    begin
        ResetEntries(true);
        Prime(100);
        Y.SetMode(2, true, false);
        Header(Row);
        Y.Run(Row);
        Observer.Observe('owner', Y.OwnerState());
        Observer.Observe('inside', Y.InsideState());
        Observer.Observe('end', Y.EndState());
        Observer.Observe('end.si', Y.EndStateSI());
        Observer.Observe('after', Y.AfterState());
        Observer.Observe('entries', Entries());
        Observer.Expect('owner', 'reg[5,1,8,,,1,reg label,reg plain,true]');
        Observer.Expect('inside', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('end', 'reg[5,2,7,,,2,reg label,reg plain,true]');
        Observer.Expect('end.si', 'ci[Yes]u[100,No.: 100,u100,u label,u plain]|u[100,No.: 100,u100,u label,u plain]ci[Yes]u[100,No.: 100,u100,u label,u plain]');
        Observer.Expect('after', 'reg[0,0,0,,,0,reg label,reg plain,false]');
        Observer.Expect('entries', 'entries[4:0;5:2;]');
        Observer.Verify();
    end;
}

// Activity with a fourth local procedure: OnRun -> Code -> PostWhseActivityLine -> PostSourceDoc -> PostSourceDocument.
codeunit 86908 "CNC Holder Activity4"
{
    TableNo = "CKK Row";

    var
        WhseJnlRegisterLine: Codeunit "CNC Reg";
        Mode: Integer;
        OwnerView: Text;

    trigger OnRun()
    begin
        Code();
    end;

    local procedure Code()
    begin
        PostWhseActivityLine();
    end;

    local procedure PostWhseActivityLine()
    begin
        PostSourceDoc();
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
        SalesPost.SetWhseJnlRegisterCU(WhseJnlRegisterLine);
        SalesPost.SetMode(Mode);
        SalesPost.Run(SalesHeader);
        OwnerView := SalesPost.State();
    end;

    procedure SetMode(M: Integer)
    begin
        Mode := M;
    end;

    procedure WriteRegister(V: Integer)
    begin
        WhseJnlRegisterLine.SetAll(V);
    end;

    procedure RunReg()
    var
        TempRow: Record "CKK Row" temporary;
    begin
        TempRow."No." := 7;
        TempRow.Insert();
        WhseJnlRegisterLine.Run(TempRow);
    end;

    procedure State(): Text
    begin
        exit(WhseJnlRegisterLine.State());
    end;

    procedure OwnerState(): Text
    begin
        exit(OwnerView);
    end;

    procedure StateA(): Text
    begin
        exit(WhseJnlRegisterLine.StateA());
    end;

    procedure StateB(): Text
    begin
        exit(WhseJnlRegisterLine.StateB());
    end;

    procedure StateSI(): Text
    begin
        exit(WhseJnlRegisterLine.StateSI());
    end;
}

// "Whse.-Act.-Post (Yes/No)" shape: the holder in a global, run from a local procedure reached from OnRun.
codeunit 86909 "CNC YesNo"
{
    TableNo = "CKK Row";

    var
        WhseActivityPost: Codeunit "CNC Holder Activity";
        Mode: Integer;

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
        WhseActivityPost.SetMode(Mode, false);
        WhseActivityPost.Run(Row);
    end;

    procedure SetMode(M: Integer)
    begin
        Mode := M;
    end;

    procedure WriteRegister(V: Integer)
    begin
        WhseActivityPost.WriteRegister(V);
    end;

    procedure RunReg()
    begin
        WhseActivityPost.RunReg();
    end;

    procedure State(): Text
    begin
        exit(WhseActivityPost.State());
    end;

    procedure OwnerState(): Text
    begin
        exit(WhseActivityPost.OwnerState());
    end;

    procedure StateA(): Text
    begin
        exit(WhseActivityPost.StateA());
    end;

    procedure StateB(): Text
    begin
        exit(WhseActivityPost.StateB());
    end;

    procedure StateSI(): Text
    begin
        exit(WhseActivityPost.StateSI());
    end;
}

// The holder of the real path ("Whse.-Activity-Post", BC 29.0): four locals, Clear(SalesPost) before the setter, its own
// register run in PostWhseJnlLine on a local temporary record, Clear(WhseJnlRegisterLine) at the end of Code.
codeunit 86910 "CNC Holder Real"
{
    TableNo = "CKK Row";

    var
        WhseJnlRegisterLine: Codeunit "CNC Reg";
        Mode: Integer;
        RegisterInside: Boolean;
        OwnerView: Text;
        InsideView: Text;
        EndView: Text;
        EndViewA: Text;
        EndViewB: Text;
        EndViewSI: Text;

    trigger OnRun()
    begin
        Code();
    end;

    local procedure Code()
    begin
        PostWhseActivityLine();
        EndView := WhseJnlRegisterLine.State();
        EndViewA := WhseJnlRegisterLine.StateA();
        EndViewB := WhseJnlRegisterLine.StateB();
        EndViewSI := WhseJnlRegisterLine.StateSI();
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

    procedure WriteRegister(V: Integer)
    begin
        WhseJnlRegisterLine.SetAll(V);
    end;

    procedure RunReg()
    var
        TempRow: Record "CKK Row" temporary;
    begin
        TempRow."No." := 7;
        TempRow.Insert();
        WhseJnlRegisterLine.Run(TempRow);
    end;

    procedure State(): Text
    begin
        exit(WhseJnlRegisterLine.State());
    end;

    procedure OwnerState(): Text
    begin
        exit(OwnerView);
    end;

    procedure InsideState(): Text
    begin
        exit(InsideView);
    end;

    procedure EndState(): Text
    begin
        exit(EndView);
    end;

    procedure EndStateA(): Text
    begin
        exit(EndViewA);
    end;

    procedure EndStateB(): Text
    begin
        exit(EndViewB);
    end;

    procedure EndStateSI(): Text
    begin
        exit(EndViewSI);
    end;
}

// "Whse.-Act.-Post (Yes/No)" of the real path: Run of the global holder in the local SetParamsAndRunWhseActivityPost, then
// Clear of the holder. Keeps what the holder reported before that Clear.
codeunit 86911 "CNC YesNo Real"
{
    TableNo = "CKK Row";

    var
        WhseActivityPost: Codeunit "CNC Holder Real";
        Mode: Integer;
        RegisterInside: Boolean;
        RegisterAfter: Boolean;
        OwnerView: Text;
        InsideView: Text;
        EndView: Text;
        EndViewA: Text;
        EndViewB: Text;
        EndViewSI: Text;
        AfterView: Text;
        SecondView: Text;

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
        WhseActivityPost.SetMode(Mode, RegisterInside);
        WhseActivityPost.Run(Row);
        OwnerView := WhseActivityPost.OwnerState();
        InsideView := WhseActivityPost.InsideState();
        EndView := WhseActivityPost.EndState();
        EndViewA := WhseActivityPost.EndStateA();
        EndViewB := WhseActivityPost.EndStateB();
        EndViewSI := WhseActivityPost.EndStateSI();
        AfterView := WhseActivityPost.State();
        if RegisterAfter then begin
            WhseActivityPost.RunReg();
            SecondView := WhseActivityPost.State();
        end;
        Clear(WhseActivityPost);
    end;

    procedure SetMode(M: Integer; RunInside: Boolean; RunAfter: Boolean)
    begin
        Mode := M;
        RegisterInside := RunInside;
        RegisterAfter := RunAfter;
    end;

    procedure WriteRegister(V: Integer)
    begin
        WhseActivityPost.WriteRegister(V);
    end;

    procedure OwnerState(): Text
    begin
        exit(OwnerView);
    end;

    procedure InsideState(): Text
    begin
        exit(InsideView);
    end;

    procedure EndState(): Text
    begin
        exit(EndView);
    end;

    procedure EndStateA(): Text
    begin
        exit(EndViewA);
    end;

    procedure EndStateB(): Text
    begin
        exit(EndViewB);
    end;

    procedure EndStateSI(): Text
    begin
        exit(EndViewSI);
    end;

    procedure AfterState(): Text
    begin
        exit(AfterView);
    end;

    procedure SecondState(): Text
    begin
        exit(SecondView);
    end;
}
