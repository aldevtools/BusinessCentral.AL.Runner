// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160); self-contained objects 88010 to 88015
// Probe: written against BC 27.5, 28.5 and 29.0 (al-runner issue 6924), observed first, then asserted.
// Shape: Microsoft's "Change Global Dimensions" (a TableNo codeunit) holds "Change Global Dim. Log Mgt." (a manual
//   subscriber whose state is one temporary buffer) as a global; ResetState calls ClearAll. Here "CTR Change Dims" holds
//   "CTR Log Mgt" (a temporary "CTR Entry" buffer with a filter, and a Tag). The real table holds 3 rows; FillBuffer copies
//   them into the buffer and filters Mode = 0 (2 rows). State text: rows (Count of the buffer as it is), filt (GetFilters),
//   tag, cnt (an Integer of the owner). The subscriber adds 'M' + Tag + ':' + rows to a log on every Ping.
// Facts (same on 27.5, 28.5 and 29.0):
//   - ClearAll in the owner keeps the store instance and its temporary rows; the buffer loses its filter (rows=3, filt
//     empty), Tag and the owner's Integer go to their defaults. The same when ClearAll runs in OnRun of a Codeunit.Run
//     (static run, and the second Run of one codeunit variable), in a procedure called directly, and inside a
//     TryFunction (also when the TryFunction raises an error after the ClearAll: the reset stays).
//   - A store bound by BindSubscription stays bound through the ClearAll: its subscriber runs, now with the reset Tag and
//     the kept rows (M:3), and a second BindSubscription raises "already been bound". After a static Codeunit.Run whose
//     OnRun bound the store, a Ping reaches no subscriber.
//   - A new variable of the store codeunit reads an empty buffer.
//   - Marks, the current key (SetCurrentKey + Ascending(false)) and the field values in the record buffer are reset:
//     marked=0, key=Entry No., asc=Yes, buf=0/. The rows stay.
//   - AutoIncrement does not number rows of a temporary table: an insert with Entry No. 0 keeps 0, and a second one
//     raises "already exists", before and after the ClearAll. SystemId of a temporary row is null and stays null.
// Not measured: the store shared with another variable (other files of this folder), owners other than a TableNo codeunit,
//   a SingleInstance store, ClearAll in the store's own OnRun.
// BC versions: 27, 28, 29

table 88010 "CTR Entry"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "Entry No."; Integer) { AutoIncrement = true; }
        field(2; Txt; Text[30]) { }
        field(3; Mode; Integer) { }
    }

    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
        key(ByTxt; Txt) { }
    }
}

codeunit 88011 "CTR Book"
{
    SingleInstance = true;

    var
        Lines: Text;

    procedure Add(Line: Text)
    begin
        if Lines <> '' then
            Lines += '|';
        Lines += Line;
    end;

    procedure Take(): Text
    var
        T: Text;
    begin
        T := Lines;
        Lines := '';
        exit(T);
    end;
}

codeunit 88012 "CTR Pub"
{
    procedure Ping()
    begin
        OnPing();
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPing()
    begin
    end;
}

// The shape of "Change Global Dim. Log Mgt.": a manual subscriber whose only state is a temporary buffer (plus a Tag here).
codeunit 88013 "CTR Log Mgt"
{
    EventSubscriberInstance = Manual;

    var
        TempEntry: Record "CTR Entry" temporary;
        Tag: Text;

    procedure FillBuffer(): Boolean
    var
        Entry: Record "CTR Entry";
    begin
        ClearBuffer();
        if Entry.IsEmpty() then
            exit(false);
        Entry.FindSet();
        repeat
            TempEntry := Entry;
            TempEntry.Insert();
        until Entry.Next() = 0;
        TempEntry.SetRange(Mode, 0);
        exit(true);
    end;

    procedure ClearBuffer()
    begin
        TempEntry.Reset();
        TempEntry.DeleteAll();
    end;

    procedure IsBufferClear(): Boolean
    begin
        TempEntry.Reset();
        exit(TempEntry.IsEmpty());
    end;

    procedure SetTag(T: Text)
    begin
        Tag := T;
    end;

    procedure State(): Text
    begin
        exit('rows=' + Format(TempEntry.Count()) + ' filt=' + TempEntry.GetFilters() + ' tag=' + Tag);
    end;

    procedure AddAuto(T: Text): Integer
    begin
        TempEntry.Init();
        TempEntry."Entry No." := 0;
        TempEntry.Txt := CopyStr(T, 1, 30);
        TempEntry.Insert();
        exit(TempEntry."Entry No.");
    end;

    procedure AddExplicit(No: Integer; T: Text)
    begin
        TempEntry.Init();
        TempEntry."Entry No." := No;
        TempEntry.Txt := CopyStr(T, 1, 30);
        TempEntry.Insert();
    end;

    procedure MarkAndKey()
    begin
        TempEntry.Reset();
        TempEntry.FindFirst();
        TempEntry.Mark(true);
        TempEntry.SetCurrentKey(Txt);
        TempEntry.Ascending(false);
        TempEntry.FindLast();
    end;

    procedure SystemIdOfFirst(): Guid
    var
        Copy: Record "CTR Entry" temporary;
    begin
        Copy.Copy(TempEntry, true);
        Copy.Reset();
        Copy.FindFirst();
        exit(Copy.SystemId);
    end;

    procedure MarkState(): Text
    var
        Marked: Integer;
        Cur: Text;
        Asc: Boolean;
        Fld: Text;
    begin
        Cur := TempEntry.CurrentKey();
        Asc := TempEntry.Ascending();
        Fld := Format(TempEntry."Entry No.") + '/' + TempEntry.Txt;
        TempEntry.MarkedOnly(true);
        Marked := TempEntry.Count();
        TempEntry.MarkedOnly(false);
        exit('rows=' + Format(TempEntry.Count()) + ' marked=' + Format(Marked) + ' key=' + Cur + ' asc=' + Format(Asc) +
            ' buf=' + Fld + ' filt=' + TempEntry.GetFilters());
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CTR Pub", 'OnPing', '', false, false)]
    local procedure HandlePing()
    var
        Book: Codeunit "CTR Book";
    begin
        Book.Add('M' + Tag + ':' + Format(TempEntry.Count()));
    end;
}

// The shape of "Change Global Dimensions": TableNo, the log manager a global, ResetState calls ClearAll.
codeunit 88014 "CTR Change Dims"
{
    TableNo = "CTR Entry";

    var
        LogMgt: Codeunit "CTR Log Mgt";
        Cnt: Integer;

    trigger OnRun()
    var
        Book: Codeunit "CTR Book";
        Pub: Codeunit "CTR Pub";
    begin
        case Rec.Mode of
            1:
                begin
                    if LogMgt.IsBufferClear() then
                        LogMgt.FillBuffer();
                    LogMgt.SetTag('T');
                    Cnt := 5;
                    BindSubscription(LogMgt);
                    Pub.Ping();
                    ResetState();
                    Book.Add('after ' + State());
                    Pub.Ping();
                    if TryBind() then
                        Book.Add('rebind ok')
                    else
                        Book.Add('rebind err ' + GetLastErrorText());
                    Pub.Ping();
                end;
            2:
                begin
                    if LogMgt.IsBufferClear() then
                        LogMgt.FillBuffer();
                    LogMgt.SetTag('T');
                    Cnt := 5;
                    ResetState();
                    Book.Add('after ' + State());
                    Pub.Ping();
                end;
            3:
                begin
                    LogMgt.FillBuffer();
                    LogMgt.SetTag('T');
                    Cnt := 5;
                    Book.Add('first ' + State());
                end;
            4:
                begin
                    Book.Add('second before ' + State());
                    ResetState();
                    Book.Add('second after ' + State());
                end;
        end;
    end;

    procedure Prepare()
    begin
        LogMgt.FillBuffer();
        LogMgt.SetTag('P');
        Cnt := 7;
    end;

    procedure PrepareBound()
    begin
        Prepare();
        BindSubscription(LogMgt);
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure ResetStateAsMicrosoft()
    begin
        ClearAll();
        LogMgt.ClearBuffer();
    end;

    procedure State(): Text
    begin
        exit(LogMgt.State() + ' cnt=' + Format(Cnt));
    end;

    procedure PrepareMarks()
    begin
        LogMgt.ClearBuffer();
        LogMgt.AddExplicit(1, 'B');
        LogMgt.AddExplicit(2, 'A');
        LogMgt.MarkAndKey();
        Cnt := 3;
    end;

    procedure PrepareAuto(): Integer
    begin
        LogMgt.ClearBuffer();
        Cnt := 3;
        exit(LogMgt.AddAuto('X'));
    end;

    procedure AddAuto(T: Text): Integer
    begin
        exit(LogMgt.AddAuto(T));
    end;

    procedure MarkState(): Text
    begin
        exit(LogMgt.MarkState() + ' cnt=' + Format(Cnt));
    end;

    procedure SystemIdOfFirst(): Guid
    begin
        exit(LogMgt.SystemIdOfFirst());
    end;

    [TryFunction]
    procedure TryReset()
    begin
        ClearAll();
    end;

    [TryFunction]
    procedure TryResetThenError()
    begin
        ClearAll();
        Error('stop after ClearAll');
    end;

    [TryFunction]
    local procedure TryBind()
    begin
        BindSubscription(LogMgt);
    end;
}

codeunit 88015 "CTR ClearAll Temp Tests"
{
    Subtype = Test;

    [Test]
    procedure RunBound_ClearAllInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Book: Codeunit "CTR Book";
        Pub: Codeunit "CTR Pub";
        Entry: Record "CTR Entry";
    begin
        Setup();
        Entry.Mode := 1;
        Codeunit.Run(Codeunit::"CTR Change Dims", Entry);
        Observer.Observe('in run', Book.Take());
        Pub.Ping();
        Observer.Observe('ping after run', Book.Take());
        Observer.Expect('in run', 'MT:2|after rows=3 filt= tag= cnt=0|M:3|rebind err The binding of codeunit 88013 was unsuccessful. The codeunit has already been bound.|M:3');
        Observer.Expect('ping after run', '');
        Observer.Verify();
    end;

    [Test]
    procedure RunUnbound_ClearAllInOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Book: Codeunit "CTR Book";
        Entry: Record "CTR Entry";
    begin
        Setup();
        Entry.Mode := 2;
        Codeunit.Run(Codeunit::"CTR Change Dims", Entry);
        Observer.Observe('in run', Book.Take());
        Observer.Expect('in run', 'after rows=3 filt= tag= cnt=0');
        Observer.Verify();
    end;

    [Test]
    procedure VarRunTwice_ClearAllInSecondOnRun()
    var
        Observer: Codeunit "Probe Observer";
        Book: Codeunit "CTR Book";
        Owner: Codeunit "CTR Change Dims";
        Entry: Record "CTR Entry";
    begin
        Setup();
        Entry.Mode := 3;
        Owner.Run(Entry);
        Entry.Mode := 4;
        Owner.Run(Entry);
        Observer.Observe('runs', Book.Take());
        Observer.Observe('owner after', Owner.State());
        Observer.Expect('runs', 'first rows=2 filt=Mode: 0 tag=T cnt=5|second before rows=2 filt=Mode: 0 tag=T cnt=5|second after rows=3 filt= tag= cnt=0');
        Observer.Expect('owner after', 'rows=3 filt= tag= cnt=0');
        Observer.Verify();
    end;

    [Test]
    procedure Procedure_ResetState_Unbound()
    var
        Observer: Codeunit "Probe Observer";
        Book: Codeunit "CTR Book";
        Pub: Codeunit "CTR Pub";
        Owner: Codeunit "CTR Change Dims";
        Fresh: Codeunit "CTR Log Mgt";
    begin
        Setup();
        Owner.Prepare();
        Observer.Observe('before', Owner.State());
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        Observer.Observe('fresh', Fresh.State());
        Pub.Ping();
        Observer.Observe('ping', Book.Take());
        Owner.ResetStateAsMicrosoft();
        Observer.Observe('after microsoft reset', Owner.State());
        Observer.Expect('before', 'rows=2 filt=Mode: 0 tag=P cnt=7');
        Observer.Expect('after', 'rows=3 filt= tag= cnt=0');
        Observer.Expect('fresh', 'rows=0 filt= tag=');
        Observer.Expect('ping', '');
        Observer.Expect('after microsoft reset', 'rows=0 filt= tag= cnt=0');
        Observer.Verify();
    end;

    [Test]
    procedure Procedure_ResetState_Bound()
    var
        Observer: Codeunit "Probe Observer";
        Book: Codeunit "CTR Book";
        Pub: Codeunit "CTR Pub";
        Owner: Codeunit "CTR Change Dims";
    begin
        Setup();
        Owner.PrepareBound();
        Pub.Ping();
        Observer.Observe('ping before', Book.Take());
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        Pub.Ping();
        Observer.Observe('ping after', Book.Take());
        Observer.Expect('ping before', 'MP:2');
        Observer.Expect('after', 'rows=3 filt= tag= cnt=0');
        Observer.Expect('ping after', 'M:3');
        Observer.Verify();
    end;

    [Test]
    procedure TempMarksKeyAuto_ClearAll()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR Change Dims";
        IdBefore: Guid;
        IdAfter: Guid;
    begin
        Setup();
        Owner.PrepareMarks();
        Observer.Observe('before', Owner.MarkState());
        IdBefore := Owner.SystemIdOfFirst();
        Owner.ResetState();
        Observer.Observe('after', Owner.MarkState());
        IdAfter := Owner.SystemIdOfFirst();
        Observer.Observe('systemid null', Format(IsNullGuid(IdBefore)));
        Observer.Observe('systemid same', Format(IdBefore = IdAfter));
        Observer.Observe('auto no on empty key', Format(Owner.AddAuto('C')));
        Observer.Observe('after add', Owner.MarkState());
        Observer.Expect('before', 'rows=2 marked=1 key=Txt asc=No buf=2/A filt= cnt=3');
        Observer.Expect('after', 'rows=2 marked=0 key=Entry No. asc=Yes buf=0/ filt= cnt=0');
        Observer.Expect('systemid null', 'Yes');
        Observer.Expect('systemid same', 'Yes');
        Observer.Expect('auto no on empty key', '0');
        Observer.Expect('after add', 'rows=3 marked=0 key=Entry No. asc=Yes buf=0/C filt= cnt=0');
        Observer.Verify();
    end;

    [Test]
    procedure TempAutoIncrement_ClearAll()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR Change Dims";
    begin
        Setup();
        Observer.Observe('first auto no', Format(Owner.PrepareAuto()));
        asserterror Owner.AddAuto('Y');
        Observer.ObserveError('second insert before');
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        asserterror Owner.AddAuto('Z');
        Observer.ObserveError('insert after');
        Observer.Observe('after insert', Owner.State());
        Observer.Expect('first auto no', '0');
        Observer.Expect('second insert before|text', 'The record in table CTR Entry already exists. Identification fields and values: Entry No.=''0''');
        Observer.Expect('second insert before|code', 'DB:RecordExists');
        Observer.Expect('after', 'rows=1 filt= tag= cnt=0');
        Observer.Expect('insert after|text', 'The record in table CTR Entry already exists. Identification fields and values: Entry No.=''0''');
        Observer.Expect('insert after|code', 'DB:RecordExists');
        Observer.Expect('after insert', 'rows=1 filt= tag= cnt=0');
        Observer.Verify();
    end;

    [Test]
    procedure TryFunction_ClearAll()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR Change Dims";
    begin
        Setup();
        Owner.Prepare();
        Observer.Observe('ok', Format(Owner.TryReset()));
        Observer.Observe('after', Owner.State());
        Observer.Expect('ok', 'Yes');
        Observer.Expect('after', 'rows=3 filt= tag= cnt=0');
        Observer.Verify();
    end;

    [Test]
    procedure TryFunction_ClearAllThenError()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR Change Dims";
    begin
        Setup();
        Owner.Prepare();
        Observer.Observe('ok', Format(Owner.TryResetThenError()));
        Observer.Observe('error', GetLastErrorText());
        ClearLastError();
        Observer.Observe('after', Owner.State());
        Observer.Expect('ok', 'No');
        Observer.Expect('error', 'stop after ClearAll');
        Observer.Expect('after', 'rows=3 filt= tag= cnt=0');
        Observer.Verify();
    end;

    local procedure Setup()
    var
        Entry: Record "CTR Entry";
        Book: Codeunit "CTR Book";
    begin
        Book.Take();
        Entry.DeleteAll();
        Entry.Init();
        Entry."Entry No." := 0;
        Entry.Txt := 'R1';
        Entry.Insert();
        Entry.Init();
        Entry."Entry No." := 0;
        Entry.Txt := 'R2';
        Entry.Insert();
        Entry.Init();
        Entry."Entry No." := 0;
        Entry.Txt := 'R3';
        Entry.Mode := 9;
        Entry.Insert();
    end;
}
