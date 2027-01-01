// Neighbors of the arrays whose elements are one object (al-runner issue 10653). Of the cells of corpus PR 2103 and corpus PR 2811
// only the resets of a record, a page, their extensions, a codeunit's owner and a page's source table are
// repeated here, for TextBuilder. The others are chains of measured steps, places the rule must not reach, and shapes that keep main's result.
table 50100 "NSE Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    var
        G: array[2] of TextBuilder;

    procedure FillBase()
    begin
        G[1].Append('b');
    end;

    procedure ReadBase(): Text
    begin
        exit(G[1].ToText() + G[2].ToText());
    end;

    procedure ClearAllInBase()
    begin
        ClearAll();
    end;
}

tableextension 50101 "NSE Row Ext" extends "NSE Row"
{
    var
        G: array[2] of TextBuilder;

    procedure FillExt()
    begin
        G[1].Append('a');
    end;

    procedure ReadExt(I: Integer): Text
    begin
        exit(G[I].ToText());
    end;

    procedure ClearAllInExt()
    begin
        ClearAll();
    end;
}

page 50107 "NSE Card"
{
    PageType = Card;

    var
        G: array[2] of TextBuilder;

    procedure FillBase()
    begin
        G[1].Append('b');
    end;

    procedure ReadBase(): Text
    begin
        exit(G[1].ToText() + G[2].ToText());
    end;

    procedure ClearAllInBase()
    begin
        ClearAll();
    end;
}

pageextension 50108 "NSE Card Ext" extends "NSE Card"
{
    var
        G: array[2] of TextBuilder;

    procedure FillExt()
    begin
        G[1].Append('a');
    end;

    procedure ReadExt(): Text
    begin
        exit(G[1].ToText() + G[2].ToText());
    end;

    procedure ClearAllInExt()
    begin
        ClearAll();
    end;
}

codeunit 50109 "NSE Holder"
{
    var
        G: array[2] of TextBuilder;

    procedure Fill()
    begin
        G[1].Append('a');
    end;

    procedure Read(): Text
    begin
        exit(G[1].ToText() + G[2].ToText());
    end;
}

codeunit 50110 "NSE Owner"
{
    var
        Holder: Codeunit "NSE Holder";

    procedure FillClearAllRead(): Text
    begin
        Holder.Fill();
        ClearAll();
        exit(Holder.Read());
    end;
}

interface "NSE Reads"
{
    procedure ReadSecond(var B: array[2] of TextBuilder): Text;
}

codeunit 50102 "NSE Publisher" implements "NSE Reads"
{
    procedure ReadSecond(var B: array[2] of TextBuilder): Text
    begin
        exit(B[2].ToText());
    end;

    procedure RaiseNotification(N: Notification)
    begin
        OnNotification(N);
    end;

    procedure RaiseArray(B: array[2] of TextBuilder)
    begin
        OnArray(B);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnNotification(N: Notification)
    begin
    end;

    [IntegrationEvent(false, false)]
    local procedure OnArray(B: array[2] of TextBuilder)
    begin
    end;
}

codeunit 50103 "NSE Subscriber"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NSE Publisher", 'OnNotification', '', false, false)]
    local procedure ReplacesTheNotification(N: Notification)
    var
        X: Notification;
    begin
        X.Message := 'x';
        N := X;
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NSE Publisher", 'OnArray', '', false, false)]
    local procedure ClearsAndWrites(B: array[2] of TextBuilder)
    begin
        Clear(B);
        B[2].Append('b');
    end;
}

codeunit 50104 "NSE Shared Tests"
{
    Subtype = Test;

    var
        Runs: Integer;

    [Test]
    procedure Interface_VarArray_ReadsTheSharedObject()
    var
        Publisher: Codeunit "NSE Publisher";
        Reads: Interface "NSE Reads";
        B: array[2] of TextBuilder;
    begin
        B[1].Append('a');
        Reads := Publisher;
        AreEqual('a', Reads.ReadSecond(B));
    end;

    [Test]
    procedure Event_ByValueArray_SubscriberClearsAndWrites()
    var
        Publisher: Codeunit "NSE Publisher";
        Subscriber: Codeunit "NSE Subscriber";
        B: array[2] of TextBuilder;
    begin
        BindSubscription(Subscriber);
        B[1].Append('a');
        Publisher.RaiseArray(B);
        AreEqual('ab', B[1].ToText());
    end;

    [Test]
    procedure Event_ByValueNotification_SubscriberAssigns()
    var
        Publisher: Codeunit "NSE Publisher";
        Subscriber: Codeunit "NSE Subscriber";
        N: Notification;
    begin
        BindSubscription(Subscriber);
        N.Message := 'a';
        Publisher.RaiseNotification(N);
        AreEqual('x', N.Message);
    end;

    [Test]
    procedure ThreeDimensions_RowCleared()
    var
        M: array[2, 2, 2] of TextBuilder;
        X: TextBuilder;
    begin
        M[1, 1, 1].Append('a');
        X.Append('x');
        M[2, 1, 2] := X;
        M[1, 2, 1] := X;
        Clear(M[2]);
        AreEqual('a', M[2, 1, 2].ToText());
        AreEqual('x', M[1, 2, 1].ToText());
    end;

    [Test]
    procedure SelfAssignment_KeepsTheSharedObject()
    var
        B: array[2] of Notification;
    begin
        B[1].Message := 'a';
        B[2] := B[1];
        B[1] := B[1];
        B[2].Message := 'b';
        AreEqual('b', B[1].Message);
    end;

    [Test]
    procedure VariantHoldsNotification_VariableCleared()
    var
        N: Notification;
        Z: Notification;
        V: Variant;
    begin
        N.Message := 'a';
        V := N;
        Clear(N);
        Z := V;
        AreEqual('', Z.Message);
    end;

    [Test]
    [HandlerFunctions('OneNotification')]
    procedure Send_ThroughTheOtherElement()
    var
        B: array[2] of Notification;
    begin
        B[1].Message := 'sent';
        B[2].Send();
    end;

    [SendNotificationHandler]
    procedure OneNotification(var N: Notification): Boolean
    begin
        AreEqual('sent', N.Message);
        exit(true);
    end;

    [Test]
    procedure Error_OfAnotherElement()
    var
        B: array[2] of ErrorInfo;
    begin
        B[1].Message := 'raised';
        asserterror Error(B[2]);
        AreEqual('raised', GetLastErrorText());
    end;

    [Test]
    procedure Clear_IndexCall_RunsOnce()
    var
        B: array[3] of TextBuilder;
        M: array[3, 2] of TextBuilder;
    begin
        Runs := 0;
        Clear(B[NextIndex()]);
        Clear(M[NextIndex()]);
        AreEqual('2', Format(Runs));
    end;

    local procedure NextIndex(): Integer
    begin
        Runs += 1;
        exit(Runs);
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;
}

codeunit 50105 "NSE Unchanged Tests"
{
    Subtype = Test;

    [Test]
    procedure TwoVariables_AssignedTextBuilder_IsShared()
    var
        X: TextBuilder;
        Y: TextBuilder;
    begin
        X.Append('a');
        Y := X;
        Y.Append('b');
        AreEqual('ab', X.ToText());
    end;

    [Test]
    procedure TwoVariables_AssignedNotification_IsACopy()
    var
        X: Notification;
        Y: Notification;
    begin
        X.Message := 'a';
        Y := X;
        Y.Message := 'b';
        AreEqual('a', X.Message);
        Clear(X);
        AreEqual('b', Y.Message);
    end;

    [Test]
    procedure ArrayOfVariant_KeepsOneValueEach()
    var
        X: TextBuilder;
        Y: TextBuilder;
        V: array[2] of Variant;
    begin
        X.Append('a');
        V[1] := X;
        Clear(V[1]);
        AreEqual('a', X.ToText());
        V[1] := X;
        Y := V[1];
        AreEqual('a', Y.ToText());
    end;

    [Test]
    procedure ArrayOfJsonObject_KeepsAnObjectEach()
    var
        J: array[2] of JsonObject;
    begin
        J[1].Add('k', 1);
        AreEqual('No', Format(J[2].Contains('k')));
    end;

    [Test]
    procedure ArrayOfXmlElement_AssignedElements()
    var
        E: array[2] of XmlElement;
    begin
        E[1] := XmlElement.Create('a');
        E[2] := XmlElement.Create('b');
        AreEqual('a', E[1].Name);
        AreEqual('b', E[2].Name);
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;
}

codeunit 50106 "NSE Extension Tests"
{
    Subtype = Test;

    [Test]
    procedure TableExtension_SharesTheObject()
    var
        Row: Record "NSE Row";
    begin
        Row.FillExt();
        if Row.ReadExt(2) <> 'a' then
            Error('got %1', Row.ReadExt(2));
    end;

    [Test]
    procedure ClearAll_InTableExtension_KeepsBoth()
    var
        Row: Record "NSE Row";
    begin
        Row.FillBase();
        Row.FillExt();
        Row.ClearAllInExt();
        AreEqual('bb', Row.ReadBase());
        AreEqual('aa', Row.ReadExt(1) + Row.ReadExt(2));
    end;

    [Test]
    procedure ClearAll_InTable_KeepsBoth()
    var
        Row: Record "NSE Row";
    begin
        Row.FillBase();
        Row.FillExt();
        Row.ClearAllInBase();
        AreEqual('bb', Row.ReadBase());
        AreEqual('aa', Row.ReadExt(1) + Row.ReadExt(2));
    end;

    [Test]
    procedure ClearRecord_KeepsBoth()
    var
        Row: Record "NSE Row";
    begin
        Row.FillBase();
        Row.FillExt();
        Clear(Row);
        AreEqual('bb', Row.ReadBase());
        AreEqual('aa', Row.ReadExt(1) + Row.ReadExt(2));
    end;

    [Test]
    procedure ResetRecord_KeepsBoth()
    var
        Row: Record "NSE Row";
    begin
        Row.FillBase();
        Row.FillExt();
        Row.Reset();
        AreEqual('bb', Row.ReadBase());
        AreEqual('aa', Row.ReadExt(1) + Row.ReadExt(2));
    end;

    [Test]
    procedure ClearAll_InPageExtension_KeepsBoth()
    var
        Card: Page "NSE Card";
    begin
        Card.FillBase();
        Card.FillExt();
        Card.ClearAllInExt();
        AreEqual('bb', Card.ReadBase());
        AreEqual('aa', Card.ReadExt());
    end;

    [Test]
    procedure ClearAll_InPage_KeepsBoth()
    var
        Card: Page "NSE Card";
    begin
        Card.FillBase();
        Card.FillExt();
        Card.ClearAllInBase();
        AreEqual('bb', Card.ReadBase());
        AreEqual('aa', Card.ReadExt());
    end;

    [Test]
    procedure ClearAll_InOwner_KeepsTheObject()
    var
        Owner: Codeunit "NSE Owner";
    begin
        AreEqual('aa', Owner.FillClearAllRead());
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;
}

// A page resets the globals of its source table before it validates or saves the record: the arrays of the table keep their object.
table 50111 "NSE Paged"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Payload; Integer)
        {
            trigger OnValidate()
            begin
                SeenInValidate := '<' + ReadArray() + '>';
            end;
        }
        field(3; SeenInValidate; Text[50]) { }
        field(4; SeenInSave; Text[50]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    var
        G: array[2] of TextBuilder;

    trigger OnInsert()
    begin
        SeenInSave := '<' + ReadArray() + '>';
    end;

    trigger OnModify()
    begin
        SeenInSave := '<' + ReadArray() + '>';
    end;

    procedure FillArray()
    begin
        G[1].Append('a');
    end;

    procedure ReadArray(): Text
    begin
        exit(G[1].ToText() + G[2].ToText());
    end;
}

page 50112 "NSE Paged Card"
{
    PageType = Card;
    SourceTable = "NSE Paged";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
            field(Payload; Rec.Payload) { }
            field(Shown; Shown) { }
        }
    }
    actions
    {
        area(Processing)
        {
            action(Fill)
            {
                trigger OnAction()
                begin
                    Rec.FillArray();
                end;
            }
            action(Show)
            {
                trigger OnAction()
                begin
                    Shown := '<' + Rec.ReadArray() + '>';
                end;
            }
            action(FillAndSetKey)
            {
                trigger OnAction()
                begin
                    Rec.FillArray();
                    Rec.Id := 9;
                end;
            }
        }
    }

    var
        Shown: Text;
}

codeunit 50113 "NSE Page Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure ActionOnly_KeepsTheArray()
    var
        Card: TestPage "NSE Paged Card";
    begin
        Open(Card);
        Card.Fill.Invoke();
        Card.Show.Invoke();
        AreEqual('<aa>', Card.Shown.Value());
        Card.Close();
    end;

    [Test]
    procedure SetValue_KeepsTheObject()
    var
        Row: Record "NSE Paged";
        Card: TestPage "NSE Paged Card";
    begin
        Open(Card);
        Card.Fill.Invoke();
        Card.Payload.SetValue(5);
        Card.Show.Invoke();
        AreEqual('<aa>', Card.Shown.Value());
        Card.Close();
        Row.Get(1);
        AreEqual('<aa>', Row.SeenInValidate);
        AreEqual('<aa>', Row.SeenInSave);
    end;

    [Test]
    procedure SaveAfterFill_KeepsTheObject()
    var
        Row: Record "NSE Paged";
        Card: TestPage "NSE Paged Card";
    begin
        Open(Card);
        Card.Payload.SetValue(5);
        Card.Fill.Invoke();
        Card.Payload.SetValue(6);
        Card.Fill.Invoke();
        Card.Close();
        Row.Get(1);
        AreEqual('<aa>', Row.SeenInSave);
    end;

    [Test]
    procedure NewRow_KeySetByAction_KeepsTheObject()
    var
        Row: Record "NSE Paged";
        Card: TestPage "NSE Paged Card";
    begin
        Row.DeleteAll();
        Card.OpenNew();
        Card.FillAndSetKey.Invoke();
        Card.Close();
        Row.Get(9);
        AreEqual('<aa>', Row.SeenInSave);
    end;

    [Test]
    procedure NewRow_KeyTyped_IsStoredBeforeTheFill()
    var
        Row: Record "NSE Paged";
        Card: TestPage "NSE Paged Card";
    begin
        Row.DeleteAll();
        Card.OpenNew();
        Card.Id.SetValue(8);
        Card.Fill.Invoke();
        Card.Show.Invoke();
        Card.Close();
        Row.Get(8);
        AreEqual('<>', Row.SeenInSave);
    end;

    local procedure Open(var Card: TestPage "NSE Paged Card")
    var
        Row: Record "NSE Paged";
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Card.OpenEdit();
        Card.GoToKey(1);
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;
}

// The object that is reset holds the codeunit with the array, further down or through another holder.
interface "NSE Fills"
{
    procedure Fill();
    procedure Read(): Text;
}

codeunit 50114 "NSE Arrays" implements "NSE Fills"
{
    var
        G: array[2] of TextBuilder;

    procedure Fill()
    begin
        G[1].Append('a');
    end;

    procedure Read(): Text
    begin
        exit('<' + G[1].ToText() + G[2].ToText() + '>');
    end;
}

codeunit 50115 "NSE Mid"
{
    var
        Held: Codeunit "NSE Arrays";

    procedure Fill()
    begin
        Held.Fill();
    end;

    procedure Read(): Text
    begin
        exit(Held.Read());
    end;
}

codeunit 50116 "NSE Top"
{
    var
        Mid: Codeunit "NSE Mid";
        ByInterface: Interface "NSE Fills";
        Items: array[2] of Codeunit "NSE Arrays";
        Row: Record "NSE Row";
        Card: Page "NSE Card";

    procedure FillClearAllRead(): Text
    begin
        NewInterface();
        Mid.Fill();
        ByInterface.Fill();
        Items[2].Fill();
        Row.FillBase();
        Card.FillBase();
        ClearAll();
        exit(Mid.Read() + ByInterface.Read() + Items[2].Read() + '<' + Row.ReadBase() + '><' + Card.ReadBase() + '>');
    end;

    local procedure NewInterface()
    var
        NewArrays: Codeunit "NSE Arrays";
    begin
        ByInterface := NewArrays;
    end;
}

codeunit 50117 "NSE Self Held"
{
    SingleInstance = true;

    var
        Me: Codeunit "NSE Self Held";
        Runs: Integer;

    procedure HoldSelfAndClearAll(): Integer
    begin
        Me := this;
        Runs := 7;
        ClearAll();
        exit(Runs);
    end;
}

codeunit 50118 "NSE Self Held Array"
{
    SingleInstance = true;

    var
        Me: Codeunit "NSE Self Held Array";
        G: array[2] of TextBuilder;

    procedure HoldSelfAndClearAll(): Text
    begin
        Me := this;
        G[1].Append('a');
        ClearAll();
        exit(G[2].ToText() + Me.Read());
    end;

    procedure Read(): Text
    begin
        exit(G[2].ToText());
    end;
}

codeunit 50119 "NSE Holder Tests"
{
    Subtype = Test;

    [Test]
    procedure ClearAll_HoldersFurtherDown_KeepTheObject()
    var
        Top: Codeunit "NSE Top";
        Result: Text;
    begin
        Result := Top.FillClearAllRead();
        if Result <> '<aa><aa><aa><bb><>' then
            Error('got %1', Result);
    end;

    [Test]
    procedure ClearAll_SingleInstanceHoldsItself()
    var
        SelfHeld: Codeunit "NSE Self Held";
    begin
        if SelfHeld.HoldSelfAndClearAll() <> 0 then
            Error('the global was not reset');
    end;

    [Test]
    procedure ClearAll_SingleInstanceHoldsItself_KeepsTheObject()
    var
        SelfHeld: Codeunit "NSE Self Held Array";
        Result: Text;
    begin
        Result := SelfHeld.HoldSelfAndClearAll();
        if Result <> 'aa' then
            Error('got %1', Result);
    end;
}

// A second variable on the held codeunit, and temporary rows beside the array.
codeunit 50120 "NSE Shared Store"
{
    var
        G: array[2] of TextBuilder;
        Rows: Record "NSE Row" temporary;
        Counter: Integer;

    procedure Fill()
    begin
        G[1].Append('a');
        Counter := 7;
        Rows.Id := 1;
        Rows.Insert();
    end;

    procedure Read(): Text
    begin
        exit(G[2].ToText() + Format(Counter) + Format(Rows.Count()));
    end;
}

table 50121 "NSE Store Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    var
        Store: Codeunit "NSE Shared Store";

    procedure Hand(var H: Codeunit "NSE Shared Store")
    begin
        H := Store;
    end;

    procedure Read(): Text
    begin
        exit(Store.Read());
    end;
}

codeunit 50122 "NSE Second Variable Tests"
{
    Subtype = Test;

    [Test]
    procedure ClearRecord_SecondVariableSeesTheReset()
    var
        Row: Record "NSE Store Row";
        Second: Codeunit "NSE Shared Store";
    begin
        Row.Hand(Second);
        Second.Fill();
        Clear(Row);
        AreEqual('a01', Second.Read());
        AreEqual('a01', Row.Read());
    end;

    [Test]
    procedure ResetRecord_SecondVariableSeesTheReset()
    var
        Row: Record "NSE Store Row";
        Second: Codeunit "NSE Shared Store";
    begin
        Row.Hand(Second);
        Second.Fill();
        Row.Reset();
        AreEqual('a01', Second.Read());
        AreEqual('a01', Row.Read());
    end;

    [Test]
    procedure ClearAll_SharedCodeunitWithARecordHolder_KeepsTheObject()
    var
        Owner: Codeunit "NSE Two Holders";
    begin
        // Both variables read the array's object after ClearAll (cells of corpus PR 2811, record holder and second variable).
        AreEqual('ax|aa|aa', Owner.FillClearAllRead());
    end;

    local procedure AreEqual(Expected: Text; Actual: Text)
    begin
        if Expected <> Actual then
            Error('expected %1, got %2', Expected, Actual);
    end;
}

// A held codeunit that reaches the array through a record, shared by a second variable.
table 50129 "NSE Array Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    var
        G: array[2] of TextBuilder;

    procedure Fill()
    var
        X: TextBuilder;
    begin
        G[1].Append('a');
        X.Append('x');
        G[2] := X;
    end;

    procedure Read(): Text
    begin
        exit(G[1].ToText() + G[2].ToText());
    end;
}

codeunit 50130 "NSE Record Holder"
{
    var
        R: Record "NSE Array Row";

    procedure Fill()
    begin
        R.Fill();
    end;

    procedure Read(): Text
    begin
        exit(R.Read());
    end;
}

codeunit 50131 "NSE Two Holders"
{
    var
        Store: Codeunit "NSE Record Holder";
        Store2: Codeunit "NSE Record Holder";

    procedure FillClearAllRead() Result: Text
    begin
        Store.Fill();
        Store2 := Store;
        Result := Store.Read();
        ClearAll();
        Result += '|' + Store.Read() + '|' + Store2.Read();
    end;
}

// A page resets a copy of what the table holds: also a codeunit nobody called yet is a new one there.
codeunit 50123 "NSE Counter"
{
    var
        N: Integer;

    procedure SetTo(V: Integer)
    begin
        N := V;
    end;

    procedure Value(): Integer
    begin
        exit(N);
    end;
}

codeunit 50124 "NSE Inner Store"
{
    var
        G: array[2] of TextBuilder;
        Inner: Codeunit "NSE Counter";

    procedure Fill()
    begin
        G[1].Append('a');
    end;

    procedure SetInner(V: Integer)
    begin
        Inner.SetTo(V);
    end;

    procedure Read(): Text
    begin
        exit(G[2].ToText() + Format(Inner.Value()));
    end;
}

codeunit 50125 "NSE Stash"
{
    SingleInstance = true;

    var
        Kept: Codeunit "NSE Inner Store";

    procedure Keep(H: Codeunit "NSE Inner Store")
    begin
        Kept := H;
    end;

    procedure SetInner(V: Integer)
    begin
        Kept.SetInner(V);
    end;
}

table 50126 "NSE Inner Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Step; Integer) { }
        field(3; Seen; Integer) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    var
        Store: Codeunit "NSE Inner Store";
        G: array[2] of TextBuilder;
        N: Integer;

    trigger OnModify()
    begin
        case Step of
            1:
                begin
                    xRec.SetCounter(7);
                    ClearAll();
                end;
            2:
                Seen := xRec.GetCounter();
        end;
    end;

    procedure SetCounter(V: Integer)
    begin
        N := V;
        G[1].Append('a');
    end;

    procedure GetCounter(): Integer
    begin
        exit(N);
    end;

    procedure FillAndKeep()
    var
        Stash: Codeunit "NSE Stash";
    begin
        Store.Fill();
        Stash.Keep(Store);
    end;

    procedure ReadStore(): Text
    begin
        exit(Store.Read());
    end;
}

page 50127 "NSE Inner Card"
{
    PageType = Card;
    SourceTable = "NSE Inner Row";

    layout
    {
        area(Content)
        {
            field(Seen; Rec.Seen) { }
            field(Shown; Shown) { }
        }
    }
    actions
    {
        area(Processing)
        {
            action(FillAndKeep)
            {
                trigger OnAction()
                begin
                    Rec.FillAndKeep();
                end;
            }
            action(Show)
            {
                trigger OnAction()
                begin
                    Shown := Rec.ReadStore();
                end;
            }
        }
    }

    var
        Shown: Text;
}

codeunit 50128 "NSE Copy Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure XRecGlobals_StayAfterClearAllInOnModify()
    var
        Row: Record "NSE Inner Row";
    begin
        NewRow(Row);
        Row.Step := 1;
        Row.Modify(true);
        Row.Step := 2;
        Row.Modify(true);
        if Row.Seen <> 7 then
            Error('got %1', Row.Seen);
    end;

    [Test]
    procedure PageSetValue_UnusedCodeunitIsNotShared()
    var
        Row: Record "NSE Inner Row";
        Stash: Codeunit "NSE Stash";
        Card: TestPage "NSE Inner Card";
    begin
        NewRow(Row);
        Card.OpenEdit();
        Card.GoToKey(1);
        Card.FillAndKeep.Invoke();
        Card.Seen.SetValue(5);
        Stash.SetInner(7);
        Card.Show.Invoke();
        if Card.Shown.Value() <> 'a0' then
            Error('got %1', Card.Shown.Value());
        Card.Close();
    end;

    local procedure NewRow(var Row: Record "NSE Inner Row")
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
    end;
}
