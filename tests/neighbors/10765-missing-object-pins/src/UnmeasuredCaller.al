// The shapes that keep main's answer because BC names another object there (a page's own insert, a RunObject, an XmlPort import's
// insert) or because no cell has the name (a recall notification handler). Each test reads another part of the text.
codeunit 50841 "MN Kept Callers"
{
    Subtype = Test;
    TestPermissions = Disabled;

    trigger OnRun()
    var
        Ref: RecordRef;
    begin
        asserterror Ref.Open(99999999);
        InOnRun := GetLastErrorText();
    end;

    var
        InOnRun: Text;

    // The OnRun of a test codeunit is no test method: main's name, the test codeunit.
    [Test]
    procedure OnRunOfTheTestCodeunit_Table()
    begin
        if StrPos(InOnRun, 'from the object MN Kept Callers.') = 0 then
            Error('another text: %1', InOnRun);
    end;

    [Test]
    procedure PageInsert_OnInsert()
    var
        State: Codeunit "MCF State";
        Card: TestPage "MCF Card";
    begin
        Card.OpenNew();
        Card.Id.SetValue(7);
        State.Set('table OnInsert');
        asserterror Card.Close();
        Verify();
    end;

    [Test]
    procedure PageAction_RunObject()
    var
        State: Codeunit "MCF State";
        Card: TestPage "MCF Card";
    begin
        State.Set('');
        Card.OpenView();
        asserterror Card.ActRunObject.Invoke();
        Verify();
    end;

    [Test]
    procedure XmlPortImport_OnInsert()
    var
        State: Codeunit "MCF State";
        Blob: Record "MCF Row" temporary;
        InS: InStream;
        OutS: OutStream;
    begin
        Blob.Data.CreateOutStream(OutS);
        OutS.WriteText('<Root><Row><Id>1</Id></Row></Root>');
        Blob.Data.CreateInStream(InS);
        State.Set('table OnInsert');
        asserterror Xmlport.Import(Xmlport::"MCF Row XmlPort", InS);
        Verify();
    end;

    // BC names the page behind a field the page writes, also from a helper.
    [Test]
    procedure PageField_OnValidate_FromHelper()
    var
        State: Codeunit "MCF State";
        Inner: Codeunit "MCF Inner";
        Row: Record "MCF Row";
        Card: TestPage "MCF Card";
    begin
        Row.DeleteAll();
        Row.Insert();
        Card.OpenEdit();
        State.Set('OnValidate field');
        asserterror Inner.SetPageField(Card);
        State.Set('');
        if StrPos(GetLastErrorText(), 'from the object MN Kept Callers.') = 0 then
            Error('another text: %1', GetLastErrorText());
    end;

    // An attribute no cell has on the procedure that asks: main's name, the test codeunit.
    [Test]
    procedure ErrorBehaviorAttribute_Nested()
    var
        Unmeasured: Codeunit "MN Unmeasured Attribute";
    begin
        asserterror Unmeasured.RunMissing();
        if StrPos(GetLastErrorText(), 'from the object MN Kept Callers.') = 0 then
            Error('another text: %1', GetLastErrorText());
    end;

    [Test]
    procedure TryFunctionOfATable_Nested()
    var
        Caller: Codeunit "MN Attribute Caller";
    begin
        Caller.RunTry();
        if StrPos(GetLastErrorText(), 'from the object MN Kept Callers.') = 0 then
            Error('another text: %1', GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('SendNote,RecallGet')]
    procedure RecallHandler_RecordRefGetOpen()
    var
        Note: Notification;
    begin
        Note.Message('N');
        Note.Send();
        Note.Recall();
        Verify();
    end;

    [SendNotificationHandler]
    procedure SendNote(var Note: Notification): Boolean
    begin
    end;

    [RecallNotificationHandler]
    procedure RecallGet(var Note: Notification): Boolean
    var
        Ref: RecordRef;
        NoTable: RecordId;
    begin
        Ref.Open(Database::"MCF Row");
        Evaluate(NoTable, '99999999: 1');
        asserterror Ref.Get(NoTable);
    end;

    local procedure Verify()
    begin
        if StrPos(GetLastErrorText(), 'An object with that ID does not exist in the current application') = 0 then
            Error('another error: %1', GetLastErrorText());
    end;
}

codeunit 50842 "MN Unmeasured Attribute"
{
    [ErrorBehavior(ErrorBehavior::Collect)]
    procedure RunMissing()
    begin
        Codeunit.Run(99999999);
    end;
}

// A TryFunction of a table: no cell has an attribute on a procedure of another object than a codeunit.
table 50844 "MN Attribute Row"
{
    fields
    {
        field(1; Id; Integer) { }
    }

    [TryFunction]
    procedure TryMissing()
    begin
        Codeunit.Run(99999999);
    end;
}

codeunit 50846 "MN Attribute Caller"
{
    procedure RunTry()
    var
        Row: Record "MN Attribute Row";
    begin
        if Row.TryMissing() then;
    end;
}
