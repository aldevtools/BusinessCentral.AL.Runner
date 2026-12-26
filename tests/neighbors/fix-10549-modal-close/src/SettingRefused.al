// A single run main refuses and the head serves, of a page whose Editable is false: the head does not show that setting as
// Business Central does (al-runner issue 11481), so every test here keeps main's refusal.
page 64665 "CRS Fixed Dialog"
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

    trigger OnInit()
    begin
        CurrPage.Caption := 'byinit';
        CurrPage.Editable := false;
        CurrPage.LookupMode := true;
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(not Mode.Refuses('page'));
    end;

    var
        Mode: Codeunit "CRS Mode";
        Details: Text;

    procedure SetDetails(NewDetails: Text)
    begin
        Details := NewDetails;
    end;
}

codeunit 64771 "NB Close Settings 64771"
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

    local procedure Show()
    begin
        Error('%1 | %2', Log.Get(), GetLastErrorCode());
    end;

    [Test]
    [HandlerFunctions('HRead')]
    procedure Run_Refused_ReadsEditable()
    var
        Dialog: Page "CRS Fixed Dialog";
    begin
        Start('page');
        Dialog.SetDetails('hello');
        Dialog.Run();
        Show();
    end;

    [Test]
    [HandlerFunctions('HRead')]
    procedure PageRun_Refused_ReadsEditable()
    begin
        Start('page');
        Page.Run(Page::"CRS Fixed Dialog");
        Show();
    end;

    [Test]
    [HandlerFunctions('HRead')]
    procedure Run_LookupMode_Refused_ReadsEditable()
    var
        Dialog: Page "CRS Fixed Dialog";
    begin
        Start('page');
        Dialog.SetDetails('hello');
        Dialog.LookupMode(true);
        Dialog.Run();
        Show();
    end;

    [Test]
    [HandlerFunctions('HRead')]
    procedure Run_LookupMode_Allowed_ReadsEditable()
    var
        Dialog: Page "CRS Fixed Dialog";
    begin
        Start('');
        Dialog.SetDetails('hello');
        Dialog.LookupMode(true);
        Dialog.Run();
        Show();
    end;

    [Test]
    [HandlerFunctions('HReadClose')]
    procedure Run_Refused_ReadsEditable_TestPageClose()
    var
        Dialog: Page "CRS Fixed Dialog";
    begin
        Start('page');
        Dialog.SetDetails('hello');
        Dialog.Run();
        Show();
    end;

    [PageHandler]
    procedure HRead(var Dialog: TestPage "CRS Fixed Dialog")
    begin
        Log.Add('editable:' + Format(Dialog.Editable()));
    end;

    [PageHandler]
    procedure HReadClose(var Dialog: TestPage "CRS Fixed Dialog")
    begin
        Log.Add('editable:' + Format(Dialog.Editable()));
        Dialog.Close();
    end;
}
