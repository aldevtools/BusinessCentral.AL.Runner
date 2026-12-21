table 97800 "NHD Doc"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 97801 "NHD Fact"
{
    PageType = CardPart;
    SourceTable = "NHD Doc";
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

page 97802 "NHD Fact List"
{
    PageType = ListPart;
    SourceTable = "NHD Doc";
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

page 97803 "NHD Fact Nolink"
{
    PageType = CardPart;
    UsageCategory = None;
    layout { area(Content) { group(G) { label(L) { Caption = 'x'; ApplicationArea = All; } } } }
    var
        Refreshes: Integer;

    procedure RefreshPageData(): Integer
    begin
        Refreshes += 1;
        exit(Refreshes);
    end;
}

page 97804 "NHD Fact List Nolink"
{
    PageType = ListPart;
    UsageCategory = None;
    layout { area(Content) { group(G) { label(L) { Caption = 'x'; ApplicationArea = All; } } } }
    var
        Refreshes: Integer;

    procedure RefreshPageData(): Integer
    begin
        Refreshes += 1;
        exit(Refreshes);
    end;
}

page 97810 "NHD Host 0"
{
    PageType = Document;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
    }
    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    trigger OnClosePage()
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 97840 "NHD Host 0 Ext" extends "NHD Host 0"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97870 "NHD Subs 0"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 0";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 0", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 0")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97900 "NHD Tests 0"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 0";

    [Test]
    procedure A_Doc_QcClose_CardPart()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 0";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Doc_QcClose_CardPart()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97811 "NHD Host 1"
{
    PageType = Document;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
    }
    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 97841 "NHD Host 1 Ext" extends "NHD Host 1"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97871 "NHD Subs 1"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 1";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 1", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 1")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97901 "NHD Tests 1"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 1";

    [Test]
    procedure A_Doc_QcOnly_CardPart()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 1";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Doc_QcOnly_CardPart()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97812 "NHD Host 2"
{
    PageType = Document;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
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

pageextension 97842 "NHD Host 2 Ext" extends "NHD Host 2"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97872 "NHD Subs 2"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 2";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 2", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 2")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97902 "NHD Tests 2"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 2";

    [Test]
    procedure A_Doc_CloseOnly_CardPart()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 2";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Doc_CloseOnly_CardPart()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97813 "NHD Host 3"
{
    PageType = Document;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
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

pageextension 97843 "NHD Host 3 Ext" extends "NHD Host 3"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97873 "NHD Subs 3"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 3";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 3", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 3")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97903 "NHD Tests 3"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 3";

    [Test]
    procedure A_Doc_Plain_CardPart()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 3";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Doc_Plain_CardPart()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97814 "NHD Host 4"
{
    PageType = Document;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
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

pageextension 97844 "NHD Host 4 Ext" extends "NHD Host 4"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact List") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97874 "NHD Subs 4"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 4";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 4", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 4")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97904 "NHD Tests 4"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 4";

    [Test]
    procedure A_Doc_Plain_ListPart()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 4";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Doc_Plain_ListPart()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97815 "NHD Host 5"
{
    PageType = Document;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
    }
    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    trigger OnClosePage()
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 97845 "NHD Host 5 Ext" extends "NHD Host 5"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact List") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97875 "NHD Subs 5"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 5";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 5", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 5")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97905 "NHD Tests 5"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 5";

    [Test]
    procedure A_Doc_QcClose_ListPart()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 5";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Doc_QcClose_ListPart()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97816 "NHD Host 6"
{
    PageType = List;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
    }
    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    trigger OnClosePage()
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 97846 "NHD Host 6 Ext" extends "NHD Host 6"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97876 "NHD Subs 6"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 6";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 6", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 6")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97906 "NHD Tests 6"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 6";

    [Test]
    procedure A_List_QcClose_CardPart()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 6";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_List_QcClose_CardPart()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97817 "NHD Host 7"
{
    PageType = Document;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
    }
    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    trigger OnClosePage()
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 97847 "NHD Host 7 Ext" extends "NHD Host 7"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97877 "NHD Subs 7"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 7";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 7", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 7")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97907 "NHD Tests 7"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 7";

    [Test]
    procedure A_Doc_QcClose_OpenEdit()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 7";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenEdit();
    end;

    [Test]
    procedure B_Doc_QcClose_OpenEdit()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97818 "NHD Host 8"
{
    PageType = Document;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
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

pageextension 97848 "NHD Host 8 Ext" extends "NHD Host 8"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97878 "NHD Subs 8"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 8";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 8", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 8")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97908 "NHD Tests 8"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 8";

    [Test]
    procedure A_Doc_Plain_OpenEdit()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 8";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenEdit();
    end;

    [Test]
    procedure B_Doc_Plain_OpenEdit()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97819 "NHD Host 9"
{
    PageType = Document;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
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

pageextension 97849 "NHD Host 9 Ext" extends "NHD Host 9"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97879 "NHD Subs 9"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 9";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 9", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 9")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97909 "NHD Tests 9"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 9";

    [Test]
    procedure A_Doc_Plain_OpenNew()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 9";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenNew();
    end;

    [Test]
    procedure B_Doc_Plain_OpenNew()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97820 "NHD Host 10"
{
    PageType = Document;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }
    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    trigger OnClosePage()
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 97850 "NHD Host 10 Ext" extends "NHD Host 10"
{
    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97880 "NHD Subs 10"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 10";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 10", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 10")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97910 "NHD Tests 10"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 10";

    [Test]
    procedure A_Doc_QcClose_PartInPage()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 10";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Doc_QcClose_PartInPage()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97821 "NHD Host 11"
{
    PageType = Document;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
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

pageextension 97851 "NHD Host 11 Ext" extends "NHD Host 11"
{
    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97881 "NHD Subs 11"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 11";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 11", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 11")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97911 "NHD Tests 11"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 11";

    [Test]
    procedure A_Doc_Plain_PartInPage()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 11";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Doc_Plain_PartInPage()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97822 "NHD Host 12"
{
    PageType = Document;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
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

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 97852 "NHD Host 12 Ext" extends "NHD Host 12"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97882 "NHD Subs 12"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 12";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 12", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 12")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97912 "NHD Tests 12"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 12";

    [Test]
    procedure A_Doc_QcVeto()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 12";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Doc_QcVeto()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97823 "NHD Host 13"
{
    PageType = Document;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
    }
    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(Confirm('close?', false));
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 97853 "NHD Host 13 Ext" extends "NHD Host 13"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97883 "NHD Subs 13"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 13";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 13", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 13")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97913 "NHD Tests 13"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 13";

    [Test]
    [HandlerFunctions('Yes')]
    procedure A_Doc_QcConfirmYes()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 13";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Doc_QcConfirmYes()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;

    [ConfirmHandler]
    procedure Yes(Question: Text[1024]; var Reply: Boolean)
    begin
        Reply := true;
    end;
}

page 97824 "NHD Host 14"
{
    PageType = Document;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
    }
    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    trigger OnClosePage()
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 97854 "NHD Host 14 Ext" extends "NHD Host 14"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    trigger OnClosePage()
    begin
    end;

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97884 "NHD Subs 14"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 14";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 14", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 14")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97914 "NHD Tests 14"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 14";

    [Test]
    procedure A_Doc_ExtDeclaresClose()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 14";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Doc_ExtDeclaresClose()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97825 "NHD Host 15"
{
    PageType = List;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
    }
    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 97855 "NHD Host 15 Ext" extends "NHD Host 15"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97885 "NHD Subs 15"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 15";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 15", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 15")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97915 "NHD Tests 15"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 15";

    [Test]
    procedure A_List_QcOnly_CardPart()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 15";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_List_QcOnly_CardPart()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97826 "NHD Host 16"
{
    PageType = List;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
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

pageextension 97856 "NHD Host 16 Ext" extends "NHD Host 16"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97886 "NHD Subs 16"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 16";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 16", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 16")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97916 "NHD Tests 16"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 16";

    [Test]
    procedure A_List_CloseOnly_CardPart()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 16";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_List_CloseOnly_CardPart()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97827 "NHD Host 17"
{
    PageType = List;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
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

pageextension 97857 "NHD Host 17 Ext" extends "NHD Host 17"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97887 "NHD Subs 17"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 17";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 17", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 17")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97917 "NHD Tests 17"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 17";

    [Test]
    procedure A_List_Plain_CardPart()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 17";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_List_Plain_CardPart()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97828 "NHD Host 18"
{
    PageType = List;
    SourceTable = "NHD Doc";
    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { field("No."; Rec."No.") { ApplicationArea = All; } } }
        area(FactBoxes) { systempart(Notes; Notes) { ApplicationArea = All; } }
    }
    trigger OnAfterGetRecord()
    begin
        OnHostGotRecord();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    trigger OnClosePage()
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 97858 "NHD Host 18 Ext" extends "NHD Host 18"
{
    layout
    {
        addlast(FactBoxes) { part(Fact; "NHD Fact List") { ApplicationArea = All; SubPageLink = "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97888 "NHD Subs 18"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 18";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 18", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 18")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97918 "NHD Tests 18"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 18";

    [Test]
    procedure A_List_QcClose_ListPart()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 18";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_List_QcClose_ListPart()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97829 "NHD Host 19"
{
    PageType = Document;

    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { label(L) { Caption = 'x'; ApplicationArea = All; } } }
    }
    trigger OnOpenPage()
    begin
        OnHostGotRecord();
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 97859 "NHD Host 19 Ext" extends "NHD Host 19"
{
    layout
    {
        addlast(General) { part(Fact; "NHD Fact Nolink") { ApplicationArea = All; } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97889 "NHD Subs 19"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 19";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 19", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 19")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97919 "NHD Tests 19"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 19";

    [Test]
    procedure A_Doc_Plain_NoSource()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 19";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Doc_Plain_NoSource()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97830 "NHD Host 20"
{
    PageType = Document;

    UsageCategory = None;
    layout
    {
        area(Content) { group(General) { label(L) { Caption = 'x'; ApplicationArea = All; } } }
    }
    trigger OnOpenPage()
    begin
        OnHostGotRecord();
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    trigger OnClosePage()
    begin
    end;

    [IntegrationEvent(true, false)]
    local procedure OnHostGotRecord()
    begin
    end;
}

pageextension 97860 "NHD Host 20 Ext" extends "NHD Host 20"
{
    layout
    {
        addlast(General) { part(Fact; "NHD Fact Nolink") { ApplicationArea = All; } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.Fact.Page.RefreshPageData());
    end;
}

codeunit 97890 "NHD Subs 20"
{
    SingleInstance = true;

    var
        Held: Page "NHD Host 20";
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

    [EventSubscriber(ObjectType::Page, Page::"NHD Host 20", OnHostGotRecord, '', false, false)]
    local procedure Hold(sender: Page "NHD Host 20")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97920 "NHD Tests 20"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs 20";

    [Test]
    procedure A_Doc_QcClose_NoSource()
    var
        Doc: Record "NHD Doc";
        Host: TestPage "NHD Host 20";
    begin
        Doc.DeleteAll();
        Doc."No." := 'H1';
        Doc.Insert();
        Subs.Arm();
        Host.OpenView();
    end;

    [Test]
    procedure B_Doc_QcClose_NoSource()
    var
        Returned: Integer;
    begin
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
    end;
}

page 97805 "NHD PI Fact"
{
    PageType = CardPart;
    SourceTable = "Purchase Header";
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

pageextension 97960 "NHD PI Ext" extends "Purchase Invoice"
{
    layout
    {
        addlast(FactBoxes) { part(HdFact; "NHD PI Fact") { ApplicationArea = All; SubPageLink = "Document Type" = field("Document Type"), "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.HdFact.Page.RefreshPageData());
    end;
}

codeunit 97930 "NHD Subs PI"
{
    SingleInstance = true;

    var
        Held: Page "Purchase Invoice";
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

    [EventSubscriber(ObjectType::Page, Page::"Purchase Invoice", OnAfterOnAfterGetRecord, '', false, false)]
    local procedure Hold(sender: Page "Purchase Invoice"; var PurchaseHeader: Record "Purchase Header")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97940 "NHD Tests BPI"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs PI";

    [Test]
    procedure A_Base_PI()
    var
        H: Record "Purchase Header";
        Host: TestPage "Purchase Invoice";
    begin
        H.SetFilter("No.", 'HD*');
        H.DeleteAll();
        H.Init();
        H."Document Type" := H."Document Type"::Invoice;
        H."No." := 'HD1';
        H.Insert();
        Subs.Arm();
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HD1');
    end;

    [Test]
    procedure B_Base_PI()
    var
        H: Record "Purchase Header";
        Other: TestPage "Purchase Order";
        Returned: Integer;
    begin
        H.Init();
        H."Document Type" := H."Document Type"::Order;
        H."No." := 'HD2';
        H.Insert();
        Other.OpenView();
        Other.Filter.SetFilter("No.", 'HD2');
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
        Other.Close();
    end;
}

page 97806 "NHD SI Fact"
{
    PageType = CardPart;
    SourceTable = "Sales Header";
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

pageextension 97961 "NHD SI Ext" extends "Sales Invoice"
{
    layout
    {
        addlast(FactBoxes) { part(HdFact; "NHD SI Fact") { ApplicationArea = All; SubPageLink = "Document Type" = field("Document Type"), "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.HdFact.Page.RefreshPageData());
    end;
}

codeunit 97931 "NHD Subs SI"
{
    SingleInstance = true;

    var
        Held: Page "Sales Invoice";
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

    [EventSubscriber(ObjectType::Page, Page::"Sales Invoice", OnAfterOnAfterGetRecord, '', false, false)]
    local procedure Hold(sender: Page "Sales Invoice"; var SalesHeader: Record "Sales Header")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97941 "NHD Tests BSI"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs SI";

    [Test]
    procedure A_Base_SI()
    var
        H: Record "Sales Header";
        Host: TestPage "Sales Invoice";
    begin
        H.SetFilter("No.", 'HD*');
        H.DeleteAll();
        H.Init();
        H."Document Type" := H."Document Type"::Invoice;
        H."No." := 'HD1';
        H.Insert();
        Subs.Arm();
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HD1');
    end;

    [Test]
    procedure B_Base_SI()
    var
        H: Record "Sales Header";
        Other: TestPage "Sales Order";
        Returned: Integer;
    begin
        H.Init();
        H."Document Type" := H."Document Type"::Order;
        H."No." := 'HD2';
        H.Insert();
        Other.OpenView();
        Other.Filter.SetFilter("No.", 'HD2');
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
        Other.Close();
    end;
}

page 97807 "NHD PO Fact"
{
    PageType = CardPart;
    SourceTable = "Purchase Header";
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

pageextension 97962 "NHD PO Ext" extends "Purchase Order"
{
    layout
    {
        addlast(FactBoxes) { part(HdFact; "NHD PO Fact") { ApplicationArea = All; SubPageLink = "Document Type" = field("Document Type"), "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.HdFact.Page.RefreshPageData());
    end;
}

codeunit 97932 "NHD Subs PO"
{
    SingleInstance = true;

    var
        Held: Page "Purchase Order";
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

    [EventSubscriber(ObjectType::Page, Page::"Purchase Order", OnAfterOnAfterGetRecord, '', false, false)]
    local procedure Hold(sender: Page "Purchase Order"; var PurchaseHeader: Record "Purchase Header")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97942 "NHD Tests BPO"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs PO";

    [Test]
    procedure A_Base_PO()
    var
        H: Record "Purchase Header";
        Host: TestPage "Purchase Order";
    begin
        H.SetFilter("No.", 'HD*');
        H.DeleteAll();
        H.Init();
        H."Document Type" := H."Document Type"::Order;
        H."No." := 'HD1';
        H.Insert();
        Subs.Arm();
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HD1');
    end;

    [Test]
    procedure B_Base_PO()
    var
        H: Record "Purchase Header";
        Other: TestPage "Purchase Invoice";
        Returned: Integer;
    begin
        H.Init();
        H."Document Type" := H."Document Type"::Invoice;
        H."No." := 'HD2';
        H.Insert();
        Other.OpenView();
        Other.Filter.SetFilter("No.", 'HD2');
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
        Other.Close();
    end;
}

page 97808 "NHD SO Fact"
{
    PageType = CardPart;
    SourceTable = "Sales Header";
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

pageextension 97963 "NHD SO Ext" extends "Sales Order"
{
    layout
    {
        addlast(FactBoxes) { part(HdFact; "NHD SO Fact") { ApplicationArea = All; SubPageLink = "Document Type" = field("Document Type"), "No." = field("No."); } }
    }

    procedure UpdFact(): Integer
    begin
        exit(CurrPage.HdFact.Page.RefreshPageData());
    end;
}

codeunit 97933 "NHD Subs SO"
{
    SingleInstance = true;

    var
        Held: Page "Sales Order";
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

    [EventSubscriber(ObjectType::Page, Page::"Sales Order", OnAfterOnAfterGetRecord, '', false, false)]
    local procedure Hold(sender: Page "Sales Order"; var SalesHeader: Record "Sales Header")
    begin
        if Active then
            Held := sender;
    end;
}

codeunit 97943 "NHD Tests BSO"
{
    Subtype = Test;

    var
        Subs: Codeunit "NHD Subs SO";

    [Test]
    procedure A_Base_SO()
    var
        H: Record "Sales Header";
        Host: TestPage "Sales Order";
    begin
        H.SetFilter("No.", 'HD*');
        H.DeleteAll();
        H.Init();
        H."Document Type" := H."Document Type"::Order;
        H."No." := 'HD1';
        H.Insert();
        Subs.Arm();
        Host.OpenView();
        Host.Filter.SetFilter("No.", 'HD1');
    end;

    [Test]
    procedure B_Base_SO()
    var
        H: Record "Sales Header";
        Other: TestPage "Sales Invoice";
        Returned: Integer;
    begin
        H.Init();
        H."Document Type" := H."Document Type"::Invoice;
        H."No." := 'HD2';
        H.Insert();
        Other.OpenView();
        Other.Filter.SetFilter("No.", 'HD2');
        if not Subs.TryUpd(Returned) then
            Error('the held part did not answer');
        if Returned <> 1 then
            Error('refresh %1', Returned);
        Other.Close();
    end;
}
