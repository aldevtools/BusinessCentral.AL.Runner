// Neighbors of the cells of corpus PR 2018 (ClearAll of a store with a TableNo that holds temporary rows) and corpus PR 2340
// (a guarded Codeunit.Run nested in another guarded run, Consistent(false) marks), al-runner issue 6924. One fact changed per
// test; the base cells are the shapes the two probes measure. The results are not pins: tests/neighbors/README.md.

table 88700 "NB Doc"
{
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 88701 "NB Other"
{
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 88702 "NB Third"
{
    fields
    {
        field(1; Id; Integer) { AutoIncrement = true; }
        field(2; Name; Text[30]) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

interface "NB Iface"
{
    procedure Ping(): Integer;
}

codeunit 88710 "NB Leaf"
{
    var
        N: Integer;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;
}

codeunit 88711 "NB Single Leaf"
{
    SingleInstance = true;

    var
        N: Integer;

    procedure SetN(V: Integer)
    begin
        N := V;
    end;

    procedure GetN(): Integer
    begin
        exit(N);
    end;
}

codeunit 88712 "NB Temp Leaf"
{
    var
        Buf: Record "NB Third" temporary;

    procedure Fill()
    begin
        Buf.Init();
        Buf.Id := 1;
        Buf.Insert();
    end;

    procedure Rows(): Integer
    begin
        exit(Buf.Count());
    end;
}

codeunit 88713 "NB Store Base"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        TempB: Record "NB Other" temporary;
        Line: Record "NB Third";
        Leaf: Codeunit "NB Leaf";
        Num: Integer;
        Flag: Boolean;
        Amt: Decimal;
        Cde: Code[20];
        Lbl: Label 'kept';

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        TempB.Init();
        TempB.Id := 1;
        TempB.Insert();
        TempA.SetRange(Id, 1);
        Line.SetRange(Id, 5);
        Leaf.SetN(4);
        Num := 5;
        Flag := true;
        Amt := 1.5;
        Cde := 'ABC';
    end;

    procedure State(): Text
    begin
        exit('a=' + Format(TempA.Count()) + ' filt=' + TempA.GetFilters() + ' b=' + Format(TempB.Count()) + ' line=' + Line.GetFilters() + ' leaf=' + Format(Leaf.GetN()) + ' num=' + Format(Num) + ' flag=' + Format(Flag) + ' amt=' + Format(Amt) + ' cde=' + Cde + ' lbl=' + Lbl);
    end;
}


codeunit 88714 "NB Owner Base"
{
    TableNo = "NB Doc";

    var
        Store: Codeunit "NB Store Base";
        Alias: Codeunit "NB Store Base";
        Cnt: Integer;

    procedure Prepare(Share: Boolean)
    begin
        Store.Prepare();
        if Share then
            Alias := Store;
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Store.State() + ' cnt=' + Format(Cnt));
    end;
}


codeunit 88715 "NB Store TempOnly"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        TempA.SetRange(Id, 1);
    end;

    procedure State(): Text
    begin
        exit('a=' + Format(TempA.Count()) + ' filt=' + TempA.GetFilters());
    end;
}


codeunit 88716 "NB Owner TempOnly"
{
    TableNo = "NB Doc";

    var
        Store: Codeunit "NB Store TempOnly";
        Alias: Codeunit "NB Store TempOnly";
        Cnt: Integer;

    procedure Prepare(Share: Boolean)
    begin
        Store.Prepare();
        if Share then
            Alias := Store;
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Store.State() + ' cnt=' + Format(Cnt));
    end;
}


codeunit 88717 "NB Store Text"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        T: Text[20];

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        T := 'x';
    end;

    procedure State(): Text
    begin
        exit('a=' + Format(TempA.Count()) + ' t=' + T);
    end;
}


codeunit 88718 "NB Owner Text"
{
    TableNo = "NB Doc";

    var
        Store: Codeunit "NB Store Text";
        Alias: Codeunit "NB Store Text";
        Cnt: Integer;

    procedure Prepare(Share: Boolean)
    begin
        Store.Prepare();
        if Share then
            Alias := Store;
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Store.State() + ' cnt=' + Format(Cnt));
    end;
}


codeunit 88719 "NB Store Manual"
{
    TableNo = "NB Doc";
    EventSubscriberInstance = Manual;

    var
        TempA: Record "NB Other" temporary;
        Num: Integer;

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        Num := 5;
    end;

    procedure State(): Text
    begin
        exit('a=' + Format(TempA.Count()) + ' num=' + Format(Num));
    end;
}


codeunit 88720 "NB Owner Manual"
{
    TableNo = "NB Doc";

    var
        Store: Codeunit "NB Store Manual";
        Alias: Codeunit "NB Store Manual";
        Cnt: Integer;

    procedure Prepare(Share: Boolean)
    begin
        Store.Prepare();
        if Share then
            Alias := Store;
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Store.State() + ' cnt=' + Format(Cnt));
    end;
}


codeunit 88721 "NB Store Option"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        Opt: Option A,B;

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        Opt := Opt::B;
    end;

    procedure State(): Text
    begin
        exit('a=' + Format(TempA.Count()) + ' opt=' + Format(Opt));
    end;
}


codeunit 88722 "NB Owner Option"
{
    TableNo = "NB Doc";

    var
        Store: Codeunit "NB Store Option";
        Alias: Codeunit "NB Store Option";
        Cnt: Integer;

    procedure Prepare(Share: Boolean)
    begin
        Store.Prepare();
        if Share then
            Alias := Store;
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Store.State() + ' cnt=' + Format(Cnt));
    end;
}


codeunit 88723 "NB Store TwoTables"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        TempB: Record "NB Third" temporary;
        Num: Integer;

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        TempB.Init();
        TempB.Id := 1;
        TempB.Insert();
        Num := 5;
    end;

    procedure State(): Text
    begin
        exit('a=' + Format(TempA.Count()) + ' b=' + Format(TempB.Count()) + ' num=' + Format(Num));
    end;
}


codeunit 88724 "NB Owner TwoTables"
{
    TableNo = "NB Doc";

    var
        Store: Codeunit "NB Store TwoTables";
        Alias: Codeunit "NB Store TwoTables";
        Cnt: Integer;

    procedure Prepare(Share: Boolean)
    begin
        Store.Prepare();
        if Share then
            Alias := Store;
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Store.State() + ' cnt=' + Format(Cnt));
    end;
}


codeunit 88725 "NB Store DbRowRead"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        Line: Record "NB Third";
        Num: Integer;

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        Line.DeleteAll();
        Line.Init();
        Line.Name := 'row';
        Line.Insert();
        Line.FindFirst();
        Num := 5;
    end;

    procedure State(): Text
    begin
        exit('a=' + Format(TempA.Count()) + ' num=' + Format(Num));
    end;
}


codeunit 88726 "NB Owner DbRowRead"
{
    TableNo = "NB Doc";

    var
        Store: Codeunit "NB Store DbRowRead";
        Alias: Codeunit "NB Store DbRowRead";
        Cnt: Integer;

    procedure Prepare(Share: Boolean)
    begin
        Store.Prepare();
        if Share then
            Alias := Store;
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Store.State() + ' cnt=' + Format(Cnt));
    end;
}


codeunit 88727 "NB Store NestedSingle"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        Leaf: Codeunit "NB Single Leaf";

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        Leaf.SetN(4);
    end;

    procedure State(): Text
    begin
        exit('a=' + Format(TempA.Count()) + ' leaf=' + Format(Leaf.GetN()));
    end;
}


codeunit 88728 "NB Owner NestedSingle"
{
    TableNo = "NB Doc";

    var
        Store: Codeunit "NB Store NestedSingle";
        Alias: Codeunit "NB Store NestedSingle";
        Cnt: Integer;

    procedure Prepare(Share: Boolean)
    begin
        Store.Prepare();
        if Share then
            Alias := Store;
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Store.State() + ' cnt=' + Format(Cnt));
    end;
}


codeunit 88729 "NB Store NestedTemp"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        Leaf: Codeunit "NB Temp Leaf";

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        Leaf.Fill();
    end;

    procedure State(): Text
    begin
        exit('a=' + Format(TempA.Count()) + ' leaf=' + Format(Leaf.Rows()));
    end;
}


codeunit 88730 "NB Owner NestedTemp"
{
    TableNo = "NB Doc";

    var
        Store: Codeunit "NB Store NestedTemp";
        Alias: Codeunit "NB Store NestedTemp";
        Cnt: Integer;

    procedure Prepare(Share: Boolean)
    begin
        Store.Prepare();
        if Share then
            Alias := Store;
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Store.State() + ' cnt=' + Format(Cnt));
    end;
}


codeunit 88731 "NB Store NestedShared"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        Leaf: Codeunit "NB Leaf";
        LeafAlias: Codeunit "NB Leaf";

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        LeafAlias := Leaf;
        Leaf.SetN(4);
    end;

    procedure State(): Text
    begin
        exit('a=' + Format(TempA.Count()) + ' leaf=' + Format(Leaf.GetN()));
    end;
}


codeunit 88732 "NB Owner NestedShared"
{
    TableNo = "NB Doc";

    var
        Store: Codeunit "NB Store NestedShared";
        Alias: Codeunit "NB Store NestedShared";
        Cnt: Integer;

    procedure Prepare(Share: Boolean)
    begin
        Store.Prepare();
        if Share then
            Alias := Store;
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Store.State() + ' cnt=' + Format(Cnt));
    end;
}


codeunit 88733 "NB Store Interface" implements "NB Iface"
{
    TableNo = "NB Doc";

    var
        TempA: Record "NB Other" temporary;
        Num: Integer;

    procedure Prepare()
    begin
        TempA.Init();
        TempA.Id := 1;
        TempA.Insert();
        Num := 5;
    end;

    procedure State(): Text
    begin
        exit('a=' + Format(TempA.Count()) + ' num=' + Format(Num));
    end;

    procedure Ping(): Integer
    begin
        exit(1);
    end;
}


codeunit 88734 "NB Owner Interface"
{
    TableNo = "NB Doc";

    var
        Store: Codeunit "NB Store Interface";
        Alias: Codeunit "NB Store Interface";
        Cnt: Integer;

    procedure Prepare(Share: Boolean)
    begin
        Store.Prepare();
        if Share then
            Alias := Store;
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Store.State() + ' cnt=' + Format(Cnt));
    end;
}


codeunit 88735 "NB Plain Owner Base"
{
    var
        Store: Codeunit "NB Store Base";
        Cnt: Integer;

    procedure Prepare()
    begin
        Store.Prepare();
        Cnt := 7;
    end;

    procedure ResetState()
    begin
        ClearAll();
    end;

    procedure State(): Text
    begin
        exit(Store.State() + ' cnt=' + Format(Cnt));
    end;
}


codeunit 88736 "NB ClearAll Tests"
{
    Subtype = Test;

    var
        TestStore: Codeunit "NB Store Base";

    local procedure Expect(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] actual [%2]', Expected, Actual);
    end;

    [Test]
    procedure ClearAll_TableNoOwner_StoreBase()
    var
        Owner: Codeunit "NB Owner Base";
    begin
        Owner.Prepare(false);
        Owner.ResetState();
        Expect(Owner.State(), 'a=1 filt= b=1 line= leaf=0 num=0 flag=No amt=0 cde= lbl=kept cnt=0');
    end;

    [Test]
    procedure ClearAll_TableNoOwner_StoreTempOnly()
    var
        Owner: Codeunit "NB Owner TempOnly";
    begin
        Owner.Prepare(false);
        Owner.ResetState();
        Expect(Owner.State(), 'a=1 filt= cnt=0');
    end;

    [Test]
    procedure ClearAll_TableNoOwner_StoreText()
    var
        Owner: Codeunit "NB Owner Text";
    begin
        Owner.Prepare(false);
        Owner.ResetState();
        Expect(Owner.State(), 'a=1 t= cnt=0');
    end;

    [Test]
    procedure ClearAll_TableNoOwner_StoreManual()
    var
        Owner: Codeunit "NB Owner Manual";
    begin
        Owner.Prepare(false);
        Owner.ResetState();
        Expect(Owner.State(), 'a=1 num=0 cnt=0');
    end;

    [Test]
    procedure ClearAll_TableNoOwner_StoreOption()
    var
        Owner: Codeunit "NB Owner Option";
    begin
        Owner.Prepare(false);
        Owner.ResetState();
        Expect(Owner.State(), 'a=1 opt=A cnt=0');
    end;

    [Test]
    procedure ClearAll_TableNoOwner_StoreTwoTables()
    var
        Owner: Codeunit "NB Owner TwoTables";
    begin
        Owner.Prepare(false);
        Owner.ResetState();
        Expect(Owner.State(), 'a=1 b=1 num=0 cnt=0');
    end;

    [Test]
    procedure ClearAll_TableNoOwner_StoreDbRowRead()
    var
        Owner: Codeunit "NB Owner DbRowRead";
    begin
        Owner.Prepare(false);
        Owner.ResetState();
        Expect(Owner.State(), 'a=1 num=0 cnt=0');
    end;

    [Test]
    procedure ClearAll_TableNoOwner_StoreNestedSingle()
    var
        Owner: Codeunit "NB Owner NestedSingle";
    begin
        Owner.Prepare(false);
        Owner.ResetState();
        Expect(Owner.State(), 'a=1 leaf=4 cnt=0');
    end;

    [Test]
    procedure ClearAll_TableNoOwner_StoreNestedTemp()
    var
        Owner: Codeunit "NB Owner NestedTemp";
    begin
        Owner.Prepare(false);
        Owner.ResetState();
        Expect(Owner.State(), 'a=1 leaf=1 cnt=0');
    end;

    [Test]
    procedure ClearAll_TableNoOwner_StoreNestedShared()
    var
        Owner: Codeunit "NB Owner NestedShared";
    begin
        Owner.Prepare(false);
        Owner.ResetState();
        Expect(Owner.State(), 'a=1 leaf=0 cnt=0');
    end;

    [Test]
    procedure ClearAll_TableNoOwner_StoreInterface()
    var
        Owner: Codeunit "NB Owner Interface";
    begin
        Owner.Prepare(false);
        Owner.ResetState();
        Expect(Owner.State(), 'a=1 num=0 cnt=0');
    end;

    [Test]
    procedure ClearAll_PlainOwner_StoreBase()
    var
        Owner: Codeunit "NB Plain Owner Base";
    begin
        Owner.Prepare();
        Owner.ResetState();
        Expect(Owner.State(), 'a=1 filt= b=1 line= leaf=0 num=0 flag=No amt=0 cde= lbl=kept cnt=0');
    end;

    [Test]
    procedure ClearAll_TableNoOwner_StoreBase_SharedByAlias()
    var
        Owner: Codeunit "NB Owner Base";
    begin
        Owner.Prepare(true);
        Owner.ResetState();
        Expect(Owner.State(), 'a=1 filt= b=1 line= leaf=0 num=0 flag=No amt=0 cde= lbl=kept cnt=0');
    end;

    [Test]
    procedure ClearAll_TestOwner_StoreBase()
    begin
        TestStore.Prepare();
        ClearAll();
        Expect(TestStore.State(), 'a=1 filt= b=1 line= leaf=0 num=0 flag=No amt=0 cde= lbl=kept');
    end;
}


codeunit 88740 "NB Mode"
{
    SingleInstance = true;

    var
        NestedKind: Text;
        EndKind: Text;
        ExtraKind: Text;
        LogText: Text;

    procedure Set(NewNested: Text; NewEnd: Text; NewExtra: Text)
    begin
        NestedKind := NewNested;
        EndKind := NewEnd;
        ExtraKind := NewExtra;
        LogText := '';
    end;

    procedure Nested(): Text
    begin
        exit(NestedKind);
    end;

    procedure OuterEnd(): Text
    begin
        exit(EndKind);
    end;

    procedure Extra(): Text
    begin
        exit(ExtraKind);
    end;

    procedure Add(Line: Text)
    begin
        LogText += Line + ';';
    end;

    procedure Log(): Text
    begin
        exit(LogText);
    end;
}

// The nested run with a record argument: marks through its own variables, then Error('').
codeunit 88741 "NB Inner Rec"
{
    TableNo = "NB Doc";

    var
        DocMarker: Record "NB Doc";

    trigger OnRun()
    var
        Mode: Codeunit "NB Mode";
    begin
        case Mode.Nested() of
            'RecDoc':
                MarkDoc();
            'RecOther', 'RecFiltered', 'RecTemp':
                MarkOther();
            'RecOtherTwo':
                begin
                    MarkOther();
                    MarkThird();
                end;
            'RecDocThenOther':
                begin
                    MarkDoc();
                    MarkOther();
                end;
            'RecOtherThenDoc':
                begin
                    MarkOther();
                    MarkDoc();
                end;
        end;
        Error('');
    end;

    local procedure MarkDoc()
    begin
        DocMarker.Init();
        DocMarker.Id := 0;
        DocMarker.Name := 'nested';
        DocMarker.Insert();
        DocMarker.Consistent(false);
    end;

    local procedure MarkOther()
    var
        Other: Record "NB Other";
    begin
        Other.Init();
        Other.Id := 0;
        Other.Name := 'nested';
        Other.Insert();
        Other.Consistent(false);
    end;

    local procedure MarkThird()
    var
        Third: Record "NB Third";
    begin
        Third.Init();
        Third.Id := 0;
        Third.Name := 'nested';
        Third.Insert();
        Third.Consistent(false);
    end;
}

// The nested run without a record argument.
codeunit 88742 "NB Inner"
{
    trigger OnRun()
    var
        Mode: Codeunit "NB Mode";
        Other: Record "NB Other";
        Doc: Record "NB Doc";
    begin
        if Mode.Nested() = 'NoArgCommit' then
            Commit();
        Other.Init();
        Other.Id := 0;
        Other.Name := 'nested';
        Other.Insert();
        Other.Consistent(false);
        if Mode.Nested() = 'NoArgGetFails' then
            Doc.Get(-1);
        if Mode.Nested() <> 'NoArgSucceeds' then
            Error('');
    end;
}

// A write of the outer run after the nested drop.
codeunit 88749 "NB Writes"
{
    procedure InsertOther()
    var
        Other: Record "NB Other";
    begin
        Other.Init();
        Other.Id := 0;
        Other.Name := 'after';
        Other.Insert();
    end;
}

codeunit 88743 "NB Outer Ignore"
{
    SingleInstance = true;
    TableNo = "NB Doc";

    trigger OnRun()
    var
        Mode: Codeunit "NB Mode";
        Writes: Codeunit "NB Writes";
        Ref: RecordRef;
    begin
        RunNested(Rec);
        if Mode.Extra() = 'Twice' then
            RunNested(Rec);
        if Mode.Extra() = 'CommitAfter' then
            Commit();
        if Mode.Extra() = 'ModifyAfter' then begin
            Rec.Name := 'changed';
            Rec.Modify();
        end;
        if Mode.Extra() = 'DeleteAfter' then
            Rec.Delete();
        if Mode.Extra() = 'InsertAfter' then
            Writes.InsertOther();
        if Mode.Extra() = 'ModifyAllAfter' then
            Rec.ModifyAll(Name, 'changed');
        if Mode.Extra() = 'DeleteAllAfter' then
            Rec.DeleteAll();
        if Mode.Extra() = 'RenameAfter' then
            Rec.Rename(Rec.Id + 1000);
        if Mode.Extra() = 'RefModifyAfter' then begin
            Ref.GetTable(Rec);
            Ref.Field(2).Value := 'changed';
            Ref.Modify();
        end;
        case Mode.OuterEnd() of
            'ErrEmpty':
                Error('');
            'ErrText':
                Error('check failed');
        end;
    end;

    var
        InnerRec: Codeunit "NB Inner Rec";
        Inner: Codeunit "NB Inner";

    [CommitBehavior(CommitBehavior::Ignore)]
    local procedure RunNested(var Doc: Record "NB Doc")
    var
        Mode: Codeunit "NB Mode";
        TempDoc: Record "NB Doc" temporary;
        Ok: Boolean;
    begin
        ClearLastError();
        case true of
            Mode.Nested().StartsWith('NoArg'):
                Ok := Inner.Run();
            Mode.Nested() = 'RecFiltered':
                begin
                    Doc.SetRange(Name, 'doc');
                    Ok := InnerRec.Run(Doc);
                    Doc.Reset();
                end;
            Mode.Nested() = 'RecTemp':
                begin
                    TempDoc := Doc;
                    TempDoc.Insert();
                    Ok := InnerRec.Run(TempDoc);
                end;
            else
                Ok := InnerRec.Run(Doc);
        end;
        Mode.Add('nested=' + Format(Ok) + ' code=' + GetLastErrorCode() + ' text=' + GetLastErrorText());
    end;
}


codeunit 88744 "NB Outer Error"
{
    SingleInstance = true;
    TableNo = "NB Doc";

    trigger OnRun()
    var
        Mode: Codeunit "NB Mode";
        Writes: Codeunit "NB Writes";
    begin
        RunNested(Rec);
        if Mode.Extra() = 'Twice' then
            RunNested(Rec);
        if Mode.Extra() = 'CommitAfter' then
            Commit();
        if Mode.Extra() = 'ModifyAfter' then begin
            Rec.Name := 'changed';
            Rec.Modify();
        end;
        if Mode.Extra() = 'DeleteAfter' then
            Rec.Delete();
        if Mode.Extra() = 'InsertAfter' then
            Writes.InsertOther();
        case Mode.OuterEnd() of
            'ErrEmpty':
                Error('');
            'ErrText':
                Error('check failed');
        end;
    end;

    var
        InnerRec: Codeunit "NB Inner Rec";
        Inner: Codeunit "NB Inner";

    [CommitBehavior(CommitBehavior::Error)]
    local procedure RunNested(var Doc: Record "NB Doc")
    var
        Mode: Codeunit "NB Mode";
        TempDoc: Record "NB Doc" temporary;
        Ok: Boolean;
    begin
        ClearLastError();
        case true of
            Mode.Nested().StartsWith('NoArg'):
                Ok := Inner.Run();
            Mode.Nested() = 'RecFiltered':
                begin
                    Doc.SetRange(Name, 'doc');
                    Ok := InnerRec.Run(Doc);
                    Doc.Reset();
                end;
            Mode.Nested() = 'RecTemp':
                begin
                    TempDoc := Doc;
                    TempDoc.Insert();
                    Ok := InnerRec.Run(TempDoc);
                end;
            else
                Ok := InnerRec.Run(Doc);
        end;
        Mode.Add('nested=' + Format(Ok) + ' code=' + GetLastErrorCode() + ' text=' + GetLastErrorText());
    end;
}


codeunit 88745 "NB Outer Plain"
{
    SingleInstance = true;
    TableNo = "NB Doc";

    trigger OnRun()
    var
        Mode: Codeunit "NB Mode";
        Writes: Codeunit "NB Writes";
    begin
        RunNested(Rec);
        if Mode.Extra() = 'Twice' then
            RunNested(Rec);
        if Mode.Extra() = 'CommitAfter' then
            Commit();
        if Mode.Extra() = 'ModifyAfter' then begin
            Rec.Name := 'changed';
            Rec.Modify();
        end;
        if Mode.Extra() = 'DeleteAfter' then
            Rec.Delete();
        if Mode.Extra() = 'InsertAfter' then
            Writes.InsertOther();
        case Mode.OuterEnd() of
            'ErrEmpty':
                Error('');
            'ErrText':
                Error('check failed');
        end;
    end;

    var
        InnerRec: Codeunit "NB Inner Rec";
        Inner: Codeunit "NB Inner";

    local procedure RunNested(var Doc: Record "NB Doc")
    var
        Mode: Codeunit "NB Mode";
        TempDoc: Record "NB Doc" temporary;
        Ok: Boolean;
    begin
        ClearLastError();
        case true of
            Mode.Nested().StartsWith('NoArg'):
                Ok := Inner.Run();
            Mode.Nested() = 'RecFiltered':
                begin
                    Doc.SetRange(Name, 'doc');
                    Ok := InnerRec.Run(Doc);
                    Doc.Reset();
                end;
            Mode.Nested() = 'RecTemp':
                begin
                    TempDoc := Doc;
                    TempDoc.Insert();
                    Ok := InnerRec.Run(TempDoc);
                end;
            else
                Ok := InnerRec.Run(Doc);
        end;
        Mode.Add('nested=' + Format(Ok) + ' code=' + GetLastErrorCode() + ' text=' + GetLastErrorText());
    end;
}


codeunit 88746 "NB Outer Not Single"
{

    TableNo = "NB Doc";

    trigger OnRun()
    var
        Mode: Codeunit "NB Mode";
    begin
        RunNested(Rec);
        if Mode.Extra() = 'Twice' then
            RunNested(Rec);
        if Mode.Extra() = 'CommitAfter' then
            Commit();
        case Mode.OuterEnd() of
            'ErrEmpty':
                Error('');
            'ErrText':
                Error('check failed');
        end;
    end;

    var
        InnerRec: Codeunit "NB Inner Rec";
        Inner: Codeunit "NB Inner";

    [CommitBehavior(CommitBehavior::Ignore)]
    local procedure RunNested(var Doc: Record "NB Doc")
    var
        Mode: Codeunit "NB Mode";
        TempDoc: Record "NB Doc" temporary;
        Ok: Boolean;
    begin
        ClearLastError();
        case true of
            Mode.Nested().StartsWith('NoArg'):
                Ok := Inner.Run();
            Mode.Nested() = 'RecFiltered':
                begin
                    Doc.SetRange(Name, 'doc');
                    Ok := InnerRec.Run(Doc);
                    Doc.Reset();
                end;
            Mode.Nested() = 'RecTemp':
                begin
                    TempDoc := Doc;
                    TempDoc.Insert();
                    Ok := InnerRec.Run(TempDoc);
                end;
            else
                Ok := InnerRec.Run(Doc);
        end;
        Mode.Add('nested=' + Format(Ok) + ' code=' + GetLastErrorCode() + ' text=' + GetLastErrorText());
    end;
}


codeunit 88747 "NB Scope Caller"
{
    [CommitBehavior(CommitBehavior::Ignore)]
    procedure RunOuter(var Doc: Record "NB Doc"): Boolean
    var
        Outer: Codeunit "NB Outer Ignore";
    begin
        exit(Outer.Run(Doc));
    end;
}

codeunit 88748 "NB Nested Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Initialize(Nested: Text; OuterEnd: Text; Extra: Text)
    var
        Doc: Record "NB Doc";
        Other: Record "NB Other";
        Third: Record "NB Third";
        Mode: Codeunit "NB Mode";
    begin
        Doc.Consistent(true);
        Other.Consistent(true);
        Third.Consistent(true);
        Doc.DeleteAll();
        Other.DeleteAll();
        Third.DeleteAll();
        Doc.Init();
        Doc.Id := 0;
        Doc.Name := 'doc';
        Doc.Insert();
        Commit();
        ClearLastError();
        Mode.Set(Nested, OuterEnd, Extra);
    end;

    local procedure Expect(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected [%1] actual [%2]', Expected, Actual);
    end;

    // The base cell: the nested run returns No, code Dialog, empty text; the outer run ends as the cell says.
    local procedure Cell(Behavior: Text; Nested: Text; OuterEnd: Text; Extra: Text; ExpectOuter: Boolean)
    var
        Doc: Record "NB Doc";
        OuterIgnore: Codeunit "NB Outer Ignore";
        OuterError: Codeunit "NB Outer Error";
        OuterPlain: Codeunit "NB Outer Plain";
        Mode: Codeunit "NB Mode";
        Ok: Boolean;
    begin
        Initialize(Nested, OuterEnd, Extra);
        Doc.FindFirst();
        case Behavior of
            'Ignore':
                Ok := OuterIgnore.Run(Doc);
            'Error':
                Ok := OuterError.Run(Doc);
            'Plain':
                Ok := OuterPlain.Run(Doc);
        end;
        Expect(Format(Ok), Format(ExpectOuter));
        Expect(Mode.Log(), 'nested=No code=Dialog text=;');
        Commit();
    end;

    [Test]
    procedure Nested_Ignore_RecOther_ErrEmpty()
    begin
        Cell('Ignore', 'RecOther', 'ErrEmpty', '', false);
    end;

    [Test]
    procedure Nested_Ignore_RecOther_Ends()
    begin
        Cell('Ignore', 'RecOther', 'Ends', '', true);
    end;

    [Test]
    procedure Nested_Ignore_RecDoc_ErrText()
    begin
        Cell('Ignore', 'RecDoc', 'ErrText', '', false);
    end;

    [Test]
    procedure Nested_Ignore_RecOtherTwo_Ends()
    begin
        Cell('Ignore', 'RecOtherTwo', 'Ends', '', true);
    end;

    [Test]
    procedure Nested_Ignore_NoArg_ErrEmpty()
    begin
        Cell('Ignore', 'NoArg', 'ErrEmpty', '', false);
    end;

    [Test]
    procedure Nested_Plain_RecOther_ErrEmpty()
    begin
        Cell('Plain', 'RecOther', 'ErrEmpty', '', false);
    end;

    [Test]
    procedure Nested_Error_RecOther_Ends()
    begin
        Cell('Error', 'RecOther', 'Ends', '', true);
    end;

    [Test]
    procedure Nested_Error_NoArg_Ends()
    begin
        Cell('Error', 'NoArg', 'Ends', '', true);
    end;

    // Neighbors: the record argument's table marked second, the argument's table first with another mark after it.
    [Test]
    procedure Nested_Ignore_RecOtherThenDoc_ErrEmpty()
    begin
        Cell('Ignore', 'RecOtherThenDoc', 'ErrEmpty', '', false);
    end;

    [Test]
    procedure Nested_Ignore_RecDocThenOther_ErrEmpty()
    begin
        Cell('Ignore', 'RecDocThenOther', 'ErrEmpty', '', false);
    end;

    // The record argument has a filter; it is a temporary record.
    [Test]
    procedure Nested_Ignore_RecFiltered_ErrEmpty()
    begin
        Cell('Ignore', 'RecFiltered', 'ErrEmpty', '', false);
    end;

    [Test]
    procedure Nested_Ignore_RecTemp_ErrEmpty()
    begin
        Cell('Ignore', 'RecTemp', 'ErrEmpty', '', false);
    end;

    // The nested run commits first, fails with another code, or ends normally with a mark held.
    [Test]
    procedure Nested_Plain_NoArgCommit_ErrEmpty()
    begin
        Cell('Plain', 'NoArgCommit', 'ErrEmpty', '', false);
    end;

    // Under CommitBehavior Ignore the Commit does nothing.
    [Test]
    procedure Nested_Ignore_NoArgCommitIgnored_ErrEmpty()
    begin
        Cell('Ignore', 'NoArgCommit', 'ErrEmpty', '', false);
    end;

    [Test]
    procedure Nested_Ignore_NoArgGetFails_ErrEmpty()
    var
        Doc: Record "NB Doc";
        Outer: Codeunit "NB Outer Ignore";
        Mode: Codeunit "NB Mode";
        Ok: Boolean;
    begin
        Initialize('NoArgGetFails', 'ErrEmpty', '');
        Doc.FindFirst();
        Ok := Outer.Run(Doc);
        Expect(Format(Ok), Format(false));
        Expect(Mode.Log(), 'nested=No code=DB:RecordNotFound text=;');
    end;

    [Test]
    procedure Nested_Ignore_NoArgSucceeds_ErrEmpty()
    var
        Doc: Record "NB Doc";
        Outer: Codeunit "NB Outer Ignore";
        Ok: Boolean;
    begin
        Initialize('NoArgSucceeds', 'ErrEmpty', '');
        Doc.FindFirst();
        Ok := Outer.Run(Doc);
        Expect(Format(Ok), Format(false));
    end;

    // The outer run: not SingleInstance, run without a record argument, run under a CommitBehavior scope, a Commit or a
    // second nested run in it.
    [Test]
    procedure Nested_OuterNotSingle_RecOther_ErrEmpty()
    var
        Doc: Record "NB Doc";
        Outer: Codeunit "NB Outer Not Single";
        Ok: Boolean;
    begin
        Initialize('RecOther', 'ErrEmpty', '');
        Doc.FindFirst();
        Ok := Outer.Run(Doc);
        Expect(Format(Ok), Format(false));
    end;

    [Test]
    procedure Nested_OuterNotSingle_RecOther_Ends()
    var
        Doc: Record "NB Doc";
        Outer: Codeunit "NB Outer Not Single";
        Ok: Boolean;
    begin
        Initialize('RecOther', 'Ends', '');
        Doc.FindFirst();
        Ok := Outer.Run(Doc);
        Expect(Format(Ok), Format(true));
    end;

    [Test]
    procedure Nested_OuterWithoutArg_RecOther_ErrEmpty()
    var
        Outer: Codeunit "NB Outer Ignore";
        Ok: Boolean;
    begin
        Initialize('NoArg', 'ErrEmpty', '');
        Ok := Outer.Run();
        Expect(Format(Ok), Format(false));
    end;

    [Test]
    procedure Nested_OuterUnderIgnoreScope_RecOther_ErrEmpty()
    var
        Doc: Record "NB Doc";
        Caller: Codeunit "NB Scope Caller";
        Ok: Boolean;
    begin
        Initialize('RecOther', 'ErrEmpty', '');
        Doc.FindFirst();
        Ok := Caller.RunOuter(Doc);
        Expect(Format(Ok), Format(false));
    end;

    [Test]
    procedure Nested_OuterCommitAfter_RecOther_ErrEmpty()
    begin
        Cell('Ignore', 'RecOther', 'ErrEmpty', 'CommitAfter', false);
    end;

    [Test]
    procedure Nested_OuterTwiceNested_RecOther_ErrEmpty()
    var
        Doc: Record "NB Doc";
        Outer: Codeunit "NB Outer Ignore";
        Ok: Boolean;
    begin
        Initialize('RecOther', 'ErrEmpty', 'Twice');
        Doc.FindFirst();
        Ok := Outer.Run(Doc);
        Expect(Format(Ok), Format(false));
    end;

    [Test]
    procedure Nested_OuterModifyAfter_RecOther_ErrEmpty()
    begin
        Cell('Ignore', 'RecOther', 'ErrEmpty', 'ModifyAfter', false);
    end;

    [Test]
    procedure Nested_OuterModifyAfter_RecOther_Ends()
    begin
        Cell('Ignore', 'RecOther', 'Ends', 'ModifyAfter', true);
    end;

    [Test]
    procedure Nested_OuterDeleteAfter_RecOther_ErrEmpty()
    begin
        Cell('Ignore', 'RecOther', 'ErrEmpty', 'DeleteAfter', false);
    end;

    [Test]
    procedure Nested_OuterDeleteAfter_RecOther_Ends()
    begin
        Cell('Ignore', 'RecOther', 'Ends', 'DeleteAfter', true);
    end;

    [Test]
    procedure Nested_OuterModifyAllAfter_RecOther_ErrEmpty()
    begin
        Cell('Ignore', 'RecOther', 'ErrEmpty', 'ModifyAllAfter', false);
    end;

    [Test]
    procedure Nested_OuterModifyAllAfter_RecOther_Ends()
    begin
        Cell('Ignore', 'RecOther', 'Ends', 'ModifyAllAfter', true);
    end;

    [Test]
    procedure Nested_OuterDeleteAllAfter_RecOther_ErrEmpty()
    begin
        Cell('Ignore', 'RecOther', 'ErrEmpty', 'DeleteAllAfter', false);
    end;

    [Test]
    procedure Nested_OuterDeleteAllAfter_RecOther_Ends()
    begin
        Cell('Ignore', 'RecOther', 'Ends', 'DeleteAllAfter', true);
    end;

    [Test]
    procedure Nested_OuterRenameAfter_RecOther_ErrEmpty()
    begin
        Cell('Ignore', 'RecOther', 'ErrEmpty', 'RenameAfter', false);
    end;

    [Test]
    procedure Nested_OuterRenameAfter_RecOther_Ends()
    begin
        Cell('Ignore', 'RecOther', 'Ends', 'RenameAfter', true);
    end;

    [Test]
    procedure Nested_OuterRecordRefModifyAfter_RecOther_ErrEmpty()
    begin
        Cell('Ignore', 'RecOther', 'ErrEmpty', 'RefModifyAfter', false);
    end;

    [Test]
    procedure Nested_OuterRecordRefModifyAfter_RecOther_Ends()
    begin
        Cell('Ignore', 'RecOther', 'Ends', 'RefModifyAfter', true);
    end;

    // Writes of the outer run after the nested drop, per CommitBehavior of the procedure that holds the call and per
    // nested shape: the cells of corpus PR 2345 measure Insert for Ignore and none, Modify and Delete for Ignore with no
    // argument and for none with the header as argument; every other pair and every write under Error keep main's answer.
    [Test]
    procedure Nested_Ignore_NoArg_ModifyAfter_Ends()
    begin
        Cell('Ignore', 'NoArg', 'Ends', 'ModifyAfter', true);
    end;

    [Test]
    procedure Nested_Ignore_NoArg_DeleteAfter_ErrEmpty()
    begin
        Cell('Ignore', 'NoArg', 'ErrEmpty', 'DeleteAfter', false);
    end;

    [Test]
    procedure Nested_Plain_RecDoc_ModifyAfter_Ends()
    begin
        Cell('Plain', 'RecDoc', 'Ends', 'ModifyAfter', true);
    end;

    [Test]
    procedure Nested_Plain_RecDoc_DeleteAfter_ErrEmpty()
    begin
        Cell('Plain', 'RecDoc', 'ErrEmpty', 'DeleteAfter', false);
    end;

    [Test]
    procedure Nested_Ignore_RecOther_InsertAfter_Ends()
    begin
        Cell('Ignore', 'RecOther', 'Ends', 'InsertAfter', true);
    end;

    [Test]
    procedure Nested_Plain_RecOther_InsertAfter_ErrEmpty()
    begin
        Cell('Plain', 'RecOther', 'ErrEmpty', 'InsertAfter', false);
    end;

    [Test]
    procedure Nested_Ignore_RecDoc_ModifyAfter_Ends()
    begin
        Cell('Ignore', 'RecDoc', 'Ends', 'ModifyAfter', true);
    end;

    [Test]
    procedure Nested_Plain_NoArg_ModifyAfter_Ends()
    begin
        Cell('Plain', 'NoArg', 'Ends', 'ModifyAfter', true);
    end;

    [Test]
    procedure Nested_Plain_RecOther_DeleteAfter_Ends()
    begin
        Cell('Plain', 'RecOther', 'Ends', 'DeleteAfter', true);
    end;

    [Test]
    procedure Nested_Error_NoArg_InsertAfter_Ends()
    begin
        Cell('Error', 'NoArg', 'Ends', 'InsertAfter', true);
    end;

    [Test]
    procedure Nested_Error_NoArg_ModifyAfter_Ends()
    begin
        Cell('Error', 'NoArg', 'Ends', 'ModifyAfter', true);
    end;

    [Test]
    procedure Nested_Error_RecOther_InsertAfter_Ends()
    begin
        Cell('Error', 'RecOther', 'Ends', 'InsertAfter', true);
    end;

    [Test]
    procedure Nested_Error_RecDoc_DeleteAfter_ErrEmpty()
    begin
        Cell('Error', 'RecDoc', 'ErrEmpty', 'DeleteAfter', false);
    end;
}
