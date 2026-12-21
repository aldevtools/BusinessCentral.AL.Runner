page 98001 "NHE U1 Card"
{
    PageType = Card;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
    }

    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnClosePage()
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 98002 "NHE U1 Card Ext" extends "NHE U1 Card"
{
    layout
    {
        addlast(content) { part(Fact; "NHE Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

}

codeunit 98003 "NHE U Subs U1"
{
    SingleInstance = true;

    var
        Held: Page "NHE U1 Card";

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    procedure Forget()
    begin
        Clear(Held);
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE U1 Card", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE U1 Card")
    begin
        Held := sender;
    end;
}

codeunit 98004 "NHE U Tests U1"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE U Subs U1";

    [Test]
    procedure A_U1_Card_ExtPart()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE U1 Card";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Host.OpenView();

    end;

    [Test]
    procedure B_U1_Card_ExtPart()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
    end;
}

page 98005 "NHE U2 List"
{
    PageType = List;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
    }

    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 98006 "NHE U2 List Ext" extends "NHE U2 List"
{
    layout
    {
        addlast(content) { part(Fact; "NHE Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

}

codeunit 98007 "NHE U Subs U2"
{
    SingleInstance = true;

    var
        Held: Page "NHE U2 List";

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    procedure Forget()
    begin
        Clear(Held);
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE U2 List", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE U2 List")
    begin
        Held := sender;
    end;
}

codeunit 98008 "NHE U Tests U2"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE U Subs U2";

    [Test]
    procedure A_U2_List_NoTriggers()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE U2 List";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Host.OpenView();

    end;

    [Test]
    procedure B_U2_List_NoTriggers()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
    end;
}

page 98009 "NHE U3 Doc"
{
    PageType = Document;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
    }

    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnClosePage()
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 98010 "NHE U3 Doc Ext" extends "NHE U3 Doc"
{
    layout
    {
        addlast(content) { part(Fact; "NHE Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

}

codeunit 98011 "NHE U Subs U3"
{
    SingleInstance = true;

    var
        Held: Page "NHE U3 Doc";

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    procedure Forget()
    begin
        Clear(Held);
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE U3 Doc", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE U3 Doc")
    begin
        Held := sender;
    end;
}

codeunit 98012 "NHE U Tests U3"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE U Subs U3";

    [Test]
    procedure A_U3_Document_ExtQc()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE U3 Doc";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Host.OpenView();

    end;

    [Test]
    procedure B_U3_Document_ExtQc()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
    end;
}

page 98013 "NHE U4 Doc"
{
    PageType = Document;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes) { part(Fact; "NHE Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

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

codeunit 98014 "NHE U Subs U4"
{
    SingleInstance = true;

    var
        Held: Page "NHE U4 Doc";

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    procedure Forget()
    begin
        Clear(Held);
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE U4 Doc", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE U4 Doc")
    begin
        Held := sender;
    end;
}

codeunit 98015 "NHE U Tests U4"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE U Subs U4";

    [Test]
    procedure A_U4_Document_Plain_OwnPart()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE U4 Doc";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Host.OpenView();

    end;

    [Test]
    procedure B_U4_Document_Plain_OwnPart()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
    end;
}

page 98016 "NHE U6 Card"
{
    PageType = Card;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes) { part(Fact; "NHE Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(false);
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

codeunit 98017 "NHE U Subs U6"
{
    SingleInstance = true;

    var
        Held: Page "NHE U6 Card";

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    procedure Forget()
    begin
        Clear(Held);
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE U6 Card", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE U6 Card")
    begin
        Held := sender;
    end;
}

codeunit 98018 "NHE U Tests U6"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE U Subs U6";

    [Test]
    procedure A_U6_Card_Veto_ClearWhileOpen()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE U6 Card";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Host.OpenView();
        Subs.Forget();
    end;

    [Test]
    procedure B_U6_Card_Veto_ClearWhileOpen()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
    end;
}

page 98019 "NHE U7 Fact"
{
    PageType = CardPart;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout { area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } } }

    procedure ActivateOp(): Integer
    begin
        CurrPage.Activate();
        exit(1);
    end;
}

page 98020 "NHE U7 Card"
{
    PageType = Card;
    SourceTable = "NHE Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { field("No."; Rec."No.") { ApplicationArea = All; } }
        area(FactBoxes) { part(Fact; "NHE U7 Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnClosePage()
    begin
    end;

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.ActivateOp());
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

codeunit 98021 "NHE U Subs U7"
{
    SingleInstance = true;

    var
        Held: Page "NHE U7 Card";

    [TryFunction]
    procedure TryUpd(var Returned: Integer)
    begin
        Returned := Held.UpdFact();
    end;

    procedure Forget()
    begin
        Clear(Held);
    end;

    [EventSubscriber(ObjectType::Page, Page::"NHE U7 Card", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHE U7 Card")
    begin
        Held := sender;
    end;
}

codeunit 98022 "NHE U Tests U7"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHE U Subs U7";

    [Test]
    procedure A_U7_Card_PartActivate()
    var
        Doc: Record "NHE Doc";
        Host: TestPage "NHE U7 Card";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Host.OpenView();

    end;

    [Test]
    procedure B_U7_Card_PartActivate()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
    end;
}

