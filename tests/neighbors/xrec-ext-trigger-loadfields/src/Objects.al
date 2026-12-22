table 52450 "NXL Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; A; Text[30]) { }
        field(3; B; Text[30]) { }
    }

    keys
    {
        key(PK; K) { Clustered = true; }
    }

    trigger OnInsert()
    var
        Log: Codeunit "NXL Log";
    begin
        Log.Inline('T.I', Rec.K, Rec.A, Rec.B, xRec.K, xRec.A, xRec.B);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NXL Log";
    begin
        Log.Inline('T.D', Rec.K, Rec.A, Rec.B, xRec.K, xRec.A, xRec.B);
    end;
}

tableextension 52451 "NXL Row Ext" extends "NXL Row"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXL Log";
    begin
        Log.Inline('E.BI', Rec.K, Rec.A, Rec.B, xRec.K, xRec.A, xRec.B);
    end;

    trigger OnInsert()
    var
        Log: Codeunit "NXL Log";
    begin
        Log.Inline('E.I', Rec.K, Rec.A, Rec.B, xRec.K, xRec.A, xRec.B);
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NXL Log";
    begin
        Log.Inline('E.AI', Rec.K, Rec.A, Rec.B, xRec.K, xRec.A, xRec.B);
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "NXL Log";
    begin
        Log.Inline('E.BD', Rec.K, Rec.A, Rec.B, xRec.K, xRec.A, xRec.B);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NXL Log";
    begin
        Log.Inline('E.D', Rec.K, Rec.A, Rec.B, xRec.K, xRec.A, xRec.B);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NXL Log";
    begin
        Log.Inline('E.AD', Rec.K, Rec.A, Rec.B, xRec.K, xRec.A, xRec.B);
    end;
}

codeunit 52454 "NXL Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];

    procedure Reset()
    begin
        Clear(Lines);
    end;

    procedure Inline(Where: Text; RK: Code[20]; RA: Text; RB: Text; XK: Code[20]; XA: Text; XB: Text)
    begin
        Lines.Add(StrSubstNo('%1 R=%2/%3/%4 X=%5/%6/%7', Where, RK, RA, RB, XK, XA, XB));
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
