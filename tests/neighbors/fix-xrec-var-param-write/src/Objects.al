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

    // The views a filter page builder takes of the trigger's xRec after the procedure ran: AddRecord, AddRecordRef and an
    // AddField with a text on a builder that holds Rec.
    local procedure PostViews()
    var
        Fpb: FilterPageBuilder;
        R: RecordRef;
    begin
        Fpb.AddRecord('T', xRec);
        R.GetTable(xRec);
        Fpb.AddRecordRef('U', R);
        Fpb.AddRecord('W', Rec);
        Fpb.AddField('W', xRec.V, 'a');
        Log.Add('post ' + Fpb.GetView('T', false) + ' | ' + Fpb.GetView('U', false) + ' | ' + Fpb.GetView('W', false));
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
            'xrecwrite':
                Rec.PXRecWriteParamRead(xRec);
            'parampair':
                Rec.PParamWriteRead(xRec);
            'namedthenparam':
                Rec.PNamedThenParam(xRec);
            'namedonly':
                Rec.PNamedOnly(xRec);
            'namedparam':
                Rec.PNamedParam(xRec);
            'runnonkey':
                Rec.PRunNonKey(xRec);
            'runmodal':
                Rec.PRunModalOut(xRec);
            'fpbx':
                Rec.PFpbX(xRec);
            'cpyin':
                Rec.PCpyIn(xRec);
            'tfin':
                Rec.PTfIn(xRec);
            'setrecnamed':
                Rec.PSetRecNamed(xRec);
            'runkeynamed':
                Rec.PRunKeyNamed(xRec);
            'filternamed':
                Rec.PFilterNamed(xRec);
            'viewnamed':
                Rec.PViewNamed(xRec);
            'modalnonkey':
                Rec.PModalNonKey(xRec);
            'runopened':
                Rec.PRunOpened(xRec);
            'runopenedread':
                Rec.PRunOpenedRead(xRec);
            'runhandler':
                Rec.PRunHandler(xRec);
            'runhandlerkey':
                Rec.PRunHandlerKey(xRec);
            'addrecref':
                Rec.PAddRecordRef(xRec);
            'addfield':
                Rec.PAddField(xRec);
            'addrecrefplain':
                Rec.PAddRecordRefPlain(xRec);
            'addfieldplain':
                Rec.PAddFieldPlain(xRec);
            'wrr':
                Rec.PWriteRR(xRec);
            'waf':
                Rec.PWriteAF(xRec);
            'wafter':
                begin
                    Rec.PWriteName(xRec);
                    PostViews();
                end;
            'fafter':
                begin
                    Rec.PFilterOnly(xRec);
                    PostViews();
                end;
            'fassign':
                Rec.PFilterAssign(xRec);
            'fcopy':
                Rec.PFilterCopy(xRec);
            'deadname':
                Rec.PDeadName(xRec);
            'xrecwritenoread':
                Rec.PXRecWriteNoRead(xRec);
            'qfilterrr':
                Rec.PQView(xRec, 1, true);
            'qfilterar':
                Rec.PQView(xRec, 2, true);
            'qfilterstv':
                Rec.PQView(xRec, 3, true);
            'qfieldrr':
                Rec.PQView(xRec, 1, false);
            'qfieldar':
                Rec.PQView(xRec, 2, false);
            'qfieldstv':
                Rec.PQView(xRec, 3, false);
            'qfilterrun':
                Rec.PQView(xRec, 4, true);
            'qfieldrun':
                Rec.PQView(xRec, 4, false);
        end;
        if CopyStr(Log.Mode(), 1, 1) <> 'q' then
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

    procedure PParamRead(var X: Record "NXV Row")
    begin
        Log.Add('r x=' + X.V);
    end;

    procedure PXRecWriteParamRead(var X: Record "NXV Row")
    begin
        xRec.V := 'xch';
        Log.Add('r x=' + X.V);
    end;

    procedure PNamedThenParam(var X: Record "NXV Row")
    begin
        Log.Add('n k=' + xRec.K);
        X.V := 'xch';
        Log.Add('r x=' + X.V);
    end;

    procedure PParamWriteRead(var X: Record "NXV Row")
    begin
        X.V := 'xch';
        Log.Add('r x=' + X.V);
    end;

    procedure PNamedOnly(var X: Record "NXV Row")
    begin
        Log.Add('n x=' + xRec.V);
    end;

    procedure PNamedParam(var X: Record "NXV Row")
    begin
        Log.Add('n x=' + xRec.V);
        Log.Add('r x=' + X.V);
    end;

    procedure PRunNonKey(var X: Record "NXV Row")
    begin
        X.V := 'xch';
        Page.Run(Page::"NXV Card", X);
    end;

    procedure PRunModalOut(var X: Record "NXV Row")
    begin
        X.K := 'B';
        Page.RunModal(Page::"NXV Card", xRec);
    end;

    procedure PFpbX(var X: Record "NXV Row")
    var
        Fpb: FilterPageBuilder;
    begin
        X.SetFilter(V, 'xf');
        Fpb.AddRecord('T', X);
        Log.Add('fp ' + Fpb.GetView('T', false));
    end;

    procedure PCpyIn(var X: Record "NXV Row")
    var
        Tmp: Record "NXV Row";
    begin
        Tmp := Rec;
        Tmp.V := 'cpy';
        X.Copy(Tmp);
        Log.Add('p x=' + xRec.V);
    end;

    procedure PTfIn(var X: Record "NXV Row")
    var
        Tmp: Record "NXV Row";
    begin
        Tmp := Rec;
        Tmp.V := 'tfi';
        X.TransferFields(Tmp);
        Log.Add('p x=' + xRec.V);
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

    procedure PSetRecNamed(var X: Record "NXV Row")
    var
        P: Page "NXV Card";
    begin
        xRec.V := 'xch';
        P.SetRecord(X);
        Log.Add('pg x=' + P.GetV());
    end;

    procedure PRunKeyNamed(var X: Record "NXV Row")
    begin
        xRec.K := 'B';
        Page.Run(Page::"NXV Card", X);
    end;

    procedure PFilterNamed(var X: Record "NXV Row")
    var
        Fpb: FilterPageBuilder;
    begin
        xRec.SetFilter(V, 'xf');
        Fpb.AddRecord('T', X);
        Log.Add('fp ' + Fpb.GetView('T', false));
    end;

    procedure PViewNamed(var X: Record "NXV Row")
    var
        P: Page "NXV Card";
    begin
        xRec.SetFilter(V, 'xf');
        P.SetTableView(X);
        Log.Add('pt x=' + P.GetV());
    end;

    // A write by the name xRec (a filter, or a field value) and then the shared buffer handed to a view reader. The trigger reads
    // nothing of xRec afterwards (mode q...), so only the hand-over can flag: 1 a RecordRef of it in AddRecordRef, 2 AddRecord,
    // 3 Page.SetTableView, 4 Page.Run.
    procedure PQView(var X: Record "NXV Row"; Route: Integer; Filter: Boolean)
    var
        Fpb: FilterPageBuilder;
        R: RecordRef;
        P: Page "NXV Card";
    begin
        if Filter then
            xRec.SetRange(V, 'xf')
        else
            xRec.V := 'xch';
        case Route of
            1:
                begin
                    R.GetTable(X);
                    Fpb.AddRecordRef('T', R);
                    Log.Add('rr ' + Fpb.GetView('T', false));
                end;
            2:
                begin
                    Fpb.AddRecord('T', X);
                    Log.Add('ar ' + Fpb.GetView('T', false));
                end;
            3:
                begin
                    P.SetTableView(X);
                    Log.Add('pt x=' + P.GetV());
                    P.Run();
                end;
            4:
                begin
                    Page.Run(Page::"NXV Card", X);
                    Log.Add('run');
                end;
        end;
    end;

    procedure PDeadName(var X: Record "NXV Row")
    begin
        xRec.V := 'nam';
        X.V := 'xch';
        Log.Add('r x=' + X.V);
    end;

    procedure PXRecWriteNoRead(var X: Record "NXV Row")
    begin
        xRec.V := 'xch';
    end;

    procedure PModalNonKey(var X: Record "NXV Row")
    begin
        X.V := 'xch';
        Page.RunModal(Page::"NXV Card", xRec);
    end;

    procedure PRunOpened(var X: Record "NXV Row")
    var
        P: Page "NXV Card";
    begin
        X.V := 'xch';
        P.SetRecord(xRec);
        P.Run();
    end;

    procedure PRunOpenedRead(var X: Record "NXV Row")
    var
        P: Page "NXV Card";
    begin
        X.V := 'xch';
        P.SetRecord(xRec);
        Log.Add('gv ' + P.GetV());
        P.Run();
    end;

    procedure PRunHandler(var X: Record "NXV Row")
    begin
        X.V := 'xch';
        Page.Run(Page::"NXV Card", xRec);
    end;

    procedure PRunHandlerKey(var X: Record "NXV Row")
    begin
        X.K := 'B';
        Page.Run(Page::"NXV Card", xRec);
    end;

    procedure PAddRecordRef(var X: Record "NXV Row")
    var
        Fpb: FilterPageBuilder;
        R: RecordRef;
    begin
        X.SetRange(V, 'xf');
        R.GetTable(xRec);
        Fpb.AddRecordRef('T', R);
        Log.Add('rr ' + Fpb.GetView('T', false));
    end;

    procedure PAddField(var X: Record "NXV Row")
    var
        Fpb: FilterPageBuilder;
    begin
        X.SetRange(V, 'xf');
        Fpb.AddRecord('T', xRec);
        Fpb.AddField('T', X.V);
        Log.Add('af ' + Fpb.GetView('T', false));
    end;

    // A write by the name xRec, then the shared buffer handed to AddRecordRef and AddField (corpus PR 2360 cells of local
    // commit 77998c8a7: the value never reaches the view).
    procedure PWriteRR(var X: Record "NXV Row")
    var
        Fpb: FilterPageBuilder;
        R: RecordRef;
    begin
        xRec.V := 'xch';
        R.GetTable(X);
        Fpb.AddRecordRef('T', R);
        Log.Add('rr ' + Fpb.GetView('T', false));
    end;

    procedure PWriteAF(var X: Record "NXV Row")
    var
        Fpb: FilterPageBuilder;
    begin
        xRec.V := 'xch';
        Fpb.AddRecord('T', Rec);
        Fpb.AddField('T', X.V, 'a');
        Log.Add('af ' + Fpb.GetView('T', false));
    end;

    procedure PWriteName(var X: Record "NXV Row")
    begin
        xRec.V := 'xch';
    end;

    procedure PFilterOnly(var X: Record "NXV Row")
    begin
        X.SetRange(V, 'xf');
    end;

    // A copy by := takes the values, not the filter; Copy takes the filter.
    procedure PFilterAssign(var X: Record "NXV Row")
    var
        C: Record "NXV Row";
        Fpb: FilterPageBuilder;
    begin
        X.SetRange(V, 'xf');
        C := X;
        Fpb.AddRecord('T', C);
        Log.Add('asg ' + Fpb.GetView('T', false));
    end;

    procedure PFilterCopy(var X: Record "NXV Row")
    var
        C: Record "NXV Row";
        Fpb: FilterPageBuilder;
    begin
        X.SetRange(V, 'xf');
        C.Copy(X);
        Fpb.AddRecord('T', C);
        Log.Add('cpy ' + Fpb.GetView('T', false));
    end;

    // The same two sinks with nothing written to the shared xRec: its buffer is what main's copy holds.
    procedure PAddRecordRefPlain(var X: Record "NXV Row")
    var
        Fpb: FilterPageBuilder;
        R: RecordRef;
    begin
        R.GetTable(X);
        Fpb.AddRecordRef('T', R);
        Log.Add('rrp ' + Fpb.GetView('T', false));
    end;

    procedure PAddFieldPlain(var X: Record "NXV Row")
    var
        Fpb: FilterPageBuilder;
    begin
        Fpb.AddRecord('T', xRec);
        Fpb.AddField('T', X.V);
        Log.Add('afp ' + Fpb.GetView('T', false));
    end;

    procedure PIgnore(var X: Record "NXV Row")
    var
        Cu: Codeunit "NXV Cu";
    begin
        X.V := 'xch';
        Cu.Ignore(xRec);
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

// A subscriber of the call's own Modify event: it hands the event's xRec to a table procedure (a Modify subscriber keeps main's
// copy: records/write_call_xrec.rs `subscriber_of_call_at`).
codeunit 51792 "NXV Sub"
{
    var
        Log: Codeunit "NXV Log";

    [EventSubscriber(ObjectType::Table, Database::"NXV Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure OnBeforeModify(var Rec: Record "NXV Row"; var xRec: Record "NXV Row"; RunTrigger: Boolean)
    begin
        if Log.Mode() = 'sub' then
            Rec.PVar(xRec);
    end;
}
