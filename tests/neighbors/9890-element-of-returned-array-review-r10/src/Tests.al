codeunit 50120 "RAX T Bnd 1"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure Bnd_CopyHolder_W()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; CopyArray(B, A, 1); BindSubscription(A[1]); A[1].SetVal('a'); Clear(B); Ask; Rd(A[1].GetVal()); Rd(B[1].GetVal()); A[1].SetVal('n'); Ask; Rd(B[1].GetVal());
        Want('<>/<[]>///<[n]>/n/');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50200 "RAX T Bnd 1 R"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure Bnd_Local_E()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(B[1]); B[1].SetVal('a'); Ask; Clear(B[1]); Ask; Rd(B[1].GetVal()); B[1].SetVal('n'); Ask; Rd(B[1].GetVal());
        Want('<>/<[a]>/<[]>//<[n]>/n/');
    end;

    [Test]
    procedure Bnd_SetFirst_E()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; B[1].SetVal('a'); BindSubscription(B[1]); Ask; Clear(B[1]); Ask; Rd(B[1].GetVal());
        Want('<>/<[a]>/<[]>//');
    end;

    [Test]
    procedure Bnd_Unbind_E()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(B[1]); B[1].SetVal('a'); Clear(B[1]); Rd(Format(UnbindSubscription(B[1]), 0, 9)); Ask;
        Want('<>/true/<>/');
    end;

    [Test]
    procedure Bnd_Rebind_E()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(B[1]); B[1].SetVal('a'); Clear(B[1]); Rd(Format(BindSubscription(B[1]), 0, 9)); B[1].SetVal('n'); Ask;
        Want('<>/false/<[n]>/');
    end;

    [Test]
    procedure Bnd_CopyHolder_E()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; CopyArray(B, A, 1); BindSubscription(A[1]); A[1].SetVal('a'); Clear(B[1]); Ask; Rd(A[1].GetVal()); Rd(B[1].GetVal()); A[1].SetVal('n'); Ask; Rd(B[1].GetVal());
        Want('<>/<[]>///<[n]>/n/');
    end;

    [Test]
    procedure Bnd_VarHolder_E()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; C := B[1]; BindSubscription(C); C.SetVal('a'); Clear(B[1]); Ask; Rd(C.GetVal()); Rd(B[1].GetVal()); C.SetVal('n'); Ask; Rd(B[1].GetVal());
        Want('<>/<[]>///<[n]>/n/');
    end;

    [Test]
    procedure Bnd_VarHolderB_E()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; C := B[1]; BindSubscription(B[1]); C.SetVal('a'); Clear(B[1]); Ask; Rd(C.GetVal()); Rd(B[1].GetVal()); C.SetVal('n'); Ask; Rd(Format(UnbindSubscription(C), 0, 9)); Ask;
        Want('<>/<[]>///<[n]>/true/<>/');
    end;

    [Test]
    procedure Bnd_Two_E()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(B[1]); BindSubscription(B[2]); B[1].SetVal('a'); B[2].SetVal('b'); Clear(B[1]); Ask; Rd(B[1].GetVal()); Rd(B[2].GetVal());
        Want('<>/<[][b]>//b/');
    end;

    [Test]
    procedure Bnd_Iface_E()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(C); C.SetVal('a'); IB[1] := C; IB[2] := C; IB[3] := C; Clear(IB[1]); Ask; Rd(C.GetVal());
        Want('<>/<[]>//');
    end;

    [Test]
    procedure Bnd_Variant_E()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(C); C.SetVal('a'); VB[1] := C; Clear(VB[1]); Ask; Rd(C.GetVal());
        Want('<>/<[a]>/a/');
    end;

    [Test]
    procedure Bnd_Local_W()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(B[1]); B[1].SetVal('a'); Ask; Clear(B); Ask; Rd(B[1].GetVal()); B[1].SetVal('n'); Ask; Rd(B[1].GetVal());
        Want('<>/<[a]>/<[]>//<[n]>/n/');
    end;

    [Test]
    procedure Bnd_SetFirst_W()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; B[1].SetVal('a'); BindSubscription(B[1]); Ask; Clear(B); Ask; Rd(B[1].GetVal());
        Want('<>/<[a]>/<[]>//');
    end;

    [Test]
    procedure Bnd_Unbind_W()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(B[1]); B[1].SetVal('a'); Clear(B); Rd(Format(UnbindSubscription(B[1]), 0, 9)); Ask;
        Want('<>/true/<>/');
    end;

    [Test]
    procedure Bnd_Rebind_W()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(B[1]); B[1].SetVal('a'); Clear(B); Rd(Format(BindSubscription(B[1]), 0, 9)); B[1].SetVal('n'); Ask;
        Want('<>/false/<[n]>/');
    end;

    [Test]
    procedure Bnd_VarHolder_W()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; C := B[1]; BindSubscription(C); C.SetVal('a'); Clear(B); Ask; Rd(C.GetVal()); Rd(B[1].GetVal()); C.SetVal('n'); Ask; Rd(B[1].GetVal());
        Want('<>/<[]>///<[n]>/n/');
    end;

    [Test]
    procedure Bnd_VarHolderB_W()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; C := B[1]; BindSubscription(B[1]); C.SetVal('a'); Clear(B); Ask; Rd(C.GetVal()); Rd(B[1].GetVal()); C.SetVal('n'); Ask; Rd(Format(UnbindSubscription(C), 0, 9)); Ask;
        Want('<>/<[]>///<[n]>/true/<>/');
    end;

    [Test]
    procedure Bnd_Two_W()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(B[1]); BindSubscription(B[2]); B[1].SetVal('a'); B[2].SetVal('b'); Clear(B); Ask; Rd(B[1].GetVal()); Rd(B[2].GetVal());
        Want('<>/<[][]>///');
    end;

    [Test]
    procedure Bnd_Iface_W()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(C); C.SetVal('a'); IB[1] := C; IB[2] := C; IB[3] := C; Clear(IB); Ask; Rd(C.GetVal());
        Want('<>/<[]>//');
    end;

    [Test]
    procedure Bnd_Variant_W()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(C); C.SetVal('a'); VB[1] := C; Clear(VB); Ask; Rd(C.GetVal());
        Want('<>/<[a]>/a/');
    end;

    [Test]
    procedure Bnd_Local_N()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(B[1]); B[1].SetVal('a'); Ask;  Ask; Rd(B[1].GetVal()); B[1].SetVal('n'); Ask; Rd(B[1].GetVal());
        Want('<>/<[a]>/<[a]>/a/<[n]>/n/');
    end;

    [Test]
    procedure Bnd_SetFirst_N()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; B[1].SetVal('a'); BindSubscription(B[1]); Ask;  Ask; Rd(B[1].GetVal());
        Want('<>/<[a]>/<[a]>/a/');
    end;

    [Test]
    procedure Bnd_Unbind_N()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(B[1]); B[1].SetVal('a');  Rd(Format(UnbindSubscription(B[1]), 0, 9)); Ask;
        Want('<>/true/<>/');
    end;

    [Test]
    procedure Bnd_Rebind_N()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(B[1]); B[1].SetVal('a');  Rd(Format(BindSubscription(B[1]), 0, 9)); B[1].SetVal('n'); Ask;
        Want('<>/false/<[n]>/');
    end;

    [Test]
    procedure Bnd_CopyHolder_N()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; CopyArray(B, A, 1); BindSubscription(A[1]); A[1].SetVal('a');  Ask; Rd(A[1].GetVal()); Rd(B[1].GetVal()); A[1].SetVal('n'); Ask; Rd(B[1].GetVal());
        Want('<>/<[a]>/a/a/<[n]>/n/');
    end;

    [Test]
    procedure Bnd_VarHolder_N()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; C := B[1]; BindSubscription(C); C.SetVal('a');  Ask; Rd(C.GetVal()); Rd(B[1].GetVal()); C.SetVal('n'); Ask; Rd(B[1].GetVal());
        Want('<>/<[a]>/a/a/<[n]>/n/');
    end;

    [Test]
    procedure Bnd_VarHolderB_N()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; C := B[1]; BindSubscription(B[1]); C.SetVal('a');  Ask; Rd(C.GetVal()); Rd(B[1].GetVal()); C.SetVal('n'); Ask; Rd(Format(UnbindSubscription(C), 0, 9)); Ask;
        Want('<>/<[a]>/a/a/<[n]>/true/<>/');
    end;

    [Test]
    procedure Bnd_Two_N()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(B[1]); BindSubscription(B[2]); B[1].SetVal('a'); B[2].SetVal('b');  Ask; Rd(B[1].GetVal()); Rd(B[2].GetVal());
        Want('<>/<[a][b]>/a/b/');
    end;

    [Test]
    procedure Bnd_Iface_N()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(C); C.SetVal('a'); IB[1] := C; IB[2] := C; IB[3] := C;  Ask; Rd(C.GetVal());
        Want('<>/<[a]>/a/');
    end;

    [Test]
    procedure Bnd_Variant_N()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(C); C.SetVal('a'); VB[1] := C;  Ask; Rd(C.GetVal());
        Want('<>/<[a]>/a/');
    end;

    [Test]
    procedure Bnd_Global_E()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; H.Bind(); H.SetVal('a'); H.ClearIt(1); Ask; Rd(H.GetVal()); H.SetVal('n'); Ask;
        Want('<>/<[]>//<[n]>/');
    end;

    [Test]
    procedure Bnd_Global_W()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; H.Bind(); H.SetVal('a'); H.ClearIt(2); Ask; Rd(H.GetVal()); H.SetVal('n'); Ask;
        Want('<>/<[]>//<[n]>/');
    end;

    [Test]
    procedure Bnd_Global_N()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; H.Bind(); H.SetVal('a'); H.ClearIt(0); Ask; Rd(H.GetVal()); H.SetVal('n'); Ask;
        Want('<>/<[a]>/a/<[n]>/');
    end;

    [Test]
    procedure Bnd_Scalar()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(C); C.SetVal('a'); Clear(C); Ask; Rd(C.GetVal());
        Want('<>/<>//');
    end;

    [Test]
    procedure Bnd_ScalarHeld()
    var
        B: array[3] of Codeunit "RAX Sub"; A: array[3] of Codeunit "RAX Sub"; C: Codeunit "RAX Sub"; Pub: Codeunit "RAX Pub"; IB: array[3] of Interface "RAX IBox"; H: Codeunit "RAX SubHolder"; VB: array[3] of Variant;
    begin
        S := '';
        Ask; BindSubscription(C); C.SetVal('a'); B[1] := C; Clear(C); Ask; Rd(C.GetVal()); Rd(B[1].GetVal());
        Want('<>/<[a]>//a/');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50121 "RAX T Run 1"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure Run_Elem_N()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 0, 0));
        Want('x,l,xy/xy/');
    end;

    [Test]
    procedure Run_ElemHeld_N()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 0, 1));
        Want('x,l,xy/xy/xy/');
    end;

    [Test]
    procedure Run_ViaVar_N()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 0, 2));
        Want('x,l,xy/xy/xy/');
    end;

    [Test]
    procedure Run_Iface_N()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 0, 3));
        Want('x,l,xy/');
    end;

    [Test]
    procedure Run_IfaceHeld_N()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 0, 4));
        Want('x,l,xy/xy/');
    end;

    [Test]
    procedure Run_Elem_E()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 1, 0));
        Want(',l,y/y/');
    end;

    [Test]
    procedure Run_ElemHeld_E()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 1, 1));
        Want(',l,y/y/y/');
    end;

    [Test]
    procedure Run_ViaVar_E()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 1, 2));
        Want(',l,y/y/y/');
    end;

    [Test]
    procedure Run_Iface_E()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 1, 3));
        Want(',l,y/');
    end;

    [Test]
    procedure Run_IfaceHeld_E()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 1, 4));
        Want(',l,y/y/');
    end;

    [Test]
    procedure Run_Elem_W()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 2, 0));
        Want(',l,y/y/');
    end;

    [Test]
    procedure Run_ElemHeld_W()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 2, 1));
        Want(',l,y/y/y/');
    end;

    [Test]
    procedure Run_ViaVar_W()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 2, 2));
        Want(',l,y/y/y/');
    end;

    [Test]
    procedure Run_Iface_W()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 2, 3));
        Want(',l,y/');
    end;

    [Test]
    procedure Run_IfaceHeld_W()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 2, 4));
        Want(',l,y/y/');
    end;

    [Test]
    procedure Run_Scalar()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 3, 5));
        Want('x,l,xy//');
    end;

    [Test]
    procedure Run_ScalarHeld()
    var
        H: Codeunit "RAX RunHolder";
    begin
        S := '';
        Rd(H.Start(H, 3, 6));
        Want('x,l,xy//xy/');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50122 "RAX T Row 1"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure Kinds_CopyHeld_W()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        A[1].Fill(); CopyArray(B, A, 1); Clear(B); Rd(B[1].Dump()); Rd(A[1].Dump());
        Want('0,,1,,,,0,0,{},0,,0/0,,1,,,,0,0,{},0,,0/');
    end;

    [Test]
    procedure Tmp_CopyHeld_W()
    var
        B: array[3] of Codeunit "RAX Tmp"; A: array[3] of Codeunit "RAX Tmp"; C: Codeunit "RAX Tmp"; D: Codeunit "RAX Tmp"; IB: array[3] of Interface "RAX ITmp";
    begin
        S := '';
        A[1].Fill(); CopyArray(B, A, 1); Clear(B); Rd(B[1].Dump()); Rd(A[1].Dump());
        Want('0,1,/0,1,/');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50201 "RAX T Row 1 R"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure Kinds_Alone_E()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        B[1].Fill(); Clear(B[1]); Rd(B[1].Dump()); B[1].Fill(); Rd(B[1].Dump());
        Want('0,,1,,,,0,0,{},0,,0/1,t,2tmp,rec,Name: f,box,1,1,{"j":1},1,9,1/');
    end;

    [Test]
    procedure Kinds_VarHeld_E()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        B[1].Fill(); C := B[1]; Clear(B[1]); Rd(B[1].Dump()); Rd(C.Dump()); C.Fill(); Rd(B[1].Dump());
        Want('0,,1,,,,0,0,{},0,,0/0,,1,,,,0,0,{},0,,0/1,t,2tmp,rec,Name: f,box,1,1,{"j":1},1,9,1/');
    end;

    [Test]
    procedure Kinds_CopyHeld_E()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        A[1].Fill(); CopyArray(B, A, 1); Clear(B[1]); Rd(B[1].Dump()); Rd(A[1].Dump());
        Want('0,,1,,,,0,0,{},0,,0/0,,1,,,,0,0,{},0,,0/');
    end;

    [Test]
    procedure Kinds_Iface_E()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        C.Fill(); IB[1] := C; IB[2] := D; IB[3] := D; Clear(IB[1]); Rd(C.Dump());
        Want('0,,1,,,,0,0,{},0,,0/');
    end;

    [Test]
    procedure Tmp_Alone_E()
    var
        B: array[3] of Codeunit "RAX Tmp"; A: array[3] of Codeunit "RAX Tmp"; C: Codeunit "RAX Tmp"; D: Codeunit "RAX Tmp"; IB: array[3] of Interface "RAX ITmp";
    begin
        S := '';
        B[1].Fill(); Clear(B[1]); Rd(B[1].Dump()); B[1].Fill(); Rd(B[1].Dump());
        Want('0,1,/1,2,tmp/');
    end;

    [Test]
    procedure Tmp_VarHeld_E()
    var
        B: array[3] of Codeunit "RAX Tmp"; A: array[3] of Codeunit "RAX Tmp"; C: Codeunit "RAX Tmp"; D: Codeunit "RAX Tmp"; IB: array[3] of Interface "RAX ITmp";
    begin
        S := '';
        B[1].Fill(); C := B[1]; Clear(B[1]); Rd(B[1].Dump()); Rd(C.Dump()); C.Fill(); Rd(B[1].Dump());
        Want('0,1,/0,1,/1,2,tmp/');
    end;

    [Test]
    procedure Tmp_CopyHeld_E()
    var
        B: array[3] of Codeunit "RAX Tmp"; A: array[3] of Codeunit "RAX Tmp"; C: Codeunit "RAX Tmp"; D: Codeunit "RAX Tmp"; IB: array[3] of Interface "RAX ITmp";
    begin
        S := '';
        A[1].Fill(); CopyArray(B, A, 1); Clear(B[1]); Rd(B[1].Dump()); Rd(A[1].Dump());
        Want('0,1,/0,1,/');
    end;

    [Test]
    procedure Tmp_Iface_E()
    var
        B: array[3] of Codeunit "RAX Tmp"; A: array[3] of Codeunit "RAX Tmp"; C: Codeunit "RAX Tmp"; D: Codeunit "RAX Tmp"; IB: array[3] of Interface "RAX ITmp";
    begin
        S := '';
        C.Fill(); IB[1] := C; IB[2] := D; IB[3] := D; Clear(IB[1]); Rd(C.Dump());
        Want('0,1,/');
    end;

    [Test]
    procedure Kinds_Bound_E()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        BindSubscription(B[1]); B[1].Fill(); Clear(B[1]); Rd(B[1].Dump());
        Want('0,,1,,,,0,0,{},0,,0/');
    end;

    [Test]
    procedure Kinds_Alone_W()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        B[1].Fill(); Clear(B); Rd(B[1].Dump()); B[1].Fill(); Rd(B[1].Dump());
        Want('0,,1,,,,0,0,{},0,,0/1,t,2tmp,rec,Name: f,box,1,1,{"j":1},1,9,1/');
    end;

    [Test]
    procedure Kinds_VarHeld_W()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        B[1].Fill(); C := B[1]; Clear(B); Rd(B[1].Dump()); Rd(C.Dump()); C.Fill(); Rd(B[1].Dump());
        Want('0,,1,,,,0,0,{},0,,0/0,,1,,,,0,0,{},0,,0/1,t,2tmp,rec,Name: f,box,1,1,{"j":1},1,9,1/');
    end;

    [Test]
    procedure Kinds_Iface_W()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        C.Fill(); IB[1] := C; IB[2] := D; IB[3] := D; Clear(IB); Rd(C.Dump());
        Want('0,,1,,,,0,0,{},0,,0/');
    end;

    [Test]
    procedure Tmp_Alone_W()
    var
        B: array[3] of Codeunit "RAX Tmp"; A: array[3] of Codeunit "RAX Tmp"; C: Codeunit "RAX Tmp"; D: Codeunit "RAX Tmp"; IB: array[3] of Interface "RAX ITmp";
    begin
        S := '';
        B[1].Fill(); Clear(B); Rd(B[1].Dump()); B[1].Fill(); Rd(B[1].Dump());
        Want('0,1,/1,2,tmp/');
    end;

    [Test]
    procedure Tmp_VarHeld_W()
    var
        B: array[3] of Codeunit "RAX Tmp"; A: array[3] of Codeunit "RAX Tmp"; C: Codeunit "RAX Tmp"; D: Codeunit "RAX Tmp"; IB: array[3] of Interface "RAX ITmp";
    begin
        S := '';
        B[1].Fill(); C := B[1]; Clear(B); Rd(B[1].Dump()); Rd(C.Dump()); C.Fill(); Rd(B[1].Dump());
        Want('0,1,/0,1,/1,2,tmp/');
    end;

    [Test]
    procedure Tmp_Iface_W()
    var
        B: array[3] of Codeunit "RAX Tmp"; A: array[3] of Codeunit "RAX Tmp"; C: Codeunit "RAX Tmp"; D: Codeunit "RAX Tmp"; IB: array[3] of Interface "RAX ITmp";
    begin
        S := '';
        C.Fill(); IB[1] := C; IB[2] := D; IB[3] := D; Clear(IB); Rd(C.Dump());
        Want('0,1,/');
    end;

    [Test]
    procedure Kinds_Bound_W()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        BindSubscription(B[1]); B[1].Fill(); Clear(B); Rd(B[1].Dump());
        Want('0,,1,,,,0,0,{},0,,0/');
    end;

    [Test]
    procedure Kinds_Alone_N()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        B[1].Fill();  Rd(B[1].Dump()); B[1].Fill(); Rd(B[1].Dump());
        Want('1,t,1tmp,rec,Name: f,box,1,1,{"j":1},1,9,1/2,tt,2tmp,rec,Name: f,box,2,1,{"j":1},2,9,2/');
    end;

    [Test]
    procedure Kinds_VarHeld_N()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        B[1].Fill(); C := B[1];  Rd(B[1].Dump()); Rd(C.Dump()); C.Fill(); Rd(B[1].Dump());
        Want('1,t,1tmp,rec,Name: f,box,1,1,{"j":1},1,9,1/1,t,1tmp,rec,Name: f,box,1,1,{"j":1},1,9,1/2,tt,2tmp,rec,Name: f,box,2,1,{"j":1},2,9,2/');
    end;

    [Test]
    procedure Kinds_CopyHeld_N()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        A[1].Fill(); CopyArray(B, A, 1);  Rd(B[1].Dump()); Rd(A[1].Dump());
        Want('1,t,1tmp,rec,Name: f,box,1,1,{"j":1},1,9,1/1,t,1tmp,rec,Name: f,box,1,1,{"j":1},1,9,1/');
    end;

    [Test]
    procedure Kinds_Iface_N()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        C.Fill(); IB[1] := C; IB[2] := D; IB[3] := D;  Rd(C.Dump());
        Want('1,t,1tmp,rec,Name: f,box,1,1,{"j":1},1,9,1/');
    end;

    [Test]
    procedure Tmp_Alone_N()
    var
        B: array[3] of Codeunit "RAX Tmp"; A: array[3] of Codeunit "RAX Tmp"; C: Codeunit "RAX Tmp"; D: Codeunit "RAX Tmp"; IB: array[3] of Interface "RAX ITmp";
    begin
        S := '';
        B[1].Fill();  Rd(B[1].Dump()); B[1].Fill(); Rd(B[1].Dump());
        Want('1,1,tmp/2,2,tmp/');
    end;

    [Test]
    procedure Tmp_VarHeld_N()
    var
        B: array[3] of Codeunit "RAX Tmp"; A: array[3] of Codeunit "RAX Tmp"; C: Codeunit "RAX Tmp"; D: Codeunit "RAX Tmp"; IB: array[3] of Interface "RAX ITmp";
    begin
        S := '';
        B[1].Fill(); C := B[1];  Rd(B[1].Dump()); Rd(C.Dump()); C.Fill(); Rd(B[1].Dump());
        Want('1,1,tmp/1,1,tmp/2,2,tmp/');
    end;

    [Test]
    procedure Tmp_CopyHeld_N()
    var
        B: array[3] of Codeunit "RAX Tmp"; A: array[3] of Codeunit "RAX Tmp"; C: Codeunit "RAX Tmp"; D: Codeunit "RAX Tmp"; IB: array[3] of Interface "RAX ITmp";
    begin
        S := '';
        A[1].Fill(); CopyArray(B, A, 1);  Rd(B[1].Dump()); Rd(A[1].Dump());
        Want('1,1,tmp/1,1,tmp/');
    end;

    [Test]
    procedure Tmp_Iface_N()
    var
        B: array[3] of Codeunit "RAX Tmp"; A: array[3] of Codeunit "RAX Tmp"; C: Codeunit "RAX Tmp"; D: Codeunit "RAX Tmp"; IB: array[3] of Interface "RAX ITmp";
    begin
        S := '';
        C.Fill(); IB[1] := C; IB[2] := D; IB[3] := D;  Rd(C.Dump());
        Want('1,1,tmp/');
    end;

    [Test]
    procedure Kinds_Bound_N()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        BindSubscription(B[1]); B[1].Fill();  Rd(B[1].Dump());
        Want('1,t,1tmp,rec,Name: f,box,1,1,{"j":1},1,9,1/');
    end;

    [Test]
    procedure Kinds_Scalar()
    var
        B: array[3] of Codeunit "RAX Kinds"; A: array[3] of Codeunit "RAX Kinds"; C: Codeunit "RAX Kinds"; D: Codeunit "RAX Kinds"; IB: array[3] of Interface "RAX IKinds";
    begin
        S := '';
        C.Fill(); D := C; Clear(C); Rd(C.Dump()); Rd(D.Dump());
        Want('0,,0,,,,0,0,{},0,,0/1,t,1tmp,rec,Name: f,box,1,1,{"j":1},1,9,1/');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50123 "RAX T Json 1"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure JObj_Echo2_ReadFrom()
    var
        G: array[2, 2] of JsonObject; O: array[2] of JsonObject; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add('a', 1); P.EchoObj2(G)[1, 1].ReadFrom('{"x":1}'); G[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1}/');
    end;

    [Test]
    procedure JObj_Row_ReadFrom()
    var
        G: array[2, 2] of JsonObject; O: array[2] of JsonObject; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add('a', 1); P.EchoObj1(G[1])[1].ReadFrom('{"x":1}'); G[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1}/');
    end;

    [Test]
    procedure JObj_Echo1_ReadFrom()
    var
        G: array[2, 2] of JsonObject; O: array[2] of JsonObject; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        O[1].Add('a', 1); P.EchoObj1(O)[1].ReadFrom('{"x":1}'); O[1].WriteTo(T); Rd(T);
        Want('{"a":1}/');
    end;

    [Test]
    procedure JObj_Var2_ReadFrom()
    var
        G: array[2, 2] of JsonObject; O: array[2] of JsonObject; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add('a', 1); P.EchoVarObj2(G)[1, 1].ReadFrom('{"x":1}'); G[1, 1].WriteTo(T); Rd(T);
        Want('{"x":1}/');
    end;

    [Test]
    procedure JObj_Echo2_Change()
    var
        G: array[2, 2] of JsonObject; O: array[2] of JsonObject; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add('a', 1); P.EchoObj2(G)[1, 1].Add('k', 2); G[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1,"k":2}/');
    end;

    [Test]
    procedure JObj_Row_Change()
    var
        G: array[2, 2] of JsonObject; O: array[2] of JsonObject; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add('a', 1); P.EchoObj1(G[1])[1].Add('k', 2); G[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1,"k":2}/');
    end;

    [Test]
    procedure JObj_Echo1_Change()
    var
        G: array[2, 2] of JsonObject; O: array[2] of JsonObject; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        O[1].Add('a', 1); P.EchoObj1(O)[1].Add('k', 2); O[1].WriteTo(T); Rd(T);
        Want('{"a":1,"k":2}/');
    end;

    [Test]
    procedure JObj_Var2_Change()
    var
        G: array[2, 2] of JsonObject; O: array[2] of JsonObject; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add('a', 1); P.EchoVarObj2(G)[1, 1].Add('k', 2); G[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1,"k":2}/');
    end;

    [Test]
    procedure JObj_Clear2()
    var
        G: array[2, 2] of JsonObject; O: array[2] of JsonObject; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add('a', 1); Clear(G[1, 1]); G[1, 1].WriteTo(T); Rd(T); P.EchoVarObj2(G)[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1}/{"a":1}/');
    end;

    [Test]
    procedure JArr_Echo2_ReadFrom()
    var
        G: array[2, 2] of JsonArray; O: array[2] of JsonArray; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add(5); P.EchoArr2(G)[1, 1].ReadFrom('[1]'); G[1, 1].WriteTo(T); Rd(T);
        Want('[5]/');
    end;

    [Test]
    procedure JArr_Row_ReadFrom()
    var
        G: array[2, 2] of JsonArray; O: array[2] of JsonArray; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add(5); P.EchoArr1(G[1])[1].ReadFrom('[1]'); G[1, 1].WriteTo(T); Rd(T);
        Want('[5]/');
    end;

    [Test]
    procedure JArr_Echo1_ReadFrom()
    var
        G: array[2, 2] of JsonArray; O: array[2] of JsonArray; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        O[1].Add(5); P.EchoArr1(O)[1].ReadFrom('[1]'); O[1].WriteTo(T); Rd(T);
        Want('[5]/');
    end;

    [Test]
    procedure JArr_Var2_ReadFrom()
    var
        G: array[2, 2] of JsonArray; O: array[2] of JsonArray; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add(5); P.EchoVarArr2(G)[1, 1].ReadFrom('[1]'); G[1, 1].WriteTo(T); Rd(T);
        Want('[1]/');
    end;

    [Test]
    procedure JArr_Echo2_Change()
    var
        G: array[2, 2] of JsonArray; O: array[2] of JsonArray; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add(5); P.EchoArr2(G)[1, 1].Add(7); G[1, 1].WriteTo(T); Rd(T);
        Want('[5,7]/');
    end;

    [Test]
    procedure JArr_Row_Change()
    var
        G: array[2, 2] of JsonArray; O: array[2] of JsonArray; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add(5); P.EchoArr1(G[1])[1].Add(7); G[1, 1].WriteTo(T); Rd(T);
        Want('[5,7]/');
    end;

    [Test]
    procedure JArr_Echo1_Change()
    var
        G: array[2, 2] of JsonArray; O: array[2] of JsonArray; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        O[1].Add(5); P.EchoArr1(O)[1].Add(7); O[1].WriteTo(T); Rd(T);
        Want('[5,7]/');
    end;

    [Test]
    procedure JArr_Var2_Change()
    var
        G: array[2, 2] of JsonArray; O: array[2] of JsonArray; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add(5); P.EchoVarArr2(G)[1, 1].Add(7); G[1, 1].WriteTo(T); Rd(T);
        Want('[5,7]/');
    end;

    [Test]
    procedure JArr_Clear2()
    var
        G: array[2, 2] of JsonArray; O: array[2] of JsonArray; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add(5); Clear(G[1, 1]); G[1, 1].WriteTo(T); Rd(T); P.EchoVarArr2(G)[1, 1].WriteTo(T); Rd(T);
        Want('[5]/[5]/');
    end;

    [Test]
    procedure JArr_ClearW2()
    var
        G: array[2, 2] of JsonArray; O: array[2] of JsonArray; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add(5); Clear(G); G[1, 1].WriteTo(T); Rd(T);
        Want('[5]/');
    end;

    [Test]
    procedure JVal_Echo2_ReadFrom()
    var
        G: array[2, 2] of JsonValue; O: array[2] of JsonValue; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].SetValue(5); P.EchoVal2(G)[1, 1].ReadFrom('8'); G[1, 1].WriteTo(T); Rd(T);
        Want('5/');
    end;

    [Test]
    procedure JVal_Row_ReadFrom()
    var
        G: array[2, 2] of JsonValue; O: array[2] of JsonValue; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].SetValue(5); P.EchoVal1(G[1])[1].ReadFrom('8'); G[1, 1].WriteTo(T); Rd(T);
        Want('5/');
    end;

    [Test]
    procedure JVal_Echo1_ReadFrom()
    var
        G: array[2, 2] of JsonValue; O: array[2] of JsonValue; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        O[1].SetValue(5); P.EchoVal1(O)[1].ReadFrom('8'); O[1].WriteTo(T); Rd(T);
        Want('5/');
    end;

    [Test]
    procedure JVal_Var2_ReadFrom()
    var
        G: array[2, 2] of JsonValue; O: array[2] of JsonValue; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].SetValue(5); P.EchoVarVal2(G)[1, 1].ReadFrom('8'); G[1, 1].WriteTo(T); Rd(T);
        Want('8/');
    end;

    [Test]
    procedure JVal_Echo2_Change()
    var
        G: array[2, 2] of JsonValue; O: array[2] of JsonValue; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].SetValue(5); P.EchoVal2(G)[1, 1].SetValue(9); G[1, 1].WriteTo(T); Rd(T);
        Want('5/');
    end;

    [Test]
    procedure JVal_Row_Change()
    var
        G: array[2, 2] of JsonValue; O: array[2] of JsonValue; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].SetValue(5); P.EchoVal1(G[1])[1].SetValue(9); G[1, 1].WriteTo(T); Rd(T);
        Want('5/');
    end;

    [Test]
    procedure JVal_Echo1_Change()
    var
        G: array[2, 2] of JsonValue; O: array[2] of JsonValue; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        O[1].SetValue(5); P.EchoVal1(O)[1].SetValue(9); O[1].WriteTo(T); Rd(T);
        Want('5/');
    end;

    [Test]
    procedure JVal_Var2_Change()
    var
        G: array[2, 2] of JsonValue; O: array[2] of JsonValue; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].SetValue(5); P.EchoVarVal2(G)[1, 1].SetValue(9); G[1, 1].WriteTo(T); Rd(T);
        Want('9/');
    end;

    [Test]
    procedure JVal_Clear2()
    var
        G: array[2, 2] of JsonValue; O: array[2] of JsonValue; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].SetValue(5); Clear(G[1, 1]); G[1, 1].WriteTo(T); Rd(T); P.EchoVarVal2(G)[1, 1].WriteTo(T); Rd(T);
        Want('5/5/');
    end;

    [Test]
    procedure JVal_ClearW2()
    var
        G: array[2, 2] of JsonValue; O: array[2] of JsonValue; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].SetValue(5); Clear(G); G[1, 1].WriteTo(T); Rd(T);
        Want('5/');
    end;

    [Test]
    procedure JTok_Echo2_ReadFrom()
    var
        G: array[2, 2] of JsonToken; O: array[2] of JsonToken; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].ReadFrom('{"a":1}'); P.EchoTok2(G)[1, 1].ReadFrom('{"x":1}'); G[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1}/');
    end;

    [Test]
    procedure JTok_Row_ReadFrom()
    var
        G: array[2, 2] of JsonToken; O: array[2] of JsonToken; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].ReadFrom('{"a":1}'); P.EchoTok1(G[1])[1].ReadFrom('{"x":1}'); G[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1}/');
    end;

    [Test]
    procedure JTok_Echo1_ReadFrom()
    var
        G: array[2, 2] of JsonToken; O: array[2] of JsonToken; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        O[1].ReadFrom('{"a":1}'); P.EchoTok1(O)[1].ReadFrom('{"x":1}'); O[1].WriteTo(T); Rd(T);
        Want('{"a":1}/');
    end;

    [Test]
    procedure JTok_Var2_ReadFrom()
    var
        G: array[2, 2] of JsonToken; O: array[2] of JsonToken; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].ReadFrom('{"a":1}'); P.EchoVarTok2(G)[1, 1].ReadFrom('{"x":1}'); G[1, 1].WriteTo(T); Rd(T);
        Want('{"x":1}/');
    end;

    [Test]
    procedure JTok_Echo2_Change()
    var
        G: array[2, 2] of JsonToken; O: array[2] of JsonToken; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].ReadFrom('{"a":1}'); P.EchoTok2(G)[1, 1].AsObject().Add('k', 2); G[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1,"k":2}/');
    end;

    [Test]
    procedure JTok_Row_Change()
    var
        G: array[2, 2] of JsonToken; O: array[2] of JsonToken; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].ReadFrom('{"a":1}'); P.EchoTok1(G[1])[1].AsObject().Add('k', 2); G[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1,"k":2}/');
    end;

    [Test]
    procedure JTok_Echo1_Change()
    var
        G: array[2, 2] of JsonToken; O: array[2] of JsonToken; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        O[1].ReadFrom('{"a":1}'); P.EchoTok1(O)[1].AsObject().Add('k', 2); O[1].WriteTo(T); Rd(T);
        Want('{"a":1,"k":2}/');
    end;

    [Test]
    procedure JTok_Var2_Change()
    var
        G: array[2, 2] of JsonToken; O: array[2] of JsonToken; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].ReadFrom('{"a":1}'); P.EchoVarTok2(G)[1, 1].AsObject().Add('k', 2); G[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1,"k":2}/');
    end;

    [Test]
    procedure JTok_Clear2()
    var
        G: array[2, 2] of JsonToken; O: array[2] of JsonToken; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].ReadFrom('{"a":1}'); Clear(G[1, 1]); G[1, 1].WriteTo(T); Rd(T); P.EchoVarTok2(G)[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1}/{"a":1}/');
    end;

    [Test]
    procedure JTok_ClearW2()
    var
        G: array[2, 2] of JsonToken; O: array[2] of JsonToken; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].ReadFrom('{"a":1}'); Clear(G); G[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1}/');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50202 "RAX T Json 1 R"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure JObj_Bv2_ReadFrom()
    var
        G: array[2, 2] of JsonObject; O: array[2] of JsonObject; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add('a', 1); Rd(P.BvObj2(G, 1)); G[1, 1].WriteTo(T); Rd(T);
        Want('{"x":1}/{"a":1}/');
    end;

    [Test]
    procedure JObj_Bv2_Change()
    var
        G: array[2, 2] of JsonObject; O: array[2] of JsonObject; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add('a', 1); Rd(P.BvObj2(G, 2)); G[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1,"k":2}/{"a":1,"k":2}/');
    end;

    [Test]
    procedure JObj_ClearW2()
    var
        G: array[2, 2] of JsonObject; O: array[2] of JsonObject; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add('a', 1); Clear(G); G[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1}/');
    end;

    [Test]
    procedure JArr_Bv2_ReadFrom()
    var
        G: array[2, 2] of JsonArray; O: array[2] of JsonArray; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add(5); Rd(P.BvArr2(G, 1)); G[1, 1].WriteTo(T); Rd(T);
        Want('[1]/[5]/');
    end;

    [Test]
    procedure JArr_Bv2_Change()
    var
        G: array[2, 2] of JsonArray; O: array[2] of JsonArray; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].Add(5); Rd(P.BvArr2(G, 2)); G[1, 1].WriteTo(T); Rd(T);
        Want('[5,7]/[5,7]/');
    end;

    [Test]
    procedure JVal_Bv2_ReadFrom()
    var
        G: array[2, 2] of JsonValue; O: array[2] of JsonValue; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].SetValue(5); Rd(P.BvVal2(G, 1)); G[1, 1].WriteTo(T); Rd(T);
        Want('8/5/');
    end;

    [Test]
    procedure JVal_Bv2_Change()
    var
        G: array[2, 2] of JsonValue; O: array[2] of JsonValue; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].SetValue(5); Rd(P.BvVal2(G, 2)); G[1, 1].WriteTo(T); Rd(T);
        Want('9/5/');
    end;

    [Test]
    procedure JTok_Bv2_ReadFrom()
    var
        G: array[2, 2] of JsonToken; O: array[2] of JsonToken; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].ReadFrom('{"a":1}'); Rd(P.BvTok2(G, 1)); G[1, 1].WriteTo(T); Rd(T);
        Want('{"x":1}/{"a":1}/');
    end;

    [Test]
    procedure JTok_Bv2_Change()
    var
        G: array[2, 2] of JsonToken; O: array[2] of JsonToken; P: Codeunit "RAX Json"; T: Text;
    begin
        S := '';
        G[1, 1].ReadFrom('{"a":1}'); Rd(P.BvTok2(G, 2)); G[1, 1].WriteTo(T); Rd(T);
        Want('{"a":1,"k":2}/{"a":1,"k":2}/');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50124 "RAX T Src 1"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure SRec_LocH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         Rd(P.LocHRec()[2].Name);
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SRec_GlobH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         Rd(P.GlobHRec()[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_VarH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
        H.Seed(); Rd(P.VarHRec(H)[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_BvH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
        H.Seed(); Rd(P.BvHRec(H)[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_LocHeld_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         Rd(P.LocHeldRec()[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_Nest_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         Rd(P.NestRec()[2].Name);
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SRec_NestNamed_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         Rd(P.NestNamedRec()[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_GridGlob_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         Rd(P.GridGlobRec()[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_GridLoc_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         Rd(P.GridLocRec()[2].Name);
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SRec_GridNamed_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         Rd(P.GridNamedRec()[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_GridInt_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         Rd(P.GridIntRec()[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_Direct_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
        H.Seed(); H.RowRec(Grid[1]); Rd(P.EchoVarRec(Grid[1])[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_LocH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         Rd(P.LocHTmp()[2].Name);
        Want('(an element that is gone)');
    end;

    [Test]
    procedure STmp_GlobH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         Rd(P.GlobHTmp()[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_VarH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
        H.Seed(); Rd(P.VarHTmp(H)[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_BvH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
        H.Seed(); Rd(P.BvHTmp(H)[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_LocHeld_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         Rd(P.LocHeldTmp()[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_Nest_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         Rd(P.NestTmp()[2].Name);
        Want('(an element that is gone)');
    end;

    [Test]
    procedure STmp_NestNamed_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         Rd(P.NestNamedTmp()[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_GridGlob_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         Rd(P.GridGlobTmp()[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_GridLoc_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         Rd(P.GridLocTmp()[2].Name);
        Want('(an element that is gone)');
    end;

    [Test]
    procedure STmp_GridNamed_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         Rd(P.GridNamedTmp()[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_GridInt_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         Rd(P.GridIntTmp()[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_Direct_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
        H.Seed(); H.RowTmp(Grid[1]); Rd(P.EchoVarTmp(Grid[1])[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SCu_LocH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         Rd(P.LocHCu()[2].GetVal());
        Want('(an element that is gone)');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50203 "RAX T Src 1 R"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure SRec_LocH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         CopyArray(L, P.LocHRec(), 1); Rd(L[2].Name);
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SRec_GlobH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         CopyArray(L, P.GlobHRec(), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_VarH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
        H.Seed(); CopyArray(L, P.VarHRec(H), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_BvH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
        H.Seed(); CopyArray(L, P.BvHRec(H), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_LocHeld_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         CopyArray(L, P.LocHeldRec(), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_Nest_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         CopyArray(L, P.NestRec(), 1); Rd(L[2].Name);
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SRec_NestNamed_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         CopyArray(L, P.NestNamedRec(), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_GridGlob_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         CopyArray(L, P.GridGlobRec(), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_GridLoc_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         CopyArray(L, P.GridLocRec(), 1); Rd(L[2].Name);
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SRec_GridNamed_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         CopyArray(L, P.GridNamedRec(), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_GridInt_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
         CopyArray(L, P.GridIntRec(), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SRec_Direct_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec"; L: array[3] of Record "RAX Rec"; One: array[3] of Record "RAX Rec";
    begin
        S := '';
        H.Seed(); H.RowRec(Grid[1]); CopyArray(L, P.EchoVarRec(Grid[1]), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_LocH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         CopyArray(L, P.LocHTmp(), 1); Rd(L[2].Name);
        Want('(an element that is gone)');
    end;

    [Test]
    procedure STmp_GlobH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         CopyArray(L, P.GlobHTmp(), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_VarH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
        H.Seed(); CopyArray(L, P.VarHTmp(H), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_BvH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
        H.Seed(); CopyArray(L, P.BvHTmp(H), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_LocHeld_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         CopyArray(L, P.LocHeldTmp(), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_Nest_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         CopyArray(L, P.NestTmp(), 1); Rd(L[2].Name);
        Want('(an element that is gone)');
    end;

    [Test]
    procedure STmp_NestNamed_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         CopyArray(L, P.NestNamedTmp(), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_GridGlob_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         CopyArray(L, P.GridGlobTmp(), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_GridLoc_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         CopyArray(L, P.GridLocTmp(), 1); Rd(L[2].Name);
        Want('(an element that is gone)');
    end;

    [Test]
    procedure STmp_GridNamed_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         CopyArray(L, P.GridNamedTmp(), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_GridInt_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
         CopyArray(L, P.GridIntTmp(), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure STmp_Direct_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Record "RAX Rec" temporary; L: array[3] of Record "RAX Rec" temporary; One: array[3] of Record "RAX Rec" temporary;
    begin
        S := '';
        H.Seed(); H.RowTmp(Grid[1]); CopyArray(L, P.EchoVarTmp(Grid[1]), 1); Rd(L[2].Name);
        Want('v2/');
    end;

    [Test]
    procedure SCu_LocH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         CopyArray(L, P.LocHCu(), 1); Rd(L[2].GetVal());
        Want('(an element that is gone)');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50125 "RAX T Src 2"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure SCu_GlobH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         Rd(P.GlobHCu()[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_VarH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
        H.Seed(); Rd(P.VarHCu(H)[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_BvH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
        H.Seed(); Rd(P.BvHCu(H)[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_LocHeld_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         Rd(P.LocHeldCu()[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_Nest_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         Rd(P.NestCu()[2].GetVal());
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SCu_NestNamed_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         Rd(P.NestNamedCu()[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_GridGlob_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         Rd(P.GridGlobCu()[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_GridLoc_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         Rd(P.GridLocCu()[2].GetVal());
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SCu_GridNamed_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         Rd(P.GridNamedCu()[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_GridInt_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         Rd(P.GridIntCu()[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_Direct_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
        H.Seed(); H.RowCu(Grid[1]); Rd(P.EchoVarCu(Grid[1])[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SVar_LocH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(Format(P.LocHVar()[2]));
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SVar_GlobH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(Format(P.GlobHVar()[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_VarH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
        H.Seed(); Rd(Format(P.VarHVar(H)[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_BvH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
        H.Seed(); Rd(Format(P.BvHVar(H)[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_LocHeld_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(Format(P.LocHeldVar()[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_Nest_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(Format(P.NestVar()[2]));
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SVar_NestNamed_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(Format(P.NestNamedVar()[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_GridGlob_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(Format(P.GridGlobVar()[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_GridLoc_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(Format(P.GridLocVar()[2]));
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SVar_GridNamed_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(Format(P.GridNamedVar()[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_GridInt_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(Format(P.GridIntVar()[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_Direct_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
        H.Seed(); H.RowVar(Grid[1]); Rd(Format(P.EchoVarVar(Grid[1])[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_LocH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(NameOf(P.LocHVRec()[2]));
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SVRec_GlobH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(NameOf(P.GlobHVRec()[2]));
        Want('v2/');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50204 "RAX T Src 2 R"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure SCu_GlobH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         CopyArray(L, P.GlobHCu(), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_VarH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
        H.Seed(); CopyArray(L, P.VarHCu(H), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_BvH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
        H.Seed(); CopyArray(L, P.BvHCu(H), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_LocHeld_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         CopyArray(L, P.LocHeldCu(), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_Nest_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         CopyArray(L, P.NestCu(), 1); Rd(L[2].GetVal());
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SCu_NestNamed_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         CopyArray(L, P.NestNamedCu(), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_GridGlob_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         CopyArray(L, P.GridGlobCu(), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_GridLoc_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         CopyArray(L, P.GridLocCu(), 1); Rd(L[2].GetVal());
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SCu_GridNamed_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         CopyArray(L, P.GridNamedCu(), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_GridInt_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
         CopyArray(L, P.GridIntCu(), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SCu_Direct_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Codeunit "RAX Box"; L: array[3] of Codeunit "RAX Box"; One: array[3] of Codeunit "RAX Box";
    begin
        S := '';
        H.Seed(); H.RowCu(Grid[1]); CopyArray(L, P.EchoVarCu(Grid[1]), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SVar_LocH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.LocHVar(), 1); Rd(Format(L[2]));
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SVar_GlobH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.GlobHVar(), 1); Rd(Format(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_VarH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
        H.Seed(); CopyArray(L, P.VarHVar(H), 1); Rd(Format(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_BvH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
        H.Seed(); CopyArray(L, P.BvHVar(H), 1); Rd(Format(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_LocHeld_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.LocHeldVar(), 1); Rd(Format(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_Nest_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.NestVar(), 1); Rd(Format(L[2]));
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SVar_NestNamed_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.NestNamedVar(), 1); Rd(Format(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_GridGlob_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.GridGlobVar(), 1); Rd(Format(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_GridLoc_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.GridLocVar(), 1); Rd(Format(L[2]));
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SVar_GridNamed_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.GridNamedVar(), 1); Rd(Format(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_GridInt_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.GridIntVar(), 1); Rd(Format(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVar_Direct_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
        H.Seed(); H.RowVar(Grid[1]); CopyArray(L, P.EchoVarVar(Grid[1]), 1); Rd(Format(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_LocH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.LocHVRec(), 1); Rd(NameOf(L[2]));
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SVRec_GlobH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.GlobHVRec(), 1); Rd(NameOf(L[2]));
        Want('v2/');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50126 "RAX T Src 3"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure SVRec_VarH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
        H.Seed(); Rd(NameOf(P.VarHVRec(H)[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_BvH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
        H.Seed(); Rd(NameOf(P.BvHVRec(H)[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_LocHeld_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(NameOf(P.LocHeldVRec()[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_Nest_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(NameOf(P.NestVRec()[2]));
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SVRec_NestNamed_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(NameOf(P.NestNamedVRec()[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_GridGlob_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(NameOf(P.GridGlobVRec()[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_GridLoc_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(NameOf(P.GridLocVRec()[2]));
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SVRec_GridNamed_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(NameOf(P.GridNamedVRec()[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_GridInt_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         Rd(NameOf(P.GridIntVRec()[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_Direct_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
        H.Seed(); H.RowVRec(Grid[1]); Rd(NameOf(P.EchoVarVRec(Grid[1])[2]));
        Want('v2/');
    end;

    [Test]
    procedure SItf_LocH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         Rd(P.LocHItf()[2].GetVal());
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SItf_GlobH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         Rd(P.GlobHItf()[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_VarH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
        H.Seed(); Rd(P.VarHItf(H)[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_BvH_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
        H.Seed(); Rd(P.BvHItf(H)[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_LocHeld_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         Rd(P.LocHeldItf()[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_Nest_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         Rd(P.NestItf()[2].GetVal());
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SItf_NestNamed_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         Rd(P.NestNamedItf()[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_GridGlob_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         Rd(P.GridGlobItf()[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_GridLoc_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         Rd(P.GridLocItf()[2].GetVal());
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SItf_GridNamed_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         Rd(P.GridNamedItf()[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_GridInt_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         Rd(P.GridIntItf()[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_Direct_Idx()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
        H.Seed(); H.RowItf(Grid[1]); Rd(P.EchoVarItf(Grid[1])[2].GetVal());
        Want('v2/');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50205 "RAX T Src 3 R"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure SVRec_VarH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
        H.Seed(); CopyArray(L, P.VarHVRec(H), 1); Rd(NameOf(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_BvH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
        H.Seed(); CopyArray(L, P.BvHVRec(H), 1); Rd(NameOf(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_LocHeld_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.LocHeldVRec(), 1); Rd(NameOf(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_Nest_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.NestVRec(), 1); Rd(NameOf(L[2]));
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SVRec_NestNamed_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.NestNamedVRec(), 1); Rd(NameOf(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_GridGlob_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.GridGlobVRec(), 1); Rd(NameOf(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_GridLoc_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.GridLocVRec(), 1); Rd(NameOf(L[2]));
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SVRec_GridNamed_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.GridNamedVRec(), 1); Rd(NameOf(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_GridInt_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
         CopyArray(L, P.GridIntVRec(), 1); Rd(NameOf(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SVRec_Direct_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Variant; L: array[3] of Variant; One: array[3] of Variant;
    begin
        S := '';
        H.Seed(); H.RowVRec(Grid[1]); CopyArray(L, P.EchoVarVRec(Grid[1]), 1); Rd(NameOf(L[2]));
        Want('v2/');
    end;

    [Test]
    procedure SItf_LocH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         CopyArray(L, P.LocHItf(), 1); Rd(L[2].GetVal());
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SItf_GlobH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         CopyArray(L, P.GlobHItf(), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_VarH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
        H.Seed(); CopyArray(L, P.VarHItf(H), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_BvH_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
        H.Seed(); CopyArray(L, P.BvHItf(H), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_LocHeld_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         CopyArray(L, P.LocHeldItf(), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_Nest_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         CopyArray(L, P.NestItf(), 1); Rd(L[2].GetVal());
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SItf_NestNamed_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         CopyArray(L, P.NestNamedItf(), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_GridGlob_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         CopyArray(L, P.GridGlobItf(), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_GridLoc_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         CopyArray(L, P.GridLocItf(), 1); Rd(L[2].GetVal());
        Want('(an element that is gone)');
    end;

    [Test]
    procedure SItf_GridNamed_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         CopyArray(L, P.GridNamedItf(), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_GridInt_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
         CopyArray(L, P.GridIntItf(), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    [Test]
    procedure SItf_Direct_Cpy()
    var
        P: Codeunit "RAX Get"; H: Codeunit "RAX Holder"; Grid: array[2, 3] of Interface "RAX IBox"; L: array[3] of Interface "RAX IBox"; One: array[3] of Interface "RAX IBox";
    begin
        S := '';
        H.Seed(); H.RowItf(Grid[1]); CopyArray(L, P.EchoVarItf(Grid[1]), 1); Rd(L[2].GetVal());
        Want('v2/');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50127 "RAX T Var 1"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure Var_Control()
    var
        V: array[3] of Variant; V2: array[2, 3] of Variant; Rec: Record "RAX Rec"; C: Codeunit "RAX Box"; H: Codeunit "RAX VarHolder"; I: Integer;
    begin
        S := '';
        Rec.Name := 'r'; C.SetVal('c'); V[1] := 5; V[2] := Rec; V[3] := C; for I := 1 to 3 do Rd(Kind(V[I])); Rd(Rec.Name); Rd(C.GetVal());
        Want('Integer:5/Record:r/Codeunit/r/c/');
    end;

    [Test]
    procedure Var_Local()
    var
        V: array[3] of Variant; V2: array[2, 3] of Variant; Rec: Record "RAX Rec"; C: Codeunit "RAX Box"; H: Codeunit "RAX VarHolder"; I: Integer;
    begin
        S := '';
        Rec.Name := 'r'; C.SetVal('c'); V[1] := 5; V[2] := Rec; V[3] := C; Clear(V); for I := 1 to 3 do Rd(Kind(V[I])); Rd(Rec.Name); Rd(C.GetVal());
        Want('empty/empty/empty/r/c/');
    end;

    [Test]
    procedure Var_Each()
    var
        V: array[3] of Variant; V2: array[2, 3] of Variant; Rec: Record "RAX Rec"; C: Codeunit "RAX Box"; H: Codeunit "RAX VarHolder"; I: Integer;
    begin
        S := '';
        Rec.Name := 'r'; C.SetVal('c'); V[1] := 5; V[2] := Rec; V[3] := C; Clear(V[1]); Clear(V[2]); Clear(V[3]); for I := 1 to 3 do Rd(Kind(V[I])); Rd(Rec.Name); Rd(C.GetVal());
        Want('empty/empty/empty/r/c/');
    end;

    [Test]
    procedure Var_Refill()
    var
        V: array[3] of Variant; V2: array[2, 3] of Variant; Rec: Record "RAX Rec"; C: Codeunit "RAX Box"; H: Codeunit "RAX VarHolder"; I: Integer;
    begin
        S := '';
        Rec.Name := 'r'; C.SetVal('c'); V[1] := 5; V[2] := Rec; V[3] := C; Clear(V); V[1] := 7; V[2] := Rec; V[3] := C; for I := 1 to 3 do Rd(Kind(V[I])); Rd(Rec.Name); Rd(C.GetVal());
        Want('Integer:7/Record:r/Codeunit/r/c/');
    end;

    [Test]
    procedure Var_Global()
    var
        V: array[3] of Variant; V2: array[2, 3] of Variant; Rec: Record "RAX Rec"; C: Codeunit "RAX Box"; H: Codeunit "RAX VarHolder"; I: Integer;
    begin
        S := '';
        Rec.Name := 'r'; C.SetVal('c'); H.Fill(Rec, C); H.ClearIt(); for I := 1 to 3 do Rd(Kind(H.Get(I))); Rd(Rec.Name); Rd(C.GetVal());
        Want('empty/empty/empty/r/c/');
    end;

    [Test]
    procedure Var_VarParam()
    var
        V: array[3] of Variant; V2: array[2, 3] of Variant; Rec: Record "RAX Rec"; C: Codeunit "RAX Box"; H: Codeunit "RAX VarHolder"; I: Integer;
    begin
        S := '';
        Rec.Name := 'r'; C.SetVal('c'); V[1] := 5; V[2] := Rec; V[3] := C; ClearVarParam(V); for I := 1 to 3 do Rd(Kind(V[I])); Rd(Rec.Name); Rd(C.GetVal());
        Want('empty/empty/empty/r/c/');
    end;

    [Test]
    procedure Var_ByValue()
    var
        V: array[3] of Variant; V2: array[2, 3] of Variant; Rec: Record "RAX Rec"; C: Codeunit "RAX Box"; H: Codeunit "RAX VarHolder"; I: Integer;
    begin
        S := '';
        Rec.Name := 'r'; C.SetVal('c'); V[1] := 5; V[2] := Rec; V[3] := C; ClearByValue(V); for I := 1 to 3 do Rd(Kind(V[I])); Rd(Rec.Name); Rd(C.GetVal());
        Want('Integer:5/Record:r/Codeunit/r/c/');
    end;

    [Test]
    procedure Var_TwoDim()
    var
        V: array[3] of Variant; V2: array[2, 3] of Variant; Rec: Record "RAX Rec"; C: Codeunit "RAX Box"; H: Codeunit "RAX VarHolder"; I: Integer;
    begin
        S := '';
        Rec.Name := 'r'; C.SetVal('c'); V2[1, 1] := 5; V2[1, 2] := Rec; V2[2, 3] := C; Clear(V2); Rd(Kind(V2[1, 1])); Rd(Kind(V2[1, 2])); Rd(Kind(V2[2, 3])); Rd(Rec.Name); Rd(C.GetVal());
        Want('empty/empty/empty/r/c/');
    end;

    [Test]
    procedure Var_Row()
    var
        V: array[3] of Variant; V2: array[2, 3] of Variant; Rec: Record "RAX Rec"; C: Codeunit "RAX Box"; H: Codeunit "RAX VarHolder"; I: Integer;
    begin
        S := '';
        Rec.Name := 'r'; C.SetVal('c'); V2[1, 1] := 5; V2[2, 1] := 6; V2[2, 3] := C; ClearVarParam(V2[2]); Rd(Kind(V2[1, 1])); Rd(Kind(V2[2, 1])); Rd(Kind(V2[2, 3])); Rd(Rec.Name); Rd(C.GetVal());
        Want('Integer:5/empty/empty/r/c/');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50128 "RAX T Self 1"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure SelfRec_Arr()
    var
        G: array[2, 3] of Record "RAX Rec"; A: array[3] of Record "RAX Rec"; I: Integer;
    begin
        S := '';
        A[1].Name := 'a'; A[2].Name := 'b'; A[3].Name := 'd'; A[2].SetRange(Name, 'b'); CopyArray(A, A, 1); Rd(A[1].Name + ':' + A[1].GetFilters()); Rd(A[2].Name + ':' + A[2].GetFilters()); Rd(A[3].Name + ':' + A[3].GetFilters());
        Want('a:/b:Name: b/d:/');
    end;

    [Test]
    procedure SelfRec_Arr_Shift()
    var
        G: array[2, 3] of Record "RAX Rec"; A: array[3] of Record "RAX Rec"; I: Integer;
    begin
        S := '';
        A[1].Name := 'a'; A[2].Name := 'b'; A[3].Name := 'd'; A[2].SetRange(Name, 'b'); asserterror CopyArray(A, A, 2, 2); Rd(GetLastErrorText());
        Want('CopyArray: The length parameter 2 does not match the length of the destination array 3./');
    end;

    [Test]
    procedure SelfRec_Arr_Part()
    var
        G: array[2, 3] of Record "RAX Rec"; A: array[3] of Record "RAX Rec"; I: Integer;
    begin
        S := '';
        A[1].Name := 'a'; A[2].Name := 'b'; A[3].Name := 'd'; A[2].SetRange(Name, 'b'); asserterror CopyArray(A, A, 1, 2); Rd(GetLastErrorText());
        Want('CopyArray: The length parameter 2 does not match the length of the destination array 3./');
    end;

    [Test]
    procedure SelfRec_Arr_After()
    var
        G: array[2, 3] of Record "RAX Rec"; A: array[3] of Record "RAX Rec"; I: Integer;
    begin
        S := '';
        A[1].Name := 'a'; A[2].Name := 'b'; A[3].Name := 'd'; A[2].SetRange(Name, 'b'); CopyArray(A, A, 1); A[1].Name := 'z'; Rd(A[1].Name + ':' + A[1].GetFilters()); Rd(A[2].Name + ':' + A[2].GetFilters()); Rd(A[3].Name + ':' + A[3].GetFilters());
        Want('z:/b:Name: b/d:/');
    end;

    [Test]
    procedure SelfTmp_Row()
    var
        G: array[2, 3] of Record "RAX Rec" temporary; A: array[3] of Record "RAX Rec" temporary; I: Integer;
    begin
        S := '';
        G[1, 1].Name := 'a'; G[1, 2].Name := 'b'; G[1, 3].Name := 'd'; G[1, 2].SetRange(Name, 'b'); G[1, 2]."No." := '1'; G[1, 2].Insert(); CopyArray(G[1], G[1], 1); Rd(G[1, 1].Name + ':' + G[1, 1].GetFilters()); Rd(G[1, 2].Name + ':' + G[1, 2].GetFilters()); Rd(G[1, 3].Name + ':' + G[1, 3].GetFilters()); Rd(Format(G[1, 1].Count()) + Format(G[1, 2].Count()));
        Want('a:/b:Name: b/d:/11/');
    end;

    [Test]
    procedure SelfTmp_Row_Shift()
    var
        G: array[2, 3] of Record "RAX Rec" temporary; A: array[3] of Record "RAX Rec" temporary; I: Integer;
    begin
        S := '';
        G[1, 1].Name := 'a'; G[1, 2].Name := 'b'; G[1, 3].Name := 'd'; G[1, 2].SetRange(Name, 'b'); G[1, 2]."No." := '1'; G[1, 2].Insert(); asserterror CopyArray(G[1], G[1], 2, 2); Rd(GetLastErrorText());
        Want('CopyArray: The length parameter 2 does not match the length of the destination array 3./');
    end;

    [Test]
    procedure SelfTmp_Row_Part()
    var
        G: array[2, 3] of Record "RAX Rec" temporary; A: array[3] of Record "RAX Rec" temporary; I: Integer;
    begin
        S := '';
        G[1, 1].Name := 'a'; G[1, 2].Name := 'b'; G[1, 3].Name := 'd'; G[1, 2].SetRange(Name, 'b'); G[1, 2]."No." := '1'; G[1, 2].Insert(); asserterror CopyArray(G[1], G[1], 1, 2); Rd(GetLastErrorText());
        Want('CopyArray: The length parameter 2 does not match the length of the destination array 3./');
    end;

    [Test]
    procedure SelfTmp_Row_After()
    var
        G: array[2, 3] of Record "RAX Rec" temporary; A: array[3] of Record "RAX Rec" temporary; I: Integer;
    begin
        S := '';
        G[1, 1].Name := 'a'; G[1, 2].Name := 'b'; G[1, 3].Name := 'd'; G[1, 2].SetRange(Name, 'b'); G[1, 2]."No." := '1'; G[1, 2].Insert(); CopyArray(G[1], G[1], 1); G[1, 1].Name := 'z'; Rd(G[1, 1].Name + ':' + G[1, 1].GetFilters()); Rd(G[1, 2].Name + ':' + G[1, 2].GetFilters()); Rd(G[1, 3].Name + ':' + G[1, 3].GetFilters()); Rd(Format(G[1, 1].Count()) + Format(G[1, 2].Count()));
        Want('z:/b:Name: b/d:/11/');
    end;

    [Test]
    procedure SelfTmp_Arr()
    var
        G: array[2, 3] of Record "RAX Rec" temporary; A: array[3] of Record "RAX Rec" temporary; I: Integer;
    begin
        S := '';
        A[1].Name := 'a'; A[2].Name := 'b'; A[3].Name := 'd'; A[2].SetRange(Name, 'b'); A[2]."No." := '1'; A[2].Insert(); CopyArray(A, A, 1); Rd(A[1].Name + ':' + A[1].GetFilters()); Rd(A[2].Name + ':' + A[2].GetFilters()); Rd(A[3].Name + ':' + A[3].GetFilters()); Rd(Format(A[1].Count()) + Format(A[2].Count()));
        Want('a:/b:Name: b/d:/11/');
    end;

    [Test]
    procedure SelfTmp_Arr_Shift()
    var
        G: array[2, 3] of Record "RAX Rec" temporary; A: array[3] of Record "RAX Rec" temporary; I: Integer;
    begin
        S := '';
        A[1].Name := 'a'; A[2].Name := 'b'; A[3].Name := 'd'; A[2].SetRange(Name, 'b'); A[2]."No." := '1'; A[2].Insert(); asserterror CopyArray(A, A, 2, 2); Rd(GetLastErrorText());
        Want('CopyArray: The length parameter 2 does not match the length of the destination array 3./');
    end;

    [Test]
    procedure SelfTmp_Arr_Part()
    var
        G: array[2, 3] of Record "RAX Rec" temporary; A: array[3] of Record "RAX Rec" temporary; I: Integer;
    begin
        S := '';
        A[1].Name := 'a'; A[2].Name := 'b'; A[3].Name := 'd'; A[2].SetRange(Name, 'b'); A[2]."No." := '1'; A[2].Insert(); asserterror CopyArray(A, A, 1, 2); Rd(GetLastErrorText());
        Want('CopyArray: The length parameter 2 does not match the length of the destination array 3./');
    end;

    [Test]
    procedure SelfTmp_Arr_After()
    var
        G: array[2, 3] of Record "RAX Rec" temporary; A: array[3] of Record "RAX Rec" temporary; I: Integer;
    begin
        S := '';
        A[1].Name := 'a'; A[2].Name := 'b'; A[3].Name := 'd'; A[2].SetRange(Name, 'b'); A[2]."No." := '1'; A[2].Insert(); CopyArray(A, A, 1); A[1].Name := 'z'; Rd(A[1].Name + ':' + A[1].GetFilters()); Rd(A[2].Name + ':' + A[2].GetFilters()); Rd(A[3].Name + ':' + A[3].GetFilters()); Rd(Format(A[1].Count()) + Format(A[2].Count()));
        Want('z:/b:Name: b/d:/11/');
    end;

    [Test]
    procedure SelfCu_Row()
    var
        G: array[2, 3] of Codeunit "RAX Box"; V: array[3] of Variant; Rec: Record "RAX Rec";
    begin
        S := '';
        G[1, 1].SetVal('a'); G[1, 2].SetVal('b'); CopyArray(G[1], G[1], 1); Rd(G[1, 1].GetVal()); Rd(G[1, 2].GetVal());
        Want('a/b/');
    end;

    [Test]
    procedure SelfVar_Rec()
    var
        G: array[2, 3] of Codeunit "RAX Box"; V: array[3] of Variant; Rec: Record "RAX Rec";
    begin
        S := '';
        Rec.Name := 'r'; V[1] := Rec; CopyArray(V, V, 1); Rd(NameOf(V[1])); Rd(Kind(V[2]));
        Want('r/empty/');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50206 "RAX T Self 1 R"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure SelfRec_Row()
    var
        G: array[2, 3] of Record "RAX Rec"; A: array[3] of Record "RAX Rec"; I: Integer;
    begin
        S := '';
        G[1, 1].Name := 'a'; G[1, 2].Name := 'b'; G[1, 3].Name := 'd'; G[1, 2].SetRange(Name, 'b'); CopyArray(G[1], G[1], 1); Rd(G[1, 1].Name + ':' + G[1, 1].GetFilters()); Rd(G[1, 2].Name + ':' + G[1, 2].GetFilters()); Rd(G[1, 3].Name + ':' + G[1, 3].GetFilters());
        Want('a:/b:Name: b/d:/');
    end;

    [Test]
    procedure SelfRec_Row_Shift()
    var
        G: array[2, 3] of Record "RAX Rec"; A: array[3] of Record "RAX Rec"; I: Integer;
    begin
        S := '';
        G[1, 1].Name := 'a'; G[1, 2].Name := 'b'; G[1, 3].Name := 'd'; G[1, 2].SetRange(Name, 'b'); asserterror CopyArray(G[1], G[1], 2, 2); Rd(GetLastErrorText());
        Want('CopyArray: The length parameter 2 does not match the length of the destination array 3./');
    end;

    [Test]
    procedure SelfRec_Row_Part()
    var
        G: array[2, 3] of Record "RAX Rec"; A: array[3] of Record "RAX Rec"; I: Integer;
    begin
        S := '';
        G[1, 1].Name := 'a'; G[1, 2].Name := 'b'; G[1, 3].Name := 'd'; G[1, 2].SetRange(Name, 'b'); asserterror CopyArray(G[1], G[1], 1, 2); Rd(GetLastErrorText());
        Want('CopyArray: The length parameter 2 does not match the length of the destination array 3./');
    end;

    [Test]
    procedure SelfRec_Row_After()
    var
        G: array[2, 3] of Record "RAX Rec"; A: array[3] of Record "RAX Rec"; I: Integer;
    begin
        S := '';
        G[1, 1].Name := 'a'; G[1, 2].Name := 'b'; G[1, 3].Name := 'd'; G[1, 2].SetRange(Name, 'b'); CopyArray(G[1], G[1], 1); G[1, 1].Name := 'z'; Rd(G[1, 1].Name + ':' + G[1, 1].GetFilters()); Rd(G[1, 2].Name + ':' + G[1, 2].GetFilters()); Rd(G[1, 3].Name + ':' + G[1, 3].GetFilters());
        Want('z:/b:Name: b/d:/');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
codeunit 50129 "RAX T VRec 1"
{
    Subtype = Test;

    var
        S: Text;

    [Test]
    procedure VRec_RunSource()
    var
        VA: array[2] of Variant; VB: array[2] of Variant; Rec: Record "RAX Rec"; Tmp: Record "RAX Rec" temporary; RA: RecordRef; RB: RecordRef;
    begin
        S := '';
        Rec.Name := 'r'; VA[1] := Rec; CopyArray(VB, VA, 1); Codeunit.Run(Codeunit::"RAX RecRun", VA[1]); Rd(NameOf(VA[1])); Rd(NameOf(VB[1])); Rd(Rec.Name);
        Want('run/r/r/');
    end;

    [Test]
    procedure VRec_RunCopy()
    var
        VA: array[2] of Variant; VB: array[2] of Variant; Rec: Record "RAX Rec"; Tmp: Record "RAX Rec" temporary; RA: RecordRef; RB: RecordRef;
    begin
        S := '';
        Rec.Name := 'r'; VA[1] := Rec; CopyArray(VB, VA, 1); Codeunit.Run(Codeunit::"RAX RecRun", VB[1]); Rd(NameOf(VA[1])); Rd(NameOf(VB[1])); Rd(Rec.Name);
        Want('r/run/r/');
    end;

    [Test]
    procedure VRec_Assign()
    var
        VA: array[2] of Variant; VB: array[2] of Variant; Rec: Record "RAX Rec"; Tmp: Record "RAX Rec" temporary; RA: RecordRef; RB: RecordRef;
    begin
        S := '';
        Rec.Name := 'r'; VA[1] := Rec; VB[1] := VA[1]; Codeunit.Run(Codeunit::"RAX RecRun", VA[1]); Rd(NameOf(VA[1])); Rd(NameOf(VB[1]));
        Want('run/r/');
    end;

    [Test]
    procedure VRec_Ref()
    var
        VA: array[2] of Variant; VB: array[2] of Variant; Rec: Record "RAX Rec"; Tmp: Record "RAX Rec" temporary; RA: RecordRef; RB: RecordRef;
    begin
        S := '';
        Rec.Name := 'r'; VA[1] := Rec; CopyArray(VB, VA, 1); RA.GetTable(VA[1]); RA.Field(2).Value := 'z'; Rd(NameOf(VA[1])); Rd(NameOf(VB[1]));
        Want('r/r/');
    end;

    [Test]
    procedure VRec_Filter()
    var
        VA: array[2] of Variant; VB: array[2] of Variant; Rec: Record "RAX Rec"; Tmp: Record "RAX Rec" temporary; RA: RecordRef; RB: RecordRef;
    begin
        S := '';
        Rec.Name := 'r'; Rec.SetRange(Name, 'r'); VA[1] := Rec; CopyArray(VB, VA, 1); RA.GetTable(VA[1]); RB.GetTable(VB[1]); Rd(RA.GetFilters()); Rd(RB.GetFilters());
        Want('Name: r/Name: r/');
    end;

    [Test]
    procedure VRec_TmpRows()
    var
        VA: array[2] of Variant; VB: array[2] of Variant; Rec: Record "RAX Rec"; Tmp: Record "RAX Rec" temporary; RA: RecordRef; RB: RecordRef;
    begin
        S := '';
        Tmp."No." := '1'; Tmp.Insert(); VA[1] := Tmp; CopyArray(VB, VA, 1); RA.GetTable(VA[1]); RB.GetTable(VB[1]); Rd(Format(RA.Count())); Rd(Format(RB.Count())); RA.Field(1).Value := '2'; RA.Insert(); Rd(Format(RA.Count())); Rd(Format(RB.Count())); Rd(Format(Tmp.Count()));
        Want('0/0/1/0/1/');
    end;

    local procedure Want(BC: Text)
    begin
        if S <> BC then
            Error('BC gives "%1", got "%2"', BC, S);
    end;

    local procedure Rd(T: Text)
    begin
        S += T + '/';
    end;

    local procedure Ask()
    var
        Pub: Codeunit "RAX Pub";
    begin
        S += '<' + Pub.Ask() + '>/';
    end;

    local procedure Kind(V: Variant): Text
    begin
        case true of
            V.IsInteger():
                exit('Integer:' + Format(V));
            V.IsRecord():
                exit('Record:' + NameOf(V));
            V.IsCodeunit():
                exit('Codeunit');
            Format(V) = '':
                exit('empty');
        end;
        exit('other:' + Format(V));
    end;

    local procedure NameOf(V: Variant): Text
    var
        Rec: Record "RAX Rec";
    begin
        Rec := V;
        exit(Rec.Name);
    end;

    local procedure ClearVarParam(var A: array[3] of Variant)
    begin
        Clear(A);
    end;

    local procedure ClearByValue(A: array[3] of Variant)
    begin
        Clear(A);
    end;
}
