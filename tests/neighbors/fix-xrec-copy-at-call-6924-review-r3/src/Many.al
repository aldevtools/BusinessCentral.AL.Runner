// A table with five extensions in the app under test, none declaring an insert or delete trigger: a layout outside main's
// placement (insert_delete_cells.rs layout_measured: one to four extensions), like "XA XSM Many8" without declaring
// extensions. After the merge of PR 10249 it takes the path of a table without extension triggers
// (insert_delete_xrec.rs ExtXrecMiss::NoExtensionTrigger). The rows check that it gives main's result where main served
// one, and the copy at the call to a procedure of the table (corpus PR 1912 XRecRecMethodsSTests.al:1448 S_Del_TD_ProcUnq).
table 52910 "RV3 Many"
{
    fields
    {
        field(1; K; Code[20]) { }
        field(2; V; Text[30]) { }
    }
    keys { key(PK; K) { Clustered = true; } }

    var
        Log: Codeunit "RV3 Log";

    trigger OnInsert()
    begin
        Log.Add('TI x=' + xRec.V);
        Rec.SetRange(V, 'a');
        Log.Add('TI f=' + xRec.GetFilters());
        Log.Add('TI p=' + Rec.ReadXRec());
    end;

    trigger OnDelete()
    begin
        Log.Add('TD x=' + xRec.V);
        Rec.SetRange(V, 'a');
        Log.Add('TD f=' + xRec.GetFilters());
        Log.Add('TD p=' + Rec.ReadXRec());
    end;

    procedure ReadXRec(): Text
    begin
        exit(xRec.V);
    end;
}

tableextension 52911 "RV3 Many E1" extends "RV3 Many" { fields { field(52911; E1; Integer) { } } }
tableextension 52912 "RV3 Many E2" extends "RV3 Many" { fields { field(52912; E2; Integer) { } } }
tableextension 52913 "RV3 Many E3" extends "RV3 Many" { fields { field(52913; E3; Integer) { } } }
tableextension 52914 "RV3 Many E4" extends "RV3 Many" { fields { field(52914; E4; Integer) { } } }
tableextension 52915 "RV3 Many E5" extends "RV3 Many" { fields { field(52915; E5; Integer) { } } }

codeunit 52916 "RV3 Many Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "RV3 Log";

    [Test]
    procedure Many_Ins()
    var
        M: Record "RV3 Many";
    begin
        M.DeleteAll();
        Log.Reset('many');
        M.Init();
        M.K := 'A';
        M.V := 'buf';
        M.Insert(true);
        if Log.Get() <> 'TI x=buf;TI f=V: a;TI p=buf;' then
            Error('%1', Log.Get());
    end;

    [Test]
    procedure Many_Del()
    var
        M: Record "RV3 Many";
    begin
        M.DeleteAll();
        M.Init();
        M.K := 'A';
        M.V := 'buf';
        M.Insert(false);
        Log.Reset('many');
        M.Delete(true);
        if Log.Get() <> 'TD x=buf;TD f=V: a;TD p=buf;' then
            Error('%1', Log.Get());
    end;
}
