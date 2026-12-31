// A codeunit of its own: main does not run these two, so every later test of their codeunit would be flagged there.
codeunit 61005 "BWS NoRow Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Changed: Label 'The changes to the ', Locked = true;

    local procedure Seed()
    var
        P: Record "BWS Plain";
        W: Record "BWS Watched";
    begin
        P.DeleteAll();
        P.Id := 'a';
        P.Qty := 5;
        P.Insert();
        W.DeleteAll();
        W.Id := 'a';
        W.Qty := 5;
        W.Insert();
        Commit();
    end;

    local procedure Expect(Start: Text)
    begin
        if CopyStr(GetLastErrorText(), 1, StrLen(Start)) <> Start then
            Error('expected %1, got %2', Start, GetLastErrorText());
    end;

    [Test]
    procedure Plain_NoRow_ModifyAll_Then_Stale_Modify()
    var
        V: Record "BWS Plain";
        H: Record "BWS Plain";
        B: Record "BWS Plain";
    begin
        Seed();
        V.Get('a');
        V.Qty := 6;
        V.Modify();
        Commit();
        H.Get('a');
        H.Qty := 7;
        H.Modify();
        Commit();
        B.SetRange(Id, 'zz');
        B.ModifyAll(Qty, 3);
        V.Qty := 9;
        asserterror
        begin
            V.Modify();
            Error('OK');
        end;
        if GetLastErrorText() <> 'OK' then
            Error('the write raised %1', GetLastErrorText());
    end;

    [Test]
    procedure Watched_NoRow_ModifyAll_Then_Stale_Modify()
    var
        V: Record "BWS Watched";
        H: Record "BWS Watched";
        B: Record "BWS Watched";
    begin
        Seed();
        V.Get('a');
        V.Qty := 6;
        V.Modify();
        Commit();
        H.Get('a');
        H.Qty := 7;
        H.Modify();
        Commit();
        B.SetRange(Id, 'zz');
        B.ModifyAll(Qty, 3);
        V.Qty := 9;
        asserterror V.Modify();
        Expect(Changed);
    end;
}
