//! `FieldRef.Value <> FieldRef.Value` of two Blob fields compares what each record variable holds: without CalcFields only
//! whether the stored row has content, with CalcFields (or after a write) the bytes, and a loaded value against one that is not
//! differs (corpus:"LT Y49 Blob Compare", corpus master). Two Blobs without content are equal, loaded or not
//! (`blob-compare-record-states`).

const SRC: &str = r#"
table 50717 BRow { fields { field(1; Id; Integer) { } field(2; Bin; Blob) { } field(3; Pic; Media) { } } keys { key(PK; Id) { } } }
codeunit 50771 C {
    local procedure Add(Id: Integer; Content: Text)
    var Row: Record BRow; OutS: OutStream;
    begin
        Row.Id := Id;
        if Content <> '' then begin Row.Bin.CreateOutStream(OutS); OutS.WriteText(Content); end;
        Row.Insert();
    end;
    local procedure Seed()
    begin
        Add(1, 'abc'); Add(2, 'abc'); Add(3, 'xyz'); Add(4, '');
    end;
    local procedure Cmp(var A: Record BRow; var B: Record BRow; No: Integer): Text
    var RA: RecordRef; RB: RecordRef;
    begin
        RA.GetTable(A); RB.GetTable(B);
        exit(Format(RA.Field(No).Value <> RB.Field(No).Value) + '|' + Format(RA.Field(No).Value = RB.Field(No).Value) + ';');
    end;
    procedure CopyInVariable(): Text
    var Rec: Record BRow; X: Record BRow; Res: Text; OutS: OutStream;
    begin
        Seed();
        Rec.Get(1); X := Rec;
        Res := Cmp(Rec, X, 2);
        Rec.CalcFields(Bin); Res += Cmp(Rec, X, 2);
        X.CalcFields(Bin); Res += Cmp(Rec, X, 2);
        Rec.Bin.CreateOutStream(OutS); OutS.WriteText('new'); Res += Cmp(Rec, X, 2);
        exit(Res);
    end;
    procedure Rows(): Text
    var A: Record BRow; B: Record BRow; Res: Text;
    begin
        Seed();
        A.Get(1); B.Get(3); Res := Cmp(A, B, 2);
        B.Get(4); Res += Cmp(A, B, 2);
        A.Get(4); Res += Cmp(A, B, 2);
        A.Get(1); A.CalcFields(Bin); B.Get(3); B.CalcFields(Bin); Res += Cmp(A, B, 2);
        B.Get(2); B.CalcFields(Bin); Res += Cmp(A, B, 2);
        B.Get(3); Res += Cmp(A, B, 2);
        exit(Res);
    end;
    procedure Fresh(): Text
    var A: Record BRow; B: Record BRow; Res: Text; OutS: OutStream;
    begin
        Res := Cmp(A, B, 2) + Cmp(A, B, 3);
        A.Bin.CreateOutStream(OutS); OutS.WriteText('abc'); Res += Cmp(A, B, 2);
        B.Bin.CreateOutStream(OutS); OutS.WriteText('abc'); Res += Cmp(A, B, 2);
        exit(Res);
    end;
    procedure TempAgainstStored(): Text
    var Stored: Record BRow; Temp: Record BRow temporary; Res: Text;
    begin
        Seed();
        Stored.Get(1); Stored.CalcFields(Bin);
        Temp := Stored; Temp.Insert();
        Clear(Stored); Stored.Get(1);
        Res := Cmp(Temp, Stored, 2);
        Temp.Get(1); Res += Cmp(Temp, Stored, 2);
        Temp.CalcFields(Bin); Res += Cmp(Temp, Stored, 2);
        Stored.CalcFields(Bin); Res += Cmp(Temp, Stored, 2);
        Clear(Temp); Temp.Reset(); Temp.DeleteAll();
        Stored.Get(1); Temp.TransferFields(Stored); Temp.Insert();
        Res += Cmp(Temp, Stored, 2);
        exit(Res);
    end;
    procedure Saved(): Text
    var Rec: Record BRow; Stored: Record BRow; Res: Text; OutS: OutStream;
    begin
        Rec.Id := 1; Rec.Bin.CreateOutStream(OutS); OutS.WriteText('abc'); Rec.Insert();
        Stored.Get(1); Res := Cmp(Rec, Stored, 2);
        Rec.Get(1); Rec.Bin.CreateOutStream(OutS); OutS.WriteText('xyz'); Rec.Modify();
        Stored.Get(1); Res += Cmp(Rec, Stored, 2);
        Rec.CalcFields(Bin); Res += Cmp(Rec, Stored, 2);
        Stored.CalcFields(Bin); Res += Cmp(Rec, Stored, 2);
        exit(Res);
    end;
    procedure EmptyLoadedAgainstNotLoaded(): Text
    var A: Record BRow; B: Record BRow;
    begin
        Seed();
        B.Get(4);
        exit(Cmp(A, B, 2));
    end;
    procedure CalcFieldsOnAnEmptyRow(): Text
    var Calc: Record BRow; Plain: Record BRow; Init: Record BRow; Text: Record BRow;
    begin
        Seed();
        Calc.Get(4); Calc.CalcFields(Bin);
        Plain.Get(4); Text.Get(1);
        exit(Cmp(Calc, Plain, 2) + Cmp(Plain, Calc, 2) + Cmp(Calc, Init, 2) + Cmp(Init, Calc, 2)
            + Cmp(Calc, Text, 2) + Cmp(Text, Calc, 2));
    end;
    local procedure Save(var Rec: Record BRow)
    var OutS: OutStream;
    begin
        Rec.Id := 1; Rec.Bin.CreateOutStream(OutS); OutS.WriteText('abc'); Rec.Insert();
    end;
    local procedure Unread(var Rec: Record BRow): Text
    var Other: Record BRow;
    begin
        if not Other.Get(9) then begin Add(9, 'wxyz'); Other.Get(9); end;
        exit(Cmp(Rec, Other, 2));
    end;
    procedure Ended(): Text
    var Rec: Record BRow; Res: Text; F: File; InS: InStream; OutS: OutStream;
    begin
        Save(Rec); Rec.Delete(); Res := Unread(Rec);
        Commit(); Save(Rec); asserterror Error('x'); Res += Unread(Rec);
        Rec.DeleteAll(); Save(Rec); Rec.Rename(2); Res += Unread(Rec);
        Rec.DeleteAll(); Save(Rec);
        F.Create('blob.bin'); F.CreateOutStream(OutS); OutS.WriteText('abc'); F.Close();
        Rec.Bin.Import('blob.bin'); Res += Unread(Rec);
        exit(Res);
    end;
    local procedure Content(var Ref: RecordRef) Res: Text
    var Rec: Record BRow; InS: InStream;
    begin
        Ref.SetTable(Rec); Rec.Bin.CreateInStream(InS); InS.ReadText(Res);
    end;
    procedure GetTableOfAVariantRecordRef(): Text
    var A: Record BRow; Stored: Record BRow; RA: RecordRef; RB: RecordRef; V: Variant; F: FieldRef; OutS: OutStream;
    begin
        Seed();
        A.Get(1); A.CalcFields(Bin); RA.GetTable(A); V := RA; RB.GetTable(V);
        Stored.Get(1); Stored.Bin.CreateOutStream(OutS); OutS.WriteText('new'); Stored.Modify();
        F := RA.Field(2); F.CalcField();
        exit(Content(RA) + '|' + Content(RB));
    end;
}
"#;

fn run(routine: &str) -> String {
    al_testkit::text(al_testkit::run_in(SRC, "C", routine))
}

#[test]
fn a_blob_copied_into_a_variable_equals_until_one_side_is_loaded_or_written() {
    assert_eq!(run("CopyInVariable"), "No|Yes;Yes|No;No|Yes;Yes|No;");
}

#[test]
fn blobs_not_loaded_compare_whether_they_have_content_and_loaded_ones_their_bytes() {
    assert_eq!(run("Rows"), "No|Yes;Yes|No;No|Yes;Yes|No;No|Yes;Yes|No;");
}

/// corpus:"LT Y49 Blob Compare"/BlobCmp_FieldRef_TempAgainstStored.
#[test]
fn a_temporary_copy_against_the_stored_row() {
    assert_eq!(run("TempAgainstStored"), "No|Yes;No|Yes;Yes|No;No|Yes;Yes|No;");
}

#[test]
fn fresh_records_compare_the_bytes_written() {
    assert_eq!(run("Fresh"), "No|Yes;No|Yes;Yes|No;No|Yes;");
}

/// corpus-pr2448:"LT Y49 Blob Compare"/BlobCmp_FieldRef_Init_AgainstItselfAndLaterStates_BothDirections.
#[test]
fn an_empty_loaded_blob_equals_an_empty_row_not_loaded() {
    assert_eq!(run("EmptyLoadedAgainstNotLoaded"), "No|Yes;");
}

/// The loaded side comes from CalcFields on an empty row, `<>` and `=` in both directions
/// (corpus-pr2448:"LT Y49 Blob Compare"/BlobCmp_FieldRef_GetEmpty_AgainstItselfAndLaterStates_BothDirections,
/// BlobCmp_FieldRef_Init_AgainstItselfAndLaterStates_BothDirections and
/// BlobCmp_FieldRef_GetEmptyCalc_AgainstItselfAndLaterStates_BothDirections).
#[test]
fn a_blob_calcfields_loaded_from_an_empty_row_equals_empty_sides_and_differs_from_content() {
    assert_eq!(
        run("CalcFieldsOnAnEmptyRow"),
        "No|Yes;No|Yes;No|Yes;No|Yes;Yes|No;Yes|No;"
    );
}

/// corpus-pr2448:"LT Y49 Blob Compare"/BlobCmp_FieldRef_InsertText_AgainstItselfAndLaterStates_BothDirections and
/// BlobCmp_FieldRef_ModifyText_AgainstItselfAndLaterStates_BothDirections; a CalcFields after the save leaves a loaded value.
#[test]
fn a_blob_an_insert_or_modify_stored_equals_the_row_loaded_or_not() {
    assert_eq!(run("Saved"), "No|Yes;No|Yes;Yes|No;No|Yes;");
}

/// Delete and a rollback keep the saved state; a Rename and a `Blob.Import` end it
/// (`blob-compare-record-states`; an import is a write;
/// corpus-pr2497:"LT Y49 Blob Save Moves"/Blob_RecordMovedDeletedOrRolledBack_KeepsTheState).
#[test]
fn a_saved_blob_keeps_its_state_after_delete_and_rollback_and_loses_it_by_rename_and_import() {
    assert_eq!(run("Ended"), "No|Yes;No|Yes;Yes|No;Yes|No;");
}

/// Each RecordRef holds its own content, and the look at it after the other one changed passes flagged
/// (corpus-pr2530:"LT Y49 Blob Second Record"/Blob_Second_GetTableOfVariantRecordRef).
#[test]
fn gettable_of_a_variant_that_holds_a_recordref_gives_an_own_blob_and_is_flagged() {
    use al_builtins::assumptions::{Assumption, clear_hits, take_hits};
    clear_hits();
    assert_eq!(run("GetTableOfAVariantRecordRef"), "new|abc");
    assert!(take_hits().contains(&Assumption::BlobCompareRecordStates));
}
