// Who else holds the empty Blob while the variable moves to another key and writes it: open streams, a RecordRef, records of
// pages, reports, other codeunits and subscribers, Variants, codeunits in a List and a Dictionary.
codeunit 78713 "NEB Holder Lib"
{
    procedure InsertEmpty(var R: Record "NEB Row" temporary; Count: Integer)
    var
        i: Integer;
    begin
        for i := 1 to Count do begin
            R.Key1 := i;
            R.Insert();
        end;
    end;

    procedure Write(var R: Record "NEB Row" temporary; T: Text)
    var
        O: OutStream;
    begin
        R.Data.CreateOutStream(O, TextEncoding::UTF8);
        O.WriteText(T);
    end;

    // The rows 1 to Last in order: '-' no row, '0' a row without a Blob value, else the text of its Blob.
    procedure Rows(var R: Record "NEB Row" temporary; Last: Integer) Result: Text
    var
        K: Integer;
    begin
        for K := 1 to Last do
            if not R.Get(K) then
                Result += '-'
            else begin
                R.CalcFields(Data);
                Result += InHand(R);
            end;
    end;

    procedure InHand(var R: Record "NEB Row" temporary) Result: Text
    var
        I: InStream;
    begin
        if not R.Data.HasValue() then
            exit('0');
        R.Data.CreateInStream(I, TextEncoding::UTF8);
        I.ReadText(Result);
    end;

    // The same rows, read through a RecordRef on the table.
    procedure RefRows(var RecRef: RecordRef) Result: Text
    var
        Seen: Record "NEB Row" temporary;
        FldRef: FieldRef;
    begin
        if not RecRef.FindSet() then
            exit('-');
        repeat
            FldRef := RecRef.Field(2);
            FldRef.CalcField();
            RecRef.SetTable(Seen);
            Result += InHand(Seen);
        until RecRef.Next() = 0;
    end;

    procedure Same(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    procedure MoveAndWrite(var R: Record "NEB Row" temporary)
    begin
        R.Key1 := 4;
        Write(R, 'X');
    end;

    // The Blob in the hand of the other holder, then the rows.
    procedure After(var Held: Record "NEB Row" temporary; var R: Record "NEB Row" temporary) Result: Text
    begin
        Result := 'H=' + InHand(Held);
        R.Insert();
        Result += ' R=' + Rows(R, 4);
    end;

    // The whole cell on one record: three empty rows, the key moved, the write, the Insert.
    procedure WriteRow4(var R: Record "NEB Row" temporary)
    begin
        InsertEmpty(R, 3);
        MoveAndWrite(R);
        R.Insert();
    end;
}

// Its record is a copy, or shares the table of the record handed in.
page 78714 "NEB Temp Page"
{
    SourceTable = "NEB Row";
    SourceTableTemporary = true;
    PageType = List;
    layout { area(Content) { repeater(G) { field(Key1; Rec.Key1) { ApplicationArea = All; } } } }

    var
        Lib: Codeunit "NEB Holder Lib";

    procedure KeepCopy(var R: Record "NEB Row" temporary)
    begin
        Rec := R;
    end;

    procedure ShareRow1(var R: Record "NEB Row" temporary)
    begin
        Rec.Copy(R, true);
        Rec.Get(1);
    end;

    procedure InHand(): Text
    begin
        exit(Lib.InHand(Rec));
    end;

    procedure WriteOwn(): Text
    begin
        Lib.WriteRow4(Rec);
        exit(Lib.Rows(Rec, 4));
    end;

    // The write in the page itself, not through a parameter.
    procedure WriteOwnInPlace(): Text
    var
        O: OutStream;
    begin
        Lib.InsertEmpty(Rec, 3);
        Rec.Key1 := 4;
        Rec.Data.CreateOutStream(O, TextEncoding::UTF8);
        O.WriteText('X');
        Rec.Insert();
        exit(Lib.Rows(Rec, 4));
    end;
}

// Its record is the one handed to Page.RunModal.
page 78715 "NEB Handed Page"
{
    SourceTable = "NEB Row";
    PageType = List;
    layout { area(Content) { repeater(G) { field(Key1; Rec.Key1) { ApplicationArea = All; } } } }

    trigger OnOpenPage()
    var
        Lib: Codeunit "NEB Holder Lib";
        Keep: Codeunit "NEB Keep";
    begin
        if Keep.PageWrites() then
            Lib.WriteRow4(Rec)
        else
            Keep.WriteSource();
    end;
}

report 78716 "NEB Item Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Item; "NEB Row")
        {
            UseTemporary = true;

            trigger OnPreDataItem()
            begin
                if FillInRun then
                    Lib.WriteRow4(Item);
            end;

            trigger OnAfterGetRecord()
            begin
                Item.CalcFields(Data);
                Seen += Lib.InHand(Item);
            end;
        }
    }

    var
        Lib: Codeunit "NEB Holder Lib";
        FillInRun: Boolean;
        Seen: Text;

    procedure SetFillInRun()
    begin
        FillInRun := true;
    end;

    procedure SeenRows(): Text
    begin
        exit(Seen);
    end;

    procedure KeepCopy(var R: Record "NEB Row" temporary)
    begin
        Item := R;
    end;

    procedure ShareRow1(var R: Record "NEB Row" temporary)
    begin
        Item.Copy(R, true);
        Item.Get(1);
    end;

    procedure InHand(): Text
    begin
        exit(Lib.InHand(Item));
    end;

    procedure WriteOwnInPlace(): Text
    var
        O: OutStream;
    begin
        Lib.InsertEmpty(Item, 3);
        Item.Key1 := 4;
        Item.Data.CreateOutStream(O, TextEncoding::UTF8);
        O.WriteText('X');
        Item.Insert();
        exit(Lib.Rows(Item, 4));
    end;
}

// Global holders of another codeunit.
codeunit 78717 "NEB Keep"
{
    SingleInstance = true;

    var
        KeptRec: Record "NEB Row" temporary;
        Source: Record "NEB Row" temporary;
        Lib: Codeunit "NEB Holder Lib";
        KeptVariant: Variant;
        KeptStream: InStream;
        PageShouldWrite: Boolean;

    procedure KeepRecord(var R: Record "NEB Row" temporary)
    begin
        KeptRec := R;
    end;

    procedure ShareRow1(var R: Record "NEB Row" temporary)
    begin
        KeptRec.Copy(R, true);
        KeptRec.Get(1);
    end;

    procedure RecordInHand(): Text
    begin
        exit(Lib.InHand(KeptRec));
    end;

    procedure KeepVariant(V: Variant)
    begin
        KeptVariant := V;
    end;

    procedure VariantInHand(): Text
    var
        R: Record "NEB Row" temporary;
    begin
        R := KeptVariant;
        exit(Lib.InHand(R));
    end;

    procedure KeepStream(var R: Record "NEB Row" temporary)
    begin
        R.Data.CreateInStream(KeptStream, TextEncoding::UTF8);
    end;

    procedure StreamText() T: Text
    begin
        KeptStream.ReadText(T);
    end;

    procedure WriteOwn(): Text
    var
        O: OutStream;
    begin
        KeptRec.Reset();
        KeptRec.DeleteAll();
        Clear(KeptRec);
        Lib.InsertEmpty(KeptRec, 3);
        KeptRec.Key1 := 4;
        KeptRec.Data.CreateOutStream(O, TextEncoding::UTF8);
        O.WriteText('X');
        KeptRec.Insert();
        exit(Lib.Rows(KeptRec, 4));
    end;

    procedure SetPageWrites(Value: Boolean)
    begin
        PageShouldWrite := Value;
    end;

    procedure PageWrites(): Boolean
    begin
        exit(PageShouldWrite);
    end;

    // Three empty rows in the source; the page opened on it lets this variable write row 4, not its own.
    procedure RunPageOnSource(): Text
    begin
        Source.Reset();
        Source.DeleteAll();
        Clear(Source);
        Lib.InsertEmpty(Source, 3);
        Page.RunModal(Page::"NEB Handed Page", Source);
        exit(Lib.Rows(Source, 4));
    end;

    procedure WriteSource()
    begin
        Lib.MoveAndWrite(Source);
        Source.Insert();
    end;
}

// No SingleInstance: its instance is the holder.
codeunit 78718 "NEB Box"
{
    var
        Kept: Record "NEB Row" temporary;
        Lib: Codeunit "NEB Holder Lib";

    procedure Keep(var R: Record "NEB Row" temporary)
    begin
        Kept := R;
    end;

    procedure InHand(): Text
    begin
        exit(Lib.InHand(Kept));
    end;
}

codeunit 78719 "NEB Events"
{
    [IntegrationEvent(false, false)]
    procedure OnHandOver(var R: Record "NEB Row" temporary; var Result: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnHandOverWithCopy(var R: Record "NEB Row" temporary; Held: Record "NEB Row" temporary; var Result: Text)
    begin
    end;

    [IntegrationEvent(false, false)]
    procedure OnKeep(R: Record "NEB Row" temporary)
    begin
    end;
}

codeunit 78720 "NEB Subscribers"
{
    var
        Lib: Codeunit "NEB Holder Lib";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NEB Events", 'OnHandOver', '', false, false)]
    local procedure WritesThroughVar(var R: Record "NEB Row" temporary; var Result: Text)
    begin
        Lib.MoveAndWrite(R);
        R.Insert();
        Result := Lib.Rows(R, 4);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NEB Events", 'OnHandOverWithCopy', '', false, false)]
    local procedure WritesBesideTheCopy(var R: Record "NEB Row" temporary; Held: Record "NEB Row" temporary; var Result: Text)
    begin
        Lib.MoveAndWrite(R);
        Result := Lib.After(Held, R);
    end;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"NEB Events", 'OnKeep', '', false, false)]
    local procedure KeepsTheCopy(R: Record "NEB Row" temporary)
    var
        Keep: Codeunit "NEB Keep";
    begin
        Keep.KeepRecord(R);
    end;
}

codeunit 78721 "NEB More Holders"
{
    Subtype = Test;

    var
        Lib: Codeunit "NEB Holder Lib";

    [Test]
    procedure PageRecordCopy()
    begin
        Lib.Same(PageRecordCopyCell(), 'H=0 R=000X');
    end;

    local procedure PageRecordCopyCell(): Text
    var
        R: Record "NEB Row" temporary;
        P: Page "NEB Temp Page";
    begin
        Lib.InsertEmpty(R, 3);
        P.KeepCopy(R);
        Lib.MoveAndWrite(R);
        exit('H=' + P.InHand() + ' R=' + Finish(R));
    end;

    [Test]
    procedure PageRecordShared()
    begin
        Lib.Same(PageRecordSharedCell(), 'H=0 R=000X');
    end;

    local procedure PageRecordSharedCell(): Text
    var
        R: Record "NEB Row" temporary;
        P: Page "NEB Temp Page";
    begin
        Lib.InsertEmpty(R, 3);
        P.ShareRow1(R);
        Lib.MoveAndWrite(R);
        exit('H=' + P.InHand() + ' R=' + Finish(R));
    end;

    [Test]
    procedure PageRecordWrites()
    begin
        Lib.Same(PageRecordWritesCell(), '000X');
    end;

    local procedure PageRecordWritesCell(): Text
    var
        P: Page "NEB Temp Page";
    begin
        exit(P.WriteOwn());
    end;

    [Test]
    procedure PageRecordWritesInPlace()
    begin
        Lib.Same(PageRecordWritesInPlaceCell(), '000X');
    end;

    local procedure PageRecordWritesInPlaceCell(): Text
    var
        P: Page "NEB Temp Page";
    begin
        exit(P.WriteOwnInPlace());
    end;

    [Test]
    [HandlerFunctions('CloseHandedPage')]
    procedure HandedPageRecordWrites()
    begin
        Lib.Same(HandedPageRecordWritesCell(), '000X');
    end;

    local procedure HandedPageRecordWritesCell(): Text
    var
        R: Record "NEB Row" temporary;
        Keep: Codeunit "NEB Keep";
    begin
        Keep.SetPageWrites(true);
        Page.RunModal(Page::"NEB Handed Page", R);
        exit(Lib.Rows(R, 4));
    end;

    [Test]
    [HandlerFunctions('CloseHandedPage')]
    procedure HandedPageOpenWhileSourceWrites()
    begin
        Lib.Same(HandedPageOpenWhileSourceWritesCell(), '000X');
    end;

    local procedure HandedPageOpenWhileSourceWritesCell(): Text
    var
        Keep: Codeunit "NEB Keep";
    begin
        Keep.SetPageWrites(false);
        exit(Keep.RunPageOnSource());
    end;

    [Test]
    procedure ReportItemCopy()
    begin
        Lib.Same(ReportItemCopyCell(), 'H=0 R=000X');
    end;

    local procedure ReportItemCopyCell(): Text
    var
        R: Record "NEB Row" temporary;
        Rep: Report "NEB Item Report";
    begin
        Lib.InsertEmpty(R, 3);
        Rep.KeepCopy(R);
        Lib.MoveAndWrite(R);
        exit('H=' + Rep.InHand() + ' R=' + Finish(R));
    end;

    [Test]
    procedure ReportItemShared()
    begin
        Lib.Same(ReportItemSharedCell(), 'H=0 R=000X');
    end;

    local procedure ReportItemSharedCell(): Text
    var
        R: Record "NEB Row" temporary;
        Rep: Report "NEB Item Report";
    begin
        Lib.InsertEmpty(R, 3);
        Rep.ShareRow1(R);
        Lib.MoveAndWrite(R);
        exit('H=' + Rep.InHand() + ' R=' + Finish(R));
    end;

    [Test]
    procedure ReportItemWrites()
    begin
        Lib.Same(ReportItemWritesCell(), '000X');
    end;

    local procedure ReportItemWritesCell(): Text
    var
        Rep: Report "NEB Item Report";
    begin
        Rep.SetFillInRun();
        Rep.RunModal();
        exit(Rep.SeenRows());
    end;

    [Test]
    procedure ReportItemWritesInPlace()
    begin
        Lib.Same(ReportItemWritesInPlaceCell(), '000X');
    end;

    local procedure ReportItemWritesInPlaceCell(): Text
    var
        Rep: Report "NEB Item Report";
    begin
        exit(Rep.WriteOwnInPlace());
    end;

    [Test]
    procedure ReportVariableAfterRun()
    begin
        Lib.Same(ReportVariableAfterRunCell(), '');
    end;

    local procedure ReportVariableAfterRunCell(): Text
    var
        Rep: Report "NEB Item Report";
    begin
        Rep.SetFillInRun();
        Rep.Run();
        exit(Rep.SeenRows());
    end;

    [Test]
    procedure SingleInstanceRecordCopy()
    begin
        Lib.Same(SingleInstanceRecordCopyCell(), 'H=0 R=000X');
    end;

    local procedure SingleInstanceRecordCopyCell(): Text
    var
        R: Record "NEB Row" temporary;
        Keep: Codeunit "NEB Keep";
    begin
        Lib.InsertEmpty(R, 3);
        Keep.KeepRecord(R);
        Lib.MoveAndWrite(R);
        exit('H=' + Keep.RecordInHand() + ' R=' + Finish(R));
    end;

    [Test]
    procedure SingleInstanceRecordShared()
    begin
        Lib.Same(SingleInstanceRecordSharedCell(), 'H=0 R=000X');
    end;

    local procedure SingleInstanceRecordSharedCell(): Text
    var
        R: Record "NEB Row" temporary;
        Keep: Codeunit "NEB Keep";
    begin
        Lib.InsertEmpty(R, 3);
        Keep.ShareRow1(R);
        Lib.MoveAndWrite(R);
        exit('H=' + Keep.RecordInHand() + ' R=' + Finish(R));
    end;

    [Test]
    procedure SingleInstanceRecordWrites()
    begin
        Lib.Same(SingleInstanceRecordWritesCell(), '000X');
    end;

    local procedure SingleInstanceRecordWritesCell(): Text
    var
        Keep: Codeunit "NEB Keep";
    begin
        exit(Keep.WriteOwn());
    end;

    [Test]
    procedure GlobalVariantOfAnotherCodeunit()
    begin
        Lib.Same(GlobalVariantOfAnotherCodeunitCell(), 'H=0 R=000X');
    end;

    local procedure GlobalVariantOfAnotherCodeunitCell(): Text
    var
        R: Record "NEB Row" temporary;
        Keep: Codeunit "NEB Keep";
    begin
        Lib.InsertEmpty(R, 3);
        Keep.KeepVariant(R);
        Lib.MoveAndWrite(R);
        exit('H=' + Keep.VariantInHand() + ' R=' + Finish(R));
    end;

    [Test]
    procedure VariantInAnArray()
    begin
        Lib.Same(VariantInAnArrayCell(), 'H=0 R=000X');
    end;

    local procedure VariantInAnArrayCell(): Text
    var
        R: Record "NEB Row" temporary;
        R5: Record "NEB Row" temporary;
        V: array[2] of Variant;
    begin
        Lib.InsertEmpty(R, 3);
        V[2] := R;
        Lib.MoveAndWrite(R);
        R5 := V[2];
        exit(Lib.After(R5, R));
    end;

    [Test]
    procedure CodeunitInAList()
    begin
        Lib.Same(CodeunitInAListCell(), 'H=0 R=000X');
    end;

    local procedure CodeunitInAListCell(): Text
    var
        R: Record "NEB Row" temporary;
        Box: Codeunit "NEB Box";
        Boxes: List of [Codeunit "NEB Box"];
    begin
        Lib.InsertEmpty(R, 3);
        Box.Keep(R);
        Boxes.Add(Box);
        Lib.MoveAndWrite(R);
        exit('H=' + Boxes.Get(1).InHand() + ' R=' + Finish(R));
    end;

    [Test]
    procedure CodeunitInADictionary()
    begin
        Lib.Same(CodeunitInADictionaryCell(), 'H=0 R=000X');
    end;

    local procedure CodeunitInADictionaryCell(): Text
    var
        R: Record "NEB Row" temporary;
        Box: Codeunit "NEB Box";
        Boxes: Dictionary of [Integer, Codeunit "NEB Box"];
    begin
        Lib.InsertEmpty(R, 3);
        Box.Keep(R);
        Boxes.Add(1, Box);
        Lib.MoveAndWrite(R);
        exit('H=' + Boxes.Get(1).InHand() + ' R=' + Finish(R));
    end;

    [Test]
    procedure SubscriberWritesThroughVar()
    begin
        Lib.Same(SubscriberWritesThroughVarCell(), '000X');
    end;

    local procedure SubscriberWritesThroughVarCell(): Text
    var
        R: Record "NEB Row" temporary;
        Events: Codeunit "NEB Events";
        Result: Text;
    begin
        Lib.InsertEmpty(R, 3);
        Events.OnHandOver(R, Result);
        exit(Result);
    end;

    [Test]
    procedure SubscriberHoldsAByValueCopy()
    begin
        Lib.Same(SubscriberHoldsAByValueCopyCell(), 'H=0 R=000X');
    end;

    local procedure SubscriberHoldsAByValueCopyCell(): Text
    var
        R: Record "NEB Row" temporary;
        Events: Codeunit "NEB Events";
        Result: Text;
    begin
        Lib.InsertEmpty(R, 3);
        Events.OnHandOverWithCopy(R, R, Result);
        exit(Result);
    end;

    [Test]
    procedure SubscriberKeptAByValueCopy()
    begin
        Lib.Same(SubscriberKeptAByValueCopyCell(), 'H=0 R=000X');
    end;

    local procedure SubscriberKeptAByValueCopyCell(): Text
    var
        R: Record "NEB Row" temporary;
        Events: Codeunit "NEB Events";
        Keep: Codeunit "NEB Keep";
    begin
        Lib.InsertEmpty(R, 3);
        Events.OnKeep(R);
        Lib.MoveAndWrite(R);
        exit('H=' + Keep.RecordInHand() + ' R=' + Finish(R));
    end;

    [Test]
    procedure InStreamOfAnotherCodeunit()
    begin
        Lib.Same(InStreamOfAnotherCodeunitCell(), 'I= R=000X');
    end;

    local procedure InStreamOfAnotherCodeunitCell(): Text
    var
        R: Record "NEB Row" temporary;
        Keep: Codeunit "NEB Keep";
    begin
        Lib.InsertEmpty(R, 3);
        Keep.KeepStream(R);
        Lib.MoveAndWrite(R);
        exit('I=' + Keep.StreamText() + ' R=' + Finish(R));
    end;

    [Test]
    procedure RecordRefDuplicate()
    begin
        Lib.Same(RecordRefDuplicateCell(), 'R=000X F=000X G=000X');
    end;

    local procedure RecordRefDuplicateCell(): Text
    var
        R: Record "NEB Row" temporary;
        RecRef: RecordRef;
        RecRef2: RecordRef;
    begin
        Lib.InsertEmpty(R, 3);
        RecRef.GetTable(R);
        RecRef2 := RecRef.Duplicate();
        Lib.MoveAndWrite(R);
        exit('R=' + Finish(R) + ' F=' + Lib.RefRows(RecRef) + ' G=' + Lib.RefRows(RecRef2));
    end;

    [Test]
    procedure CodeKeyOpenInStream()
    begin
        Lib.Same(CodeKeyOpenInStreamCell(), 'I= R=0X');
    end;

    local procedure CodeKeyOpenInStreamCell(): Text
    var
        R: Record "NEB Code Row" temporary;
        I: InStream;
        O: OutStream;
        T: Text;
    begin
        R.Key1 := 'A';
        R.Insert();
        R.Data.CreateInStream(I, TextEncoding::UTF8);
        R.Key1 := 'B';
        R.Data.CreateOutStream(O, TextEncoding::UTF8);
        O.WriteText('X');
        I.ReadText(T);
        R.Insert();
        exit('I=' + T + ' R=' + CodeRow(R, 'A') + CodeRow(R, 'B'));
    end;

    local procedure CodeRow(var R: Record "NEB Code Row" temporary; K: Code[20]) T: Text
    var
        I: InStream;
    begin
        R.Get(K);
        R.CalcFields(Data);
        if not R.Data.HasValue() then
            exit('0');
        R.Data.CreateInStream(I, TextEncoding::UTF8);
        I.ReadText(T);
    end;

    local procedure Finish(var R: Record "NEB Row" temporary): Text
    begin
        R.Insert();
        exit(Lib.Rows(R, 4));
    end;

    [ModalPageHandler]
    procedure CloseHandedPage(var HandedPage: TestPage "NEB Handed Page")
    begin
        HandedPage.OK().Invoke();
    end;
}

codeunit 78722 "NEB Open Holders"
{
    Subtype = Test;

    var
        Lib: Codeunit "NEB Holder Lib";
        Cells: Codeunit "NEB Holder Cells";

    [Test]
    procedure InStreamOpen_NoOther_OneRow()
    begin
        Lib.Same(Cells.StreamCell(0, 1, false), 'I= R=0X');
    end;

    [Test]
    procedure InStreamOpen_TwoOthers_OneRow()
    begin
        Lib.Same(Cells.StreamCell(2, 1, false), 'I= R=0X');
    end;

    [Test]
    procedure InStreamOpen_ThreeOthers_OneRow()
    begin
        Lib.Same(Cells.StreamCell(3, 1, false), 'I= R=0X');
    end;

    [Test]
    procedure InStreamOpen_NoOther_ThreeRows()
    begin
        Lib.Same(Cells.StreamCell(0, 3, false), 'I= R=000X');
    end;

    [Test]
    procedure InStreamOpen_TwoOthers_ThreeRows()
    begin
        Lib.Same(Cells.StreamCell(2, 3, false), 'I= R=000X');
    end;

    [Test]
    procedure OutStreamOpen_NoOther_OneRow()
    begin
        Lib.Same(Cells.StreamCell(0, 1, true), 'I= R=0X');
    end;

    [Test]
    procedure OutStreamOpen_TwoOthers_OneRow()
    begin
        Lib.Same(Cells.StreamCell(2, 1, true), 'I= R=0X');
    end;

    [Test]
    procedure OutStreamOpen_ThreeOthers_OneRow()
    begin
        Lib.Same(Cells.StreamCell(3, 1, true), 'I= R=0X');
    end;

    [Test]
    procedure OutStreamOpen_NoOther_ThreeRows()
    begin
        Lib.Same(Cells.StreamCell(0, 3, true), 'I= R=000X');
    end;

    [Test]
    procedure OutStreamOpen_TwoOthers_ThreeRows()
    begin
        Lib.Same(Cells.StreamCell(2, 3, true), 'I= R=000X');
    end;

    [Test]
    procedure RecordRefOpen_ThreeRows()
    begin
        Lib.Same(Cells.RecordRefCell(3), 'R=000X F=000X');
    end;

    [Test]
    procedure TransferredRecord()
    begin
        Lib.Same(Cells.TransferCell(), 'H=0 R=000X');
    end;

    [Test]
    procedure OldOutStreamWrittenAfterTheWrite()
    begin
        Lib.Same(Cells.OldStreamCell(), 'R=PX');
    end;

    // Opened while the variable is still on the key of the last of three empty rows: the open is served, the write is not.
    [Test]
    procedure OutStreamOpenedAtKey_Written_ThreeRows()
    var
        R: Record "NEB Row" temporary;
        O: OutStream;
    begin
        Lib.InsertEmpty(R, 3);
        R.Data.CreateOutStream(O, TextEncoding::UTF8);
        O.WriteText('X');
    end;
}

codeunit 78723 "NEB Kept Holders"
{
    // Clean passes on main and here: one row, at most one other variable or a RecordRef.
    Subtype = Test;

    var
        Lib: Codeunit "NEB Holder Lib";
        Cells: Codeunit "NEB Holder Cells";

    [Test]
    procedure InStreamOpen_OneOther_OneRow()
    begin
        Lib.Same(Cells.StreamCell(1, 1, false), 'I= R=0X');
    end;

    [Test]
    procedure OutStreamOpen_OneOther_OneRow()
    begin
        Lib.Same(Cells.StreamCell(1, 1, true), 'I= R=0X');
    end;

    [Test]
    procedure RecordRefOpen_OneRow()
    begin
        Lib.Same(Cells.RecordRefCell(1), 'R=0X F=0X');
    end;
}

codeunit 78724 "NEB Holder Cells"
{
    var
        Lib: Codeunit "NEB Holder Lib";

    // A stream opened under the old key stays open over the write, with Others more variables on the table.
    procedure StreamCell(Others: Integer; Count: Integer; ForWriting: Boolean) Result: Text
    var
        R: Record "NEB Row" temporary;
        Other: array[3] of Record "NEB Row" temporary;
        I: InStream;
        Old: OutStream;
        K: Integer;
    begin
        for K := 1 to Others do
            Other[K].Copy(R, true);
        Lib.InsertEmpty(R, Count);
        if ForWriting then
            R.Data.CreateOutStream(Old, TextEncoding::UTF8)
        else
            R.Data.CreateInStream(I, TextEncoding::UTF8);
        R.Key1 := Count + 1;
        Lib.Write(R, 'X');
        if not ForWriting then
            I.ReadText(Result);
        R.Insert();
        exit('I=' + Result + ' R=' + Lib.Rows(R, Count + 1));
    end;

    procedure RecordRefCell(Count: Integer): Text
    var
        R: Record "NEB Row" temporary;
        RecRef: RecordRef;
    begin
        Lib.InsertEmpty(R, Count);
        RecRef.GetTable(R);
        R.Key1 := Count + 1;
        Lib.Write(R, 'X');
        R.Insert();
        exit('R=' + Lib.Rows(R, Count + 1) + ' F=' + Lib.RefRows(RecRef));
    end;

    procedure TransferCell(): Text
    var
        R: Record "NEB Row" temporary;
        Held: Record "NEB Row" temporary;
    begin
        Lib.InsertEmpty(R, 3);
        Held.TransferFields(R);
        Lib.MoveAndWrite(R);
        exit(Lib.After(Held, R));
    end;

    procedure OldStreamCell(): Text
    var
        R: Record "NEB Row" temporary;
        Old: OutStream;
    begin
        Lib.InsertEmpty(R, 1);
        R.Data.CreateOutStream(Old, TextEncoding::UTF8);
        R.Key1 := 2;
        Lib.Write(R, 'X');
        Old.WriteText('P');
        R.Insert();
        exit('R=' + Lib.Rows(R, 2));
    end;
}
