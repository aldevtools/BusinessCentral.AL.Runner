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

table 52452 "NXL Copies"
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
        Log.Copies('T.I', Rec, xRec);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NXL Log";
    begin
        Log.Copies('T.D', Rec, xRec);
    end;
}

tableextension 52453 "NXL Copies Ext" extends "NXL Copies"
{
    trigger OnBeforeInsert()
    var
        Log: Codeunit "NXL Log";
    begin
        Log.Copies('E.BI', Rec, xRec);
    end;

    trigger OnInsert()
    var
        Log: Codeunit "NXL Log";
    begin
        Log.Copies('E.I', Rec, xRec);
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NXL Log";
    begin
        Log.Copies('E.AI', Rec, xRec);
    end;

    trigger OnBeforeDelete()
    var
        Log: Codeunit "NXL Log";
    begin
        Log.Copies('E.BD', Rec, xRec);
    end;

    trigger OnDelete()
    var
        Log: Codeunit "NXL Log";
    begin
        Log.Copies('E.D', Rec, xRec);
    end;

    trigger OnAfterDelete()
    var
        Log: Codeunit "NXL Log";
    begin
        Log.Copies('E.AD', Rec, xRec);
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

    procedure Copies(Where: Text; R: Variant; X: Variant)
    var
        RV: Record "NXL Copies";
        XV: Record "NXL Copies";
    begin
        RV := R;
        XV := X;
        Inline(Where, RV.K, RV.A, RV.B, XV.K, XV.A, XV.B);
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
