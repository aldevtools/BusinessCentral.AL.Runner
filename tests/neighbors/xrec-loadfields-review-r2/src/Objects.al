table 50100 "P Row"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; K; Code[10]) { }
        field(2; A; Text[10]) { }
        field(3; B; Text[10]) { }
        field(4; C; Text[10]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }

    procedure SetB(V: Text[10])
    begin
        B := V;
    end;

    trigger OnInsert()
    var
        O: Record "P Row";
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
    begin
        case Mode.At('T.I') of
            1:
                xRec.B := 'Z';
            2:
                xRec := Rec;
            3:
                xRec.Get('K4');
            4:
                xRec.Init();
            5:
                Clear(xRec);
            6:
                xRec.SetLoadFields(A);
            7:
                begin
                    xRec.SetLoadFields(A);
                    xRec.Get('K4');
                end;
            8:
                begin
                    O.Get('K4');
                    xRec.TransferFields(O);
                end;
            9:
                xRec.Validate(B, 'V');
            10:
                Nest.WriteVar(xRec);
            11:
                Nest.WriteVal(xRec);
            12:
                xRec.SetB('T');
            13:
                Nest.ModifyVar(xRec);
            14:
                Nest.ModifyVal(xRec);
        end;
        Log.Site('T.I');
        if Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
        Log.Put(' x=' + xRec.K);
        Log.Put('/' + xRec.A);
        Log.Put('/' + xRec.B);
        if not Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
    end;

    trigger OnDelete()
    var
        O: Record "P Row";
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
    begin
        case Mode.At('T.D') of
            1:
                xRec.B := 'Z';
            2:
                xRec := Rec;
            3:
                xRec.Get('K4');
            4:
                xRec.Init();
            5:
                Clear(xRec);
            6:
                xRec.SetLoadFields(A);
            7:
                begin
                    xRec.SetLoadFields(A);
                    xRec.Get('K4');
                end;
            8:
                begin
                    O.Get('K4');
                    xRec.TransferFields(O);
                end;
            9:
                xRec.Validate(B, 'V');
            10:
                Nest.WriteVar(xRec);
            11:
                Nest.WriteVal(xRec);
            12:
                xRec.SetB('T');
            13:
                Nest.ModifyVar(xRec);
            14:
                Nest.ModifyVal(xRec);
        end;
        Log.Site('T.D');
        if Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
        Log.Put(' x=' + xRec.K);
        Log.Put('/' + xRec.A);
        Log.Put('/' + xRec.B);
        if not Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
    end;

}

tableextension 50101 "P Row Ext" extends "P Row"
{
    trigger OnBeforeInsert()
    var
        O: Record "P Row";
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
    begin
        case Mode.At('E.BI') of
            1:
                xRec.B := 'Z';
            2:
                xRec := Rec;
            3:
                xRec.Get('K4');
            4:
                xRec.Init();
            5:
                Clear(xRec);
            6:
                xRec.SetLoadFields(A);
            7:
                begin
                    xRec.SetLoadFields(A);
                    xRec.Get('K4');
                end;
            8:
                begin
                    O.Get('K4');
                    xRec.TransferFields(O);
                end;
            9:
                xRec.Validate(B, 'V');
            10:
                Nest.WriteVar(xRec);
            11:
                Nest.WriteVal(xRec);
            12:
                xRec.SetB('T');
            13:
                Nest.ModifyVar(xRec);
            14:
                Nest.ModifyVal(xRec);
        end;
        Log.Site('E.BI');
        if Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
        Log.Put(' x=' + xRec.K);
        Log.Put('/' + xRec.A);
        Log.Put('/' + xRec.B);
        if not Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
    end;

    trigger OnInsert()
    var
        O: Record "P Row";
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
    begin
        case Mode.At('E.I') of
            1:
                xRec.B := 'Z';
            2:
                xRec := Rec;
            3:
                xRec.Get('K4');
            4:
                xRec.Init();
            5:
                Clear(xRec);
            6:
                xRec.SetLoadFields(A);
            7:
                begin
                    xRec.SetLoadFields(A);
                    xRec.Get('K4');
                end;
            8:
                begin
                    O.Get('K4');
                    xRec.TransferFields(O);
                end;
            9:
                xRec.Validate(B, 'V');
            10:
                Nest.WriteVar(xRec);
            11:
                Nest.WriteVal(xRec);
            12:
                xRec.SetB('T');
            13:
                Nest.ModifyVar(xRec);
            14:
                Nest.ModifyVal(xRec);
        end;
        Log.Site('E.I');
        if Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
        Log.Put(' x=' + xRec.K);
        Log.Put('/' + xRec.A);
        Log.Put('/' + xRec.B);
        if not Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
    end;

    trigger OnAfterInsert()
    var
        O: Record "P Row";
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
    begin
        case Mode.At('E.AI') of
            1:
                xRec.B := 'Z';
            2:
                xRec := Rec;
            3:
                xRec.Get('K4');
            4:
                xRec.Init();
            5:
                Clear(xRec);
            6:
                xRec.SetLoadFields(A);
            7:
                begin
                    xRec.SetLoadFields(A);
                    xRec.Get('K4');
                end;
            8:
                begin
                    O.Get('K4');
                    xRec.TransferFields(O);
                end;
            9:
                xRec.Validate(B, 'V');
            10:
                Nest.WriteVar(xRec);
            11:
                Nest.WriteVal(xRec);
            12:
                xRec.SetB('T');
            13:
                Nest.ModifyVar(xRec);
            14:
                Nest.ModifyVal(xRec);
        end;
        Log.Site('E.AI');
        if Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
        Log.Put(' x=' + xRec.K);
        Log.Put('/' + xRec.A);
        Log.Put('/' + xRec.B);
        if not Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
    end;

    trigger OnBeforeDelete()
    var
        O: Record "P Row";
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
    begin
        case Mode.At('E.BD') of
            1:
                xRec.B := 'Z';
            2:
                xRec := Rec;
            3:
                xRec.Get('K4');
            4:
                xRec.Init();
            5:
                Clear(xRec);
            6:
                xRec.SetLoadFields(A);
            7:
                begin
                    xRec.SetLoadFields(A);
                    xRec.Get('K4');
                end;
            8:
                begin
                    O.Get('K4');
                    xRec.TransferFields(O);
                end;
            9:
                xRec.Validate(B, 'V');
            10:
                Nest.WriteVar(xRec);
            11:
                Nest.WriteVal(xRec);
            12:
                xRec.SetB('T');
            13:
                Nest.ModifyVar(xRec);
            14:
                Nest.ModifyVal(xRec);
        end;
        Log.Site('E.BD');
        if Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
        Log.Put(' x=' + xRec.K);
        Log.Put('/' + xRec.A);
        Log.Put('/' + xRec.B);
        if not Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
    end;

    trigger OnDelete()
    var
        O: Record "P Row";
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
    begin
        case Mode.At('E.D') of
            1:
                xRec.B := 'Z';
            2:
                xRec := Rec;
            3:
                xRec.Get('K4');
            4:
                xRec.Init();
            5:
                Clear(xRec);
            6:
                xRec.SetLoadFields(A);
            7:
                begin
                    xRec.SetLoadFields(A);
                    xRec.Get('K4');
                end;
            8:
                begin
                    O.Get('K4');
                    xRec.TransferFields(O);
                end;
            9:
                xRec.Validate(B, 'V');
            10:
                Nest.WriteVar(xRec);
            11:
                Nest.WriteVal(xRec);
            12:
                xRec.SetB('T');
            13:
                Nest.ModifyVar(xRec);
            14:
                Nest.ModifyVal(xRec);
        end;
        Log.Site('E.D');
        if Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
        Log.Put(' x=' + xRec.K);
        Log.Put('/' + xRec.A);
        Log.Put('/' + xRec.B);
        if not Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
    end;

    trigger OnAfterDelete()
    var
        O: Record "P Row";
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
    begin
        case Mode.At('E.AD') of
            1:
                xRec.B := 'Z';
            2:
                xRec := Rec;
            3:
                xRec.Get('K4');
            4:
                xRec.Init();
            5:
                Clear(xRec);
            6:
                xRec.SetLoadFields(A);
            7:
                begin
                    xRec.SetLoadFields(A);
                    xRec.Get('K4');
                end;
            8:
                begin
                    O.Get('K4');
                    xRec.TransferFields(O);
                end;
            9:
                xRec.Validate(B, 'V');
            10:
                Nest.WriteVar(xRec);
            11:
                Nest.WriteVal(xRec);
            12:
                xRec.SetB('T');
            13:
                Nest.ModifyVar(xRec);
            14:
                Nest.ModifyVal(xRec);
        end;
        Log.Site('E.AD');
        if Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
        Log.Put(' x=' + xRec.K);
        Log.Put('/' + xRec.A);
        Log.Put('/' + xRec.B);
        if not Mode.RecFirst() then
            Log.Put(' r=' + Rec.K + '/' + Rec.A + '/' + Rec.B);
    end;

}

table 50107 "P Plain"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; K; Code[10]) { }
        field(2; A; Text[10]) { }
        field(3; B; Text[10]) { }
        field(4; C; Text[10]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

codeunit 50102 "P Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];

    procedure Reset()
    begin
        Clear(Lines);
    end;

    procedure Site(Name: Text)
    begin
        Lines.Add(Name);
    end;

    procedure Put(Value: Text)
    begin
        Lines.Set(Lines.Count(), Lines.Get(Lines.Count()) + Value);
    end;

    procedure All(): Text
    var
        L: Text;
        R: Text;
    begin
        foreach L in Lines do
            R += L + ';';
        exit(R);
    end;
}

codeunit 50103 "P Mode"
{
    SingleInstance = true;

    var
        Setup: Integer;
        ActSite: Text;
        ActNo: Integer;
        RFirst: Boolean;

    procedure Arm(NewSetup: Integer; NewSite: Text; NewAct: Integer; NewRFirst: Boolean)
    begin
        Setup := NewSetup;
        ActSite := NewSite;
        ActNo := NewAct;
        RFirst := NewRFirst;
    end;

    procedure GetSetup(): Integer
    begin
        exit(Setup);
    end;

    procedure RecFirst(): Boolean
    begin
        exit(RFirst);
    end;

    // The action fires once: at the first row of a DeleteAll, and not again in a nested statement.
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
}

codeunit 50104 "P Nest"
{
    procedure WriteVar(var R: Record "P Row")
    begin
        R.B := 'P';
    end;

    procedure WriteVal(R: Record "P Row")
    begin
        R.B := 'Q';
    end;

    procedure ModifyVar(var R: Record "P Row")
    begin
        R.B := 'M';
        R.Modify(false);
    end;

    procedure ModifyVal(R: Record "P Row")
    begin
        R.B := 'N';
        R.Modify(false);
    end;
}

codeunit 50105 "P Worker"
{
    trigger OnRun()
    var
        Mode: Codeunit "P Mode";
        R: Record "P Row";
        P: Record "P Plain";
    begin
        case Mode.GetSetup() of
            // Delete(true): partial, whole.
            1:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.Delete(true);
                    Ret(R.K, R.A, R.B);
                end;
            2:
                begin
                    R.Get('K1');
                    R.Delete(true);
                    Ret(R.K, R.A, R.B);
                end;
            // Insert(true): partial under a new key, fresh.
            3:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.K := 'K9';
                    R.Insert(true);
                    Ret(R.K, R.A, R.B);
                end;
            4:
                begin
                    R.K := 'K9';
                    R.A := 'a9';
                    R.Insert(true);
                    Ret(R.K, R.A, R.B);
                end;
            // DeleteAll(true): one row, three rows.
            5:
                begin
                    R.SetRange(K, 'K1');
                    R.DeleteAll(true);
                    Ret(R.K, R.A, R.B);
                end;
            6:
                begin
                    R.SetRange(K, 'K1', 'K3');
                    R.DeleteAll(true);
                    Ret(R.K, R.A, R.B);
                end;
            // Insert(false) and Delete(false) of a partial record: no trigger runs.
            7:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.K := 'K9';
                    R.Insert(false);
                    Ret(R.K, R.A, R.B);
                end;
            8:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.Delete(false);
                    Ret(R.K, R.A, R.B);
                end;
            // Load model, Delete(true) of a partial record.
            9:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    OtherA('K1');
                    R.Delete(true);
                    Ret(R.K, R.A, R.B);
                end;
            10:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    OtherB('K1');
                    R.Delete(true);
                    Ret(R.K, R.A, R.B);
                end;
            11:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.C := 'NC';
                    R.Delete(true);
                    Ret(R.K, R.A, R.B);
                end;
            12:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.A := 'NA';
                    R.Delete(true);
                    Ret(R.K, R.A, R.B);
                end;
            // Delete after Init or under another key.
            13:
                begin
                    R.Get('K1');
                    R.Init();
                    R.K := 'K2';
                    R.Delete(true);
                    Ret(R.K, R.A, R.B);
                end;
            14:
                begin
                    R.Get('K1');
                    R.K := 'K2';
                    R.Delete(true);
                    Ret(R.K, R.A, R.B);
                end;
            15:
                begin
                    R.Get('K1');
                    R.Init();
                    R.Delete(true);
                    Ret(R.K, R.A, R.B);
                end;
            16:
                begin
                    R.K := 'K2';
                    R.Delete(true);
                    Ret(R.K, R.A, R.B);
                end;
            17:
                begin
                    R.Get('K1');
                    R.Init();
                    R.K := 'K2';
                    R.Delete(false);
                    Ret(R.K, R.A, R.B);
                end;
            18:
                begin
                    R.Get('K1');
                    R.K := 'K2';
                    R.Delete(false);
                    Ret(R.K, R.A, R.B);
                end;
            19:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.Init();
                    R.K := 'K2';
                    R.Delete(true);
                    Ret(R.K, R.A, R.B);
                end;
            // A plain partial record outside any trigger: table with triggers (20..), table with none (40..).
            20:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.K := 'K9';
                    Ret(R.K, R.A, R.B);
                end;
            21:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.K := 'K9';
                    R.SystemId := CreateGuid();
                    Ret(R.K, R.A, R.B);
                end;
            22:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.SystemId := CreateGuid();
                    Ret(R.K, R.A, R.B);
                end;
            23:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.K := 'K4';
                    Ret(R.K, R.A, R.B);
                end;
            24:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.K := 'K9';
                    R.Insert(true);
                    Ret(R.K, R.A, R.B);
                end;
            25:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.K := 'K9';
                    R.Insert(false);
                    Ret(R.K, R.A, R.B);
                end;
            26:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.K := 'K9';
                    R.SystemId := CreateGuid();
                    R.Insert(true, true);
                    Ret(R.K, R.A, R.B);
                end;
            27:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.K := 'K9';
                    R.SystemId := CreateGuid();
                    R.Insert(false, true);
                    Ret(R.K, R.A, R.B);
                end;
            28:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.K := 'K9';
                    OtherB('K1');
                    Ret(R.K, R.A, R.B);
                end;
            29:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.K := 'K9';
                    R.Insert(true);
                    OtherB('K1');
                    Ret(R.K, R.A, R.B);
                end;
            30:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.K := 'K9';
                    R.Insert(false);
                    OtherB('K1');
                    Ret(R.K, R.A, R.B);
                end;
            31:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    OtherB('K1');
                    Ret(R.K, R.A, R.B);
                end;
            32:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    OtherA('K1');
                    Ret(R.K, R.A, R.B);
                end;
            33:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.Delete(false);
                    Ret(R.K, R.A, R.B);
                end;
            34:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                    R.C := 'NC';
                    R.Delete(false);
                    Ret(R.K, R.A, R.B);
                end;
            40:
                begin
                    P.SetLoadFields(A);
                    P.Get('K1');
                    P.K := 'K9';
                    Ret(P.K, P.A, P.B);
                end;
            41:
                begin
                    P.SetLoadFields(A);
                    P.Get('K1');
                    P.K := 'K9';
                    P.SystemId := CreateGuid();
                    Ret(P.K, P.A, P.B);
                end;
            42:
                begin
                    P.SetLoadFields(A);
                    P.Get('K1');
                    P.SystemId := CreateGuid();
                    Ret(P.K, P.A, P.B);
                end;
            43:
                begin
                    P.SetLoadFields(A);
                    P.Get('K1');
                    P.K := 'K4';
                    Ret(P.K, P.A, P.B);
                end;
            44:
                begin
                    P.SetLoadFields(A);
                    P.Get('K1');
                    P.K := 'K9';
                    P.Insert(true);
                    Ret(P.K, P.A, P.B);
                end;
            45:
                begin
                    P.SetLoadFields(A);
                    P.Get('K1');
                    P.K := 'K9';
                    P.Insert(false);
                    Ret(P.K, P.A, P.B);
                end;
            46:
                begin
                    P.SetLoadFields(A);
                    P.Get('K1');
                    P.K := 'K9';
                    P.SystemId := CreateGuid();
                    P.Insert(true, true);
                    Ret(P.K, P.A, P.B);
                end;
            47:
                begin
                    P.SetLoadFields(A);
                    P.Get('K1');
                    P.K := 'K9';
                    P.SystemId := CreateGuid();
                    P.Insert(false, true);
                    Ret(P.K, P.A, P.B);
                end;
            48:
                begin
                    P.SetLoadFields(A);
                    P.Get('K1');
                    P.K := 'K9';
                    OtherB('K1');
                    Ret(P.K, P.A, P.B);
                end;
            49:
                begin
                    P.SetLoadFields(A);
                    P.Get('K1');
                    P.K := 'K9';
                    P.Insert(true);
                    OtherB('K1');
                    Ret(P.K, P.A, P.B);
                end;
            50:
                begin
                    P.SetLoadFields(A);
                    P.Get('K1');
                    P.K := 'K9';
                    P.Insert(false);
                    OtherB('K1');
                    Ret(P.K, P.A, P.B);
                end;
            51:
                begin
                    P.SetLoadFields(A);
                    P.Get('K1');
                    OtherB('K1');
                    Ret(P.K, P.A, P.B);
                end;
            52:
                begin
                    P.SetLoadFields(A);
                    P.Get('K1');
                    OtherA('K1');
                    Ret(P.K, P.A, P.B);
                end;
            53:
                begin
                    P.SetLoadFields(A);
                    P.Get('K1');
                    P.Delete(false);
                    Ret(P.K, P.A, P.B);
                end;
            54:
                begin
                    P.SetLoadFields(A);
                    P.Get('K1');
                    P.C := 'NC';
                    P.Delete(false);
                    Ret(P.K, P.A, P.B);
                end;
        end;
    end;

    local procedure Ret(K: Text; A: Text; B: Text)
    var
        Log: Codeunit "P Log";
    begin
        Log.Site('ret r=' + K + '/' + A + '/' + B);
    end;

    local procedure OtherA(RowKey: Code[10])
    var
        O: Record "P Row";
        Q: Record "P Plain";
    begin
        O.Get(RowKey);
        O.A := 'oa';
        O.Modify(false);
        Q.Get(RowKey);
        Q.A := 'oa';
        Q.Modify(false);
    end;

    local procedure OtherB(RowKey: Code[10])
    var
        O: Record "P Row";
        Q: Record "P Plain";
    begin
        O.Get(RowKey);
        O.B := 'ob';
        O.Modify(false);
        Q.Get(RowKey);
        Q.B := 'ob';
        Q.Modify(false);
    end;
}
