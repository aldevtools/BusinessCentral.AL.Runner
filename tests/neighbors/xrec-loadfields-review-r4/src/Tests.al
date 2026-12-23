// Neighbors of the asserterror gate of al-runner PR 11106 (issue 11188): an asserterror whose body is one
// `Insert(true)` statement with a taken primary key. Lone is the served shape; the other three are not measured and
// keep main's answer.
codeunit 50151 "Y Tests"
{
    Subtype = Test;

    local procedure Seed()
    var
        U: Record "Y Uni";
    begin
        U.DeleteAll(false);
        U.K := 'K1';
        U.U := 'U1';
        U.Insert(false);
        Commit();
    end;

    local procedure Taken(var U: Record "Y Uni"; Uv: Code[10])
    begin
        U.K := 'K1';
        U.U := Uv;
    end;

    [Test]
    procedure Lone()
    var
        U: Record "Y Uni";
    begin
        Seed();
        Taken(U, 'U8');
        asserterror U.Insert(true);
    end;

    [Test]
    procedure TwoStatements()
    var
        U: Record "Y Uni";
        I: Integer;
    begin
        Seed();
        Taken(U, 'U8');
        asserterror begin
            U.Insert(true);
            I := 1;
        end;
    end;

    [Test]
    procedure InsertFalse()
    var
        U: Record "Y Uni";
    begin
        Seed();
        Taken(U, 'U8');
        asserterror U.Insert(false);
    end;

    [Test]
    procedure DeferredBefore()
    var
        U: Record "Y Uni";
        V: Record "Y Uni";
    begin
        Seed();
        Taken(V, 'U7');
        V.Insert(true);
        Taken(U, 'U8');
        asserterror U.Insert(true);
    end;
}
