codeunit 50104 "P Holder"
{
    var
        B: Codeunit "P Builder";
        O: Codeunit "P Obs";
        E: Codeunit "P Events";
        G: Variant;
        G2: Variant;

    procedure Move(M: Integer) T: Text
    var
        W: Variant;
        V: Variant;
        A: array[2] of Variant;
        Src: Interface "P Src";
        L: Codeunit "P Builder";
        Tmp: Record "P Row" temporary;
        I: Integer;
    begin
        case M of
            0: // result with parameter, global codeunit variable
                begin
                    V := B.Build(3);
                    T := O.One(V);
                    O.Ins(V, 11);
                    T += ' ins=' + O.N(V);
                end;
            1: // local into local
                begin
                    W := B.Build(3);
                    V := W;
                    T := O.Two(V, W);
                end;
            2: // global into local
                begin
                    G := B.Build(3);
                    V := G;
                    T := O.Two(V, G);
                end;
            3: // by-value Variant parameter holding a Variant
                begin
                    W := B.Build(3);
                    T := ByVal(W);
                    T += ' callerAfter=' + O.N(W);
                end;
            4: // var Variant parameter
                begin
                    W := B.Build(3);
                    T := ByVar(W);
                    T += ' callerAfter=' + O.N(W);
                end;
            5: // array element into local
                begin
                    A[1] := B.Build(3);
                    V := A[1];
                    T := O.Two(V, A[1]);
                end;
            6: // local into array element
                begin
                    W := B.Build(3);
                    A[2] := W;
                    T := O.Two(A[2], W);
                end;
            7: // local into global
                begin
                    W := B.Build(3);
                    G2 := W;
                    T := O.Two(G2, W);
                end;
            8: // result of a local procedure, no parameter
                begin
                    V := Mine();
                    T := O.One(V);
                end;
            9: // exit(Held) of another codeunit
                begin
                    B.Hold();
                    V := B.GetHeld();
                    T := O.One(V);
                    O.Ins(V, 11);
                    T += ' ins(held ' + B.HeldFacts() + ')';
                end;
            10: // interface method
                begin
                    Src := B;
                    V := Src.Build(3);
                    T := O.One(V);
                    O.Ins(V, 11);
                    T += ' ins=' + O.N(V);
                end;
            11: // result of a local codeunit variable
                begin
                    V := L.Build(3);
                    T := O.One(V);
                end;
            12: // ternary of two locals
                begin
                    W := B.Build(3);
                    A[1] := B.Build(4);
                    V := (M = 12) ? W : A[1];
                    T := O.Two(V, W);
                end;
            13: // Echo(W): exit(by-value parameter)
                begin
                    W := B.Build(3);
                    V := B.Echo(W);
                    T := O.Two(V, W);
                end;
            14: // EchoVar
                begin
                    W := B.Build(3);
                    V := B.EchoVar(W);
                    T := O.Two(V, W);
                end;
            15: // exit(local Variant), source out of scope
                begin
                    V := B.ViaLocal();
                    T := O.One(V);
                    O.Ins(V, 11);
                    T += ' ins=' + O.N(V);
                end;
            16: // a temporary record variable to a Variant parameter, copied there
                begin
                    Tmp.Id := 1;
                    Tmp.Insert();
                    Tmp.Id := 2;
                    Tmp.Insert();
                    T := ByValInsert(Tmp);
                    T += ' tmpAfter=' + Format(Tmp.Count()) + ' tmpFilters=' + Tmp.GetFilters();
                end;
            17: // exit(global temporary record) of another codeunit
                begin
                    B.SeedGlob();
                    V := B.GetGlob();
                    T := O.One(V);
                    O.Ins(V, 11);
                    T += ' ins=' + O.N(V) + ' glob=' + B.GlobCount();
                end;
            18: // event with a var temporary record parameter
                begin
                    V := B.Build(3);
                    E.OnRec(V, T);
                    T += ' after[' + O.One(V) + ']';
                end;
            19: // moved, then event: what the source sees
                begin
                    W := B.Build(3);
                    V := W;
                    E.OnRec(V, T);
                    T += ' V[' + O.One(V) + '] W[' + O.One(W) + ']';
                end;
            20: // event with a var Variant parameter
                begin
                    W := B.Build(3);
                    E.OnVar(W, T);
                    T += ' after=' + O.N(W);
                end;
            21: // state: filter group, key, order, marks
                begin
                    W := B.BuildState();
                    T := 'W[' + O.One(W) + ']';
                    V := W;
                    T += ' V[' + O.One(V) + ']';
                end;
            22: // TableType = Temporary
                begin
                    W := B.BuildTempType();
                    V := W;
                    T := O.Two(V, W);
                end;
            23: // target already holds an Integer, then another temporary record
                begin
                    I := 7;
                    V := I;
                    W := B.Build(3);
                    V := W;
                    T := O.One(V);
                    A[1] := B.Build(4);
                    V := A[1];
                    T += ' then[' + O.One(V) + '] W=' + O.N(W);
                end;
            24: // chain and source reassigned / cleared / emptied
                begin
                    W := B.Build(3);
                    V := W;
                    A[1] := V;
                    W := 5;
                    T := 'V=' + O.N(V) + ' A=' + O.N(A[1]);
                    Empty(V);
                    T += ' emptied A=' + O.N(A[1]);
                    Clear(V);
                    T += ' clrV A=' + O.N(A[1]);
                end;
            25: // self assignment
                begin
                    W := B.Build(3);
                    W := W;
                    T := O.One(W);
                end;
        end;
    end;

    local procedure Empty(P: Variant)
    var
        R: RecordRef;
    begin
        R.GetTable(P);
        R.DeleteAll();
    end;

    local procedure Mine(): Variant
    begin
        exit(B.Build(3));
    end;

    local procedure ByVal(P: Variant) T: Text
    var
        V: Variant;
    begin
        V := P;
        T := O.Two(V, P);
    end;

    local procedure ByVar(var P: Variant) T: Text
    var
        V: Variant;
    begin
        V := P;
        T := O.Two(V, P);
    end;

    local procedure ByValInsert(P: Variant) T: Text
    var
        V: Variant;
    begin
        V := P;
        T := 'V[' + O.One(V) + ']';
        O.Ins(V, 11);
        T += ' ins(V=' + O.N(V) + ',P=' + O.N(P) + ')';
    end;
}

codeunit 50105 "P Single"
{
    SingleInstance = true;

    var
        B: Codeunit "P Builder";
        O: Codeunit "P Obs";
        G: Variant;

    procedure Move(M: Integer) T: Text
    var
        W: Variant;
        V: Variant;
    begin
        case M of
            0:
                begin
                    V := B.Build(3);
                    T := O.One(V);
                end;
            1:
                begin
                    W := B.Build(3);
                    V := W;
                    T := O.Two(V, W);
                end;
            7:
                begin
                    W := B.Build(3);
                    G := W;
                    T := O.Two(G, W);
                end;
            3:
                begin
                    W := B.Build(3);
                    T := ByVal(W);
                end;
        end;
    end;

    local procedure ByVal(P: Variant) T: Text
    var
        V: Variant;
    begin
        V := P;
        T := O.Two(V, P);
    end;
}

page 50100 "P Page"
{
    var
        B: Codeunit "P Builder";
        O: Codeunit "P Obs";
        G: Variant;

    trigger OnInit()
    begin
    end;

    procedure Build(): Variant
    begin
        exit(B.Build(3));
    end;

    procedure Move(M: Integer) T: Text
    var
        W: Variant;
        V: Variant;
    begin
        case M of
            0:
                begin
                    V := B.Build(3);
                    T := O.One(V);
                end;
            1:
                begin
                    W := B.Build(3);
                    V := W;
                    T := O.Two(V, W);
                end;
            7:
                begin
                    W := B.Build(3);
                    G := W;
                    T := O.Two(G, W);
                end;
            3:
                begin
                    W := B.Build(3);
                    T := ByVal(W);
                end;
        end;
    end;

    local procedure ByVal(P: Variant) T: Text
    var
        V: Variant;
    begin
        V := P;
        T := O.Two(V, P);
    end;
}

report 50100 "P Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    var
        B: Codeunit "P Builder";
        O: Codeunit "P Obs";
        G: Variant;
        Trig: Text;

    trigger OnPreReport()
    var
        W: Variant;
        V: Variant;
    begin
        W := B.Build(3);
        V := W;
        Trig := O.Two(V, W);
        Error(Trig);
    end;

    procedure Build(): Variant
    begin
        exit(B.Build(3));
    end;

    procedure Move(M: Integer) T: Text
    var
        W: Variant;
        V: Variant;
    begin
        case M of
            0:
                begin
                    V := B.Build(3);
                    T := O.One(V);
                end;
            1:
                begin
                    W := B.Build(3);
                    V := W;
                    T := O.Two(V, W);
                end;
            7:
                begin
                    W := B.Build(3);
                    G := W;
                    T := O.Two(G, W);
                end;
            3:
                begin
                    W := B.Build(3);
                    T := ByVal(W);
                end;
        end;
    end;

    local procedure ByVal(P: Variant) T: Text
    var
        V: Variant;
    begin
        V := P;
        T := O.Two(V, P);
    end;
}

table 50102 "P Holder Tab"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnInsert()
    var
        B: Codeunit "P Builder";
        O: Codeunit "P Obs";
        W: Variant;
        V: Variant;
    begin
        W := B.Build(3);
        V := W;
        Error(O.Two(V, W));
    end;
}
