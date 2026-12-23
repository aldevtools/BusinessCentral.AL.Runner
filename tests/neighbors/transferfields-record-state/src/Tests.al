// What TransferFields of a removed Customer field into a live Contact field does for each state of the two records, and the
// whole chain of a customer inserted with its OnInsert trigger (Contact.Init, Contact.TransferFields(Customer), Contact.Insert).
// The expected answers are those of corpus PR 2309 (TransferFieldsRemovedState.al) and, for the further primary keys and
// histories, of corpus PR 2629 (TransferFieldsRemovedStateMore.al): the contact field keeps its value, the live fields are
// copied. The line numbers in the comments are those of 2309 unless they name 2629.
codeunit 50510 "TRS Tests"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    local procedure Cleanup()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cust.DeleteAll(false);
        Cont.DeleteAll(false);
    end;

    local procedure FillSource(var Cust: Record "TRS Customer")
    begin
        Cust."No." := 'C1';
        Cust.Name := 'Adam';
    end;

    local procedure StoreSource()
    var Cust: Record "TRS Customer";
    begin
        Cleanup();
        FillSource(Cust);
        Cust.Insert(false);
    end;

    local procedure Result(var Cont: Record "TRS Contact"): Text
    begin
        exit(Cont."No." + '/' + Cont.Name + '/' + Cont."Prior No.");
    end;

    // The target.

    [Test]
    procedure Target_Untouched_SourceInMemory()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        FillSource(Cust);
        Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/KEEP');
    end;

    [Test]
    procedure Target_AfterInit_SourceInMemory()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        FillSource(Cust);
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Target_AfterInitAndAssign_SourceInMemory()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        FillSource(Cust);
        Cont.Init();
        Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/KEEP');
    end;

    [Test]
    procedure Target_AfterClear_SourceInMemory()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        FillSource(Cust);
        Cont."Prior No." := 'KEEP';
        Clear(Cont);
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Target_AfterReset_SourceInMemory()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        FillSource(Cust);
        Cont."Prior No." := 'KEEP';
        Cont.Reset();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/KEEP');
    end;

    [Test]
    procedure Target_AfterValidate_SourceInMemory()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        FillSource(Cust);
        Cont.Validate(Name, 'Old');
        Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/KEEP');
    end;

    [Test]
    procedure Target_AfterGet_SourceInMemory()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cleanup();
        Cont."No." := 'X1';
        Cont."Prior No." := 'OLD';
        Cont.Insert(false);
        Clear(Cont);
        Cont.Get('X1');
        FillSource(Cust);
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/OLD');
    end;

    [Test]
    procedure Target_AfterInsert_SourceInMemory()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cleanup();
        Cont."No." := 'X1';
        Cont."Prior No." := 'OLD';
        Cont.Insert(false);
        FillSource(Cust);
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/OLD');
    end;

    [Test]
    procedure Target_Filtered_SourceInMemory()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        FillSource(Cust);
        Cont.SetRange("No.", 'Z');
        Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/KEEP');
    end;

    [Test]
    procedure Target_Temporary_SourceInMemory()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact" temporary;
    begin
        FillSource(Cust);
        Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/KEEP');
    end;

    [Test]
    procedure Target_AssignedFromOtherRecord_SourceInMemory()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact"; Other: Record "TRS Contact";
    begin
        FillSource(Cust);
        Other."No." := 'O1';
        Other."Prior No." := 'OTHER';
        Cont := Other;
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/OTHER');
    end;

    // The source.

    [Test]
    procedure Source_InsertedWithoutTrigger_TargetAfterInit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cleanup();
        FillSource(Cust);
        Cust.Insert(false);
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Source_InsertedWithTrigger_TargetAfterInit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cleanup();
        FillSource(Cust);
        Cust.Insert(true);
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Source_AfterGet_TargetAfterInit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        StoreSource();
        Cust.Get('C1');
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Source_AfterGetAndModify_TargetAfterInit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        StoreSource();
        Cust.Get('C1');
        Cust.Name := 'Eve';
        Cust.Modify(false);
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Eve/');
    end;

    [Test]
    procedure Source_AfterGetAndEditWithoutModify_TargetAfterInit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        StoreSource();
        Cust.Get('C1');
        Cust.Name := 'Eve';
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Eve/');
    end;

    [Test]
    procedure Source_FilteredAndFound_TargetAfterInit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        StoreSource();
        Cust.SetRange(Name, 'Adam');
        Cust.FindFirst();
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Source_AfterFindSet_TargetAfterInit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        StoreSource();
        Cust.FindSet();
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Source_AfterReset_TargetAfterInit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        FillSource(Cust);
        Cust.Reset();
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Source_AfterInit_TargetAfterInit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cust.Init();
        Cust."No." := 'C1';
        Cust.Name := 'Adam';
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Source_AfterValidate_TargetAfterInit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cust.Validate("No.", 'C1');
        Cust.Validate(Name, 'Adam');
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Source_AssignedFromOtherRecord_TargetAfterInit()
    var Cust: Record "TRS Customer"; Other: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        FillSource(Other);
        Cust := Other;
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Source_TemporaryInserted_TargetAfterInit()
    var Cust: Record "TRS Customer" temporary; Cont: Record "TRS Contact";
    begin
        FillSource(Cust);
        Cust.Insert();
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    // The row changes after the read.

    [Test]
    procedure Source_RowModifiedByOtherVariableAfterGet_TargetAfterInit()
    var Cust: Record "TRS Customer"; Other: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        StoreSource();
        Cust.Get('C1');
        Other.Get('C1');
        Other.Name := 'Eve';
        Other.Modify(false);
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Source_RowDeletedByOtherVariableAfterGet_TargetAfterInit()
    var Cust: Record "TRS Customer"; Other: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        StoreSource();
        Cust.Get('C1');
        Other.Get('C1');
        Other.Delete(false);
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Source_CommitAfterGet_TargetAfterInit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        StoreSource();
        Cust.Get('C1');
        Commit();
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Source_GetAfterCommit_TargetAfterInit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        StoreSource();
        Commit();
        Cust.Get('C1');
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/');
    end;

    // The chain: a customer inserted with its trigger. OnInsert runs Contact.Init, Contact.TransferFields(Customer) and
    // Contact.Insert(true).

    [Test]
    procedure Chain_InsertWithTrigger_ContactIsCreated()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cleanup();
        FillSource(Cust);
        Cust.Insert(true);
        Cont.Get('C1');
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Chain_InsertWithTrigger_CustomerRowIsStored()
    var Cust: Record "TRS Customer";
    begin
        Cleanup();
        FillSource(Cust);
        Cust.Insert(true);
        Clear(Cust);
        Cust.Get('C1');
        Check(Cust.Name, 'Adam');
    end;

    [Test]
    procedure Chain_InsertWithTrigger_TwoCustomers()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cleanup();
        FillSource(Cust);
        Cust.Insert(true);
        Cust."No." := 'C2';
        Cust.Name := 'Eve';
        Cust.Insert(true);
        Cont.Get('C2');
        Check(Result(Cont), 'C2/Eve/');
    end;

    [Test]
    procedure Chain_InsertWithTrigger_AfterCommit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cleanup();
        Commit();
        FillSource(Cust);
        Cust.Insert(true);
        Cont.Get('C1');
        Check(Result(Cont), 'C1/Adam/');
    end;

    [Test]
    procedure Chain_InsertWithTrigger_ThenModifyContact()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cleanup();
        FillSource(Cust);
        Cust.Insert(true);
        Cont.Get('C1');
        Cont."Prior No." := 'NEW';
        Cont.Modify(true);
        Clear(Cont);
        Cont.Get('C1');
        Check(Result(Cont), 'C1/Adam/NEW');
    end;

    [Test]
    procedure Subscriber_OnAfterInsert_CopiesTheCustomer()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact"; Sub: Codeunit "TRS Subscriber";
    begin
        Cleanup();
        BindSubscription(Sub);
        Cust."No." := 'S1';
        Cust.Name := 'Adam';
        Cust.Insert(true);
        Cont.Get('S1X');
        Check(Result(Cont), 'S1X/Adam/KEEP');
        UnbindSubscription(Sub);
    end;

    [Test]
    procedure Main_RowSource_RowTarget()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact"; DelCust: Record "TRS Customer"; DelCont: Record "TRS Contact";
    begin
        DelCust.DeleteAll(false); DelCont.DeleteAll(false);
        Cust."No." := 'C1'; Cust.Name := 'Adam'; Cust.Insert(false);
        Cont."No." := 'X1'; Cont."Prior No." := 'OLD'; Cont.Insert(false);
        Clear(Cust); Cust.Get('C1');
        Clear(Cont); Cont.Get('X1');
        Cont.TransferFields(Cust);
        Check(Cont."No." + '/' + Cont.Name + '/' + Cont."Prior No.", 'C1/Adam/OLD');
    end;

    [Test]
    procedure Main_TemporarySource_RowTarget()
    var Cust: Record "TRS Customer" temporary; Cont: Record "TRS Contact"; DelCont: Record "TRS Contact";
    begin
        DelCont.DeleteAll(false);
        Cust."No." := 'C1'; Cust.Name := 'Adam'; Cust.Insert();
        Cont."No." := 'X1'; Cont."Prior No." := 'OLD'; Cont.Insert(false);
        Clear(Cont); Cont.Get('X1');
        Cont.TransferFields(Cust);
        Check(Cont."No." + '/' + Cont.Name + '/' + Cont."Prior No.", 'C1/Adam/OLD');
    end;

    [Test]
    procedure Main_RowSource_TemporaryTarget()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact" temporary; DelCust: Record "TRS Customer";
    begin
        DelCust.DeleteAll(false);
        Cust."No." := 'C1'; Cust.Name := 'Adam'; Cust.Insert(false);
        Clear(Cust); Cust.Get('C1');
        Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Cont."No." + '/' + Cont.Name + '/' + Cont."Prior No.", 'C1/Adam/KEEP');
    end;

    [Test]
    procedure Main_TemporarySource_TemporaryTarget()
    var Cust: Record "TRS Customer" temporary; Cont: Record "TRS Contact" temporary;
    begin
        Cust."No." := 'C1'; Cust.Name := 'Adam'; Cust.Insert();
        Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Cont."No." + '/' + Cont.Name + '/' + Cont."Prior No.", 'C1/Adam/KEEP');
    end;

    // The shape of a base application's customer modify: the OnModify trigger passes Rec by var to a codeunit that gets the contact
    // (a row) and copies the customer (a row) into it (:3619).
    [Test]
    procedure Chain_ModifyWithTrigger_RowIntoRow()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact"; Del: Record "TRS Customer"; DelCont: Record "TRS Contact";
    begin
        Del.DeleteAll(false); DelCont.DeleteAll(false);
        Cust."No." := 'C1'; Cust.Name := 'Adam';
        Cust.Insert(true);
        Cust.Name := 'Eve';
        Cust.Modify(true);
        Cont.Get('C1');
        Check(Cont."No." + '/' + Cont.Name + '/' + Cont."Prior No.", 'C1/Eve/');
    end;

    // The source as a by-value parameter of a codeunit (:2915-:3027): the copy of the parameter is the source.

    [Test]
    procedure Frame_SourceByValue_TargetAfterInit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact"; Update: Codeunit "TRS Contact Update";
    begin
        FillSource(Cust);
        Cont.Init();
        Cont."Prior No." := 'KEEP';
        Update.CopyByValue(Cust, Cont);
        Check(Result(Cont), 'C1/Adam/KEEP');
    end;

    // The Rec of a table procedure as the source (:3909-:3963) and the Rec of a codeunit with TableNo as the source and as the
    // target (:3981-:4099).

    [Test]
    procedure Frame_SourceIsRecOfTableProcedure()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        FillSource(Cust);
        Cont.Init();
        Cont."Prior No." := 'KEEP';
        Cust.CopyTo(Cont);
        Check(Result(Cont), 'C1/Adam/KEEP');
    end;

    [Test]
    procedure Frame_SourceIsRecOfTableNoCodeunit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cleanup();
        FillSource(Cust);
        Codeunit.Run(Codeunit::"TRS Cust Runner", Cust);
        Cont.Get('C1');
        Check(Result(Cont), 'C1/Adam/KEEP');
    end;

    [Test]
    procedure Frame_TargetIsRecOfTableNoCodeunit()
    var Cont: Record "TRS Contact";
    begin
        Cont.Init();
        Cont."Prior No." := 'KEEP';
        Codeunit.Run(Codeunit::"TRS Cont Runner", Cont);
        Check(Result(Cont), 'C1/Adam/KEEP');
    end;

    // A page's Rec as the target in OnAfterGetRecord (:4115, :4130): the page opens the stored contact and copies the customer
    // into it; the live field keeps its value.

    [Test]
    procedure Frame_PageRecIsTarget_OnAfterGetRecord()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact"; Log: Codeunit "TRS Page Log"; P: TestPage "TRS Contact Card";
    begin
        StoreSource();
        Cont."No." := 'X1'; Cont."Prior No." := 'KEEP'; Cont.Insert(false);
        P.OpenEdit();
        P.Close();
        Check(Log.Get(), 'C1/Adam/KEEP');
    end;

    // The three pairs of kinds that ran seeded first, now unseeded (:4175, :4196, :4215): the target keeps the value its row holds.

    [Test]
    procedure Unseeded_RowSource_TemporaryTarget()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact" temporary;
    begin
        StoreSource();
        Cust.Get('C1');
        Cont."No." := 'X1'; Cont."Prior No." := 'OLD'; Cont.Insert();
        Cont.Get('X1');
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/OLD');
    end;

    [Test]
    procedure Unseeded_TemporarySource_RowTarget()
    var Cust: Record "TRS Customer" temporary; Cont: Record "TRS Contact";
    begin
        Cleanup();
        FillSource(Cust);
        Cust.Insert();
        Cont."No." := 'X1'; Cont."Prior No." := 'OLD'; Cont.Insert(false);
        Clear(Cont);
        Cont.Get('X1');
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/OLD');
    end;

    [Test]
    procedure Unseeded_TemporarySource_TemporaryTarget()
    var Cust: Record "TRS Customer" temporary; Cont: Record "TRS Contact" temporary;
    begin
        FillSource(Cust);
        Cust.Insert();
        Cont."No." := 'X1'; Cont."Prior No." := 'OLD'; Cont.Insert();
        Cont.Get('X1');
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/OLD');
    end;
    // Further primary keys and histories (2629).

    [Test]
    procedure Key_Text30_SourceAfterGet_TargetAfterInit()
    var Cust: Record "TRS Text Cust"; Cont: Record "TRS Text Cont";
    begin
        Cust.DeleteAll(false);
        Cust."No." := 'Key one'; Cust.Name := 'Adam'; Cust.Insert(false);
        Clear(Cust); Cust.Get('Key one');
        Cont.Init();
        Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Cont."No." + '/' + Cont.Name + '/' + Cont."Prior No.", 'Key one/Adam/KEEP');
    end;

    [Test]
    procedure Key_TwoFields_SourceBuilt_TargetAfterGet()
    var Cust: Record "TRS Two Cust"; Cont: Record "TRS Two Cont";
    begin
        Cont.DeleteAll(false);
        Cont."No." := 'K2'; Cont."Line No." := 20000; Cont."Prior No." := 'KEEP'; Cont.Insert(false);
        Clear(Cont); Cont.Get('K2', 20000);
        Cust."No." := 'K1'; Cust."Line No." := 10000; Cust.Name := 'Adam';
        Cont.TransferFields(Cust);
        Check(Cont."No." + '/' + Format(Cont."Line No.", 0, 9) + '/' + Cont.Name + '/' + Cont."Prior No.", 'K1/10000/Adam/KEEP');
    end;

    local procedure StoreContact(No: Code[20]; Prior: Code[20])
    var Cont: Record "TRS Contact";
    begin
        Cont."No." := No; Cont.Name := 'Stored'; Cont."Prior No." := Prior; Cont.Insert(false);
    end;

    [Test]
    procedure Target_AfterFindFirst_SourceInMemory()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cleanup();
        StoreContact('X1', 'KEEP');
        StoreContact('X2', 'KEEP2');
        Cont.FindFirst();
        FillSource(Cust);
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/KEEP');
    end;

    [Test]
    procedure Target_AfterModify_SourceInMemory()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cleanup();
        StoreContact('X1', 'OLD');
        Cont.Get('X1');
        Cont."Prior No." := 'KEEP';
        Cont.Modify(false);
        FillSource(Cust);
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/KEEP');
    end;

    [Test]
    procedure Target_PartiallyLoadedWithTheSourceKey()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cleanup();
        StoreContact('C1', 'KEEP');
        Cont.SetLoadFields(Name);
        Cont.Get('C1');
        FillSource(Cust);
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/KEEP');
    end;

    [Test]
    procedure Source_AfterGetBySystemId_TargetAfterInit()
    var Cust: Record "TRS Customer"; Other: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        StoreSource();
        Other.Get('C1');
        Cust.GetBySystemId(Other.SystemId);
        Cont.Init();
        Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Result(Cont), 'C1/Adam/KEEP');
    end;
    [Test]
    procedure Key_FourFields_SourceAfterGet_TargetAfterInit()
    var Cust: Record "TRS Long Cust"; Cont: Record "TRS Long Cont"; Id: Guid;
    begin
        Cust.DeleteAll(false);
        Id := '{11111111-2222-3333-4444-555555555555}';
        Cust."No." := 'K1'; Cust."Name Part" := 'Part'; Cust."Ref Id" := Id; Cust."Line No." := 10000;
        Cust.Name := 'Adam'; Cust.Insert(false);
        Clear(Cust); Cust.Get('K1', 'Part', Id, 10000);
        Cont.Init();
        Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust);
        Check(Cont."No." + '/' + Cont."Name Part" + '/' + Format(Cont."Line No.", 0, 9) + '/' + Cont.Name + '/' + Cont."Prior No.", 'K1/Part/10000/Adam/KEEP');
        if Cont."Ref Id" <> Id then
            Error('got another Ref Id');
    end;

    [Test]
    procedure Key_IntegerThenCode20_SourceBuilt_TargetAfterGet()
    var Cust: Record "TRS Rev Cust"; Cont: Record "TRS Rev Cont";
    begin
        Cont.DeleteAll(false);
        Cont."Line No." := 20000; Cont."No." := 'K2'; Cont."Prior No." := 'KEEP'; Cont.Insert(false);
        Clear(Cont); Cont.Get(20000, 'K2');
        Cust."Line No." := 10000; Cust."No." := 'K1'; Cust.Name := 'Adam';
        Cont.TransferFields(Cust);
        Check(Format(Cont."Line No.", 0, 9) + '/' + Cont."No." + '/' + Cont.Name + '/' + Cont."Prior No.", '10000/K1/Adam/KEEP');
    end;
}

// What the cells do not measure keeps main's answer.
codeunit 50512 "TRS Neighbors"
{
    Subtype = Test;

    local procedure Check(Got: Text; Want: Text)
    begin
        if Got <> Want then
            Error('got %1, want %2', Got, Want);
    end;

    [Test]
    procedure Main_InitPrimaryKeyFalse_SkipTrue_SourceBuilt()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cust."No." := 'C1'; Cust.Name := 'Adam';
        Cont.Init();
        Cont."No." := 'K1';
        Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust, false, true);
        Check(Cont."No." + '/' + Cont.Name + '/' + Cont."Prior No.", 'K1/Adam/KEEP');
    end;

    [Test]
    procedure Main_InitPrimaryKeyFalse_TemporarySource()
    var Cust: Record "TRS Customer" temporary; Cont: Record "TRS Contact";
    begin
        Cust."No." := 'C1'; Cust.Name := 'Adam'; Cust.Insert();
        Cont.Init();
        Cont."No." := 'K1';
        Cont."Prior No." := 'KEEP';
        Cont.TransferFields(Cust, false);
        Check(Cont."No." + '/' + Cont.Name + '/' + Cont."Prior No.", 'K1/Adam/KEEP');
    end;

    [Test]
    procedure PairA_Code20IntoCode5_TemporarySource()
    var L: Record "TRS Left A" temporary; R: Record "TRS Right A";
    begin
        L."No." := 'L1'; L.Name := 'Adam'; L.Insert();
        R.Init();
        R.Tier := 'KEEP';
        R.TransferFields(L);
        Check(R."No." + '/' + R.Name + '/' + R.Tier, 'L1/Adam/KEEP');
    end;

    [Test]
    procedure PairA_Code20IntoCode5_TargetAfterGet()
    var L: Record "TRS Left A"; R: Record "TRS Right A"; Del: Record "TRS Right A";
    begin
        Del.DeleteAll();
        R."No." := 'R1'; R.Tier := 'OLD'; R.Insert();
        Clear(R); R.Get('R1');
        L."No." := 'L1'; L.Name := 'Adam';
        R.TransferFields(L);
        Check(R."No." + '/' + R.Name + '/' + R.Tier, 'L1/Adam/OLD');
    end;

    [Test]
    procedure PairD_RemovedIntoPendingTarget_TargetAfterInit()
    var L: Record "TRS Left D"; R: Record "TRS Right D";
    begin
        L."No." := 'L1'; L.Name := 'Adam';
        R.Init();
        R.Pend := 'KEEP';
        R.TransferFields(L);
        Check(R."No." + '/' + R.Name + '/' + R.Pend, 'L1/Adam/KEEP');
    end;

    [Test]
    procedure PairF_EnumOfAnotherApp_TargetAfterInit()
    var L: Record "TRS Left F"; R: Record "TRS Right F";
    begin
        L."No." := 'L1'; L.Name := 'Adam';
        R.Init();
        R.Kind := R.Kind::Two;
        R.TransferFields(L);
        Check(R."No." + '/' + R.Name + '/' + Format(R.Kind), 'L1/Adam/Two');
    end;

    // The pairs of the grid and the other call forms were measured against a buffer on the target side only.
    [Test]
    procedure PairA_Code20IntoCode5_RowSource_RowTarget()
    var L: Record "TRS Left A"; R: Record "TRS Right A"; DelL: Record "TRS Left A"; DelR: Record "TRS Right A";
    begin
        DelL.DeleteAll(); DelR.DeleteAll();
        L."No." := 'L1'; L.Name := 'Adam'; L.Insert();
        R."No." := 'R1'; R.Tier := 'OLD'; R.Insert();
        Clear(L); L.Get('L1');
        Clear(R); R.Get('R1');
        R.TransferFields(L);
        Check(R."No." + '/' + R.Name + '/' + R.Tier, 'L1/Adam/OLD');
    end;

    [Test]
    procedure Main_InitPrimaryKeyFalse_RowSource_RowTarget()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact"; DelCust: Record "TRS Customer"; DelCont: Record "TRS Contact";
    begin
        DelCust.DeleteAll(false); DelCont.DeleteAll(false);
        Cust."No." := 'C1'; Cust.Name := 'Adam'; Cust.Insert(false);
        Cont."No." := 'X1'; Cont."Prior No." := 'OLD'; Cont.Insert(false);
        Clear(Cust); Cust.Get('C1');
        Clear(Cont); Cont.Get('X1');
        Cont.TransferFields(Cust, false);
        Check(Cont."No." + '/' + Cont.Name + '/' + Cont."Prior No.", 'X1/Adam/OLD');
    end;

    // A closed enum (`Extensible = false`) of the tables' app: main answers it through transferfields-removed-source (a pass on
    // both), the cells :3274-:3322 measured it too.

    [Test]
    procedure PairE_ClosedEnum_TargetAfterInit()
    var L: Record "TRS Left E"; R: Record "TRS Right E";
    begin
        L."No." := 'L1'; L.Name := 'Adam';
        R.Init();
        R.Kind := R.Kind::Two;
        R.TransferFields(L);
        Check(R."No." + '/' + R.Name + '/' + Format(R.Kind), 'L1/Adam/Two');
    end;

    // The own tables of one app with both fields in it: the cells :3340-:3599 ran four states of a source; the state of a stored
    // source decided answers in this layout in corpus PR 2067, so the layout keeps main's answer.

    [Test]
    procedure OwnA_Code20IntoCode5_TargetAfterInit()
    var L: Record "TRS Own Src"; R: Record "TRS Own Tgt";
    begin
        L."No." := 'L1'; L.Name := 'Adam';
        R.Init();
        R.Tier := 'KEEP';
        R.TransferFields(L);
        Check(R."No." + '/' + R.Name + '/' + R.Tier, 'L1/Adam/KEEP');
    end;

    [Test]
    procedure OwnA_Code20IntoCode5_SourceAfterGetAndModify()
    var L: Record "TRS Own Src"; R: Record "TRS Own Tgt"; Del: Record "TRS Own Src";
    begin
        Del.DeleteAll();
        L."No." := 'L1'; L.Name := 'Adam'; L.Insert();
        Clear(L); L.Get('L1'); L.Name := 'Eve'; L.Modify();
        R.Init();
        R.Tier := 'KEEP';
        R.TransferFields(L);
        Check(R."No." + '/' + R.Name + '/' + R.Tier, 'L1/Eve/KEEP');
    end;

    // Cells that wait for the follow-up: the call form with InitPrimaryKeyFields false, the
    // six removed types into four target types (:1816-:2037) and the same-type pairs (:2052-:2155) ran a few states of a stored source only.

    // The arguments of the call.

    [Test]
    procedure Arguments_InitPrimaryKeyFieldsFalse_TargetAfterInit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact"; Del: Record "TRS Customer";
    begin
        Del.DeleteAll(false);
        Cust."No." := 'C1'; Cust.Name := 'Adam'; Cust.Insert(false);
        Cust.Get('C1');
        Cont.Init();
        Cont."No." := 'K1';
        Cont.TransferFields(Cust, false);
        Check(Cont."No." + '/' + Cont.Name + '/' + Cont."Prior No.", 'K1/Adam/');
    end;

    // The other pairs: a target after Init, a source built or read by Get and Modified.

    [Test]
    procedure PairA_Code20IntoCode5_TargetAfterInit()
    var L: Record "TRS Left A"; R: Record "TRS Right A";
    begin
        L."No." := 'L1'; L.Name := 'Adam';
        R.Init();
        R.Tier := 'KEEP';
        R.TransferFields(L);
        Check(R."No." + '/' + R.Name + '/' + R.Tier, 'L1/Adam/KEEP');
    end;

    [Test]
    procedure PairA_Code20IntoCode5_SourceAfterGetAndModify()
    var L: Record "TRS Left A"; R: Record "TRS Right A"; Del: Record "TRS Left A";
    begin
        Del.DeleteAll();
        L."No." := 'L1'; L.Name := 'Adam'; L.Insert();
        Clear(L); L.Get('L1'); L.Name := 'Eve'; L.Modify();
        R.Init();
        R.Tier := 'KEEP';
        R.TransferFields(L);
        Check(R."No." + '/' + R.Name + '/' + R.Tier, 'L1/Eve/KEEP');
    end;

    [Test]
    procedure PairB_DateIntoDate_TargetAfterInit()
    var L: Record "TRS Left B"; R: Record "TRS Right B";
    begin
        L."No." := 'L1'; L.Name := 'Adam';
        R.Init();
        R.Flag := DMY2Date(1, 2, 2025);
        R.TransferFields(L);
        Check(R."No." + '/' + R.Name + '/' + Format(R.Flag, 0, 9), 'L1/Adam/2025-02-01');
    end;

    [Test]
    procedure PairC_RemovedIntoRemoved_TargetAfterInit()
    var L: Record "TRS Left C"; R: Record "TRS Right C";
    begin
        L."No." := 'L1'; L.Name := 'Adam';
        R.Init();
        R.TransferFields(L);
        Check(R."No." + '/' + R.Name, 'L1/Adam');
    end;
    // A primary key with a field of a type no probe ran, a target key field of another number (the copy would leave the key) and a partly loaded
    // target whose key is not the source's.

    [Test]
    procedure Key_Code30_SourceBuilt_TargetAfterInit()
    var Cust: Record "TRS Wide Cust"; Cont: Record "TRS Wide Cont";
    begin
        Cust."No." := 'C1'; Cust.Name := 'Adam';
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Cont."No." + '/' + Cont.Name + '/' + Cont."Prior No.", 'C1/Adam/');
    end;

    [Test]
    procedure Key_AnotherFieldNumber_SourceBuilt_TargetAfterInit()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Num Cont";
    begin
        Cust."No." := 'C1'; Cust.Name := 'Adam';
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Cont."No." + '/' + Cont.Name + '/' + Cont."Prior No.", '/Adam/');
    end;

    [Test]
    procedure Target_PartiallyLoadedWithAnotherKey()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact";
    begin
        Cont.DeleteAll(false);
        Cont."No." := 'X1'; Cont."Prior No." := 'KEEP'; Cont.Insert(false);
        Clear(Cont);
        Cont.SetLoadFields(Name);
        Cont.Get('X1');
        Cust."No." := 'C1'; Cust.Name := 'Adam';
        Cont.TransferFields(Cust);
        Check(Cont."No." + '/' + Cont.Name, 'C1/Adam');
    end;
    [Test]
    procedure Key_FourFieldsWithABigInteger_SourceBuilt_TargetAfterInit()
    var Cust: Record "TRS Big Cust"; Cont: Record "TRS Big Cont";
    begin
        Cust."No." := 'C1'; Cust."Line No." := 1; Cust."Big No." := 2; Cust.Name := 'Adam';
        Cont.Init();
        Cont.TransferFields(Cust);
        Check(Cont."No." + '/' + Cont.Name + '/' + Cont."Prior No.", 'C1/Adam/');
    end;
}

// A FlowField of the target with the number of the removed source field: only stored fields move, so the rule is never asked.
codeunit 50518 "TRS Neighbors Flow"
{
    Subtype = Test;

    [Test]
    procedure PairG_RemovedCode10_IntoFlowField()
    var L: Record "TRS Left G"; R: Record "TRS Right G";
    begin
        L."No." := 'L1'; L.Name := 'Adam';
        R.Init();
        R.TransferFields(L);
        if R."No." + '/' + R.Name <> 'L1/Adam' then
            Error('got %1/%2', R."No.", R.Name);
    end;
}

// A page's Rec as the target in an invoked action (:4145, :4160): the page engine refuses the action after the copy, which moves
// the primary key of the row in Rec. Main refuses one step earlier, at TransferFields.
codeunit 50519 "TRS Neighbors Action"
{
    Subtype = Test;

    [Test]
    procedure Frame_PageRecIsTarget_InvokedAction()
    var Cust: Record "TRS Customer"; Cont: Record "TRS Contact"; Log: Codeunit "TRS Page Log"; P: TestPage "TRS Contact Action Card";
    begin
        Cust.DeleteAll(false);
        Cont.DeleteAll(false);
        Cust."No." := 'C1'; Cust.Name := 'Adam'; Cust.Insert(false);
        Cont."No." := 'X1'; Cont."Prior No." := 'KEEP'; Cont.Insert(false);
        P.OpenEdit();
        P.TransferNow.Invoke();
        P.Close();
        if Log.Get() <> 'C1/Adam/KEEP' then
            Error('got %1', Log.Get());
    end;
}
