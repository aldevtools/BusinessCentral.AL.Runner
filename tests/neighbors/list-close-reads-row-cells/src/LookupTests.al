page 78490 "CRD L Part B"
{
    PageType = ListPart;
    SourceTable = "CRD Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(CloseIt)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('C' + Rec."No.");
    end;
}

page 78491 "CRD L Host B"
{
    PageType = Document;
    SourceTable = "CRD Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Part1; "CRD L Part B")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(CloseIt)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('g' + Rec."No.");
    end;

    trigger OnAfterGetCurrRecord()
    begin
        Log.Add('c' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('x' + Rec."No.");
    end;
}

page 78492 "CRD L Sheet Host"
{
    PageType = Worksheet;
    SourceTable = "CRD Host";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
            part(Part1; "CRD ListPart G")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
            part(Part2; "CRD ListPart 2")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(CloseIt)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('g' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('x' + Rec."No.");
    end;
}

page 78493 "CRD L List"
{
    PageType = List;
    SourceTable = "CRD Row";
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(CloseIt)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    CurrPage.Close();
                end;
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('Q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('X' + Rec."No.");
    end;
}

codeunit 78473 "CRD Lookup Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "CRD Row";
        Host: Record "CRD Host";
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";

    [Test]
    [HandlerFunctions('H_HostB_Lookup_OpenOnly_Cancel')]
    procedure HostB_Lookup_OpenOnly_Cancel()
    var
        Pg: Page "CRD L Host B";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=GA CA gH1 cH1 qH1 xH1; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_HostB_Lookup_PartNext_Cancel')]
    procedure HostB_Lookup_PartNext_Cancel()
    var
        Pg: Page "CRD L Host B";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=GB CB gH1 cH1 qH1 xH1; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_HostB_Lookup_PartNext_OK')]
    procedure HostB_Lookup_PartNext_OK()
    var
        Pg: Page "CRD L Host B";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=qH1 xH1; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_SheetHost_Lookup_OpenOnly_Cancel')]
    procedure SheetHost_Lookup_OpenOnly_Cancel()
    var
        Pg: Page "CRD L Sheet Host";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=GA HA gH1 qH1 xH1; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_SheetHost_Lookup_AllNext_Cancel')]
    procedure SheetHost_Lookup_AllNext_Cancel()
    var
        Pg: Page "CRD L Sheet Host";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=g q x; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_SheetHost_Lookup_AllNext_OK')]
    procedure SheetHost_Lookup_AllNext_OK()
    var
        Pg: Page "CRD L Sheet Host";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=q x; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_TwoParts_Lookup_OpenOnly_Cancel')]
    procedure TwoParts_Lookup_OpenOnly_Cancel()
    var
        Pg: Page "CRD Two Parts";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=GA HA qH1 xH1; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_TwoParts_Lookup_LinesNext_Cancel')]
    procedure TwoParts_Lookup_LinesNext_Cancel()
    var
        Pg: Page "CRD Two Parts";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=GB GB HA qH1 xH1; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_TwoParts_Lookup_BothNext_Cancel')]
    procedure TwoParts_Lookup_BothNext_Cancel()
    var
        Pg: Page "CRD Two Parts";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=GB GB HB HB qH1 xH1; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_SheetNew_Lookup_NextPastEnd_Cancel')]
    procedure SheetNew_Lookup_NextPastEnd_Cancel()
    var
        Pg: Page "CRD Sheet New";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=Q X; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_Sheet_Lookup_Last_Cancel')]
    procedure Sheet_Lookup_Last_Cancel()
    var
        Pg: Page "CRD Sheet G";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=GC GC QC XC; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_Dialog_Lookup_OpenOnly_Cancel')]
    procedure Dialog_Lookup_OpenOnly_Cancel()
    var
        Pg: Page "CRD Dialog G";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=GA QA XA; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_Dialog_Lookup_Next_Cancel')]
    procedure Dialog_Lookup_Next_Cancel()
    var
        Pg: Page "CRD Dialog G";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=GB GB QB XB; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_List_Lookup_Next_Close')]
    procedure List_Lookup_Next_Close()
    var
        Pg: Page "CRD L List";
    begin
        Seed(3);
        Pg.LookupMode(true);
        asserterror Pg.RunModal();
        Seen('close=GB QB XB; error=The RunModal procedure could not close the page 78473 as it has already been closed.; code=TestCodeUnit');
    end;

    [Test]
    [HandlerFunctions('H_List_Modal_Next_Close')]
    procedure List_Modal_Next_Close()
    var
        Pg: Page "CRD L List";
    begin
        Seed(3);
        asserterror Pg.RunModal();
        Seen('close=GB QB XB; error=The RunModal procedure could not close the page 78473 as it has already been closed.; code=TestCodeUnit');
    end;

    [Test]
    [HandlerFunctions('H_Left_Modal_OpenOnly')]
    procedure Left_Modal_OpenOnly()
    var
        Pg: Page "CRD L List";
    begin
        Seed(3);
        Pg.RunModal();
        Seen('close=QA XA; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_Left_Modal_AllNext')]
    procedure Left_Modal_AllNext()
    var
        Pg: Page "CRD L Sheet Host";
    begin
        Seed(3);
        Pg.RunModal();
        Seen('close=q x; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_Left_Lookup_AllNext')]
    procedure Left_Lookup_AllNext()
    var
        Pg: Page "CRD L Sheet Host";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=q x; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_Left_Run_Next')]
    procedure Left_Run_Next()
    begin
        Seed(3);
        Page.Run(Page::"CRD L List");
        Seen('close=GB QB XB; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_Code_Run_Next_CloseIt')]
    procedure Code_Run_Next_CloseIt()
    begin
        Seed(3);
        Page.Run(Page::"CRD L List");
        Seen('close=GB GB QB XB GB; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_Error_Modal_Next')]
    procedure Error_Modal_Next()
    var
        Pg: Page "CRD L List";
    begin
        Seed(3);
        asserterror Pg.RunModal();
        Seen('close=GB QB XB; error=handler; code=Dialog');
    end;

    [Test]
    procedure Code_Next_CloseIt()
    var
        P: TestPage "CRD L List";
    begin
        Seed(3);
        P.OpenView();
        P.Next();
        Log.Take();
        P.CloseIt.Invoke();
        Seen('close=GB GB QB XB GB; error=; code=');
    end;

    [Test]
    procedure End_Next_1()
    var
        P: TestPage "CRD L List";
    begin
        Seed(3);
        P.OpenView();
        P.Next();
        Log.Take();
    end;

    [Test]
    procedure End_Next_2_Log()
    begin
        Seen('close=GB QB XB; error=; code=');
    end;

    [ModalPageHandler]
    procedure H_HostB_Lookup_OpenOnly_Cancel(var P: TestPage "CRD L Host B")
    begin
        Log.Take();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_HostB_Lookup_PartNext_Cancel(var P: TestPage "CRD L Host B")
    begin
        P.Part1.Next();
        Log.Take();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_HostB_Lookup_PartNext_OK(var P: TestPage "CRD L Host B")
    begin
        P.Part1.Next();
        Log.Take();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_SheetHost_Lookup_OpenOnly_Cancel(var P: TestPage "CRD L Sheet Host")
    begin
        Log.Take();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_SheetHost_Lookup_AllNext_Cancel(var P: TestPage "CRD L Sheet Host")
    begin
        P.Next();
        P.Part1.Next();
        P.Part2.Next();
        Log.Take();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_SheetHost_Lookup_AllNext_OK(var P: TestPage "CRD L Sheet Host")
    begin
        P.Next();
        P.Part1.Next();
        P.Part2.Next();
        Log.Take();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_SheetHost_Modal_AllNext_Cancel(var P: TestPage "CRD L Sheet Host")
    begin
        P.Next();
        P.Part1.Next();
        P.Part2.Next();
        Log.Take();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_TwoParts_Lookup_OpenOnly_Cancel(var P: TestPage "CRD Two Parts")
    begin
        Log.Take();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_TwoParts_Lookup_LinesNext_Cancel(var P: TestPage "CRD Two Parts")
    begin
        P.Lines.Next();
        Log.Take();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_TwoParts_Lookup_BothNext_Cancel(var P: TestPage "CRD Two Parts")
    begin
        P.Lines.Next();
        P.More.Next();
        Log.Take();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_SheetNew_Lookup_NextPastEnd_Cancel(var P: TestPage "CRD Sheet New")
    begin
        P.Next();
        P.Next();
        P.Next();
        Log.Take();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Sheet_Lookup_Last_Cancel(var P: TestPage "CRD Sheet G")
    begin
        P.Last();
        Log.Take();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Dialog_Lookup_OpenOnly_Cancel(var P: TestPage "CRD Dialog G")
    begin
        Log.Take();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Dialog_Lookup_Next_Cancel(var P: TestPage "CRD Dialog G")
    begin
        P.Next();
        Log.Take();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_List_Lookup_Next_Close(var P: TestPage "CRD L List")
    begin
        P.Next();
        Log.Take();
        P.Close();
    end;

    [ModalPageHandler]
    procedure H_List_Modal_Next_Close(var P: TestPage "CRD L List")
    begin
        P.Next();
        Log.Take();
        P.Close();
    end;

    [ModalPageHandler]
    procedure H_Left_Modal_OpenOnly(var P: TestPage "CRD L List")
    begin
        Log.Take();
    end;

    [ModalPageHandler]
    procedure H_Left_Modal_AllNext(var P: TestPage "CRD L Sheet Host")
    begin
        P.Next();
        P.Part1.Next();
        P.Part2.Next();
        Log.Take();
    end;

    [ModalPageHandler]
    procedure H_Left_Lookup_AllNext(var P: TestPage "CRD L Sheet Host")
    begin
        P.Next();
        P.Part1.Next();
        P.Part2.Next();
        Log.Take();
    end;

    [PageHandler]
    procedure H_Left_Run_Next(var P: TestPage "CRD L List")
    begin
        P.Next();
        Log.Take();
    end;

    [PageHandler]
    procedure H_Code_Run_Next_CloseIt(var P: TestPage "CRD L List")
    begin
        P.Next();
        Log.Take();
        P.CloseIt.Invoke();
    end;

    [ModalPageHandler]
    procedure H_Error_Modal_Next(var P: TestPage "CRD L List")
    begin
        P.Next();
        Log.Take();
        Error('handler');
    end;

    local procedure Seen(Want: Text)
    begin
        Observer.Observe('close', Log.Take());
        Observer.Observe('error', GetLastErrorText());
        Observer.Observe('code', GetLastErrorCode());
        Observer.Check(Want);
    end;

    local procedure Seed(Rows: Integer)
    var
        i: Integer;
    begin
        Observer.Discard();
        ClearLastError();
        Row.DeleteAll();
        Host.DeleteAll();
        for i := 1 to Rows do begin
            Row.Init();
            Row."No." := CopyStr('ABC', i, 1);
            Row."Host No." := 'H1';
            Row.Insert();
        end;
        Host.Init();
        Host."No." := 'H1';
        Host.Insert();
        Commit();
        Log.Take();
    end;
}
