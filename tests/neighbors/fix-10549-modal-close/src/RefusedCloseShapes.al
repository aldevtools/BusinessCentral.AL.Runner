// One test per served shape of a refused page close (assumption dialog-close-refused). Each ends in Error, so the
// message shows the trigger order, the value or the last error that main and head give. "CRS Dialog" always carries a
// close extension and a subscriber (both log); which one refuses is the mode.
table 64662 "CRS Row"
{
    fields
    {
        field(1; No; Integer) { }
    }
    keys
    {
        key(PK; No) { Clustered = true; }
    }
}

codeunit 64661 "CRS Mode"
{
    SingleInstance = true;

    var
        Refuser: Text;

    procedure Set(NewRefuser: Text)
    begin
        Refuser := NewRefuser;
    end;

    procedure Refuses(Who: Text): Boolean
    begin
        exit(Refuser = Who);
    end;
}

page 64658 "CRS Dialog"
{
    PageType = StandardDialog;
    UsageCategory = None;
    ApplicationArea = All;
    

    layout
    {
        area(Content)
        {
            field(Details; Details)
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(not Mode.Refuses('page'));
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    procedure SetDetails(NewDetails: Text)
    begin
        Details := NewDetails;
    end;

    procedure GetDetails(): Text
    begin
        exit(Details);
    end;

    var
        Log: Codeunit "CRD Log";
        Mode: Codeunit "CRS Mode";
        Details: Text;
}

page 64660 "CRS List"
{
    PageType = List;
    UsageCategory = None;
    ApplicationArea = All;
    

    layout
    {
        area(Content)
        {
            field(Details; Details)
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(not Mode.Refuses('page'));
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    procedure SetDetails(NewDetails: Text)
    begin
        Details := NewDetails;
    end;

    procedure GetDetails(): Text
    begin
        exit(Details);
    end;

    var
        Log: Codeunit "CRD Log";
        Mode: Codeunit "CRS Mode";
        Details: Text;
}

page 64769 "CRS Worksheet"
{
    PageType = Worksheet;
    UsageCategory = None;
    ApplicationArea = All;
    

    layout
    {
        area(Content)
        {
            field(Details; Details)
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(not Mode.Refuses('page'));
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    procedure SetDetails(NewDetails: Text)
    begin
        Details := NewDetails;
    end;

    procedure GetDetails(): Text
    begin
        exit(Details);
    end;

    var
        Log: Codeunit "CRD Log";
        Mode: Codeunit "CRS Mode";
        Details: Text;
}

page 64663 "CRS Card"
{
    PageType = Card;
    UsageCategory = None;
    ApplicationArea = All;
    SourceTable = "CRS Row";

    layout
    {
        area(Content)
        {
            field(Details; Details)
            {
                ApplicationArea = All;
            }
        }
    }

    trigger OnOpenPage()
    begin
        Log.Add('open');
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('qc:' + Format(CloseAction));
        exit(not Mode.Refuses('page'));
    end;

    trigger OnClosePage()
    begin
        Log.Add('close');
    end;

    procedure SetDetails(NewDetails: Text)
    begin
        Details := NewDetails;
    end;

    procedure GetDetails(): Text
    begin
        exit(Details);
    end;

    var
        Log: Codeunit "CRD Log";
        Mode: Codeunit "CRS Mode";
        Details: Text;
}

pageextension 64664 "CRS Dialog Ext" extends "CRS Dialog"
{
    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        Log: Codeunit "CRD Log";
        Mode: Codeunit "CRS Mode";
    begin
        Log.Add('ext:' + Format(CloseAction));
        exit(not Mode.Refuses('ext'));
    end;
}

codeunit 64659 "CRS Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"CRS Dialog", 'OnQueryClosePageEvent', '', false, false)]
    local procedure OnQueryCloseDialog(var AllowClose: Boolean)
    var
        Log: Codeunit "CRD Log";
        Mode: Codeunit "CRS Mode";
    begin
        Log.Add('sub');
        if Mode.Refuses('sub') then
            AllowClose := false;
    end;
}

codeunit 64760 "NB Close Shapes 64760"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "CRD Log";
        Mode: Codeunit "CRS Mode";

    local procedure Start(Refuser: Text)
    begin
        Log.Reset();
        Mode.Set(Refuser);
        ClearLastError();
    end;

    local procedure Show(Value: Text)
    begin
        Error('%1 | %2 | %3', Log.Get(), GetLastErrorCode(), Value);
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure GetRecord_AfterAllowedRun()
    var
        Row: Record "CRS Row";
        Card: Page "CRS Card";
    begin
        Start('');
        Row.No := 1;
        Row.Insert();
        Card.Run();
        Clear(Row);
        Card.GetRecord(Row);
        Show(Format(Row.No));
    end;

    [Test]
    [HandlerFunctions('HNone')]
    procedure Run_Refused_GlobalsBlankAfter()
    var
        Dialog: Page "CRS Dialog";
    begin
        Start('page');
        Dialog.SetDetails('hello');
        Dialog.Run();
        Show(Dialog.GetDetails());
    end;

    [Test]
    [HandlerFunctions('HNone')]
    procedure Run_Allowed_GlobalsBlankAfter_OlderErrorStays()
    var
        Dialog: Page "CRS Dialog";
    begin
        Start('');
        Dialog.SetDetails('hello');
        asserterror Error('older');
        Dialog.Run();
        Show(Dialog.GetDetails() + ';' + GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('HSet')]
    procedure Run_HandlerSetsValueAndReturns_Refused()
    var
        Dialog: Page "CRS Dialog";
    begin
        Start('page');
        Dialog.Run();
        Show(Dialog.GetDetails());
    end;

    [Test]
    [HandlerFunctions('MNone')]
    procedure RunModal_Refused_GlobalsKept()
    var
        Dialog: Page "CRS Dialog";
        Result: Action;
    begin
        Start('page');
        Dialog.SetDetails('hello');
        Result := Dialog.RunModal();
        Show(Format(Result) + ';' + Dialog.GetDetails());
    end;

    [Test]
    [HandlerFunctions('MClose')]
    procedure RunModal_ExtRefuses_HandlerClose()
    var
        Dialog: Page "CRS Dialog";
        Result: Action;
    begin
        Start('ext');
        Result := Dialog.RunModal();
        Show(Format(Result));
    end;

    [Test]
    [HandlerFunctions('MClose')]
    procedure RunModal_SubscriberRefuses_HandlerClose()
    var
        Dialog: Page "CRS Dialog";
        Result: Action;
    begin
        Start('sub');
        Result := Dialog.RunModal();
        Show(Format(Result));
    end;

    [Test]
    [HandlerFunctions('MClose')]
    procedure RunModal_ExtAllows_HandlerClose()
    var
        Dialog: Page "CRS Dialog";
        Result: Action;
    begin
        Start('');
        Result := Dialog.RunModal();
        Show(Format(Result));
    end;

    [Test]
    [HandlerFunctions('HNone')]
    procedure Run_ExtRefuses_PlatformClose()
    var
        Dialog: Page "CRS Dialog";
    begin
        Start('ext');
        Dialog.Run();
        Show('returned');
    end;

    [Test]
    [HandlerFunctions('HNone')]
    procedure Run_SubscriberRefuses_PlatformClose()
    var
        Dialog: Page "CRS Dialog";
    begin
        Start('sub');
        Dialog.Run();
        Show('returned');
    end;

    [Test]
    [HandlerFunctions('HClose')]
    procedure Run_Refused_HandlerTestPageClose()
    var
        Dialog: Page "CRS Dialog";
    begin
        Start('page');
        Dialog.Run();
        Show('returned');
    end;

    [Test]
    [HandlerFunctions('MNone')]
    procedure SecondRunModal_AfterLookupMode_HandleError()
    var
        Dialog: Page "CRS Dialog";
    begin
        Start('page');
        Dialog.RunModal();
        Dialog.LookupMode(true);
        asserterror Dialog.RunModal();
        Show(GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('MNone,MNone')]
    procedure ThirdRunModal_AfterHandleError_Opens()
    var
        Dialog: Page "CRS Dialog";
    begin
        Start('page');
        Dialog.RunModal();
        asserterror Dialog.RunModal();
        Dialog.RunModal();
        Show('third');
    end;

    [Test]
    [HandlerFunctions('MNone')]
    procedure Run_AfterRefusedRunModal_HandleError()
    var
        Dialog: Page "CRS Dialog";
    begin
        Start('page');
        Dialog.RunModal();
        asserterror Dialog.Run();
        Show(GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('MNone')]
    procedure Clear_WithHeldHandle_AsksOnceMore()
    var
        Dialog: Page "CRS Dialog";
    begin
        Start('page');
        Dialog.RunModal();
        Clear(Dialog);
        Show('cleared');
    end;

    [Test]
    [HandlerFunctions('MNone')]
    procedure Close_WithHeldHandle_AsksOnce_HandleStays()
    var
        Dialog: Page "CRS Dialog";
    begin
        Start('page');
        Dialog.RunModal();
        Dialog.Close();
        asserterror Dialog.RunModal();
        Show(GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('HNone')]
    procedure Run_LookupMode_PlatformCloseAction()
    var
        Dialog: Page "CRS Dialog";
    begin
        Start('page');
        Dialog.LookupMode(true);
        Dialog.Run();
        Show('returned');
    end;

    [Test]
    [HandlerFunctions('MCloseList')]
    procedure ListRunModal_TestPageClose_Action()
    var
        List: Page "CRS List";
        Result: Action;
    begin
        Start('page');
        Result := List.RunModal();
        Show(Format(Result));
    end;

    // Not in the matrix: main's answer stays (an allowed close, or a page type the matrix does not have).
    [Test]
    [HandlerFunctions('MCloseList')]
    procedure ListRunModal_Allowed_TestPageClose()
    var
        List: Page "CRS List";
        Result: Action;
    begin
        Start('');
        Result := List.RunModal();
        Show(Format(Result));
    end;

    [Test]
    [HandlerFunctions('HWorksheet')]
    procedure WorksheetRun_Refused()
    var
        Worksheet: Page "CRS Worksheet";
    begin
        Start('page');
        Worksheet.Run();
        Show('');
    end;

    [Test]
    [HandlerFunctions('HCard')]
    procedure GetRecord_AfterRefusedRun()
    var
        Row: Record "CRS Row";
        Card: Page "CRS Card";
    begin
        Start('page');
        Row.No := 1;
        Row.Insert();
        Card.Run();
        Clear(Row);
        Card.GetRecord(Row);
        Show(Format(Row.No));
    end;

    [PageHandler]
    procedure HNone(var Dialog: TestPage "CRS Dialog")
    begin
        Log.Add('handler');
    end;

    [PageHandler]
    procedure HSet(var Dialog: TestPage "CRS Dialog")
    begin
        Dialog.Details.SetValue('typed');
        Log.Add('handler');
    end;

    [PageHandler]
    procedure HClose(var Dialog: TestPage "CRS Dialog")
    begin
        Dialog.Close();
        Log.Add('handler');
    end;

    [PageHandler]
    procedure HCard(var Card: TestPage "CRS Card")
    begin
        Log.Add('handler');
    end;

    [ModalPageHandler]
    procedure MNone(var Dialog: TestPage "CRS Dialog")
    begin
        Log.Add('handler');
    end;

    [ModalPageHandler]
    procedure MClose(var Dialog: TestPage "CRS Dialog")
    begin
        Dialog.Close();
        Log.Add('handler');
    end;

    [PageHandler]
    procedure HWorksheet(var Worksheet: TestPage "CRS Worksheet")
    begin
        Log.Add('handler');
    end;

    [ModalPageHandler]
    procedure MCloseList(var List: TestPage "CRS List")
    begin
        List.Close();
        Log.Add('handler');
    end;
}

// Own codeunit: no refused test runs before it.
codeunit 64770 "NB Close Kept 64770"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "CRD Log";
        Mode: Codeunit "CRS Mode";

    // Not in the matrix (an allowed Run of a List): main's answer stays, the globals keep their values.
    [Test]
    [HandlerFunctions('HList')]
    procedure ListRun_Allowed_GlobalsAfter()
    var
        List: Page "CRS List";
    begin
        Log.Reset();
        Mode.Set('');
        ClearLastError();
        List.SetDetails('hello');
        List.Run();
        Error('%1 | %2 | %3', Log.Get(), GetLastErrorCode(), List.GetDetails());
    end;

    [PageHandler]
    procedure HList(var List: TestPage "CRS List")
    begin
        Log.Add('handler');
    end;
}
