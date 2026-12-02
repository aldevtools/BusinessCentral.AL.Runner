// Chain A of corpus PR 1837 (XRecChainsTests.al:276-386) and its neighbors: the extension's insert or delete trigger hands xRec on,
// and a procedure writes a field of it or of a by-value copy. Mode (NWC Log) picks the shape; empty mode does nothing.
codeunit 54870 "NWC Log"
{
    SingleInstance = true;

    var
        Lines: List of [Text];
        CurMode: Text;

    procedure Reset()
    begin
        Clear(Lines);
        CurMode := '';
    end;

    procedure SetMode(NewMode: Text)
    begin
        CurMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurMode);
    end;

    procedure Add(Line: Text)
    begin
        Lines.Add(Line);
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

codeunit 54871 "NWC Reader"
{
    procedure ReadAndChange(x: Record "NWC Line")
    var
        Log: Codeunit "NWC Log";
    begin
        x.Description := 'CU';
        x.Quantity := 99;
        Log.Add('C2 x=' + x.Description + '|' + Format(x.Quantity));
    end;

    procedure ChangeCode(x: Record "NWC Line")
    begin
        x."Code Field" := 'CU';
    end;

    [TryFunction]
    procedure TryChange(x: Record "NWC Line")
    begin
        x.Description := 'CU';
    end;
}

codeunit 54872 "NWC SI Reader"
{
    SingleInstance = true;

    procedure ReadAndChange(x: Record "NWC Line")
    begin
        x.Description := 'CU';
    end;
}

tableextension 54873 "NWC Line Ext" extends "NWC Line"
{
    trigger OnInsert()
    var
        Log: Codeunit "NWC Log";
    begin
        if Log.Mode() = 'hop0' then
            HandleVar(xRec)
        else
            if Log.Mode() <> 'after' then
                Chain();
        Done();
    end;

    trigger OnDelete()
    begin
        Chain();
        Done();
    end;

    trigger OnAfterInsert()
    var
        Log: Codeunit "NWC Log";
    begin
        if Log.Mode() = 'after' then begin
            Log.SetMode('var');
            Chain();
            Done();
            Log.SetMode('after');
        end;
    end;

    local procedure Chain()
    var
        Log: Codeunit "NWC Log";
    begin
        case Log.Mode() of
            'var':
                HandleVar(xRec);
            'cuchg':
                HandleCu(xRec);
            'hop2':
                Chain2();
            'code':
                HandleCode(xRec);
            'pk':
                HandleKey(xRec);
            'byval':
                HandleByVal(xRec);
            'global':
                HandleGlobal(xRec);
            'sicu':
                HandleSi(xRec);
            'validate':
                HandleValidate(xRec);
            'compound':
                HandleCompound(xRec);
            'try':
                HandleTry(xRec);
            'cucode':
                HandleCuCode(xRec);
        end;
    end;

    local procedure Chain2()
    begin
        HandleVar(xRec);
    end;

    local procedure Done()
    var
        Log: Codeunit "NWC Log";
    begin
        if Log.Mode() <> '' then
            Log.Add('T x=' + xRec.Description + '|' + Format(xRec.Quantity) + ' r=' + Description + '|' + Format(Quantity));
    end;

    procedure HandleVar(var x: Record "NWC Line")
    begin
        x.Description := 'P';
        x.Quantity := 98;
    end;

    procedure HandleCu(var x: Record "NWC Line")
    var
        Reader: Codeunit "NWC Reader";
    begin
        Reader.ReadAndChange(x);
    end;

    procedure HandleCuCode(var x: Record "NWC Line")
    var
        Reader: Codeunit "NWC Reader";
    begin
        Reader.ChangeCode(x);
    end;

    procedure HandleCode(var x: Record "NWC Line")
    begin
        x."Code Field" := 'P';
    end;

    procedure HandleKey(var x: Record "NWC Line")
    begin
        x."Key Text" := 'P';
    end;

    procedure HandleByVal(x: Record "NWC Line")
    begin
        x.Description := 'P';
    end;

    procedure HandleGlobal(var x: Record "NWC Line")
    begin
        xRec.Description := 'P';
    end;

    procedure HandleSi(var x: Record "NWC Line")
    var
        Reader: Codeunit "NWC SI Reader";
    begin
        Reader.ReadAndChange(x);
    end;

    procedure HandleValidate(var x: Record "NWC Line")
    begin
        x.Validate(Description, 'P');
    end;

    procedure HandleCompound(var x: Record "NWC Line")
    begin
        x.Quantity += 1;
    end;

    procedure HandleTry(var x: Record "NWC Line")
    var
        Reader: Codeunit "NWC Reader";
    begin
        if Reader.TryChange(x) then;
    end;
}

tableextension 54874 "NWC Other Line Ext" extends "NWC Other Line"
{
    trigger OnInsert()
    begin
        Chain();
    end;

    local procedure Chain()
    var
        Log: Codeunit "NWC Log";
    begin
        if Log.Mode() <> 'var' then
            exit;
        HandleVar(xRec);
        Log.Add('T x=' + xRec.Description + '|' + Format(xRec.Quantity) + ' r=' + Description + '|' + Format(Quantity));
    end;

    procedure HandleVar(var x: Record "NWC Other Line")
    begin
        x.Description := 'P';
        x.Quantity := 98;
    end;
}
