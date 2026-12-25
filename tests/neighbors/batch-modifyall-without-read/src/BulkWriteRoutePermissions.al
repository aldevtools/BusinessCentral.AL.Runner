// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/record/record-modifyall-method
// Scope: in-scope
// Fixtures used: "Permissions Mock" (131006) from the dependency; own objects in BulkWriteRouteObjects.al.
// Probe (al-runner issue 11762): a ModifyAll or DeleteAll that goes row by row reads its rows, so it asks for Read before Modify or Delete.
// A test names the cells that differ from its list. LT IX Row By Row has the database events, the event subscriber and the table trigger.
// Expected values: observed on BC 28.5 (standalone app); the corpus CI is the first run on 27.5 and 29.0.
// BC versions: 27, 28, 29

codeunit 50155 "LT DR Route"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Mock: Codeunit "Permissions Mock";
        Log: Codeunit "LT DR Log";
        Different: Text;
        WithLog: Boolean;
        MockStarted: Boolean;
        DeniedLbl: Label 'Sorry, the current permissions prevented the action. (TableData %1 %2 %3: %4)', Locked = true;
        TryWriteLbl: Label 'Call to the function ''%1'' is not allowed inside the call to ''', Locked = true;

    // Claim: DeleteAll without RunTrigger of an empty table with a Media or MediaSet field is allowed; it stays a clean pass.
    [Test]
    procedure EmptyMedia_DeleteAll_NoFlag()
    begin
        Start(false);
        Cells('Rec', Database::"LT DR Media", 'DeleteAll', false, 'empty', 'none=ok;R=ok;MD=ok;RMD=ok');
        Cells('Rec', Database::"LT DR MediaSet", 'DeleteAll', false, 'empty', 'none=ok;R=ok;MD=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Media", 'DeleteAll', false, 'empty', 'none=ok;R=ok;MD=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Media", 'DeleteAll', false, 'empty', 'none=ok;R=ok;MD=ok;RMD=ok');
        Cells('Ref', Database::"LT DR Media", 'DeleteAll', false, 'empty', 'none=ok;R=ok;MD=ok;RMD=ok');
        Done();
    end;

    // Claim: with RunTrigger, an OnBeforeModify, OnModify or OnAfterModify trigger of a table extension makes ModifyAll read first.
    [Test]
    procedure ExtensionTrigger_ModifyAllTrue_ReadsFirst()
    begin
        Start(false);
        Cells('Rec', Database::"LT DR Ext Before", 'ModifyAll', true, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Modify;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Before", 'ModifyAll', true, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Ext On", 'ModifyAll', true, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Modify;RMD=ok');
        Cells('Rec', Database::"LT DR Ext On", 'ModifyAll', true, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Ext After", 'ModifyAll', true, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Modify;RMD=ok');
        Cells('Rec', Database::"LT DR Ext After", 'ModifyAll', true, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Done();
    end;

    // Claim: with RunTrigger, an OnBeforeDelete, OnDelete or OnAfterDelete trigger of a table extension makes DeleteAll read first.
    [Test]
    procedure ExtensionTrigger_DeleteAllTrue_ReadsFirst()
    begin
        Start(false);
        Cells('Rec', Database::"LT DR Ext Before", 'DeleteAll', true, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Delete;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Before", 'DeleteAll', true, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Ext On", 'DeleteAll', true, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Delete;RMD=ok');
        Cells('Rec', Database::"LT DR Ext On", 'DeleteAll', true, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Ext After", 'DeleteAll', true, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Delete;RMD=ok');
        Cells('Rec', Database::"LT DR Ext After", 'DeleteAll', true, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Done();
    end;

    // Claim: without RunTrigger a trigger of a table extension changes nothing: the write needs no Read.
    [Test]
    procedure ExtensionTrigger_NoRunTrigger_NeedsNoRead()
    begin
        Start(false);
        Cells('Rec', Database::"LT DR Ext Before", 'ModifyAll', false, 'match', 'none=Modify;R=Modify;r=Modify;md=Modify;MD=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Before", 'ModifyAll', false, 'nomatch', 'none=Modify;R=Modify;r=Modify;md=Modify;MD=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Before", 'DeleteAll', false, 'match', 'none=Delete;R=Delete;r=Delete;md=Delete;MD=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Before", 'DeleteAll', false, 'nomatch', 'none=Delete;R=Delete;r=Delete;md=Delete;MD=ok;RMD=ok');
        Done();
    end;

    // Claim: a table extension that declares only OnBeforeModify makes ModifyAll(true) read first, not DeleteAll(true).
    [Test]
    procedure ExtensionTrigger_OtherOperation_NeedsNoRead()
    begin
        Start(false);
        Cells('Rec', Database::"LT DR Ext Mod Only", 'ModifyAll', true, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Modify;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Mod Only", 'ModifyAll', true, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Mod Only", 'DeleteAll', true, 'match', 'none=Delete;R=Delete;r=Delete;md=Delete;MD=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Mod Only", 'DeleteAll', true, 'nomatch', 'none=Delete;R=Delete;r=Delete;md=Delete;MD=ok;RMD=ok');
        Done();
    end;

    // Claim: DeleteAll of a table with a Media field reads first, with and without RunTrigger, the rows holding no media; ModifyAll needs no Read.
    [Test]
    procedure MediaField_DeleteAll_ReadsFirst()
    begin
        Start(false);
        Cells('Rec', Database::"LT DR Media", 'DeleteAll', false, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Delete;RMD=ok');
        Cells('Rec', Database::"LT DR Media", 'DeleteAll', false, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Media", 'DeleteAll', true, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Delete;RMD=ok');
        Cells('Rec', Database::"LT DR Media", 'DeleteAll', true, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Media", 'ModifyAll', false, 'match', 'none=Modify;R=Modify;r=Modify;md=Modify;MD=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Media", 'ModifyAll', false, 'nomatch', 'none=Modify;R=Modify;r=Modify;md=Modify;MD=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Media", 'ModifyAll', true, 'match', 'none=Modify;R=Modify;r=Modify;md=Modify;MD=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Media", 'ModifyAll', true, 'nomatch', 'none=Modify;R=Modify;r=Modify;md=Modify;MD=ok;RMD=ok');
        Done();
    end;

    // Claim: DeleteAll of a table with a MediaSet field reads first, the rows holding no media.
    [Test]
    procedure MediaSetField_DeleteAll()
    begin
        Start(false);
        Cells('Rec', Database::"LT DR MediaSet", 'DeleteAll', false, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Delete;RMD=ok');
        Cells('Rec', Database::"LT DR MediaSet", 'DeleteAll', false, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Cells('Rec', Database::"LT DR MediaSet", 'DeleteAll', true, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Delete;RMD=ok');
        Cells('Rec', Database::"LT DR MediaSet", 'DeleteAll', true, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Done();
    end;

    // Claim: DeleteAll of a table whose Media field a table extension declares reads first, the rows holding no media.
    [Test]
    procedure ExtensionMediaField_DeleteAll()
    begin
        Start(false);
        Cells('Rec', Database::"LT DR Ext Media", 'DeleteAll', false, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Delete;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Media", 'DeleteAll', false, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Media", 'DeleteAll', true, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Delete;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Media", 'DeleteAll', true, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Done();
    end;

    // Claim: RecordRef.DeleteAll asks for the same permissions as Record.DeleteAll.
    [Test]
    procedure RecordRef_DeleteAll_AsRecord()
    begin
        Start(false);
        Cells('Ref', Database::"LT DR Plain", 'DeleteAll', false, 'match', 'none=Delete;R=Delete;r=Delete;md=Delete;MD=ok;RMD=ok');
        Cells('Ref', Database::"LT DR Plain", 'DeleteAll', false, 'nomatch', 'none=Delete;R=Delete;r=Delete;md=Delete;MD=ok;RMD=ok');
        Cells('Ref', Database::"LT DR Plain", 'DeleteAll', true, 'match', 'none=Delete;R=Delete;r=Delete;md=Delete;MD=ok;RMD=ok');
        Cells('Ref', Database::"LT DR Plain", 'DeleteAll', true, 'nomatch', 'none=Delete;R=Delete;r=Delete;md=Delete;MD=ok;RMD=ok');
        Cells('Ref', Database::"LT DR Sub", 'DeleteAll', false, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Delete;RMD=ok');
        Cells('Ref', Database::"LT DR Sub", 'DeleteAll', false, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Cells('Ref', Database::"LT DR Ext Before", 'DeleteAll', true, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Delete;RMD=ok');
        Cells('Ref', Database::"LT DR Ext Before", 'DeleteAll', true, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Cells('Ref', Database::"LT DR Media", 'DeleteAll', false, 'match', 'none=Read;r=Read;MD=Read;md=Read;R=Delete;RMD=ok');
        Cells('Ref', Database::"LT DR Media", 'DeleteAll', false, 'nomatch', 'none=Read;r=Read;MD=Read;md=Read;R=ok;RMD=ok');
        Done();
    end;

    // Claim: code whose Permissions property names the table needs at least indirect Read where the write goes row by row, and only the write permission where it does not.
    [Test]
    procedure PermissionsProperty_IndirectRead()
    begin
        Start(false);
        Cells('RecPerm', Database::"LT DR Plain", 'ModifyAll', false, 'match', 'none=IndirectModify;R=IndirectModify;r=IndirectModify;md=ok;MD=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Plain", 'ModifyAll', false, 'nomatch', 'none=IndirectModify;R=IndirectModify;r=IndirectModify;md=ok;MD=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Plain", 'ModifyAll', true, 'match', 'none=IndirectModify;R=IndirectModify;r=IndirectModify;md=ok;MD=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Plain", 'ModifyAll', true, 'nomatch', 'none=IndirectModify;R=IndirectModify;r=IndirectModify;md=ok;MD=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Plain", 'DeleteAll', false, 'match', 'none=IndirectDelete;R=IndirectDelete;r=IndirectDelete;md=ok;MD=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Plain", 'DeleteAll', false, 'nomatch', 'none=IndirectDelete;R=IndirectDelete;r=IndirectDelete;md=ok;MD=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Plain", 'DeleteAll', true, 'match', 'none=IndirectDelete;R=IndirectDelete;r=IndirectDelete;md=ok;MD=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Plain", 'DeleteAll', true, 'nomatch', 'none=IndirectDelete;R=IndirectDelete;r=IndirectDelete;md=ok;MD=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Sub", 'ModifyAll', false, 'match', 'none=IndirectRead;MD=IndirectRead;md=IndirectRead;R=IndirectModify;r=IndirectModify;RMD=ok');
        Cells('RecPerm', Database::"LT DR Sub", 'ModifyAll', false, 'nomatch', 'none=IndirectRead;MD=IndirectRead;md=IndirectRead;R=ok;r=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Sub", 'DeleteAll', false, 'match', 'none=IndirectRead;MD=IndirectRead;md=IndirectRead;R=IndirectDelete;r=IndirectDelete;RMD=ok');
        Cells('RecPerm', Database::"LT DR Sub", 'DeleteAll', false, 'nomatch', 'none=IndirectRead;MD=IndirectRead;md=IndirectRead;R=ok;r=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Ext Before", 'ModifyAll', true, 'match', 'none=IndirectRead;MD=IndirectRead;md=IndirectRead;R=IndirectModify;r=IndirectModify;RMD=ok');
        Cells('RecPerm', Database::"LT DR Ext Before", 'ModifyAll', true, 'nomatch', 'none=IndirectRead;MD=IndirectRead;md=IndirectRead;R=ok;r=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Media", 'DeleteAll', false, 'match', 'none=IndirectRead;MD=IndirectRead;md=IndirectRead;R=IndirectDelete;r=IndirectDelete;RMD=ok');
        Cells('RecPerm', Database::"LT DR Media", 'DeleteAll', false, 'nomatch', 'none=IndirectRead;MD=IndirectRead;md=IndirectRead;R=ok;r=ok;RMD=ok');
        Done();
    end;

    // Claim: over an empty table no permission is asked for, on every route.
    [Test]
    procedure EmptyTable_NothingDenied()
    begin
        Start(false);
        Cells('Rec', Database::"LT DR Plain", 'ModifyAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Plain", 'ModifyAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Plain", 'DeleteAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Plain", 'DeleteAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Sub", 'ModifyAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Sub", 'ModifyAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Sub", 'DeleteAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Sub", 'DeleteAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Before", 'ModifyAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Before", 'ModifyAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Before", 'DeleteAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Ext Before", 'DeleteAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Media", 'ModifyAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Media", 'ModifyAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Media", 'DeleteAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Rec', Database::"LT DR Media", 'DeleteAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Plain", 'ModifyAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Plain", 'ModifyAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Plain", 'DeleteAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Plain", 'DeleteAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Sub", 'ModifyAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Sub", 'ModifyAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Sub", 'DeleteAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Sub", 'DeleteAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Ext Before", 'ModifyAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Ext Before", 'ModifyAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Ext Before", 'DeleteAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Ext Before", 'DeleteAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Media", 'ModifyAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Media", 'ModifyAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Media", 'DeleteAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('RecPerm', Database::"LT DR Media", 'DeleteAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Ref', Database::"LT DR Plain", 'DeleteAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Ref', Database::"LT DR Plain", 'DeleteAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Ref', Database::"LT DR Sub", 'DeleteAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Ref', Database::"LT DR Sub", 'DeleteAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Ref', Database::"LT DR Ext Before", 'DeleteAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Ref', Database::"LT DR Ext Before", 'DeleteAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Ref', Database::"LT DR Media", 'DeleteAll', false, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Cells('Ref', Database::"LT DR Media", 'DeleteAll', true, 'empty', 'none=ok;R=ok;r=ok;MD=ok;md=ok;RMD=ok');
        Done();
    end;

    // Claim: in a TryFunction whose result is used the write error comes before the permission denial, also over no matching row and over an empty table.
    [Test]
    procedure UsedTryFunction_WriteErrorFirst()
    begin
        Start(false);
        Cells('Try', Database::"LT DR Plain", 'ModifyAll', false, 'match', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Plain", 'ModifyAll', false, 'nomatch', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Plain", 'ModifyAll', false, 'empty', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Plain", 'ModifyAll', true, 'match', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Plain", 'ModifyAll', true, 'nomatch', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Plain", 'ModifyAll', true, 'empty', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Plain", 'DeleteAll', false, 'match', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Plain", 'DeleteAll', false, 'nomatch', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Plain", 'DeleteAll', false, 'empty', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Plain", 'DeleteAll', true, 'match', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Plain", 'DeleteAll', true, 'nomatch', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Plain", 'DeleteAll', true, 'empty', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Sub", 'ModifyAll', false, 'match', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Sub", 'ModifyAll', false, 'nomatch', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Sub", 'ModifyAll', false, 'empty', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Sub", 'ModifyAll', true, 'match', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Sub", 'ModifyAll', true, 'nomatch', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Sub", 'ModifyAll', true, 'empty', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Sub", 'DeleteAll', false, 'match', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Sub", 'DeleteAll', false, 'nomatch', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Sub", 'DeleteAll', false, 'empty', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Sub", 'DeleteAll', true, 'match', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Sub", 'DeleteAll', true, 'nomatch', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Sub", 'DeleteAll', true, 'empty', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('TryRef', Database::"LT DR Plain", 'DeleteAll', false, 'match', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('TryRef', Database::"LT DR Plain", 'DeleteAll', false, 'nomatch', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('TryRef', Database::"LT DR Plain", 'DeleteAll', false, 'empty', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('TryRef', Database::"LT DR Sub", 'DeleteAll', false, 'match', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('TryRef', Database::"LT DR Sub", 'DeleteAll', false, 'nomatch', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('TryRef', Database::"LT DR Sub", 'DeleteAll', false, 'empty', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Done();
    end;

    // Claim: with Read and no Modify or Delete permission, the OnBefore subscriber, the table trigger and the OnBefore or On trigger of a table extension run for the first row before the denial; an OnAfter trigger does not.
    [Test]
    procedure BulkWrite_FirstRowCodeRunsBeforeDenial()
    begin
        Start(true);
        Cells('Rec', Database::"LT DR Sub", 'ModifyAll', false, 'match', 'R=Modify[b];RMD=ok[bbb]');
        Cells('Rec', Database::"LT DR Sub", 'DeleteAll', false, 'match', 'R=Delete[b];RMD=ok[bbb]');
        Cells('Rec', Database::"LT DR Sub", 'ModifyAll', true, 'match', 'R=Modify[b];RMD=ok[bbb]');
        Cells('Rec', Database::"LT DR Sub", 'DeleteAll', true, 'match', 'R=Delete[b];RMD=ok[bbb]');
        Cells('Rec', Database::"LT DR Trg", 'ModifyAll', true, 'match', 'R=Modify[t];RMD=ok[ttt]');
        Cells('Rec', Database::"LT DR Trg", 'DeleteAll', true, 'match', 'R=Delete[t];RMD=ok[ttt]');
        Cells('Rec', Database::"LT DR Ext Before", 'ModifyAll', true, 'match', 'R=Modify[x];RMD=ok[xxx]');
        Cells('Rec', Database::"LT DR Ext Before", 'DeleteAll', true, 'match', 'R=Delete[x];RMD=ok[xxx]');
        Cells('Rec', Database::"LT DR Ext On", 'ModifyAll', true, 'match', 'R=Modify[x];RMD=ok[xxx]');
        Cells('Rec', Database::"LT DR Ext On", 'DeleteAll', true, 'match', 'R=Delete[x];RMD=ok[xxx]');
        Cells('Rec', Database::"LT DR Ext After", 'ModifyAll', true, 'match', 'R=Modify[];RMD=ok[xxx]');
        Cells('Rec', Database::"LT DR Ext After", 'DeleteAll', true, 'match', 'R=Delete[];RMD=ok[xxx]');
        Done();
    end;

    // Claim: Modify(true) and Delete(true) run the OnBefore subscriber and the table trigger before the denial, whatever the session may read.
    [Test]
    procedure SingleWrite_CodeRunsBeforeDenial()
    begin
        Start(true);
        Cells('Rec', Database::"LT DR Sub", 'Modify', true, 'match', 'none=Modify[b];R=Modify[b];r=Modify[b];md=Modify[b];MD=ok[b];RMD=ok[b]');
        Cells('Rec', Database::"LT DR Sub", 'Delete', true, 'match', 'none=Delete[b];R=Delete[b];r=Delete[b];md=Delete[b];MD=ok[b];RMD=ok[b]');
        Cells('Rec', Database::"LT DR Trg", 'Modify', true, 'match', 'none=Modify[t];R=Modify[t];r=Modify[t];md=Modify[t];MD=ok[t];RMD=ok[t]');
        Cells('Rec', Database::"LT DR Trg", 'Delete', true, 'match', 'none=Delete[t];R=Delete[t];r=Delete[t];md=Delete[t];MD=ok[t];RMD=ok[t]');
        Done();
    end;

    // Claim: database events make a bulk write read its rows first, also the Delete events of a table whose trigger mask is 4.
    [Test]
    procedure DatabaseEvents_ReadsFirst()
    begin
        Start(true);
        Cells('Rec', Database::"LT DR Db", 'ModifyAll', false, 'match', 'none=Read[];R=Modify[d];MD=Read[];RMD=ok[ddd]');
        Cells('Rec', Database::"LT DR Db", 'ModifyAll', false, 'nomatch', 'none=Read[];R=ok[];MD=Read[];RMD=ok[]');
        Cells('Rec', Database::"LT DR Db", 'ModifyAll', false, 'empty', 'none=ok[];R=ok[];MD=ok[];RMD=ok[]');
        Cells('Rec', Database::"LT DR Db", 'ModifyAll', true, 'match', 'none=Read[];R=Modify[d];MD=Read[];RMD=ok[ddd]');
        Cells('Rec', Database::"LT DR Db", 'ModifyAll', true, 'nomatch', 'none=Read[];R=ok[];MD=Read[];RMD=ok[]');
        Cells('Rec', Database::"LT DR Db", 'ModifyAll', true, 'empty', 'none=ok[];R=ok[];MD=ok[];RMD=ok[]');
        Cells('Rec', Database::"LT DR Db", 'DeleteAll', false, 'match', 'none=Read[];R=Delete[d];MD=Read[];RMD=ok[ddd]');
        Cells('Rec', Database::"LT DR Db", 'DeleteAll', false, 'nomatch', 'none=Read[];R=ok[];MD=Read[];RMD=ok[]');
        Cells('Rec', Database::"LT DR Db", 'DeleteAll', false, 'empty', 'none=ok[];R=ok[];MD=ok[];RMD=ok[]');
        Cells('Rec', Database::"LT DR Db", 'DeleteAll', true, 'match', 'none=Read[];R=Delete[d];MD=Read[];RMD=ok[ddd]');
        Cells('Rec', Database::"LT DR Db", 'DeleteAll', true, 'nomatch', 'none=Read[];R=ok[];MD=Read[];RMD=ok[]');
        Cells('Rec', Database::"LT DR Db", 'DeleteAll', true, 'empty', 'none=ok[];R=ok[];MD=ok[];RMD=ok[]');
        Done();
    end;

    [Test]
    procedure DeleteMask_ReadsFirst()
    begin
        Start(true);
        Cells('Rec', Database::"LT DR Mask", 'DeleteAll', false, 'match', 'none=Read[];R=Delete[d];r=Read[];MD=Read[];md=Read[];RMD=ok[ddd]');
        Cells('Rec', Database::"LT DR Mask", 'DeleteAll', true, 'match', 'none=Read[];R=Delete[d];r=Read[];MD=Read[];md=Read[];RMD=ok[ddd]');
        Cells('Ref', Database::"LT DR Mask", 'DeleteAll', false, 'match', 'none=Read[];R=Delete[d];r=Read[];MD=Read[];md=Read[];RMD=ok[ddd]');
        Cells('Ref', Database::"LT DR Mask", 'DeleteAll', true, 'match', 'none=Read[];R=Delete[d];r=Read[];MD=Read[];md=Read[];RMD=ok[ddd]');
        Done();
    end;

    // Not run on either side: over no matching row and an empty table the runner refuses the trigger mask 4.
    [Test]
    procedure DeleteMask_OtherRows()
    begin
        Start(true);
        Cells('Rec', Database::"LT DR Mask", 'DeleteAll', false, 'nomatch', 'none=Read[];R=ok[];MD=Read[];RMD=ok[]');
        Cells('Rec', Database::"LT DR Mask", 'DeleteAll', false, 'empty', 'none=ok[];R=ok[];MD=ok[];RMD=ok[]');
        Cells('Rec', Database::"LT DR Mask", 'DeleteAll', true, 'nomatch', 'none=Read[];R=ok[];MD=Read[];RMD=ok[]');
        Cells('Rec', Database::"LT DR Mask", 'DeleteAll', true, 'empty', 'none=ok[];R=ok[];MD=ok[];RMD=ok[]');
        Cells('Ref', Database::"LT DR Mask", 'DeleteAll', false, 'nomatch', 'none=Read[];R=ok[];MD=Read[];RMD=ok[]');
        Cells('Ref', Database::"LT DR Mask", 'DeleteAll', false, 'empty', 'none=ok[];R=ok[];MD=ok[];RMD=ok[]');
        Cells('Ref', Database::"LT DR Mask", 'DeleteAll', true, 'nomatch', 'none=Read[];R=ok[];MD=Read[];RMD=ok[]');
        Cells('Ref', Database::"LT DR Mask", 'DeleteAll', true, 'empty', 'none=ok[];R=ok[];MD=ok[];RMD=ok[]');
        Done();
    end;

    // Claim: a subscriber makes a bulk write read its rows first also where the trigger mask of the table is 4 and known: the
    // DeleteAll of Seed asks it before each cell. TryStmt calls the TryFunction as a statement.
    [Test]
    procedure DeleteMaskSubscriber_ReadsFirst()
    begin
        Start(false);
        Cells('Rec', Database::"LT DR Mask Sub", 'ModifyAll', false, 'match', 'none=Read;R=Modify;MD=Read');
        Cells('Rec', Database::"LT DR Mask Sub", 'ModifyAll', false, 'nomatch', 'none=Read;MD=Read');
        Cells('Rec', Database::"LT DR Mask Sub", 'DeleteAll', false, 'match', 'none=Read;R=Delete;MD=Read');
        Cells('Rec', Database::"LT DR Mask Sub", 'DeleteAll', false, 'nomatch', 'none=Read;MD=Read');
        Cells('TryStmt', Database::"LT DR Mask Sub", 'ModifyAll', false, 'match', 'none=Read;R=Modify;MD=Read');
        Cells('TryStmt', Database::"LT DR Mask Sub", 'ModifyAll', false, 'nomatch', 'none=Read;MD=Read');
        Cells('TryStmt', Database::"LT DR Mask Sub", 'DeleteAll', false, 'match', 'none=Read;R=Delete;MD=Read');
        Cells('TryStmt', Database::"LT DR Mask Sub", 'DeleteAll', false, 'nomatch', 'none=Read;MD=Read');
        Done();
    end;

    // Claim: with Read, such a write over no matching row is allowed, whatever the session may write.
    [Test]
    procedure DeleteMaskSubscriber_NoMatchAllowed()
    begin
        Start(false);
        Cells('Rec', Database::"LT DR Mask Sub", 'ModifyAll', false, 'nomatch', 'R=ok');
        Cells('Rec', Database::"LT DR Mask Sub", 'DeleteAll', false, 'nomatch', 'R=ok');
        Cells('TryStmt', Database::"LT DR Mask Sub", 'ModifyAll', false, 'nomatch', 'R=ok');
        Cells('TryStmt', Database::"LT DR Mask Sub", 'DeleteAll', false, 'nomatch', 'R=ok');
        Done();
    end;

    // Claim: in a TryFunction whose result is used the write error comes before any row code, also where the write is allowed and only Read is denied.
    [Test]
    procedure UsedTryFunction_RowCodeRoutes()
    begin
        Start(true);
        Cells('Try', Database::"LT DR Trg", 'ModifyAll', true, 'match', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Trg", 'ModifyAll', true, 'nomatch', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Trg", 'ModifyAll', true, 'empty', 'none=TryWrite[];R=TryWrite[]');
        Cells('Try', Database::"LT DR Trg", 'DeleteAll', true, 'match', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Trg", 'DeleteAll', true, 'nomatch', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Trg", 'DeleteAll', true, 'empty', 'none=TryWrite[];R=TryWrite[]');
        Cells('Try', Database::"LT DR Ext Before", 'ModifyAll', true, 'match', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext Before", 'ModifyAll', true, 'nomatch', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext Before", 'ModifyAll', true, 'empty', 'none=TryWrite[];R=TryWrite[]');
        Cells('Try', Database::"LT DR Ext Before", 'DeleteAll', true, 'match', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext Before", 'DeleteAll', true, 'nomatch', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext Before", 'DeleteAll', true, 'empty', 'none=TryWrite[];R=TryWrite[]');
        Cells('Try', Database::"LT DR Ext On", 'ModifyAll', true, 'match', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext On", 'ModifyAll', true, 'nomatch', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext On", 'ModifyAll', true, 'empty', 'none=TryWrite[];R=TryWrite[]');
        Cells('Try', Database::"LT DR Ext On", 'DeleteAll', true, 'match', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext On", 'DeleteAll', true, 'nomatch', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext On", 'DeleteAll', true, 'empty', 'none=TryWrite[];R=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'ModifyAll', true, 'match', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'ModifyAll', true, 'nomatch', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'ModifyAll', true, 'empty', 'none=TryWrite[];R=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'DeleteAll', true, 'match', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'DeleteAll', true, 'nomatch', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'DeleteAll', true, 'empty', 'none=TryWrite[];R=TryWrite[]');
        Cells('Try', Database::"LT DR Media", 'DeleteAll', true, 'match', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Media", 'DeleteAll', true, 'nomatch', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Media", 'DeleteAll', true, 'empty', 'none=TryWrite[];R=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'DeleteAll', false, 'match', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'DeleteAll', false, 'nomatch', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'DeleteAll', false, 'empty', 'none=TryWrite[];R=TryWrite[]');
        Done();
    end;

    // The write is allowed (and every DeleteAll of the delete mask table): the runner keeps the refusal of main.
    [Test]
    procedure UsedTryFunction_AllowedWrite()
    begin
        Start(true);
        Cells('Try', Database::"LT DR Trg", 'ModifyAll', true, 'match', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Trg", 'ModifyAll', true, 'nomatch', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Trg", 'ModifyAll', true, 'empty', 'MD=TryWrite[];RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Trg", 'DeleteAll', true, 'match', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Trg", 'DeleteAll', true, 'nomatch', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Trg", 'DeleteAll', true, 'empty', 'MD=TryWrite[];RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext Before", 'ModifyAll', true, 'match', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext Before", 'ModifyAll', true, 'nomatch', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext Before", 'ModifyAll', true, 'empty', 'MD=TryWrite[];RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext Before", 'DeleteAll', true, 'match', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext Before", 'DeleteAll', true, 'nomatch', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext Before", 'DeleteAll', true, 'empty', 'MD=TryWrite[];RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext On", 'ModifyAll', true, 'match', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext On", 'ModifyAll', true, 'nomatch', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext On", 'ModifyAll', true, 'empty', 'MD=TryWrite[];RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext On", 'DeleteAll', true, 'match', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext On", 'DeleteAll', true, 'nomatch', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Ext On", 'DeleteAll', true, 'empty', 'MD=TryWrite[];RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'ModifyAll', true, 'match', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'ModifyAll', true, 'nomatch', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'ModifyAll', true, 'empty', 'MD=TryWrite[];RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'DeleteAll', true, 'match', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'DeleteAll', true, 'nomatch', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'DeleteAll', true, 'empty', 'MD=TryWrite[];RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Media", 'DeleteAll', true, 'match', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Media", 'DeleteAll', true, 'nomatch', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Media", 'DeleteAll', true, 'empty', 'MD=TryWrite[];RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Mask", 'DeleteAll', false, 'match', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[];RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'DeleteAll', false, 'match', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Mask", 'DeleteAll', false, 'nomatch', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[];RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'DeleteAll', false, 'nomatch', 'RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Mask", 'DeleteAll', false, 'empty', 'none=TryWrite[];R=TryWrite[];MD=TryWrite[];RMD=TryWrite[]');
        Cells('Try', Database::"LT DR Db", 'DeleteAll', false, 'empty', 'MD=TryWrite[];RMD=TryWrite[]');
        Done();
    end;

    // Claim: in a used TryFunction a set-based ModifyAll or DeleteAll over an empty table raises the write error; it stays a clean pass.
    [Test]
    procedure EmptySetBased_UsedTry_NoFlag()
    begin
        Start(false);
        Cells('Try', Database::"LT DR Plain", 'ModifyAll', false, 'empty', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Cells('Try', Database::"LT DR Plain", 'DeleteAll', false, 'empty', 'none=TryWrite;R=TryWrite;MD=TryWrite;RMD=TryWrite');
        Done();
    end;

    local procedure Start(CompareLog: Boolean)
    begin
        Different := '';
        WithLog := CompareLog;
        MockStarted := not Mock.IsStarted();
        if MockStarted then
            Mock.Start();
        Mock.ClearAssignments();
    end;

    local procedure Cells(Via: Text; TableId: Integer; Op: Text; RunTrigger: Boolean; Rows: Text; Expected: Text)
    var
        Cell: Text;
        Grant: Text;
        Seen: Text;
    begin
        // Expected: grant=outcome pairs. Outcome: ok, TryWrite or the permission BC names in the denial.
        foreach Cell in Expected.Split(';') do begin
            Grant := Cell.Split('=').Get(1);
            Seed(TableId, Rows <> 'empty');
            Log.Take();
            SetGrant(Grant);
            asserterror Act(Via, TableId, Op, RunTrigger, Rows = 'nomatch');
            Seen := Outcome(TableId, Op);
            Mock.ClearAssignments();
            ClearLastError();
            if WithLog then
                Seen += '[' + Log.Take() + ']';
            if Seen <> Cell.Split('=').Get(2) then
                Different += StrSubstNo('%1 %2 %3 %4 %5 %6: %7; ', Via, TableId, Op, RunTrigger, Rows, Grant, Seen);
        end;
    end;

    local procedure Done()
    begin
        if MockStarted then
            Mock.Stop();
        if Different <> '' then
            Error(Different);
    end;

    local procedure Act(Via: Text; TableId: Integer; Op: Text; RunTrigger: Boolean; NoMatch: Boolean)
    var
        Acts: Codeunit "LT DR Acts";
        ActsPerm: Codeunit "LT DR Acts Perm";
    begin
        case Via of
            'Rec':
                Acts.Go(TableId, Op, RunTrigger, NoMatch);
            'RecPerm':
                ActsPerm.Go(TableId, Op, RunTrigger, NoMatch);
            'Ref':
                Acts.GoRef(TableId, RunTrigger, NoMatch);
            'Try':
                if TryAct(TableId, Op, RunTrigger, NoMatch) then;
            'TryStmt':
                TryAct(TableId, Op, RunTrigger, NoMatch);
            'TryRef':
                if TryActRef(TableId, RunTrigger, NoMatch) then;
        end;
        Error('ok:');
    end;

    [TryFunction]
    local procedure TryAct(TableId: Integer; Op: Text; RunTrigger: Boolean; NoMatch: Boolean)
    var
        Acts: Codeunit "LT DR Acts";
    begin
        Acts.Go(TableId, Op, RunTrigger, NoMatch);
    end;

    [TryFunction]
    local procedure TryActRef(TableId: Integer; RunTrigger: Boolean; NoMatch: Boolean)
    var
        Acts: Codeunit "LT DR Acts";
    begin
        Acts.GoRef(TableId, RunTrigger, NoMatch);
    end;

    local procedure Outcome(TableId: Integer; Op: Text): Text
    var
        Module: ModuleInfo;
        Word: Text;
        Kind: Text;
    begin
        if GetLastErrorText() = 'ok:' then
            exit('ok');
        NavApp.GetCurrentModuleInfo(Module);
        foreach Kind in 'Read,Modify,Delete'.Split(',') do
            foreach Word in (Kind + ',Indirect' + Kind).Split(',') do
                if GetLastErrorText() = StrSubstNo(DeniedLbl, TableId, NameOfTable(TableId), Word, Module.Name) then
                    if GetLastErrorCode() = 'DB:Client' + Kind + 'Denied' then
                        exit(Word);
        if GetLastErrorText().StartsWith(StrSubstNo(TryWriteLbl, UpperCase(Op))) then
            exit('TryWrite');
        exit(GetLastErrorCode() + ' ' + GetLastErrorText());
    end;

    local procedure NameOfTable(TableId: Integer): Text
    var
        Ref: RecordRef;
    begin
        Ref.Open(TableId);
        exit(Ref.Name);
    end;

    local procedure SetGrant(Grant: Text)
    begin
        case Grant of
            'none':
                Mock.Set('LT DR None');
            'R':
                Mock.Set('LT DR R');
            'r':
                Mock.Set('LT DR Ind R');
            'MD':
                Mock.Set('LT DR MD');
            'md':
                Mock.Set('LT DR Ind MD');
            'RMD':
                Mock.Set('LT DR RMD');
        end;
    end;

    local procedure Seed(TableId: Integer; WithRows: Boolean)
    var
        Ref: RecordRef;
        IdField: FieldRef;
        Id: Integer;
    begin
        Ref.Open(TableId);
        Ref.DeleteAll(false);
        if not WithRows then
            exit;
        for Id := 1 to 3 do begin
            Ref.Init();
            IdField := Ref.Field(1);
            IdField.Value := Id;
            Ref.Insert(false);
        end;
    end;
}
