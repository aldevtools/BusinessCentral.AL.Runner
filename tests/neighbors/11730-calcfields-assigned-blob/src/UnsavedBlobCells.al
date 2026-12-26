// The cells of the corpus probe for al-runner issue 11730 (corpus codeunit 97733, tests CalcFields_*): what CalcFields leaves in a
// Blob field whose value is not saved. Every expected value is what BC 28.5 gave. "name=value": '-' is a Blob without a value.
table 50110 "NCB Cells Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Key1; Integer) { DataClassification = SystemMetadata; }
        field(2; Content; Blob) { DataClassification = SystemMetadata; }
        field(3; Info; Text[30]) { DataClassification = SystemMetadata; }
        field(4; Second; Blob) { DataClassification = SystemMetadata; }
        field(5; Third; Blob) { DataClassification = SystemMetadata; }
        field(6; Uncompressed; Blob) { DataClassification = SystemMetadata; Compressed = false; }
    }

    keys
    {
        key(PK; Key1) { Clustered = true; }
    }

    procedure AssignContent(var Source: Record "NCB Cells Row")
    begin
        Content := Source.Content;
    end;

    procedure CalcContent()
    begin
        CalcFields(Content);
    end;
}

tableextension 50111 "NCB Cells Ext" extends "NCB Cells Row"
{
    fields
    {
        field(50111; Added; Blob) { DataClassification = SystemMetadata; }
    }
}

table 50112 "NCB Cells Temp Table"
{
    TableType = Temporary;
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Key1; Integer) { DataClassification = SystemMetadata; }
        field(2; Content; Blob) { DataClassification = SystemMetadata; }
    }

    keys
    {
        key(PK; Key1) { Clustered = true; }
    }
}

codeunit 50113 "NCB Cells Run"
{
    TableNo = "NCB Cells Row";

    trigger OnRun()
    var
        Source: Record "NCB Cells Row" temporary;
        OS: OutStream;
    begin
        case Rec.Info of
            'failed run':
                Error('fails');
            'successful run':
                exit;
        end;
        if Rec.Info <> 'fill' then begin
            Rec.CalcFields(Content);
            exit;
        end;
        Rec.Info := '';
        Source.Content.CreateOutStream(OS);
        OS.WriteText('new');
        Rec.Content := Source.Content;
    end;
}

codeunit 50114 "NCB Cell Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Seen: Text;

    [Test]
    procedure Cell_Plain()
    begin
        Seen := '';
        StoredCells('', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_Plain_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', '', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_TwoWrites()
    begin
        Seen := '';
        StoredCells('', 'two writes', '', '');
        Check('inserted=new2; get=new2; filled=old; none=-');
    end;

    [Test]
    procedure Cell_TwoWrites_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'two writes', '', '');
        Check('inserted=new2; filled=old; none=-');
    end;

    [Test]
    procedure Cell_ManyWrites()
    begin
        Seen := '';
        StoredCells('', 'many writes', '', '');
        Check('inserted=1234567890123456789012345; get=1234567890123456789012345; filled=old; none=-');
    end;

    [Test]
    procedure Cell_ManyWrites_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'many writes', '', '');
        Check('inserted=1234567890123456789012345; filled=old; none=-');
    end;

    [Test]
    procedure Cell_WriteAfterAssignment()
    begin
        Seen := '';
        StoredCells('', 'assign, write', '', '');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_WriteAfterAssignment_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'assign, write', '', '');
        Check('inserted=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_TwoWritesAfterAssignment()
    begin
        Seen := '';
        StoredCells('', 'assign, two writes', '', '');
        Check('inserted=new2; get=new2; filled=old; none=-');
    end;

    [Test]
    procedure Cell_TwoWritesAfterAssignment_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'assign, two writes', '', '');
        Check('inserted=new2; filled=old; none=-');
    end;

    [Test]
    procedure Cell_ManyWritesAfterAssignment()
    begin
        Seen := '';
        StoredCells('', 'assign, many writes', '', '');
        Check('inserted=1234567890123456789012345; get=1234567890123456789012345; filled=old; none=-');
    end;

    [Test]
    procedure Cell_ManyWritesAfterAssignment_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'assign, many writes', '', '');
        Check('inserted=1234567890123456789012345; filled=old; none=-');
    end;

    [Test]
    procedure Cell_AssignmentAfterWrite_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'write, assign', '', '');
        Check('inserted=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_AssignedTwice()
    begin
        Seen := '';
        StoredCells('', 'assign, assign stored', '', '');
        Check('inserted=stored; get=stored; filled=old; none=-');
    end;

    [Test]
    procedure Cell_AssignedTwice_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'assign, assign stored', '', '');
        Check('inserted=stored; filled=old; none=-');
    end;

    [Test]
    procedure Cell_AssignedThenEmptySource()
    begin
        Seen := '';
        StoredCells('', 'assign, assign empty', '', '');
        Check('inserted=-; get=-; filled=old; none=-');
    end;

    [Test]
    procedure Cell_AssignedThenEmptySource_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'assign, assign empty', '', '');
        Check('inserted=-; filled=old; none=-');
    end;

    [Test]
    procedure Cell_ChainedAssignment_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'assign chained', '', '');
        Check('inserted=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_SourceWrittenAfterCalcFields()
    begin
        Seen := '';
        StoredCells('', 'assign calc written', '', '');
        Check('inserted=written; get=written; filled=old; none=-');
    end;

    [Test]
    procedure Cell_SourceWrittenAfterCalcFields_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'assign calc written', '', '');
        Check('inserted=written; filled=old; none=-');
    end;

    [Test]
    procedure Cell_SourceInserted()
    begin
        Seen := '';
        StoredCells('', 'assign inserted', '', '');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_SourceInserted_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'assign inserted', '', '');
        Check('inserted=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_OtherFieldOfSameRecord_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'assign own field', '', '');
        Check('inserted=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_Validate()
    begin
        Seen := '';
        StoredCells('', 'validate', '', '');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_Validate_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'validate', '', '');
        Check('inserted=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_CopyStream()
    begin
        Seen := '';
        StoredCells('', 'copystream', '', '');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_CopyStream_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'copystream', '', '');
        Check('inserted=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_SourceFilledByCopyStream_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'assign copystream', '', '');
        Check('inserted=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_EmptyWrite()
    begin
        Seen := '';
        StoredCells('', 'empty write', '', '');
        Check('inserted=-; get=-; filled=old; none=-');
    end;

    [Test]
    procedure Cell_EmptyWrite_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'empty write', '', '');
        Check('inserted=-; filled=old; none=-');
    end;

    [Test]
    procedure Cell_Cleared()
    begin
        Seen := '';
        StoredCells('', 'clear', '', '');
        Check('inserted=-; get=-; filled=old; none=-');
    end;

    [Test]
    procedure Cell_Cleared_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'clear', '', '');
        Check('inserted=-; filled=old; none=-');
    end;

    [Test]
    procedure Cell_Variant_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'variant', '', '');
        Check('inserted=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_FieldRefValue_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'fieldref', '', '');
        Check('inserted=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_TransferFields()
    begin
        Seen := '';
        StoredCells('', 'transferfields', '', '');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_TransferFields_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'transferfields', '', '');
        Check('inserted=-; filled=old; none=-');
    end;

    [Test]
    procedure Cell_RecordRefWrite()
    begin
        Seen := '';
        StoredCells('', 'recordref', '', '');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_RecordRefWrite_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'recordref', '', '');
        Check('inserted=-; filled=old; none=-');
    end;

    [Test]
    procedure Cell_FilledInTableProcedure()
    begin
        Seen := '';
        StoredCells('', 'table procedure', '', '');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_FilledInTableProcedure_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'table procedure', '', '');
        Check('inserted=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_FilledInCodeunitRun()
    begin
        Seen := '';
        StoredCells('', 'codeunit run', '', '');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_FilledInCodeunitRun_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'codeunit run', '', '');
        Check('inserted=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_ErrorAfterFillInTryFunction()
    // The TryFunction fills the Blob, then raises an error; the caller catches it.
    begin
        Seen := '';
        StoredCells('', 'try error', '', '');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_ErrorAfterFillInTryFunction_Temporary()
    // The TryFunction fills the Blob, then raises an error; the caller catches it.
    begin
        Seen := '';
        TemporaryCells('', 'try error', '', '');
        Check('inserted=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_LoadedBefore()
    begin
        Seen := '';
        StoredCells('calc', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_LoadedBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('calc', '', '', '');
        Check('inserted assign=-; inserted write=-; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_ModifiedBefore()
    begin
        Seen := '';
        StoredCells('modify', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_ModifiedBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('modify', '', '', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_CommittedBefore()
    begin
        Seen := '';
        StoredCells('commit', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_CommittedBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('commit', '', '', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_RowInsideFilter_Temporary()
    begin
        Seen := '';
        TemporaryCells('filter inside', '', '', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_RowOutsideFilter_Temporary()
    begin
        Seen := '';
        TemporaryCells('filter outside', '', '', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_ReadWithFindFirst()
    begin
        Seen := '';
        StoredCells('findfirst', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_ReadWithFindFirst_Temporary()
    begin
        Seen := '';
        TemporaryCells('findfirst', '', '', '');
        Check('inserted assign=-; inserted write=-; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_ReadWithFindSetNext()
    begin
        Seen := '';
        StoredCells('findset', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_ReadWithFindSetNext_Temporary()
    begin
        Seen := '';
        TemporaryCells('findset', '', '', '');
        Check('inserted assign=-; inserted write=-; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_ReadWithGetBySystemId()
    begin
        Seen := '';
        StoredCells('getbysystemid', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_ReadWithGetBySystemId_Temporary()
    begin
        Seen := '';
        TemporaryCells('getbysystemid', '', '', '');
        Check('inserted assign=-; inserted write=-; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_ReadWithSetLoadFields()
    begin
        Seen := '';
        StoredCells('loadfields', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_ReadWithSetLoadFields_Temporary()
    begin
        Seen := '';
        TemporaryCells('loadfields', '', '', '');
        Check('inserted assign=-; inserted write=-; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_KeyChangedBefore()
    begin
        Seen := '';
        StoredCells('key changed', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_KeyChangedBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('key changed', '', '', '');
        Check('inserted assign=-; inserted write=-; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_KeyAssignedAgainBefore()
    begin
        Seen := '';
        StoredCells('key same', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_KeyAssignedAgainBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('key same', '', '', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_KeyValidatedBefore()
    begin
        Seen := '';
        StoredCells('key validated', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_KeyValidatedBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('key validated', '', '', '');
        Check('inserted assign=-; inserted write=-; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_KeyEvaluatedBefore()
    begin
        Seen := '';
        StoredCells('key evaluated', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_KeyEvaluatedBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('key evaluated', '', '', '');
        Check('inserted assign=-; inserted write=-; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_PositionSetBefore()
    begin
        Seen := '';
        StoredCells('position', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_PositionSetBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('position', '', '', '');
        Check('inserted assign=-; inserted write=-; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_InsertedAgainBefore()
    begin
        Seen := '';
        StoredCells('insert again', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=new; none write=new');
    end;

    [Test]
    procedure Cell_InsertedAgainBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('insert again', '', '', '');
        Check('inserted assign=-; inserted write=-; filled assign=old; filled write=old; none assign=new; none write=new');
    end;

    [Test]
    procedure Cell_FailedRunBefore()
    begin
        Seen := '';
        StoredCells('failed run', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_FailedRunBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('failed run', '', '', '');
        Check('inserted assign=-; inserted write=-; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_SuccessfulRunBefore()
    begin
        Seen := '';
        StoredCells('successful run', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_SuccessfulRunBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('successful run', '', '', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_RecordAssignedBefore()
    begin
        Seen := '';
        StoredCells('record copy', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_RecordAssignedBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('record copy', '', '', '');
        Check('inserted assign=-; inserted write=-; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_RecordInRecordRefBefore()
    begin
        Seen := '';
        StoredCells('recordref', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_RecordInRecordRefBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('recordref', '', '', '');
        Check('inserted assign=-; inserted write=-; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_InitBefore()
    begin
        Seen := '';
        StoredCells('init', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_InitBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('init', '', '', '');
        Check('inserted assign=-; inserted write=-; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_SecondRowBefore()
    begin
        Seen := '';
        StoredCells('second row', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=new; filled write=new; none assign=new; none write=new');
    end;

    [Test]
    procedure Cell_RenamedBefore()
    begin
        Seen := '';
        StoredCells('rename', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_RenamedBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('rename', '', '', '');
        Check('inserted assign=new; inserted write=new; filled assign=new; filled write=new; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_DeletedAndInsertedBefore()
    begin
        Seen := '';
        StoredCells('delete and insert', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=new; filled write=new; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_DeletedAndInsertedBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('delete and insert', '', '', '');
        Check('inserted assign=new; inserted write=new; filled assign=new; filled write=new; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_SecondRowThenFirst()
    begin
        Seen := '';
        StoredCells('second row', '', 'first row', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_SavedBetweenAssignments()
    begin
        Seen := '';
        StoredCells('', 'assign, save, assign stored', '', '');
        Check('inserted=new; get=new; filled=new; none=-');
    end;

    [Test]
    procedure Cell_SavedBetweenAssignments_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'assign, save, assign stored', '', '');
        Check('inserted=new; filled=new; none=-');
    end;

    [Test]
    procedure Cell_SavedBetweenAssignmentAndWrite()
    begin
        Seen := '';
        StoredCells('', 'assign, save, write', '', '');
        Check('inserted=new; get=new; filled=new; none=-');
    end;

    [Test]
    procedure Cell_SavedBetweenAssignmentAndWrite_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'assign, save, write', '', '');
        Check('inserted=new; filled=new; none=-');
    end;

    [Test]
    procedure Cell_OtherFieldWritten()
    begin
        Seen := '';
        StoredCells('', '', 'other field', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OtherFieldWritten_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'other field', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_SetRangeBetween_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'filter outside', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OtherBlobCalculated()
    begin
        Seen := '';
        StoredCells('', '', 'calc second', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OtherBlobCalculated_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'calc second', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_ModifyBetween_Temporary()
    // The Modify saves the value; without a row it fails and is caught.
    begin
        Seen := '';
        TemporaryCells('', '', 'modify', '');
        Check('inserted assign=new; inserted write=new; filled assign=new; filled write=new; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_CommitBetween()
    begin
        Seen := '';
        StoredCells('', '', 'commit', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_CommitBetween_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'commit', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_TryFunctionFailedBetween()
    begin
        Seen := '';
        StoredCells('', '', 'try error', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_TryFunctionFailedBetween_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'try error', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_KeyChangedBetween()
    begin
        Seen := '';
        StoredCells('', '', 'key changed', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_KeyChangedBetween_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'key changed', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_InsertedAgainBetween()
    begin
        Seen := '';
        StoredCells('', '', 'insert again', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=new; none write=new');
    end;

    [Test]
    procedure Cell_InsertedAgainBetween_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'insert again', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=new; none write=new');
    end;

    [Test]
    procedure Cell_FailedRunBetween()
    begin
        Seen := '';
        StoredCells('', '', 'failed run', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_FailedRunBetween_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'failed run', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_InitBetween()
    begin
        Seen := '';
        StoredCells('', '', 'init', '');
        Check('inserted assign=-; inserted write=-; get assign=-; get write=-; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_InitBetween_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'init', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_DeletedAndInsertedBetween()
    begin
        Seen := '';
        StoredCells('', '', 'delete and insert', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=new; filled write=new; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_DeletedAndInsertedBetween_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'delete and insert', '');
        Check('inserted assign=-; inserted write=-; filled assign=new; filled write=new; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_FailedGetBetween()
    begin
        Seen := '';
        StoredCells('', '', 'failed get', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_FailedGetBetween_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'failed get', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_RecordAssigned()
    begin
        Seen := '';
        StoredCells('', '', 'record copy', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_RecordAssigned_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'record copy', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_RecordInVariant()
    begin
        Seen := '';
        StoredCells('', '', 'variant', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_RecordInVariant_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'variant', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_RecordInRecordRef_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'recordref', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OtherVariableEmptiesRow()
    begin
        Seen := '';
        StoredCells('', '', 'other clears', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=new; filled write=new; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OtherVariableEmptiesRow_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'other clears', '');
        Check('inserted assign=-; inserted write=-; filled assign=-; filled write=-; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OtherVariableFillsRow()
    begin
        Seen := '';
        StoredCells('', '', 'other fills', '');
        Check('inserted assign=other; inserted write=other; get assign=other; get write=other; filled assign=other; filled write=other; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OtherVariableFillsRow_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'other fills', '');
        Check('inserted assign=other; inserted write=other; filled assign=other; filled write=other; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OtherVariableModifiesInfo()
    begin
        Seen := '';
        StoredCells('', '', 'other info', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OtherVariableModifiesInfo_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'other info', '');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OtherVariableDeletesRow_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'other deletes', '');
        Check('inserted assign=-; inserted write=-; filled assign=-; filled write=-; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OtherVariableReplacesRow()
    begin
        Seen := '';
        StoredCells('', '', 'other replaces', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=new; filled write=new; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OtherVariableReplacesRow_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'other replaces', '');
        Check('inserted assign=-; inserted write=-; filled assign=-; filled write=-; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OtherVariableRenamesRow_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'other renames', '');
        Check('inserted assign=-; inserted write=-; filled assign=-; filled write=-; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_KeyOfNoRow_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'key none', '');
        Check('inserted assign=-; inserted write=-; filled assign=-; filled write=-; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_KeyOfEmptyRow()
    begin
        Seen := '';
        StoredCells('', '', 'key empty', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=new; filled write=new; none assign=new; none write=new');
    end;

    [Test]
    procedure Cell_KeyOfEmptyRow_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'key empty', '');
        Check('inserted assign=-; inserted write=-; filled assign=-; filled write=-; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_KeyOfFilledRow()
    begin
        Seen := '';
        StoredCells('', '', 'key filled', '');
        Check('inserted assign=other; inserted write=other; get assign=other; get write=other; filled assign=other; filled write=other; none assign=other; none write=other');
    end;

    [Test]
    procedure Cell_KeyOfFilledRow_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', 'key filled', '');
        Check('inserted assign=other; inserted write=other; filled assign=other; filled write=other; none assign=other; none write=other');
    end;

    [Test]
    procedure Cell_CalcInTableProcedure()
    begin
        Seen := '';
        StoredCells('', '', '', 'table procedure');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_CalcInTableProcedure_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', '', 'table procedure');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_CalcInCodeunitRun()
    begin
        Seen := '';
        StoredCells('', '', '', 'codeunit run');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_CalcInCodeunitRun_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', '', 'codeunit run');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_CalcOnValueParameter()
    begin
        Seen := '';
        StoredCells('', '', '', 'value parameter');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_CalcOnRecordRef_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', '', 'recordref');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_CalcTwice()
    begin
        Seen := '';
        StoredCells('', '', '', 'twice');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_CalcTwice_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', '', 'twice');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_CalcWithOtherBlob()
    begin
        Seen := '';
        StoredCells('', '', '', 'both');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_CalcWithOtherBlob_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', '', 'both');
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_InStreamOpenedBefore()
    // The text read from an InStream that was opened on the value before CalcFields, then the Blob.
    begin
        Seen := '';
        StoredCells('', '', '', 'instream');
        Check('inserted assign=new/new; inserted write=new/new; get assign=new/new; get write=new/new; filled assign=old/old; filled write=old/old; none assign=new/-; none write=new/-');
    end;

    [Test]
    procedure Cell_InStreamOpenedBefore_Temporary()
    // The text read from an InStream that was opened on the value before CalcFields, then the Blob.
    begin
        Seen := '';
        TemporaryCells('', '', '', 'instream');
        Check('inserted assign=new/new; inserted write=new/new; filled assign=old/old; filled write=old/old; none assign=/-; none write=/-');
    end;

    [Test]
    procedure Cell_OutStreamOpenedBefore()
    // An OutStream opened on the value before CalcFields writes after it.
    begin
        Seen := '';
        StoredCells('', '', '', 'outstream');
        Check('inserted assign=ZZw; inserted write=ZZw; get assign=ZZw; get write=ZZw; filled assign=ZZd; filled write=ZZd; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OutStreamOpenedBefore_Temporary()
    // An OutStream opened on the value before CalcFields writes after it.
    begin
        Seen := '';
        TemporaryCells('', '', '', 'outstream');
        Check('inserted assign=new; inserted write=new; filled assign=ZZd; filled write=ZZd; none assign=ZZ; none write=ZZ');
    end;

    [Test]
    procedure Cell_TwoFields()
    begin
        Seen := '';
        StoredCells('', 'two fields', '', 'two fields');
        Check('inserted=new second=new third=; get=new second=new third=; filled=old second=old third=; none=- second= third=');
    end;

    [Test]
    procedure Cell_TwoFields_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'two fields', '', 'two fields');
        Check('inserted=new second=new third=; filled=old second=old third=old; none=- second= third=');
    end;

    [Test]
    procedure Cell_ThreeFields()
    begin
        Seen := '';
        StoredCells('', 'three fields', '', 'three fields');
        Check('inserted=new second=new third=new; get=new second=new third=new; filled=old second=old third=old; none=- second= third=');
    end;

    [Test]
    procedure Cell_ThreeFields_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'three fields', '', 'three fields');
        Check('inserted=new second=new third=new; filled=old second=old third=old; none=- second= third=');
    end;

    [Test]
    procedure Cell_UncompressedField()
    begin
        Seen := '';
        StoredCells('', 'uncompressed', '', 'uncompressed');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_UncompressedField_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'uncompressed', '', 'uncompressed');
        Check('inserted=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_ExtensionField()
    begin
        Seen := '';
        StoredCells('', 'extension', '', 'extension');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_ExtensionField_Temporary()
    begin
        Seen := '';
        TemporaryCells('', 'extension', '', 'extension');
        Check('inserted=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_TemporaryTable()
    begin
        Seen := '';
        TemporaryTableCells();
        Check('inserted assign=new; inserted write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_InsertedTemporaryRecord_Assigned()
    begin
        Seen := '';
        RecordMoveCells('temporary inserted', 'assign');
        Check('empty=new; empty saved=-; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_InsertedTemporaryRecord_SetTable()
    begin
        Seen := '';
        RecordMoveCells('temporary inserted', 'settable');
        Check('empty=new; empty saved=-; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_InsertedTemporaryRecord_Copied()
    begin
        Seen := '';
        RecordMoveCells('temporary inserted', 'copy');
        Check('empty=new; empty saved=-; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_InsertedTemporaryRecord_TransferFields()
    begin
        Seen := '';
        RecordMoveCells('temporary inserted', 'transferfields');
        Check('empty=new; empty saved=new; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_CalculatedTemporaryRecord_Assigned()
    begin
        Seen := '';
        RecordMoveCells('temporary calculated', 'assign');
        Check('empty=new; empty saved=new; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_CalculatedTemporaryRecord_SetTable()
    begin
        Seen := '';
        RecordMoveCells('temporary calculated', 'settable');
        Check('empty=new; empty saved=new; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_CalculatedTemporaryRecord_Copied()
    begin
        Seen := '';
        RecordMoveCells('temporary calculated', 'copy');
        Check('empty=new; empty saved=new; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_CalculatedTemporaryRecord_TransferFields()
    begin
        Seen := '';
        RecordMoveCells('temporary calculated', 'transferfields');
        Check('empty=new; empty saved=new; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_UnsavedTemporaryRecord_Assigned()
    begin
        Seen := '';
        RecordMoveCells('temporary unsaved', 'assign');
        Check('empty=new; empty saved=new; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_CalculatedStoredRecord_Assigned()
    begin
        Seen := '';
        RecordMoveCells('stored calculated', 'assign');
        Check('empty=new; empty saved=new; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_CalculatedStoredRecord_SetTable()
    begin
        Seen := '';
        RecordMoveCells('stored calculated', 'settable');
        Check('empty=new; empty saved=new; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_CalculatedStoredRecord_Copied()
    begin
        Seen := '';
        RecordMoveCells('stored calculated', 'copy');
        Check('empty=new; empty saved=new; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_CalculatedStoredRecord_TransferFields()
    begin
        Seen := '';
        RecordMoveCells('stored calculated', 'transferfields');
        Check('empty=new; empty saved=new; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_SavedInsertedThenOtherEmpties()
    begin
        Seen := '';
        SavedCells('inserted', 'other clears');
        Check('after=mine');
    end;

    [Test]
    procedure Cell_SavedInsertedThenOtherFills()
    begin
        Seen := '';
        SavedCells('inserted', 'other fills');
        Check('after=other');
    end;

    [Test]
    procedure Cell_SavedInsertedThenOtherDeletes()
    begin
        Seen := '';
        SavedCells('inserted', 'other deletes');
        Check('after=-');
    end;

    [Test]
    procedure Cell_SavedInsertedThenKeyOfNoRow()
    begin
        Seen := '';
        SavedCells('inserted', 'key none');
        Check('after=-');
    end;

    [Test]
    procedure Cell_SavedModifiedThenOtherEmpties()
    begin
        Seen := '';
        SavedCells('modified', 'other clears');
        Check('after=mine');
    end;

    [Test]
    procedure Cell_SavedModifiedThenOtherFills()
    begin
        Seen := '';
        SavedCells('modified', 'other fills');
        Check('after=other');
    end;

    [Test]
    procedure Cell_SavedModifiedThenOtherDeletes()
    begin
        Seen := '';
        SavedCells('modified', 'other deletes');
        Check('after=-');
    end;

    [Test]
    procedure Cell_SavedModifiedThenKeyOfNoRow()
    begin
        Seen := '';
        SavedCells('modified', 'key none');
        Check('after=-');
    end;

    [Test]
    procedure Cell_SavedLoadedThenOtherEmpties()
    begin
        Seen := '';
        SavedCells('loaded', 'other clears');
        Check('after=mine');
    end;

    [Test]
    procedure Cell_SavedLoadedThenOtherFills()
    begin
        Seen := '';
        SavedCells('loaded', 'other fills');
        Check('after=other');
    end;

    [Test]
    procedure Cell_SavedLoadedThenOtherDeletes()
    begin
        Seen := '';
        SavedCells('loaded', 'other deletes');
        Check('after=-');
    end;

    [Test]
    procedure Cell_SavedLoadedThenKeyOfNoRow()
    begin
        Seen := '';
        SavedCells('loaded', 'key none');
        Check('after=-');
    end;

    [Test]
    procedure Cell_UnsavedTemporaryRecord_SetTable()
    begin
        Seen := '';
        RecordMoveCells('temporary unsaved', 'settable');
        Check('empty=new; empty saved=new; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_UnsavedTemporaryRecord_Copied()
    begin
        Seen := '';
        RecordMoveCells('temporary unsaved', 'copy');
        Check('empty=new; empty saved=new; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_UnsavedTemporaryRecord_TransferFields()
    begin
        Seen := '';
        RecordMoveCells('temporary unsaved', 'transferfields');
        Check('empty=new; empty saved=new; empty then assigned=stored; empty then assigned saved=stored; filled=old; filled saved=old; filled then assigned=old; filled then assigned saved=old; none=-; none then assigned=-');
    end;

    [Test]
    procedure Cell_AssignmentAfterWrite()
    begin
        Seen := '';
        StoredCells('', 'write, assign', '', '');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_ChainedAssignment()
    begin
        Seen := '';
        StoredCells('', 'assign chained', '', '');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_OtherFieldOfSameRecord()
    begin
        Seen := '';
        StoredCells('', 'assign own field', '', '');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_SourceFilledByCopyStream()
    begin
        Seen := '';
        StoredCells('', 'assign copystream', '', '');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_Variant()
    begin
        Seen := '';
        StoredCells('', 'variant', '', '');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_FieldRefValue()
    begin
        Seen := '';
        StoredCells('', 'fieldref', '', '');
        Check('inserted=new; get=new; filled=old; none=-');
    end;

    [Test]
    procedure Cell_RowInsideFilter()
    begin
        Seen := '';
        StoredCells('filter inside', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_RowOutsideFilter()
    begin
        Seen := '';
        StoredCells('filter outside', '', '', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_SetRangeBetween()
    begin
        Seen := '';
        StoredCells('', '', 'filter outside', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_ModifyBetween()
    // The Modify saves the value; without a row it fails and is caught.
    begin
        Seen := '';
        StoredCells('', '', 'modify', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=new; filled write=new; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_RecordInRecordRef()
    begin
        Seen := '';
        StoredCells('', '', 'recordref', '');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OtherVariableDeletesRow()
    begin
        Seen := '';
        StoredCells('', '', 'other deletes', '');
        Check('inserted assign=-; inserted write=-; get assign=-; get write=-; filled assign=-; filled write=-; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_OtherVariableRenamesRow()
    begin
        Seen := '';
        StoredCells('', '', 'other renames', '');
        Check('inserted assign=-; inserted write=-; get assign=-; get write=-; filled assign=-; filled write=-; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_KeyOfNoRow()
    begin
        Seen := '';
        StoredCells('', '', 'key none', '');
        Check('inserted assign=-; inserted write=-; get assign=-; get write=-; filled assign=-; filled write=-; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_CalcOnValueParameter_Temporary()
    begin
        Seen := '';
        TemporaryCells('', '', '', 'value parameter');
        Check('inserted assign=-; inserted write=-; filled assign=-; filled write=-; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_CalcOnRecordRef()
    begin
        Seen := '';
        StoredCells('', '', '', 'recordref');
        Check('inserted assign=new; inserted write=new; get assign=new; get write=new; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    [Test]
    procedure Cell_SecondRowBefore_Temporary()
    begin
        Seen := '';
        TemporaryCells('second row', '', '', '');
        Check('inserted assign=new; inserted write=new; filled assign=new; filled write=new; none assign=new; none write=new');
    end;

    [Test]
    procedure Cell_SecondRowThenFirst_Temporary()
    begin
        Seen := '';
        TemporaryCells('second row', '', 'first row', '');
        Check('inserted assign=-; inserted write=-; filled assign=old; filled write=old; none assign=-; none write=-');
    end;

    // The value HasValue and the text give: '-' without a value.
    local procedure HasValueText(HV: Boolean): Text
    begin
        if HV then
            exit('');
        exit('-');
    end;

    local procedure Observe(Name: Text; Value: Text)
    begin
        if Seen <> '' then
            Seen += '; ';
        Seen += Name + '=' + Value;
    end;

    local procedure Check(Expected: Text)
    begin
        if Seen <> Expected then
            Error('is %1, expected %2', Seen, Expected);
    end;

    // Target states of a stored record, each with an assigned ('new') and a stream-written ('new') value unless Fill names another way:
    // inserted: inserted by the record itself with an empty Blob; get: stored with an empty Blob, read with Get; filled: stored with
    // 'old', read with Get; none: never inserted.
    local procedure StoredCells(BeforeStep: Text; Fill: Text; AfterStep: Text; ReadStep: Text)
    var
        Row: Record "NCB Cells Row";
        Target: Text;
    begin
        foreach Target in 'inserted,get,filled,none'.Split(',') do
            CellsOf(Row, Target, BeforeStep, Fill, AfterStep, ReadStep);
    end;

    // Target states of a temporary record: inserted with an empty Blob; inserted with 'old' (filled); never inserted (none).
    local procedure TemporaryCells(BeforeStep: Text; Fill: Text; AfterStep: Text; ReadStep: Text)
    var
        Row: Record "NCB Cells Row" temporary;
        Target: Text;
    begin
        foreach Target in 'inserted,filled,none'.Split(',') do
            CellsOf(Row, Target, BeforeStep, Fill, AfterStep, ReadStep);
    end;

    local procedure CellsOf(var Row: Record "NCB Cells Row"; Target: Text; BeforeStep: Text; Fill: Text; AfterStep: Text; ReadStep: Text)
    begin
        if Fill <> '' then begin
            Cell(Row, Target, Target, BeforeStep, Fill, AfterStep, ReadStep);
            exit;
        end;
        Cell(Row, Target + ' assign', Target, BeforeStep, 'assign', AfterStep, ReadStep);
        Cell(Row, Target + ' write', Target, BeforeStep, 'write', AfterStep, ReadStep);
    end;

    // The value after CalcFields, without a Modify in between.
    local procedure Cell(var Row: Record "NCB Cells Row"; Name: Text; Target: Text; BeforeStep: Text; Fill: Text; AfterStep: Text; ReadStep: Text)
    var
        Step: Text;
    begin
        Prepare(Row, Target);
        Between(Row, BeforeStep);
        foreach Step in Fill.Split(', ') do
            FillContent(Row, Step);
        Between(Row, AfterStep);
        Observe(Name, CalcAndRead(Row, ReadStep));
    end;

    local procedure Prepare(var Row: Record "NCB Cells Row"; Target: Text)
    var
        Stored: Record "NCB Cells Row";
    begin
        Stored.DeleteAll();
        Row.Reset();
        Row.DeleteAll();
        Clear(Row);
        Row.Key1 := 1;
        case Target of
            'inserted':
                Row.Insert();
            'filled':
                if Row.IsTemporary() then begin
                    WriteAll(Row, 'old');
                    Row.Insert();
                end else begin
                    StoreRow(1, 'old');
                    Row.Get(1);
                end;
            'get':
                begin
                    StoreRow(1, '');
                    Row.Get(1);
                end;
        end;
    end;

    local procedure StoreRow(Key1: Integer; Value: Text)
    var
        Stored: Record "NCB Cells Row";
    begin
        Stored.Key1 := Key1;
        if Value <> '' then
            WriteAll(Stored, Value);
        Stored.Insert();
    end;

    local procedure WriteAll(var Row: Record "NCB Cells Row"; Value: Text)
    var
        OS: OutStream;
    begin
        WriteContent(Row, Value);
        Row.Second.CreateOutStream(OS);
        OS.WriteText(Value);
        Row.Third.CreateOutStream(OS);
        OS.WriteText(Value);
        Row.Uncompressed.CreateOutStream(OS);
        OS.WriteText(Value);
        Row.Added.CreateOutStream(OS);
        OS.WriteText(Value);
    end;

    local procedure WriteContent(var Row: Record "NCB Cells Row"; Value: Text)
    var
        OS: OutStream;
    begin
        Row.Content.CreateOutStream(OS);
        OS.WriteText(Value);
    end;

    local procedure FillContent(var Row: Record "NCB Cells Row"; Fill: Text)
    var
        Source: Record "NCB Cells Row" temporary;
        Chained: Record "NCB Cells Row" temporary;
        StoredSource: Record "NCB Cells Row";
        SourceRef: RecordRef;
        TargetRef: RecordRef;
        TargetField: FieldRef;
        Holder: Variant;
        IS: InStream;
        OS: OutStream;
        i: Integer;
    begin
        Source.Key1 := 2;
        WriteAll(Source, 'new');
        case Fill of
            'assign':
                Row.Content := Source.Content;
            'write':
                WriteContent(Row, 'new');
            'two writes':
                begin
                    Row.Content.CreateOutStream(OS);
                    OS.WriteText('ne');
                    OS.WriteText('w2');
                end;
            'many writes':
                begin
                    Row.Content.CreateOutStream(OS);
                    for i := 1 to 25 do
                        OS.WriteText(Format(i mod 10));
                end;
            'empty write':
                WriteContent(Row, '');
            'clear':
                Clear(Row.Content);
            'assign stored', 'assign calc written':
                begin
                    if StoredSource.Get(2) then
                        StoredSource.Delete();
                    StoreRow(2, 'stored');
                    StoredSource.Get(2);
                    StoredSource.CalcFields(Content);
                    if Fill = 'assign calc written' then
                        WriteContent(StoredSource, 'written');
                    Row.Content := StoredSource.Content;
                end;
            'assign inserted':
                begin
                    StoredSource.Key1 := 2;
                    WriteContent(StoredSource, 'new');
                    StoredSource.Insert();
                    Row.Content := StoredSource.Content;
                end;
            'assign empty':
                begin
                    Clear(Source.Content);
                    Row.Content := Source.Content;
                end;
            'assign own field':
                begin
                    Row.Second.CreateOutStream(OS);
                    OS.WriteText('new');
                    Row.Content := Row.Second;
                end;
            'validate':
                Row.Validate(Content, Source.Content);
            'assign chained':
                begin
                    Chained.Content := Source.Content;
                    Row.Content := Chained.Content;
                end;
            'copystream', 'assign copystream':
                begin
                    Source.Content.CreateInStream(IS);
                    if Fill = 'copystream' then
                        Row.Content.CreateOutStream(OS)
                    else
                        Chained.Content.CreateOutStream(OS);
                    CopyStream(OS, IS);
                    if Fill <> 'copystream' then
                        Row.Content := Chained.Content;
                end;
            'variant':
                begin
                    Holder := Source.Content;
                    Row.Content := Holder;
                end;
            'fieldref':
                begin
                    SourceRef.GetTable(Source);
                    Row.Content := SourceRef.Field(Row.FieldNo(Content)).Value();
                end;
            'transferfields':
                begin
                    Source.Key1 := Row.Key1;
                    Row.TransferFields(Source);
                end;
            'recordref':
                begin
                    TargetRef.GetTable(Row);
                    SourceRef.GetTable(Source);
                    TargetField := TargetRef.Field(Row.FieldNo(Content));
                    TargetField.Value := SourceRef.Field(Row.FieldNo(Content)).Value();
                    TargetRef.SetTable(Row);
                end;
            'table procedure':
                Row.AssignContent(Source);
            'codeunit run':
                begin
                    Row.Info := 'fill';
                    Codeunit.Run(Codeunit::"NCB Cells Run", Row);
                end;
            'try error':
                if not TryAssignAndFail(Row, Source) then
                    ClearLastError();
            'save':
                if Row.Modify() then;
            'two fields', 'three fields':
                begin
                    Row.Content := Source.Content;
                    Row.Second := Source.Second;
                    if Fill = 'three fields' then
                        Row.Third := Source.Third;
                end;
            'uncompressed':
                Row.Uncompressed := Source.Uncompressed;
            'extension':
                Row.Added := Source.Added;
            else
                Error('Unknown fill %1', Fill);
        end;
    end;

    [TryFunction]
    local procedure TryAssignAndFail(var Row: Record "NCB Cells Row"; var Source: Record "NCB Cells Row")
    begin
        Row.Content := Source.Content;
        Error('after the assignment');
    end;

    [TryFunction]
    local procedure TryFail()
    begin
        Error('after the value');
    end;

    local procedure Between(var Row: Record "NCB Cells Row"; Step: Text)
    var
        CopyOfRow: Record "NCB Cells Row";
        RowRef: RecordRef;
        Holder: Variant;
        SystemIdOfRow: Guid;
        KeyOfRow: Integer;
        KeyPosition: Text;
    begin
        case Step of
            '':
                ;
            'calc':
                Row.CalcFields(Content);
            'calc second':
                Row.CalcFields(Second);
            'modify':
                begin
                    Row.Info := 'm';
                    if Row.Modify() then;
                end;
            'commit':
                Commit();
            'filter inside':
                Row.SetRange(Key1, 1);
            'filter outside':
                Row.SetRange(Info, 'x');
            'findfirst':
                if Row.FindFirst() then;
            'findset':
                if Row.FindSet() then
                    repeat
                    until Row.Next() = 0;
            'getbysystemid':
                begin
                    SystemIdOfRow := Row.SystemId;
                    if Row.GetBySystemId(SystemIdOfRow) then;
                end;
            'loadfields':
                begin
                    Row.SetLoadFields(Info);
                    if Row.Find() then;
                end;
            'other field':
                Row.Info := 'i';
            'try error':
                if not TryFail() then
                    ClearLastError();
            'failed get':
                begin
                    KeyOfRow := Row.Key1;
                    if not Row.Get(99) then
                        Row.Key1 := KeyOfRow;
                end;
            'record copy':
                begin
                    CopyOfRow := Row;
                    Row := CopyOfRow;
                end;
            'variant':
                begin
                    Holder := Row;
                    Row := Holder;
                end;
            'recordref':
                begin
                    RowRef.GetTable(Row);
                    RowRef.SetTable(Row);
                end;
            'key changed':
                begin
                    KeyOfRow := Row.Key1;
                    Row.Key1 := 5;
                    Row.Key1 := KeyOfRow;
                end;
            'key same':
                Row.Key1 := Row.Key1;
            'key validated':
                begin
                    KeyOfRow := Row.Key1;
                    Row.Validate(Key1, 5);
                    Row.Validate(Key1, KeyOfRow);
                end;
            'key evaluated':
                begin
                    KeyOfRow := Row.Key1;
                    Evaluate(Row.Key1, '5');
                    Evaluate(Row.Key1, Format(KeyOfRow));
                end;
            'position':
                begin
                    KeyPosition := Row.GetPosition(false);
                    CopyOfRow.Key1 := 5;
                    Row.SetPosition(CopyOfRow.GetPosition(false));
                    Row.SetPosition(KeyPosition);
                end;
            'insert again':
                if Row.Insert() then;
            'failed run', 'successful run':
                begin
                    Commit();
                    Row.Info := CopyStr(Step, 1, MaxStrLen(Row.Info));
                    if not Codeunit.Run(Codeunit::"NCB Cells Run", Row) then
                        ClearLastError();
                    Row.Info := '';
                end;
            'init':
                Row.Init();
            'second row':
                begin
                    Row.Key1 := 2;
                    Row.Insert();
                end;
            'first row':
                Row.Key1 := 1;
            'rename':
                if not Row.IsEmpty() then
                    Row.Rename(8);
            'delete and insert':
                if not Row.IsEmpty() then begin
                    Row.Delete();
                    Row.Insert();
                end;
            'key none', 'key empty', 'key filled':
                begin
                    if Step <> 'key none' then
                        StoreOther(Row, 9, Step = 'key filled');
                    Row.Key1 := 9;
                end;
            else
                ChangeRow(Row, Step);
        end;
    end;

    local procedure StoreOther(var Row: Record "NCB Cells Row"; Key1: Integer; Filled: Boolean)
    var
        TempOther: Record "NCB Cells Row" temporary;
    begin
        if not Row.IsTemporary() then begin
            if Filled then
                StoreRow(Key1, 'other')
            else
                StoreRow(Key1, '');
            exit;
        end;
        TempOther.Copy(Row, true);
        TempOther.Init();
        Clear(TempOther.Content);
        TempOther.Key1 := Key1;
        if Filled then
            WriteContent(TempOther, 'other');
        TempOther.Insert();
    end;

    // Another record variable changes the row of Row. For a temporary record that variable shares its table.
    local procedure ChangeRow(var Row: Record "NCB Cells Row"; Step: Text)
    var
        TempOther: Record "NCB Cells Row" temporary;
        Other: Record "NCB Cells Row";
    begin
        if Row.IsTemporary() then begin
            TempOther.Copy(Row, true);
            ChangeRowWith(TempOther, Step);
        end else
            ChangeRowWith(Other, Step);
    end;

    local procedure ChangeRowWith(var Other: Record "NCB Cells Row"; Step: Text)
    begin
        if not Other.Get(1) then
            exit;
        case Step of
            'other clears':
                begin
                    Clear(Other.Content);
                    Other.Modify();
                end;
            'other fills':
                begin
                    WriteContent(Other, 'other');
                    Other.Modify();
                end;
            'other info':
                begin
                    Other.Info := 'o';
                    Other.Modify();
                end;
            'other deletes':
                Other.Delete();
            'other replaces':
                begin
                    Other.Delete();
                    Clear(Other);
                    Other.Key1 := 1;
                    Other.Insert();
                end;
            'other renames':
                Other.Rename(6);
            else
                Error('Unknown step %1', Step);
        end;
    end;

    local procedure CalcAndRead(var Row: Record "NCB Cells Row"; ReadStep: Text): Text
    var
        RowRef: RecordRef;
        IS: InStream;
        OS: OutStream;
        T: Text;
        Result: Text;
    begin
        case ReadStep of
            '':
                Row.CalcFields(Content);
            'twice':
                begin
                    Row.CalcFields(Content);
                    Row.CalcFields(Content);
                end;
            'both':
                Row.CalcFields(Second, Content);
            'table procedure':
                Row.CalcContent();
            'codeunit run':
                Codeunit.Run(Codeunit::"NCB Cells Run", Row);
            'value parameter':
                exit(CalcByValue(Row));
            'recordref':
                begin
                    RowRef.GetTable(Row);
                    RowRef.Field(Row.FieldNo(Content)).CalcField();
                    RowRef.SetTable(Row);
                end;
            'instream':
                begin
                    Row.Content.CreateInStream(IS);
                    Row.CalcFields(Content);
                    IS.ReadText(T);
                    exit(T + '/' + ReadContent(Row));
                end;
            'outstream':
                begin
                    Row.Content.CreateOutStream(OS);
                    Row.CalcFields(Content);
                    OS.WriteText('ZZ');
                end;
            'two fields', 'three fields':
                begin
                    if ReadStep = 'two fields' then
                        Row.CalcFields(Content, Second)
                    else
                        Row.CalcFields(Content, Second, Third);
                    Row.Second.CreateInStream(IS);
                    IS.ReadText(T);
                    Result := ReadContent(Row) + ' second=' + T;
                    Clear(IS);
                    Row.Third.CreateInStream(IS);
                    IS.ReadText(T);
                    exit(Result + ' third=' + T);
                end;
            'uncompressed':
                begin
                    Row.CalcFields(Uncompressed);
                    Row.Uncompressed.CreateInStream(IS);
                    IS.ReadText(T);
                    exit(HasValueText(Row.Uncompressed.HasValue()) + T);
                end;
            'extension':
                begin
                    Row.CalcFields(Added);
                    Row.Added.CreateInStream(IS);
                    IS.ReadText(T);
                    exit(HasValueText(Row.Added.HasValue()) + T);
                end;
            else
                Error('Unknown read %1', ReadStep);
        end;
        exit(ReadContent(Row));
    end;

    local procedure CalcByValue(Row: Record "NCB Cells Row"): Text
    begin
        Row.CalcFields(Content);
        exit(ReadContent(Row));
    end;

    local procedure ReadContent(var Row: Record "NCB Cells Row"): Text
    var
        IS: InStream;
        T: Text;
        HV: Boolean;
    begin
        HV := Row.Content.HasValue();
        Row.Content.CreateInStream(IS);
        IS.ReadText(T);
        exit(HasValueText(HV) + T);
    end;

    // A record that holds 'new' is moved into a stored record: its row is empty, holds 'old' or does not exist. 'then assigned': the
    // Blob gets 'stored' after the move.
    local procedure RecordMoveCells(SourceState: Text; Way: Text)
    var
        RowState: Text;
    begin
        foreach RowState in 'empty,filled,none'.Split(',') do begin
            RecordMoveCell(SourceState, Way, RowState, false);
            RecordMoveCell(SourceState, Way, RowState, true);
        end;
    end;

    local procedure RecordMoveCell(SourceState: Text; Way: Text; RowState: Text; ThenAssign: Boolean)
    var
        Row: Record "NCB Cells Row";
        StoredSource: Record "NCB Cells Row";
        TemporarySource: Record "NCB Cells Row" temporary;
        Name: Text;
    begin
        Row.DeleteAll();
        Name := RowState;
        if ThenAssign then
            Name += ' then assigned';
        case RowState of
            'empty':
                StoreRow(1, '');
            'filled':
                StoreRow(1, 'old');
        end;
        if SourceState = 'stored calculated' then begin
            StoreRow(3, 'new');
            StoredSource.Get(3);
            StoredSource.CalcFields(Content);
            StoredSource.Key1 := 1;
            MoveRecord(Row, StoredSource, Way);
        end else begin
            TemporarySource.Key1 := 1;
            if SourceState <> 'temporary unsaved' then
                WriteContent(TemporarySource, 'new');
            TemporarySource.Insert();
            case SourceState of
                'temporary calculated':
                    begin
                        TemporarySource.Get(1);
                        TemporarySource.CalcFields(Content);
                    end;
                'temporary unsaved':
                    FillContent(TemporarySource, 'assign');
            end;
            MoveRecord(Row, TemporarySource, Way);
        end;
        if ThenAssign then
            FillContent(Row, 'assign stored');
        Row.CalcFields(Content);
        Observe(Name, ReadContent(Row));
        if not Row.Modify() then
            exit;
        Clear(StoredSource);
        StoredSource.Get(1);
        StoredSource.CalcFields(Content);
        Observe(Name + ' saved', ReadContent(StoredSource));
    end;

    local procedure MoveRecord(var Row: Record "NCB Cells Row"; var Source: Record "NCB Cells Row"; Way: Text)
    var
        SourceRef: RecordRef;
    begin
        case Way of
            'assign':
                Row := Source;
            'settable':
                begin
                    SourceRef.GetTable(Source);
                    SourceRef.SetTable(Row);
                end;
            'copy':
                Row.Copy(Source);
            'transferfields':
                Row.TransferFields(Source);
        end;
    end;

    local procedure TemporaryTableCells()
    var
        Row: Record "NCB Cells Temp Table";
        Source: Record "NCB Cells Row" temporary;
        Target: Text;
        Fill: Text;
        IS: InStream;
        OS: OutStream;
        T: Text;
    begin
        WriteContent(Source, 'new');
        foreach Target in 'inserted,filled,none'.Split(',') do
            foreach Fill in 'assign,write'.Split(',') do begin
                Row.DeleteAll();
                Clear(Row);
                Row.Key1 := 1;
                if Target = 'filled' then begin
                    Row.Content.CreateOutStream(OS);
                    OS.WriteText('old');
                end;
                if Target <> 'none' then
                    Row.Insert();
                if Fill = 'assign' then
                    Row.Content := Source.Content
                else begin
                    Row.Content.CreateOutStream(OS);
                    OS.WriteText('new');
                end;
                Row.CalcFields(Content);
                Clear(IS);
                Row.Content.CreateInStream(IS);
                IS.ReadText(T);
                Observe(Target + ' ' + Fill, HasValueText(Row.Content.HasValue()) + T);
            end;
    end;

    // The value in hand is saved: written by the record's own Insert or Modify, or loaded with CalcFields.
    local procedure SavedCells(HowSaved: Text; AfterStep: Text)
    var
        Row: Record "NCB Cells Row";
    begin
        Row.DeleteAll();
        Row.Key1 := 1;
        case HowSaved of
            'inserted':
                begin
                    WriteContent(Row, 'mine');
                    Row.Insert();
                end;
            'modified':
                begin
                    Row.Insert();
                    WriteContent(Row, 'mine');
                    Row.Modify();
                end;
            'loaded':
                begin
                    StoreRow(1, 'mine');
                    Row.Get(1);
                    Row.CalcFields(Content);
                end;
        end;
        Between(Row, AfterStep);
        Observe('after', CalcAndRead(Row, ''));
    end;
}
