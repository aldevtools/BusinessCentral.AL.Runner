// Moves on from a by-value Variant parameter that took a record result (procedure, interface method, ternary of two).
// The callee inserts row 2 into its parameter, then moves it on. Every test ends with Error: the text is the observation.
// "a,b,c g": a = rows the new holder sees; b = rows the parameter sees after an insert through the new holder; c = rows the
// new holder sees after an insert through the parameter; g = rows of the source. One shared table: 1,2,3.
table 50104 "P Mov Row"
{
    fields { field(1; Id; Integer) { } }
    keys { key(PK; Id) { Clustered = true; } }
}

interface "P Mov Source"
{
    procedure Buffer(): Record "P Mov Row" temporary;
}

codeunit 50110 "P Mov Impl" implements "P Mov Source"
{
    var
        G: Record "P Mov Row" temporary;

    procedure Buffer(): Record "P Mov Row" temporary
    begin
        exit(G);
    end;

    procedure SetUp()
    begin
        G.DeleteAll();
        G.Id := 1;
        G.Insert();
    end;

    procedure Cnt(): Integer
    begin
        exit(G.Count());
    end;
}

codeunit 50111 "P Mov Tests"
{
    Subtype = Test;

    var
        GA: Record "P Mov Row" temporary;
        Impl: Codeunit "P Mov Impl";
        Out: Text;

    local procedure N(var V: Variant): Integer
    var
        R: RecordRef;
    begin
        R.GetTable(V);
        exit(R.Count());
    end;

    local procedure Ins(var V: Variant; Id: Integer)
    var
        R: RecordRef;
        F: FieldRef;
    begin
        R.GetTable(V);
        F := R.Field(1);
        F.Value := Id;
        R.Insert();
    end;

    local procedure Vec(var V: Variant; var W: Variant)
    var
        a: Integer;
        b: Integer;
    begin
        a := N(W);
        Ins(W, 3);
        b := N(V);
        Ins(V, 4);
        Out := StrSubstNo('%1,%2,%3', a, b, N(W));
    end;

    local procedure TakeAssign(V: Variant)
    var
        W: Variant;
    begin
        Ins(V, 2);
        W := V;
        Vec(V, W);
    end;

    // moved before anything was written: 0,1,2
    local procedure TakeAssignUntouched(V: Variant)
    var
        W: Variant;
    begin
        W := V;
        Vec(V, W);
    end;

    local procedure TakeElement(V: Variant)
    var
        A: array[2] of Variant;
    begin
        Ins(V, 2);
        A[1] := V;
        Vec(V, A[1]);
    end;

    local procedure TakeCopyArray(V: Variant)
    var
        A: array[2] of Variant;
        B: array[2] of Variant;
    begin
        Ins(V, 2);
        A[1] := V;
        CopyArray(B, A, 1);
        Vec(V, B[1]);
    end;

    local procedure Same(V: Variant): Variant
    begin
        Ins(V, 2);
        exit(V);
    end;

    local procedure Returned(W: Variant)
    var
        a: Integer;
    begin
        a := N(W);
        Ins(W, 3);
        Out := StrSubstNo('%1,%2', a, N(W));
    end;

    local procedure Fill()
    begin
        GA.DeleteAll();
        GA.Id := 1;
        GA.Insert();
        Impl.SetUp();
        Out := '';
    end;

    local procedure FA(): Record "P Mov Row" temporary
    begin
        exit(GA);
    end;

    local procedure Done()
    begin
        Error('%1 g=%2', Out, GA.Count());
    end;

    [Test]
    procedure Proc_Assign_Filled()
    begin
        Fill();
        TakeAssign(FA());
        Done();
    end;

    [Test]
    procedure Iface_Assign_Filled()
    var
        Src: Interface "P Mov Source";
    begin
        Fill();
        Src := Impl;
        TakeAssign(Src.Buffer());
        Error('%1 g=%2', Out, Impl.Cnt());
    end;

    [Test]
    procedure Tern_Assign_Filled()
    var
        Pick: Boolean;
    begin
        Fill();
        Pick := true;
        TakeAssign(Pick ? FA() : FA());
        Done();
    end;

    [Test]
    procedure Proc_Untouched_Filled()
    begin
        Fill();
        TakeAssignUntouched(FA());
        Done();
    end;

    [Test]
    procedure Proc_Element_Filled()
    begin
        Fill();
        TakeElement(FA());
        Done();
    end;

    [Test]
    procedure Proc_CopyArray_Filled()
    begin
        Fill();
        TakeCopyArray(FA());
        Done();
    end;

    [Test]
    procedure Iface_CopyArray_Filled()
    var
        Src: Interface "P Mov Source";
    begin
        Fill();
        Src := Impl;
        TakeCopyArray(Src.Buffer());
        Error('%1 g=%2', Out, Impl.Cnt());
    end;

    [Test]
    procedure Proc_Return_Filled()
    var
        W: Variant;
    begin
        Fill();
        W := Same(FA());
        Returned(W);
        Done();
    end;

    [Test]
    procedure Iface_Return_Filled()
    var
        Src: Interface "P Mov Source";
        W: Variant;
    begin
        Fill();
        Src := Impl;
        W := Same(Src.Buffer());
        Returned(W);
        Error('%1 g=%2', Out, Impl.Cnt());
    end;
}
