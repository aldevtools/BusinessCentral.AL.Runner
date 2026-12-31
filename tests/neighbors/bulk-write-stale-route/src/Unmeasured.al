// Shapes with no cell: each keeps main's answer.
table 61006 "BWS Media"
{
    fields
    {
        field(1; Id; Text[20]) { }
        field(2; Qty; Integer) { }
        field(3; Picture; Media) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

codeunit 61007 "BWS Unmeasured Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure NewPlain()
    var
        P: Record "BWS Plain";
    begin
        P.DeleteAll();
        Commit();
        P.Id := 'a';
        P.Qty := 5;
        P.Insert();
        Commit();
    end;

    local procedure BulkPlain()
    var
        B: Record "BWS Plain";
    begin
        B.SetRange(Id, 'a');
        B.ModifyAll(Qty, 7);
    end;

    local procedure NoRowBulkPlain()
    var
        B: Record "BWS Plain";
    begin
        B.SetRange(Id, 'zz');
        B.ModifyAll(Qty, 3);
    end;

    [Test]
    procedure DeleteInsert_Then_NoRow_ModifyAll()
    var
        V: Record "BWS Plain";
        O: Record "BWS Plain";
    begin
        NewPlain();
        V.Get('a');
        V.Modify();
        Commit();
        O.Get('a');
        O.Delete();
        O.Insert();
        NoRowBulkPlain();
        V.Modify();
    end;

    [Test]
    procedure NoRow_ModifyAll_Then_DeleteInsert()
    var
        V: Record "BWS Plain";
        O: Record "BWS Plain";
    begin
        NewPlain();
        V.Get('a');
        V.Modify();
        Commit();
        NoRowBulkPlain();
        O.Get('a');
        O.Delete();
        O.Insert();
        V.Modify();
    end;

    [Test]
    procedure Media_NoRow_DeleteAll()
    var
        V: Record "BWS Media";
        O: Record "BWS Media";
        B: Record "BWS Media";
    begin
        V.DeleteAll();
        Commit();
        V.Id := 'a';
        V.Insert();
        Commit();
        O.Get('a');
        O.Qty := 8;
        O.Modify();
        Commit();
        B.SetRange(Id, 'zz');
        B.DeleteAll();
        V.Modify();
    end;

    [Test]
    procedure OtherUpdLockAfterGet_Modify()
    var
        V: Record "BWS Plain";
        L: Record "BWS Plain";
    begin
        NewPlain();
        V.Get('a');
        L.ReadIsolation := IsolationLevel::UpdLock;
        L.Get('a');
        BulkPlain();
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure OtherRepeatableReadAfterGet_Delete()
    var
        V: Record "BWS Plain";
        L: Record "BWS Plain";
    begin
        NewPlain();
        V.Get('a');
        L.ReadIsolation := IsolationLevel::RepeatableRead;
        L.Get('a');
        BulkPlain();
        V.Delete();
    end;

    [Test]
    procedure OwnModify_OtherUpdLockAfter_Modify()
    var
        V: Record "BWS Plain";
        L: Record "BWS Plain";
    begin
        NewPlain();
        V.Get('a');
        V.Modify();
        L.ReadIsolation := IsolationLevel::UpdLock;
        L.Get('a');
        BulkPlain();
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure OwnUpdLock_OtherUpdLockBefore_Modify()
    var
        V: Record "BWS Plain";
        L: Record "BWS Plain";
    begin
        NewPlain();
        L.ReadIsolation := IsolationLevel::UpdLock;
        L.Get('a');
        V.ReadIsolation := IsolationLevel::UpdLock;
        V.Get('a');
        BulkPlain();
        V.Qty := 9;
        V.Modify();
    end;
}
