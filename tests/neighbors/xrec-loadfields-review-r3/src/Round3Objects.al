table 50110 "X Row"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; K; Code[10]) { }
        field(2; A; Text[10]) { }
        field(3; B; Text[10]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
    var
        Mode: Codeunit "X Mode";

    trigger OnInsert()
    begin
        Mode.Put('[T.I r=' + Rec.K + ']');
    end;

    trigger OnModify()
    begin
        Mode.Put('[T.M x=' + xRec.K + '/' + xRec.A + '/' + xRec.B + ' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B + ']');
    end;

    trigger OnDelete()
    var
        O: Record "X Row";
        Nest: Codeunit "X Nest";
    begin
        case Mode.At('T.D') of
            1:
                xRec.Delete(false);
            2:
                xRec.Delete(true);
            3:
                begin
                    xRec.Get('K4');
                    xRec.Delete(false);
                end;
            4:
                begin
                    xRec.Get('K4');
                    xRec.Delete(true);
                end;
            5:
                xRec.FindFirst();
            6:
                xRec.FindSet();
            7:
                begin
                    xRec.B := 'M';
                    xRec.Modify(true);
                end;
            8:
                Nest.ModifyTrueVal(xRec);
            9:
                Nest.ModifyTrueVar(xRec);
            10:
                Clear(xRec);
            11:
                begin
                    Clear(xRec);
                    xRec.B := 'c';
                end;
            12:
                begin
                    Clear(xRec);
                    xRec.SetRange(A, 'a1');
                end;
            13:
                begin
                    O.K := 'K7';
                    O.Insert(true);
                    xRec.B := 'N';
                    xRec.Modify(false);
                end;
        end;
        Mode.Put('[T.D x=' + xRec.K + '/' + xRec.A + '/' + xRec.B + ' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B + ']');
    end;

}

tableextension 50111 "X Row Ext" extends "X Row"
{
    var
        ModeE: Codeunit "X Mode";

    trigger OnBeforeModify()
    begin
        ModeE.Put('[E.BM x=' + xRec.K + '/' + xRec.A + '/' + xRec.B + ' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B + ']');
    end;

    trigger OnBeforeDelete()
    var
        O: Record "X Row";
        Nest: Codeunit "X Nest";
    begin
        case ModeE.At('E.BD') of
            1:
                xRec.Delete(false);
            2:
                xRec.Delete(true);
            3:
                begin
                    xRec.Get('K4');
                    xRec.Delete(false);
                end;
            4:
                begin
                    xRec.Get('K4');
                    xRec.Delete(true);
                end;
            5:
                xRec.FindFirst();
            6:
                xRec.FindSet();
            7:
                begin
                    xRec.B := 'M';
                    xRec.Modify(true);
                end;
            8:
                Nest.ModifyTrueVal(xRec);
            9:
                Nest.ModifyTrueVar(xRec);
            10:
                Clear(xRec);
            11:
                begin
                    Clear(xRec);
                    xRec.B := 'c';
                end;
            12:
                begin
                    Clear(xRec);
                    xRec.SetRange(A, 'a1');
                end;
            13:
                begin
                    O.K := 'K7';
                    O.Insert(true);
                    xRec.B := 'N';
                    xRec.Modify(false);
                end;
        end;
        ModeE.Put('[E.BD x=' + xRec.K + '/' + xRec.A + '/' + xRec.B + ' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B + ']');
    end;

    trigger OnDelete()
    begin
        ModeE.Put('[E.D x=' + xRec.K + '/' + xRec.A + '/' + xRec.B + ' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B + ']');
    end;

    trigger OnAfterDelete()
    begin
        ModeE.Put('[E.AD x=' + xRec.K + '/' + xRec.A + '/' + xRec.B + ' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B + ']');
    end;

}

table 50112 "X Uni"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; K; Code[10]) { }
        field(2; U; Code[10]) { }
        field(3; A; Text[10]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
        key(UK; U) { Unique = true; }
    }

    trigger OnInsert()
    var
        Mode: Codeunit "X Mode";
        O: Record "X Uni";
    begin
        case Mode.At('U.I') of
            1:
                begin
                    O.Get(Mode.IdOf());
                    Rec.SystemId := O.SystemId;
                end;
            // Rec becomes a stored row: its primary key and its SystemId are both taken (al-runner issue 11188).
            2:
                begin
                    Rec.Get(Mode.IdOf());
                    Rec.Modify();
                end;
        end;
    end;
}

codeunit 50113 "X Mode"
{
    SingleInstance = true;

    var
        Setup: Integer;
        ActSite: Text;
        ActNo: Integer;
        IdRow: Code[10];
        NewK: Code[10];
        NewU: Code[10];
        Guard: Boolean;
        Lines: Text;

    procedure Arm(NewSetup: Integer; NewSite: Text; NewAct: Integer)
    begin
        Setup := NewSetup;
        ActSite := NewSite;
        ActNo := NewAct;
        Lines := '';
    end;

    procedure ArmUni(K: Code[10]; U: Code[10]; Id: Code[10]; G: Boolean)
    begin
        NewK := K;
        NewU := U;
        IdRow := Id;
        Guard := G;
    end;

    procedure GetSetup(): Integer
    begin
        exit(Setup);
    end;

    procedure IdOf(): Code[10]
    begin
        exit(IdRow);
    end;

    procedure K(): Code[10]
    begin
        exit(NewK);
    end;

    procedure U(): Code[10]
    begin
        exit(NewU);
    end;

    procedure Guarded(): Boolean
    begin
        exit(Guard);
    end;

    procedure At(Site: Text): Integer
    var
        N: Integer;
    begin
        if Site <> ActSite then
            exit(0);
        N := ActNo;
        ActNo := 0;
        exit(N);
    end;

    procedure Put(T: Text)
    begin
        Lines += T;
    end;

    procedure All(): Text
    begin
        exit(Lines);
    end;
}

codeunit 50114 "X Nest"
{
    procedure ModifyTrueVar(var R: Record "X Row")
    begin
        R.B := 'M';
        R.Modify(true);
    end;

    procedure ModifyTrueVal(R: Record "X Row")
    begin
        R.B := 'N';
        R.Modify(true);
    end;
}

codeunit 50115 "X Worker"
{
    trigger OnRun()
    var
        Mode: Codeunit "X Mode";
        R: Record "X Row";
        O: Record "X Row";
        U: Record "X Uni";
        S: Record "X Uni";
        G: Guid;
        Ok: Boolean;
    begin
        case Mode.GetSetup() of
            1:
                begin
                    R.Get('K1');
                    R.Delete(true);
                end;
            2:
                begin
                    R.SetRange(K, 'K1', 'K2');
                    R.DeleteAll(true);
                    Mode.Put(' f=' + R.GetFilters());
                end;
            // A partial record whose row another variable replaced, with and without a SystemId assigned to the buffer.
            20, 21, 22, 23:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    G := CreateGuid();
                    if Mode.GetSetup() in [21, 22, 23] then
                        R.SystemId := G;
                    if Mode.GetSetup() in [20, 22, 23] then begin
                        O.Get('K1');
                        O.Delete(false);
                        O.B := 'NB';
                        if Mode.GetSetup() = 22 then begin
                            O.SystemId := G;
                            O.Insert(false, true);
                        end else
                            O.Insert(false);
                    end;
                    Mode.Put(' B=' + R.B);
                end;
            // An Insert whose primary key, SystemId and secondary unique value may each be taken.
            30, 31:
                begin
                    U.K := Mode.K();
                    U.U := Mode.U();
                    U.A := 'new';
                    if Mode.GetSetup() = 30 then begin
                        S.Get(Mode.IdOf());
                        U.SystemId := S.SystemId;
                        if Mode.Guarded() then
                            Mode.Put(' ins=' + Format(U.Insert(true, true)))
                        else
                            U.Insert(true, true);
                    end else
                        if Mode.Guarded() then
                            Mode.Put(' ins=' + Format(U.Insert(true)))
                        else
                            U.Insert(true);
                    S.Get('K1');
                    Mode.Put(' same1=' + Format(U.SystemId = S.SystemId));
                    S.Get('K2');
                    Mode.Put(' same2=' + Format(U.SystemId = S.SystemId));
                end;
            // An Insert as the last statement of an asserterror, in its statement form and with its answer used.
            32, 33:
                begin
                    U.K := Mode.K();
                    U.U := Mode.U();
                    U.A := 'new';
                    if Mode.GetSetup() = 32 then
                        asserterror U.Insert(true)
                    else
                        asserterror Ok := U.Insert(true);
                    Mode.Put(' after ok=' + Format(Ok));
                end;
        end;
    end;
}
