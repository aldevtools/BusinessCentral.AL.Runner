use super::*;
use crate::collections::list_search_not_supported;
use crate::text::Txt;

pub type NativeFn = fn(&mut dyn Ctx, Option<&mut Value>, &mut [Value]) -> Result<Value, Signal>;

pub(super) const REGISTRY: &[(&str, NativeFn)] = &[
    // A Variant holding a captioned Option field formats with its captions (`conv::option_field_variant::format`).
    ("System.Format#1", |c, r, a| {
        crate::conv::option_field_variant::format(c, r, a, format_1, false)
    }),
    ("System.FormatRecordId#1", format_record_id),
    ("System.FormatXmlNode#1", format_xml_node),
    ("System.Format#2", |c, r, a| {
        crate::conv::option_field_variant::format(c, r, a, format_2, true)
    }),
    ("System.FormatVariant#1", |c, r, a| {
        crate::conv::option_field_variant::format(c, r, a, format_variant, false)
    }),
    // `RecordRef.GetTable(V)` with a Variant argument (lowering picks it): the VM drops the record's company.
    ("RecordRef.GetTableVariant#1", |c, r, a| {
        c.ref_op("RecordRef.GetTableVariant#1", r, a)
    }),
    // `FieldRef.SetRange`, `FieldRef.SetFilter`, `Record.SetRange` and `Record.SetFilter` by how their values are written
    // (lowering picks them, al-sema `setrange_written`): the VM converts a value of another type than the field's by it.
    ("FieldRef.SetRangeTyped#1", |c, r, a| {
        c.ref_op("FieldRef.SetRangeTyped#1", r, a)
    }),
    ("FieldRef.SetRangeVariant#1", |c, r, a| {
        c.ref_op("FieldRef.SetRangeVariant#1", r, a)
    }),
    ("FieldRef.SetRangeMixed#1", |c, r, a| {
        c.ref_op("FieldRef.SetRangeMixed#1", r, a)
    }),
    ("FieldRef.SetFilterTyped#1", |c, r, a| {
        c.ref_op("FieldRef.SetFilterTyped#1", r, a)
    }),
    ("FieldRef.SetFilterLabel#1", |c, r, a| {
        c.ref_op("FieldRef.SetFilterLabel#1", r, a)
    }),
    ("FieldRef.SetFilterVariant#1", |c, r, a| {
        c.ref_op("FieldRef.SetFilterVariant#1", r, a)
    }),
    ("FieldRef.SetFilterFieldRefValue#1", |c, r, a| {
        c.ref_op("FieldRef.SetFilterFieldRefValue#1", r, a)
    }),
    ("FieldRef.SetRangeFieldRefValue#1", |c, r, a| {
        c.ref_op("FieldRef.SetRangeFieldRefValue#1", r, a)
    }),
    ("Record.SetRangeVariant#1", |c, r, a| c.record_setrange_variant(r, a)),
    ("Record.SetRangeFieldRefValue#1", |c, r, a| {
        c.record_setrange_fieldref_value(r, a)
    }),
    ("Record.SetRangeVariantFieldRefValue#1", |c, r, a| {
        c.record_setrange_variant_fieldref_value(r, a)
    }),
    ("Record.SetFilterVariant#1", |c, r, a| c.record_setfilter_variant(r, a)),
    ("Record.SetRangeText#1", |c, r, a| c.record_setrange_text(r, a)),
    ("Record.SetFilterText#1", |c, r, a| c.record_setfilter_text(r, a)),
    ("Record.SetFilterFieldRefValue#1", |c, r, a| {
        c.record_setfilter_fieldref_value(r, a)
    }),
    ("TextBuilder.AppendFieldValue#1", crate::textfns::tb_append_field_value),
    // `FieldRef.Value(X)` and `FieldRef.Value := X` of a typed Integer as lowering picks them (al-sema `fieldref_local_value_id`): the call runs
    // as `FieldRef.Value#1` does, with `WrittenArg` set while it runs (`fieldref_variant_cells::integer_into_date_field`).
    ("FieldRef.ValueInteger#1", |c, r, a| {
        with_written_arg(
            c,
            crate::fieldref_variant_cells::WrittenArg::FieldRefValueInteger,
            "FieldRef.Value#1",
            r,
            a,
        )
    }),
    // The same for a typed Boolean, into `Value` and `Validate` (al-vm `typed_boolean_write`).
    ("FieldRef.ValueBoolean#1", |c, r, a| {
        with_written_arg(
            c,
            crate::fieldref_variant_cells::WrittenArg::FieldRefBoolean,
            "FieldRef.Value#1",
            r,
            a,
        )
    }),
    // The same for a filter on one typed Boolean (al-vm `Session::assume_typed_boolean`).
    ("FieldRef.SetRangeBoolean#1", |c, r, a| {
        with_written_arg(
            c,
            crate::fieldref_variant_cells::WrittenArg::FieldRefBoolean,
            "FieldRef.SetRangeTyped#1",
            r,
            a,
        )
    }),
    ("FieldRef.SetFilterBoolean#1", |c, r, a| {
        with_written_arg(
            c,
            crate::fieldref_variant_cells::WrittenArg::FieldRefBoolean,
            "FieldRef.SetFilterTyped#1",
            r,
            a,
        )
    }),
    ("FieldRef.ValidateBoolean#1", |c, r, a| {
        with_written_arg(
            c,
            crate::fieldref_variant_cells::WrittenArg::FieldRefBoolean,
            "FieldRef.Validate#1",
            r,
            a,
        )
    }),
    // The same for a Text, Code or Label, a Variant and a `FieldRef.Value()` value, into `Value` and `Validate`
    // (al-sema `fieldref_written_id`; al-vm `fieldref_media_text`).
    ("FieldRef.ValueText#1", |c, r, a| {
        with_written_arg(
            c,
            crate::fieldref_variant_cells::WrittenArg::FieldRefText,
            "FieldRef.Value#1",
            r,
            a,
        )
    }),
    ("FieldRef.ValueVariant#1", |c, r, a| {
        with_written_arg(
            c,
            crate::fieldref_variant_cells::WrittenArg::FieldRefVariant,
            "FieldRef.Value#1",
            r,
            a,
        )
    }),
    ("FieldRef.ValueFieldRefValue#1", |c, r, a| {
        with_written_arg(
            c,
            crate::fieldref_variant_cells::WrittenArg::FieldRefFieldValue,
            "FieldRef.Value#1",
            r,
            a,
        )
    }),
    ("FieldRef.ValidateText#1", |c, r, a| {
        with_written_arg(
            c,
            crate::fieldref_variant_cells::WrittenArg::FieldRefText,
            "FieldRef.Validate#1",
            r,
            a,
        )
    }),
    ("FieldRef.ValidateVariant#1", |c, r, a| {
        with_written_arg(
            c,
            crate::fieldref_variant_cells::WrittenArg::FieldRefVariant,
            "FieldRef.Validate#1",
            r,
            a,
        )
    }),
    ("FieldRef.ValidateFieldRefValue#1", |c, r, a| {
        with_written_arg(
            c,
            crate::fieldref_variant_cells::WrittenArg::FieldRefFieldValue,
            "FieldRef.Validate#1",
            r,
            a,
        )
    }),
    // `TestField.SetValue(V)` with a Variant argument (lowering picks it): an Enum or Option control reads a Text in it by
    // ordinal digits (corpus:"LT BE Enum SetValue Tests"/SetValue_FCompat_VariantTexts_FromBlank).
    ("TestField.SetValueVariant#1", |c, r, a| {
        c.set_value_from_variant(true);
        let out = c.page(crate::page_op::PageOp::TestFieldSetValue, r, a);
        c.set_value_from_variant(false);
        out
    }),
    (
        "System.FormatDecimalField#1",
        super::format_field_places::format_decimal_field,
    ),
    ("System.FormatAutoFormatField#1", format_auto_format_field),
    ("System.AutoFormatWriterGuard#1", auto_format_writer_guard),
    ("System.FormatOptionColumn#1", format_option_column),
    ("System.FromFieldClass#1", from_field_class),
    ("System.FromIsolationLevel#1", from_isolation_level),
    ("System.OptionCaptionML#1", option_caption_ml),
    ("System.Evaluate#1", crate::evaluate::evaluate),
    (
        "System.EvaluateVariableOption#1",
        crate::evaluate::evaluate_variable_option,
    ),
    (
        "System.EvaluateMemberlessVarOption#1",
        crate::evaluate::evaluate_memberless_var_option,
    ),
    (
        "System.EvaluateMemberlessVarOptionElement#1",
        crate::evaluate::evaluate_memberless_var_option_element,
    ),
    ("System.EvaluateBounded#1", crate::evaluate::evaluate_bounded),
    ("System.EvaluateDateVariable#1", crate::evaluate::evaluate_variable),
    ("System.EvaluateEnumField#1", crate::evaluate::evaluate_enum_field),
    ("System.EvaluateEnumTarget#1", crate::evaluate::evaluate_enum_target),
    ("System.EvaluateEnumVariable#1", crate::evaluate::evaluate_variable),
    ("System.EvaluateLocalVariable#1", crate::evaluate::evaluate_variable),
    ("System.EvaluateBooleanVariable#1", crate::evaluate::evaluate_variable),
    ("System.EvaluateNumber#1", crate::evaluate::evaluate_number),
    ("System.EvaluateOtherNumber#1", crate::evaluate::evaluate_other_number),
    ("System.EvaluateOptionField#1", crate::evaluate::evaluate_option_field),
    (
        "System.EvaluateIsolationLevelVariable#1",
        crate::evaluate::evaluate_isolation_level_variable,
    ),
    ("Blob.LengthSign#1", crate::stream::blob_length_sign),
    ("System.Abs#1", abs),
    ("System.AbsFieldValue#1", abs_field_value),
    ("System.GetLastErrorText#1", get_last_error_text),
    (
        "System.GetLastErrorText#2",
        get_last_error_text_without_customer_content,
    ),
    ("System.GetLastErrorCode#1", get_last_error_code),
    ("System.GetLastErrorCallStack#1", get_last_error_call_stack),
    ("System.GetLastErrorObject#1", get_last_error_object),
    ("System.ClearLastError#1", clear_last_error),
    ("System.CodeCoverageRefresh#1", code_coverage_refresh),
    ("Dialog.Error#2", error_text),
    ("Dialog.ErrorNotLiteral#1", error_text_not_literal),
    ("Dialog.ErrorConstant#1", error_text_constant),
    ("Dialog.ErrorComputed#1", error_text_computed),
    ("Dialog.ErrorGlobalText#1", error_text_global_text),
    ("Dialog.ErrorGlobalTextPinned#1", error_text_global_text_pinned),
    ("Record.FieldErrorConstant#1", field_error_constant),
    ("Record.FieldErrorComputed#1", field_error_computed),
    ("FieldRef.FieldErrorLiteral#1", field_error_literal),
    ("ErrorInfo.CreateLiteral#1", crate::errorinfo::create_literal),
    ("Dialog.Error#1", crate::errorinfo::raise),
    ("Session.GetExecutionContext#1", execution_context),
    ("Session.GetCurrentModuleExecutionContext#1", execution_context),
    ("Session.GetModuleExecutionContext#1", module_execution_context),
    ("Dialog.Message#1", message),
    ("Dialog.Confirm#1", confirm),
    ("Dialog.StrMenu#1", str_menu),
    ("Text.StrLen#1", strlen),
    ("Text.StrPos#1", strpos),
    ("Text.StrCheckSum#1", strchecksum),
    ("Session.LogMessage#1", log_message),
    ("Session.LogMessage#2", log_message),
    ("Session.LogSecurityAudit#1", log_message),
    ("Session.LogAuditMessage#1", log_audit_message),
    ("System.Hyperlink#1", hyperlink),
    ("System.Variant2Date#1", variant_2_date),
    ("System.Variant2Time#1", variant_2_time),
    // Whether the host can create tasks is not pinned (corpus:"Test TaskScheduler Behavior"
    // pins only that CreateTask returns a task id): a run that reaches the question is refused.
    // The URL of the web client depends on the server's address, which a host has not been asked for: a run that builds
    // one is refused (corpus:"Test Final Coverage"/GetUrl_WithDefaultClientType_ReturnsUrl, corpus:"Test Final Coverage"/GetUrl_WithWebClientType_ReturnsUrl asks only that GetUrl does not throw).
    // Measured on real BC: corpus:"Probe Environment Contracts"/UserPermissions_And_AzureAdUserManagement_Answers.
    ("Session.CurrentExecutionMode#1", |_, _, _| {
        let members: std::sync::Arc<[String]> = crate::sysenum::option_members("ExecutionMode")
            .expect("a system option")
            .into();
        Ok(Value::Option(0, members))
    }),
    // The pinned corpus measured 'NAV' on its sandbox server (corpus:"Probe Environment Contracts"/SystemFunctions_Answers,
    // corpus:"Probe Environment Contracts"/EnvironmentInformation_Answers); a newer server measured 'FIN', not yet in the
    // pin (corpus-pr2655:"PV Environment Testability"). `Ctx::application_identifier` says which one a run gives. After
    // the next corpus update, corpus runs and user runs answer System Application's IsOnPrem() differently until
    // al-runner issue 12168 is closed: on the measured container the tenant id is 'common', so code that expects a Guid
    // there fails when IsOnPrem is No; an online sandbox is not measured.
    ("Session.ApplicationIdentifier#1", |c, _, _| {
        Ok(Value::Text(c.application_identifier().into()))
    }),
    ("ProductName.Full#1", |_, _, _| {
        Ok(Value::Text("Dynamics 365 Business Central".into()))
    }),
    ("ProductName.Short#1", |_, _, _| {
        Ok(Value::Text("Business Central".into()))
    }),
    ("ProductName.Marketing#1", |_, _, _| {
        Ok(Value::Text("Microsoft Dynamics 365 Business Central".into()))
    }),
    // False in a test: measured on real BC by corpus:"Probe Environment Contracts"/UserPermissions_And_AzureAdUserManagement_Answers
    // (Assert.IsFalse(TaskScheduler.CanCreateTask())); true in install code and in the Company Triggers subscribers of the install
    // session (corpus tests/al-language-install-session/IsInstallSessionTests.al:89, :94, :138, :16 "true in install code, false in the test").
    ("TaskScheduler.CanCreateTask#1", |c, _, _| {
        Ok(Value::Boolean(c.install_without_client()))
    }),
    // CreateTask, TaskExists, CancelTask and SetTaskReady keep the session's tasks: `Ctx::session_op` (al-vm tasks.rs).
    ("Session.StartSession#1", start_session),
    ("Session.StartSession#2", start_session_timeout),
    ("Session.StartSession#3", start_session_timeout_first),
    ("Text.CopyStr#1", copystr),
    ("Text.StrSubstNo#1", strsubstno),
    ("Text.UpperCase#1", uppercase),
    ("Text.LowerCase#1", lowercase),
    ("Database.Commit#1", |c, _, _| c.commit().map(|_| Value::Null)),
    ("Database.SID#1", database_sid),
    ("System.Clear#1", clear),
    ("System.ClearWithEventsTimer#1", clear_with_events_timer),
    ("System.ArrayLen#1", array_len),
    // A progress dialog is a headless no-op in a test (corpus:"Test Handlers Dialog NoOp"/ProgressDialog_OpenUpdateClose_IsNoOp_CodeAfterRuns, corpus:"Test Handlers Dialog NoOp"/ProgressDialog_DoesNotSwallowSubsequentError, corpus:"Test Handlers Dialog NoOp"/ProgressDialog_UpdateWithNoArguments_IsNoOp_CodeAfterRuns, corpus:"Test Handlers Dialog NoOp"/ProgressDialog_UpdateWithNoArguments_DoesNotSwallowSubsequentError, corpus:"Test Handlers Dialog NoOp"/Initialize).
    ("Dialog.Open#1", dialog_open),
    ("Dialog.Update#1", dialog_update),
    ("Dialog.Close#1", dialog_close),
    ("Dialog.HideSubsequentDialogs#1", dialog_hide_subsequent),
    // Reading the latest committed data is what this runtime always does (corpus:"Test BC Database Contracts"/Record_SelectLatestVersion_DoesNotThrow, corpus:"Test BC Database Contracts"/Record_SelectLatestVersion_WithTableId_DoesNotThrow).
    // Unique and not null is all the corpus asks (corpus:"Test System Extended"/GuidCreateSequentialGuid_ReturnsNonNull, corpus:"Test System Extended"/GuidCreateSequentialGuid_ReturnsUnique).
    ("Guid.CreateSequentialGuid#1", |c, _, _| Ok(Value::Guid(c.new_guid()))),
    // A TextBuilder is bounded by the Integer range; the corpus needs at least a million
    // (corpus:"Test System Extended"/TextBuilderMaxCapacity_ReturnsPositive, corpus:"Test System Extended"/TextBuilderMaxCapacity_ReturnsLargeValue).
    ("TextBuilder.MaxCapacity#1", |_, _, _| Ok(Value::Integer(i32::MAX))),
    ("Enum.AsInteger#1", enum_as_integer),
    ("Enum.Names#1", enum_names),
    ("Enum.Ordinals#1", enum_ordinals),
    ("Enum.FromInteger#1", enum_from_integer),
    ("Record.Init#1", |c, r, a| c.record(RecordOp::Init, r, a)),
    ("Record.Insert#1", |c, r, a| c.record(RecordOp::Insert, r, a)),
    ("Record.Insert#2", |c, r, a| c.record(RecordOp::Insert, r, a)),
    ("Record.Modify#1", |c, r, a| c.record(RecordOp::Modify, r, a)),
    ("Record.Delete#1", |c, r, a| c.record(RecordOp::Delete, r, a)),
    ("Record.DeleteAll#1", |c, r, a| c.record(RecordOp::DeleteAll, r, a)),
    ("Record.Get#1", |c, r, a| c.record(RecordOp::Get, r, a)),
    ("Record.Find#1", |c, r, a| c.record(RecordOp::Find, r, a)),
    ("Record.FindFirst#1", |c, r, a| c.record(RecordOp::FindFirst, r, a)),
    ("Record.FindLast#1", |c, r, a| c.record(RecordOp::FindLast, r, a)),
    ("Record.FindSet#1", |c, r, a| c.record(RecordOp::FindSet, r, a)),
    ("Record.FindSet#2", |c, r, a| c.record(RecordOp::FindSet, r, a)),
    ("Record.Next#1", |c, r, a| c.record(RecordOp::Next, r, a)),
    ("Record.Count#1", |c, r, a| c.record(RecordOp::Count, r, a)),
    ("Record.IsEmpty#1", |c, r, a| c.record(RecordOp::IsEmpty, r, a)),
    ("Record.SetRange#1", |c, r, a| c.record(RecordOp::SetRange, r, a)),
    ("Record.SetFilter#1", |c, r, a| c.record(RecordOp::SetFilter, r, a)),
    // Event subscriptions are session state; the VM intercepts these ids
    // (al-vm dispatch.rs). Registered so lowering accepts them.
    ("Session.ApplicationArea#1", vm_only),
    // ClearAll resets the running object's globals: the VM runs it (al-vm lib.rs).
    ("System.ClearAll#1", vm_only),
    ("Session.BindSubscription#1", vm_only),
    ("Session.UnbindSubscription#1", vm_only),
    // Codeunit.Run runs a codeunit and `IsInWriteTransaction` reads the transaction: both are
    // session state, run by the VM (al-vm transactions.rs).
    ("Codeunit.Run#1", vm_only),
    ("Codeunit.Run#2", vm_only),
    ("Codeunit.Run#3", vm_only),
    ("Database.IsInWriteTransaction#1", vm_only),
    // XmlPort import and export run triggers and write records: the VM runs them (al-vm xmlports.rs).
    ("Xmlport.Export#1", vm_only),
    ("Xmlport.Export#2", vm_only),
    ("Xmlport.Import#1", vm_only),
    ("Xmlport.Import#2", vm_only),
    ("Xmlport.Run#1", vm_only),
    ("Xmlport.Run#2", vm_only),
    ("Xmlport.SetSource#1", vm_only),
    ("Xmlport.SetDestination#1", vm_only),
    ("Xmlport.SetTableView#1", vm_only),
    ("Xmlport.FieldDelimiter#1", vm_only),
    ("Xmlport.FieldSeparator#1", vm_only),
    ("Xmlport.RecordSeparator#1", vm_only),
    ("Xmlport.TableSeparator#1", vm_only),
    ("Xmlport.TextEncoding#1", vm_only),
    ("Xmlport.Filename#1", vm_only),
    ("Xmlport.ImportFile#1", vm_only),
    ("Xmlport.CurrentPath#1", vm_only),
    ("Xmlport.Break#1", vm_only),
    ("Xmlport.Skip#1", vm_only),
    ("Xmlport.BreakUnbound#1", vm_only),
    ("Xmlport.Quit#1", vm_only),
    // Report runs execute triggers and write records: the VM runs them (al-vm reports.rs). The
    // ids not listed (SaveAsPdf, SaveAsXml and the other file forms, Preview, the layout accessors, Skip, Break, ...) need
    // output or behaviour the corpus does not pin and are refused in lowering.
    // A FilterPageBuilder keeps record buffers and renders views: the VM runs it (al-vm filterpage.rs).
    ("FilterPageBuilder.AddTable#1", vm_only),
    ("FilterPageBuilder.AddRecord#1", vm_only),
    ("FilterPageBuilder.AddRecordRef#1", vm_only),
    ("FilterPageBuilder.AddField#1", vm_only),
    ("FilterPageBuilder.AddField#2", vm_only),
    ("FilterPageBuilder.AddFieldNo#1", vm_only),
    ("FilterPageBuilder.Count#1", vm_only),
    ("FilterPageBuilder.GetView#1", vm_only),
    ("FilterPageBuilder.SetView#1", vm_only),
    ("FilterPageBuilder.Name#1", vm_only),
    ("FilterPageBuilder.PageCaption#1", vm_only),
    ("FilterPageBuilder.RunModal#1", vm_only),
    ("Report.Run#1", vm_only),
    ("Report.Run#3", vm_only),
    ("Report.RunModal#1", vm_only),
    ("Report.RunModal#3", vm_only),
    ("Report.Execute#1", vm_only),
    ("Report.Execute#3", vm_only),
    ("Report.WordXmlPart#1", vm_only),
    ("Report.WordXmlPart#2", vm_only),
    ("Report.Print#1", vm_only),
    ("Report.Print#2", vm_only),
    ("Report.RunRequestPage#1", vm_only),
    ("Report.RunRequestPage#2", vm_only),
    ("Report.SetTableView#1", vm_only),
    ("Report.UseRequestPage#1", vm_only),
    ("Report.ObjectId#1", vm_only),
    ("Report.IsReadOnly#1", vm_only),
    ("Report.Preview#1", vm_only),
    ("Report.TargetFormat#1", vm_only),
    ("RequestPage.Update#1", vm_only),
    ("RequestPage.Caption#1", vm_only),
    ("RequestPage.Editable#1", vm_only),
    ("RequestPage.LookupMode#1", vm_only),
    ("RequestPage.ObjectId#1", vm_only),
    ("RequestPage.Activate#1", vm_only),
    ("Report.GetSubstituteReportId#1", vm_only),
    ("Report.DefaultLayout#1", vm_only),
    ("Report.DefaultLayout#2", vm_only),
    ("Report.RDLCLayout#1", vm_only),
    ("Report.RdlcLayout#2", vm_only),
    ("Report.WordLayout#1", vm_only),
    ("Report.WordLayout#2", vm_only),
    ("Report.ExcelLayout#1", vm_only),
    ("Report.ExcelLayout#2", vm_only),
    ("Report.Language#1", vm_only),
    ("Report.FormatRegion#1", vm_only),
    // SaveAs with a stream runs the report and writes its dataset (al-vm reports.rs); SaveAs to a file
    // name (SaveAsXml, SaveAsPdf, ...) writes a file no corpus test pins and stays refused.
    ("Report.SaveAs#1", vm_only),
    ("Report.SaveAs#2", vm_only),
    // The rendering saves with a file name run only for the reports on the allow-list of ADR-040 and are refused for the
    // others when they run. SaveAsXml with a file name stays refused in lowering.
    ("Report.SaveAsPdf#1", vm_only),
    ("Report.SaveAsPdf#2", vm_only),
    ("Report.SaveAsExcel#1", vm_only),
    ("Report.SaveAsExcel#2", vm_only),
    ("Report.SaveAsWord#1", vm_only),
    ("Report.SaveAsWord#2", vm_only),
    ("Report.SaveAsHtml#1", vm_only),
    ("Report.SaveAsHtml#2", vm_only),
    ("Report.Quit#1", vm_only),
    ("Report.ShowOutput#1", vm_only),
    ("Report.ShowOutput#2", vm_only),
    ("Report.TotalsCausedBy#1", vm_only),
    ("Report.NewPage#1", vm_only),
    ("Report.PageNo#1", vm_only),
    ("Report.PrintOnlyIfDetail#1", vm_only),
    ("Report.PaperSource#1", vm_only),
    ("Report.CreateTotals#1", vm_only),
    ("Report.CreateTotals#2", vm_only),
    ("Report.Skip#1", vm_only),
    ("Report.Break#1", vm_only),
    ("System.CreateGuid#1", |c, _, _| Ok(Value::Guid(c.new_guid()))),
    // `IsNull(DotNet)`: an unassigned DotNet variable, or a .NET call that returned null, holds
    // `Null` (ADR-014). Microsoft's Azure AD Tenant Impl. and Json Impl. ask it
    // (corpus:"Probe Environment Contracts"/EnvironmentInformation_CanStartSession_AndPowerPlatformEnvironment, corpus:"Probe Environment Contracts"/EnvironmentInformation_VersionInstalled_OfTheNullAppId, corpus:"Probe Environment Contracts"/TenantAndAzureAd_Answers reaches them).
    ("System.IsNull#1", |_, _, a| {
        Ok(Value::Boolean(match a.first() {
            Some(Value::Null) => true,
            // GetLastErrorObject without a last error (corpus:"LT LEO Tests"/GetLastErrorObject_AfterClearLastError_EachFieldGuarded).
            // A `var` parameter that stands for a [RunOnClient] variable (`dotnet_sigs::RUN_ON_CLIENT_NULL`).
            Some(Value::DotNet(o)) => matches!(
                &o.kind,
                crate::value::DotNetKind::Internal { type_name, .. }
                    if type_name == crate::dotnet_sigs::NULL_EXCEPTION || type_name == crate::dotnet_sigs::RUN_ON_CLIENT_NULL
            ),
            _ => false,
        }))
    }),
    ("System.IsNullGuid#1", |_, _, a| {
        Ok(Value::Boolean(matches!(a[0], Value::Guid(g) if g == [0; 16])))
    }),
    ("Record.Reset#1", |c, r, a| c.record(RecordOp::Reset, r, a)),
    ("Record.CalcFields#1", |c, r, a| c.record(RecordOp::CalcFields, r, a)),
    ("Record.SetCurrentKey#1", |c, r, a| {
        c.record(RecordOp::SetCurrentKey, r, a)
    }),
    ("Record.Validate#1", |c, r, a| c.record(RecordOp::Validate, r, a)),
    ("Record.ValidateVariant#1", |c, r, a| c.record_validate_variant(r, a)),
    ("Record.Rename#1", |c, r, a| c.record(RecordOp::Rename, r, a)),
    ("Record.Truncate#1", |c, r, a| c.record(RecordOp::Truncate, r, a)),
    ("Record.CalcSums#1", |c, r, a| c.record(RecordOp::CalcSums, r, a)),
    ("Record.SetLoadFields#1", |c, r, a| {
        c.record(RecordOp::SetLoadFields, r, a)
    }),
    ("Record.AddLoadFields#1", |c, r, a| {
        c.record(RecordOp::AddLoadFields, r, a)
    }),
    ("Record.LoadFields#1", |c, r, a| c.record(RecordOp::LoadFields, r, a)),
    ("Record.SetBaseLoadFields#1", |c, r, a| {
        c.record(RecordOp::SetBaseLoadFields, r, a)
    }),
    ("Record.AreFieldsLoaded#1", |c, r, a| {
        c.record(RecordOp::AreFieldsLoaded, r, a)
    }),
    ("Record.SetAutoCalcFields#1", |c, r, a| {
        c.record(RecordOp::SetAutoCalcFields, r, a)
    }),
    // `ToText` of an Integer, a BigInteger, a Guid and a Byte: no thousands separator (`1000`, `2147483647`, `-9223372036854775808`),
    // a Guid with braces in upper case whatever the argument, a Byte as `Format` shows it (format-evaluate/
    // P93ScalarToText.al:180-300, corpus:"LT P93 Guid"/ToText_FixedGuid, corpus:"LT P93 Guid"/ToText_NullGuid, corpus:"LT P93 Guid"/ToText_ParseForms; corpus:"PZ Find Directions"/One).
    ("Integer.ToText#1", |_, r, _| match r.as_deref() {
        Some(Value::Integer(n)) => Ok(Value::Text(n.to_string().into())),
        other => Err(Signal::unsupported(format!("Integer.ToText on {}", other.describe()))),
    }),
    ("BigInteger.ToText#1", |_, r, _| match r.as_deref() {
        Some(Value::BigInteger(n)) => Ok(Value::Text(n.to_string().into())),
        other => Err(Signal::unsupported(format!(
            "BigInteger.ToText on {}",
            other.describe()
        ))),
    }),
    ("Guid.ToText#1", |_, r, _| guid_to_text(r)),
    ("Guid.ToText#2", |_, r, _| guid_to_text(r)),
    ("Byte.ToText#1", |c, r, _| byte_to_text(c, r)),
    ("Byte.ToText#2", |c, r, _| byte_to_text(c, r)),
    // `Date.ToText()` and `Boolean.ToText()` (Base Application's Customer Mgt. CalcLastPaymentInfo puts them in a Dictionary
    // of [Text, Text]): Format(value) with the default format, pinned by types/operators-expressions/
    // corpus:"LT P142 ToText Lang"/P142_Date_Language and P142_Boolean_Language.
    ("Date.ToText#1", |c, r, a| primitive_to_text(c, r, "Date", a)),
    ("Boolean.ToText#1", |c, r, a| primitive_to_text(c, r, "Boolean", a)),
    ("Decimal.ToText#1", |c, r, a| primitive_to_text(c, r, "Decimal", a)),
    ("Decimal.ToText#2", |c, r, a| primitive_to_text(c, r, "Decimal", a)),
    ("Boolean.ToText#2", |c, r, a| primitive_to_text(c, r, "Boolean", a)),
    ("Time.ToText#1", |c, r, a| primitive_to_text(c, r, "Time", a)),
    ("DateTime.ToText#1", |c, r, a| primitive_to_text(c, r, "DateTime", a)),
    ("Duration.ToText#1", |c, r, a| primitive_to_text(c, r, "Duration", a)),
    ("Variant.IsDefaultLayout#1", |_, r, _| is(r, "defaultlayout")),
    ("Variant.IsTestPermissions#1", |_, r, _| is(r, "testpermissions")),
    ("Variant.IsDotNet#1", |_, r, _| is(r, "DotNet")),
    ("Variant.IsAction#1", |_, r, _| is(r, "action")),
    ("Variant.IsClientType#1", |_, r, _| is(r, "clienttype")),
    ("Variant.IsDataClassification#1", |_, r, _| is(r, "dataclassification")),
    ("Variant.IsExecutionMode#1", |_, r, _| is(r, "executionmode")),
    ("Variant.IsObjectType#1", |_, r, _| is(r, "objecttype")),
    ("Variant.IsPromptMode#1", |_, r, _| is(r, "promptmode")),
    ("Variant.IsReportFormat#1", |_, r, _| is(r, "reportformat")),
    ("Variant.IsTableConnectionType#1", |_, r, _| {
        is(r, "tableconnectiontype")
    }),
    ("Variant.IsTextEncoding#1", |_, r, _| is(r, "textencoding")),
    // A Char is also a wide char; nothing else is (corpus:"LT P89 Is Misc"/WideChar_Variants: Char values
    // `WideChar,Char,`, a Byte, an Integer, a BigInteger, a Text and a two-character literal not).
    ("Variant.IsWideChar#1", |_, r, _| is(r, "Char")),
    ("Variant.IsFilterPageBuilder#1", |_, r, _| is(r, "FilterPageBuilder")),
    ("Variant.IsInStream#1", |_, r, _| is(r, "InStream")),
    ("Variant.IsOutStream#1", |_, r, _| is(r, "OutStream")),
    // `IsBinary` is No for every value the corpus puts in a Variant: numbers, text, a record, a Blob field's value, an InStream,
    // an OutStream, a TextBuilder, a FieldRef and an empty Variant (corpus:"LT P89 Is Misc" Binary_*).
    ("Variant.IsBinary#1", |_, _, _| Ok(Value::Boolean(false))),
    ("Variant.IsBoolean#1", |_, r, _| is(r, "Boolean")),
    ("Variant.IsInteger#1", |_, r, _| is(r, "Integer")),
    ("Variant.IsBigInteger#1", |_, r, _| is(r, "BigInteger")),
    ("Variant.IsDecimal#1", |_, r, _| is(r, "Decimal")),
    ("Variant.IsByte#1", |_, r, _| is(r, "Byte")),
    ("Variant.IsChar#1", |_, r, _| is(r, "Char")),
    ("Variant.IsText#1", |_, r, _| is(r, "Text")),
    ("Variant.IsCode#1", |_, r, _| is(r, "Code")),
    ("Variant.IsDate#1", |_, r, _| is(r, "Date")),
    ("Variant.IsTime#1", |_, r, _| is(r, "Time")),
    ("Variant.IsDateTime#1", |_, r, _| is(r, "DateTime")),
    ("Variant.IsDuration#1", |_, r, _| is(r, "Duration")),
    ("Variant.IsGuid#1", |_, r, _| is(r, "Guid")),
    // A Media or MediaSet value put into a Variant: the media id, as a value no Is... test answers Yes for.
    ("Media.ToVariant#1", |_, _, a| {
        let Some(Value::Guid(g)) = a.first() else {
            return unsupported("a Media value that is not a media id");
        };
        let text = crate::format::format_guid(g);
        Ok(Value::Library(
            crate::library_kind::LibraryKind::Media,
            std::rc::Rc::new(std::cell::RefCell::new(crate::value::LibraryValue::Text(text.into()))),
        ))
    }),
    // The routine that created this InStream on its own local hands it back and ends: it reads as empty
    // (corpus:"LT DC InStream Scope"/Item60_InStreamFromLocalTempBlob, corpus:"LT DC InStream Scope"/Item60_InStreamFromLocalTempRecord, corpus:"LT DC InStream Scope"/ViaLocalSource, corpus:"LT DC InStream Scope"/RH_VarInStreamFromOtherCodeunitLocalTempBlob).
    ("InStream.OwnerOutOfScope#1", crate::stream::owner_out_of_scope),
    // A Label or an OptionCaption list of an app (value, app id, what is read): the value as it is, refused where a translation
    // file of the app could change it in the language in force (ADR-053 step 1, al-runner issue 5772). With a fourth argument,
    // the Label's XLIFF unit id: the text of that unit in the language in force (ADR-053 step 2).
    ("System.TranslatedText#1", |c, _, a| {
        match a {
            [value, Value::Text(app), Value::Text(what)] => {
                c.translated_app_read(app, what)?;
                return Ok(value.clone());
            }
            [
                value,
                Value::Text(_),
                Value::Text(what),
                Value::Integer(table),
                Value::Integer(field),
                Value::Text(source),
                Value::Boolean(true),
                members @ ..,
            ] if members.len() <= 2 => {
                let reads = matches!(members.get(1), Some(Value::Boolean(true)));
                let members = match members.first() {
                    Some(Value::Text(m)) => Some(m.as_str()),
                    _ => None,
                };
                return translated_option(c, value, (what, *table, *field, source), members, reads);
            }
            [value, Value::Text(app), Value::Text(what), Value::Text(xliff), max @ ..] if max.len() <= 1 => {
                let max = match max.first() {
                    Some(Value::Integer(m)) => usize::try_from(*m).ok(),
                    _ => None,
                };
                let text = c.translated_app_text(app, what, xliff)?.map(|text| match max {
                    Some(max) => label_within_max_length(text, max),
                    None => Txt::new(text),
                });
                return Ok(text.map_or_else(|| value.clone(), Value::Text));
            }
            _ => {}
        }
        unsupported("System.TranslatedText with other arguments than a value, an app id, a text and an XLIFF id")
    }),
    // A TextConst whose text depends on the language in force (language code, text, ... in declaration order).
    ("System.TextConstText#1", |c, _, a| textconst_text(c.language(), a)),
    // An interface assigned from another interface variable: one that holds no implementation raises
    // (corpus:"LT OjT Interface Basics"/Uninitialized_AssignedFromUninitialized, Uninitialized_AssignedFromUninitialized `af224`).
    ("Interface.AssertAssigned#1", |_, _, a| match a.first() {
        Some(Value::Null) | None => raise("Interface not initialized", "InvalidOperation"),
        Some(v) => Ok(v.clone()),
    }),
    // Every other read of an interface variable (al-sema `lower/interface_read.rs` says which expressions read):
    // the same error, under an assumption only when the variable is unset (corpus-pr3163:"LT UNI Uses Tests").
    ("Interface.Read#1", |_, _, a| match a.first() {
        Some(Value::Null) | None => {
            crate::assumptions::assume(crate::assumptions::Assumption::UnassignedInterfaceRead);
            super::error::interface_use(raise("Interface not initialized", "InvalidOperation"))
        }
        Some(v) => Ok(v.clone()),
    }),
    // The search value of `Contains` and `IndexOf` on a List of interfaces: an assigned one goes on to the List, which
    // answers that it is not supported; an unset one raises the same here (corpus-pr3163:"LT UNI Uses Tests").
    ("Interface.Searched#1", |_, _, a| match a.first() {
        Some(Value::Null) | None => {
            crate::assumptions::assume(crate::assumptions::Assumption::UnassignedInterfaceRead);
            list_search_not_supported("NavInterfaceHandle")
        }
        Some(v) => Ok(v.clone()),
    }),
    // The search value of `Contains`, `IndexOf`, `LastIndexOf` and `Remove` on a List of codeunits: not supported,
    // whatever the list holds (corpus-pr3226:"TAE Codeunit Search Tests"/Remove_Empty_Alone).
    ("Codeunit.Searched#1", |_, _, _| {
        crate::assumptions::assume(crate::assumptions::Assumption::UnassignedInterfaceRead);
        list_search_not_supported("NavCodeunitHandle")
    }),
    // The search value of `Remove` and `LastIndexOf` on a List of interfaces, assigned or not
    // (corpus-pr3163:"LT UNI Uses Tests").
    ("Interface.Removed#1", |_, _, a| {
        crate::assumptions::assume(match a.first() {
            Some(Value::Null) | None => crate::assumptions::Assumption::UnassignedInterfaceRead,
            _ => crate::assumptions::Assumption::AssignedInterfaceValue,
        });
        list_search_not_supported("NavInterfaceHandle")
    }),
    // `I in [J, ...]` of assigned interfaces, `J` the first element; an unset one raised at its read. The third argument
    // says that `J` was converted to the interface of `I`: BC then names its handle type (corpus-pr3163:"LT UNI Uses Tests").
    ("Interface.Compare#2", |c, _, a| {
        let id = |v: &Value| match v {
            Value::Codeunit(i) => c.codeunit_id(i.borrow().object),
            _ => None,
        };
        let (Some(left), Some(right)) = (a.first().and_then(id), a.get(1).and_then(id)) else {
            return unsupported("`in` of interface values that hold no codeunit");
        };
        crate::assumptions::assume(crate::assumptions::Assumption::AssignedInterfaceValue);
        let right = match a.get(2) {
            Some(Value::Boolean(true)) => "NavInterfaceHandle".to_string(),
            _ => format!("Codeunit{right}"),
        };
        raise(
            format!("Unable to compare operands of type Codeunit{left} with {right}."),
            "InvalidComparison",
        )
    }),
    // A Variant assigned to an Integer: a BigInteger or a Duration beyond the Integer range raises TypeConversion:Overflow
    // (corpus:"LT VaT Convert Errors"/BigIntegerVariant_To_Integer; corpus:"LT P85 Duration Convert"/Duration_Via_Variant). Everything
    // else converts as any value does.
    // The text of a Label or TextConst going into a Variant where the lowering says (`Lowerer::text_constant_into_variant`,
    // a Label by a conditional expression: corpus:"LT Y81 Label Variant 1"): the Variant holds a TextConstant, answering
    // IsTextConstant and no IsText. A second argument `true` says the declaration is a TextConst.
    ("Variant.FromTextConstant#1", |_, _, a| {
        let from = match a.get(1) {
            Some(Value::Boolean(true)) => crate::value::TextConstFrom::TextConst,
            _ => crate::value::TextConstFrom::Label,
        };
        match a.first() {
            Some(Value::Text(t) | Value::Code(t) | Value::TextConst(t, _)) => Ok(Value::TextConst(t.clone(), from)),
            _ => unsupported("a TextConstant from a value that is no text"),
        }
    }),
    // An Option field with an OptionCaption going into a Variant where the lowering says (al-sema `lower/option_field_variant.rs`).
    ("Variant.FromOptionField#1", |_, _, a| {
        crate::conv::option_field_variant::from_builtin(a)
    }),
    ("Variant.IntoInteger#1", |_, _, a| {
        let v = a.first().cloned().unwrap_or(Value::Null);
        if let Value::BigInteger(n) | Value::Duration(n) = v {
            if i32::try_from(n).is_err() {
                return raise(
                    "The expression Variant cannot be type-converted to a Integer value.",
                    "TypeConversion:Overflow",
                );
            }
        }
        crate::ops::convert(v, &crate::value::RtType::Integer)
    }),
    // A Variant assigned to an Option variable or field: a BigInteger beyond the Integer range raises TypeConversion:Overflow
    // (corpus:"LT BigInt To Option"/QO_Variant_ToOptionVariable, corpus:"LT BigInt To Option"/QO_Variant_ToOptionField_Assign QO_Variant_ToOptionVariable, QO_Variant_ToOptionField_Assign).
    // The value is handed back unchanged; the assignment converts it.
    ("Variant.IntoOption#1", |_, _, a| {
        let v = a.first().cloned().unwrap_or(Value::Null);
        if let Value::BigInteger(n) = v {
            if i32::try_from(n).is_err() {
                return raise(
                    "The expression Variant cannot be type-converted to a Integer value.",
                    "TypeConversion:Overflow",
                );
            }
        }
        Ok(v)
    }),
    ("Variant.IsDateFormula#1", |_, r, _| is(r, "DateFormula")),
    super::variant_is::OPTION,
    super::variant_is::FROM_TRANSACTION_TYPE,
    ("Variant.IsList#1", |_, r, _| is(r, "List")),
    ("Variant.IsDictionary#1", |_, r, _| is(r, "Dictionary")),
    ("Variant.IsCodeunit#1", |_, r, _| is(r, "Codeunit")),
    // RecordId, RecordRef and FieldRef variables are library handles named after their type.
    ("Variant.IsNotification#1", |_, r, _| is(r, "Notification")),
    ("Variant.IsTextBuilder#1", |_, r, _| is(r, "TextBuilder")),
    ("Variant.IsRecordId#1", |_, r, _| is(r, "RecordId")),
    ("Variant.IsRecord#1", |_, r, _| is(r, "Record")),
    ("Variant.IsRecordRef#1", |_, r, _| is(r, "RecordRef")),
    ("Variant.IsFieldRef#1", |_, r, _| is(r, "FieldRef")),
    // Permission enforcement is not modelled (`Permissions Mock`, docs/probes-needed.md): the session
    // user reads every row, so the permission filter filters nothing. Record: corpus:"Test Record Filter":
    // 406-413 pins that it does not throw. RecordRef is the same call on the same model, not pinned itself.
    ("Record.SetPermissionFilter#1", |_, _, _| Ok(Value::Null)),
    ("RecordRef.SetPermissionFilter#1", |_, _, _| Ok(Value::Null)),
    // Kinds the value model has no variant for yet are never true.
    ("Variant.IsTextConstant#1", |_, r, _| is(r, "TextConstant")),
    ("Variant.IsAutomation#1", |_, _, _| Ok(Value::Boolean(false))),
    // IsFile is false for a Variant of another kind (corpus:"LT VaM Is Matrix"/FlagsB); one holding a File is not measured
    // (the file header of corpus:"LT VaM Is Matrix"): refused.
    ("Variant.IsFile#1", |_, r, _| match r {
        Some(v) if v.is("File") => {
            crate::native::unsupported("Variant.IsFile of a Variant that holds a File (not pinned)")
        }
        _ => Ok(Value::Boolean(false)),
    }),
];

/// `id` with `w` set while it runs (`Ctx::set_written_arg`) and cleared after, whatever it returns (the
/// `FieldRef.Value*` and `FieldRef.Validate*` entries above).
fn with_written_arg(
    c: &mut dyn Ctx,
    w: crate::fieldref_variant_cells::WrittenArg,
    id: &str,
    r: Option<&mut Value>,
    a: &mut [Value],
) -> Result<Value, Signal> {
    c.set_written_arg(Some(w));
    let out = c.ref_op(id, r, a);
    c.set_written_arg(None);
    out
}

pub(super) fn all() -> impl Iterator<Item = &'static (&'static str, NativeFn)> {
    REGISTRY
        .iter()
        .chain(crate::collections::REGISTRY)
        .chain(crate::pagebuiltins::REGISTRY)
        .chain(crate::querybuiltins::REGISTRY)
        .chain(crate::refs::REGISTRY)
        .chain(crate::refs::RECORD_REGISTRY)
        .chain(crate::datefns::REGISTRY)
        .chain(crate::mathfns::REGISTRY)
        .chain(crate::sessionfns::REGISTRY)
        .chain(crate::media::REGISTRY)
        .chain(crate::media_orphans::REGISTRY)
        .chain(crate::moduleinfo::REGISTRY)
        .chain(crate::conv::REGISTRY)
        .chain(super::variant_is::REGISTRY)
}

/// Implementations chosen per catalog signature instead of being listed by id
/// (families with many near-identical overloads: JSON, XML, streams). Built once
/// from the catalog, so a lookup is a hash probe.
pub(super) fn derived() -> &'static std::collections::HashMap<String, NativeFn> {
    static TABLE: std::sync::OnceLock<std::collections::HashMap<String, NativeFn>> = std::sync::OnceLock::new();
    TABLE.get_or_init(|| {
        let cat = crate::catalog::Catalog::shared();
        cat.signatures
            .iter()
            .filter_map(|sig| {
                crate::json::native_for(sig)
                    .or_else(|| crate::xml::native_for(sig))
                    .or_else(|| crate::stream::native_for(sig))
                    .or_else(|| crate::file::native_for(sig))
                    .or_else(|| crate::textfns::native_for(sig))
                    .or_else(|| crate::wsac::native_for(sig))
                    .or_else(|| crate::testcontexts::native_for(sig))
                    .or_else(|| crate::errorinfo::native_for(sig))
                    .or_else(|| crate::version::native_for(sig))
                    .or_else(|| crate::datatransfer::native_for(sig))
                    .or_else(|| crate::moduleinfo::native_for(sig))
                    .or_else(|| crate::sessiontypes::native_for(sig))
                    .or_else(|| crate::http::native_for(sig))
                    .map(|f| (cat.id(sig), f))
            })
            .collect()
    })
}

/// The implementations by name: the registry lists in order (the first entry for an id wins), then the
/// implementations chosen per catalog signature, then the platform's. Built once.
pub(super) fn by_name() -> &'static std::collections::HashMap<String, (Source, NativeFn)> {
    static TABLE: std::sync::OnceLock<std::collections::HashMap<String, (Source, NativeFn)>> =
        std::sync::OnceLock::new();
    TABLE.get_or_init(|| {
        let mut t = std::collections::HashMap::new();
        for (n, (i, f)) in all().enumerate() {
            t.entry((*i).to_string()).or_insert((Source::Registry(n), *f));
        }
        for (i, f) in derived() {
            t.entry(i.clone()).or_insert((Source::Derived, *f));
        }
        for (n, (i, f)) in crate::platform_native::entries().enumerate() {
            t.entry(i.to_string()).or_insert((Source::Platform(n), f));
        }
        t
    })
}

/// Where a registered native comes from: its position in [`all`], the catalog-derived family table (one entry per id),
/// or its position in the platform-native table. The test compares the table with the scan by this, not by function
/// address: a release build may give one function several addresses (a local copy per codegen unit) or fold two
/// identical functions into one.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(super) enum Source {
    Registry(usize),
    Derived,
    Platform(usize),
}

/// Ids the lowering writes that are no catalog overload and have no native of their own (the VM runs them).
pub const INVENTED_IDS: &[&str] = &[
    "Record.SetCurrFieldNo#1",
    "Record.CurrFieldNo#1",
    "Media.ToVariant#1",
    "TextBuilder.AppendFieldValue#1",
    "Interface.AssertAssigned#1",
    "Interface.Read#1",
    "List.AddRangeInterfaces#1",
    "Interface.Searched#1",
    "Interface.Removed#1",
    "Codeunit.Searched#1",
    "Interface.Compare#2",
    "Variant.FromOptionField#1",
    "Variant.FromTextConstant#1",
    "Variant.FromTransactionType#1",
    "Variant.IntoInteger#1",
    "Variant.IntoOption#1",
    "Variant.Into#1",
    "Text.MaxStrLenOfVarParameter#1",
    "InStream.OwnerOutOfScope#1",
    "System.TranslatedText#1",
    "System.TextConstText#1",
    "Report.LayoutListExportStream#1",
];

/// Every name that gets a [`BuiltinId`]: the catalog's overloads of every version, the registered natives
/// and the invented ids. Sorted, unique. This is what `builtin_ids.rs` is generated from.
pub fn all_builtin_names() -> Vec<String> {
    let cat = crate::catalog::Catalog::shared();
    let mut names: std::collections::BTreeSet<String> = cat.signatures.iter().map(|s| cat.id(s)).collect();
    names.extend(by_name().keys().cloned());
    names.extend(INVENTED_IDS.iter().map(|s| (*s).to_string()));
    names.into_iter().collect()
}

/// The implementation of builtin `id`, if any: one array index into a table built once (the VM's own
/// builtins have no entry).
pub fn by_id(id: crate::builtin_id::BuiltinId) -> Option<NativeFn> {
    table().get(id.index()).copied().flatten().map(|(_, f)| f)
}

/// The table [`by_id`] reads: one slot per [`BuiltinId`], with where its native comes from.
pub(super) fn table() -> &'static [Option<(Source, NativeFn)>] {
    static TABLE: std::sync::OnceLock<Vec<Option<(Source, NativeFn)>>> = std::sync::OnceLock::new();
    TABLE.get_or_init(|| {
        let names = by_name();
        crate::builtin_id::BuiltinId::all()
            .map(|i| names.get(i.name()).copied())
            .collect()
    })
}

/// The implementation registered for overload `id`, if any.
pub fn lookup(id: &str) -> Option<NativeFn> {
    crate::builtin_id::BuiltinId::of(id).and_then(by_id)
}

/// Where [`lookup`] finds the native of `id`, read from the table.
#[cfg(test)]
pub(super) fn source_in_table(id: &str) -> Option<Source> {
    crate::builtin_id::BuiltinId::of(id)
        .and_then(|i| table().get(i.index()).copied().flatten())
        .map(|(s, _)| s)
}

/// Where [`lookup`] found the native of `id` before the table: a scan in the same order. The test compares the two.
#[cfg(test)]
pub(super) fn source_by_scan(id: &str) -> Option<Source> {
    all()
        .position(|(i, _)| *i == id)
        .map(Source::Registry)
        .or_else(|| derived().contains_key(id).then_some(Source::Derived))
        .or_else(|| {
            crate::platform_native::entries()
                .position(|(i, _)| i == id)
                .map(Source::Platform)
        })
}

/// Every registered id, for the conformance test.
pub fn registered_ids() -> Vec<&'static str> {
    all()
        .map(|(i, _)| *i)
        .chain(derived().keys().map(String::as_str))
        .collect()
}

/// The translated `text` of a Label with MaxLength `max`, from the unit of the language in force: a text of more than `max`
/// UTF-16 units reads its first `max` units, a split surrogate pair keeping its high half (ADR-068), whatever the language.
/// Measured under 1030 for every declaration, maxwidth and target the probes read, under 1031 with a de-DE unit and under 1043
/// with an nl-NL unit (assumption `xliff-label-cut-to-maxlength`: corpus PR 1862 TranslatedCaptionsDa.al LabelsWithMaxLength;
/// corpus PR 1880 LabelMaxLengthShapesDa.al:149-307; corpus PR 1896 at 425afaf5 LabelMaxLengthGeneralDa.al:483-789 for 1030,
/// :791-802 for 1031 and :804-819 for 1043).
pub(super) fn label_within_max_length(text: String, max: usize) -> Txt {
    let units: Vec<u16> = text.encode_utf16().collect();
    match units.len() > max {
        true => {
            crate::assumptions::assume(crate::assumptions::Assumption::XliffLabelCutToMaxLength);
            Txt::from_units(&units[..max])
        }
        false => Txt::new(text),
    }
}

/// An OptionCaption read through `System.TranslatedText#1` with its field (ADR-053 step 2). An Option value takes the
/// captions in force (`Ctx::option_captions_in_force`; corpus:"LT TA Xliff Tests"/TA_Captions_And_Options, Format `Tweede`
/// and `Derde` under 1043). With the field's `members`, `value` is the text an Evaluate reads, against the list of
/// `Ctx::translated_option_caption`: a translated caption becomes its member's name, and a member
/// name that is also its source caption stays (`evaluate::translated_member_text`). With `evaluate_reads_them` (the lowering
/// marks an Evaluate that reads the captions itself) the text stays.
fn translated_option(
    c: &mut dyn Ctx,
    value: &Value,
    (what, table, field, source): (&str, i32, i32, &str),
    members: Option<&str>,
    evaluate_reads_them: bool,
) -> Result<Value, Signal> {
    // An Option value: the one owner of the captions (al-vm `option_captions.rs`).
    if let (Value::Option(o, current), None) = (value, members) {
        let Some(shown) = c.option_captions_in_force(table, field)? else {
            return Ok(value.clone());
        };
        if shown.texts.len() != current.len() || shown.texts == *current {
            return Ok(value.clone());
        }
        if !shown.pinned {
            crate::assumptions::assume(crate::assumptions::Assumption::TranslatedOptionFieldrefValueText);
        }
        return Ok(Value::Option(*o, shown.texts));
    }
    // The Evaluate reads the captions itself, in every language (`evaluate::translated_caption`).
    if matches!((value, members), (Value::Text(_), Some(_))) && evaluate_reads_them {
        return Ok(value.clone());
    }
    let Some(list) = c.translated_option_caption(table, field)? else {
        return Ok(value.clone());
    };
    let captions: Vec<String> = list.split(',').map(str::to_string).collect();
    match (value, members) {
        (Value::Text(_), Some(members)) => crate::evaluate::translated_member_text(value, &captions, members, source),
        _ => unsupported(format!("{what} translated, read from this kind of value (not pinned)")),
    }
}
