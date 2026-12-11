// The 42 cells of the probe of corpus PR 1949 (codeunit "LT XIF Tests"), with a local observer.
codeunit 52121 "NFO Observer"
{
    var
        Seen: Dictionary of [Text, Text];
        Problems: TextBuilder;

    procedure Observe(K: Text; V: Text)
    begin
        Seen.Set(K, V);
    end;

    procedure Expect(K: Text; V: Text)
    var
        Got: Text;
    begin
        if not Seen.Get(K, Got) then
            Got := '<none>';
        if Got <> V then
            Problems.AppendLine(K + ': expected ' + V + ', got ' + Got);
    end;

    procedure Verify()
    begin
        if Problems.Length() > 0 then
            Error(Problems.ToText());
    end;
}

codeunit 52120 "NFO Cell Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "XA XIF Log";

    local procedure Initialize()
    var
        Row: Record "XA XIF Line";
    begin
        Row.DeleteAll(false);
        Log.Reset();
    end;

    local procedure ShowRow(EntryNo: Integer): Text
    var
        Row: Record "XA XIF Line";
    begin
        if not Row.Get(EntryNo) then
            exit('missing');
        exit(Format(Row."Entry No.") + '|' + Row.Kind + '|' + Row.Plain + '|' + Row."No." + '|' + Row.Description + '|' + Row.Extra);
    end;

    local procedure ObserveRows(var Observer: Codeunit "NFO Observer")
    begin
        Observer.Observe('row1', ShowRow(1));
        Observer.Observe('row2', ShowRow(2));
    end;

    local procedure ObserveLog(var Observer: Codeunit "NFO Observer")
    var
        Row: Record "XA XIF Line";
        i: Integer;
    begin
        Observer.Observe('lines', Format(Log.Count()));
        for i := 1 to Log.Count() do
            Observer.Observe('l' + Format(i), Log.Line(i));
        Observer.Observe('rows_after_delete', Format(Row.Count()));
    end;

    [Test]
    procedure XIF_AssignTemp_Init_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Rec := a temporary copy (Tmp := Rec, Tmp changes No. and Extra, Rec := Tmp), then nothing between the act and the reset, then R.Init(),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'T');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignTemp_Init_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Rec := a temporary copy (Tmp := Rec, Tmp changes No. and Extra, Rec := Tmp), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then R.Init(),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'T');
        R.Modify(true);
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|T||NO-T|D1|EXTRA');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignTemp_NoReset_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Rec := a temporary copy (Tmp := Rec, Tmp changes No. and Extra, Rec := Tmp), then nothing between the act and the reset, then no reset,
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'T');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2|T||NO-T|D2|EXTRA');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2|T||NO-T|D2|EXTRA x=2|T||NO-T|D2|EXTRA v=2|T||NO-T|D2|EXTRA');
        Observer.Expect('l2', 'B.D r=2|T||NO-T|D2|EXTRA x=2|T||NO-T|D2|EXTRA v=2|T||NO-T|D2|EXTRA');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignTemp_NoReset_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Rec := a temporary copy (Tmp := Rec, Tmp changes No. and Extra, Rec := Tmp), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then no reset,
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'T');
        R.Modify(true);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|T||NO-T|D1|EXTRA');
        Observer.Expect('row2', '2|T||NO-T|D2|EXTRA');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2|T||NO-T|D2|EXTRA x=2|T||NO-T|D2|EXTRA v=2|T||NO-T|D2|EXTRA');
        Observer.Expect('l2', 'B.D r=2|T||NO-T|D2|EXTRA x=2|T||NO-T|D2|EXTRA v=2|T||NO-T|D2|EXTRA');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignTemp_Clear_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Rec := a temporary copy (Tmp := Rec, Tmp changes No. and Extra, Rec := Tmp), then nothing between the act and the reset, then Clear(R),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'T');
        Clear(R);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignTemp_Clear_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Rec := a temporary copy (Tmp := Rec, Tmp changes No. and Extra, Rec := Tmp), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then Clear(R),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'T');
        R.Modify(true);
        Clear(R);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|T||NO-T|D1|EXTRA');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignNormal_Init_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Rec := a non-temporary copy (Tmp := Rec, Tmp changes No. and Extra, Rec := Tmp), then nothing between the act and the reset, then R.Init(),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignNormal_Init_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Rec := a non-temporary copy (Tmp := Rec, Tmp changes No. and Extra, Rec := Tmp), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then R.Init(),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Modify(true);
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|N||NO-N|D1|EXTRA');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignNormal_NoReset_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Rec := a non-temporary copy (Tmp := Rec, Tmp changes No. and Extra, Rec := Tmp), then nothing between the act and the reset, then no reset,
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2|N||NO-N|D2|EXTRA');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2|N||NO-N|D2|EXTRA x=2|N||NO-N|D2|EXTRA v=2|N||NO-N|D2|EXTRA');
        Observer.Expect('l2', 'B.D r=2|N||NO-N|D2|EXTRA x=2|N||NO-N|D2|EXTRA v=2|N||NO-N|D2|EXTRA');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignNormal_NoReset_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Rec := a non-temporary copy (Tmp := Rec, Tmp changes No. and Extra, Rec := Tmp), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then no reset,
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Modify(true);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|N||NO-N|D1|EXTRA');
        Observer.Expect('row2', '2|N||NO-N|D2|EXTRA');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2|N||NO-N|D2|EXTRA x=2|N||NO-N|D2|EXTRA v=2|N||NO-N|D2|EXTRA');
        Observer.Expect('l2', 'B.D r=2|N||NO-N|D2|EXTRA x=2|N||NO-N|D2|EXTRA v=2|N||NO-N|D2|EXTRA');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignNormal_Clear_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Rec := a non-temporary copy (Tmp := Rec, Tmp changes No. and Extra, Rec := Tmp), then nothing between the act and the reset, then Clear(R),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        Clear(R);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignNormal_Clear_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Rec := a non-temporary copy (Tmp := Rec, Tmp changes No. and Extra, Rec := Tmp), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then Clear(R),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'N');
        R.Modify(true);
        Clear(R);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|N||NO-N|D1|EXTRA');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignDirect_Init_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from R := Other in the test method (Other read with Get(1), then Kind, No. and Extra changed), then nothing between the act and the reset, then R.Init(),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Other: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        Other.Kind := 'D';
        Other."No." := 'NO-D';
        Other.Extra := 'EXTRA';
        R := Other;
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignDirect_Init_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from R := Other in the test method (Other read with Get(1), then Kind, No. and Extra changed), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then R.Init(),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Other: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        Other.Kind := 'D';
        Other."No." := 'NO-D';
        Other.Extra := 'EXTRA';
        R := Other;
        R.Modify(true);
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|D||NO-D|D1|EXTRA');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignDirect_NoReset_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from R := Other in the test method (Other read with Get(1), then Kind, No. and Extra changed), then nothing between the act and the reset, then no reset,
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Other: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        Other.Kind := 'D';
        Other."No." := 'NO-D';
        Other.Extra := 'EXTRA';
        R := Other;
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2|D||NO-D|D2|EXTRA');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2|D||NO-D|D2|EXTRA x=2|D||NO-D|D2|EXTRA v=2|D||NO-D|D2|EXTRA');
        Observer.Expect('l2', 'B.D r=2|D||NO-D|D2|EXTRA x=2|D||NO-D|D2|EXTRA v=2|D||NO-D|D2|EXTRA');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignDirect_NoReset_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from R := Other in the test method (Other read with Get(1), then Kind, No. and Extra changed), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then no reset,
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Other: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        Other.Kind := 'D';
        Other."No." := 'NO-D';
        Other.Extra := 'EXTRA';
        R := Other;
        R.Modify(true);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|D||NO-D|D1|EXTRA');
        Observer.Expect('row2', '2|D||NO-D|D2|EXTRA');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2|D||NO-D|D2|EXTRA x=2|D||NO-D|D2|EXTRA v=2|D||NO-D|D2|EXTRA');
        Observer.Expect('l2', 'B.D r=2|D||NO-D|D2|EXTRA x=2|D||NO-D|D2|EXTRA v=2|D||NO-D|D2|EXTRA');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignDirect_Clear_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from R := Other in the test method (Other read with Get(1), then Kind, No. and Extra changed), then nothing between the act and the reset, then Clear(R),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Other: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        Other.Kind := 'D';
        Other."No." := 'NO-D';
        Other.Extra := 'EXTRA';
        R := Other;
        Clear(R);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignDirect_Clear_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from R := Other in the test method (Other read with Get(1), then Kind, No. and Extra changed), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then Clear(R),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Other: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        Other.Get(1);
        Other.Kind := 'D';
        Other."No." := 'NO-D';
        Other.Extra := 'EXTRA';
        R := Other;
        R.Modify(true);
        Clear(R);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|D||NO-D|D1|EXTRA');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_PlainValidate_Init_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from control: Validate of a field whose OnValidate sets No. and Extra on Rec directly (no record assignment), then nothing between the act and the reset, then R.Init(),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_PlainValidate_Init_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from control: Validate of a field whose OnValidate sets No. and Extra on Rec directly (no record assignment), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then R.Init(),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        R.Modify(true);
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||P|NO-P|D1|EXTRA');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_PlainValidate_NoReset_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from control: Validate of a field whose OnValidate sets No. and Extra on Rec directly (no record assignment), then nothing between the act and the reset, then no reset,
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2||P|NO-P|D2|EXTRA');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||P|NO-P|D2|EXTRA x=2||P|NO-P|D2|EXTRA v=2||P|NO-P|D2|EXTRA');
        Observer.Expect('l2', 'B.D r=2||P|NO-P|D2|EXTRA x=2||P|NO-P|D2|EXTRA v=2||P|NO-P|D2|EXTRA');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_PlainValidate_NoReset_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from control: Validate of a field whose OnValidate sets No. and Extra on Rec directly (no record assignment), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then no reset,
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        R.Modify(true);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||P|NO-P|D1|EXTRA');
        Observer.Expect('row2', '2||P|NO-P|D2|EXTRA');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||P|NO-P|D2|EXTRA x=2||P|NO-P|D2|EXTRA v=2||P|NO-P|D2|EXTRA');
        Observer.Expect('l2', 'B.D r=2||P|NO-P|D2|EXTRA x=2||P|NO-P|D2|EXTRA v=2||P|NO-P|D2|EXTRA');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_PlainValidate_Clear_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from control: Validate of a field whose OnValidate sets No. and Extra on Rec directly (no record assignment), then nothing between the act and the reset, then Clear(R),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        Clear(R);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_PlainValidate_Clear_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from control: Validate of a field whose OnValidate sets No. and Extra on Rec directly (no record assignment), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then Clear(R),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Plain, 'P');
        R.Modify(true);
        Clear(R);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||P|NO-P|D1|EXTRA');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignVariant_Init_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate calls a local procedure that does Tmp := Rec, changes No. and Extra on Tmp, V := Tmp and Rec := V (V: Variant), then nothing between the act and the reset, then R.Init(),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'V');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignVariant_Init_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate calls a local procedure that does Tmp := Rec, changes No. and Extra on Tmp, V := Tmp and Rec := V (V: Variant), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then R.Init(),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'V');
        R.Modify(true);
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|V||NO-V|D1|EXTRA');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignVariant_NoReset_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate calls a local procedure that does Tmp := Rec, changes No. and Extra on Tmp, V := Tmp and Rec := V (V: Variant), then nothing between the act and the reset, then no reset,
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'V');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2|V||NO-V|D2|EXTRA');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2|V||NO-V|D2|EXTRA x=2|V||NO-V|D2|EXTRA v=2|V||NO-V|D2|EXTRA');
        Observer.Expect('l2', 'B.D r=2|V||NO-V|D2|EXTRA x=2|V||NO-V|D2|EXTRA v=2|V||NO-V|D2|EXTRA');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignVariant_NoReset_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate calls a local procedure that does Tmp := Rec, changes No. and Extra on Tmp, V := Tmp and Rec := V (V: Variant), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then no reset,
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'V');
        R.Modify(true);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|V||NO-V|D1|EXTRA');
        Observer.Expect('row2', '2|V||NO-V|D2|EXTRA');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2|V||NO-V|D2|EXTRA x=2|V||NO-V|D2|EXTRA v=2|V||NO-V|D2|EXTRA');
        Observer.Expect('l2', 'B.D r=2|V||NO-V|D2|EXTRA x=2|V||NO-V|D2|EXTRA v=2|V||NO-V|D2|EXTRA');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignVariant_Clear_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate calls a local procedure that does Tmp := Rec, changes No. and Extra on Tmp, V := Tmp and Rec := V (V: Variant), then nothing between the act and the reset, then Clear(R),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'V');
        Clear(R);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_AssignVariant_Clear_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate calls a local procedure that does Tmp := Rec, changes No. and Extra on Tmp, V := Tmp and Rec := V (V: Variant), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then Clear(R),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'V');
        R.Modify(true);
        Clear(R);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|V||NO-V|D1|EXTRA');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_SetTableSub_Init_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field with an OnAfterValidate subscriber in the same app that does RecRef.GetTable(Rec), sets No. and Extra through FieldRef and RecRef.SetTable(Rec), then nothing between the act and the reset, then R.Init(),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_SetTableSub_Init_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field with an OnAfterValidate subscriber in the same app that does RecRef.GetTable(Rec), sets No. and Extra through FieldRef and RecRef.SetTable(Rec), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then R.Init(),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R.Modify(true);
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|S||NO-S|D1|EXTRA');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_SetTableSub_NoReset_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field with an OnAfterValidate subscriber in the same app that does RecRef.GetTable(Rec), sets No. and Extra through FieldRef and RecRef.SetTable(Rec), then nothing between the act and the reset, then no reset,
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2|S||NO-S|D2|EXTRA');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2|S||NO-S|D2|EXTRA x=2|S||NO-S|D2|EXTRA v=2|S||NO-S|D2|EXTRA');
        Observer.Expect('l2', 'B.D r=2|S||NO-S|D2|EXTRA x=2|S||NO-S|D2|EXTRA v=2|S||NO-S|D2|EXTRA');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_SetTableSub_NoReset_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field with an OnAfterValidate subscriber in the same app that does RecRef.GetTable(Rec), sets No. and Extra through FieldRef and RecRef.SetTable(Rec), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then no reset,
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R.Modify(true);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|S||NO-S|D1|EXTRA');
        Observer.Expect('row2', '2|S||NO-S|D2|EXTRA');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2|S||NO-S|D2|EXTRA x=2|S||NO-S|D2|EXTRA v=2|S||NO-S|D2|EXTRA');
        Observer.Expect('l2', 'B.D r=2|S||NO-S|D2|EXTRA x=2|S||NO-S|D2|EXTRA v=2|S||NO-S|D2|EXTRA');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_SetTableSub_Clear_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field with an OnAfterValidate subscriber in the same app that does RecRef.GetTable(Rec), sets No. and Extra through FieldRef and RecRef.SetTable(Rec), then nothing between the act and the reset, then Clear(R),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        Clear(R);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_SetTableSub_Clear_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field with an OnAfterValidate subscriber in the same app that does RecRef.GetTable(Rec), sets No. and Extra through FieldRef and RecRef.SetTable(Rec), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then Clear(R),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'S');
        R.Modify(true);
        Clear(R);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|S||NO-S|D1|EXTRA');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_TransferInto_Init_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Tmp := Rec, changes No. and Extra on Tmp and then Rec.TransferFields(Tmp), then nothing between the act and the reset, then R.Init(),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_TransferInto_Init_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Tmp := Rec, changes No. and Extra on Tmp and then Rec.TransferFields(Tmp), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then R.Init(),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R.Modify(true);
        R.Init();
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|F||NO-F|D1|EXTRA');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_TransferInto_NoReset_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Tmp := Rec, changes No. and Extra on Tmp and then Rec.TransferFields(Tmp), then nothing between the act and the reset, then no reset,
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2|F||NO-F|D2|EXTRA');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2|F||NO-F|D2|EXTRA x=2|F||NO-F|D2|EXTRA v=2|F||NO-F|D2|EXTRA');
        Observer.Expect('l2', 'B.D r=2|F||NO-F|D2|EXTRA x=2|F||NO-F|D2|EXTRA v=2|F||NO-F|D2|EXTRA');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_TransferInto_NoReset_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Tmp := Rec, changes No. and Extra on Tmp and then Rec.TransferFields(Tmp), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then no reset,
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R.Modify(true);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|F||NO-F|D1|EXTRA');
        Observer.Expect('row2', '2|F||NO-F|D2|EXTRA');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2|F||NO-F|D2|EXTRA x=2|F||NO-F|D2|EXTRA v=2|F||NO-F|D2|EXTRA');
        Observer.Expect('l2', 'B.D r=2|F||NO-F|D2|EXTRA x=2|F||NO-F|D2|EXTRA v=2|F||NO-F|D2|EXTRA');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_TransferInto_Clear_NoModify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Tmp := Rec, changes No. and Extra on Tmp and then Rec.TransferFields(Tmp), then nothing between the act and the reset, then Clear(R),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        Clear(R);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1||||D1|');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;

    [Test]
    procedure XIF_TransferInto_Clear_Modify()
    // CLAIM: one variable R inserts row 1 with Insert(true), gets its values from Validate of a field whose OnValidate does Tmp := Rec, changes No. and Extra on Tmp and then Rec.TransferFields(Tmp), then R.Modify(true) between the act and the reset (as Library - Sales does after its Validates), then Clear(R),
    //   key 2 and Insert(true): the extension OnInsert and OnDelete of row 2 see in xRec (inline and passed by value) the record as at the call.
    var
        R: Record "XA XIF Line";
        Observer: Codeunit "NFO Observer";
    begin
        Initialize();
        R.Init();
        R."Entry No." := 1;
        R.Description := 'D1';
        R.Insert(true);
        R.Validate(Kind, 'F');
        R.Modify(true);
        Clear(R);
        R."Entry No." := 2;
        R.Description := 'D2';
        Log.Reset();
        R.Insert(true);
        ObserveRows(Observer);
        R.Delete(true);
        ObserveLog(Observer);
        Observer.Expect('row1', '1|F||NO-F|D1|EXTRA');
        Observer.Expect('row2', '2||||D2|');
        Observer.Expect('lines', '2');
        Observer.Expect('l1', 'B.I r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('l2', 'B.D r=2||||D2| x=2||||D2| v=2||||D2|');
        Observer.Expect('rows_after_delete', '1');
        Observer.Verify();
    end;
}
