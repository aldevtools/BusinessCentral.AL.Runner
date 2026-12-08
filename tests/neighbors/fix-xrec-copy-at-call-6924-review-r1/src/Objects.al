// Shapes of the review of PR 10280, round 1: the subscriber chain (H1), a table without extensions (H2), the SystemId
// error outside its cells (H3), a procedure on Rec from a procedure on Rec (H4), the filters after an act outside the
// measured ones (H5) and the readers of xRec's filters (M1).
table 52750 "RVP Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    var
        Log: Codeunit "RVP Log";
        Other: Record "RVP Row";

    trigger OnModify()
    begin
        case Log.Mode() of
            'procchain':
                Log.Add('PA ' + Rec.ProcA());
            'getfilters':
                begin
                    Rec.SetRange(V, 'flt');
                    Log.Add('GF=' + xRec.GetFilters());
                end;
            'copyfilters':
                begin
                    Rec.SetRange(V, 'flt');
                    Log.Add('CF=' + CopyFiltersOfX());
                end;
            'byvalfilters':
                begin
                    Rec.SetRange(V, 'flt');
                    Log.Add('BF=' + Log.FiltersOf(xRec));
                end;
            'recreffilters':
                begin
                    Rec.SetRange(V, 'flt');
                    Log.Add('RF=' + RecRefFiltersOfX());
                end;
            'setcurrentkey':
                begin
                    Rec.SetRange(V, 'a');
                    Rec.SetCurrentKey(V);
                    Rec.SetRange(V, 'b');
                    Log.Add('F2=' + xRec.GetFilters());
                end;
            'reset':
                begin
                    Rec.SetRange(V, 'a');
                    Rec.Reset();
                    Rec.SetRange(V, 'b');
                    Log.Add('F2=' + xRec.GetFilters());
                end;
            'filtergroup':
                begin
                    Rec.SetRange(V, 'a');
                    Rec.FilterGroup(2);
                    Rec.SetRange(V, 'g');
                    Rec.FilterGroup(0);
                    Rec.SetRange(V, 'b');
                    Log.Add('F2=' + xRec.GetFilters());
                end;
            'setfilter':
                begin
                    Rec.SetRange(V, 'a');
                    Rec.SetFilter(V, '<>c');
                    Rec.SetRange(V, 'b');
                    Log.Add('F2=' + xRec.GetFilters());
                end;
            'copyfiltersin':
                begin
                    Rec.SetRange(V, 'a');
                    Other.SetRange(K, 'X');
                    Rec.CopyFilters(Other);
                    Rec.SetRange(V, 'b');
                    Log.Add('F2=' + xRec.GetFilters());
                end;
        end;
    end;

    procedure ProcA(): Text
    begin
        exit(Rec.ReadXRec());
    end;

    procedure ReadXRec(): Text
    begin
        exit(xRec.V);
    end;

    local procedure CopyFiltersOfX(): Text
    var
        O: Record "RVP Row";
    begin
        O.CopyFilters(xRec);
        exit(O.GetFilters());
    end;

    local procedure RecRefFiltersOfX(): Text
    var
        RR: RecordRef;
    begin
        RR.GetTable(xRec);
        exit(RR.GetFilters());
    end;
}

tableextension 52751 "RVP Row Ext" extends "RVP Row"
{
    trigger OnBeforeInsert()
    begin
    end;

    trigger OnBeforeDelete()
    begin
    end;

    trigger OnBeforeModify()
    begin
    end;
}

table 52756 "RVP Plain"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    var
        Log: Codeunit "RVP Log";

    trigger OnInsert()
    begin
        Log.Add('T.I x=' + xRec.V);
    end;

    procedure ReadXRec(): Text
    begin
        exit(xRec.V);
    end;
}

codeunit 52752 "RVP Log"
{
    SingleInstance = true;
    var
        Lines: Text;
        M: Text;
        Subs: Boolean;

    procedure Add(L: Text)
    begin
        Lines += L + ';';
    end;

    procedure FiltersOf(R: Record "RVP Row"): Text
    begin
        exit(R.GetFilters());
    end;

    procedure Get(): Text
    begin
        exit(Lines);
    end;

    procedure Reset(NewMode: Text; NewSubs: Boolean)
    begin
        Lines := '';
        M := NewMode;
        Subs := NewSubs;
    end;

    procedure Mode(): Text
    begin
        exit(M);
    end;

    procedure SubsOn(): Boolean
    begin
        exit(Subs);
    end;
}

codeunit 52753 "RVP Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"RVP Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure BI(var Rec: Record "RVP Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "RVP Log";
    begin
        if not Log.SubsOn() then
            exit;
        if Log.Mode() = 'direct' then
            Log.Add('S.BI rp=' + Rec.ReadXRec())
        else
            RowLog('S.BI', Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"RVP Row", 'OnAfterInsertEvent', '', false, false)]
    local procedure AI(var Rec: Record "RVP Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "RVP Log";
    begin
        if not Log.SubsOn() then
            exit;
        if Log.Mode() = 'direct' then
            Log.Add('S.AI rp=' + Rec.ReadXRec())
        else
            RowLog('S.AI', Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"RVP Row", 'OnBeforeDeleteEvent', '', false, false)]
    local procedure BD(var Rec: Record "RVP Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "RVP Log";
    begin
        if not Log.SubsOn() then
            exit;
        if Log.Mode() = 'direct' then
            Log.Add('S.BD rp=' + Rec.ReadXRec())
        else
            RowLog('S.BD', Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"RVP Row", 'OnAfterDeleteEvent', '', false, false)]
    local procedure AD(var Rec: Record "RVP Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "RVP Log";
    begin
        if not Log.SubsOn() then
            exit;
        if Log.Mode() = 'direct' then
            Log.Add('S.AD rp=' + Rec.ReadXRec())
        else
            RowLog('S.AD', Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"RVP Row", 'OnBeforeModifyEvent', '', false, false)]
    local procedure BM(var Rec: Record "RVP Row"; var xRec: Record "RVP Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "RVP Log";
    begin
        if not Log.SubsOn() then
            exit;
        if Log.Mode() = 'direct' then
            Log.Add('S.BM rp=' + Rec.ReadXRec())
        else
            RowLog('S.BM', Rec);
    end;

    [EventSubscriber(ObjectType::Table, Database::"RVP Plain", 'OnBeforeInsertEvent', '', false, false)]
    local procedure PlainBI(var Rec: Record "RVP Plain"; RunTrigger: Boolean)
    var
        Log: Codeunit "RVP Log";
    begin
        if Log.SubsOn() then
            Log.Add('S.BI rp=' + Rec.ReadXRec());
    end;

    local procedure RowLog(EventName: Text; var Rec: Record "RVP Row")
    var
        Log: Codeunit "RVP Log";
    begin
        Log.Add(EventName + ' rp=' + Rec.ReadXRec());
    end;
}

table 52780 "RVS Row"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }
    var
        Log: Codeunit "RVS Log";

    trigger OnInsert()
    begin
        case Log.Mode() of
            'trig':
                Rec.Modify();
            'trigtrue':
                Rec.Modify(true);
        end;
    end;
}

tableextension 52781 "RVS Row Ext" extends "RVS Row"
{
    trigger OnBeforeInsert()
    begin
        if Log2.Mode() = 'ext' then
            Rec.Modify();
    end;

    var
        Log2: Codeunit "RVS Log";
}

codeunit 52782 "RVS Log"
{
    SingleInstance = true;
    var
        M: Text;

    procedure SetMode(NewM: Text)
    begin
        M := NewM;
    end;

    procedure Mode(): Text
    begin
        exit(M);
    end;
}

codeunit 52783 "RVS Subs"
{
    [EventSubscriber(ObjectType::Table, Database::"RVS Row", 'OnBeforeInsertEvent', '', false, false)]
    local procedure BI(var Rec: Record "RVS Row"; RunTrigger: Boolean)
    var
        Log: Codeunit "RVS Log";
    begin
        if Log.Mode() = 'sub' then
            Rec.Modify();
    end;
}
