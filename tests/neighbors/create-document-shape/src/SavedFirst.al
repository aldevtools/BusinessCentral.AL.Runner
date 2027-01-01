// A typed edit on a Document the test caught with Trap() is stored before the action
// (corpus PR 3214, "RPM Create Part Typed Later"), and the calls that refuse where the part table
// holds rows of the blank key.
page 54775 "N12785 RunDoc"
{
    PageType = Document;
    SourceTable = "N12785 Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Ship; Rec."Ship Code") { ApplicationArea = All; }
            part(Lines; "N12785 PartRows") { ApplicationArea = All; SubPageLink = "No." = field("Sell-to No."); }
        }
        area(FactBoxes) { part(Info; "N12785 PartRows") { ApplicationArea = All; SubPageLink = "No." = field("Sell-to No."); } }
    }
    actions
    {
        area(Processing)
        {
            action(HostAct)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Stored(Rec);
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;

    var
        Log: Codeunit "N12785 Saved Log";
}

// The page with a subscriber of OnModifyRecordEvent, which the rule leaves to main.
page 54779 "N12785 SubDoc"
{
    PageType = Document;
    SourceTable = "N12785 Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Ship; Rec."Ship Code") { ApplicationArea = All; }
        }
        area(FactBoxes) { part(Info; "N12785 PartRows") { ApplicationArea = All; SubPageLink = "No." = field("Sell-to No."); } }
    }
    actions
    {
        area(Processing)
        {
            action(HostAct)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Stored(Rec);
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;

    var
        Log: Codeunit "N12785 Saved Log";
}

page 54776 "N12785 NoPartDoc"
{
    PageType = Document;
    SourceTable = "N12785 Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Ship; Rec."Ship Code") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(HostAct)
            {
                ApplicationArea = All;
                trigger OnAction()
                begin
                    Log.Stored(Rec);
                end;
            }
        }
    }

    trigger OnAfterGetCurrRecord()
    begin
    end;

    var
        Log: Codeunit "N12785 Saved Log";
}

page 54777 "N12785 LinkDoc"
{
    PageType = Document;
    SourceTable = "N12785 Doc";
    SourceTableView = where("Doc Type" = filter(Order));

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            field(Sell; Rec."Sell-to No.") { ApplicationArea = All; }
        }
        area(FactBoxes) { part(Info; "N12785 PartRows") { ApplicationArea = All; SubPageLink = "No." = field("Sell-to No."); } }
    }
    actions { area(Processing) { action(HostAct) { ApplicationArea = All; trigger OnAction() begin end; } } }
}

page 54778 "N12785 Launcher2"
{
    PageType = Card;
    SourceTable = "N12785 Host";

    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(NewRunDoc) { ApplicationArea = All; RunObject = page "N12785 RunDoc"; RunPageMode = Create; }
            action(NewLinked) { ApplicationArea = All; RunObject = page "N12785 LinkDoc"; RunPageLink = "Sell-to No." = field("No."); RunPageMode = Create; }
        }
    }
}

codeunit 54763 "N12785 Saved Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Reset()
    begin
        Entries := '';
    end;

    procedure Stored(var Rec: Record "N12785 Doc")
    var
        Row: Record "N12785 Doc";
    begin
        if Row.Get(Rec."Doc Type", Rec."No.") then
            Entries += StrSubstNo('stored[%1] ', Row."Ship Code")
        else
            Entries += 'none ';
    end;

    procedure Verify(Expected: Text)
    begin
        if DelChr(Entries, '>') <> Expected then
            Error('expected <%1>, got <%2>', Expected, Entries);
    end;
}

codeunit 54764 "N12785 Modify Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Page, Page::"N12785 SubDoc",'OnModifyRecordEvent', '', false, false)]
    local procedure OnModify(var Rec: Record "N12785 Doc"; var xRec: Record "N12785 Doc"; var AllowModify: Boolean)
    begin
    end;
}

codeunit 54765 "N12785 Saved First"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "N12785 Saved Log";

    [Test]
    procedure PageRun_Record_StoresFirst()
    var
        Row: Record "N12785 Doc";
        Doc: TestPage "N12785 RunDoc";
    begin
        Start(false);
        AddDoc(Row);
        Doc.Trap();
        Page.Run(Page::"N12785 RunDoc", Row);
        Doc.Ship.SetValue('S1');
        Doc.HostAct.Invoke();
        Log.Verify('stored[S1]');
    end;

    [Test]
    procedure PageRun_AfterPartRead_StoresFirst()
    var
        Row: Record "N12785 Doc";
        Doc: TestPage "N12785 RunDoc";
    begin
        Start(false);
        AddDoc(Row);
        Doc.Trap();
        Page.Run(Page::"N12785 RunDoc", Row);
        Doc.Lines.Name.AssertEquals('linked');
        Doc.Ship.SetValue('S1');
        Doc.HostAct.Invoke();
        Log.Verify('stored[S1]');
    end;

    [Test]
    procedure CreateAction_StoresFirst()
    var
        Launcher: TestPage "N12785 Launcher2";
        Doc: TestPage "N12785 RunDoc";
    begin
        Start(false);
        Launcher.OpenEdit();
        Doc.Trap();
        Launcher.NewRunDoc.Invoke();
        Doc."No.".SetValue('A1');
        Doc.Ship.SetValue('S1');
        Doc.HostAct.Invoke();
        Log.Verify('stored[S1]');
    end;

    [Test]
    procedure PageRun_ModifySubscriber()
    var
        Row: Record "N12785 Doc";
        Sub: Codeunit "N12785 Modify Sub";
        Doc: TestPage "N12785 SubDoc";
    begin
        Start(false);
        AddDoc(Row);
        BindSubscription(Sub);
        Doc.Trap();
        Page.Run(Page::"N12785 SubDoc", Row);
        Doc.Ship.SetValue('S1');
        Doc.HostAct.Invoke();
        Log.Verify('stored[S1]');
    end;

    [Test]
    procedure PageRun_NoPart()
    var
        Row: Record "N12785 Doc";
        Doc: TestPage "N12785 NoPartDoc";
    begin
        Start(false);
        AddDoc(Row);
        Doc.Trap();
        Page.Run(Page::"N12785 NoPartDoc", Row);
        Doc.Ship.SetValue('S1');
        Doc.HostAct.Invoke();
        Log.Verify('stored[S1]');
    end;

    [Test]
    procedure OpenEdit_NotTrapped()
    var
        Row: Record "N12785 Doc";
        Doc: TestPage "N12785 RunDoc";
    begin
        Start(false);
        AddDoc(Row);
        Doc.OpenEdit();
        Doc.GoToRecord(Row);
        Doc.Ship.SetValue('S1');
        Doc.HostAct.Invoke();
        Log.Verify('stored[S1]');
    end;

    [Test]
    procedure Refused_List_SetValueStoresNewRow()
    var
        Launcher: TestPage "N12785 Launcher";
        List: TestPage "N12785 PartList";
    begin
        Start(true);
        Launcher.OpenEdit();
        List.Trap();
        Launcher.NewList.Invoke();
        List.Ship.SetValue('S1');
    end;

    [Test]
    procedure Refused_List_ActionOnNewRow()
    var
        Launcher: TestPage "N12785 Launcher";
        List: TestPage "N12785 PartList";
    begin
        Start(true);
        Launcher.OpenEdit();
        List.Trap();
        Launcher.NewList.Invoke();
        List.ListAct.Invoke();
    end;

    [Test]
    procedure Refused_Document_StoreAfterAction()
    var
        Launcher: TestPage "N12785 Launcher";
        Doc: TestPage "N12785 PartDoc";
    begin
        Start(true);
        Launcher.OpenEdit();
        Doc.Trap();
        Launcher.NewDoc.Invoke();
        Doc.HostAct.Invoke();
        Doc.Ship.SetValue('S1');
    end;

    [Test]
    procedure Refused_ActionOutsideCreateFilters()
    var
        Host: Record "N12785 Host";
        Launcher: TestPage "N12785 Launcher2";
        Doc: TestPage "N12785 LinkDoc";
    begin
        Start(true);
        Host.Get('P1');
        Launcher.OpenEdit();
        Launcher.GoToRecord(Host);
        Doc.Trap();
        Launcher.NewLinked.Invoke();
        Doc.Sell.SetValue('P2');
        Doc.HostAct.Invoke();
    end;

    local procedure Start(BlankRow: Boolean)
    var
        Host: Record "N12785 Host";
        Doc: Record "N12785 Doc";
    begin
        Doc.DeleteAll();
        Host.DeleteAll();
        Host."No." := 'P1';
        Host.Name := 'linked';
        Host.Insert();
        if BlankRow then begin
            Host."No." := '';
            Host.Name := 'blank';
            Host.Insert();
        end;
        Log.Reset();
    end;

    local procedure AddDoc(var Doc: Record "N12785 Doc")
    begin
        Doc."Doc Type" := Doc."Doc Type"::Order;
        Doc."No." := 'D1';
        Doc."Sell-to No." := 'P1';
        Doc.Insert();
    end;
}
