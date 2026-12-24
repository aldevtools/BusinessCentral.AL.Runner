// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/system/system-clearall-method
// Scope: in-scope
// Fixtures used: Probe Observer (codeunit 69160) and the "CNP Call" objects of ClearSharedCodeunitCallKinds.al and ClearSharedCodeunitCallKindsMore.al
// Probe: which kinds of calls may stand between a [Test] method and the library that runs the holder of a never-called
// register, one kind per cell (see ClearSharedCodeunitCallKindsMore.al; the first 73 kinds are in "CNP Call Kind Test"). Every cell runs its path twice: mode 1, the owner writes
// Cnt 21 right after its ClearAll; mode 2, the owner runs the register right after its ClearAll and the library runs it again.
// Readings as in "CNP Path Test" (88422): owner, end, after, second, cleared, entries. al-runner issues 10622 and 11337.
// local object: the test commits, and the calls under test are those of the objects of ClearSharedCodeunitCallKinds.al.
// BC versions: 27, 28, 29
codeunit 84859 "CNP Call More Test"
{
    Subtype = Test;

    [Test]
    procedure XmlPortImportOnAfterInitRecord()
    // CLAIM: the OnAfterInitRecord trigger of an xmlport table element, run by an import, calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Data: Record "CNP Call Journal" temporary;
        Stream: OutStream;
        Source: InStream;
    begin
        Check.Start(1, 'ImportOnAfterInitRecord');
        Data.Data.CreateOutStream(Stream);
        Stream.WriteText('<root><Journal><No>2</No></Journal></root>');
        Data.Data.CreateInStream(Source);
        XmlPort.Import(XmlPort::"CNP Call Import", Source);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'ImportOnAfterInitRecord');
        Data.Data.CreateOutStream(Stream);
        Stream.WriteText('<root><Journal><No>2</No></Journal></root>');
        Data.Data.CreateInStream(Source);
        XmlPort.Import(XmlPort::"CNP Call Import", Source);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure XmlPortImportOnBeforeInsert()
    // CLAIM: the OnBeforeInsertRecord trigger of an xmlport table element, run by an import, calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Data: Record "CNP Call Journal" temporary;
        Stream: OutStream;
        Source: InStream;
    begin
        Check.Start(1, 'ImportOnBeforeInsert');
        Data.Data.CreateOutStream(Stream);
        Stream.WriteText('<root><Journal><No>2</No></Journal></root>');
        Data.Data.CreateInStream(Source);
        XmlPort.Import(XmlPort::"CNP Call Import", Source);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'ImportOnBeforeInsert');
        Data.Data.CreateOutStream(Stream);
        Stream.WriteText('<root><Journal><No>2</No></Journal></root>');
        Data.Data.CreateInStream(Source);
        XmlPort.Import(XmlPort::"CNP Call Import", Source);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PageOnLookup()
    // CLAIM: the OnLookup trigger of a page field calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Extra Page";
    begin
        Check.Start(1, 'PageOnLookup');
        Target.OpenEdit();
        Target.Txt.Lookup();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PageOnLookup');
        Target.OpenEdit();
        Target.Txt.Lookup();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PageOnAssistEdit()
    // CLAIM: the OnAssistEdit trigger of a page field calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Extra Page";
    begin
        Check.Start(1, 'PageOnAssistEdit');
        Target.OpenEdit();
        Target.Txt.AssistEdit();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PageOnAssistEdit');
        Target.OpenEdit();
        Target.Txt.AssistEdit();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PageOnQueryClosePage()
    // CLAIM: the OnQueryClosePage trigger of a page calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Extra Page";
    begin
        Check.Start(1, 'PageOnQueryClosePage');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PageOnQueryClosePage');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PagePartOnOpenPage()
    // CLAIM: the OnOpenPage trigger of a page part calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Extra Page";
    begin
        Check.Start(1, 'PartOnOpenPage');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PartOnOpenPage');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PagePartOnAction()
    // CLAIM: the OnAction trigger of an action of a page part calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Extra Page";
    begin
        Check.Start(1, 'PartOnAction');
        Target.OpenEdit();
        Target.Lines.PostPart.Invoke();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PartOnAction');
        Target.OpenEdit();
        Target.Lines.PostPart.Invoke();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PostingFilterPage')]
    procedure FilterPageHandler()
    // CLAIM: a [FilterPageHandler] calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Builder: FilterPageBuilder;
        Journal: Record "CNP Call Journal";
    begin
        Check.Start(1, '');
        Builder.AddRecord('J', Journal);
        Builder.RunModal();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Builder.AddRecord('J', Journal);
        Builder.RunModal();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PostingSessionSettings')]
    procedure SessionSettingsHandler()
    // CLAIM: a [SessionSettingsHandler] calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Settings: SessionSettings;
    begin
        Check.Start(1, '');
        Settings.Init();
        Settings.RequestSessionUpdate(false);
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Settings.Init();
        Settings.RequestSessionUpdate(false);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('PostingRecall')]
    procedure RecallNotificationHandler()
    // CLAIM: a [RecallNotificationHandler] calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Note: Notification;
    begin
        Check.Start(1, '');
        Note.Id := CreateGuid();
        Note.Message('a');
        Note.Recall();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Note.Id := CreateGuid();
        Note.Message('a');
        Note.Recall();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TestRunnerCodeunit()
    // CLAIM: a procedure of a codeunit with Subtype TestRunner calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: Codeunit "CNP Call Runner Unit";
    begin
        Check.Start(1, '');
        Target.PostPick();
        Check.ObserveWrite(Observer);
        Check.Start(2, '');
        Target.PostPick();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [FilterPageHandler]
    procedure PostingFilterPage(var Rec: RecordRef): Boolean
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
        exit(true);
    end;

    [SessionSettingsHandler]
    procedure PostingSessionSettings(var TheSettings: SessionSettings): Boolean
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
        exit(true);
    end;

    [RecallNotificationHandler]
    procedure PostingRecall(var Note: Notification): Boolean
    var
        Library: Codeunit "CNP Call Library";
    begin
        Library.PostPick();
        exit(true);
    end;

    [Test]
    procedure LocalTableSubscriberRunsHolder()
    // CLAIM: a local subscriber of the OnAfterInsertEvent of a table runs the holder itself; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CNP Call Trigger";
    begin
        Check.Start(1, 'SubRunsHolderLocal');
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'SubRunsHolderLocal');
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PublicTableSubscriberRunsHolder()
    // CLAIM: a public subscriber of the OnAfterInsertEvent of a table runs the holder itself; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CNP Call Trigger";
    begin
        Check.Start(1, 'SubRunsHolderPublic');
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'SubRunsHolderPublic');
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PublicTableSubscriberCallsLibrary()
    // CLAIM: a public subscriber of the OnAfterInsertEvent of a table calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CNP Call Trigger";
    begin
        Check.Start(1, 'SubPublicCalls');
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'SubPublicCalls');
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure TableSubscriberChain()
    // CLAIM: a table event subscriber inserts a row, whose own subscriber calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Row: Record "CNP Call Trigger";
    begin
        Check.Start(1, 'SubChain');
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveWrite(Observer);
        Check.Start(2, 'SubChain');
        Row.Init();
        Row."No." := 2;
        Row.Insert(true);
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure LibraryInsertSubscriberCallsLibrary()
    // CLAIM: an Insert inside a library procedure raises the OnAfterInsertEvent whose subscriber calls the library; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Library: Codeunit "CNP Call Insert Library";
    begin
        Check.Start(1, 'OnAfterInsertEvent');
        Library.Post();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'OnAfterInsertEvent');
        Library.Post();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure LibraryInsertSubscriberRunsHolder()
    // CLAIM: an Insert inside a library procedure raises the OnAfterInsertEvent whose subscriber runs the holder itself; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Library: Codeunit "CNP Call Insert Library";
    begin
        Check.Start(1, 'SubRunsHolderLocal');
        Library.Post();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'SubRunsHolderLocal');
        Library.Post();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;

    [Test]
    procedure PageSubscriberRunsHolder()
    // CLAIM: a subscriber of the OnOpenPageEvent of a page runs the holder itself; the holder reads the owner's write and then the cleared register, and an owner that runs the register makes entry 5.
    var
        Check: Codeunit "CNP Call Check";
        Observer: Codeunit "Probe Observer";
        Target: TestPage "CNP Call Page";
    begin
        Check.Start(1, 'PageSubRunsHolder');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveWrite(Observer);
        Check.Start(2, 'PageSubRunsHolder');
        Target.OpenEdit();
        Target.Close();
        Check.ObserveRun(Observer);
        Observer.Verify();
    end;
}
