// Neighbors of xrec-one-per-operation clause (3) (al-vm records/xrec_operation.rs): after the table's own OnInsert or
// OnDelete wrote a field of xRec, the table extension's later insert or delete triggers read that xRec through a Variant and
// RecordRef.GetTable. Expected values: the served shapes as corpus PR 1876 (XRecGapsTests.al) measures them; every other
// test flips one fact and keeps main's answer (main refuses the GetTable there), so its expected text is only a guess.
codeunit 51918 "NXW Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NXW Log";
        Subs: Codeunit "NXW Subs";

    local procedure Start(Bind: Boolean)
    var
        R: Record "NXW Row";
        F: Record "NXW Few";
        W: Record "NXW Whole";
    begin
        UnbindSubscription(Subs);
        if Bind then
            BindSubscription(Subs);
        R.DeleteAll(false);
        F.DeleteAll(false);
        W.DeleteAll(false);
        Log.Reset();
    end;

    local procedure Seed(KeyValue: Code[10])
    var
        R: Record "NXW Row";
    begin
        R.K := KeyValue;
        R.FldA := 'OA';
        R.FldB := 1;
        R.FldC := 'OC';
        R.Insert(false);
    end;

    local procedure InsertA(var R: Record "NXW Row")
    begin
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(true);
    end;

    local procedure Check(Expected: Text)
    begin
        if Log.Text() <> Expected then
            Error('got %1, expected %2', Log.Text(), Expected);
    end;

    // Served (corpus PR 1876 Kept_Insert_ThenTriggerWrites :1630): the own OnInsert writes xRec.FldC; E.I and E.AI read it.
    [Test]
    procedure Insert_WriteFldC()
    var
        R: Record "NXW Row";
    begin
        Start(true);
        Log.SetWrite('C');
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;E.AI x=A/NA/1/TW');
    end;

    // Served (corpus PR 1876 Kept_Delete_ThenTriggerWrites :1688): the own OnDelete writes xRec.FldC; E.D and E.AD read it.
    [Test]
    procedure Delete_WriteFldC()
    var
        R: Record "NXW Row";
    begin
        Start(true);
        Seed('A');
        R.Get('A');
        R.FldC := 'NC';
        Log.SetWrite('C');
        R.Delete(true);
        Check('E.BD x=A/OA/1/NC;T.D x=A/OA/1/NC;E.D x=A/OA/1/TW;E.AD x=A/OA/1/TW');
    end;

    // Control: no write; the served xRec of xrec-insert-delete-call, unchanged by this change.
    [Test]
    procedure Insert_NoWrite()
    var
        R: Record "NXW Row";
    begin
        Start(true);
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/NC;E.AI x=A/NA/1/NC');
    end;

    // Neighbor: a temporary record (the cells use a normal one) -> main.
    [Test]
    procedure Insert_Temporary()
    var
        R: Record "NXW Row" temporary;
    begin
        Start(true);
        Log.SetWrite('C');
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;E.AI x=A/NA/1/TW');
    end;

    // Neighbor: a SetRange on the record before the Insert (the cells have no filter) -> main.
    [Test]
    procedure Insert_SetRange()
    var
        R: Record "NXW Row";
    begin
        Start(true);
        Log.SetWrite('C');
        R.SetRange(K, 'A', 'Z');
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;E.AI x=A/NA/1/TW');
    end;

    // Neighbor: the Insert(true) stands in a local procedure the test calls (the cells call it in the test method) -> main.
    [Test]
    procedure Insert_FromLocalProcedure()
    var
        R: Record "NXW Row";
    begin
        Start(true);
        Log.SetWrite('C');
        InsertA(R);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;E.AI x=A/NA/1/TW');
    end;

    // Neighbor: no subscriber bound to the table events (the cells bind one) -> main.
    [Test]
    procedure Insert_NoSubscriberBound()
    var
        R: Record "NXW Row";
    begin
        Start(false);
        Log.SetWrite('C');
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;E.AI x=A/NA/1/TW');
    end;

    // Neighbor: the own trigger writes two fields of xRec (the cells write one) -> main.
    [Test]
    procedure Insert_WriteTwoFields()
    var
        R: Record "NXW Row";
    begin
        Start(true);
        Log.SetWrite('AC');
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/TW/1/TW;E.AI x=A/TW/1/TW');
    end;

    // Neighbor: the own trigger writes an Integer field of xRec (the cells write a Code field) -> main.
    [Test]
    procedure Insert_WriteIntegerField()
    var
        R: Record "NXW Row";
    begin
        Start(true);
        Log.SetWrite('B');
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/99/NC;E.AI x=A/NA/99/NC');
    end;

    // Neighbor: the own trigger writes the primary key field of xRec -> main.
    [Test]
    procedure Insert_WriteKeyField()
    var
        R: Record "NXW Row";
    begin
        Start(true);
        Log.SetWrite('K');
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=TW/NA/1/NC;E.AI x=TW/NA/1/NC');
    end;

    // Neighbor: the own trigger can write xRec by a field assignment, in a trigger that also writes xRec in other ways (the cells' trigger names xRec only in field reads, field assignments and Variant arguments) -> main.
    [Test]
    procedure Whole_C()
    var
        W: Record "NXW Whole";
    begin
        Start(true);
        Log.SetWrite('C');
        W.Init();
        W.K := 'A';
        W.FldA := 'NA';
        W.FldB := 1;
        W.FldC := 'NC';
        W.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;E.AI x=A/NA/1/TW');
    end;

    // Neighbor: the own trigger can write xRec by xRec := Rec (the cells' trigger names xRec only in field reads, field assignments and Variant arguments) -> main.
    [Test]
    procedure Whole_Assign()
    var
        W: Record "NXW Whole";
    begin
        Start(true);
        Log.SetWrite('Assign');
        W.Init();
        W.K := 'A';
        W.FldA := 'NA';
        W.FldB := 1;
        W.FldC := 'NC';
        W.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;E.AI x=A/NA/1/TW');
    end;

    // Neighbor: the own trigger can write xRec by xRec.Init() (the cells' trigger names xRec only in field reads, field assignments and Variant arguments) -> main.
    [Test]
    procedure Whole_Init()
    var
        W: Record "NXW Whole";
    begin
        Start(true);
        Log.SetWrite('Init');
        W.Init();
        W.K := 'A';
        W.FldA := 'NA';
        W.FldB := 1;
        W.FldC := 'NC';
        W.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;E.AI x=A/NA/1/TW');
    end;

    // Neighbor: the own trigger can write xRec by a var argument (the cells' trigger names xRec only in field reads, field assignments and Variant arguments) -> main.
    [Test]
    procedure Whole_Var()
    var
        W: Record "NXW Whole";
    begin
        Start(true);
        Log.SetWrite('Var');
        W.Init();
        W.K := 'A';
        W.FldA := 'NA';
        W.FldB := 1;
        W.FldC := 'NC';
        W.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;E.AI x=A/NA/1/TW');
    end;

    // Neighbor: the own trigger can write xRec by a table procedure (the cells' trigger names xRec only in field reads, field assignments and Variant arguments) -> main.
    [Test]
    procedure Whole_Proc()
    var
        W: Record "NXW Whole";
    begin
        Start(true);
        Log.SetWrite('Proc');
        W.Init();
        W.K := 'A';
        W.FldA := 'NA';
        W.FldB := 1;
        W.FldC := 'NC';
        W.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;E.AI x=A/NA/1/TW');
    end;

    // Neighbor: the extension declares only OnInsert and OnAfterInsert (the cells' declares the six insert and delete triggers) -> main.
    [Test]
    procedure Few_WriteFldC()
    var
        F: Record "NXW Few";
    begin
        Start(true);
        Log.SetWrite('C');
        F.Init();
        F.K := 'A';
        F.FldA := 'NA';
        F.FldB := 1;
        F.FldC := 'NC';
        F.Insert(true);
        Check('T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;E.AI x=A/NA/1/TW');
    end;

    // Reader of the new mark: a field read of xRec in E.I after the write -> refused, as main.
    [Test]
    procedure Reader_Field()
    var
        R: Record "NXW Row";
    begin
        Start(true);
        Log.SetWrite('C');
        Log.SetRead('Field');
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;f=TW;E.AI x=A/NA/1/TW');
    end;

    // Reader of the new mark: Format(xRec) in E.I after the write -> refused, as main.
    [Test]
    procedure Reader_Format()
    var
        R: Record "NXW Row";
    begin
        Start(true);
        Log.SetWrite('C');
        Log.SetRead('Format');
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;A,NA,1,TW;E.AI x=A/NA/1/TW');
    end;

    // Reader of the new mark: a table procedure called on Rec in E.I after the write -> refused, as main.
    [Test]
    procedure Reader_Proc()
    var
        R: Record "NXW Row";
    begin
        Start(true);
        Log.SetWrite('C');
        Log.SetRead('Proc');
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;P.X TW;E.AI x=A/NA/1/TW');
    end;

    // Reader of the new mark: RecordRef.Count on the RecordRef that took xRec in E.I after the write -> refused, as main.
    [Test]
    procedure Reader_Count()
    var
        R: Record "NXW Row";
    begin
        Start(true);
        Log.SetWrite('C');
        Log.SetRead('Count');
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;n=0;E.AI x=A/NA/1/TW');
    end;

    // Reader of the new mark: a Variant keeps E.I's xRec and is read after the Insert (not measured) -> refused, as main.
    [Test]
    procedure Reader_KeptAfterOperation()
    var
        R: Record "NXW Row";
    begin
        Start(true);
        Log.SetWrite('C');
        Log.SetRead('Keep');
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(true);
        Log.ReadKept();
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;E.AI x=A/NA/1/TW;k=A/NA/1/TW');
    end;

    // Reader of the new mark: a Variant keeps E.I's xRec and E.AI of the same operation reads it (the cells read a Variant in
    // the trigger that got the xRec) -> refused, as main. E.I keeps it, so the mode keeps in E.I and reads in E.AI.
    [Test]
    procedure Reader_KeptInEI_ReadInEAI()
    var
        R: Record "NXW Row";
    begin
        Start(true);
        Log.SetWrite('C');
        Log.SetRead('Keep');
        R.Init();
        R.K := 'A';
        R.FldA := 'NA';
        R.FldB := 1;
        R.FldC := 'NC';
        R.Insert(true);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;E.AI x=A/NA/1/TW;k=A/NA/1/TW');
    end;

    // Reader of the new mark: the Variant kept in the first operation is read in E.I of a later operation that has the same
    // field values -> refused, as main.
    [Test]
    procedure Reader_KeptEarlier_ReadInLaterOperation()
    var
        R: Record "NXW Row";
    begin
        Start(true);
        Log.SetWrite('C');
        Log.SetRead('Keep');
        InsertA(R);
        R.Delete(false);
        Log.SetRead('ReadKept');
        InsertA(R);
        Check('E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;E.AI x=A/NA/1/TW;E.BI x=A/NA/1/NC;T.I x=A/NA/1/NC;E.I x=A/NA/1/TW;k=A/NA/1/TW;E.AI x=A/NA/1/TW');
    end;
}
