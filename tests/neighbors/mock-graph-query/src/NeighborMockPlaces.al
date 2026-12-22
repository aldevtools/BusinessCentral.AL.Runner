// Scope: in-scope, OnPrem app (DotNet)
// Neighbors of "which variable of the caller a by-reference MockGraphQuery parameter is": one row per kind of place the
// argument can be x how the callee reaches the variable by its name (1 read, 2 write, 3 ClearAll, 4 read in a procedure
// of the variable's owner, 5 not at all: the callee assigns the parameter only) x whether a MockGraphQuery object was
// built. Written by a generator; own objects only.
codeunit 88450 "NG Place Host"
{
    var
        G: DotNet NgMock;
        Arr: array[2] of DotNet NgMock;

    // K: 1 global, 2 element of a global array (constant index), 3 the same with a variable index, 4 local, 5 element of
    // a local array, 6 a parameter that stands for the global, 7 element of an array parameter that stands for the global
    // array. V: the callee's parameter is written with var.
    procedure Run(K: Integer; O: Integer; M: Boolean; V: Boolean): Text
    var
        Lib: Codeunit "NG Alias Lib";
        L: DotNet NgMock;
        LArr: array[2] of DotNet NgMock;
        I: Integer;
        R: Text;
    begin
        I := 1;
        case K of
            1, 6:
                begin
                    if M then
                        Lib.Make(G, 'A');
                    if K = 6 then
                        R := Q(G, K, O, M, V)
                    else
                        if V then
                            R := PV(G, K, O, M)
                        else
                            R := P(G, K, O, M);
                    exit(R + ' after=' + Lib.Desc(G));
                end;
            2:
                begin
                    if M then
                        Lib.Make(Arr[1], 'A');
                    if V then
                        R := PV(Arr[1], K, O, M)
                    else
                        R := P(Arr[1], K, O, M);
                    exit(R + ' after=' + Lib.Desc(Arr[1]));
                end;
            3:
                begin
                    if M then
                        Lib.Make(Arr[I], 'A');
                    if V then
                        R := PV(Arr[I], K, O, M)
                    else
                        R := P(Arr[I], K, O, M);
                    exit(R + ' after=' + Lib.Desc(Arr[I]));
                end;
            4:
                begin
                    if M then
                        Lib.Make(L, 'A');
                    if V then
                        R := PV(L, K, O, M)
                    else
                        R := P(L, K, O, M);
                    exit(R + ' after=' + Lib.Desc(L));
                end;
            5:
                begin
                    if M then
                        Lib.Make(LArr[1], 'A');
                    if V then
                        R := PV(LArr[1], K, O, M)
                    else
                        R := P(LArr[1], K, O, M);
                    exit(R + ' after=' + Lib.Desc(LArr[1]));
                end;
            7:
                begin
                    if M then
                        Lib.Make(Arr[1], 'A');
                    R := QArr(Arr, K, O, M, V);
                    exit(R + ' after=' + Lib.Desc(Arr[1]));
                end;
        end;
    end;

    local procedure Q(T: DotNet NgMock; K: Integer; O: Integer; M: Boolean; V: Boolean): Text
    begin
        if V then
            exit(PV(T, K, O, M));
        exit(P(T, K, O, M));
    end;

    local procedure QArr(var A: array[2] of DotNet NgMock; K: Integer; O: Integer; M: Boolean; V: Boolean): Text
    begin
        if V then
            exit(PV(A[1], K, O, M));
        exit(P(A[1], K, O, M));
    end;

    local procedure ByName(K: Integer): Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        case K of
            1, 6:
                exit(Lib.Desc(G));
            2, 3, 7:
                exit(Lib.Desc(Arr[1]));
        end;
        exit('none');
    end;

    local procedure WriteByName(K: Integer; M: Boolean)
    var
        Lib: Codeunit "NG Alias Lib";
        E: DotNet NgMock;
    begin
        case K of
            1, 6:
                if M then
                    Lib.Make(G, 'C')
                else
                    G := E;
            2, 3, 7:
                if M then
                    Lib.Make(Arr[1], 'C')
                else
                    Arr[1] := E;
        end;
    end;

    local procedure P(T: DotNet NgMock; K: Integer; O: Integer; M: Boolean) R: Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        case O of
            1:
                begin
                    if M then
                        Lib.Make(T, 'B');
                    R := 'name=' + ByName(K) + ' param=' + Lib.Desc(T);
                end;
            2:
                begin
                    WriteByName(K, M);
                    R := 'param=' + Lib.Desc(T) + ' name=' + ByName(K);
                end;
            3:
                begin
                    ClearAll();
                    R := 'param=' + Lib.Desc(T);
                end;
            4:
                begin
                    if M then
                        Lib.Make(T, 'B');
                    R := 'owner=' + ByName(K) + ' param=' + Lib.Desc(T);
                end;
            5:
                begin
                    if M then
                        Lib.Make(T, 'B');
                    R := 'param=' + Lib.Desc(T);
                end;
        end;
    end;

    local procedure PV(var T: DotNet NgMock; K: Integer; O: Integer; M: Boolean) R: Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        case O of
            1:
                begin
                    if M then
                        Lib.Make(T, 'B');
                    R := 'name=' + ByName(K) + ' param=' + Lib.Desc(T);
                end;
            2:
                begin
                    WriteByName(K, M);
                    R := 'param=' + Lib.Desc(T) + ' name=' + ByName(K);
                end;
            3:
                begin
                    ClearAll();
                    R := 'param=' + Lib.Desc(T);
                end;
            4:
                begin
                    if M then
                        Lib.Make(T, 'B');
                    R := 'owner=' + ByName(K) + ' param=' + Lib.Desc(T);
                end;
            5:
                begin
                    if M then
                        Lib.Make(T, 'B');
                    R := 'param=' + Lib.Desc(T);
                end;
        end;
    end;

}

page 88451 "NG Place Page"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Res; Res) { ApplicationArea = All; }
            field(Kind; Kind) { ApplicationArea = All; }
            field(Op; Op) { ApplicationArea = All; }
            field(Mock; Mock) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
        }
    }

    protected var
        G: DotNet NgMock;
        Arr: array[2] of DotNet NgMock;
        Res: Text;
        Kind: Integer;
        Op: Integer;
        Mock: Boolean;

    procedure OwnerDesc(K: Integer): Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        if K = 8 then
            exit(Lib.Desc(G));
        exit(Lib.Desc(Arr[1]));
    end;
}

// K: 8 a global of the base page, 9 an element of a global array of the base page.
pageextension 88452 "NG Place Page Ext" extends "NG Place Page"
{
    actions
    {
        addlast(Processing)
        {
            action(NgGo)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Go();
                end;
            }
        }
    }

    local procedure Go()
    var
        Lib: Codeunit "NG Alias Lib";
        K: Integer;
        O: Integer;
        M: Boolean;
        R: Text;
    begin
        K := Kind;
        O := Op;
        M := Mock;
        if K = 8 then begin
            if M then
                Lib.Make(G, 'A');
            R := P(G, K, O, M) + ' after=' + Lib.Desc(G);
        end else begin
            if M then
                Lib.Make(Arr[1], 'A');
            R := P(Arr[1], K, O, M) + ' after=' + Lib.Desc(Arr[1]);
        end;
        Res := R;
    end;

    local procedure ByName(K: Integer): Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        if K = 8 then
            exit(Lib.Desc(G));
        exit(Lib.Desc(Arr[1]));
    end;

    local procedure WriteByName(K: Integer; M: Boolean)
    var
        Lib: Codeunit "NG Alias Lib";
        E: DotNet NgMock;
    begin
        if K = 8 then
            if M then
                Lib.Make(G, 'C')
            else
                G := E
        else
            if M then
                Lib.Make(Arr[1], 'C')
            else
                Arr[1] := E;
    end;

    local procedure P(T: DotNet NgMock; K: Integer; O: Integer; M: Boolean) R: Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        case O of
            1:
                begin
                    if M then
                        Lib.Make(T, 'B');
                    R := 'name=' + ByName(K) + ' param=' + Lib.Desc(T);
                end;
            2:
                begin
                    WriteByName(K, M);
                    R := 'param=' + Lib.Desc(T) + ' name=' + ByName(K);
                end;
            3:
                begin
                    ClearAll();
                    R := 'param=' + Lib.Desc(T);
                end;
            4:
                begin
                    if M then
                        Lib.Make(T, 'B');
                    R := 'owner=' + OwnerDesc(K) + ' param=' + Lib.Desc(T);
                end;
            5:
                begin
                    if M then
                        Lib.Make(T, 'B');
                    R := 'param=' + Lib.Desc(T);
                end;
        end;
    end;
}

// K 10: a protected variable of another extension of the page.
page 88453 "NG Place Page Two"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Res; Res) { ApplicationArea = All; }
            field(Op; Op) { ApplicationArea = All; }
            field(Mock; Mock) { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
        }
    }

    protected var
        Res: Text;
        Op: Integer;
        Mock: Boolean;
}

pageextension 88454 "NG Place Ext Owner" extends "NG Place Page Two"
{
    protected var
        XG: DotNet NgMock;

    procedure OwnerDesc(): Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        exit(Lib.Desc(XG));
    end;
}

pageextension 88455 "NG Place Ext User" extends "NG Place Page Two"
{
    actions
    {
        addlast(Processing)
        {
            action(NgGoTwo)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Lib: Codeunit "NG Alias Lib";
                    O: Integer;
                    M: Boolean;
                    R: Text;
                begin
                    O := Op;
                    M := Mock;
                    if M then
                        Lib.Make(XG, 'A');
                    R := P(XG, O, M) + ' after=' + Lib.Desc(XG);
                    Res := R;
                end;
            }
        }
    }

    local procedure P(T: DotNet NgMock; O: Integer; M: Boolean) R: Text
    var
        Lib: Codeunit "NG Alias Lib";
        E: DotNet NgMock;
    begin
        case O of
            1:
                begin
                    if M then
                        Lib.Make(T, 'B');
                    R := 'name=' + Lib.Desc(XG) + ' param=' + Lib.Desc(T);
                end;
            2:
                begin
                    if M then
                        Lib.Make(XG, 'C')
                    else
                        XG := E;
                    R := 'param=' + Lib.Desc(T) + ' name=' + Lib.Desc(XG);
                end;
            3:
                begin
                    ClearAll();
                    R := 'param=' + Lib.Desc(T);
                end;
            4:
                begin
                    if M then
                        Lib.Make(T, 'B');
                    R := 'owner=' + OwnerDesc() + ' param=' + Lib.Desc(T);
                end;
            5:
                begin
                    if M then
                        Lib.Make(T, 'B');
                    R := 'param=' + Lib.Desc(T);
                end;
        end;
    end;
}

// K 11: a protected variable of a table extension, named through another record variable.
table 88456 "NG Place Table"
{
    fields
    {
        field(1; "No."; Integer) { }
    }
    keys
    {
        key(PK; "No.") { }
    }
}

tableextension 88457 "NG Place Table Ext" extends "NG Place Table"
{
    protected var
        TG: DotNet NgMock;
        TG2: DotNet NgMock;

    procedure Run(O: Integer; M: Boolean): Text
    var
        Other: Record "NG Place Table";
        Lib: Codeunit "NG Alias Lib";
        R: Text;
    begin
        if M then
            Lib.Make(Other.TG, 'A');
        R := P(Other.TG, Other, O, M);
        exit(R + ' after=' + Lib.Desc(Other.TG));
    end;

    // Two different protected variables of one record go to two parameters, and both are assigned.
    procedure RunTwo(): Text
    var
        Other: Record "NG Place Table";
        Lib: Codeunit "NG Alias Lib";
    begin
        PTwo(Other.TG, Other.TG2);
        exit('first=' + Lib.Desc(Other.TG) + ' second=' + Lib.Desc(Other.TG2));
    end;

    procedure OwnerDesc(): Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        exit(Lib.Desc(TG));
    end;

    procedure OwnerClearAll()
    begin
        ClearAll();
    end;

    local procedure PTwo(First: DotNet NgMock; Second: DotNet NgMock)
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        Lib.Make(First, 'B');
        Lib.Make(Second, 'C');
    end;

    local procedure P(T: DotNet NgMock; var Other: Record "NG Place Table"; O: Integer; M: Boolean) R: Text
    var
        Lib: Codeunit "NG Alias Lib";
        E: DotNet NgMock;
    begin
        case O of
            1:
                begin
                    if M then
                        Lib.Make(T, 'B');
                    R := 'name=' + Lib.Desc(Other.TG) + ' param=' + Lib.Desc(T);
                end;
            2:
                begin
                    if M then
                        Lib.Make(Other.TG, 'C')
                    else
                        Other.TG := E;
                    R := 'param=' + Lib.Desc(T) + ' name=' + Lib.Desc(Other.TG);
                end;
            3:
                begin
                    Other.OwnerClearAll();
                    R := 'param=' + Lib.Desc(T);
                end;
            4:
                begin
                    if M then
                        Lib.Make(T, 'B');
                    R := 'owner=' + Other.OwnerDesc() + ' param=' + Lib.Desc(T);
                end;
            5:
                begin
                    if M then
                        Lib.Make(T, 'B');
                    R := 'param=' + Lib.Desc(T);
                end;
        end;
    end;
}

codeunit 88458 "NG Place Run"
{
    procedure Expect(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected <%1>, got <%2>', Expected, Actual);
    end;

    procedure Host(K: Integer; O: Integer; M: Boolean; V: Boolean): Text
    var
        H: Codeunit "NG Place Host";
    begin
        exit(H.Run(K, O, M, V));
    end;

    procedure Page(K: Integer; O: Integer; M: Boolean): Text
    var
        TP: TestPage "NG Place Page";
    begin
        TP.OpenEdit();
        TP.Kind.SetValue(K);
        TP.Op.SetValue(O);
        TP.Mock.SetValue(M);
        TP.NgGo.Invoke();
        exit(TP.Res.Value);
    end;

    procedure PageTwo(O: Integer; M: Boolean): Text
    var
        TP: TestPage "NG Place Page Two";
    begin
        TP.OpenEdit();
        TP.Op.SetValue(O);
        TP.Mock.SetValue(M);
        TP.NgGoTwo.Invoke();
        exit(TP.Res.Value);
    end;

    procedure Table(O: Integer; M: Boolean): Text
    var
        Rec: Record "NG Place Table";
    begin
        exit(Rec.Run(O, M));
    end;
}

// No MockGraphQuery object is built before or in these tests: every row is main's result.
codeunit 88459 "NG Place No Mock Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure K01_Global_ReadByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=null param=null after=null', R.Host(1, 1, false, false));
    end;

    [Test]
    procedure K01_Global_WriteByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null name=null after=null', R.Host(1, 2, false, false));
    end;

    [Test]
    procedure K01_Global_ClearAll_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Host(1, 3, false, false));
    end;

    [Test]
    procedure K01_Global_Var_ReadByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=null param=null after=null', R.Host(1, 1, false, true));
    end;

    [Test]
    procedure K01_Global_Var_WriteByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null name=null after=null', R.Host(1, 2, false, true));
    end;

    [Test]
    procedure K01_Global_Var_ClearAll_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Host(1, 3, false, true));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_ReadByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=null param=null after=null', R.Host(2, 1, false, false));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_WriteByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null name=null after=null', R.Host(2, 2, false, false));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_ClearAll_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Host(2, 3, false, false));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_ParamOnly_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Host(2, 5, false, false));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_Var_ReadByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=null param=null after=null', R.Host(2, 1, false, true));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_Var_WriteByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null name=null after=null', R.Host(2, 2, false, true));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_Var_ClearAll_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Host(2, 3, false, true));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_Var_ParamOnly_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Host(2, 5, false, true));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_ReadByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=null param=null after=null', R.Host(3, 1, false, false));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_WriteByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null name=null after=null', R.Host(3, 2, false, false));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_ClearAll_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Host(3, 3, false, false));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_ParamOnly_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Host(3, 5, false, false));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_Var_ReadByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=null param=null after=null', R.Host(3, 1, false, true));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_Var_WriteByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null name=null after=null', R.Host(3, 2, false, true));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_Var_ClearAll_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Host(3, 3, false, true));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_Var_ParamOnly_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Host(3, 5, false, true));
    end;

    [Test]
    procedure K04_Local_ReadByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=none param=null after=null', R.Host(4, 1, false, false));
    end;

    [Test]
    procedure K04_Local_WriteByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null name=none after=null', R.Host(4, 2, false, false));
    end;

    [Test]
    procedure K04_Local_ClearAll_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Host(4, 3, false, false));
    end;

    [Test]
    procedure K05_LocalElement_ReadByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=none param=null after=null', R.Host(5, 1, false, false));
    end;

    [Test]
    procedure K05_LocalElement_WriteByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null name=none after=null', R.Host(5, 2, false, false));
    end;

    [Test]
    procedure K05_LocalElement_ClearAll_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Host(5, 3, false, false));
    end;

    [Test]
    procedure K06_ParameterForTheGlobal_ReadByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=null param=null after=null', R.Host(6, 1, false, false));
    end;

    [Test]
    procedure K06_ParameterForTheGlobal_WriteByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null name=null after=null', R.Host(6, 2, false, false));
    end;

    [Test]
    procedure K06_ParameterForTheGlobal_ClearAll_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Host(6, 3, false, false));
    end;

    [Test]
    procedure K07_ElementOfArrayParameter_ReadByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=null param=null after=null', R.Host(7, 1, false, false));
    end;

    [Test]
    procedure K07_ElementOfArrayParameter_WriteByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null name=null after=null', R.Host(7, 2, false, false));
    end;

    [Test]
    procedure K07_ElementOfArrayParameter_ClearAll_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Host(7, 3, false, false));
    end;

    [Test]
    procedure K07_ElementOfArrayParameter_ParamOnly_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Host(7, 5, false, false));
    end;

    [Test]
    procedure K08_BasePageGlobal_ReadByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=null param=null after=null', R.Page(8, 1, false));
    end;

    [Test]
    procedure K08_BasePageGlobal_WriteByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null name=null after=null', R.Page(8, 2, false));
    end;

    [Test]
    procedure K08_BasePageGlobal_ClearAll_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Page(8, 3, false));
    end;

    [Test]
    procedure K08_BasePageGlobal_ReadInOwner_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('owner=null param=null after=null', R.Page(8, 4, false));
    end;

    [Test]
    procedure K08_BasePageGlobal_ParamOnly_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Page(8, 5, false));
    end;

    [Test]
    procedure K09_BasePageElement_ReadByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=null param=null after=null', R.Page(9, 1, false));
    end;

    [Test]
    procedure K09_BasePageElement_WriteByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null name=null after=null', R.Page(9, 2, false));
    end;

    [Test]
    procedure K09_BasePageElement_ClearAll_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Page(9, 3, false));
    end;

    [Test]
    procedure K09_BasePageElement_ReadInOwner_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('owner=null param=null after=null', R.Page(9, 4, false));
    end;

    [Test]
    procedure K09_BasePageElement_ParamOnly_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Page(9, 5, false));
    end;

    [Test]
    procedure K10_OtherExtensionGlobal_ReadByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=null param=null after=null', R.PageTwo(1, false));
    end;

    [Test]
    procedure K10_OtherExtensionGlobal_WriteByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null name=null after=null', R.PageTwo(2, false));
    end;

    [Test]
    procedure K10_OtherExtensionGlobal_ClearAll_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.PageTwo(3, false));
    end;

    [Test]
    procedure K10_OtherExtensionGlobal_ReadInOwner_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('owner=null param=null after=null', R.PageTwo(4, false));
    end;

    [Test]
    procedure K11_RecordProtectedGlobal_ReadByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=null param=null after=null', R.Table(1, false));
    end;

    [Test]
    procedure K11_RecordProtectedGlobal_WriteByName_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null name=null after=null', R.Table(2, false));
    end;

    [Test]
    procedure K11_RecordProtectedGlobal_ClearAll_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=null after=null', R.Table(3, false));
    end;

    [Test]
    procedure K11_RecordProtectedGlobal_ReadInOwner_NoMock_AsMain()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('owner=null param=null after=null', R.Table(4, false));
    end;

}

// A MockGraphQuery object is built in every test. The rows head serves.
codeunit 88460 "NG Place Mock Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure K01_Global_ReadByName_Mock_OneVariable()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=mock[B] param=mock[B] after=mock[B]', R.Host(1, 1, true, false));
    end;

    [Test]
    procedure K01_Global_WriteByName_Mock_OneVariable()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=mock[C] name=mock[C] after=mock[C]', R.Host(1, 2, true, false));
    end;

    [Test]
    procedure K01_Global_Var_ReadByName_Mock_OneVariable()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=mock[B] param=mock[B] after=mock[B]', R.Host(1, 1, true, true));
    end;

    [Test]
    procedure K01_Global_Var_WriteByName_Mock_OneVariable()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=mock[C] name=mock[C] after=mock[C]', R.Host(1, 2, true, true));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_ParamOnly_Mock_WrittenBack()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=mock[B] after=mock[B]', R.Host(2, 5, true, false));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_Var_ParamOnly_Mock_WrittenBack()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=mock[B] after=mock[B]', R.Host(2, 5, true, true));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_ParamOnly_Mock_WrittenBack()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=mock[B] after=mock[B]', R.Host(3, 5, true, false));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_Var_ParamOnly_Mock_WrittenBack()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=mock[B] after=mock[B]', R.Host(3, 5, true, true));
    end;

    [Test]
    procedure K04_Local_ReadByName_Mock_Copy()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=none param=mock[B] after=mock[B]', R.Host(4, 1, true, false));
    end;

    [Test]
    procedure K04_Local_WriteByName_Mock_Copy()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=mock[A] name=none after=mock[A]', R.Host(4, 2, true, false));
    end;

    [Test]
    procedure K04_Local_ClearAll_Mock_Copy()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=mock[A] after=mock[A]', R.Host(4, 3, true, false));
    end;

    [Test]
    procedure K05_LocalElement_ReadByName_Mock_Copy()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=none param=mock[B] after=mock[B]', R.Host(5, 1, true, false));
    end;

    [Test]
    procedure K05_LocalElement_WriteByName_Mock_Copy()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=mock[A] name=none after=mock[A]', R.Host(5, 2, true, false));
    end;

    [Test]
    procedure K05_LocalElement_ClearAll_Mock_Copy()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=mock[A] after=mock[A]', R.Host(5, 3, true, false));
    end;

    [Test]
    procedure K06_ParameterForTheGlobal_ReadByName_Mock_OneVariable()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('name=mock[B] param=mock[B] after=mock[B]', R.Host(6, 1, true, false));
    end;

    [Test]
    procedure K06_ParameterForTheGlobal_WriteByName_Mock_OneVariable()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=mock[C] name=mock[C] after=mock[C]', R.Host(6, 2, true, false));
    end;

    [Test]
    procedure K08_BasePageGlobal_ParamOnly_Mock_WrittenBack()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=mock[B] after=mock[B]', R.Page(8, 5, true));
    end;

    [Test]
    procedure K09_BasePageElement_ParamOnly_Mock_WrittenBack()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('param=mock[B] after=mock[B]', R.Page(9, 5, true));
    end;

}

// A MockGraphQuery object is built in every test. The rows head refuses: an own codeunit, so that no served row runs
// after a refused one.
codeunit 88461 "NG Place Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure K01_Global_ClearAll_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(1, 3, true, false));
    end;

    [Test]
    procedure K01_Global_Var_ClearAll_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(1, 3, true, true));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_ReadByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(2, 1, true, false));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_WriteByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(2, 2, true, false));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_ClearAll_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(2, 3, true, false));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_Var_ReadByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(2, 1, true, true));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_Var_WriteByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(2, 2, true, true));
    end;

    [Test]
    procedure K02_GlobalElementConstIndex_Var_ClearAll_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(2, 3, true, true));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_ReadByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(3, 1, true, false));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_WriteByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(3, 2, true, false));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_ClearAll_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(3, 3, true, false));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_Var_ReadByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(3, 1, true, true));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_Var_WriteByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(3, 2, true, true));
    end;

    [Test]
    procedure K03_GlobalElementVarIndex_Var_ClearAll_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(3, 3, true, true));
    end;

    [Test]
    procedure K06_ParameterForTheGlobal_ClearAll_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(6, 3, true, false));
    end;

    [Test]
    procedure K07_ElementOfArrayParameter_ReadByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(7, 1, true, false));
    end;

    [Test]
    procedure K07_ElementOfArrayParameter_WriteByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(7, 2, true, false));
    end;

    [Test]
    procedure K07_ElementOfArrayParameter_ClearAll_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(7, 3, true, false));
    end;

    [Test]
    procedure K07_ElementOfArrayParameter_ParamOnly_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Host(7, 5, true, false));
    end;

    [Test]
    procedure K08_BasePageGlobal_ReadByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Page(8, 1, true));
    end;

    [Test]
    procedure K08_BasePageGlobal_WriteByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Page(8, 2, true));
    end;

    [Test]
    procedure K08_BasePageGlobal_ClearAll_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Page(8, 3, true));
    end;

    [Test]
    procedure K08_BasePageGlobal_ReadInOwner_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Page(8, 4, true));
    end;

    [Test]
    procedure K09_BasePageElement_ReadByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Page(9, 1, true));
    end;

    [Test]
    procedure K09_BasePageElement_WriteByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Page(9, 2, true));
    end;

    [Test]
    procedure K09_BasePageElement_ClearAll_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Page(9, 3, true));
    end;

    [Test]
    procedure K09_BasePageElement_ReadInOwner_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Page(9, 4, true));
    end;

    [Test]
    procedure K10_OtherExtensionGlobal_ReadByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.PageTwo(1, true));
    end;

    [Test]
    procedure K10_OtherExtensionGlobal_WriteByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.PageTwo(2, true));
    end;

    [Test]
    procedure K10_OtherExtensionGlobal_ClearAll_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.PageTwo(3, true));
    end;

    [Test]
    procedure K10_OtherExtensionGlobal_ReadInOwner_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.PageTwo(4, true));
    end;

    [Test]
    procedure K11_RecordProtectedGlobal_ReadByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Table(1, true));
    end;

    [Test]
    procedure K11_RecordProtectedGlobal_WriteByName_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Table(2, true));
    end;

    [Test]
    procedure K11_RecordProtectedGlobal_ClearAll_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Table(3, true));
    end;

    [Test]
    procedure K11_RecordProtectedGlobal_ReadInOwner_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Place Run";
    begin
        R.Expect('not measured', R.Table(4, true));
    end;

    [Test]
    procedure K11_TwoProtectedGlobalsOfOneRecord_BothAssigned_EachHoldsItsMock()
    var
        Rec: Record "NG Place Table";
        R: Codeunit "NG Place Run";
    begin
        R.Expect('first=mock[B] second=mock[C]', Rec.RunTwo());
    end;
}
