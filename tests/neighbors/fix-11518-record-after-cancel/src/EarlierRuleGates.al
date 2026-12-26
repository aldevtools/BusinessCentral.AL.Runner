// Three shapes that keep the earlier rules beside a measured one: an action that takes the row out on a page no cell measures,
// a page that writes a filter on a field the record of SetRecord filters, and a lookup closed by other code or from a
// conditional relation. The last test is the measured lookup beside them.
table 61060 "RAC Gate Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "RAC Gate List";
    fields { field(1; "Code"; Code[10]) { } field(2; Grp; Code[10]) { } }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 61061 "RAC Gate Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Plain; Code[10]) { TableRelation = "RAC Gate Row"; }
        field(3; Cond; Code[10]) { TableRelation = if ("Code" = const('H')) "RAC Gate Row"; }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 61060 "RAC Gate List"
{
    PageType = List;
    SourceTable = "RAC Gate Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } } } }
    actions
    {
        area(Processing)
        {
            action(JustClose) { ApplicationArea = All; trigger OnAction() begin CurrPage.Close(); end; }
            action(WorkClose) { ApplicationArea = All; trigger OnAction() begin N += 1; CurrPage.Close(); end; }
        }
    }

    var
        N: Integer;
}

page 61061 "RAC Gate Row Code"
{
    PageType = Card;
    SourceTable = "RAC Gate Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(DoOut)
            {
                ApplicationArea = All;
                trigger OnAction()
                var
                    R: Record "RAC Gate Row";
                begin
                    R.Get(Rec."Code");
                    R.Grp := 'Y';
                    R.Modify();
                    CurrPage.Update(false);
                end;
            }
        }
    }

    trigger OnAfterGetRecord()
    begin
        N += 1;
    end;

    var
        N: Integer;
}

page 61062 "RAC Gate Own Filter"
{
    PageType = Card;
    SourceTable = "RAC Gate Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } } }

    trigger OnOpenPage()
    begin
        Rec.SetRange(Grp, 'X');
    end;
}

page 61063 "RAC Gate Host Card"
{
    PageType = Card;
    SourceTable = "RAC Gate Host";
    ApplicationArea = All;
    layout { area(Content) { field(Plain; Rec.Plain) { ApplicationArea = All; } field(Cond; Rec.Cond) { ApplicationArea = All; } } }
}

page 61064 "RAC Gate Rec Filter"
{
    PageType = Card;
    SourceTable = "RAC Gate Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } } }

    trigger OnOpenPage()
    begin
        Rec.SetRecFilter();
    end;
}

page 61065 "RAC Gate Copy Back"
{
    PageType = Card;
    SourceTable = "RAC Gate Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } } }

    trigger OnOpenPage()
    var
        Saved: Record "RAC Gate Row";
    begin
        Saved.Copy(Rec);
        Rec.SetRange(Grp, 'X');
        Rec.Copy(Saved);
    end;
}

page 61066 "RAC Gate CopyFilters Back"
{
    PageType = Card;
    SourceTable = "RAC Gate Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } } }

    trigger OnOpenPage()
    var
        Saved: Record "RAC Gate Row";
    begin
        Saved.Copy(Rec);
        Rec.SetRange(Grp, 'X');
        Rec.CopyFilters(Saved);
    end;
}

page 61067 "RAC Gate SetTable Back"
{
    PageType = Card;
    SourceTable = "RAC Gate Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } } }

    trigger OnOpenPage()
    var
        Saved: RecordRef;
    begin
        Saved.GetTable(Rec);
        Rec.SetRange(Grp, 'X');
        Saved.SetTable(Rec);
    end;
}

codeunit 61060 "RAC Earlier Rule Gates"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "RAC Gate Row";
        H: Record "RAC Gate Host";
    begin
        R.DeleteAll();
        H.DeleteAll();
        R."Code" := 'A';
        R.Grp := 'X';
        R.Insert();
        R."Code" := 'B';
        R.Insert();
        H."Code" := 'H';
        H.Insert();
    end;

    [Test]
    [HandlerFunctions('RowCodeH')]
    procedure Gate_ActionTakesRowOutOfPageWithRowCode()
    var
        R: Record "RAC Gate Row";
    begin
        Seed();
        R.SetRange(Grp, 'X');
        if Page.RunModal(Page::"RAC Gate Row Code", R) = Action::None then
            Error('answer');
        Error('OBS %1/%2', R."Code", R.Grp);
    end;

    [ModalPageHandler]
    procedure RowCodeH(var P: TestPage "RAC Gate Row Code")
    begin
        P.DoOut.Invoke();
    end;

    [Test]
    [HandlerFunctions('OwnFilterH')]
    procedure Gate_PageWritesFilterOfSetRecord()
    var
        R: Record "RAC Gate Row";
        P: Page "RAC Gate Own Filter";
    begin
        Seed();
        R.Get('A');
        R.SetRange(Grp, 'X');
        P.SetRecord(R);
        P.LookupMode(true);
        if P.RunModal() <> Action::LookupCancel then
            Error('answer');
        Clear(R);
        P.GetRecord(R);
        Error('OBS %1/%2', R."Code", R.Grp);
    end;

    [ModalPageHandler]
    procedure OwnFilterH(var P: TestPage "RAC Gate Own Filter")
    var
        R: Record "RAC Gate Row";
    begin
        R.Get('A');
        R.Grp := 'Y';
        R.Modify();
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('RecFilterH')]
    procedure Gate_PageSetsRecFilterOfSetRecord()
    var
        R: Record "RAC Gate Row";
        P: Page "RAC Gate Rec Filter";
    begin
        Seed();
        R.Get('A');
        R.SetRange("Code", 'A');
        R.SetRange(Grp, 'X');
        P.SetRecord(R);
        P.LookupMode(true);
        if P.RunModal() <> Action::LookupCancel then
            Error('answer');
        Clear(R);
        P.GetRecord(R);
        Error('OBS %1/%2', R."Code", R.Grp);
    end;

    [ModalPageHandler]
    procedure RecFilterH(var P: TestPage "RAC Gate Rec Filter")
    var
        R: Record "RAC Gate Row";
    begin
        R.Get('A');
        R.Grp := 'Y';
        R.Modify();
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('CopyBackH')]
    procedure Gate_PageCopiesSetRecordFiltersBack()
    var
        R: Record "RAC Gate Row";
        P: Page "RAC Gate Copy Back";
    begin
        Seed();
        R.Get('A');
        R.SetRange(Grp, 'X');
        P.SetRecord(R);
        P.LookupMode(true);
        if P.RunModal() <> Action::LookupCancel then
            Error('answer');
        Clear(R);
        P.GetRecord(R);
        Error('OBS %1/%2', R."Code", R.Grp);
    end;

    [ModalPageHandler]
    procedure CopyBackH(var P: TestPage "RAC Gate Copy Back")
    var
        R: Record "RAC Gate Row";
    begin
        R.Get('A');
        R.Grp := 'Y';
        R.Modify();
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('CopyFiltersBackH')]
    procedure Gate_PageCopyFiltersSetRecordFiltersBack()
    var
        R: Record "RAC Gate Row";
        P: Page "RAC Gate CopyFilters Back";
    begin
        Seed();
        R.Get('A');
        R.SetRange(Grp, 'X');
        P.SetRecord(R);
        P.LookupMode(true);
        if P.RunModal() <> Action::LookupCancel then
            Error('answer');
        Clear(R);
        P.GetRecord(R);
        Error('OBS %1/%2', R."Code", R.Grp);
    end;

    [ModalPageHandler]
    procedure CopyFiltersBackH(var P: TestPage "RAC Gate CopyFilters Back")
    var
        R: Record "RAC Gate Row";
    begin
        R.Get('A');
        R.Grp := 'Y';
        R.Modify();
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('SetTableBackH')]
    procedure Gate_PageSetTableBringsSetRecordFiltersBack()
    var
        R: Record "RAC Gate Row";
        P: Page "RAC Gate SetTable Back";
    begin
        Seed();
        R.Get('A');
        R.SetRange(Grp, 'X');
        P.SetRecord(R);
        P.LookupMode(true);
        if P.RunModal() <> Action::LookupCancel then
            Error('answer');
        Clear(R);
        P.GetRecord(R);
        Error('OBS %1/%2', R."Code", R.Grp);
    end;

    [ModalPageHandler]
    procedure SetTableBackH(var P: TestPage "RAC Gate SetTable Back")
    var
        R: Record "RAC Gate Row";
    begin
        R.Get('A');
        R.Grp := 'Y';
        R.Modify();
        P.Cancel().Invoke();
    end;

    [Test]
    [HandlerFunctions('ReturnsH')]
    procedure Gate_LookupOfConditionalRelation()
    var
        P: TestPage "RAC Gate Host Card";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H');
        P.Cond.Lookup();
        Error('OBS %1', P.Cond.Value());
    end;

    [Test]
    [HandlerFunctions('WorkCloseH')]
    procedure Gate_LookupClosedByActionWithMoreCode()
    var
        P: TestPage "RAC Gate Host Card";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H');
        P.Plain.Lookup();
        Error('OBS %1', P.Plain.Value());
    end;

    [Test]
    [HandlerFunctions('JustCloseH')]
    procedure Gate_LookupClosedByCloseOnlyAction()
    var
        P: TestPage "RAC Gate Host Card";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('H');
        P.Plain.Lookup();
        Error('OBS %1', P.Plain.Value());
    end;

    [ModalPageHandler]
    procedure ReturnsH(var P: TestPage "RAC Gate List")
    begin
        P.GoToKey('B');
    end;

    [ModalPageHandler]
    procedure WorkCloseH(var P: TestPage "RAC Gate List")
    begin
        P.GoToKey('B');
        P.WorkClose.Invoke();
    end;

    [ModalPageHandler]
    procedure JustCloseH(var P: TestPage "RAC Gate List")
    begin
        P.GoToKey('B');
        P.JustClose.Invoke();
    end;
}
