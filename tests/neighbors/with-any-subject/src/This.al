codeunit 63220 "NW This"
{
    var
        Num: Integer;

    procedure GlobalProc(): Text
    begin
        exit('global');
    end;

    local procedure Hidden(): Text
    begin
        exit('hidden');
    end;

    procedure Members() R: Text
    var
        Num2: Text;
    begin
        with this do
            R := GlobalProc();
    end;

    procedure LocalProcedureOfThis() R: Text
    var
        Hidden: Text;
    begin
        Hidden := 'caller';
        with this do
            R := Hidden;
    end;

    procedure GlobalVariableOfThis() R: Text
    var
        Num: Text;
    begin
        Num := 'caller';
        with this do
            R := Num;
    end;
}

table 63221 "NW Own"
{
    fields
    {
        field(1; "No."; Code[10]) { }
    }
    keys
    {
        key(PK; "No.") { }
    }

    procedure Own(): Code[10]
    begin
        with this do
            exit("No.");
    end;
}

page 63222 "NW This Page"
{
    PageType = Card;

    procedure Five(): Integer
    begin
        exit(5);
    end;

    procedure ViaThis() R: Integer
    begin
        with this do
            R := Five();
    end;

    procedure BuiltinViaThis() R: Text
    begin
        CurrPage.Caption('set');
        with this do
            R := Caption();
    end;
}

page 63223 "NW Base Page"
{
    PageType = Card;

    protected var
        Sub: Codeunit "NW Sub";
        Row: Record "NW Row";
}

pageextension 63224 "NW Base Ext" extends "NW Base Page"
{
    procedure ViaBaseCodeunit() R: Integer
    begin
        with Sub do begin
            SetNum(12);
            R := GetNum();
        end;
    end;

    procedure ViaBaseRecord() R: Text
    begin
        with Row do begin
            "No." := 'BR';
            R := "No.";
        end;
    end;
}

pageextension 63225 "NW Other Ext" extends "NB Page"
{
    procedure ViaOtherAppVariable() R: Integer
    begin
        with BaseSub do
            R := Six();
    end;
}

codeunit 63226 "NW Over"
{
    procedure Pick(N: Integer): Integer
    begin
        exit(N);
    end;

    local procedure Pick(T: Text): Integer
    begin
        exit(2);
    end;

    local procedure OnlyLocal(): Integer
    begin
        exit(3);
    end;

    procedure OverloadsViaThis() R: Integer
    begin
        with this do
            R := Pick(9);
    end;

    procedure LocalOfAVariable() R: Integer
    var
        Same: Codeunit "NW Over";
    begin
        with Same do
            R := OnlyLocal();
    end;
}
