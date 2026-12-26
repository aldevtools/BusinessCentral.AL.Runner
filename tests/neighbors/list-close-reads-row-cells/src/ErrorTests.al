codeunit 78470 "CRD Fail"
{
    SingleInstance = true;

    var
        Row: Record "CRD Row";
        On: Boolean;
        OfField: Boolean;

    procedure Set(NewOn: Boolean)
    begin
        On := NewOn;
        OfField := false;
    end;

    procedure SetField()
    begin
        On := true;
        OfField := true;
    end;

    procedure Hit()
    begin
        if On then
            if OfField then
                Row.TestField(Name)
            else
                Error('CRD read fails');
    end;
}

page 78470 "CRD Fail List"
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

    var
        Log: Codeunit "CRD Log";
        Fail: Codeunit "CRD Fail";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
        Fail.Hit();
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

page 78471 "CRD Fail Part"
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

    var
        Log: Codeunit "CRD Log";
        Fail: Codeunit "CRD Fail";

    trigger OnAfterGetRecord()
    begin
        Log.Add('G' + Rec."No.");
        Fail.Hit();
    end;
}

page 78472 "CRD Fail Host"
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
            part(Lines; "CRD Fail Part")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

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

codeunit 78471 "CRD Error Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "CRD Row";
        Host: Record "CRD Host";
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";
        Fail: Codeunit "CRD Fail";

    [Test]
    procedure Err_List_Next_Close()
    var
        P: TestPage "CRD Fail List";
    begin
        Seed(3);
        P.OpenView();
        P.Next();
        Log.Take();
        Fail.Set(true);
        asserterror P.Close();
        Seen('close=GB; error=One or more errors occurred while closing the page.\\CRD read fails; code=TestWrapped');
    end;

    [Test]
    procedure Err_Part_Next_Close()
    var
        P: TestPage "CRD Fail Host";
    begin
        Seed(3);
        P.OpenView();
        P.Lines.Next();
        Log.Take();
        Fail.Set(true);
        asserterror P.Close();
        Seen('close=GB; error=One or more errors occurred while closing the page.\\CRD read fails; code=TestWrapped');
    end;

    [Test]
    [HandlerFunctions('ListOk')]
    procedure Err_List_Modal_Next_OK()
    begin
        Seed(3);
        asserterror Page.RunModal(Page::"CRD Fail List");
        Seen('close=GB; error=One or more errors occurred while closing the page.\\CRD read fails; code=TestWrapped');
    end;

    [Test]
    [HandlerFunctions('ListOkCaught')]
    procedure Err_List_Modal_Next_OK_CaughtInHandler()
    begin
        Seed(3);
        Page.RunModal(Page::"CRD Fail List");
        Seen('close=GB after; error=One or more errors occurred while closing the page.\\CRD read fails; code=TestWrapped');
    end;

    [Test]
    [HandlerFunctions('HostOk')]
    procedure Err_Part_Modal_Next_OK()
    begin
        Seed(3);
        asserterror Page.RunModal(Page::"CRD Fail Host");
        Seen('close=GB; error=One or more errors occurred while closing the page.\\CRD read fails; code=TestWrapped');
    end;

    [Test]
    [HandlerFunctions('ListCancel')]
    procedure Err_List_Lookup_OpenOnly_Cancel()
    var
        Pg: Page "CRD Fail List";
    begin
        Seed(3);
        Pg.LookupMode(true);
        asserterror Pg.RunModal();
        Seen('close=GA; error=CRD read fails; code=ClientPageAbort:FormAbort');
    end;

    [Test]
    procedure One_List_Edit_Last_Close()
    var
        P: TestPage "CRD List G";
    begin
        Seed(1);
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('open=GA; last=Yes; calls=; close=GA QA XA; error=; code=');
    end;

    [Test]
    procedure Empty_List_Edit_NewRowSaved_Close()
    var
        P: TestPage "CRD List G";
    begin
        Seed(0);
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        P.New();
        P."No.".SetValue('N');
        Observer.Observe('next', Format(P.Next()));
        Observer.Observe('previous', Format(P.Previous()));
        Observer.Observe('at', P."No.".Value());
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('open=; next=Yes; previous=Yes; at=N; calls=; close=GN QN XN; error=; code=');
    end;

    [Test]
    procedure Empty_SheetNew_View_Close()
    var
        P: TestPage "CRD Sheet New";
    begin
        Seed(0);
        P.OpenView();
        Observer.Observe('open', Log.Take());
        P.Close();
        Seen('open=W W; close=Q X; error=; code=');
    end;

    [Test]
    procedure SheetNew_View_Last_Close()
    var
        P: TestPage "CRD Sheet New";
    begin
        Seed(3);
        P.OpenView();
        Observer.Observe('open', Log.Take());
        Observer.Observe('last', Format(P.Last()));
        Observer.Observe('calls', Log.Take());
        P.Close();
        Seen('open=GA GB GC GA; last=Yes; calls=W; close=GC QC XC; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_Err_Modal_Next_Cancel')]
    procedure Err_Modal_Next_Cancel()
    var
        Pg: Page "CRD Fail List";
    begin
        Seed(3);
        asserterror Pg.RunModal();
        Seen('close=GB; error=One or more errors occurred while closing the page.\\CRD read fails; code=TestWrapped');
    end;

    [Test]
    [HandlerFunctions('H_Err_Lookup_Next_Cancel')]
    procedure Err_Lookup_Next_Cancel()
    var
        Pg: Page "CRD Fail List";
    begin
        Seed(3);
        Pg.LookupMode(true);
        asserterror Pg.RunModal();
        Seen('close=GB; error=CRD read fails; code=ClientPageAbort:FormAbort');
    end;

    [Test]
    [HandlerFunctions('H_Err_Lookup_Next_OK')]
    procedure Err_Lookup_Next_OK()
    var
        Pg: Page "CRD Fail List";
    begin
        Seed(3);
        Pg.LookupMode(true);
        asserterror Pg.RunModal();
        Seen('close=GB; error=One or more errors occurred while closing the page.\\CRD read fails; code=TestWrapped');
    end;

    [Test]
    [HandlerFunctions('H_Err_Lookup_OpenOnly_Close')]
    procedure Err_Lookup_OpenOnly_Close()
    var
        Pg: Page "CRD Fail List";
    begin
        Seed(3);
        Pg.LookupMode(true);
        asserterror Pg.RunModal();
        Seen('close=QA XA; error=The RunModal procedure could not close the page 78470 as it has already been closed.; code=TestCodeUnit');
    end;

    [Test]
    [HandlerFunctions('H_Err_TestField_Modal_Next_OK')]
    procedure Err_TestField_Modal_Next_OK()
    var
        Pg: Page "CRD Fail List";
    begin
        Seed(3);
        asserterror Pg.RunModal();
        Seen('close=GB; error=One or more errors occurred while closing the page.\\Name must have a value in CRD Row: No.=. It cannot be zero or empty.; code=TestWrapped');
    end;

    [Test]
    [HandlerFunctions('H_Lookup_Host_OpenOnly_Cancel')]
    procedure Lookup_Host_OpenOnly_Cancel()
    var
        Pg: Page "CRD Fail Host";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=GA qH1 xH1; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_Lookup_Host_PartNext_Cancel')]
    procedure Lookup_Host_PartNext_Cancel()
    var
        Pg: Page "CRD Fail Host";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=GB GB qH1 xH1; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_Lookup_Host_PartNext_OK')]
    procedure Lookup_Host_PartNext_OK()
    var
        Pg: Page "CRD Fail Host";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=GB qH1 xH1; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_Modal_Next_HandlerReturns')]
    procedure Modal_Next_HandlerReturns()
    var
        Pg: Page "CRD Fail List";
    begin
        Seed(3);
        Pg.RunModal();
        Seen('close=GB QB XB; error=; code=');
    end;

    [Test]
    [HandlerFunctions('H_Lookup_Next_HandlerReturns')]
    procedure Lookup_Next_HandlerReturns()
    var
        Pg: Page "CRD Fail List";
    begin
        Seed(3);
        Pg.LookupMode(true);
        Pg.RunModal();
        Seen('close=GB QB XB; error=; code=');
    end;

    [Test]
    procedure Err_TestField_Next_Close()
    var
        P: TestPage "CRD Fail List";
    begin
        Seed(3);
        P.OpenView();
        P.Next();
        Log.Take();
        Fail.SetField();
        asserterror P.Close();
        Seen('close=GB; error=One or more errors occurred while closing the page.\\Name must have a value in CRD Row: No.=. It cannot be zero or empty.; code=TestWrapped');
    end;

    [ModalPageHandler]
    procedure ListOk(var P: TestPage "CRD Fail List")
    begin
        P.Next();
        Log.Take();
        Fail.Set(true);
        P.OK().Invoke();
        Log.Add('after');
    end;

    [ModalPageHandler]
    procedure ListOkCaught(var P: TestPage "CRD Fail List")
    begin
        P.Next();
        Log.Take();
        Fail.Set(true);
        asserterror P.OK().Invoke();
        Log.Add('after');
    end;

    [ModalPageHandler]
    procedure ListCancel(var P: TestPage "CRD Fail List")
    begin
        Log.Take();
        Fail.Set(true);
        P.Cancel().Invoke();
        Log.Add('after');
    end;

    [ModalPageHandler]
    procedure HostOk(var P: TestPage "CRD Fail Host")
    begin
        P.Lines.Next();
        Log.Take();
        Fail.Set(true);
        P.OK().Invoke();
        Log.Add('after');
    end;

    [ModalPageHandler]
    procedure H_Err_Modal_Next_Cancel(var P: TestPage "CRD Fail List")
    begin
        P.Next();
        Log.Take();
        Fail.Set(true);
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Err_Lookup_Next_Cancel(var P: TestPage "CRD Fail List")
    begin
        P.Next();
        Log.Take();
        Fail.Set(true);
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Err_Lookup_Next_OK(var P: TestPage "CRD Fail List")
    begin
        P.Next();
        Log.Take();
        Fail.Set(true);
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Err_Lookup_OpenOnly_Close(var P: TestPage "CRD Fail List")
    begin
        Log.Take();
        Fail.Set(true);
        P.Close();
    end;

    [ModalPageHandler]
    procedure H_Err_TestField_Modal_Next_OK(var P: TestPage "CRD Fail List")
    begin
        P.Next();
        Log.Take();
        Fail.SetField();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Lookup_OpenOnly_Close(var P: TestPage "CRD Fail List")
    begin
        Log.Take();
        P.Close();
    end;

    [ModalPageHandler]
    procedure H_Lookup_Next_Close(var P: TestPage "CRD Fail List")
    begin
        P.Next();
        Log.Take();
        P.Close();
    end;

    [ModalPageHandler]
    procedure H_Modal_Next_Close(var P: TestPage "CRD Fail List")
    begin
        P.Next();
        Log.Take();
        P.Close();
    end;

    [ModalPageHandler]
    procedure H_Lookup_Host_OpenOnly_Cancel(var P: TestPage "CRD Fail Host")
    begin
        Log.Take();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Lookup_Host_PartNext_Cancel(var P: TestPage "CRD Fail Host")
    begin
        P.Lines.Next();
        Log.Take();
        P.Cancel().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Lookup_Host_PartNext_OK(var P: TestPage "CRD Fail Host")
    begin
        P.Lines.Next();
        Log.Take();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure H_Modal_Next_HandlerReturns(var P: TestPage "CRD Fail List")
    begin
        P.Next();
        Log.Take();
    end;

    [ModalPageHandler]
    procedure H_Lookup_Next_HandlerReturns(var P: TestPage "CRD Fail List")
    begin
        P.Next();
        Log.Take();
    end;

    local procedure Seen(Want: Text)
    begin
        Fail.Set(false);
        Observer.Observe('close', Log.Take());
        Observer.Observe('error', GetLastErrorText());
        Observer.Observe('code', GetLastErrorCode());
        Observer.Check(Want);
    end;

    local procedure Seed(Rows: Integer)
    var
        i: Integer;
    begin
        Fail.Set(false);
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
