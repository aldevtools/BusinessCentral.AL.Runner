// PR 11047 review round 9: ClearAll() in the BASE page while a procedure of a page extension holds a global of that
// extension as a MockGraphQuery parameter. ClearAll in a page resets the globals of its page extensions too
// (corpus:"LT CE Page Ext Tests"/ClearAll_InOwnBasePage_ExtensionGlobal). K: 1 the whole global, 2 an element of a
// global array. V: the parameter is by reference. M: a mock object is built first.
page 88462 "NG Base Clear Page"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            field(Res; Res) { ApplicationArea = All; }
            field(Kind; Kind) { ApplicationArea = All; }
            field(ByVar; ByVar) { ApplicationArea = All; }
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
        Kind: Integer;
        ByVar: Boolean;
        Mock: Boolean;

    procedure BaseClearAll()
    begin
        ClearAll();
    end;
}

pageextension 88463 "NG Base Clear Ext" extends "NG Base Clear Page"
{
    actions
    {
        addlast(Processing)
        {
            action(NgGoBase)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    Go();
                end;
            }
        }
    }

    var
        XG: DotNet NgMock;
        XArr: array[2] of DotNet NgMock;

    local procedure Go()
    var
        Lib: Codeunit "NG Alias Lib";
        K: Integer;
        V: Boolean;
        R: Text;
    begin
        K := Kind;
        V := ByVar;
        if Mock then
            if K = 1 then
                Lib.Make(XG, 'A')
            else
                Lib.Make(XArr[1], 'A');
        case true of
            (K = 1) and V:
                R := PVar(XG) + ' after=' + Lib.Desc(XG);
            K = 1:
                R := PVal(XG) + ' after=' + Lib.Desc(XG);
            V:
                R := PVar(XArr[1]) + ' after=' + Lib.Desc(XArr[1]);
            else
                R := PVal(XArr[1]) + ' after=' + Lib.Desc(XArr[1]);
        end;
        Res := R;
    end;

    local procedure PVar(var T: DotNet NgMock): Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        BaseClearAll();
        exit('param=' + Lib.Desc(T));
    end;

    local procedure PVal(T: DotNet NgMock): Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        BaseClearAll();
        exit('param=' + Lib.Desc(T));
    end;
}

codeunit 88464 "NG Base Clear Run"
{
    procedure Run(K: Integer; V: Boolean; M: Boolean): Text
    var
        TP: TestPage "NG Base Clear Page";
    begin
        TP.OpenEdit();
        TP.Kind.SetValue(K);
        TP.ByVar.SetValue(V);
        TP.Mock.SetValue(M);
        TP.NgGoBase.Invoke();
        exit(TP.Res.Value);
    end;
}

// No MockGraphQuery object is built before or in these tests: every row is main's result.
codeunit 88465 "NG Base Clear No Mock Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure B1_ExtGlobal_ClearAllInBasePage_NoMock_AsMain()
    var
        R: Codeunit "NG Base Clear Run";
        P: Codeunit "NG Place Run";
    begin
        P.Expect('param=null after=null', R.Run(1, false, false));
    end;

    [Test]
    procedure B1_ExtGlobal_Var_ClearAllInBasePage_NoMock_AsMain()
    var
        R: Codeunit "NG Base Clear Run";
        P: Codeunit "NG Place Run";
    begin
        P.Expect('param=null after=null', R.Run(1, true, false));
    end;

    [Test]
    procedure B2_ExtGlobalElement_ClearAllInBasePage_NoMock_AsMain()
    var
        R: Codeunit "NG Base Clear Run";
        P: Codeunit "NG Place Run";
    begin
        P.Expect('param=null after=null', R.Run(2, false, false));
    end;

    [Test]
    procedure B2_ExtGlobalElement_Var_ClearAllInBasePage_NoMock_AsMain()
    var
        R: Codeunit "NG Base Clear Run";
        P: Codeunit "NG Place Run";
    begin
        P.Expect('param=null after=null', R.Run(2, true, false));
    end;
}

// A MockGraphQuery object is built in every test: not measured, refused.
codeunit 88466 "NG Base Clear Refused Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure B1_ExtGlobal_ClearAllInBasePage_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Base Clear Run";
        P: Codeunit "NG Place Run";
    begin
        P.Expect('not measured', R.Run(1, false, true));
    end;

    [Test]
    procedure B1_ExtGlobal_Var_ClearAllInBasePage_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Base Clear Run";
        P: Codeunit "NG Place Run";
    begin
        P.Expect('not measured', R.Run(1, true, true));
    end;

    [Test]
    procedure B2_ExtGlobalElement_ClearAllInBasePage_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Base Clear Run";
        P: Codeunit "NG Place Run";
    begin
        P.Expect('not measured', R.Run(2, false, true));
    end;

    [Test]
    procedure B2_ExtGlobalElement_Var_ClearAllInBasePage_Mock_NotMeasured_Refused()
    var
        R: Codeunit "NG Base Clear Run";
        P: Codeunit "NG Place Run";
    begin
        P.Expect('not measured', R.Run(2, true, true));
    end;
}

// Other resets of all globals of an instance while one of its procedures holds a global of it as a MockGraphQuery
// parameter. W: 1 Clear(Rec) in a table procedure, 2 ClearAll in the codeunit whose global holds the running codeunit,
// (3, Run of the report variable that holds the running report, has no test: it does not reset the instance). M: a mock object is built first.
table 88467 "NG Reset Table"
{
    fields
    {
        field(1; K; Integer) { }
    }

    var
        TG: DotNet NgMock;

    procedure Go(M: Boolean): Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        if M then
            Lib.Make(TG, 'A');
        exit(P(TG) + ' after=' + Lib.Desc(TG));
    end;

    local procedure P(T: DotNet NgMock): Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        Clear(Rec);
        exit('param=' + Lib.Desc(T));
    end;
}

codeunit 88468 "NG Reset Held"
{
    var
        G: DotNet NgMock;

    procedure Go(M: Boolean; var Host: Codeunit "NG Reset Host"; W: Integer): Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        if M then
            Lib.Make(G, 'A');
        exit(P(G, Host, W) + ' after=' + Lib.Desc(G));
    end;

    local procedure P(T: DotNet NgMock; var Host: Codeunit "NG Reset Host"; W: Integer): Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        Host.Reset(W);
        exit('param=' + Lib.Desc(T));
    end;
}

report 88469 "NG Reset Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Int; Integer)
        {
            DataItemTableView = where(Number = const(1));
        }
    }

    var
        G: DotNet NgMock;

    procedure Go(M: Boolean; var Host: Codeunit "NG Reset Host"; W: Integer): Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        if M then
            Lib.Make(G, 'A');
        exit(P(G, Host, W) + ' after=' + Lib.Desc(G));
    end;

    local procedure P(T: DotNet NgMock; var Host: Codeunit "NG Reset Host"; W: Integer): Text
    var
        Lib: Codeunit "NG Alias Lib";
    begin
        Host.Reset(W);
        exit('param=' + Lib.Desc(T));
    end;
}

codeunit 88470 "NG Reset Host"
{
    var
        Held: Codeunit "NG Reset Held";
        Rep: Report "NG Reset Report";

    procedure Go(W: Integer; M: Boolean; var Me: Codeunit "NG Reset Host"): Text
    var
        Rec: Record "NG Reset Table";
    begin
        case W of
            1:
                exit(Rec.Go(M));
            2:
                exit(Held.Go(M, Me, W));
            3:
                exit(Rep.Go(M, Me, W));
        end;
    end;

    procedure Reset(W: Integer)
    begin
        if W = 2 then
            ClearAll()
        else
            Rep.Run();
    end;
}

// No MockGraphQuery object is built before or in these tests: every row is main's result.
codeunit 88471 "NG Reset No Mock Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure R1_TableGlobal_ClearRec_NoMock_AsMain()
    var
        H: Codeunit "NG Reset Host";
        P: Codeunit "NG Place Run";
    begin
        P.Expect('param=null after=null', H.Go(1, false, H));
    end;

    [Test]
    procedure R2_HeldCodeunitGlobal_OwnerClearAll_NoMock_AsMain()
    var
        H: Codeunit "NG Reset Host";
        P: Codeunit "NG Place Run";
    begin
        P.Expect('param=null after=null', H.Go(2, false, H));
    end;
}

// A MockGraphQuery object is built in every test.
codeunit 88472 "NG Reset Mock Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure R1_TableGlobal_ClearRec_Mock_NotMeasured_Refused()
    var
        H: Codeunit "NG Reset Host";
        P: Codeunit "NG Place Run";
    begin
        P.Expect('not measured', H.Go(1, true, H));
    end;

    [Test]
    procedure R2_HeldCodeunitGlobal_OwnerClearAll_Mock_NotMeasured_Refused()
    var
        H: Codeunit "NG Reset Host";
        P: Codeunit "NG Place Run";
    begin
        P.Expect('not measured', H.Go(2, true, H));
    end;
}
