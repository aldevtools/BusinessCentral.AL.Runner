// Neighbors of records/write_call_xrec.rs `Session::write_call_var_param_xrec` (assumption xrec-var-param-alias): a
// procedure called on Rec from a trigger of a Modify(true), Rename or Insert(true), with the trigger's xRec bound to a var
// parameter, shares that xRec as its own. The route is chosen by the log's Mode.
table 51780 "NXV Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }

    var
        Log: Codeunit "NXV Log";

    trigger OnInsert()
    begin
        Route();
    end;

    trigger OnModify()
    begin
        Route();
    end;

    trigger OnRename()
    begin
        Route();
    end;

    local procedure Route()
    var
        Cu: Codeunit "NXV Cu";
        Other: Record "NXV Row";
    begin
        case Log.Mode() of
            'var':
                Rec.PVar(xRec);
            'val':
                Rec.PVal(xRec);
            'varnoread':
                Rec.PVarNoRead(xRec);
            'nested':
                Rec.PNest();
            'cuvarthenproc':
                begin
                    Cu.RunVar(xRec);
                    Rec.PRead();
                end;
            'other':
                Other.PVar(xRec);
        end;
        Log.Add('T! x=' + xRec.V);
    end;

    procedure PVar(var X: Record "NXV Row")
    begin
        X.V := 'xch';
        Log.Add('p x=' + xRec.V);
    end;

    procedure PVal(X: Record "NXV Row")
    begin
        X.V := 'xch';
        Log.Add('p x=' + xRec.V);
    end;

    procedure PVarNoRead(var X: Record "NXV Row")
    begin
        X.V := 'xch';
    end;

    procedure PNest()
    begin
        Rec.PVar(xRec);
        Log.Add('n x=' + xRec.V);
    end;

    procedure PRead()
    begin
        Log.Add('p x=' + xRec.V);
    end;
}

codeunit 51781 "NXV Cu"
{
    procedure RunVar(var X: Record "NXV Row")
    begin
        X.V := 'xch';
    end;
}

codeunit 51782 "NXV Log"
{
    SingleInstance = true;

    var
        Lines: Text;
        CurMode: Text;

    procedure Reset(NewMode: Text)
    begin
        Lines := '';
        CurMode := NewMode;
    end;

    procedure Mode(): Text
    begin
        exit(CurMode);
    end;

    procedure Add(Line: Text)
    begin
        if Lines <> '' then
            Lines += ' ; ';
        Lines += Line;
    end;

    procedure Dump(): Text
    begin
        exit(Lines);
    end;
}
