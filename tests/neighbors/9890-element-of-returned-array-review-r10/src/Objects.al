table 50100 "RAX Rec"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Name; Text[50]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}
interface "RAX IBox"
{
    procedure GetVal(): Text;
}
interface "RAX IKinds"
{
    procedure Dump(): Text;
}
interface "RAX ITmp"
{
    procedure Dump(): Text;
}
interface "RAX IRun"
{
    procedure Go(var H: Codeunit "RAX RunHolder"; Form: Integer): Text;
}
codeunit 50100 "RAX Box" implements "RAX IBox"
{
    var
        V: Text;

    procedure SetVal(N: Text)
    begin
        V := N;
    end;

    procedure GetVal(): Text
    begin
        exit(V);
    end;
}
codeunit 50101 "RAX Pub"
{
    procedure Ask() Out: Text
    begin
        OnAsk(Out);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnAsk(var Out: Text)
    begin
    end;
}
codeunit 50102 "RAX Sub" implements "RAX IBox"
{
    EventSubscriberInstance = Manual;

    var
        V: Text;

    procedure SetVal(N: Text)
    begin
        V := N;
    end;

    procedure GetVal(): Text
    begin
        exit(V);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RAX Pub", 'OnAsk', '', false, false)]
    local procedure HandleAsk(var Out: Text)
    begin
        Out += '[' + V + ']';
    end;
}
codeunit 50103 "RAX SubHolder"
{
    var
        B: array[3] of Codeunit "RAX Sub";

    procedure Bind()
    begin
        BindSubscription(B[1]);
    end;

    procedure SetVal(N: Text)
    begin
        B[1].SetVal(N);
    end;

    procedure GetVal(): Text
    begin
        exit(B[1].GetVal());
    end;

    procedure ClearIt(Form: Integer)
    begin
        case Form of
            1:
                Clear(B[1]);
            2:
                Clear(B);
        end;
    end;
}
codeunit 50104 "RAX Run" implements "RAX IRun"
{
    var
        V: Text;

    procedure SetVal(N: Text)
    begin
        V := N;
    end;

    procedure GetVal(): Text
    begin
        exit(V);
    end;

    procedure Go(var H: Codeunit "RAX RunHolder"; Form: Integer) Out: Text
    var
        L: Text;
    begin
        V := 'x';
        L := 'l';
        H.ClearIt(Form);
        Out := V + ',' + L;
        V += 'y';
        Out += ',' + V;
    end;
}
codeunit 50105 "RAX RunHolder"
{
    var
        B: array[3] of Codeunit "RAX Run";
        C: Codeunit "RAX Run";
        D: Codeunit "RAX Run";
        IB: array[3] of Interface "RAX IRun";
        Mode: Integer;

    procedure Start(var Me: Codeunit "RAX RunHolder"; Form: Integer; Way: Integer) Out: Text
    begin
        Mode := Way;
        case Way of
            0:
                Out := B[1].Go(Me, Form) + '/' + B[1].GetVal();
            1:
                begin
                    C := B[1];
                    Out := B[1].Go(Me, Form) + '/' + B[1].GetVal() + '/' + C.GetVal();
                end;
            2:
                begin
                    C := B[1];
                    Out := C.Go(Me, Form) + '/' + B[1].GetVal() + '/' + C.GetVal();
                end;
            3:
                begin
                    FillFace();
                    Out := IB[1].Go(Me, Form);
                end;
            4:
                begin
                    IB[1] := C;
                    IB[2] := D;
                    IB[3] := D;
                    Out := IB[1].Go(Me, Form) + '/' + C.GetVal();
                end;
            5:
                Out := C.Go(Me, Form) + '/' + C.GetVal();
            6:
                begin
                    D := C;
                    Out := C.Go(Me, Form) + '/' + C.GetVal() + '/' + D.GetVal();
                end;
        end;
    end;

    local procedure FillFace()
    var
        L1: Codeunit "RAX Run";
        L2: Codeunit "RAX Run";
    begin
        IB[1] := L1;
        IB[2] := L2;
        IB[3] := L2;
    end;

    procedure ClearIt(Form: Integer)
    begin
        case Form of
            1:
                if Mode in [3, 4] then
                    Clear(IB[1])
                else
                    Clear(B[1]);
            2:
                if Mode in [3, 4] then
                    Clear(IB)
                else
                    Clear(B);
            3:
                Clear(C);
        end;
    end;
}
codeunit 50106 "RAX Kinds" implements "RAX IKinds"
{
    EventSubscriberInstance = Manual;

    var
        I: Integer;
        T: Text;
        Tmp: Record "RAX Rec" temporary;
        Rec: Record "RAX Rec";
        Box: Codeunit "RAX Box";
        L: List of [Text];
        D: Dictionary of [Text, Text];
        J: JsonObject;
        A: array[2] of Integer;
        Vr: Variant;
        TB: TextBuilder;

    procedure Fill()
    begin
        I += 1;
        T += 't';
        Tmp."No." := Format(Tmp.Count() + 1);
        Tmp.Name := 'tmp';
        Tmp.Insert();
        Rec.Name := 'rec';
        Rec.SetRange(Name, 'f');
        Box.SetVal('box');
        L.Add('l');
        if not D.ContainsKey('d') then
            D.Add('d', 'd');
        if not J.Contains('j') then
            J.Add('j', 1);
        A[2] += 1;
        Vr := 9;
        TB.Append('b');
    end;

    procedure Dump(): Text
    var
        JT: Text;
    begin
        J.WriteTo(JT);
        exit(Format(I) + ',' + T + ',' + Format(Tmp.Count()) + Tmp.Name + ',' + Rec.Name + ',' + Rec.GetFilters() + ',' + Box.GetVal() + ',' + Format(L.Count()) + ',' + Format(D.Count()) + ',' + JT + ',' + Format(A[2]) + ',' + Format(Vr) + ',' + Format(TB.Length()));
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"RAX Pub", 'OnAsk', '', false, false)]
    local procedure HandleAsk(var Out: Text)
    begin
        Out += '[kinds]';
    end;
}
codeunit 50107 "RAX Tmp" implements "RAX ITmp"
{
    var
        Tmp: Record "RAX Rec" temporary;
        N: Integer;

    procedure Fill()
    begin
        N += 1;
        Tmp."No." := Format(Tmp.Count() + 1);
        Tmp.Name := 'tmp';
        Tmp.Insert();
    end;

    procedure Dump(): Text
    begin
        exit(Format(N) + ',' + Format(Tmp.Count()) + ',' + Tmp.Name);
    end;
}
codeunit 50108 "RAX RecRun"
{
    TableNo = "RAX Rec";

    trigger OnRun()
    begin
        Rec.Name := 'run';
    end;
}
codeunit 50109 "RAX VarHolder"
{
    var
        V: array[3] of Variant;

    procedure Fill(Rec: Record "RAX Rec"; C: Codeunit "RAX Box")
    begin
        V[1] := 5;
        V[2] := Rec;
        V[3] := C;
    end;

    procedure ClearIt()
    begin
        Clear(V);
    end;

    procedure Get(I: Integer): Variant
    begin
        exit(V[I]);
    end;
}

codeunit 50110 "RAX Json"
{
    procedure EchoObj2(A: array[2, 2] of JsonObject): array[2, 2] of JsonObject
    begin
        exit(A);
    end;

    procedure EchoObj1(A: array[2] of JsonObject): array[2] of JsonObject
    begin
        exit(A);
    end;

    procedure EchoVarObj2(var A: array[2, 2] of JsonObject): array[2, 2] of JsonObject
    begin
        exit(A);
    end;

    procedure BvObj2(A: array[2, 2] of JsonObject; Op: Integer) Out: Text
    begin
        case Op of
            1:
                A[1, 1].ReadFrom('{"x":1}');
            2:
                A[1, 1].Add('k', 2);
        end;
        A[1, 1].WriteTo(Out);
    end;

    procedure EchoArr2(A: array[2, 2] of JsonArray): array[2, 2] of JsonArray
    begin
        exit(A);
    end;

    procedure EchoArr1(A: array[2] of JsonArray): array[2] of JsonArray
    begin
        exit(A);
    end;

    procedure EchoVarArr2(var A: array[2, 2] of JsonArray): array[2, 2] of JsonArray
    begin
        exit(A);
    end;

    procedure BvArr2(A: array[2, 2] of JsonArray; Op: Integer) Out: Text
    begin
        case Op of
            1:
                A[1, 1].ReadFrom('[1]');
            2:
                A[1, 1].Add(7);
        end;
        A[1, 1].WriteTo(Out);
    end;

    procedure EchoVal2(A: array[2, 2] of JsonValue): array[2, 2] of JsonValue
    begin
        exit(A);
    end;

    procedure EchoVal1(A: array[2] of JsonValue): array[2] of JsonValue
    begin
        exit(A);
    end;

    procedure EchoVarVal2(var A: array[2, 2] of JsonValue): array[2, 2] of JsonValue
    begin
        exit(A);
    end;

    procedure BvVal2(A: array[2, 2] of JsonValue; Op: Integer) Out: Text
    begin
        case Op of
            1:
                A[1, 1].ReadFrom('8');
            2:
                A[1, 1].SetValue(9);
        end;
        A[1, 1].WriteTo(Out);
    end;

    procedure EchoTok2(A: array[2, 2] of JsonToken): array[2, 2] of JsonToken
    begin
        exit(A);
    end;

    procedure EchoTok1(A: array[2] of JsonToken): array[2] of JsonToken
    begin
        exit(A);
    end;

    procedure EchoVarTok2(var A: array[2, 2] of JsonToken): array[2, 2] of JsonToken
    begin
        exit(A);
    end;

    procedure BvTok2(A: array[2, 2] of JsonToken; Op: Integer) Out: Text
    begin
        case Op of
            1:
                A[1, 1].ReadFrom('{"x":1}');
            2:
                A[1, 1].AsObject().Add('k', 2);
        end;
        A[1, 1].WriteTo(Out);
    end;

}

codeunit 50111 "RAX Holder"
{
    var
        ARec: array[3] of Record "RAX Rec";
        GRec: array[2, 3] of Record "RAX Rec";
        ATmp: array[3] of Record "RAX Rec" temporary;
        GTmp: array[2, 3] of Record "RAX Rec" temporary;
        ACu: array[3] of Codeunit "RAX Box";
        GCu: array[2, 3] of Codeunit "RAX Box";
        AVar: array[3] of Variant;
        GVar: array[2, 3] of Variant;
        AVRec: array[3] of Variant;
        GVRec: array[2, 3] of Variant;
        AItf: array[3] of Interface "RAX IBox";
        GItf: array[2, 3] of Interface "RAX IBox";

    procedure Seed()
    var
        Rec: Record "RAX Rec";
        I: Integer;
        Bx: Codeunit "RAX Box";
    begin
        for I := 1 to 3 do begin
            ARec[I].Name := 'v' + Format(I);
            GRec[1, I].Name := 'v' + Format(I);
            ATmp[I].Name := 'v' + Format(I);
            GTmp[1, I].Name := 'v' + Format(I);
            ACu[I].SetVal('v' + Format(I));
            GCu[1, I].SetVal('v' + Format(I));
            AVar[I] := 'v' + Format(I);
            GVar[1, I] := 'v' + Format(I);
            Rec.Name := 'v' + Format(I);
            AVRec[I] := Rec;
            GVRec[1, I] := Rec;
            AItf[I] := ACu[I];
            GItf[1, I] := GCu[1, I];
            GItf[2, I] := GCu[1, I];
        end;
    end;

    procedure ArrRec(): array[3] of Record "RAX Rec"
    begin
        exit(ARec);
    end;

    procedure EchoVarRec(var A: array[3] of Record "RAX Rec"): array[3] of Record "RAX Rec"
    begin
        exit(A);
    end;

    procedure GridIntRec(): array[3] of Record "RAX Rec"
    begin
        exit(EchoVarRec(GRec[1]));
    end;

    procedure RowRec(var A: array[3] of Record "RAX Rec")
    begin
        CopyArray(A, ARec, 1);
    end;

    procedure ArrTmp(): array[3] of Record "RAX Rec" temporary
    begin
        exit(ATmp);
    end;

    procedure EchoVarTmp(var A: array[3] of Record "RAX Rec" temporary): array[3] of Record "RAX Rec" temporary
    begin
        exit(A);
    end;

    procedure GridIntTmp(): array[3] of Record "RAX Rec" temporary
    begin
        exit(EchoVarTmp(GTmp[1]));
    end;

    procedure RowTmp(var A: array[3] of Record "RAX Rec" temporary)
    begin
        CopyArray(A, ATmp, 1);
    end;

    procedure ArrCu(): array[3] of Codeunit "RAX Box"
    begin
        exit(ACu);
    end;

    procedure EchoVarCu(var A: array[3] of Codeunit "RAX Box"): array[3] of Codeunit "RAX Box"
    begin
        exit(A);
    end;

    procedure GridIntCu(): array[3] of Codeunit "RAX Box"
    begin
        exit(EchoVarCu(GCu[1]));
    end;

    procedure RowCu(var A: array[3] of Codeunit "RAX Box")
    begin
        CopyArray(A, ACu, 1);
    end;

    procedure ArrVar(): array[3] of Variant
    begin
        exit(AVar);
    end;

    procedure EchoVarVar(var A: array[3] of Variant): array[3] of Variant
    begin
        exit(A);
    end;

    procedure GridIntVar(): array[3] of Variant
    begin
        exit(EchoVarVar(GVar[1]));
    end;

    procedure RowVar(var A: array[3] of Variant)
    begin
        CopyArray(A, AVar, 1);
    end;

    procedure ArrVRec(): array[3] of Variant
    begin
        exit(AVRec);
    end;

    procedure EchoVarVRec(var A: array[3] of Variant): array[3] of Variant
    begin
        exit(A);
    end;

    procedure GridIntVRec(): array[3] of Variant
    begin
        exit(EchoVarVRec(GVRec[1]));
    end;

    procedure RowVRec(var A: array[3] of Variant)
    begin
        CopyArray(A, AVRec, 1);
    end;

    procedure ArrItf(): array[3] of Interface "RAX IBox"
    begin
        exit(AItf);
    end;

    procedure EchoVarItf(var A: array[3] of Interface "RAX IBox"): array[3] of Interface "RAX IBox"
    begin
        exit(A);
    end;

    procedure GridIntItf(): array[3] of Interface "RAX IBox"
    begin
        exit(EchoVarItf(GItf[1]));
    end;

    procedure RowItf(var A: array[3] of Interface "RAX IBox")
    begin
        CopyArray(A, AItf, 1);
    end;

}

codeunit 50112 "RAX Nest"
{
    var
        H: Codeunit "RAX Holder";

    procedure Seed()
    begin
        H.Seed();
    end;

    procedure ArrRec(): array[3] of Record "RAX Rec"
    begin
        exit(H.ArrRec());
    end;

    procedure ArrTmp(): array[3] of Record "RAX Rec" temporary
    begin
        exit(H.ArrTmp());
    end;

    procedure ArrCu(): array[3] of Codeunit "RAX Box"
    begin
        exit(H.ArrCu());
    end;

    procedure ArrVar(): array[3] of Variant
    begin
        exit(H.ArrVar());
    end;

    procedure ArrVRec(): array[3] of Variant
    begin
        exit(H.ArrVRec());
    end;

    procedure ArrItf(): array[3] of Interface "RAX IBox"
    begin
        exit(H.ArrItf());
    end;

}

codeunit 50113 "RAX Get"
{
    var
        GH: Codeunit "RAX Holder";
        Keep: Codeunit "RAX Holder";
        GRec: array[2, 3] of Record "RAX Rec";
        GTmp: array[2, 3] of Record "RAX Rec" temporary;
        GCu: array[2, 3] of Codeunit "RAX Box";
        GVar: array[2, 3] of Variant;
        GVRec: array[2, 3] of Variant;
        GItf: array[2, 3] of Interface "RAX IBox";

    procedure LocHRec(): array[3] of Record "RAX Rec"
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        exit(H.ArrRec());
    end;

    procedure GlobHRec(): array[3] of Record "RAX Rec"
    begin
        GH.Seed();
        exit(GH.ArrRec());
    end;

    procedure VarHRec(var H: Codeunit "RAX Holder"): array[3] of Record "RAX Rec"
    begin
        exit(H.ArrRec());
    end;

    procedure BvHRec(H: Codeunit "RAX Holder"): array[3] of Record "RAX Rec"
    begin
        exit(H.ArrRec());
    end;

    procedure LocHeldRec(): array[3] of Record "RAX Rec"
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        Keep := H;
        exit(H.ArrRec());
    end;

    procedure NestRec(): array[3] of Record "RAX Rec"
    var
        N: Codeunit "RAX Nest";
    begin
        N.Seed();
        exit(N.ArrRec());
    end;

    procedure NestNamedRec() R: array[3] of Record "RAX Rec"
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        CopyArray(R, H.ArrRec(), 1);
    end;

    procedure EchoVarRec(var A: array[3] of Record "RAX Rec"): array[3] of Record "RAX Rec"
    begin
        exit(A);
    end;

    procedure GridGlobRec(): array[3] of Record "RAX Rec"
    begin
        GH.Seed();
        GH.RowRec(GRec[1]);
        exit(EchoVarRec(GRec[1]));
    end;

    procedure GridLocRec(): array[3] of Record "RAX Rec"
    var
        L: array[2, 3] of Record "RAX Rec";
    begin
        GH.Seed();
        GH.RowRec(L[1]);
        exit(EchoVarRec(L[1]));
    end;

    procedure GridNamedRec() R: array[3] of Record "RAX Rec"
    begin
        GH.Seed();
        GH.RowRec(GRec[1]);
        CopyArray(R, EchoVarRec(GRec[1]), 1);
    end;

    procedure GridIntRec(): array[3] of Record "RAX Rec"
    begin
        GH.Seed();
        exit(GH.GridIntRec());
    end;

    procedure LocHTmp(): array[3] of Record "RAX Rec" temporary
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        exit(H.ArrTmp());
    end;

    procedure GlobHTmp(): array[3] of Record "RAX Rec" temporary
    begin
        GH.Seed();
        exit(GH.ArrTmp());
    end;

    procedure VarHTmp(var H: Codeunit "RAX Holder"): array[3] of Record "RAX Rec" temporary
    begin
        exit(H.ArrTmp());
    end;

    procedure BvHTmp(H: Codeunit "RAX Holder"): array[3] of Record "RAX Rec" temporary
    begin
        exit(H.ArrTmp());
    end;

    procedure LocHeldTmp(): array[3] of Record "RAX Rec" temporary
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        Keep := H;
        exit(H.ArrTmp());
    end;

    procedure NestTmp(): array[3] of Record "RAX Rec" temporary
    var
        N: Codeunit "RAX Nest";
    begin
        N.Seed();
        exit(N.ArrTmp());
    end;

    procedure NestNamedTmp() R: array[3] of Record "RAX Rec" temporary
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        CopyArray(R, H.ArrTmp(), 1);
    end;

    procedure EchoVarTmp(var A: array[3] of Record "RAX Rec" temporary): array[3] of Record "RAX Rec" temporary
    begin
        exit(A);
    end;

    procedure GridGlobTmp(): array[3] of Record "RAX Rec" temporary
    begin
        GH.Seed();
        GH.RowTmp(GTmp[1]);
        exit(EchoVarTmp(GTmp[1]));
    end;

    procedure GridLocTmp(): array[3] of Record "RAX Rec" temporary
    var
        L: array[2, 3] of Record "RAX Rec" temporary;
    begin
        GH.Seed();
        GH.RowTmp(L[1]);
        exit(EchoVarTmp(L[1]));
    end;

    procedure GridNamedTmp() R: array[3] of Record "RAX Rec" temporary
    begin
        GH.Seed();
        GH.RowTmp(GTmp[1]);
        CopyArray(R, EchoVarTmp(GTmp[1]), 1);
    end;

    procedure GridIntTmp(): array[3] of Record "RAX Rec" temporary
    begin
        GH.Seed();
        exit(GH.GridIntTmp());
    end;

    procedure LocHCu(): array[3] of Codeunit "RAX Box"
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        exit(H.ArrCu());
    end;

    procedure GlobHCu(): array[3] of Codeunit "RAX Box"
    begin
        GH.Seed();
        exit(GH.ArrCu());
    end;

    procedure VarHCu(var H: Codeunit "RAX Holder"): array[3] of Codeunit "RAX Box"
    begin
        exit(H.ArrCu());
    end;

    procedure BvHCu(H: Codeunit "RAX Holder"): array[3] of Codeunit "RAX Box"
    begin
        exit(H.ArrCu());
    end;

    procedure LocHeldCu(): array[3] of Codeunit "RAX Box"
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        Keep := H;
        exit(H.ArrCu());
    end;

    procedure NestCu(): array[3] of Codeunit "RAX Box"
    var
        N: Codeunit "RAX Nest";
    begin
        N.Seed();
        exit(N.ArrCu());
    end;

    procedure NestNamedCu() R: array[3] of Codeunit "RAX Box"
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        CopyArray(R, H.ArrCu(), 1);
    end;

    procedure EchoVarCu(var A: array[3] of Codeunit "RAX Box"): array[3] of Codeunit "RAX Box"
    begin
        exit(A);
    end;

    procedure GridGlobCu(): array[3] of Codeunit "RAX Box"
    begin
        GH.Seed();
        GH.RowCu(GCu[1]);
        exit(EchoVarCu(GCu[1]));
    end;

    procedure GridLocCu(): array[3] of Codeunit "RAX Box"
    var
        L: array[2, 3] of Codeunit "RAX Box";
    begin
        GH.Seed();
        GH.RowCu(L[1]);
        exit(EchoVarCu(L[1]));
    end;

    procedure GridNamedCu() R: array[3] of Codeunit "RAX Box"
    begin
        GH.Seed();
        GH.RowCu(GCu[1]);
        CopyArray(R, EchoVarCu(GCu[1]), 1);
    end;

    procedure GridIntCu(): array[3] of Codeunit "RAX Box"
    begin
        GH.Seed();
        exit(GH.GridIntCu());
    end;

    procedure LocHVar(): array[3] of Variant
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        exit(H.ArrVar());
    end;

    procedure GlobHVar(): array[3] of Variant
    begin
        GH.Seed();
        exit(GH.ArrVar());
    end;

    procedure VarHVar(var H: Codeunit "RAX Holder"): array[3] of Variant
    begin
        exit(H.ArrVar());
    end;

    procedure BvHVar(H: Codeunit "RAX Holder"): array[3] of Variant
    begin
        exit(H.ArrVar());
    end;

    procedure LocHeldVar(): array[3] of Variant
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        Keep := H;
        exit(H.ArrVar());
    end;

    procedure NestVar(): array[3] of Variant
    var
        N: Codeunit "RAX Nest";
    begin
        N.Seed();
        exit(N.ArrVar());
    end;

    procedure NestNamedVar() R: array[3] of Variant
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        CopyArray(R, H.ArrVar(), 1);
    end;

    procedure EchoVarVar(var A: array[3] of Variant): array[3] of Variant
    begin
        exit(A);
    end;

    procedure GridGlobVar(): array[3] of Variant
    begin
        GH.Seed();
        GH.RowVar(GVar[1]);
        exit(EchoVarVar(GVar[1]));
    end;

    procedure GridLocVar(): array[3] of Variant
    var
        L: array[2, 3] of Variant;
    begin
        GH.Seed();
        GH.RowVar(L[1]);
        exit(EchoVarVar(L[1]));
    end;

    procedure GridNamedVar() R: array[3] of Variant
    begin
        GH.Seed();
        GH.RowVar(GVar[1]);
        CopyArray(R, EchoVarVar(GVar[1]), 1);
    end;

    procedure GridIntVar(): array[3] of Variant
    begin
        GH.Seed();
        exit(GH.GridIntVar());
    end;

    procedure LocHVRec(): array[3] of Variant
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        exit(H.ArrVRec());
    end;

    procedure GlobHVRec(): array[3] of Variant
    begin
        GH.Seed();
        exit(GH.ArrVRec());
    end;

    procedure VarHVRec(var H: Codeunit "RAX Holder"): array[3] of Variant
    begin
        exit(H.ArrVRec());
    end;

    procedure BvHVRec(H: Codeunit "RAX Holder"): array[3] of Variant
    begin
        exit(H.ArrVRec());
    end;

    procedure LocHeldVRec(): array[3] of Variant
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        Keep := H;
        exit(H.ArrVRec());
    end;

    procedure NestVRec(): array[3] of Variant
    var
        N: Codeunit "RAX Nest";
    begin
        N.Seed();
        exit(N.ArrVRec());
    end;

    procedure NestNamedVRec() R: array[3] of Variant
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        CopyArray(R, H.ArrVRec(), 1);
    end;

    procedure EchoVarVRec(var A: array[3] of Variant): array[3] of Variant
    begin
        exit(A);
    end;

    procedure GridGlobVRec(): array[3] of Variant
    begin
        GH.Seed();
        GH.RowVRec(GVRec[1]);
        exit(EchoVarVRec(GVRec[1]));
    end;

    procedure GridLocVRec(): array[3] of Variant
    var
        L: array[2, 3] of Variant;
    begin
        GH.Seed();
        GH.RowVRec(L[1]);
        exit(EchoVarVRec(L[1]));
    end;

    procedure GridNamedVRec() R: array[3] of Variant
    begin
        GH.Seed();
        GH.RowVRec(GVRec[1]);
        CopyArray(R, EchoVarVRec(GVRec[1]), 1);
    end;

    procedure GridIntVRec(): array[3] of Variant
    begin
        GH.Seed();
        exit(GH.GridIntVRec());
    end;

    procedure LocHItf(): array[3] of Interface "RAX IBox"
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        exit(H.ArrItf());
    end;

    procedure GlobHItf(): array[3] of Interface "RAX IBox"
    begin
        GH.Seed();
        exit(GH.ArrItf());
    end;

    procedure VarHItf(var H: Codeunit "RAX Holder"): array[3] of Interface "RAX IBox"
    begin
        exit(H.ArrItf());
    end;

    procedure BvHItf(H: Codeunit "RAX Holder"): array[3] of Interface "RAX IBox"
    begin
        exit(H.ArrItf());
    end;

    procedure LocHeldItf(): array[3] of Interface "RAX IBox"
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        Keep := H;
        exit(H.ArrItf());
    end;

    procedure NestItf(): array[3] of Interface "RAX IBox"
    var
        N: Codeunit "RAX Nest";
    begin
        N.Seed();
        exit(N.ArrItf());
    end;

    procedure NestNamedItf() R: array[3] of Interface "RAX IBox"
    var
        H: Codeunit "RAX Holder";
    begin
        H.Seed();
        CopyArray(R, H.ArrItf(), 1);
    end;

    procedure EchoVarItf(var A: array[3] of Interface "RAX IBox"): array[3] of Interface "RAX IBox"
    begin
        exit(A);
    end;

    procedure GridGlobItf(): array[3] of Interface "RAX IBox"
    begin
        GH.Seed();
        GH.RowItf(GItf[1]);
        exit(EchoVarItf(GItf[1]));
    end;

    procedure GridLocItf(): array[3] of Interface "RAX IBox"
    var
        L: array[2, 3] of Interface "RAX IBox";
    begin
        GH.Seed();
        GH.RowItf(L[1]);
        exit(EchoVarItf(L[1]));
    end;

    procedure GridNamedItf() R: array[3] of Interface "RAX IBox"
    begin
        GH.Seed();
        GH.RowItf(GItf[1]);
        CopyArray(R, EchoVarItf(GItf[1]), 1);
    end;

    procedure GridIntItf(): array[3] of Interface "RAX IBox"
    begin
        GH.Seed();
        exit(GH.GridIntItf());
    end;

}
