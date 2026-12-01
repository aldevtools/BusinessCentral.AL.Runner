// One test per neighbor of the xRec gate (`insert_delete_xrec.rs` `Session::placement_measured`), of the cross-app trigger
// order (`ext_validate_order.rs` `Session::ext_triggers_in_order`) and of a subscriber's own call of a table procedure
// (`Session::insert_delete_proc_xrec`). Every table of the dependency app here has an extension in that same app. Corpus PR
// 1812 XRecSameDepTests.al measures that placement only with one extension per app and no subscriber (`same_dep_cell.rs`):
// "NXP Order" is in it (the Order_*_ExtInTableApp tests); the other tables have a subscriber or two extensions in one app and
// keep main's answer: xRec, the trigger order (main's id order) and the subscriber's procedure call. The measured
// placements are in the neighbor apps xrec-insert-delete, xrec-insert-delete-review-r2, xrec-insert-delete-review-r5 and
// xrec-insert-delete-samedep. The
// Microsoft tables (Customer, Reason Code) are left to the corpus cells: Base Application does not compile under the neighbor
// check's memory cap.

codeunit 51010 "NXP Tests"
{
    Subtype = Test;

    [Test]
    procedure Own_Insert_MixedPair()
    var
        Lib: Codeunit "NXP Test Lib";
        Row: Record "NXP Own";
        Log: Codeunit "NXP Log";
        Mode: Codeunit "NXP Mode";
    begin
        Lib.Clean();
        Mode.Set('');
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Row.Serial := 5;
        Row.SetRange("Entry No.", 1, 1);
        Log.Start();
        Row.Insert(true);
        Lib.Check('M.BI x=NEW/5;T.I x=NEW/5;B.AI x=NEW/5 f=[Entry No.: 1];');
    end;

    [Test]
    procedure Own_Insert_SubscriberWrites()
    var
        Lib: Codeunit "NXP Test Lib";
        Row: Record "NXP Own";
        Log: Codeunit "NXP Log";
        Mode: Codeunit "NXP Mode";
    begin
        Lib.Clean();
        Mode.Set('subw');
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Row.Serial := 5;
        Log.Start();
        Row.Insert(true);
        Mode.Set('');
        Lib.Check('M.BI x=NEW/5;T.I x=NEW/5;B.AI x=NEW/5 f=[];');
    end;

    [Test]
    procedure Own_Delete_OneTrigger()
    var
        Lib: Codeunit "NXP Test Lib";
        Row: Record "NXP Own";
        Log: Codeunit "NXP Log";
    begin
        Lib.Clean();
        Lib.Seed(1, 'A', 10);
        Row.Get(1);
        Row.Name := 'CHG';
        Log.Start();
        Row.Delete(true);
        Lib.Check('B.BD x=CHG/10 f=[];T.D x=CHG/10;');
    end;

    [Test]
    procedure Own_DeleteAll_SetFilterRange()
    var
        Lib: Codeunit "NXP Test Lib";
        Row: Record "NXP Own";
        Log: Codeunit "NXP Log";
    begin
        Lib.Clean();
        Lib.Seed(1, 'A', 10);
        Lib.Seed(2, 'B', 20);
        Row.SetFilter("Entry No.", '1..2');
        Log.Start();
        Row.DeleteAll(true);
        Lib.Check('B.BD x=A/10 f=[Entry No.: 1..2];T.D x=A/10;B.BD x=B/20 f=[Entry No.: 1..2];T.D x=B/20;');
    end;
}

codeunit 51012 "NXP Five Tests"
{
    Subtype = Test;

    [Test]
    procedure Five_Extensions_Insert()
    var
        Lib: Codeunit "NXP Test Lib";
        Row: Record "NXP Five";
        Log: Codeunit "NXP Log";
    begin
        Lib.Clean();
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Log.Start();
        Row.Insert(true);
        Lib.Check('1.AI x=NEW;');
    end;
}

codeunit 51013 "NXP XWrite Tests"
{
    Subtype = Test;

    [Test]
    procedure TableTrigger_WritesXRec_Insert()
    var
        Lib: Codeunit "NXP Test Lib";
        Row: Record "NXP XWrite";
        Log: Codeunit "NXP Log";
    begin
        Lib.Clean();
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Log.Start();
        Row.Insert(true);
        Lib.Check('B.AI x=WRITTEN;');
    end;
}

codeunit 51014 "NXP Filter Tests"
{
    Subtype = Test;

    [Test]
    procedure Own_DeleteAll_SetFilterNotEqual()
    var
        Lib: Codeunit "NXP Test Lib";
        Row: Record "NXP Own";
        Log: Codeunit "NXP Log";
    begin
        Lib.Clean();
        Lib.Seed(1, 'A', 10);
        Row.SetFilter("Entry No.", '<>3');
        Log.Start();
        Row.DeleteAll(true);
        Lib.Check('B.BD x=A/10 f=[Entry No.: <>3];T.D x=A/10;');
    end;
}

// Helpers of the test codeunits: each test starts on empty tables, so a test's rows never reach the next.
codeunit 51011 "NXP Test Lib"
{
    procedure Clean()
    var
        Own: Record "NXP Own";
        Five: Record "NXP Five";
        XWrite: Record "NXP XWrite";
        Order: Record "NXP Order";
        Order2: Record "NXP Order2";
        SubRead: Record "NXP SubRead";
        Mode: Codeunit "NXP Mode";
    begin
        Own.DeleteAll(false);
        Five.DeleteAll(false);
        XWrite.DeleteAll(false);
        Order.DeleteAll(false);
        Order2.DeleteAll(false);
        SubRead.DeleteAll(false);
        Mode.Set('');
    end;

    procedure Seed(EntryNo: Integer; NewName: Text[30]; NewSerial: Integer)
    var
        Row: Record "NXP Own";
    begin
        Row."Entry No." := EntryNo;
        Row.Name := NewName;
        Row.Serial := NewSerial;
        Row.Insert(false);
    end;

    procedure Check(Expected: Text)
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Stop();
        if Log.Get() <> Expected then
            Error('log %1, expected %2', Log.Get(), Expected);
    end;

}

codeunit 51015 "NXP Order Tests"
{
    Subtype = Test;

    // The table and one extension in the dependency app, the other extension in the app under test with a lower id: the table's
    // app first, then the app under test (corpus PR 1812 XRecSameDepTests.al:24-26, cells SameAM_*); main ran the id order.
    [Test]
    procedure Order_Insert_ExtInTableApp()
    var
        Lib: Codeunit "NXP Test Lib";
        Row: Record "NXP Order";
        Log: Codeunit "NXP Log";
    begin
        Lib.Clean();
        Row."Entry No." := 1;
        Log.Start();
        Row.Insert(true);
        Lib.Check('D.I;M.I;');
    end;

    [Test]
    procedure Order_Delete_ExtInTableApp()
    var
        Lib: Codeunit "NXP Test Lib";
        Row: Record "NXP Order";
        Log: Codeunit "NXP Log";
    begin
        Lib.Clean();
        Row."Entry No." := 1;
        Row.Insert(false);
        Log.Start();
        Row.Delete(true);
        Lib.Check('D.D;M.D;');
    end;

    // Modify in the same placement: the table's app first (corpus PR 1812 XRecSameDepTests.al:24-26, cell SameAM_Modify_True).
    [Test]
    procedure Order_Modify_ExtInTableApp()
    var
        Lib: Codeunit "NXP Test Lib";
        Row: Record "NXP Order";
        Log: Codeunit "NXP Log";
    begin
        Lib.Clean();
        Row."Entry No." := 1;
        Row.Insert(false);
        Row.Name := 'CHG';
        Log.Start();
        Row.Modify(true);
        Lib.Check('D.M;M.M;');
    end;

    // Two extensions of one app next to one of another app: main's id order.
    [Test]
    procedure Order_Insert_TwoExtsOfOneApp()
    var
        Lib: Codeunit "NXP Test Lib";
        Row: Record "NXP Order2";
        Log: Codeunit "NXP Log";
    begin
        Lib.Clean();
        Row."Entry No." := 1;
        Log.Start();
        Row.Insert(true);
        Lib.Check('M1.I;M2.I;D.I;');
    end;
}

codeunit 51016 "NXP SubRead Tests"
{
    Subtype = Test;

    // A subscriber calls a table procedure on its Rec: main's xRec (the table and its extension in one dependency app).
    [Test]
    procedure SubRead_Insert_Direct()
    var
        Lib: Codeunit "NXP Test Lib";
        Row: Record "NXP SubRead";
        Log: Codeunit "NXP Log";
        Mode: Codeunit "NXP Mode";
    begin
        Lib.Clean();
        Mode.Set('subread');
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Row.Serial := 5;
        Log.Start();
        Row.Insert(true);
        Mode.Set('');
        Lib.Check('S rp=NEW/5;');
    end;

    [Test]
    procedure SubRead_Delete_AfterEventDirect()
    var
        Lib: Codeunit "NXP Test Lib";
        Row: Record "NXP SubRead";
        Log: Codeunit "NXP Log";
        Mode: Codeunit "NXP Mode";
    begin
        Lib.Clean();
        Row."Entry No." := 1;
        Row.Name := 'A';
        Row.Serial := 7;
        Row.Insert(false);
        Mode.Set('subread');
        Log.Start();
        Row.Delete(true);
        Mode.Set('');
        Lib.Check('S rp=A/7;');
    end;

    // The subscriber writes Rec before the call: not measured, main's xRec.
    [Test]
    procedure SubRead_Insert_DirectAfterWrite()
    var
        Lib: Codeunit "NXP Test Lib";
        Row: Record "NXP SubRead";
        Log: Codeunit "NXP Log";
        Mode: Codeunit "NXP Mode";
    begin
        Lib.Clean();
        Mode.Set('subwrite');
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Row.Serial := 5;
        Log.Start();
        Row.Insert(true);
        Mode.Set('');
        Lib.Check('S rp=/0;');
    end;
}
