//! A `TableType = CRM` table through the platform's CRM test connection (`@@test@@`): one in-memory store per registered
//! connection name, used through the default connection (corpus:"LT Y16 CRM Connection Ops"
//! corpus:"LT Y16 CRM Connection Ops", codeunit 98620, BC 27.5/28.5/29.0; corpus:"Test Database TableConn CRM"/Record_Insert_CrmTable_TestConnection_AssignsGuidPk).

use al_builtins::assumptions::{self, Assumption};
use al_builtins::native::Signal;
use al_builtins::value::Value;

const CONN: &str = "table 60291 \"ALT CRM Entity\" { TableType = CRM; Caption = 'ALT CRM Entity';
    fields { field(1; EntityId; Guid) { Caption = 'Entity Id'; } field(2; Name; Text[100]) { } field(3; Amount; Decimal) { } }
    keys { key(PK; EntityId) { } } }
table 60292 \"ALT CRM Trig\" { TableType = CRM;
    fields { field(1; Id; Guid) { } field(2; Name; Text[100]) { } }
    keys { key(PK; Id) { } }
    trigger OnInsert() begin Name := 'trig'; end; }
table 60293 \"ALT CRM Order\" { TableType = CRM;
    fields { field(3; C; Integer) { } field(1; A; Integer) { } field(2; B; Guid) { } }
    keys { key(PK; B) { } } }
codeunit 50100 C {
    [TryFunction] local procedure TryGetTable(ByVariant: Boolean; var Ref: RecordRef)
    var O: Record \"ALT CRM Order\"; V: Variant;
    begin
        if ByVariant then begin V := O; Ref.GetTable(V); end else Ref.GetTable(O);
    end;
    local procedure GetTableOrder(ByVariant: Boolean): Text
    var Ref: RecordRef; I: Integer; R: Text;
    begin
        if not TryGetTable(ByVariant, Ref) then exit(GetLastErrorText() + '|' + GetLastErrorCode());
        for I := 1 to Ref.FieldCount() do R += Format(Ref.FieldIndex(I).Number()) + ';';
        exit(R);
    end;
    procedure GetTableNoConnection(): Text begin Cleanup(); exit(GetTableOrder(false)); end;
    [TryFunction] local procedure TryAssign(var V: Variant) var O: Record \"ALT CRM Order\"; begin V := O; end;
    local procedure Assigned(): Text
    var V: Variant; R: Text;
    begin
        if TryAssign(V) then R := 'assigned' else R := GetLastErrorText() + '|' + GetLastErrorCode();
        exit(R + ' ' + Format(V.IsRecord()));
    end;
    procedure VariantNoConnection(): Text begin Cleanup(); exit(Assigned()); end;
    procedure VariantNotDefault(): Text
    begin
        Cleanup(); RegisterTableConnection(TableConnectionType::CRM, 'TEST', '@@test@@');
        exit(Assigned());
    end;
    var Ran: Boolean; Held: Variant;
    local procedure Take(V: Variant) begin Ran := true; end;
    [TryFunction] local procedure TryPass() var O: Record \"ALT CRM Order\"; begin Take(O); end;
    local procedure Passed(): Text
    var R: Text;
    begin
        Ran := false;
        if TryPass() then R := 'passed' else R := GetLastErrorText() + '|' + GetLastErrorCode();
        exit(R + ' ' + Format(Ran));
    end;
    procedure ByValueNoConnection(): Text begin Cleanup(); exit(Passed()); end;
    procedure ByValueTestConnection(): Text begin Cleanup(); Reg(); exit(Passed()); end;
    procedure ByValueTemporary(): Text
    var O: Record \"ALT CRM Order\" temporary;
    begin
        Cleanup(); Ran := false; Take(O); exit(Format(Ran));
    end;
    [TryFunction] local procedure TryAssignGlobal() var O: Record \"ALT CRM Order\"; begin Held := O; end;
    procedure GlobalNoConnection(): Text
    begin
        Cleanup(); if TryAssignGlobal() then exit('assigned'); exit(GetLastErrorText() + '|' + GetLastErrorCode());
    end;
    procedure AfterUnregister(): Text
    var O: Record \"ALT CRM Order\"; V: Variant; Ref: RecordRef;
    begin
        Cleanup(); Reg(); V := O; Cleanup();
        asserterror Ref.GetTable(V);
        exit(GetLastErrorText() + '|' + GetLastErrorCode());
    end;
    procedure VariantTestConnection(): Text begin Cleanup(); Reg(); exit(Assigned() + ' ' + GetTableOrder(true)); end;
    procedure GetTableTestConnection(): Text begin Cleanup(); Reg(); exit(GetTableOrder(false)); end;
    procedure GetTableTemporary(): Text
    var O: Record \"ALT CRM Order\" temporary; Ref: RecordRef;
    begin
        Cleanup(); Ref.GetTable(O);
        exit(Format(Ref.FieldIndex(1).Number()));
    end;
    local procedure Cleanup()
    begin
        if HasTableConnection(TableConnectionType::CRM, 'TEST') then UnregisterTableConnection(TableConnectionType::CRM, 'TEST');
        if HasTableConnection(TableConnectionType::CRM, 'OTHER') then UnregisterTableConnection(TableConnectionType::CRM, 'OTHER');
    end;
    local procedure Reg()
    begin
        RegisterTableConnection(TableConnectionType::CRM, 'TEST', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'TEST');
    end;
    local procedure Id(N: Integer): Guid
    var G: Guid;
    begin
        Evaluate(G, StrSubstNo('{0000000%1-0000-0000-0000-000000000000}', N));
        exit(G);
    end;
    local procedure Ins(N: Integer; Name: Text[100]; Amount: Decimal)
    var E: Record \"ALT CRM Entity\";
    begin
        E.Init(); E.EntityId := Id(N); E.Name := Name; E.Amount := Amount; E.Insert();
    end;
    local procedure Names(var E: Record \"ALT CRM Entity\"): Text
    var R: Text;
    begin
        if E.FindSet() then repeat R += E.Name + ';'; until E.Next() = 0;
        exit(R);
    end;
    [TryFunction] local procedure TryIns(N: Integer) begin Ins(N, 'dup', 0); end;
    [TryFunction] local procedure TryGet(N: Integer) var E: Record \"ALT CRM Entity\"; begin E.Get(Id(N)); end;
    [TryFunction] local procedure TryModify(N: Integer) var E: Record \"ALT CRM Entity\"; begin E.EntityId := Id(N); E.Name := 'x'; E.Modify(); end;
    [TryFunction] local procedure TryDelete(N: Integer) var E: Record \"ALT CRM Entity\"; begin E.EntityId := Id(N); E.Delete(); end;
    [TryFunction] local procedure TryCount(var N: Integer) var E: Record \"ALT CRM Entity\"; begin N := E.Count(); end;
    [TryFunction] local procedure TryRename(N: Integer; NewN: Integer) var E: Record \"ALT CRM Entity\"; begin E.Get(Id(N)); E.Rename(Id(NewN)); end;
    local procedure Err(Ok: Boolean): Text
    begin
        if Ok then exit('ok');
        exit(GetLastErrorText() + '|' + GetLastErrorCode());
    end;

    procedure FindSetAndFilters(): Text
    var E: Record \"ALT CRM Entity\"; R: Text;
    begin
        Cleanup(); Reg();
        Ins(3, 'c', 3); Ins(1, 'a', 1); Ins(2, 'b', 2);
        R := Names(E);
        E.SetRange(Name, 'b'); R += '/' + Names(E) + Format(E.Count());
        E.Reset(); E.SetFilter(Amount, '>%1', 1); R += '/' + Names(E);
        E.Reset(); E.Ascending(false); R += '/' + Names(E);
        E.Reset(); R += '/' + Format(E.FindFirst()) + E.Name; R += '/' + Format(E.FindLast()) + E.Name;
        R += '/' + Format(E.IsEmpty());
        Cleanup();
        exit(R);
    end;

    procedure ModifyDeleteRename(): Text
    var E: Record \"ALT CRM Entity\"; R: Text; N: Integer;
    begin
        Cleanup(); Reg();
        Ins(1, 'a', 1); Ins(2, 'b', 2);
        E.Get(Id(1)); E.Name := 'a2'; R := Format(E.Modify());
        Clear(E); E.Get(Id(1)); R += '/' + E.Name + ' ' + Format(E.Amount);
        R += '/' + Format(E.Delete()) + '/' + Format(E.Get(Id(1))) + '/' + Format(E.Count());
        R += '/' + Err(TryRename(2, 4));
        R += '/' + Format(E.Get(Id(2))) + '/' + Format(E.Get(Id(4))) + E.Name;
        if TryCount(N) then; R += '/' + Format(N);
        Cleanup();
        exit(R);
    end;

    procedure Errors(): Text
    var R: Text;
    begin
        Cleanup(); Reg();
        Ins(1, 'a', 1);
        R := Err(TryGet(9)) + '#' + Err(TryIns(1)) + '#' + Err(TryModify(9)) + '#' + Err(TryDelete(9));
        Cleanup();
        exit(R);
    end;

    procedure NotDefault(): Text
    var R: Text; N: Integer;
    begin
        Cleanup();
        RegisterTableConnection(TableConnectionType::CRM, 'TEST', '@@test@@');
        R := Err(TryIns(1)) + '#' + Err(TryCount(N)) + Format(N);
        Cleanup();
        exit(R);
    end;

    procedure UnregisterAndSecond(): Text
    var E: Record \"ALT CRM Entity\"; R: Text; N: Integer;
    begin
        Cleanup(); Reg();
        Ins(1, 'a', 1);
        UnregisterTableConnection(TableConnectionType::CRM, 'TEST');
        Reg();
        if TryCount(N) then R := Format(N) else R := 'err';
        Ins(2, 'b', 2);
        RegisterTableConnection(TableConnectionType::CRM, 'OTHER', '@@test@@');
        SetDefaultTableConnection(TableConnectionType::CRM, 'OTHER');
        if TryCount(N) then R += '/' + Format(N) else R += '/err';
        Ins(3, 'c', 3);
        SetDefaultTableConnection(TableConnectionType::CRM, 'TEST');
        R += '/' + Names(E);
        Cleanup();
        exit(R);
    end;

    procedure AssignsGuid(): Text
    var E: Record \"ALT CRM Entity\"; F: Record \"ALT CRM Entity\"; First: Guid;
    begin
        Cleanup(); Reg();
        E.Init(); E.Name := 'first'; E.Insert(); First := E.EntityId;
        E.Init(); Clear(E.EntityId); E.Name := 'second'; E.Insert();
        F.Get(First);
        exit(Format(IsNullGuid(First)) + '/' + Format(First = E.EntityId) + '/' + F.Name + '/' + Format(F.Count()));
    end;

    procedure TriggerInsert(): Text
    var T: Record \"ALT CRM Trig\";
    begin
        Cleanup(); Reg();
        T.Init(); T.Insert(true);
        exit(T.Name);
    end;

    procedure UnpinnedMethod(): Text
    var E: Record \"ALT CRM Entity\";
    begin
        Cleanup(); Reg();
        E.ModifyAll(Name, 'x');
        exit('ran');
    end;

    procedure WriteRow(): Text begin Cleanup(); Reg(); Ins(1, 'a', 1); exit('1'); end;
    procedure CountRows(): Text
    var E: Record \"ALT CRM Entity\";
    begin exit(Format(E.Count())); end;
    procedure RowsAfterRollback(): Text
    var E: Record \"ALT CRM Entity\";
    begin
        Cleanup(); Reg();
        asserterror begin Ins(1, 'a', 1); Error('boom'); end;
        exit(Format(E.Count()));
    end;
    procedure ClearNeverOpened(): Text
    var E: Record \"ALT CRM Entity\"; A: array[2] of Record \"ALT CRM Entity\"; G: array[2, 2] of Record \"ALT CRM Entity\";
    begin
        Cleanup();
        Clear(E); Clear(E); Clear(A); Clear(A[1]); Clear(G[1]); Clear(G[1, 1]); Clear(G);
        RegisterTableConnection(TableConnectionType::CRM, 'TEST', '@@test@@');
        Clear(E);
        Reg2(); Cleanup();
        Clear(E);
        exit('ran');
    end;
    local procedure Reg2()
    begin
        SetDefaultTableConnection(TableConnectionType::CRM, 'TEST');
    end;
    [TryFunction] local procedure TryInit(var E: Record \"ALT CRM Entity\") begin E.Init(); end;
    [TryFunction] local procedure TryRead(var E: Record \"ALT CRM Entity\") begin if E.Name = '' then; end;
    procedure ClearThenUse(): Text
    var E: Record \"ALT CRM Entity\"; R: Text;
    begin
        Cleanup();
        Clear(E);
        R := Err(TryInit(E));
        Clear(E);
        exit(R + '#' + Err(TryRead(E)));
    end;
    procedure ClearWithDefault(): Text
    var E: Record \"ALT CRM Entity\";
    begin
        Cleanup(); Reg();
        Clear(E);
        Cleanup();
        exit(Err(TryInit(E)));
    end;
}";

fn text(routine: &str) -> String {
    match al_testkit::run_in(CONN, "C", routine) {
        Ok(Value::Text(t)) => t.to_string(),
        other => panic!("{routine}: {other:?}"),
    }
}

fn refused(routine: &str, fragment: &str) {
    match al_testkit::run_in(CONN, "C", routine) {
        Err(Signal::Unsupported(why)) => assert!(why.contains(fragment), "{routine}: {why}"),
        other => panic!("{routine}: expected a refusal, got {other:?}"),
    }
}

const MUST_REGISTER: &str = "Table connection  for table type CRM must be registered using RegisterTableConnection or cmdlet New-NAVTableConnection before it can be used.|Argument";

// corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_FindSetOrderAndFilters (Y16_Crm_FindSetOrderAndFilters).
#[test]
fn find_set_runs_in_key_order_and_filters_apply() {
    assert_eq!(text("FindSetAndFilters"), "a;b;c;/b;1/b;c;/c;b;a;/Yesa/Yesc/No");
}

// corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_FindSetOrderAndFilters, corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_ModifyDeleteRename (Y16_Crm_ModifyDeleteRename).
#[test]
fn modify_delete_and_rename_change_the_connection_rows() {
    assert_eq!(text("ModifyDeleteRename"), "Yes/a2 1/Yes/No/1/ok/No/Yesb/1");
}

// corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_ModifyDeleteRename, corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_ErrorsWithConnection (Y16_Crm_ErrorsWithConnection).
#[test]
fn a_missing_key_and_a_duplicate_raise_the_database_errors() {
    assert_eq!(
        text("Errors"),
        "The ALT CRM Entity does not exist. Identification fields and values: Entity Id='{00000009-0000-0000-0000-000000000000}'|DB:RecordNotFound#\
         The record in table ALT CRM Entity already exists. Identification fields and values: Entity Id='{00000001-0000-0000-0000-000000000000}'|DB:RecordExists#\
         The ALT CRM Entity does not exist. Identification fields and values: Entity Id='{00000009-0000-0000-0000-000000000000}'|DB:RecordNotFound#\
         The ALT CRM Entity does not exist. Identification fields and values: Entity Id='{00000009-0000-0000-0000-000000000000}'|DB:RecordNotFound"
    );
}

// corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_ErrorsWithConnection, corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_RegisteredButNotDefault (Y16_Crm_RegisteredButNotDefault).
#[test]
fn a_registered_connection_that_is_not_the_default_is_not_used() {
    assert_eq!(text("NotDefault"), format!("{MUST_REGISTER}#{MUST_REGISTER}0"));
}

// corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_RegisteredButNotDefault, corpus:"LT Y16 CRM Connection Ops"/Y16_Crm_RowsAfterUnregisterAndSecondConnection (Y16_Crm_RowsAfterUnregisterAndSecondConnection).
#[test]
fn each_connection_has_its_own_rows_and_unregister_drops_them() {
    assert_eq!(text("UnregisterAndSecond"), "0/0/b;");
}

// corpus:"Test Database TableConn CRM"/Record_Insert_CrmTable_TestConnection_AssignsGuidPk: Insert gives a null Guid primary key a fresh Guid.
#[test]
fn insert_assigns_a_guid_to_a_null_primary_key() {
    assert_eq!(text("AssignsGuid"), "No/No/first/2");
}

// corpus:"SES CRM Triggered Tests"/Crm_InsertTrue_EmptyGuid_RunsOnInsert; the other shapes: crm_triggers.rs.
#[test]
fn a_crm_insert_trigger_runs() {
    assert_eq!(text("TriggerInsert"), "trig");
}

#[test]
fn an_unpinned_method_on_a_crm_table_is_refused() {
    refused("UnpinnedMethod", "TableType = CRM");
}

// The rollback of a caught error leaves the rows of the test connection as written (corpus PR 2598, CrmRecordRowsAfterMove.al,
// Record_Insert_ThenError_Runs).
#[test]
fn rows_stay_after_the_rollback_of_a_caught_error() {
    assert_eq!(text("RowsAfterRollback"), "1");
    assert!(assumptions::take_hits().contains(&Assumption::RecordRefGetTableCrmConnection));
}

// What the rollback at the end of a test does to them is not pinned: the rows are refused after it.
#[test]
fn rows_after_the_rollback_of_the_runner_are_refused() {
    let mut built = al_testkit::Built::from_source(CONN);
    built.run_in("C", "WriteRow").expect("the row is written");
    built.session.rollback_transaction();
    let refusal = al_testkit::refusal(built.run_in("C", "CountRows"));
    assert!(refusal.contains("rollback"), "{refusal}");
}

// Corpus PR 2479, FieldIndexKeyOrder.al Order_TableTypeCRM_GetTableNoConnection_RaisesArgument and _GetTableTestConnection: RecordRef.GetTable of a
// plain record is a use of it, so it needs the default connection; with one, FieldIndex gives the key first (al-runner issue 10886).
#[test]
fn get_table_needs_the_default_connection() {
    assert_eq!(text("GetTableNoConnection"), MUST_REGISTER);
    assert!(assumptions::take_hits().contains(&Assumption::RecordRefGetTableCrmConnection));
    assert_eq!(text("GetTableTestConnection"), "2;3;1;");
    assert_eq!(text("GetTableTemporary"), "2");
}

// Corpus PR 2479, FieldIndexKeyOrder.al Order_TableTypeCRM_VariantGetTable*: the assignment of a plain record to a Variant is a use of the
// record too. Without the default connection it raises, and the Variant stays unassigned.
#[test]
fn a_variant_takes_the_record_only_with_the_default_connection() {
    for cell in ["VariantNoConnection", "VariantNotDefault"] {
        assert_eq!(text(cell), format!("{MUST_REGISTER} No"), "{cell}");
        assert!(
            assumptions::take_hits().contains(&Assumption::RecordRefGetTableCrmConnection),
            "{cell}"
        );
    }
    assert_eq!(text("VariantTestConnection"), "assigned Yes 2;3;1;");
}

// Corpus PR 2479, FieldIndexKeyOrder.al Order_TableTypeCRM_VariantByValueNoConnection_RaisesArgumentBeforeCallee: a local record handed to
// a by-value Variant parameter needs the default connection, before the called procedure runs. A Variant that holds a record already is not
// measured there: it goes on as on main, without a flag.
#[test]
fn a_by_value_variant_parameter_takes_the_record_only_with_the_default_connection() {
    assert_eq!(text("ByValueNoConnection"), format!("{MUST_REGISTER} No"));
    assert!(assumptions::take_hits().contains(&Assumption::RecordRefGetTableCrmConnection));
    for cell in ["ByValueTestConnection", "ByValueTemporary"] {
        let expected = if cell == "ByValueTestConnection" {
            "passed Yes"
        } else {
            "Yes"
        };
        assert_eq!(text(cell), expected, "{cell}");
        assert!(
            !assumptions::take_hits().contains(&Assumption::RecordRefGetTableCrmConnection),
            "{cell}"
        );
    }
}

// The same PR, Order_TableTypeCRM_GlobalVariantAssignNoConnection_RaisesArgument and _VariantGetTableAfterUnregister_RaisesArgument.
#[test]
fn a_global_variant_and_a_variant_filled_before_the_unregister_raise() {
    for cell in ["GlobalNoConnection", "AfterUnregister"] {
        assert_eq!(text(cell), MUST_REGISTER, "{cell}");
        assert!(
            assumptions::take_hits().contains(&Assumption::RecordRefGetTableCrmConnection),
            "{cell}"
        );
    }
}

// Al-runner issue 12208: `Clear` of a record that was never opened needs no default connection, for a record and for each element of an
// array, with no connection, with one registered that is not the default, and after the default one was unregistered.
#[test]
fn clear_of_a_record_never_opened_needs_no_connection() {
    assert_eq!(text("ClearNeverOpened"), "ran");
    assert!(assumptions::take_hits().contains(&Assumption::RecordRefGetTableCrmConnection));
}

// The `Clear` does not open the record: the next use asks for the connection, also after a `Clear` made while connected (B16 of
// corpus PR 2581, CrmRecordMoveOrder.al).
#[test]
fn clear_leaves_a_record_never_opened_unopened() {
    assert_eq!(text("ClearThenUse"), format!("{MUST_REGISTER}#{MUST_REGISTER}"));
    assert_eq!(text("ClearWithDefault"), MUST_REGISTER);
}
