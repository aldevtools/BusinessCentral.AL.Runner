table 97950 "NHE Doc"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 97950 "NHE Fact"
{
    PageType = CardPart;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }
    var
        Refreshes: Integer;

    procedure RefreshPageData(): Integer
    begin
        Refreshes += 1;
        exit(Refreshes);
    end;
}

page 97958 "NHE Fact List"
{
    PageType = ListPart;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout { area(Content) { repeater(Rep) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
    var
        Refreshes: Integer;

    procedure RefreshPageData(): Integer
    begin
        Refreshes += 1;
        exit(Refreshes);
    end;
}

page 97951 "NHE Card"
{
    PageType = Card;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes) { part(Fact; "NHE Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }
    var
        ShowPart: Boolean;

    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnClosePage()
    begin
    end;

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

page 97952 "NHE CardQcOnly"
{
    PageType = Card;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes) { part(Fact; "NHE Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }
    var
        ShowPart: Boolean;

    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

page 97953 "NHE CardNoTrg"
{
    PageType = Card;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes) { part(Fact; "NHE Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }
    var
        ShowPart: Boolean;

    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

page 97954 "NHE Document"
{
    PageType = Document;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes) { part(Fact; "NHE Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }
    var
        ShowPart: Boolean;

    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnClosePage()
    begin
    end;

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

page 97955 "NHE CardHidden"
{
    PageType = Card;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes) { part(Fact; "NHE Fact") { ApplicationArea = All; Visible = ShowPart; SubPageLink = "No." = field("No."); } }
    }
    var
        ShowPart: Boolean;

    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnClosePage()
    begin
    end;

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

page 97956 "NHE CardListPt"
{
    PageType = Card;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes) { part(Fact; "NHE Fact List") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }
    var
        ShowPart: Boolean;

    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnClosePage()
    begin
    end;

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

page 97957 "NHE CardVeto"
{
    PageType = Card;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes) { part(Fact; "NHE Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }
    var
        ShowPart: Boolean;

    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnClosePage()
    begin
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(false);
    end;

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

page 97959 "NHE CardQcClose"
{
    PageType = Card;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes) { part(Fact; "NHE Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }
    var
        ShowPart: Boolean;

    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnClosePage()
    begin
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

codeunit 97960 "NHE Subs 0"
{
    SingleInstance = true;

    var
        Held: Page "NHE Card";
        Active: Boolean;

    procedure Arm()
    begin
        Clear(Held);
        Active := true;
    end;

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE Card", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE Card")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97975 "NHE Tests 0"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE Subs 0";

    [Test]
    procedure A_Card_OnClosePage_OpenView()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE Card";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Card_OnClosePage_OpenView()
    var
        Returned: Integer;
        Ok: Boolean;
    begin
        Ok := Subs.TryUpd(Returned);
        if not Ok then Error('the held part did not answer'); if Returned <> 1 then Error('refresh %1', Returned);
    end;
}

codeunit 97961 "NHE Subs 1"
{
    SingleInstance = true;

    var
        Held: Page "NHE Card";
        Active: Boolean;

    procedure Arm()
    begin
        Clear(Held);
        Active := true;
    end;

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE Card", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE Card")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97976 "NHE Tests 1"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE Subs 1";

    [Test]
    procedure A_Card_OnClosePage_OpenEdit()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE Card";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenEdit();
    end;

    [Test]
    procedure B_Card_OnClosePage_OpenEdit()
    var
        Returned: Integer;
        Ok: Boolean;
    begin
        Ok := Subs.TryUpd(Returned);
        if not Ok then Error('the held part did not answer'); if Returned <> 1 then Error('refresh %1', Returned);
    end;
}

codeunit 97962 "NHE Subs 2"
{
    SingleInstance = true;

    var
        Held: Page "NHE Card";
        Active: Boolean;

    procedure Arm()
    begin
        Clear(Held);
        Active := true;
    end;

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE Card", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE Card")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97977 "NHE Tests 2"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE Subs 2";

    [Test]
    procedure A_Card_OnClosePage_OpenNew()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE Card";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenNew();
    end;

    [Test]
    procedure B_Card_OnClosePage_OpenNew()
    var
        Returned: Integer;
        Ok: Boolean;
    begin
        Ok := Subs.TryUpd(Returned);
        
    end;
}

codeunit 97963 "NHE Subs 3"
{
    SingleInstance = true;

    var
        Held: Page "NHE CardQcOnly";
        Active: Boolean;

    procedure Arm()
    begin
        Clear(Held);
        Active := true;
    end;

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE CardQcOnly", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE CardQcOnly")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97978 "NHE Tests 3"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE Subs 3";

    [Test]
    procedure A_Card_OnQueryClosePageOnly_OpenView()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE CardQcOnly";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Card_OnQueryClosePageOnly_OpenView()
    var
        Returned: Integer;
        Ok: Boolean;
    begin
        Ok := Subs.TryUpd(Returned);
        
    end;
}

codeunit 97964 "NHE Subs 4"
{
    SingleInstance = true;

    var
        Held: Page "NHE CardNoTrg";
        Active: Boolean;

    procedure Arm()
    begin
        Clear(Held);
        Active := true;
    end;

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE CardNoTrg", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE CardNoTrg")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97979 "NHE Tests 4"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE Subs 4";

    [Test]
    procedure A_Card_NoCloseTrigger_OpenView()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE CardNoTrg";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Card_NoCloseTrigger_OpenView()
    var
        Returned: Integer;
        Ok: Boolean;
    begin
        Ok := Subs.TryUpd(Returned);
        
    end;
}

codeunit 97965 "NHE Subs 5"
{
    SingleInstance = true;

    var
        Held: Page "NHE Document";
        Active: Boolean;

    procedure Arm()
    begin
        Clear(Held);
        Active := true;
    end;

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE Document", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE Document")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97980 "NHE Tests 5"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE Subs 5";

    [Test]
    procedure A_Document_OnClosePage_OpenView()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE Document";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Document_OnClosePage_OpenView()
    var
        Returned: Integer;
        Ok: Boolean;
    begin
        Ok := Subs.TryUpd(Returned);
        
    end;
}

codeunit 97966 "NHE Subs 6"
{
    SingleInstance = true;

    var
        Held: Page "NHE CardHidden";
        Active: Boolean;

    procedure Arm()
    begin
        Clear(Held);
        Active := true;
    end;

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE CardHidden", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE CardHidden")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97981 "NHE Tests 6"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE Subs 6";

    [Test]
    procedure A_Card_HiddenPart_OpenView()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE CardHidden";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Card_HiddenPart_OpenView()
    var
        Returned: Integer;
        Ok: Boolean;
    begin
        Ok := Subs.TryUpd(Returned);
        
    end;
}

codeunit 97967 "NHE Subs 7"
{
    SingleInstance = true;

    var
        Held: Page "NHE CardListPt";
        Active: Boolean;

    procedure Arm()
    begin
        Clear(Held);
        Active := true;
    end;

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE CardListPt", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE CardListPt")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97982 "NHE Tests 7"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE Subs 7";

    [Test]
    procedure A_Card_ListPart_OpenView()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE CardListPt";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Card_ListPart_OpenView()
    var
        Returned: Integer;
        Ok: Boolean;
    begin
        Ok := Subs.TryUpd(Returned);
        
    end;
}

codeunit 97968 "NHE Subs 8"
{
    SingleInstance = true;

    var
        Held: Page "NHE CardVeto";
        Active: Boolean;

    procedure Arm()
    begin
        Clear(Held);
        Active := true;
    end;

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE CardVeto", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE CardVeto")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97983 "NHE Tests 8"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE Subs 8";

    [Test]
    procedure A_Card_QcVeto_OpenView()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE CardVeto";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Card_QcVeto_OpenView()
    var
        Returned: Integer;
        Ok: Boolean;
    begin
        Ok := Subs.TryUpd(Returned);
        if not Ok then Error('the held part did not answer'); if Returned <> 1 then Error('refresh %1', Returned);
    end;
}

codeunit 97969 "NHE Subs 9"
{
    SingleInstance = true;

    var
        Held: Page "NHE CardQcClose";
        Active: Boolean;

    procedure Arm()
    begin
        Clear(Held);
        Active := true;
    end;

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE CardQcClose", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE CardQcClose")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97984 "NHE Tests 9"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE Subs 9";

    [Test]
    procedure A_Card_QcAndClosePage_OpenView()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE CardQcClose";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Card_QcAndClosePage_OpenView()
    var
        Returned: Integer;
        Ok: Boolean;
    begin
        Ok := Subs.TryUpd(Returned);
        if not Ok then Error('the held part did not answer'); if Returned <> 1 then Error('refresh %1', Returned);
    end;
}

codeunit 97970 "NHE Subs 10"
{
    SingleInstance = true;

    var
        Held: Page "NHE Card";
        Active: Boolean;

    procedure Arm()
    begin
        Clear(Held);
        Active := true;
    end;

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE Card", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE Card")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97985 "NHE Tests 10"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE Subs 10";

    [Test]
    procedure A_Card_OnClosePage_ExplicitClose()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE Card";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
        Host.Close();
    end;

    [Test]
    procedure B_Card_OnClosePage_ExplicitClose()
    var
        Returned: Integer;
        Ok: Boolean;
    begin
        Ok := Subs.TryUpd(Returned);
        if not Ok then Error('the held part did not answer'); if Returned <> 1 then Error('refresh %1', Returned);
    end;
}
