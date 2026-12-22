//! A Blob of a temporary row that the PLATFORM read (a report's dataitem loop, an XMLport's export) and nobody loaded
//! is not stored by an Insert, as after a read by an AL record method; and a Modify of a stale temporary record leaves
//! the row's newer Blob (issue 11072). Corpus pull request 2451, record/lt-blob-field-assign/BlobReadByPlatform.al
//! (27 tests, alike on every supported major), through the assumption `blob-never-loaded-not-stored`. The page cells
//! are in tests/neighbors/blob-copy-without-calcfields.

use al_testkit::{run_in, text};

const SRC: &str = r#"
table 50130 "Bp Row"
{
    fields { field(1; K; Code[20]) { } field(2; Body; Blob) { } field(3; Note; Text[100]) { } }
    keys { key(PK; K) { } }
}
codeunit 50132 "Bp Lib"
{
    SingleInstance = true;
    var Seen: Text; Mode: Text; Visited: Integer;
    procedure Start(NewMode: Text) begin Mode := NewMode; Visited := 0; Seen := ''; end;
    procedure Answer(): Text begin exit(Seen); end;
    procedure Seed(var Rec: Record "Bp Row" temporary)
    var W: Record "Bp Row" temporary; i: Integer;
    begin
        W.Copy(Rec, true);
        for i := 1 to 3 do begin
            Clear(W);
            W.K := 'T' + Format(i);
            Write(W, 'hello-' + Format(i));
            W.Insert();
        end;
    end;
    procedure Write(var Rec: Record "Bp Row" temporary; Content: Text)
    var OutS: OutStream;
    begin
        Clear(Rec.Body);
        Rec.Body.CreateOutStream(OutS);
        OutS.WriteText(Content);
    end;
    procedure Row(var Rec: Record "Bp Row" temporary)
    begin
        Visited += 1;
        if (Mode = 'first-calc') and (Visited = 1) then Rec.CalcFields(Body);
        if Mode in ['first-copy', 'first-rekey', 'first-calc'] then At(Rec, 1);
        if Mode in ['later-copy', 'later-rekey'] then At(Rec, 2);
    end;
    procedure After(var Rec: Record "Bp Row" temporary)
    begin
        if Mode.StartsWith('after') then begin Visited := 0; At(Rec, 0); end;
    end;
    local procedure At(var Rec: Record "Bp Row" temporary; Wanted: Integer)
    var C: Record "Bp Row" temporary;
    begin
        if Visited <> Wanted then exit;
        Seen := Rec.K + ' ';
        if Mode.EndsWith('rekey') then begin
            Rec.K := CopyStr(Rec.K + 'A', 1, 20);
            Rec.Insert();
            Rec.CalcFields(Body);
            Seen += Show(Rec);
            exit;
        end;
        C := Rec;
        C.K := CopyStr(Rec.K + 'A', 1, 20);
        C.Insert();
        C.CalcFields(Body);
        Seen += Show(C);
    end;
    procedure Show(var Rec: Record "Bp Row" temporary): Text
    var InS: InStream; Content: Text;
    begin
        if Rec.Body.HasValue() then begin
            Rec.Body.CreateInStream(InS);
            InS.ReadText(Content);
        end;
        exit(StrSubstNo('%1[%2]', Rec.Body.HasValue(), Content));
    end;
}
report 50133 "Bp Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset
    {
        dataitem(Item; "Bp Row")
        {
            UseTemporary = true;
            trigger OnPreDataItem() begin Lib.Seed(Item); end;
            trigger OnAfterGetRecord() begin Lib.Row(Item); end;
            trigger OnPostDataItem() begin Lib.After(Item); end;
        }
    }
    var Lib: Codeunit "Bp Lib";
}
xmlport 50134 "Bp Export"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Item; "Bp Row")
            {
                UseTemporary = true;
                fieldelement(No; Item.K) { }
                trigger OnPreXmlItem() begin Lib.Seed(Item); end;
                trigger OnAfterGetRecord() begin Lib.Row(Item); end;
            }
        }
    }
    trigger OnPostXmlPort() begin Lib.After(Item); end;
    var Lib: Codeunit "Bp Lib";
}
table 50135 "Bp Out"
{
    fields { field(1; K; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; K) { } }
}
codeunit 50131 C
{
    var Lib: Codeunit "Bp Lib";
    local procedure RunReport(Mode: Text): Text
    begin
        Lib.Start(Mode);
        Report.Run(Report::"Bp Report", false);
        exit(Lib.Answer());
    end;
    local procedure RunXml(Mode: Text): Text
    var O: Record "Bp Out" temporary; OutS: OutStream;
    begin
        Lib.Start(Mode);
        O.Data.CreateOutStream(OutS);
        Xmlport.Export(Xmlport::"Bp Export", OutS);
        exit(Lib.Answer());
    end;
    procedure ReportAll(): Text
    begin
        exit(RunReport('first-copy') + ';' + RunReport('first-rekey') + ';' + RunReport('later-copy') + ';' + RunReport('later-rekey')
            + ';' + RunReport('after-copy') + ';' + RunReport('after-rekey') + ';' + RunReport('first-calc'));
    end;
    procedure XmlAll(): Text
    begin
        exit(RunXml('first-copy') + ';' + RunXml('first-rekey') + ';' + RunXml('later-copy') + ';' + RunXml('later-rekey')
            + ';' + RunXml('after-copy') + ';' + RunXml('after-rekey') + ';' + RunXml('first-calc'));
    end;
    local procedure Stale(Read: Text; NewKey: Code[20]): Text
    var A: Record "Bp Row" temporary; B: Record "Bp Row" temporary; Stored: Record "Bp Row" temporary;
    begin
        Lib.Seed(A);
        case Read of
            'get': A.Get('T1');
            'findset': A.FindSet();
        end;
        B.Copy(A, true);
        B.Get(NewKey);
        Lib.Write(B, 'changed');
        B.Modify();
        A.K := NewKey;
        A.Note := 'by A';
        A.Modify();
        Stored.Copy(A, true);
        Stored.Get(NewKey);
        Stored.CalcFields(Body);
        exit(Stored.Note + ' ' + Lib.Show(Stored));
    end;
    procedure StaleGet(): Text begin exit(Stale('get', 'T1')); end;
    procedure StaleFindSet(): Text begin exit(Stale('findset', 'T1')); end;
    procedure StaleOtherRow(): Text begin exit(Stale('get', 'T2')); end;
    procedure CopyOntoOwnTable(): Text
    var A: Record "Bp Row" temporary; C: Record "Bp Row" temporary;
    begin
        Lib.Seed(A);
        C.K := 'T1';
        Lib.Write(C, 'own');
        C.Insert();
        A.Get('T1');
        C := A;
        C.Note := 'copy';
        C.Modify();
        C.Get('T1');
        C.CalcFields(Body);
        exit(C.Note + ' ' + Lib.Show(C));
    end;
}
"#;

/// The six forms of one source, and the control with CalcFields before the copy.
const NO_CONTENT: &str = "T1 No[];T1 No[];T2 No[];T2 No[];T3 No[];T3 No[];T1 Yes[hello-1]";

#[test]
fn a_blob_a_report_loop_read_is_not_stored_by_an_insert() {
    // Report_First_Copy to Report_Post_Rekey, and Report_First_CalcFields_Control.
    assert_eq!(text(run_in(SRC, "C", "ReportAll")), NO_CONTENT);
}

#[test]
fn a_blob_an_xmlport_export_read_is_not_stored_by_an_insert() {
    // XmlPort_First_Copy to XmlPort_After_Rekey, and XmlPort_First_CalcFields_Control.
    assert_eq!(text(run_in(SRC, "C", "XmlAll")), NO_CONTENT);
}

#[test]
fn a_modify_of_a_stale_temporary_record_keeps_the_rows_newer_blob() {
    // SharedTable_Get_StaleModify and SharedTable_FindSet_StaleModify.
    assert_eq!(text(run_in(SRC, "C", "StaleGet")), "by A Yes[changed]");
    assert_eq!(text(run_in(SRC, "C", "StaleFindSet")), "by A Yes[changed]");
}

#[test]
fn a_modify_of_a_temporary_record_under_another_rows_key_is_as_before() {
    // No cell measures it: main's answer.
    assert_eq!(text(run_in(SRC, "C", "StaleOtherRow")), "by A Yes[hello-1]");
}

#[test]
fn a_modify_of_a_copy_onto_a_row_of_its_own_temporary_table_is_as_before() {
    // No cell measures it: main's answer.
    assert_eq!(text(run_in(SRC, "C", "CopyOntoOwnTable")), "copy Yes[hello-1]");
}
