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
    local procedure Stored(var Rec: Record "Bp Row" temporary): Text
    var R: Record "Bp Row" temporary;
    begin
        R.Copy(Rec, true);
        R.Reset();
        R.Get('T1');
        R.CalcFields(Body);
        exit(R.Note + ' ' + Lib.Show(R));
    end;
    local procedure Change(var Rec: Record "Bp Row" temporary; Content: Text)
    var W: Record "Bp Row" temporary;
    begin
        W.Copy(Rec, true);
        W.Reset();
        W.Get('T1');
        Lib.Write(W, Content);
        W.Modify();
    end;
    local procedure Taken(Copied: Boolean; ReadFirst: Boolean): Text
    var A: Record "Bp Row" temporary; C: Record "Bp Row" temporary;
    begin
        Lib.Seed(A);
        Lib.Seed(C);
        Change(C, 'own');
        if ReadFirst then C.Get('T1');
        A.Get('T1');
        if Copied then C.Copy(A) else C := A;
        C.Note := 'copy';
        C.Modify();
        exit(Stored(C));
    end;
    procedure OtherTable(): Text
    begin
        exit(Taken(false, false) + ';' + Taken(false, true) + ';' + Taken(true, false) + ';' + Taken(true, true));
    end;
    local procedure TakenShared(ReadFirst: Boolean): Text
    var A: Record "Bp Row" temporary; C: Record "Bp Row" temporary;
    begin
        Lib.Seed(A);
        C.Copy(A, true);
        if ReadFirst then C.Get('T1');
        A.Get('T1');
        Change(A, 'changed');
        C := A;
        C.Note := 'copy';
        C.Modify();
        exit(Stored(A));
    end;
    local procedure LeftEmpty(Form: Text): Text
    var A: Record "Bp Row" temporary; B: Record "Bp Row" temporary; W: Record "Bp Row" temporary; Before: Text;
    begin
        Lib.Seed(A);
        B.Copy(A, true);
        A.Get('T1');
        if Form = 'rename' then
            A.Rename('T9')
        else begin
            A.K := 'T9';
            A.Insert();
        end;
        if Form = 'same' then begin
            A.Note := 'b';
            A.Modify();
        end else begin
            if Form = 'own' then B.Get('T1') else B.Get('T2');
            if Form = 'loaded' then B.CalcFields(Body);
            B.K := 'T9';
            B.Note := 'b';
            B.Modify();
        end;
        W.Copy(A, true);
        W.Reset();
        W.Get('T9');
        Before := Format(W.Body.HasValue());
        W.CalcFields(Body);
        W.Get('T9');
        exit(W.Note + ' ' + Before + ' ' + Format(W.Body.HasValue()) + ' ' + Stored9(A));
    end;
    local procedure Stored9(var Rec: Record "Bp Row" temporary): Text
    var R: Record "Bp Row" temporary;
    begin
        R.Copy(Rec, true);
        R.Reset();
        R.Get('T9');
        R.CalcFields(Body);
        exit(Lib.Show(R));
    end;
    procedure LeftEmptyAll(): Text
    begin
        exit(LeftEmpty('own') + ';' + LeftEmpty('other') + ';' + LeftEmpty('same') + ';' + LeftEmpty('rename') + ';' + LeftEmpty('loaded'));
    end;
    procedure CopiedInsert(): Text begin exit(Copied(false) + ';' + Copied(true)); end;
    local procedure Copied(ByGet: Boolean): Text
    var A: Record "Bp Row" temporary; C: Record "Bp Row" temporary;
    begin
        Lib.Seed(A);
        if ByGet then A.Get('T1') else A.FindSet();
        C.Copy(A);
        C.K := 'X';
        C.Insert();
        C.CalcFields(Body);
        exit(Lib.Show(C) + ';' + ByValue(A));
    end;
    local procedure ByValue(R: Record "Bp Row" temporary): Text
    begin
        R.K := 'Y';
        R.Insert();
        R.CalcFields(Body);
        exit(Lib.Show(R));
    end;
    procedure SharedTable(): Text begin exit(TakenShared(false) + ';' + TakenShared(true)); end;
    local procedure Moved(Form: Text): Text
    var A: Record "Bp Row" temporary;
    begin
        Lib.Seed(A);
        if Form = 'outside' then A.SetRange(Note, 'x');
        A.Get('T1');
        Change(A, 'changed');
        case Form of
            'filter': A.SetRange(Note, '');
            'reset': A.Reset();
            'view': A.SetView('WHERE(Note=FILTER(z))');
            'key': begin A.K := 'T2'; A.K := 'T1'; end;
        end;
        A.Note := 'by A';
        A.Modify();
        exit(Stored(A));
    end;
    procedure PositionGone(): Text
    begin
        exit(Moved('filter') + ';' + Moved('outside') + ';' + Moved('reset') + ';' + Moved('view') + ';' + Moved('key'));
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
fn a_modify_of_a_temporary_record_under_another_rows_key_keeps_that_rows_blob() {
    // Stale_OtherRowsKey of corpus PR 2465.
    assert_eq!(text(run_in(SRC, "C", "StaleOtherRow")), "by A Yes[changed]");
}

#[test]
fn a_modify_of_a_copy_keeps_the_blob_of_the_row_it_modifies() {
    // Other_Assign_NeverRead, Other_Assign_AfterGet, Other_Copy_NeverRead and Other_Copy_AfterGet; then Shared_Assign_NeverRead and
    // Shared_Assign_AfterGet of corpus PR 2465.
    let own = "copy Yes[own]";
    assert_eq!(text(run_in(SRC, "C", "OtherTable")), [own; 4].join(";"));
    assert_eq!(
        text(run_in(SRC, "C", "SharedTable")),
        "copy Yes[changed];copy Yes[changed]"
    );
}

#[test]
fn a_stale_modify_keeps_the_newer_blob_whatever_the_filters_and_the_key_did() {
    // Stale_FilterAfterGet, Stale_RowOutsideFilter, Stale_Reset, Stale_SetView and Stale_KeyChangedAndBack of corpus PR 2465.
    assert_eq!(
        text(run_in(SRC, "C", "PositionGone")),
        ["by A Yes[changed]"; 5].join(";")
    );
}

#[test]
fn a_record_copy_and_a_by_value_copy_of_a_temporary_row_insert_no_blob() {
    // H_Copy and H_ByValue of corpus PR 2436 (BlobInsertUnloadedTempForms.al), after FindSet and after Get.
    assert_eq!(text(run_in(SRC, "C", "CopiedInsert")), "No[];No[];No[];No[]");
}

#[test]
fn a_modify_with_an_unloaded_blob_leaves_a_row_without_content_empty() {
    // LeftEmpty_Insert_OtherModify, LeftEmpty_Insert_SameModify, LeftEmpty_Rename_OtherModify and Loaded_Control of corpus PR 2465:
    // each with HasValue before CalcFields, HasValue of a read after another read's CalcFields, and the content.
    assert_eq!(
        text(run_in(SRC, "C", "LeftEmptyAll")),
        "b Yes Yes No[];b Yes Yes No[];b Yes Yes No[];b Yes Yes No[];b Yes Yes Yes[hello-2]"
    );
}
