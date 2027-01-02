table 50100 "D Row"
{
    DataClassification = CustomerContent;
    fields
    {
        field(1; K; Code[10]) { }
        field(2; A; Text[10]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
    trigger OnInsert()
    var
        O: Record "D Row";
        OT: Record "D Row" temporary;
        Mode: Codeunit "D Mode";
        Keep: Code[10];
    begin
        if Mode.Take('T') then begin
            Keep := Rec.K;
            if (not Mode.PkSame()) and (Mode.Writer() <> 4) then
                Rec.K := 'KX';
            case Mode.Writer() of
                1:
                    Rec.Insert(false);
                2:
                    Rec.Insert(true);
                3:
                    begin
                        if Rec.IsTemporary() then begin
                            OT.Copy(Rec, true);
                            OT.A := 'o';
                            OT.Insert(false);
                            Rec.SystemId := OT.SystemId;
                        end else begin
                            O.K := Rec.K;
                            O.A := 'o';
                            O.Insert(false);
                            Rec.SystemId := O.SystemId;
                        end;
                    end;
                4:
                    begin
                        if Rec.IsTemporary() then begin
                            OT.Copy(Rec, true);
                            OT.Get('K1');
                            Rec.SystemId := OT.SystemId;
                        end else begin
                            O.Get('K1');
                            Rec.SystemId := O.SystemId;
                        end;
                    end;
            end;
            Rec.K := Keep;
            case Mode.Sys() of
                2:
                    Rec.SystemId := CreateGuid();
                3:
                    Clear(Rec.SystemId);
            end;
        end;
    end;
}

tableextension 50101 "D Row Ext" extends "D Row"
{
    trigger OnInsert()
    var
        O: Record "D Row";
        OT: Record "D Row" temporary;
        Mode: Codeunit "D Mode";
        Keep: Code[10];
    begin
        if Mode.Take('E') then begin
            Keep := Rec.K;
            if (not Mode.PkSame()) and (Mode.Writer() <> 4) then
                Rec.K := 'KX';
            case Mode.Writer() of
                1:
                    Rec.Insert(false);
                2:
                    Rec.Insert(true);
                3:
                    begin
                        if Rec.IsTemporary() then begin
                            OT.Copy(Rec, true);
                            OT.A := 'o';
                            OT.Insert(false);
                            Rec.SystemId := OT.SystemId;
                        end else begin
                            O.K := Rec.K;
                            O.A := 'o';
                            O.Insert(false);
                            Rec.SystemId := O.SystemId;
                        end;
                    end;
                4:
                    begin
                        if Rec.IsTemporary() then begin
                            OT.Copy(Rec, true);
                            OT.Get('K1');
                            Rec.SystemId := OT.SystemId;
                        end else begin
                            O.Get('K1');
                            Rec.SystemId := O.SystemId;
                        end;
                    end;
            end;
            Rec.K := Keep;
            case Mode.Sys() of
                2:
                    Rec.SystemId := CreateGuid();
                3:
                    Clear(Rec.SystemId);
            end;
        end;
    end;
}

codeunit 50102 "D Mode"
{
    SingleInstance = true;

    var
        Site: Text;
        W: Integer;
        Pk: Boolean;
        S: Integer;
        St: Integer;
        Pl: Boolean;
        Rn: Boolean;
        G: Boolean;
        L: Text;

    procedure Arm(NewSite: Text; NewW: Integer; NewPk: Boolean; NewS: Integer; NewSt: Integer; NewRn: Boolean; NewG: Boolean)
    begin
        Site := NewSite;
        W := NewW;
        Pk := NewPk;
        S := NewS;
        St := NewSt;
        Pl := NewSite = 'X';
        Rn := NewRn;
        G := NewG;
        L := '';
    end;

    procedure Take(At: Text): Boolean
    begin
        if (At <> Site) or Pl then
            exit(false);
        Site := '';
        exit(true);
    end;

    procedure Writer(): Integer
    begin
        exit(W);
    end;

    procedure PkSame(): Boolean
    begin
        exit(Pk);
    end;

    procedure Sys(): Integer
    begin
        exit(S);
    end;

    procedure State(): Integer
    begin
        exit(St);
    end;

    procedure Plain(): Boolean
    begin
        exit(Pl);
    end;

    procedure Trig(): Boolean
    begin
        exit(Rn);
    end;

    procedure Guard(): Boolean
    begin
        exit(G);
    end;

    procedure Log(T: Text)
    begin
        L += T;
    end;

    procedure All(): Text
    begin
        exit(L);
    end;
}

codeunit 50103 "D Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"D Row", OnBeforeInsertEvent, '', false, false)]
    local procedure BeforeInsert(var Rec: Record "D Row"; RunTrigger: Boolean)
    var
        O: Record "D Row";
        OT: Record "D Row" temporary;
        Mode: Codeunit "D Mode";
        Keep: Code[10];
    begin
        if Mode.Take('S') then begin
            Keep := Rec.K;
            if (not Mode.PkSame()) and (Mode.Writer() <> 4) then
                Rec.K := 'KX';
            case Mode.Writer() of
                1:
                    Rec.Insert(false);
                2:
                    Rec.Insert(true);
                3:
                    begin
                        if Rec.IsTemporary() then begin
                            OT.Copy(Rec, true);
                            OT.A := 'o';
                            OT.Insert(false);
                            Rec.SystemId := OT.SystemId;
                        end else begin
                            O.K := Rec.K;
                            O.A := 'o';
                            O.Insert(false);
                            Rec.SystemId := O.SystemId;
                        end;
                    end;
                4:
                    begin
                        if Rec.IsTemporary() then begin
                            OT.Copy(Rec, true);
                            OT.Get('K1');
                            Rec.SystemId := OT.SystemId;
                        end else begin
                            O.Get('K1');
                            Rec.SystemId := O.SystemId;
                        end;
                    end;
            end;
            Rec.K := Keep;
            case Mode.Sys() of
                2:
                    Rec.SystemId := CreateGuid();
                3:
                    Clear(Rec.SystemId);
            end;
        end;
    end;
}

codeunit 50104 "D Worker"
{
    trigger OnRun()
    var
        R: Record "D Row";
        TR: Record "D Row" temporary;
        O: Record "D Row";
        O2: Record "D Row";
        Mode: Codeunit "D Mode";
        Id1: Guid;
        Id: Guid;
    begin
        if Mode.State() = 4 then begin
        case Mode.State() of
            4:
                begin
                    TR.K := 'K1';
                    TR.A := 'a1';
                    TR.Insert(false);
                    Id1 := TR.SystemId;
                end;
        end;
        if Mode.Plain() then begin
            case Mode.Sys() of
                1:
                    TR.SystemId := Id1;
                2:
                    TR.SystemId := CreateGuid();
                3:
                    Clear(TR.SystemId);
            end;
            if Mode.PkSame() then
                TR.K := 'K1'
            else
                TR.K := 'K9';
            if Mode.Guard() then begin
                if Mode.Sys() = 4 then
                    Mode.Log('ins=' + Format(TR.Insert(Mode.Trig())) + ';')
                else
                    Mode.Log('ins=' + Format(TR.Insert(Mode.Trig(), true)) + ';');
            end else
                if Mode.Sys() = 4 then
                    TR.Insert(Mode.Trig())
                else
                    TR.Insert(Mode.Trig(), true);
        end else begin
            if Mode.PkSame() and (Mode.Writer() = 4) then
                TR.K := 'K1'
            else
                TR.K := 'K9';
            if Mode.Guard() then
                Mode.Log('ins=' + Format(TR.Insert(true)) + ';')
            else
                TR.Insert(true);
        end;
        TR.Reset();
        Id := TR.SystemId;
        if IsNullGuid(Id) then
            Mode.Log('sid=null;');
        if TR.FindSet() then
            repeat
                if TR.SystemId = Id then
                    Mode.Log('*');
                Mode.Log(TR.K + '/' + TR.A + ';');
            until TR.Next() = 0;
        end else begin
        case Mode.State() of
            1:
                R.Get('K1');
            2:
                begin
                    R.SetLoadFields(A);
                    R.Get('K1');
                end;
            3:
                begin
                    O.Get('K1');
                    R.Copy(O);
                end;
            5:
                R.A := 'a9';
        end;
        O2.Get('K1');
        Id1 := O2.SystemId;
        if Mode.Plain() then begin
            case Mode.Sys() of
                1:
                    R.SystemId := Id1;
                2:
                    R.SystemId := CreateGuid();
                3:
                    Clear(R.SystemId);
            end;
            if Mode.PkSame() then
                R.K := 'K1'
            else
                R.K := 'K9';
            if Mode.Guard() then begin
                if Mode.Sys() = 4 then
                    Mode.Log('ins=' + Format(R.Insert(Mode.Trig())) + ';')
                else
                    Mode.Log('ins=' + Format(R.Insert(Mode.Trig(), true)) + ';');
            end else
                if Mode.Sys() = 4 then
                    R.Insert(Mode.Trig())
                else
                    R.Insert(Mode.Trig(), true);
        end else begin
            if Mode.PkSame() and (Mode.Writer() = 4) then
                R.K := 'K1'
            else
                R.K := 'K9';
            if Mode.Guard() then
                Mode.Log('ins=' + Format(R.Insert(true)) + ';')
            else
                R.Insert(true);
        end;
        R.Reset();
        Id := R.SystemId;
        if IsNullGuid(Id) then
            Mode.Log('sid=null;');
        if R.FindSet() then
            repeat
                if R.SystemId = Id then
                    Mode.Log('*');
                Mode.Log(R.K + '/' + R.A + ';');
            until R.Next() = 0;
        end;
    end;
}
