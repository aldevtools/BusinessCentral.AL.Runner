// Neighbors of the ClearAll cells of open corpus PR 1800 (ClearAllTempRowsRun.al, copied next to this file): one fact
// changed per test. The store "CTR Log Mgt" (a temporary "CTR Entry" buffer and a Text) and the TableNo owner
// "CTR Change Dims" come from that file.

// The plain owner: no TableNo, no Subtype, not SingleInstance (ClearSharedCodeunitStoreShapes.al "CLV Resv Owner").
codeunit 88016 "CTR Plain Owner"
{
    var
        LogMgt: Codeunit "CTR Log Mgt";
        Cnt: Integer;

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

    procedure State(): Text
    begin
        exit(LogMgt.State() + ' cnt=' + Format(Cnt));
    end;
}

// The same owner with Subtype = Normal.
codeunit 88017 "CTR Normal Owner"
{
    Subtype = Normal;

    var
        LogMgt: Codeunit "CTR Log Mgt";
        Cnt: Integer;

    procedure Prepare()
    begin
        LogMgt.FillBuffer();
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(LogMgt.State() + ' cnt=' + Format(Cnt));
    end;
}

// A store with a temporary buffer and an Integer: a global kind the store of corpus PR 1800 does not have.
codeunit 88018 "CTR Log Int"
{
    var
        TempEntry: Record "CTR Entry" temporary;
        N: Integer;

    procedure Fill()
    begin
        TempEntry.Init();
        TempEntry."Entry No." := 1;
        TempEntry.Insert();
        N := 4;
    end;

    procedure State(): Text
    begin
        exit('rows=' + Format(TempEntry.Count()) + ' n=' + Format(N));
    end;
}

// A store with the temporary buffer alone: the globals of Microsoft's "Change Global Dim. Log Mgt.". Corpus PR 1800
// measures the buffer with a Text; this store is refused until a probe measures it.
codeunit 88025 "CTR Log Only"
{
    var
        TempEntry: Record "CTR Entry" temporary;

    procedure Fill()
    begin
        TempEntry.Init();
        TempEntry."Entry No." := 1;
        TempEntry.Insert();
        TempEntry.SetRange("Entry No.", 1);
    end;

    procedure State(): Text
    begin
        exit('rows=' + Format(TempEntry.Count()) + ' filt=' + TempEntry.GetFilters());
    end;
}

// The TableNo owner over the store with the temporary buffer alone.
codeunit 88026 "CTR TableNo Only Owner"
{
    TableNo = "CTR Entry";

    var
        LogOnly: Codeunit "CTR Log Only";
        Cnt: Integer;

    trigger OnRun()
    begin
    end;

    procedure Prepare()
    begin
        LogOnly.Fill();
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(LogOnly.State() + ' cnt=' + Format(Cnt));
    end;
}

// A bound store with a temporary buffer and a Text held by an Interface global of a TableNo owner: corpus PR 1800
// measures a Codeunit global only.
interface "CTR ILog"
{
    procedure State(): Text;
}

codeunit 88027 "CTR Log Iface" implements "CTR ILog"
{
    EventSubscriberInstance = Manual;

    var
        TempEntry: Record "CTR Entry" temporary;
        Tag: Text;

    procedure Fill()
    begin
        TempEntry.Init();
        TempEntry."Entry No." := 1;
        TempEntry.Insert();
        Tag := 'P';
    end;

    procedure State(): Text
    begin
        exit('rows=' + Format(TempEntry.Count()) + ' tag=' + Tag);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CTR Pub", 'OnPing', '', false, false)]
    local procedure OnPing()
    begin
    end;
}

codeunit 88028 "CTR TableNo Iface Owner"
{
    TableNo = "CTR Entry";

    var
        LogI: Interface "CTR ILog";
        Cnt: Integer;

    trigger OnRun()
    begin
    end;

    procedure Prepare()
    var
        L: Codeunit "CTR Log Iface";
    begin
        L.Fill();
        BindSubscription(L);
        LogI := L;
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(LogI.State() + ' cnt=' + Format(Cnt));
    end;
}

// The TableNo owner of the neighbors: the store of corpus PR 1800 and the store with an Integer.
codeunit 88019 "CTR TableNo Owner"
{
    TableNo = "CTR Entry";

    var
        LogMgt: Codeunit "CTR Log Mgt";
        LogInt: Codeunit "CTR Log Int";
        Cnt: Integer;

    trigger OnRun()
    begin
    end;

    procedure Prepare()
    begin
        LogMgt.FillBuffer();
        LogMgt.SetTag('P');
        Cnt := 7;
    end;

    procedure PrepareInt()
    begin
        LogInt.Fill();
        Cnt := 7;
    end;

    procedure PrepareEmptyBound()
    begin
        LogMgt.SetTag('P');
        BindSubscription(LogMgt);
    end;

    procedure Bind()
    begin
        BindSubscription(LogMgt);
    end;

    procedure GetLogMgt(var L: Codeunit "CTR Log Mgt")
    begin
        L := LogMgt;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(LogMgt.State() + ' ' + LogInt.State() + ' cnt=' + Format(Cnt));
    end;
}

// A SingleInstance owner of the store.
codeunit 88021 "CTR SI Owner"
{
    SingleInstance = true;

    var
        LogMgt: Codeunit "CTR Log Mgt";
        Cnt: Integer;

    procedure Prepare()
    begin
        LogMgt.FillBuffer();
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(LogMgt.State() + ' cnt=' + Format(Cnt));
    end;
}

codeunit 88022 "CTR Neighbor Tests"
{
    Subtype = Test;

    [Test]
    procedure PlainOwner_ProcedureReset()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR Plain Owner";
    begin
        Setup();
        Owner.Prepare();
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        Observer.Expect('after', 'rows=3 filt= tag= cnt=0');
        Observer.Verify();
    end;

    [Test]
    procedure PlainOwner_BoundStore()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR Plain Owner";
    begin
        Setup();
        Owner.PrepareBound();
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        Observer.Expect('after', 'rows=3 filt= tag= cnt=0');
        Observer.Verify();
    end;

    [Test]
    procedure NormalOwner_ProcedureReset()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR Normal Owner";
    begin
        Setup();
        Owner.Prepare();
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        Observer.Expect('after', 'rows=3 filt= tag= cnt=0');
        Observer.Verify();
    end;

    [Test]
    procedure SingleInstanceOwner_ProcedureReset()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR SI Owner";
    begin
        Setup();
        Owner.Prepare();
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        Observer.Expect('after', 'rows=3 filt= tag= cnt=0');
        Observer.Verify();
    end;

    [Test]
    procedure TableNoOwner_StoreWithInteger()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR TableNo Owner";
    begin
        Setup();
        Owner.PrepareInt();
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        Observer.Expect('after', 'rows=0 filt= tag= rows=1 n=0 cnt=0');
        Observer.Verify();
    end;

    [Test]
    procedure TableNoOwner_SharedStore()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR TableNo Owner";
        L: Codeunit "CTR Log Mgt";
    begin
        Setup();
        Owner.Prepare();
        Owner.GetLogMgt(L);
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        Observer.Observe('sharer', L.State());
        Observer.Expect('after', 'rows=3 filt= tag= rows=0 n=0 cnt=0');
        Observer.Expect('sharer', 'rows=3 filt= tag=');
        Observer.Verify();
    end;

    [Test]
    procedure TableNoOwner_SharedBoundStore()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR TableNo Owner";
        L: Codeunit "CTR Log Mgt";
    begin
        Setup();
        Owner.Prepare();
        Owner.Bind();
        Owner.GetLogMgt(L);
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        Observer.Expect('after', 'rows=3 filt= tag= rows=0 n=0 cnt=0');
        Observer.Verify();
    end;

    [Test]
    procedure TableNoOwner_BoundStoreNoRows()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR TableNo Owner";
    begin
        Setup();
        Owner.PrepareEmptyBound();
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        Observer.Expect('after', 'rows=0 filt= tag= rows=0 n=0 cnt=0');
        Observer.Verify();
    end;

    [Test]
    procedure TableNoOwner_TryResetAsStatement()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR Change Dims";
    begin
        Setup();
        Owner.Prepare();
        Owner.TryReset();
        Observer.Observe('after', Owner.State());
        Observer.Expect('after', 'rows=3 filt= tag= cnt=0');
        Observer.Verify();
    end;

    [Test]
    procedure TableNoOwner_StoreTempOnly()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR TableNo Only Owner";
    begin
        Setup();
        Owner.Prepare();
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        Observer.Expect('after', 'rows=1 filt= cnt=0');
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

// The test codeunit itself as the owner: a global store, ClearAll in a test.
codeunit 88023 "CTR Test Owner Neighbor"
{
    Subtype = Test;

    var
        LogMgt: Codeunit "CTR Log Mgt";

    [Test]
    procedure TestOwner_ClearAllInTest()
    var
        Observer: Codeunit "Probe Observer";
        Entry: Record "CTR Entry";
    begin
        Entry.DeleteAll();
        Entry.Init();
        Entry."Entry No." := 0;
        Entry.Txt := 'R1';
        Entry.Insert();
        LogMgt.FillBuffer();
        LogMgt.SetTag('P');
        ClearAll();
        Observer.Observe('after', LogMgt.State());
        Observer.Expect('after', 'rows=1 filt= tag=');
        Observer.Verify();
    end;
}

// Its own test codeunit: an earlier refused test of a codeunit stops the later ones.
codeunit 88029 "CTR Iface Neighbor Tests"
{
    Subtype = Test;

    [Test]
    procedure TableNoOwner_BoundStoreInInterface()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR TableNo Iface Owner";
    begin
        Owner.Prepare();
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        Observer.Expect('after', 'rows=1 tag= cnt=0');
        Observer.Verify();
    end;
}

// The stores next to the probe's "CTR Log Mgt" (ClearAllTempRowsRun.al:83-89: Manual, a temporary record then a Text, no
// interface), each with one fact changed, under a TableNo owner that holds it in a Codeunit global, nothing sharing it.

codeunit 88030 "CTR Log Text First"
{
    EventSubscriberInstance = Manual;

    var
        Tag: Text;
        TempEntry: Record "CTR Entry" temporary;

    procedure Fill()
    begin
        TempEntry.Init();
        TempEntry."Entry No." := 1;
        TempEntry.Insert();
        Tag := 'P';
    end;

    procedure State(): Text
    begin
        exit('rows=' + Format(TempEntry.Count()) + ' tag=' + Tag);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CTR Pub", 'OnPing', '', false, false)]
    local procedure OnPing()
    begin
    end;
}

codeunit 88031 "CTR Log Not Manual"
{

    var
        TempEntry: Record "CTR Entry" temporary;
        Tag: Text;

    procedure Fill()
    begin
        TempEntry.Init();
        TempEntry."Entry No." := 1;
        TempEntry.Insert();
        Tag := 'P';
    end;

    procedure State(): Text
    begin
        exit('rows=' + Format(TempEntry.Count()) + ' tag=' + Tag);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CTR Pub", 'OnPing', '', false, false)]
    local procedure OnPing()
    begin
    end;
}

codeunit 88032 "CTR Log Implements" implements "CTR ILog"
{
    EventSubscriberInstance = Manual;

    var
        TempEntry: Record "CTR Entry" temporary;
        Tag: Text;

    procedure Fill()
    begin
        TempEntry.Init();
        TempEntry."Entry No." := 1;
        TempEntry.Insert();
        Tag := 'P';
    end;

    procedure State(): Text
    begin
        exit('rows=' + Format(TempEntry.Count()) + ' tag=' + Tag);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"CTR Pub", 'OnPing', '', false, false)]
    local procedure OnPing()
    begin
    end;
}

codeunit 88033 "CTR Text First Owner"
{
    TableNo = "CTR Entry";

    var
        Log: Codeunit "CTR Log Text First";
        Cnt: Integer;

    trigger OnRun()
    begin
    end;

    procedure Prepare()
    begin
        Log.Fill();
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Log.State() + ' cnt=' + Format(Cnt));
    end;
}

codeunit 88034 "CTR Not Manual Owner"
{
    TableNo = "CTR Entry";

    var
        Log: Codeunit "CTR Log Not Manual";
        Cnt: Integer;

    trigger OnRun()
    begin
    end;

    procedure Prepare()
    begin
        Log.Fill();
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Log.State() + ' cnt=' + Format(Cnt));
    end;
}

codeunit 88035 "CTR Implements Owner"
{
    TableNo = "CTR Entry";

    var
        Log: Codeunit "CTR Log Implements";
        Cnt: Integer;

    trigger OnRun()
    begin
    end;

    procedure Prepare()
    begin
        Log.Fill();
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Log.State() + ' cnt=' + Format(Cnt));
    end;
}

// Its own test codeunit: an earlier refused test of a codeunit stops the later ones. Refused on main and head; the
// expectation is not measured.
codeunit 88036 "CTR Text First Tests"
{
    Subtype = Test;

    [Test]
    procedure TableNoOwner_StoreTextFirst()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR Text First Owner";
    begin
        Owner.Prepare();
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        Observer.Expect('after', 'rows=1 tag= cnt=0');
        Observer.Verify();
    end;
}

// Its own test codeunit: an earlier refused test of a codeunit stops the later ones. Refused on main and head; the
// expectation is not measured.
codeunit 88037 "CTR Not Manual Tests"
{
    Subtype = Test;

    [Test]
    procedure TableNoOwner_StoreNotManual()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR Not Manual Owner";
    begin
        Owner.Prepare();
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        Observer.Expect('after', 'rows=1 tag= cnt=0');
        Observer.Verify();
    end;
}

// Its own test codeunit: an earlier refused test of a codeunit stops the later ones. Refused on main and head; the
// expectation is not measured.
codeunit 88038 "CTR Implements Tests"
{
    Subtype = Test;

    [Test]
    procedure TableNoOwner_StoreImplementsInterface()
    var
        Observer: Codeunit "Probe Observer";
        Owner: Codeunit "CTR Implements Owner";
    begin
        Owner.Prepare();
        Owner.ResetState();
        Observer.Observe('after', Owner.State());
        Observer.Expect('after', 'rows=1 tag= cnt=0');
        Observer.Verify();
    end;
}

