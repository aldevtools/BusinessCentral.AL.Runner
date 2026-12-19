codeunit 89400 "XS Log"
{
    SingleInstance = true;
    var
        Lines: Text;
        ArmV: Text;
        ProcV: Text;
        ExtV: Text;
    procedure Put(Line: Text)
    begin
        if Lines <> '' then
            Lines += ' ## ';
        Lines += Line;
    end;
    procedure Check(Expected: Text)
    var
        Got: Text;
    begin
        Got := Take();
        if Got <> Expected then
            Error('%1', Got);
    end;
    procedure Take() Result: Text
    begin
        Result := Lines;
        Lines := '';
    end;
    procedure Set(Arm: Text; Proc: Text; Ext: Text)
    begin
        ArmV := Arm;
        ProcV := Proc;
        ExtV := Ext;
    end;
    procedure Arm(): Text
    begin
        exit(ArmV);
    end;
    procedure Proc(): Text
    begin
        exit(ProcV);
    end;
    procedure Ext(): Text
    begin
        exit(ExtV);
    end;
}

table 89401 "XS Row"
{
    fields
    {
        field(1; Code; Code[20]) { }
        field(2; Val; Code[20]) { }
        field(3; Name; Text[30]) { }
        field(10; FAn; Text[30]) { }
        field(11; FAt; Text[30])
        {
            trigger OnValidate()
            var
                DF: DateFormula;
            begin
                Evaluate(DF, '<1D>');
                L.Put('T'); ReadX('T');
            end;
        }
        field(12; FBn; Text[30]) { }
        field(13; FBt; Text[30])
        {
            trigger OnValidate()
            var
                DF: DateFormula;
            begin
                Evaluate(DF, '<1D>');
                L.Put('T'); ReadX('T');
            end;
        }
        field(14; FCn; Text[30]) { }
        field(15; FCt; Text[30])
        {
            trigger OnValidate()
            var
                DF: DateFormula;
            begin
                Evaluate(DF, '<1D>');
                L.Put('T'); ReadX('T');
            end;
        }
        field(16; FDn; Text[30]) { }
        field(17; FDt; Text[30])
        {
            trigger OnValidate()
            var
                DF: DateFormula;
            begin
                Evaluate(DF, '<1D>');
                L.Put('T'); ReadX('T');
            end;
        }
        field(18; E1; Text[30]) { }
        field(19; E2; Text[30]) { }
        field(20; E3; Text[30])
        {
            trigger OnValidate()
            var
                DF: DateFormula;
            begin
                Evaluate(DF, '<1D>');
                L.Put('E3'); Validate(E2, 'inner'); ReadX('E3n');
            end;
        }
        field(21; N1; Text[30])
        {
            trigger OnValidate()
            var
                DF: DateFormula;
            begin
                Evaluate(DF, '<1D>');
                L.Put('N1'); Validate(N2, 'n2v'); ReadX('N1n');
            end;
        }
        field(22; N2; Text[30])
        {
            trigger OnValidate()
            var
                DF: DateFormula;
            begin
                Evaluate(DF, '<1D>');
                L.Put('N2'); ReadX('N2a'); NestWrite(); ReadX('N2b');
            end;
        }
        field(23; NB1; BigInteger)
        {
            trigger OnValidate()
            var
                DF: DateFormula;
            begin
                Evaluate(DF, '<1D>');
                L.Put('NB1'); Validate(NB2, 7); ReadX('NB1n');
            end;
        }
        field(24; NB2; BigInteger)
        {
            trigger OnValidate()
            var
                DF: DateFormula;
            begin
                Evaluate(DF, '<1D>');
                L.Put('NB2'); ReadX('NB2a'); NestWrite(); ReadX('NB2b');
            end;
        }
        field(25; NT1; Time)
        {
            trigger OnValidate()
            var
                DF: DateFormula;
            begin
                Evaluate(DF, '<1D>');
                L.Put('NT1'); Validate(NT2, 130000T); ReadX('NT1n');
            end;
        }
        field(26; NT2; Time)
        {
            trigger OnValidate()
            var
                DF: DateFormula;
            begin
                Evaluate(DF, '<1D>');
                L.Put('NT2'); ReadX('NT2a'); NestWrite(); ReadX('NT2b');
            end;
        }
        field(27; NF1; DateFormula)
        {
            trigger OnValidate()
            var
                DF: DateFormula;
            begin
                Evaluate(DF, '<1D>');
                L.Put('NF1'); Validate(NF2, DF); ReadX('NF1n');
            end;
        }
        field(28; NF2; DateFormula)
        {
            trigger OnValidate()
            var
                DF: DateFormula;
            begin
                Evaluate(DF, '<1D>');
                L.Put('NF2'); ReadX('NF2a'); NestWrite(); ReadX('NF2b');
            end;
        }
        field(29; TyB; BigInteger) { }
        field(30; TyT; Time) { }
        field(31; TyF; DateFormula) { }
    }
    keys
    {
        key(PK; "Code") { Clustered = true; }
        key(ByVal; Val) { }
    }
    var
        L: Codeunit "XS Log";

    procedure Snap() s: Text
    begin
        s := '[' + GetFilters() + '] ' + "Code" + '/' + Val + '/' + Name;
        s += Add('FAn', FAn);
        s += Add('FAt', FAt);
        s += Add('FBn', FBn);
        s += Add('FBt', FBt);
        s += Add('FCn', FCn);
        s += Add('FCt', FCt);
        s += Add('FDn', FDn);
        s += Add('FDt', FDt);
        s += Add('E1', E1);
        s += Add('E2', E2);
        s += Add('E3', E3);
        s += Add('N1', N1);
        s += Add('N2', N2);
        if NB1 <> 0 then s += ' NB1=' + Format(NB1);
        if NB2 <> 0 then s += ' NB2=' + Format(NB2);
        if TyB <> 0 then s += ' TyB=' + Format(TyB);
        if NT1 <> 0T then s += ' NT1=' + Format(NT1);
        if NT2 <> 0T then s += ' NT2=' + Format(NT2);
        if TyT <> 0T then s += ' TyT=' + Format(TyT);
        if Format(NF1) <> '' then s += ' NF1=' + Format(NF1);
        if Format(NF2) <> '' then s += ' NF2=' + Format(NF2);
        if Format(TyF) <> '' then s += ' TyF=' + Format(TyF);
    end;

    local procedure Add(N: Text; V: Text): Text
    begin
        if V = '' then
            exit('');
        exit(' ' + N + '=' + V);
    end;

    procedure ReadX(Tag: Text)
    begin
        L.Put(Tag + ' x{' + xRec.Snap() + '} r{' + Snap() + '}');
    end;

    procedure StoreRc()
    begin
        xRec := Rec;
    end;

    procedure StoreNm()
    begin
        xRec.Name := 'sx';
    end;

    procedure ViewX()
    begin
        xRec.SetRange(Val, 'zz');
    end;

    local procedure NestWrite()
    begin
        case L.Proc() of
            'NM':
                xRec.Name := 'sx';
            'RC':
                xRec := Rec;
            'VW':
                xRec.SetRange(Val, 'zz');
        end;
    end;
}
