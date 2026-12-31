codeunit 61004 "BWS Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Stale: Label 'Sorry, we just updated this page. Reopen it, and try again.', Locked = true;
        Changed: Label 'The changes to the ', Locked = true;

    local procedure Seed()
    var
        P: Record "BWS Plain";
        W: Record "BWS Watched";
        T: Record "BWS Triggered";
    begin
        P.DeleteAll();
        P.Id := 'a';
        P.Qty := 5;
        P.Insert();
        W.DeleteAll();
        W.Id := 'a';
        W.Qty := 5;
        W.Insert();
        T.DeleteAll();
        T.Id := 'a';
        T.Qty := 5;
        T.Insert();
        Commit();
    end;

    local procedure Expect(Start: Text)
    begin
        if CopyStr(GetLastErrorText(), 1, StrLen(Start)) <> Start then
            Error('expected %1, got %2', Start, GetLastErrorText());
    end;

    [Test]
    procedure Plain_ModifyAll_Then_Held_Modify()
    var
        V: Record "BWS Plain";
        B: Record "BWS Plain";
    begin
        Seed();
        V.Get('a');
        B.ModifyAll(Qty, 7);
        V.Qty := 9;
        asserterror V.Modify();
        Expect(Stale);
    end;

    // Business Central's measured answer (28 series, cell L01, watched table). The table has code to run for the write,
    // and the order of its events before this error is not built, so the runner writes, as main does: al-runner issue 12686.
    [Test]
    procedure Watched_ModifyAll_Then_Held_Modify()
    var
        V: Record "BWS Watched";
        B: Record "BWS Watched";
    begin
        Seed();
        V.Get('a');
        B.ModifyAll(Qty, 7);
        V.Qty := 9;
        asserterror V.Modify();
        Expect(Changed);
    end;

    [Test]
    procedure Triggered_ModifyAll_RunTrigger_Then_Held_Modify()
    var
        V: Record "BWS Triggered";
        B: Record "BWS Triggered";
    begin
        Seed();
        V.Get('a');
        B.ModifyAll(Qty, 7, true);
        V.Qty := 9;
        asserterror V.Modify();
        Expect(Changed);
    end;

    [Test]
    procedure Plain_ModifyAll_Then_Held_Delete()
    var
        V: Record "BWS Plain";
        B: Record "BWS Plain";
    begin
        Seed();
        V.Get('a');
        B.ModifyAll(Qty, 7);
        asserterror V.Delete();
        Expect(Stale);
    end;

    [Test]
    procedure Plain_SameValue_ModifyAll_Stamps()
    var
        V: Record "BWS Plain";
        B: Record "BWS Plain";
        Before: BigInteger;
    begin
        Seed();
        V.Get('a');
        Before := V.SystemRowVersion;
        B.ModifyAll(Qty, 5);
        B.Get('a');
        if B.SystemRowVersion = Before then
            Error('no new row version');
        V.Qty := 9;
        asserterror V.Modify();
        Expect(Stale);
    end;

    [Test]
    procedure Watched_SameValue_ModifyAll_Keeps_Row()
    var
        V: Record "BWS Watched";
        B: Record "BWS Watched";
        Before: BigInteger;
    begin
        Seed();
        V.Get('a');
        Before := V.SystemRowVersion;
        B.ModifyAll(Qty, 5);
        B.Get('a');
        if B.SystemRowVersion <> Before then
            Error('new row version');
        V.Qty := 9;
        V.Modify();
    end;

    // Shapes below have no measured cell. Each passes on main; the head must not change them.
    [Test]
    procedure Temporary_ModifyAll_Then_Held_Modify()
    var
        V: Record "BWS Plain" temporary;
        B: Record "BWS Plain" temporary;
    begin
        V.Id := 'a';
        V.Insert();
        B.Copy(V, true);
        V.Get('a');
        B.ModifyAll(Qty, 7);
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure Plain_Rollback_After_ModifyAll_Then_Modify()
    var
        V: Record "BWS Plain";
        B: Record "BWS Plain";
    begin
        Seed();
        V.Get('a');
        B.ModifyAll(Qty, 7);
        asserterror Error('x');
        V.Qty := 9;
        V.Modify();
    end;

    // Cell T06: Modify(true) raises it too, after the table's trigger; this table has none.
    [Test]
    procedure Plain_ModifyAll_Then_Held_ModifyTrue()
    var
        V: Record "BWS Plain";
        B: Record "BWS Plain";
    begin
        Seed();
        V.Get('a');
        B.ModifyAll(Qty, 7);
        V.Qty := 9;
        asserterror V.Modify(true);
        Expect(Stale);
    end;

    [Test]
    procedure Plain_ModifyAll_Then_FindFirst_Holder_Modify()
    var
        V: Record "BWS Plain";
        B: Record "BWS Plain";
    begin
        Seed();
        V.FindFirst();
        B.ModifyAll(Qty, 7);
        V.Qty := 9;
        V.Modify();
    end;

    [Test]
    procedure Plain_ModifyAll_Then_RecordRef_Holder_Modify()
    var
        V: Record "BWS Plain";
        B: Record "BWS Plain";
        Ref: RecordRef;
        F: FieldRef;
    begin
        Seed();
        V.Get('a');
        Ref.GetTable(V);
        B.ModifyAll(Qty, 7);
        F := Ref.Field(2);
        F.Value := 9;
        asserterror Ref.Modify();
        Expect(Stale);
    end;

    // This Delete and Watched_ModifyAll_Then_ByValue_Delete expect Business Central's measured answer (28 series, cells
    // Ref_Delete_Committed and Param_Delete_Committed). The runner writes, as main does: al-runner issue 12686.
    [Test]
    procedure Watched_ModifyAll_Then_RecordRef_Holder_Delete()
    var
        V: Record "BWS Watched";
        B: Record "BWS Watched";
        Ref: RecordRef;
    begin
        Seed();
        V.Get('a');
        Ref.GetTable(V);
        B.ModifyAll(Qty, 7);
        asserterror Ref.Delete();
        Expect(Changed);
    end;

    [Test]
    procedure Plain_ModifyAll_Then_Assigned_Copy_Modify()
    var
        V: Record "BWS Plain";
        V2: Record "BWS Plain";
        B: Record "BWS Plain";
    begin
        Seed();
        V.Get('a');
        V2 := V;
        B.ModifyAll(Qty, 7);
        V2.Qty := 9;
        asserterror V2.Modify();
        Expect(Stale);
    end;

    local procedure ModifyAllThenDelete(V: Record "BWS Watched")
    var
        B: Record "BWS Watched";
    begin
        B.ModifyAll(Qty, 7);
        asserterror V.Delete();
        Expect(Changed);
    end;

    [Test]
    procedure Watched_ModifyAll_Then_ByValue_Delete()
    var
        V: Record "BWS Watched";
    begin
        Seed();
        V.Get('a');
        ModifyAllThenDelete(V);
    end;

    // No later write uses the route: no mark, so these two stay clean passes.
    [Test]
    procedure Watched_Held_Buffer_Ends_After_ModifyAll()
    var
        V: Record "BWS Watched";
        B: Record "BWS Watched";
    begin
        Seed();
        V.Get('a');
        B.ModifyAll(Qty, 7);
    end;

    [Test]
    procedure Plain_Held_Buffer_Ends_After_ModifyAll_RunTrigger()
    var
        V: Record "BWS Plain";
        B: Record "BWS Plain";
    begin
        Seed();
        V.Get('a');
        B.ModifyAll(Qty, 7, true);
    end;

    [Test]
    procedure Plain_Fresh_Get_After_ModifyAll()
    var
        V: Record "BWS Plain";
        B: Record "BWS Plain";
    begin
        Seed();
        B.ModifyAll(Qty, 7);
        V.Get('a');
        V.Qty := 9;
        V.Modify();
    end;
}
