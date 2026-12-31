interface "P ArrSrc"
{
    procedure Take(P: array[2] of Variant): Text;
}

codeunit 50120 "P Arr Callee" implements "P ArrSrc"
{
    var
        O: Codeunit "P Obs";

    procedure Take(P: array[2] of Variant): Text
    begin
        O.Ins(P[1], 11);
        exit('in[' + O.One(P[1]) + ']');
    end;
}

codeunit 50121 "P Arr Holder"
{
    var
        B: Codeunit "P Builder";
        O: Codeunit "P Obs";
        GA: array[2] of Variant;

    local procedure ByValue(P: array[2] of Variant): Text
    var
        T: Text;
    begin
        T := 'in[' + O.One(P[1]) + ']';
        O.Ins(P[1], 11);
        exit(T + ' ins=' + O.N(P[1]));
    end;

    local procedure ByVar(var P: array[2] of Variant): Text
    begin
        O.Ins(P[1], 11);
        exit('in[' + O.One(P[1]) + ']');
    end;

    local procedure Hop(P: array[2] of Variant): Text
    begin
        exit(ByValue(P));
    end;

    local procedure Narrow(P: array[2] of Variant): Text
    begin
        NarrowRec(P[1]);
        exit('in[' + O.One(P[1]) + ']');
    end;

    local procedure NarrowRec(var R: Record "P Row" temporary)
    begin
        R.SetRange(Id, 1);
    end;

    local procedure Empty(P: array[2] of Variant): Text
    var
        R: RecordRef;
    begin
        R.GetTable(P[1]);
        R.Reset();
        R.DeleteAll();
        Clear(P);
        exit('emptied');
    end;

    local procedure IntoLocal(P: array[2] of Variant): Text
    var
        V: Variant;
    begin
        V := P[1];
        O.Ins(V, 12);
        exit('in[' + O.One(V) + '] P=' + O.N(P[1]));
    end;

    procedure Move(C: Integer) T: Text
    var
        A: array[2] of Variant;
        A2: array[2] of Variant;
        Tmp: Record "P Row" temporary;
        Callee: Codeunit "P Arr Callee";
        S: Interface "P ArrSrc";
    begin
        A[1] := B.Build(3);
        case C of
            1:
                T := ByValue(A) + ' caller[' + O.One(A[1]) + ']';
            2:
                T := ByVar(A) + ' caller[' + O.One(A[1]) + ']';
            3:
                T := Hop(A) + ' caller[' + O.One(A[1]) + ']';
            4:
                T := Narrow(A) + ' caller[' + O.One(A[1]) + ']';
            5:
                T := Empty(A) + ' caller[' + O.One(A[1]) + ']';
            6:
                T := IntoLocal(A) + ' caller[' + O.One(A[1]) + ']';
            7:
                T := Callee.Take(A) + ' caller[' + O.One(A[1]) + ']';
            8:
                begin
                    S := Callee;
                    T := S.Take(A) + ' caller[' + O.One(A[1]) + ']';
                end;
            9:
                begin
                    GA[1] := B.Build(3);
                    T := ByValue(GA) + ' caller[' + O.One(GA[1]) + ']';
                end;
            10:
                begin
                    // The element got its record from a record variable.
                    Tmp.Id := 1;
                    Tmp.Insert();
                    A[1] := Tmp;
                    T := 'before=' + O.N(A[1]);
                    O.Ins(A[1], 5);
                    T += ' ' + ByValue(A) + ' caller[' + O.One(A[1]) + '] tmp=' + Format(Tmp.Count());
                end;
            11:
                begin
                    CopyArray(A2, A, 1);
                    T := O.Two(A2[1], A[1]);
                end;
            12:
                begin
                    A[1] := B.BuildState();
                    T := ByValue(A) + ' caller[' + O.One(A[1]) + ']';
                end;
            13:
                begin
                    A[1] := B.BuildTempType();
                    T := ByValue(A) + ' caller[' + O.One(A[1]) + ']';
                end;
        end;
    end;
}

codeunit 50122 "P Arr Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        H: Codeunit "P Arr Holder";
        B: Codeunit "P Builder";
        O: Codeunit "P Obs";

    [Test]
    procedure A01() begin Error(H.Move(1)); end;
    [Test]
    procedure A02() begin Error(H.Move(2)); end;
    [Test]
    procedure A03() begin Error(H.Move(3)); end;
    [Test]
    procedure A04() begin Error(H.Move(4)); end;
    [Test]
    procedure A05() begin Error(H.Move(5)); end;
    [Test]
    procedure A06() begin Error(H.Move(6)); end;
    [Test]
    procedure A07() begin Error(H.Move(7)); end;
    [Test]
    procedure A08() begin Error(H.Move(8)); end;
    [Test]
    procedure A09() begin Error(H.Move(9)); end;
    [Test]
    procedure A10() begin Error(H.Move(10)); end;
    [Test]
    procedure A11() begin Error(H.Move(11)); end;
    [Test]
    procedure A12() begin Error(H.Move(12)); end;
    [Test]
    procedure A13() begin Error(H.Move(13)); end;

    [Test]
    procedure A14_InTestCodeunit()
    var
        A: array[2] of Variant;
    begin
        A[1] := B.Build(3);
        Error(Take(A) + ' caller[' + O.One(A[1]) + ']');
    end;

    local procedure Take(P: array[2] of Variant): Text
    begin
        O.Ins(P[1], 11);
        exit('in[' + O.One(P[1]) + ']');
    end;
}
