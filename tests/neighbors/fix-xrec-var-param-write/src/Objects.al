// Neighbors of records/write_call_xrec.rs `Session::write_call_var_param_xrec` (assumption xrec-var-param-alias): a
// procedure called on Rec from a trigger of a Modify(true), Rename or Insert(true), with the trigger's xRec bound to a var
// parameter, shares that xRec as its own. The route is chosen by the log's Mode. Every route adds the unqualified hop
// `Route()` between the trigger and `Rec.P...(xRec)` (pinned step: corpus XRecTableProcThroughCodeunit.al:577).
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

    trigger OnDelete()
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
            'assign':
                Rec.PAssign(xRec);
            'cuvalread':
                Rec.PCopyOut(xRec);
            'evtval':
                Rec.PEventOut(xRec);
            'curun':
                Rec.PRunOut(xRec);
            'cuvalrec':
                Rec.PCopyRec(xRec);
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
            'pagesetrec':
                Rec.PPageOut(xRec);
            'pageview':
                Rec.PPageViewOut(xRec);
            'pagerun':
                Rec.PPageRunOut(xRec);
            'ignore':
                Rec.PIgnore(xRec);
            'paramread':
                Rec.PParamRead(xRec);
            'readonly':
                Rec.PReadOnly(xRec);
            'writexrec':
                Rec.PWriteXRecReadParam(xRec);
            'twoparams':
                Rec.PTwo(xRec, xRec);
            'writeafter':
                Rec.PWriteXRec(xRec);
            'deadbranch':
                Rec.PDeadBranch(xRec);
            'assignunread':
                Rec.PAssignOut(xRec, false);
            'assignread':
                Rec.PAssignOut(xRec, true);
            'clearread':
                Rec.PClear(xRec);
            'fpb':
                Rec.PFpbOut(xRec);
            'nestshare':
                Rec.PNestShare(xRec);
        end;
        Log.Add('T! x=' + xRec.V);
    end;

    procedure PVar(var X: Record "NXV Row")
    begin
        X.V := 'xch';
        Log.Add('p x=' + xRec.V);
    end;

    procedure PAssign(var X: Record "NXV Row")
    var
        Tmp: Record "NXV Row";
    begin
        Tmp := Rec;
        Tmp.V := 'asg';
        X := Tmp;
        Log.Add('p x=' + xRec.V);
    end;

    procedure PCopyOut(var X: Record "NXV Row")
    var
        Cu: Codeunit "NXV Cu";
    begin
        X.V := 'xch';
        Cu.ReadVal(xRec);
    end;

    procedure PEventOut(var X: Record "NXV Row")
    begin
        X.V := 'xch';
        OnXrecOut(xRec);
    end;

    procedure PRunOut(var X: Record "NXV Row")
    begin
        X.V := 'xch';
        Codeunit.Run(Codeunit::"NXV Run", xRec);
    end;

    procedure PCopyRec(var X: Record "NXV Row")
    var
        Cu: Codeunit "NXV Cu";
    begin
        Cu.ReadVal(Rec);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnXrecOut(R: Record "NXV Row")
    begin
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

    procedure PPageOut(var X: Record "NXV Row")
    var
        P: Page "NXV Card";
    begin
        X.V := 'xch';
        P.SetRecord(xRec);
        Log.Add('pg x=' + P.GetV());
    end;

    procedure PPageViewOut(var X: Record "NXV Row")
    var
        P: Page "NXV Card";
    begin
        X.V := 'xch';
        P.SetRecord(xRec);
        P.SetTableView(xRec);
        Log.Add('pt x=' + P.GetV());
    end;

    procedure PPageRunOut(var X: Record "NXV Row")
    begin
        X.K := 'B';
        Page.Run(Page::"NXV Card", xRec);
    end;

    procedure PIgnore(var X: Record "NXV Row")
    var
        Cu: Codeunit "NXV Cu";
    begin
        X.V := 'xch';
        Cu.Ignore(xRec);
    end;

    // Never names xRec: the parameter is the trigger's xRec as every var parameter is.
    procedure PParamRead(var X: Record "NXV Row")
    begin
        X.V := 'xch';
        Log.Add('p X=' + X.V);
    end;

    procedure PReadOnly(var X: Record "NXV Row")
    begin
        Log.Add('p x=' + xRec.V);
    end;

    procedure PWriteXRecReadParam(var X: Record "NXV Row")
    begin
        xRec.V := 'xw';
        Log.Add('p X=' + X.V);
    end;

    procedure PTwo(var X: Record "NXV Row"; Y: Record "NXV Row")
    begin
        X.V := 'xch';
    end;

    procedure PWriteXRec(var X: Record "NXV Row")
    begin
        xRec.V := 'xw';
    end;

    // xRec is named only in a branch that does not run.
    procedure PDeadBranch(var X: Record "NXV Row")
    begin
        X.V := 'xch';
        if Log.Mode() = 'never' then
            Log.Add('dead x=' + xRec.V);
        Log.Add('p X=' + X.V);
    end;

    procedure PAssignOut(var X: Record "NXV Row"; ReadIt: Boolean)
    var
        Y: Record "NXV Row";
    begin
        X.V := 'xch';
        Y := xRec;
        if ReadIt then
            Log.Add('y=' + Y.V);
    end;

    procedure PClear(var X: Record "NXV Row")
    begin
        Clear(xRec);
        Log.Add('p X=' + X.V);
    end;

    procedure PFpbOut(var X: Record "NXV Row")
    var
        Fpb: FilterPageBuilder;
    begin
        X.SetRange(V, 'xch');
        Fpb.AddRecord('Row', xRec);
        Log.Add('f=' + Fpb.GetView('Row', false));
    end;

    // A procedure that shares the xRec hands it on by var to another procedure on Rec, which names xRec.
    procedure PNestShare(var X: Record "NXV Row")
    begin
        Rec.PVar(xRec);
        Log.Add('n X=' + X.V);
    end;
}

// The page the procedures above hand the shared xRec to (Page.SetRecord, SetTableView, Page.Run).
page 51790 "NXV Card"
{
    PageType = Card;
    SourceTable = "NXV Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(K; Rec.K) { ApplicationArea = All; }
            field(V; Rec.V) { ApplicationArea = All; }
        }
    }

    procedure GetV(): Text
    begin
        exit(Rec.V);
    end;
}

codeunit 51789 "NXV Run"
{
    TableNo = "NXV Row";

    trigger OnRun()
    var
        Log: Codeunit "NXV Log";
    begin
        Log.Add('r x=' + Rec.V);
    end;
}

codeunit 51781 "NXV Cu"
{
    var
        Log: Codeunit "NXV Log";

    procedure ReadVal(R: Record "NXV Row")
    begin
        Log.Add('c x=' + R.V);
    end;

    [EventSubscriber(ObjectType::Table, Database::"NXV Row", 'OnXrecOut', '', false, false)]
    local procedure SubXrecOut(R: Record "NXV Row")
    begin
        Log.Add('s x=' + R.V);
    end;

    procedure Ignore(R: Record "NXV Row")
    begin
    end;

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

// A table of the app with five extensions of the app, two of them with code in OnDelete: their order rests on
// same-app-table-ext-order-by-id where code names xRec (records/insert_delete_xrec.rs `run_insert_delete_ext_trigger`). One
// extension's OnDelete hands its xRec by var to its own procedure, which only reads xRec: the read carries the alias id
// next to the order id.
table 51784 "NXV Five"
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

    procedure OwnXrecV(): Text
    begin
        exit(xRec.V);
    end;
}

tableextension 51784 "NXV Five A" extends "NXV Five"
{
    var
        Log: Codeunit "NXV Log";

    trigger OnDelete()
    begin
        Rec.EPRead(xRec);
    end;

    procedure EPRead(var X: Record "NXV Five")
    begin
        Log.Add('e x=' + xRec.V);
    end;
}

tableextension 51785 "NXV Five B" extends "NXV Five"
{
    var
        Log: Codeunit "NXV Log";

    trigger OnDelete()
    begin
        Log.Add('b');
    end;
}

tableextension 51786 "NXV Five C" extends "NXV Five"
{
    fields { field(51786; C; Integer) { } }
}

tableextension 51787 "NXV Five D" extends "NXV Five"
{
    fields { field(51787; D; Integer) { } }
}

tableextension 51788 "NXV Five E" extends "NXV Five"
{
    fields { field(51788; E; Integer) { } }
}

// A table procedure called on Rec from a table extension's OnBeforeModify with the trigger's xRec by var: on main the
// procedure gets a copy of the trigger's xRec values (pinned chain without the parameter: corpus
// XRecTableProcThroughCodeunit.al ExtOnBeforeModify_RecProc).
table 51791 "NXV Ext Row"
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

    procedure TP(var X: Record "NXV Ext Row")
    var
        Y: Record "NXV Ext Row";
    begin
        case Log.Mode() of
            'var':
                begin
                    X.V := 'xch';
                    Log.Add('p x=' + xRec.V);
                end;
            'assignunread':
                begin
                    X.V := 'xch';
                    Y := xRec;
                end;
            'readonly':
                Log.Add('p x=' + xRec.V);
            'paramonly':
                begin
                    X.V := 'xch';
                    Log.Add('p X=' + X.V);
                end;
        end;
    end;
}

tableextension 51791 "NXV Ext Row A" extends "NXV Ext Row"
{
    trigger OnBeforeModify()
    var
        Log: Codeunit "NXV Log";
    begin
        Rec.TP(xRec);
        Log.Add('E! x=' + xRec.V);
    end;
}
