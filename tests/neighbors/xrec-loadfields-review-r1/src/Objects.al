table 50100 "P Row"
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

    trigger OnInsert()
    var
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
        Act: Integer;
    begin
        Act := Mode.At('T.I');
        case Act of
            1:
                begin
                    if xRec.B = '' then;
                    xRec.B := 'Z';
                end;
            2:
                xRec.B := 'Z';
            3:
                xRec := Rec;
            4:
                begin
                    if Rec.B = '' then;
                    xRec := Rec;
                end;
            5:
                begin
                    if Rec.B = '' then;
                    Rec.B := 'W';
                    xRec := Rec;
                end;
            6:
                begin
                    if xRec.B = '' then;
                    xRec := Rec;
                end;
            7:
                Nest.RenameVar(Rec);
            8:
                Rec.Rename('KN');
            9 .. 14:
                Nest.Run(Act, Rec);
        end;
        Log.Site('T.I');
        Log.Put(' x=');
        Log.Put(xRec.K);
        Log.Put('/');
        Log.Put(xRec.A);
        Log.Put('/');
        Log.Put(xRec.B);
        Log.Put(' r=');
        Log.Put(Rec.K);
        Log.Put('/');
        Log.Put(Rec.A);
        Log.Put('/');
        Log.Put(Rec.B);
    end;

    trigger OnDelete()
    var
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
        Act: Integer;
    begin
        Act := Mode.At('T.D');
        case Act of
            1:
                begin
                    if xRec.B = '' then;
                    xRec.B := 'Z';
                end;
            2:
                xRec.B := 'Z';
            3:
                xRec := Rec;
            4:
                begin
                    if Rec.B = '' then;
                    xRec := Rec;
                end;
            5:
                begin
                    if Rec.B = '' then;
                    Rec.B := 'W';
                    xRec := Rec;
                end;
            6:
                begin
                    if xRec.B = '' then;
                    xRec := Rec;
                end;
            7:
                Nest.RenameVar(Rec);
            8:
                Rec.Rename('KN');
            9 .. 14:
                Nest.Run(Act, Rec);
        end;
        Log.Site('T.D');
        Log.Put(' x=');
        Log.Put(xRec.K);
        Log.Put('/');
        Log.Put(xRec.A);
        Log.Put('/');
        Log.Put(xRec.B);
        Log.Put(' r=');
        Log.Put(Rec.K);
        Log.Put('/');
        Log.Put(Rec.A);
        Log.Put('/');
        Log.Put(Rec.B);
    end;

    trigger OnRename()
    var
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
        Act: Integer;
    begin
        Act := Mode.At('T.R');
        case Act of
            1:
                begin
                    if xRec.B = '' then;
                    xRec.B := 'Z';
                end;
            2:
                xRec.B := 'Z';
            3:
                xRec := Rec;
            4:
                begin
                    if Rec.B = '' then;
                    xRec := Rec;
                end;
            5:
                begin
                    if Rec.B = '' then;
                    Rec.B := 'W';
                    xRec := Rec;
                end;
            6:
                begin
                    if xRec.B = '' then;
                    xRec := Rec;
                end;
            7:
                Nest.RenameVar(Rec);
            8:
                Rec.Rename('KN');
            9 .. 14:
                Nest.Run(Act, Rec);
        end;
        Log.Site('T.R');
        Log.Put(' x=');
        Log.Put(xRec.K);
        Log.Put('/');
        Log.Put(xRec.A);
        Log.Put('/');
        Log.Put(xRec.B);
        Log.Put(' r=');
        Log.Put(Rec.K);
        Log.Put('/');
        Log.Put(Rec.A);
        Log.Put('/');
        Log.Put(Rec.B);
    end;

}

tableextension 50101 "P Row Ext" extends "P Row"
{
    trigger OnBeforeInsert()
    var
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
        Act: Integer;
    begin
        Act := Mode.At('E.BI');
        case Act of
            1:
                begin
                    if xRec.B = '' then;
                    xRec.B := 'Z';
                end;
            2:
                xRec.B := 'Z';
            3:
                xRec := Rec;
            4:
                begin
                    if Rec.B = '' then;
                    xRec := Rec;
                end;
            5:
                begin
                    if Rec.B = '' then;
                    Rec.B := 'W';
                    xRec := Rec;
                end;
            6:
                begin
                    if xRec.B = '' then;
                    xRec := Rec;
                end;
            7:
                Nest.RenameVar(Rec);
            8:
                Rec.Rename('KN');
            9 .. 14:
                Nest.Run(Act, Rec);
        end;
        Log.Site('E.BI');
        Log.Put(' x=');
        Log.Put(xRec.K);
        Log.Put('/');
        Log.Put(xRec.A);
        Log.Put('/');
        Log.Put(xRec.B);
        Log.Put(' r=');
        Log.Put(Rec.K);
        Log.Put('/');
        Log.Put(Rec.A);
        Log.Put('/');
        Log.Put(Rec.B);
    end;

    trigger OnInsert()
    var
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
        Act: Integer;
    begin
        Act := Mode.At('E.I');
        case Act of
            1:
                begin
                    if xRec.B = '' then;
                    xRec.B := 'Z';
                end;
            2:
                xRec.B := 'Z';
            3:
                xRec := Rec;
            4:
                begin
                    if Rec.B = '' then;
                    xRec := Rec;
                end;
            5:
                begin
                    if Rec.B = '' then;
                    Rec.B := 'W';
                    xRec := Rec;
                end;
            6:
                begin
                    if xRec.B = '' then;
                    xRec := Rec;
                end;
            7:
                Nest.RenameVar(Rec);
            8:
                Rec.Rename('KN');
            9 .. 14:
                Nest.Run(Act, Rec);
        end;
        Log.Site('E.I');
        Log.Put(' x=');
        Log.Put(xRec.K);
        Log.Put('/');
        Log.Put(xRec.A);
        Log.Put('/');
        Log.Put(xRec.B);
        Log.Put(' r=');
        Log.Put(Rec.K);
        Log.Put('/');
        Log.Put(Rec.A);
        Log.Put('/');
        Log.Put(Rec.B);
    end;

    trigger OnAfterInsert()
    var
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
        Act: Integer;
    begin
        Act := Mode.At('E.AI');
        case Act of
            1:
                begin
                    if xRec.B = '' then;
                    xRec.B := 'Z';
                end;
            2:
                xRec.B := 'Z';
            3:
                xRec := Rec;
            4:
                begin
                    if Rec.B = '' then;
                    xRec := Rec;
                end;
            5:
                begin
                    if Rec.B = '' then;
                    Rec.B := 'W';
                    xRec := Rec;
                end;
            6:
                begin
                    if xRec.B = '' then;
                    xRec := Rec;
                end;
            7:
                Nest.RenameVar(Rec);
            8:
                Rec.Rename('KN');
            9 .. 14:
                Nest.Run(Act, Rec);
        end;
        Log.Site('E.AI');
        Log.Put(' x=');
        Log.Put(xRec.K);
        Log.Put('/');
        Log.Put(xRec.A);
        Log.Put('/');
        Log.Put(xRec.B);
        Log.Put(' r=');
        Log.Put(Rec.K);
        Log.Put('/');
        Log.Put(Rec.A);
        Log.Put('/');
        Log.Put(Rec.B);
    end;

    trigger OnBeforeDelete()
    var
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
        Act: Integer;
    begin
        Act := Mode.At('E.BD');
        case Act of
            1:
                begin
                    if xRec.B = '' then;
                    xRec.B := 'Z';
                end;
            2:
                xRec.B := 'Z';
            3:
                xRec := Rec;
            4:
                begin
                    if Rec.B = '' then;
                    xRec := Rec;
                end;
            5:
                begin
                    if Rec.B = '' then;
                    Rec.B := 'W';
                    xRec := Rec;
                end;
            6:
                begin
                    if xRec.B = '' then;
                    xRec := Rec;
                end;
            7:
                Nest.RenameVar(Rec);
            8:
                Rec.Rename('KN');
            9 .. 14:
                Nest.Run(Act, Rec);
        end;
        Log.Site('E.BD');
        Log.Put(' x=');
        Log.Put(xRec.K);
        Log.Put('/');
        Log.Put(xRec.A);
        Log.Put('/');
        Log.Put(xRec.B);
        Log.Put(' r=');
        Log.Put(Rec.K);
        Log.Put('/');
        Log.Put(Rec.A);
        Log.Put('/');
        Log.Put(Rec.B);
    end;

    trigger OnDelete()
    var
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
        Act: Integer;
    begin
        Act := Mode.At('E.D');
        case Act of
            1:
                begin
                    if xRec.B = '' then;
                    xRec.B := 'Z';
                end;
            2:
                xRec.B := 'Z';
            3:
                xRec := Rec;
            4:
                begin
                    if Rec.B = '' then;
                    xRec := Rec;
                end;
            5:
                begin
                    if Rec.B = '' then;
                    Rec.B := 'W';
                    xRec := Rec;
                end;
            6:
                begin
                    if xRec.B = '' then;
                    xRec := Rec;
                end;
            7:
                Nest.RenameVar(Rec);
            8:
                Rec.Rename('KN');
            9 .. 14:
                Nest.Run(Act, Rec);
        end;
        Log.Site('E.D');
        Log.Put(' x=');
        Log.Put(xRec.K);
        Log.Put('/');
        Log.Put(xRec.A);
        Log.Put('/');
        Log.Put(xRec.B);
        Log.Put(' r=');
        Log.Put(Rec.K);
        Log.Put('/');
        Log.Put(Rec.A);
        Log.Put('/');
        Log.Put(Rec.B);
    end;

    trigger OnAfterDelete()
    var
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
        Act: Integer;
    begin
        Act := Mode.At('E.AD');
        case Act of
            1:
                begin
                    if xRec.B = '' then;
                    xRec.B := 'Z';
                end;
            2:
                xRec.B := 'Z';
            3:
                xRec := Rec;
            4:
                begin
                    if Rec.B = '' then;
                    xRec := Rec;
                end;
            5:
                begin
                    if Rec.B = '' then;
                    Rec.B := 'W';
                    xRec := Rec;
                end;
            6:
                begin
                    if xRec.B = '' then;
                    xRec := Rec;
                end;
            7:
                Nest.RenameVar(Rec);
            8:
                Rec.Rename('KN');
            9 .. 14:
                Nest.Run(Act, Rec);
        end;
        Log.Site('E.AD');
        Log.Put(' x=');
        Log.Put(xRec.K);
        Log.Put('/');
        Log.Put(xRec.A);
        Log.Put('/');
        Log.Put(xRec.B);
        Log.Put(' r=');
        Log.Put(Rec.K);
        Log.Put('/');
        Log.Put(Rec.A);
        Log.Put('/');
        Log.Put(Rec.B);
    end;

    trigger OnBeforeRename()
    var
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
        Act: Integer;
    begin
        Act := Mode.At('E.BR');
        case Act of
            1:
                begin
                    if xRec.B = '' then;
                    xRec.B := 'Z';
                end;
            2:
                xRec.B := 'Z';
            3:
                xRec := Rec;
            4:
                begin
                    if Rec.B = '' then;
                    xRec := Rec;
                end;
            5:
                begin
                    if Rec.B = '' then;
                    Rec.B := 'W';
                    xRec := Rec;
                end;
            6:
                begin
                    if xRec.B = '' then;
                    xRec := Rec;
                end;
            7:
                Nest.RenameVar(Rec);
            8:
                Rec.Rename('KN');
            9 .. 14:
                Nest.Run(Act, Rec);
        end;
        Log.Site('E.BR');
        Log.Put(' x=');
        Log.Put(xRec.K);
        Log.Put('/');
        Log.Put(xRec.A);
        Log.Put('/');
        Log.Put(xRec.B);
        Log.Put(' r=');
        Log.Put(Rec.K);
        Log.Put('/');
        Log.Put(Rec.A);
        Log.Put('/');
        Log.Put(Rec.B);
    end;

    trigger OnRename()
    var
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
        Act: Integer;
    begin
        Act := Mode.At('E.R');
        case Act of
            1:
                begin
                    if xRec.B = '' then;
                    xRec.B := 'Z';
                end;
            2:
                xRec.B := 'Z';
            3:
                xRec := Rec;
            4:
                begin
                    if Rec.B = '' then;
                    xRec := Rec;
                end;
            5:
                begin
                    if Rec.B = '' then;
                    Rec.B := 'W';
                    xRec := Rec;
                end;
            6:
                begin
                    if xRec.B = '' then;
                    xRec := Rec;
                end;
            7:
                Nest.RenameVar(Rec);
            8:
                Rec.Rename('KN');
            9 .. 14:
                Nest.Run(Act, Rec);
        end;
        Log.Site('E.R');
        Log.Put(' x=');
        Log.Put(xRec.K);
        Log.Put('/');
        Log.Put(xRec.A);
        Log.Put('/');
        Log.Put(xRec.B);
        Log.Put(' r=');
        Log.Put(Rec.K);
        Log.Put('/');
        Log.Put(Rec.A);
        Log.Put('/');
        Log.Put(Rec.B);
    end;

    trigger OnAfterRename()
    var
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        Nest: Codeunit "P Nest";
        Act: Integer;
    begin
        Act := Mode.At('E.AR');
        case Act of
            1:
                begin
                    if xRec.B = '' then;
                    xRec.B := 'Z';
                end;
            2:
                xRec.B := 'Z';
            3:
                xRec := Rec;
            4:
                begin
                    if Rec.B = '' then;
                    xRec := Rec;
                end;
            5:
                begin
                    if Rec.B = '' then;
                    Rec.B := 'W';
                    xRec := Rec;
                end;
            6:
                begin
                    if xRec.B = '' then;
                    xRec := Rec;
                end;
            7:
                Nest.RenameVar(Rec);
            8:
                Rec.Rename('KN');
            9 .. 14:
                Nest.Run(Act, Rec);
        end;
        Log.Site('E.AR');
        Log.Put(' x=');
        Log.Put(xRec.K);
        Log.Put('/');
        Log.Put(xRec.A);
        Log.Put('/');
        Log.Put(xRec.B);
        Log.Put(' r=');
        Log.Put(Rec.K);
        Log.Put('/');
        Log.Put(Rec.A);
        Log.Put('/');
        Log.Put(Rec.B);
    end;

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
        Ins: Boolean;
        ActSite: Text;
        ActNo: Integer;

    procedure Arm(NewSetup: Integer; NewIns: Boolean; NewSite: Text; NewAct: Integer)
    begin
        Setup := NewSetup;
        Ins := NewIns;
        ActSite := NewSite;
        ActNo := NewAct;
    end;

    procedure GetSetup(): Integer
    begin
        exit(Setup);
    end;

    procedure GetIns(): Boolean
    begin
        exit(Ins);
    end;

    // The action fires once, so the triggers of a nested statement do not run it again.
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
    procedure RenameVar(var R: Record "P Row")
    begin
        R.Rename('KN');
    end;

    procedure Run(Act: Integer; var R: Record "P Row")
    var
        L: Record "P Row";
        O: Record "P Row";
        Log: Codeunit "P Log";
    begin
        case Act of
            9:
                R.Insert(false);
            10:
                begin
                    L.Copy(R);
                    L.Insert(false);
                end;
            11:
                begin
                    O.Get('K2');
                    L.Copy(O);
                    L.Delete(false);
                end;
            12:
                begin
                    L.SetLoadFields(A);
                    L.Get('K2');
                    L.Delete(false);
                end;
            13:
                begin
                    L.SetLoadFields(A);
                    L.Get('K2');
                    L.K := R.K;
                    L.Insert(false);
                end;
            14:
                R.Delete(false);
        end;
        Log.Site('N ok');
    end;
}

codeunit 50105 "P Worker"
{
    trigger OnRun()
    var
        Mode: Codeunit "P Mode";
        Log: Codeunit "P Log";
        R: Record "P Row";
        O: Record "P Row";
    begin
        case Mode.GetSetup() of
            1:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                end;
            2:
                R.Get('K1');
            3:
                begin
                    O.Get('K1');
                    R.Copy(O);
                end;
            4:
                R.A := 'a9';
        end;
        if Mode.GetIns() then begin
            R.K := 'K9';
            R.Insert(true);
        end else
            R.Delete(true);
        Log.Site('ret');
        Log.Put(' r=');
        Log.Put(R.K);
        Log.Put('/');
        Log.Put(R.A);
        Log.Put('/');
        Log.Put(R.B);
    end;
}
