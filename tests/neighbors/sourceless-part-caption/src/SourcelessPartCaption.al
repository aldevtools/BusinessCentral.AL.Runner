// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/testpart/testpart-caption-method
// Scope: in-scope (Cloud-compatible)
// Fixtures used: Probe Observer, SourcelessPartCaptionPages.al
// BC versions: 27.5+
//
// TestPart.Caption() of a part page WITHOUT a source table: host page type x host with or without a source table x way the
// host opens (content area and FactBoxes, CardPart, ListPart and List page as a part), each call before the read, and each
// source of the caption. The part shows its declared caption; a CurrPage.Caption the part sets is never shown, except after
// the host's View action; a DataCaptionExpression shows its value alone.
// Skipped: a part inside a part (a TestPage cannot name it, AL0132), a Card page as a part (the host does not open with
// it), OpenNew of a host without a source table or of a Worksheet, and New() of the part (all refused by BC), a RoleCenter
// host opened by Page.Run or trapped (ends the test with a CLR exception), and the Edit
// action of a host without a source table (ends the test with a CLR exception).

codeunit 92482 "TP SPC Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Captions: List of [Text];

    local procedure Initialize()
    var
        Row: Record "TP SPC Row";
    begin
        Clear(Captions);
        Row.DeleteAll();
        Row.Init();
        Row."Entry No." := 1;
        Row.Insert();
        Row."Entry No." := 2;
        Row.Insert();
    end;

    [Test]
    procedure Card_OpenEdit_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_OpenView_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_Trap_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.Trap();
        Page.Run(Page::"TP SPC Card Host");
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure CardModal(var Host: TestPage "TP SPC Card Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Card_RunModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.RunModal(Page::"TP SPC Card Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_VarRun_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
        HostPage: Page "TP SPC Card Host";
    begin
        Initialize();
        Host.Trap();
        HostPage.Run();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Card_VarModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC Card Host";
    begin
        Initialize();
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('CardModal')]
    procedure Card_Lookup_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC Card Host";
    begin
        Initialize();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [PageHandler]
    procedure CardPage(var Host: TestPage "TP SPC Card Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('CardPage')]
    procedure Card_PageHandler_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.Run(Page::"TP SPC Card Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_OpenEdit_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_OpenView_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_OpenNew_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenNew();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_Trap_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.Trap();
        Page.Run(Page::"TP SPC Card Rec Host");
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure CardRecModal(var Host: TestPage "TP SPC Card Rec Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('CardRecModal')]
    procedure CardRec_RunModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.RunModal(Page::"TP SPC Card Rec Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_VarRun_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
        HostPage: Page "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.Trap();
        HostPage.Run();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('CardRecModal')]
    procedure CardRec_VarModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC Card Rec Host";
    begin
        Initialize();
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('CardRecModal')]
    procedure CardRec_Lookup_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC Card Rec Host";
    begin
        Initialize();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [PageHandler]
    procedure CardRecPage(var Host: TestPage "TP SPC Card Rec Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('CardRecPage')]
    procedure CardRec_PageHandler_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.Run(Page::"TP SPC Card Rec Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Document_OpenEdit_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Document Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Document_OpenView_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Document Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Document_Trap_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Document Host";
    begin
        Initialize();
        Host.Trap();
        Page.Run(Page::"TP SPC Document Host");
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure DocumentModal(var Host: TestPage "TP SPC Document Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('DocumentModal')]
    procedure Document_RunModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.RunModal(Page::"TP SPC Document Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Document_VarRun_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Document Host";
        HostPage: Page "TP SPC Document Host";
    begin
        Initialize();
        Host.Trap();
        HostPage.Run();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('DocumentModal')]
    procedure Document_VarModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC Document Host";
    begin
        Initialize();
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('DocumentModal')]
    procedure Document_Lookup_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC Document Host";
    begin
        Initialize();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [PageHandler]
    procedure DocumentPage(var Host: TestPage "TP SPC Document Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('DocumentPage')]
    procedure Document_PageHandler_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.Run(Page::"TP SPC Document Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure DocumentRec_OpenEdit_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Document Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure DocumentRec_OpenView_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Document Rec Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure DocumentRec_OpenNew_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Document Rec Host";
    begin
        Initialize();
        Host.OpenNew();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure DocumentRec_Trap_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Document Rec Host";
    begin
        Initialize();
        Host.Trap();
        Page.Run(Page::"TP SPC Document Rec Host");
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure DocumentRecModal(var Host: TestPage "TP SPC Document Rec Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('DocumentRecModal')]
    procedure DocumentRec_RunModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.RunModal(Page::"TP SPC Document Rec Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure DocumentRec_VarRun_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Document Rec Host";
        HostPage: Page "TP SPC Document Rec Host";
    begin
        Initialize();
        Host.Trap();
        HostPage.Run();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('DocumentRecModal')]
    procedure DocumentRec_VarModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC Document Rec Host";
    begin
        Initialize();
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('DocumentRecModal')]
    procedure DocumentRec_Lookup_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC Document Rec Host";
    begin
        Initialize();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [PageHandler]
    procedure DocumentRecPage(var Host: TestPage "TP SPC Document Rec Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('DocumentRecPage')]
    procedure DocumentRec_PageHandler_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.Run(Page::"TP SPC Document Rec Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure ListPlus_OpenEdit_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC ListPlus Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure ListPlus_OpenView_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC ListPlus Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure ListPlus_Trap_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC ListPlus Host";
    begin
        Initialize();
        Host.Trap();
        Page.Run(Page::"TP SPC ListPlus Host");
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure ListPlusModal(var Host: TestPage "TP SPC ListPlus Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('ListPlusModal')]
    procedure ListPlus_RunModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.RunModal(Page::"TP SPC ListPlus Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure ListPlus_VarRun_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC ListPlus Host";
        HostPage: Page "TP SPC ListPlus Host";
    begin
        Initialize();
        Host.Trap();
        HostPage.Run();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('ListPlusModal')]
    procedure ListPlus_VarModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC ListPlus Host";
    begin
        Initialize();
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('ListPlusModal')]
    procedure ListPlus_Lookup_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC ListPlus Host";
    begin
        Initialize();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [PageHandler]
    procedure ListPlusPage(var Host: TestPage "TP SPC ListPlus Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('ListPlusPage')]
    procedure ListPlus_PageHandler_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.Run(Page::"TP SPC ListPlus Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure ListPlusRec_OpenEdit_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC ListPlus Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure ListPlusRec_OpenView_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC ListPlus Rec Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure ListPlusRec_OpenNew_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC ListPlus Rec Host";
    begin
        Initialize();
        Host.OpenNew();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure ListPlusRec_Trap_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC ListPlus Rec Host";
    begin
        Initialize();
        Host.Trap();
        Page.Run(Page::"TP SPC ListPlus Rec Host");
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure ListPlusRecModal(var Host: TestPage "TP SPC ListPlus Rec Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('ListPlusRecModal')]
    procedure ListPlusRec_RunModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.RunModal(Page::"TP SPC ListPlus Rec Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure ListPlusRec_VarRun_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC ListPlus Rec Host";
        HostPage: Page "TP SPC ListPlus Rec Host";
    begin
        Initialize();
        Host.Trap();
        HostPage.Run();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('ListPlusRecModal')]
    procedure ListPlusRec_VarModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC ListPlus Rec Host";
    begin
        Initialize();
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('ListPlusRecModal')]
    procedure ListPlusRec_Lookup_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC ListPlus Rec Host";
    begin
        Initialize();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [PageHandler]
    procedure ListPlusRecPage(var Host: TestPage "TP SPC ListPlus Rec Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('ListPlusRecPage')]
    procedure ListPlusRec_PageHandler_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.Run(Page::"TP SPC ListPlus Rec Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenEdit_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC List Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure List_OpenView_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC List Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure List_Trap_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC List Host";
    begin
        Initialize();
        Host.Trap();
        Page.Run(Page::"TP SPC List Host");
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure ListModal(var Host: TestPage "TP SPC List Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure List_RunModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.RunModal(Page::"TP SPC List Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure List_VarRun_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC List Host";
        HostPage: Page "TP SPC List Host";
    begin
        Initialize();
        Host.Trap();
        HostPage.Run();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure List_VarModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC List Host";
    begin
        Initialize();
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('ListModal')]
    procedure List_Lookup_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC List Host";
    begin
        Initialize();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [PageHandler]
    procedure ListPage(var Host: TestPage "TP SPC List Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('ListPage')]
    procedure List_PageHandler_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.Run(Page::"TP SPC List Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure ListRec_OpenEdit_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC List Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure ListRec_OpenView_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC List Rec Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure ListRec_OpenNew_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC List Rec Host";
    begin
        Initialize();
        Host.OpenNew();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure ListRec_Trap_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC List Rec Host";
    begin
        Initialize();
        Host.Trap();
        Page.Run(Page::"TP SPC List Rec Host");
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure ListRecModal(var Host: TestPage "TP SPC List Rec Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('ListRecModal')]
    procedure ListRec_RunModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.RunModal(Page::"TP SPC List Rec Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure ListRec_VarRun_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC List Rec Host";
        HostPage: Page "TP SPC List Rec Host";
    begin
        Initialize();
        Host.Trap();
        HostPage.Run();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('ListRecModal')]
    procedure ListRec_VarModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC List Rec Host";
    begin
        Initialize();
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('ListRecModal')]
    procedure ListRec_Lookup_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC List Rec Host";
    begin
        Initialize();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [PageHandler]
    procedure ListRecPage(var Host: TestPage "TP SPC List Rec Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('ListRecPage')]
    procedure ListRec_PageHandler_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.Run(Page::"TP SPC List Rec Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Worksheet_OpenEdit_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Worksheet Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Worksheet_OpenView_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Worksheet Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Worksheet_Trap_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Worksheet Host";
    begin
        Initialize();
        Host.Trap();
        Page.Run(Page::"TP SPC Worksheet Host");
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure WorksheetModal(var Host: TestPage "TP SPC Worksheet Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('WorksheetModal')]
    procedure Worksheet_RunModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.RunModal(Page::"TP SPC Worksheet Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Worksheet_VarRun_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Worksheet Host";
        HostPage: Page "TP SPC Worksheet Host";
    begin
        Initialize();
        Host.Trap();
        HostPage.Run();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('WorksheetModal')]
    procedure Worksheet_VarModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC Worksheet Host";
    begin
        Initialize();
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('WorksheetModal')]
    procedure Worksheet_Lookup_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC Worksheet Host";
    begin
        Initialize();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [PageHandler]
    procedure WorksheetPage(var Host: TestPage "TP SPC Worksheet Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('WorksheetPage')]
    procedure Worksheet_PageHandler_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.Run(Page::"TP SPC Worksheet Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure WorksheetRec_OpenEdit_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Worksheet Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure WorksheetRec_OpenView_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Worksheet Rec Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure WorksheetRec_Trap_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Worksheet Rec Host";
    begin
        Initialize();
        Host.Trap();
        Page.Run(Page::"TP SPC Worksheet Rec Host");
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure WorksheetRecModal(var Host: TestPage "TP SPC Worksheet Rec Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('WorksheetRecModal')]
    procedure WorksheetRec_RunModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.RunModal(Page::"TP SPC Worksheet Rec Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure WorksheetRec_VarRun_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Worksheet Rec Host";
        HostPage: Page "TP SPC Worksheet Rec Host";
    begin
        Initialize();
        Host.Trap();
        HostPage.Run();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Observe('FCard', Host.FCard.Caption());
        Observer.Observe('FSet', Host.FSet.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('WorksheetRecModal')]
    procedure WorksheetRec_VarModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC Worksheet Rec Host";
    begin
        Initialize();
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('WorksheetRecModal')]
    procedure WorksheetRec_Lookup_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC Worksheet Rec Host";
    begin
        Initialize();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [PageHandler]
    procedure WorksheetRecPage(var Host: TestPage "TP SPC Worksheet Rec Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
        Captions.Add(Host.FCard.Caption());
        Captions.Add(Host.FSet.Caption());
    end;

    [Test]
    [HandlerFunctions('WorksheetRecPage')]
    procedure WorksheetRec_PageHandler_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.Run(Page::"TP SPC Worksheet Rec Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Observe('FCard', Captions.Get(6));
        Observer.Observe('FSet', Captions.Get(7));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Expect('FCard', 'Card Cap');
        Observer.Expect('FSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure NavigatePage_OpenEdit_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC NavigatePage Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure NavigatePage_OpenView_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC NavigatePage Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure NavigatePage_Trap_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC NavigatePage Host";
    begin
        Initialize();
        Host.Trap();
        Page.Run(Page::"TP SPC NavigatePage Host");
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure NavigatePageModal(var Host: TestPage "TP SPC NavigatePage Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
    end;

    [Test]
    [HandlerFunctions('NavigatePageModal')]
    procedure NavigatePage_RunModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.RunModal(Page::"TP SPC NavigatePage Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure NavigatePage_VarRun_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC NavigatePage Host";
        HostPage: Page "TP SPC NavigatePage Host";
    begin
        Initialize();
        Host.Trap();
        HostPage.Run();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('NavigatePageModal')]
    procedure NavigatePage_VarModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC NavigatePage Host";
    begin
        Initialize();
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('NavigatePageModal')]
    procedure NavigatePage_Lookup_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC NavigatePage Host";
    begin
        Initialize();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [PageHandler]
    procedure NavigatePagePage(var Host: TestPage "TP SPC NavigatePage Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
    end;

    [Test]
    [HandlerFunctions('NavigatePagePage')]
    procedure NavigatePage_PageHandler_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.Run(Page::"TP SPC NavigatePage Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure NavigatePageRec_OpenEdit_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC NavigatePage Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure NavigatePageRec_OpenView_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC NavigatePage Rec Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure NavigatePageRec_OpenNew_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC NavigatePage Rec Host";
    begin
        Initialize();
        Host.OpenNew();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure NavigatePageRec_Trap_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC NavigatePage Rec Host";
    begin
        Initialize();
        Host.Trap();
        Page.Run(Page::"TP SPC NavigatePage Rec Host");
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure NavigatePageRecModal(var Host: TestPage "TP SPC NavigatePage Rec Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
    end;

    [Test]
    [HandlerFunctions('NavigatePageRecModal')]
    procedure NavigatePageRec_RunModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.RunModal(Page::"TP SPC NavigatePage Rec Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure NavigatePageRec_VarRun_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC NavigatePage Rec Host";
        HostPage: Page "TP SPC NavigatePage Rec Host";
    begin
        Initialize();
        Host.Trap();
        HostPage.Run();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('NavigatePageRecModal')]
    procedure NavigatePageRec_VarModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC NavigatePage Rec Host";
    begin
        Initialize();
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('NavigatePageRecModal')]
    procedure NavigatePageRec_Lookup_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC NavigatePage Rec Host";
    begin
        Initialize();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [PageHandler]
    procedure NavigatePageRecPage(var Host: TestPage "TP SPC NavigatePage Rec Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
    end;

    [Test]
    [HandlerFunctions('NavigatePageRecPage')]
    procedure NavigatePageRec_PageHandler_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.Run(Page::"TP SPC NavigatePage Rec Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure StandardDialog_OpenEdit_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC StandardDialog Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure StandardDialog_OpenView_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC StandardDialog Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure StandardDialog_Trap_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC StandardDialog Host";
    begin
        Initialize();
        Host.Trap();
        Page.Run(Page::"TP SPC StandardDialog Host");
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure StandardDialogModal(var Host: TestPage "TP SPC StandardDialog Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
    end;

    [Test]
    [HandlerFunctions('StandardDialogModal')]
    procedure StandardDialog_RunModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.RunModal(Page::"TP SPC StandardDialog Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure StandardDialog_VarRun_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC StandardDialog Host";
        HostPage: Page "TP SPC StandardDialog Host";
    begin
        Initialize();
        Host.Trap();
        HostPage.Run();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('StandardDialogModal')]
    procedure StandardDialog_VarModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC StandardDialog Host";
    begin
        Initialize();
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('StandardDialogModal')]
    procedure StandardDialog_Lookup_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC StandardDialog Host";
    begin
        Initialize();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [PageHandler]
    procedure StandardDialogPage(var Host: TestPage "TP SPC StandardDialog Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
    end;

    [Test]
    [HandlerFunctions('StandardDialogPage')]
    procedure StandardDialog_PageHandler_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.Run(Page::"TP SPC StandardDialog Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure StandardDialogRec_OpenEdit_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC StandardDialog Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure StandardDialogRec_OpenView_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC StandardDialog Rec Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure StandardDialogRec_OpenNew_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC StandardDialog Rec Host";
    begin
        Initialize();
        Host.OpenNew();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure StandardDialogRec_Trap_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC StandardDialog Rec Host";
    begin
        Initialize();
        Host.Trap();
        Page.Run(Page::"TP SPC StandardDialog Rec Host");
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [ModalPageHandler]
    procedure StandardDialogRecModal(var Host: TestPage "TP SPC StandardDialog Rec Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
    end;

    [Test]
    [HandlerFunctions('StandardDialogRecModal')]
    procedure StandardDialogRec_RunModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.RunModal(Page::"TP SPC StandardDialog Rec Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure StandardDialogRec_VarRun_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC StandardDialog Rec Host";
        HostPage: Page "TP SPC StandardDialog Rec Host";
    begin
        Initialize();
        Host.Trap();
        HostPage.Run();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PList', Host.PList.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('StandardDialogRecModal')]
    procedure StandardDialogRec_VarModal_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC StandardDialog Rec Host";
    begin
        Initialize();
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    [HandlerFunctions('StandardDialogRecModal')]
    procedure StandardDialogRec_Lookup_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        HostPage: Page "TP SPC StandardDialog Rec Host";
    begin
        Initialize();
        HostPage.LookupMode(true);
        HostPage.RunModal();
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [PageHandler]
    procedure StandardDialogRecPage(var Host: TestPage "TP SPC StandardDialog Rec Host")
    begin
        Captions.Add(Host.PCard.Caption());
        Captions.Add(Host.PLines.Caption());
        Captions.Add(Host.PList.Caption());
        Captions.Add(Host.PSet.Caption());
        Captions.Add(Host.PSetLines.Caption());
    end;

    [Test]
    [HandlerFunctions('StandardDialogRecPage')]
    procedure StandardDialogRec_PageHandler_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
    begin
        Initialize();
        Page.Run(Page::"TP SPC StandardDialog Rec Host");
        Observer.Observe('PCard', Captions.Get(1));
        Observer.Observe('PLines', Captions.Get(2));
        Observer.Observe('PList', Captions.Get(3));
        Observer.Observe('PSet', Captions.Get(4));
        Observer.Observe('PSetLines', Captions.Get(5));
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PList', 'List Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterPartRead_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.PSet.VCtl.Value() = 'x' then;
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterPartSetValue_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.PSet.VCtl.SetValue(3);
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterPartAction_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.PSet.Count.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterPartUpdate_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.PSet.Upd.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterPartSetCaptionAction_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.PSet.SetCap.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterHostAction_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Plain.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterHostUpdate_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Upd.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterHostSetCaptionAction_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.SetCap.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterHostCallsPartProcedure_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.SetPart.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterHostSetsPartCaption_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.SetPartCap.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterHostCaptionRead_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.Caption() = 'x' then;
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterTwice_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.PSet.Caption() = 'x' then;
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterHostNext_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.Next() then;
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterHostFirst_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.First() then;
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterPartNext_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.PSet.Next() then;
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure Card_AfterPartFirst_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.PSet.First() then;
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterPartRead_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.PSet.VCtl.Value() = 'x' then;
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterPartSetValue_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.PSet.VCtl.SetValue(3);
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterPartAction_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.PSet.Count.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterPartUpdate_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.PSet.Upd.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterPartSetCaptionAction_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.PSet.SetCap.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterHostAction_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Plain.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterHostUpdate_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Upd.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterHostSetCaptionAction_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.SetCap.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterHostCallsPartProcedure_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.SetPart.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterHostSetsPartCaption_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.SetPartCap.Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterHostCaptionRead_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.Caption() = 'x' then;
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterTwice_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.PSet.Caption() = 'x' then;
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterHostNext_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.Next() then;
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterHostFirst_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.First() then;
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterPartNext_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.PSet.Next() then;
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterPartFirst_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.PSet.First() then;
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterHostEditAction_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Edit().Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_NoCaption_IsThePageName()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PBare', Host.PBare.Caption());
        Observer.Expect('PBare', 'TP SPC Bare Card');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_ListPartNoCaption_IsThePageName()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PBareLines', Host.PBareLines.Caption());
        Observer.Expect('PBareLines', 'TP SPC Bare Lines');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_CaptionML_IsTheEnuText()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PML', Host.PML.Caption());
        Observer.Expect('PML', 'ML Cap');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_SetInOnInit_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PInit', Host.PInit.Caption());
        Observer.Expect('PInit', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_SetInOnAfterGetCurrRecord_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCurr', Host.PCurr.Caption());
        Observer.Expect('PCurr', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_SetInOnAfterGetRecord_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PAft', Host.PAft.Caption());
        Observer.Expect('PAft', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_EmptyCaption_IsThePageName()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PEmpty', Host.PEmpty.Caption());
        Observer.Expect('PEmpty', 'TP SPC Empty Card');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_ListPartEmptyCaption_IsThePageName()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PEmptyLines', Host.PEmptyLines.Caption());
        Observer.Expect('PEmptyLines', 'TP SPC Empty Lines');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_SetByExtension_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PExtSet', Host.PExtSet.Caption());
        Observer.Expect('PExtSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_ControlCaption_IsThePartPages()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCtl', Host.PCtl.Caption());
        Observer.Expect('PCtl', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_ControlCaptionAndSet_IsThePartPages()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCtlSet', Host.PCtlSet.Caption());
        Observer.Expect('PCtlSet', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_ReadOnlyPart_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PRo', Host.PRo.Caption());
        Observer.Expect('PRo', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_DisabledPart_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PDis', Host.PDis.Caption());
        Observer.Expect('PDis', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_UpdatePropagationBoth_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PUpd', Host.PUpd.Caption());
        Observer.Expect('PUpd', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_Expression_AtOpen_IsTheValueAlone()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Expr Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PExpr', Host.PExpr.Caption());
        Observer.Expect('PExpr', 'E0-1');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_Expression_AfterPartRead_IsTheValueAlone()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Expr Host";
    begin
        Initialize();
        Host.OpenEdit();
        if Host.PExpr.VCtl.Value() = 'x' then;
        Observer.Observe('PExpr', Host.PExpr.Caption());
        Observer.Expect('PExpr', 'E0-1');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_Expression_AfterPartSetValue_IsTheValueAlone()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Expr Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.PExpr.VCtl.SetValue(3);
        Observer.Observe('PExpr', Host.PExpr.Caption());
        Observer.Expect('PExpr', 'E3-2');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_Expression_AfterPartAction_IsTheValueAlone()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Expr Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.PExpr.Count.Invoke();
        Observer.Observe('PExpr', Host.PExpr.Caption());
        Observer.Expect('PExpr', 'E1-3');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_Expression_AfterPartUpdate_IsTheValueAlone()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Expr Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.PExpr.Upd.Invoke();
        Observer.Observe('PExpr', Host.PExpr.Caption());
        Observer.Expect('PExpr', 'E0-3');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_EmptyExpression_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Expr Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PNoExpr', Host.PNoExpr.Caption());
        Observer.Expect('PNoExpr', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_ExtensionExpression_IsTheValueAlone()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Expr Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PExtExpr', Host.PExtExpr.Caption());
        Observer.Expect('PExtExpr', 'XExpr');
        Observer.Verify();
    end;

    [Test]
    procedure RoleCenter_OpenEdit_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC RoleCenter Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure RoleCenter_OpenEdit_PartCaption_ExpressionIsNotRead()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC RoleCenter Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PExpr', Host.PExpr.Caption());
        Observer.Expect('PExpr', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure RoleCenter_OpenView_PartCaption_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC RoleCenter Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PLines', Host.PLines.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PLines', 'Lines Cap');
        Observer.Expect('PSet', 'Card Cap');
        Observer.Expect('PSetLines', 'Lines Cap');
        Observer.Verify();
    end;

    [Test]
    procedure RoleCenter_OpenView_PartCaption_ExpressionIsNotRead()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC RoleCenter Host";
    begin
        Initialize();
        Host.OpenView();
        Observer.Observe('PExpr', Host.PExpr.Caption());
        Observer.Expect('PExpr', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_SetInFieldOnValidate_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.PField.VCtl.SetValue(3);
        Observer.Observe('PField', Host.PField.Caption());
        Observer.Expect('PField', 'Card Cap');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_German_CaptionML_IsTheGermanText()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
        Language: Integer;
    begin
        Initialize();
        Language := GlobalLanguage();
        GlobalLanguage(1031);
        Host.OpenEdit();
        Observer.Observe('PML', Host.PML.Caption());
        GlobalLanguage(Language);
        Observer.Expect('PML', 'Teil');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_German_NoTranslation_IsDeclared()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
        Language: Integer;
    begin
        Initialize();
        Language := GlobalLanguage();
        GlobalLanguage(1031);
        Host.OpenEdit();
        Observer.Observe('PCtl', Host.PCtl.Caption());
        Observer.Observe('PCtlSet', Host.PCtlSet.Caption());
        Observer.Observe('PBare', Host.PBare.Caption());
        GlobalLanguage(Language);
        Observer.Expect('PCtl', 'Card Cap');
        Observer.Expect('PCtlSet', 'Card Cap');
        Observer.Expect('PBare', 'TP SPC Bare Card');
        Observer.Verify();
    end;
}

// Main answers these right when nothing stopped their codeunit before.
codeunit 92483 "TP SPC Main Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Captions: List of [Text];

    local procedure Initialize()
    var
        Row: Record "TP SPC Row";
    begin
        Clear(Captions);
        Row.DeleteAll();
        Row.Init();
        Row."Entry No." := 1;
        Row.Insert();
        Row."Entry No." := 2;
        Row.Insert();
    end;

    [Test]
    procedure Card_AfterHostViewAction_PartCaption_IsTheSetOne()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.View().Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Set Open');
        Observer.Expect('PSetLines', 'Set Open');
        Observer.Verify();
    end;

    [Test]
    procedure CardRec_AfterHostViewAction_PartCaption_IsTheSetOne()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Card Rec Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.View().Invoke();
        Observer.Observe('PCard', Host.PCard.Caption());
        Observer.Observe('PSet', Host.PSet.Caption());
        Observer.Observe('PSetLines', Host.PSetLines.Caption());
        Observer.Expect('PCard', 'Card Cap');
        Observer.Expect('PSet', 'Set Open');
        Observer.Expect('PSetLines', 'Set Open');
        Observer.Verify();
    end;

    [Test]
    procedure PartCaption_ExtensionCaption_IsTheExtensions()
    var
        Observer: Codeunit "Probe Observer";
        Host: TestPage "TP SPC Kinds Host";
    begin
        Initialize();
        Host.OpenEdit();
        Observer.Observe('PExt', Host.PExt.Caption());
        Observer.Expect('PExt', 'Ext Cap');
        Observer.Verify();
    end;
}
