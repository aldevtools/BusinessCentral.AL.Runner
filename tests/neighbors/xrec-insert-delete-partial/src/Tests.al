// One test per neighbor of the xRec gate of corpus PR 1812 (`insert_delete_xrec.rs` `Session::placement_measured`): measured
// shapes (extensions in a dependency app with one or two triggers, a mixed pair across apps, DeleteAll(true) with SetFilter,
// Customer) and the shapes that keep main's answer (another filter form, five extensions, a table trigger that writes xRec,
// a Microsoft table no cell measures, a subscriber's extension procedure on a Microsoft table).

codeunit 51010 "NXP Tests"
{
    Subtype = Test;

    local procedure Seed(EntryNo: Integer; NewName: Text[30]; NewSerial: Integer)
    var
        Row: Record "NXP Own";
    begin
        Row."Entry No." := EntryNo;
        Row.Name := NewName;
        Row.Serial := NewSerial;
        Row.Insert(false);
    end;

    local procedure Check(Expected: Text)
    var
        Log: Codeunit "NXP Log";
    begin
        Log.Stop();
        if Log.Get() <> Expected then
            Error('log %1, expected %2', Log.Get(), Expected);
    end;

    [Test]
    procedure Own_Insert_MixedPair()
    var
        Row: Record "NXP Own";
        Log: Codeunit "NXP Log";
        Mode: Codeunit "NXP Mode";
    begin
        Mode.Set('');
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Row.Serial := 5;
        Row.SetRange("Entry No.", 1, 1);
        Log.Start();
        Row.Insert(true);
        Check('M.BI x=NEW/5;T.I x=NEW/5;B.AI x=NEW/5 f=[Entry No.: 1];');
    end;

    [Test]
    procedure Own_Insert_SubscriberWrites()
    var
        Row: Record "NXP Own";
        Log: Codeunit "NXP Log";
        Mode: Codeunit "NXP Mode";
    begin
        Mode.Set('subw');
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Row.Serial := 5;
        Log.Start();
        Row.Insert(true);
        Mode.Set('');
        Check('M.BI x=NEW/5;T.I x=NEW/5;B.AI x=NEW/5 f=[];');
    end;

    [Test]
    procedure Own_Delete_OneTrigger()
    var
        Row: Record "NXP Own";
        Log: Codeunit "NXP Log";
    begin
        Seed(1, 'A', 10);
        Row.Get(1);
        Row.Name := 'CHG';
        Log.Start();
        Row.Delete(true);
        Check('B.BD x=CHG/10 f=[];T.D x=CHG/10;');
    end;

    [Test]
    procedure Own_DeleteAll_SetFilterRange()
    var
        Row: Record "NXP Own";
        Log: Codeunit "NXP Log";
    begin
        Seed(1, 'A', 10);
        Seed(2, 'B', 20);
        Row.SetFilter("Entry No.", '1..2');
        Log.Start();
        Row.DeleteAll(true);
        Check('B.BD x=A/10 f=[Entry No.: 1..2];T.D x=A/10;B.BD x=B/20 f=[Entry No.: 1..2];T.D x=B/20;');
    end;

    [Test]
    procedure Own_DeleteAll_SetFilterNotEqual()
    var
        Row: Record "NXP Own";
        Log: Codeunit "NXP Log";
    begin
        Seed(1, 'A', 10);
        Row.SetFilter("Entry No.", '<>3');
        Log.Start();
        Row.DeleteAll(true);
        Check('B.BD x=A/10 f=[Entry No.: <>3];T.D x=A/10;');
    end;

    [Test]
    procedure Five_Extensions_Insert()
    var
        Row: Record "NXP Five";
        Log: Codeunit "NXP Log";
    begin
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Log.Start();
        Row.Insert(true);
        Check('1.AI x=NEW;');
    end;

    [Test]
    procedure TableTrigger_WritesXRec_Insert()
    var
        Row: Record "NXP XWrite";
        Log: Codeunit "NXP Log";
    begin
        Row."Entry No." := 1;
        Row.Name := 'NEW';
        Log.Start();
        Row.Insert(true);
        Check('B.AI x=WRITTEN;');
    end;

    [Test]
    procedure Customer_Insert_OneTrigger()
    var
        Cust: Record Customer;
        Log: Codeunit "NXP Log";
        Mode: Codeunit "NXP Mode";
    begin
        Mode.Set('');
        Cust."No." := 'NXP1';
        Cust.Name := 'NEW';
        Log.Start();
        Cust.Insert(true);
        Check('B.AI x=NXP1/NEW;');
    end;

    [Test]
    procedure Customer_SubscriberCallsExtProcedure()
    var
        Cust: Record Customer;
        Log: Codeunit "NXP Log";
        Mode: Codeunit "NXP Mode";
    begin
        Mode.Set('custproc');
        Cust."No." := 'NXP2';
        Cust.Name := 'NEW';
        Log.Start();
        Cust.Insert(true);
        Mode.Set('');
        Check('S x=NEW;B.AI x=NXP2/NEW;');
    end;

    [Test]
    procedure ReasonCode_Insert_NotMeasured()
    var
        Reason: Record "Reason Code";
        Log: Codeunit "NXP Log";
    begin
        Reason.Code := 'NXP1';
        Reason.Description := 'NEW';
        Log.Start();
        Reason.Insert(true);
        Check('B.AI x=NXP1/NEW;');
    end;
}
