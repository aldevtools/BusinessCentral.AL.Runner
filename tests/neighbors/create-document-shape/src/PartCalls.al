// The first call on a part that links the value OnNewRecord gave the new row (corpus PR 3192, "RPM Create Part First Call"),
// with a part row of the blank key beside the linked one: in the content of a Document, in its FactBoxes and on a List.
page 54771 "N12785 Launcher"
{
    PageType = Card;
    SourceTable = "N12785 Host";

    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(NewDoc) { ApplicationArea = All; RunObject = page "N12785 PartDoc"; RunPageMode = Create; }
            action(NewList) { ApplicationArea = All; RunObject = page "N12785 PartList"; RunPageMode = Create; }
        }
    }
}

page 54772 "N12785 PartRows"
{
    PageType = ListPart;
    SourceTable = "N12785 Host";

    layout { area(Content) { repeater(R) { field(Name; Rec.Name) { ApplicationArea = All; } } } }
    actions { area(Processing) { action(PartAct) { ApplicationArea = All; trigger OnAction() begin end; } } }
}

page 54773 "N12785 PartDoc"
{
    PageType = Document;
    SourceTable = "N12785 Doc";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "N12785 PartRows") { ApplicationArea = All; SubPageLink = "No." = field("Sell-to No."); }
            field(Ship; Rec."Ship Code") { ApplicationArea = All; }
        }
        area(FactBoxes) { part(Info; "N12785 PartRows") { ApplicationArea = All; SubPageLink = "No." = field("Sell-to No."); } }
    }
    actions { area(Processing) { action(HostAct) { ApplicationArea = All; trigger OnAction() begin end; } } }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'P1'; end;
}

page 54774 "N12785 PartList"
{
    PageType = List;
    SourceTable = "N12785 Doc";

    layout
    {
        area(Content)
        {
            repeater(R)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Ship; Rec."Ship Code") { ApplicationArea = All; }
            }
        }
        area(FactBoxes) { part(Info; "N12785 PartRows") { ApplicationArea = All; SubPageLink = "No." = field("Sell-to No."); } }
    }
    actions { area(Processing) { action(ListAct) { ApplicationArea = All; trigger OnAction() begin end; } } }

    trigger OnNewRecord(BelowxRec: Boolean) begin Rec."Sell-to No." := 'P1'; end;
}

codeunit 54762 "N12785 Part Calls"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure AssertEquals_First()
    var
        Doc: TestPage "N12785 PartDoc";
        List: TestPage "N12785 PartList";
    begin
        OpenDoc(Doc);
        Doc.Info.Name.AssertEquals('linked');
        VerifyStored(0);
        Doc.Lines.Name.AssertEquals('linked');
        VerifyStored(1);
        OpenList(List);
        List.Info.Name.AssertEquals('linked');
        VerifyStored(0);
    end;

    [Test]
    procedure Value_First()
    var
        Doc: TestPage "N12785 PartDoc";
        List: TestPage "N12785 PartList";
    begin
        OpenDoc(Doc);
        VerifyText(Doc.Info.Name.Value(), 'linked');
        VerifyStored(0);
        VerifyText(Doc.Lines.Name.Value(), 'linked');
        VerifyStored(1);
        OpenList(List);
        VerifyText(List.Info.Name.Value(), 'linked');
        VerifyStored(0);
    end;

    [Test]
    procedure Caption_First()
    var
        Doc: TestPage "N12785 PartDoc";
        List: TestPage "N12785 PartList";
    begin
        OpenDoc(Doc);
        VerifyText(Doc.Info.Name.Caption(), 'Name');
        VerifyStored(0);
        VerifyText(Doc.Lines.Name.Caption(), 'Name');
        VerifyStored(1);
        VerifyRows(Doc);
        OpenList(List);
        VerifyText(List.Info.Name.Caption(), 'Name');
        VerifyStored(0);
        List.Info.Name.AssertEquals('linked');
    end;

    [Test]
    procedure Previous_First()
    var
        Doc: TestPage "N12785 PartDoc";
        List: TestPage "N12785 PartList";
    begin
        OpenDoc(Doc);
        VerifyBool(Doc.Info.Previous(), false);
        VerifyStored(0);
        VerifyBool(Doc.Lines.Previous(), false);
        VerifyStored(1);
        VerifyRows(Doc);
        OpenList(List);
        VerifyBool(List.Info.Previous(), false);
        VerifyStored(0);
        List.Info.Name.AssertEquals('linked');
    end;

    [Test]
    procedure Visible_First()
    var
        Doc: TestPage "N12785 PartDoc";
        List: TestPage "N12785 PartList";
    begin
        OpenDoc(Doc);
        VerifyBool(Doc.Info.Name.Visible(), true);
        VerifyStored(0);
        VerifyBool(Doc.Lines.Name.Visible(), true);
        VerifyStored(1);
        VerifyRows(Doc);
        OpenList(List);
        VerifyBool(List.Info.Name.Visible(), true);
        VerifyStored(0);
        List.Info.Name.AssertEquals('linked');
    end;

    [Test]
    procedure Enabled_First()
    var
        Doc: TestPage "N12785 PartDoc";
        List: TestPage "N12785 PartList";
    begin
        OpenDoc(Doc);
        VerifyBool(Doc.Info.Name.Enabled(), true);
        VerifyStored(0);
        VerifyBool(Doc.Lines.Name.Enabled(), true);
        VerifyStored(1);
        VerifyRows(Doc);
        OpenList(List);
        VerifyBool(List.Info.Name.Enabled(), true);
        VerifyStored(0);
        List.Info.Name.AssertEquals('linked');
    end;

    // Editable() of a FactBox part field is not asked: BC answers No there (cells FEDB, FEDE, LEDE), the runner Yes, as before.
    [Test]
    procedure Editable_First()
    var
        Doc: TestPage "N12785 PartDoc";
    begin
        OpenDoc(Doc);
        VerifyBool(Doc.Lines.Name.Editable(), true);
        VerifyStored(1);
        VerifyRows(Doc);
    end;

    // The cells of "RPM Create Part Typed Later" for a stored line of a FactBox on the new row: S_F_SV, X_F_PRAC, V_F_HA,
    // X_F_NN and X_F_HM.
    [Test]
    procedure FactBox_Edit_PartAction()
    var
        Doc: TestPage "N12785 PartDoc";
    begin
        EditFactBox(Doc);
        VerifyName('linked');
        Doc.Info.PartAct.Invoke();
        VerifyName('s');
    end;

    [Test]
    procedure FactBox_Edit_HostAction()
    var
        Doc: TestPage "N12785 PartDoc";
    begin
        EditFactBox(Doc);
        Doc.HostAct.Invoke();
        VerifyName('s');
    end;

    [Test]
    procedure FactBox_Edit_NextLastRow_Close()
    var
        Doc: TestPage "N12785 PartDoc";
    begin
        EditFactBox(Doc);
        VerifyBool(Doc.Info.Next(), false);
        Doc.Info.Name.AssertEquals('s');
        Doc.Close();
        VerifyName('linked');
    end;

    [Test]
    procedure FactBox_Edit_HostSetValue()
    var
        Doc: TestPage "N12785 PartDoc";
    begin
        EditFactBox(Doc);
        Doc.Ship.SetValue('M');
        Doc.Info.Name.AssertEquals('s');
        Doc.Close();
        VerifyName('linked');
    end;

    // X_F_HMAC: the action stores the line that the SetValue on the host left pending.
    [Test]
    procedure FactBox_Edit_HostSetValue_PartAction()
    var
        Doc: TestPage "N12785 PartDoc";
    begin
        EditFactBox(Doc);
        Doc.Ship.SetValue('M');
        Doc.Info.PartAct.Invoke();
        Doc.Info.Name.AssertEquals('s');
        VerifyName('s');
    end;

    local procedure EditFactBox(var Doc: TestPage "N12785 PartDoc")
    begin
        OpenDoc(Doc);
        Doc.Info.Name.SetValue('s');
        Doc.Info.Name.AssertEquals('s');
    end;

    local procedure VerifyName(Expected: Text)
    var
        Row: Record "N12785 Host";
    begin
        Row.Get('P1');
        VerifyText(Row.Name, Expected);
    end;

    local procedure OpenDoc(var Doc: TestPage "N12785 PartDoc")
    var
        Launcher: TestPage "N12785 Launcher";
    begin
        Start();
        Launcher.OpenEdit();
        Doc.Trap();
        Launcher.NewDoc.Invoke();
    end;

    local procedure OpenList(var List: TestPage "N12785 PartList")
    var
        Launcher: TestPage "N12785 Launcher";
    begin
        Start();
        Launcher.OpenEdit();
        List.Trap();
        Launcher.NewList.Invoke();
    end;

    local procedure Start()
    var
        Row: Record "N12785 Host";
        Doc: Record "N12785 Doc";
    begin
        Doc.DeleteAll();
        Row.DeleteAll();
        AddRow('', 'blank');
        AddRow('P1', 'linked');
    end;

    local procedure AddRow(No: Code[10]; Name: Text[30])
    var
        Row: Record "N12785 Host";
    begin
        Row."No." := No;
        Row.Name := Name;
        Row.Insert();
    end;

    local procedure VerifyRows(var Doc: TestPage "N12785 PartDoc")
    begin
        Doc.Info.Name.AssertEquals('linked');
        Doc.Lines.Name.AssertEquals('linked');
    end;

    local procedure VerifyStored(Expected: Integer)
    var
        Doc: Record "N12785 Doc";
    begin
        if Doc.Count() <> Expected then
            Error('%1 stored rows, expected %2', Doc.Count(), Expected);
    end;

    local procedure VerifyText(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('"%1", expected "%2"', Actual, Expected);
    end;

    local procedure VerifyBool(Actual: Boolean; Expected: Boolean)
    begin
        if Actual <> Expected then
            Error('%1, expected %2', Actual, Expected);
    end;
}
