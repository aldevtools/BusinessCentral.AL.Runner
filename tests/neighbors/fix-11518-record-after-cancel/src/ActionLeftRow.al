// An action of the page moves the row the modal page stands on out of the view.

table 61020 "RAC Move Row"
{
    DataClassification = SystemMetadata;
    LookupPageId = "RAC Move Lookup";
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Grp; Code[10]) { }
        field(3; Total; Integer) { FieldClass = FlowField; CalcFormula = count("RAC Move Row" where(Grp = field(Grp))); }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

table 61021 "RAC Move Host"
{
    DataClassification = SystemMetadata;
    fields
    {
        field(1; "Code"; Code[10]) { }
        field(2; Ref; Code[10]) { TableRelation = "RAC Move Row"; }
    }
    keys { key(PK; "Code") { Clustered = true; } }
}

page 61020 "RAC Move List"
{
    PageType = List;
    SourceTable = "RAC Move Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }
    actions
    {
        area(Processing)
        {
            action(Out) { ApplicationArea = All; trigger OnAction() begin Rec.Grp := 'X'; Rec.Modify(); end; }
        }
    }

    procedure Current(): Text
    begin
        exit(Rec."Code");
    end;
}

page 61021 "RAC Move Close"
{
    PageType = List;
    SourceTable = "RAC Move Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }
    actions
    {
        area(Processing)
        {
            action(Out) { ApplicationArea = All; trigger OnAction() begin Rec.Grp := 'X'; Rec.Modify(); end; }
        }
    }

    trigger OnClosePage()
    var
        Log: Codeunit "RAC Move Log";
    begin
        Log.Note(Rec."Code");
    end;
}

page 61022 "RAC Move Card"
{
    PageType = Card;
    SourceTable = "RAC Move Row";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } field(Total; Rec.Total) { ApplicationArea = All; } } }
    actions
    {
        area(Processing)
        {
            action(Out) { ApplicationArea = All; trigger OnAction() begin Rec.Grp := 'X'; Rec.Modify(); end; }
            action(DelRow) { ApplicationArea = All; trigger OnAction() begin Rec.Delete(); end; }
        }
    }

    trigger OnClosePage()
    var
        Log: Codeunit "RAC Move Log";
    begin
        Log.Note(Rec."Code" + '/' + Rec.Grp);
    end;
}

page 61023 "RAC Move Extended"
{
    PageType = List;
    SourceTable = "RAC Move Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }
    actions
    {
        area(Processing)
        {
            action(Out) { ApplicationArea = All; trigger OnAction() begin Rec.Grp := 'X'; Rec.Modify(); end; }
        }
    }
}

pageextension 61023 "RAC Move Extension" extends "RAC Move Extended"
{
    trigger OnAfterGetRecord()
    begin
    end;
}

page 61024 "RAC Move Subscribed"
{
    PageType = List;
    SourceTable = "RAC Move Row";
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }
    actions
    {
        area(Processing)
        {
            action(Out) { ApplicationArea = All; trigger OnAction() begin Rec.Grp := 'X'; Rec.Modify(); end; }
        }
    }

    trigger OnAfterGetRecord()
    begin
    end;
}

page 61025 "RAC Move Lookup"
{
    PageType = List;
    SourceTable = "RAC Move Row";
    SourceTableView = where(Grp = const('C'));
    ApplicationArea = All;
    layout { area(Content) { repeater(Rows) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Grp; Rec.Grp) { ApplicationArea = All; } } } }
    actions
    {
        area(Processing)
        {
            action(Out) { ApplicationArea = All; trigger OnAction() begin Rec.Grp := 'X'; Rec.Modify(); end; }
        }
    }
}

page 61026 "RAC Move Host Card"
{
    PageType = Card;
    SourceTable = "RAC Move Host";
    ApplicationArea = All;
    layout { area(Content) { field("Code"; Rec."Code") { ApplicationArea = All; } field(Ref; Rec.Ref) { ApplicationArea = All; } } }
}

codeunit 61020 "RAC Move Log"
{
    SingleInstance = true;

    var
        Text: Text;

    procedure Note(T: Text)
    begin
        Text += T + ';';
    end;

    procedure Take() Noted: Text
    begin
        Noted := Text;
        Text := '';
    end;

    [EventSubscriber(ObjectType::Page, Page::"RAC Move Subscribed", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure OnSubscribedRow(var Rec: Record "RAC Move Row")
    begin
    end;
}

codeunit 61021 "RAC Action Left Row"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "RAC Move Log";
        Seen: Text;
        Runs: Integer;

    local procedure Seed(var R: Record "RAC Move Row")
    var
        Row: Record "RAC Move Row";
    begin
        Row.DeleteAll();
        Row."Code" := 'A';
        Row.Grp := 'C';
        Row.Insert();
        Row."Code" := 'B';
        Row.Insert();
        Commit();
        R.Get('A');
        R.SetRange(Grp, 'C');
        Seen := '';
        Runs := 0;
        Log.Take();
    end;

    [Test]
    [HandlerFunctions('ListReadsAfter')]
    procedure List_NextCall()
    var
        R: Record "RAC Move Row";
    begin
        Seed(R);
        Page.RunModal(Page::"RAC Move List", R);
        Error('OBS %1', Seen);
    end;

    [Test]
    [HandlerFunctions('ListOks')]
    procedure List_RecordAfterOk()
    var
        R: Record "RAC Move Row";
    begin
        Seed(R);
        if Page.RunModal(Page::"RAC Move List", R) = Action::OK then;
        Error('OBS %1', R."Code");
    end;

    [Test]
    [HandlerFunctions('CloseOks')]
    procedure CloseTrigger_OnMovedPage()
    var
        R: Record "RAC Move Row";
    begin
        Seed(R);
        Page.RunModal(Page::"RAC Move Close", R);
        Error('OBS %1', Log.Take());
    end;

    [Test]
    [HandlerFunctions('ListOks')]
    procedure Variable_ProcedureAfterRun()
    var
        R: Record "RAC Move Row";
        List: Page "RAC Move List";
    begin
        Seed(R);
        List.SetTableView(R);
        List.RunModal();
        Error('OBS %1', List.Current());
    end;

    [Test]
    [HandlerFunctions('ListOksThenReads')]
    procedure Variable_SecondRun()
    var
        R: Record "RAC Move Row";
        List: Page "RAC Move List";
    begin
        Seed(R);
        List.SetTableView(R);
        List.RunModal();
        List.RunModal();
        Error('OBS %1', Seen);
    end;

    [Test]
    [HandlerFunctions('ExtendedReadsAfter')]
    procedure RowTriggerOfPageExtension()
    var
        R: Record "RAC Move Row";
    begin
        Seed(R);
        Page.RunModal(Page::"RAC Move Extended", R);
        Error('OBS %1', Seen);
    end;

    [Test]
    [HandlerFunctions('SubscribedReadsAfter')]
    procedure RowSubscriberOfPage()
    var
        R: Record "RAC Move Row";
    begin
        Seed(R);
        Page.RunModal(Page::"RAC Move Subscribed", R);
        Error('OBS %1', Seen);
    end;

    [Test]
    [HandlerFunctions('LookupReadsAfter')]
    procedure RelationLookupPage()
    var
        R: Record "RAC Move Row";
        Host: Record "RAC Move Host";
        Card: TestPage "RAC Move Host Card";
    begin
        Seed(R);
        Host.DeleteAll();
        Host."Code" := 'H';
        Host.Insert();
        Commit();
        Card.OpenEdit();
        Card.Ref.Lookup();
        Error('OBS %1 ref=%2', Seen, Card.Ref.Value());
    end;

    [Test]
    [HandlerFunctions('CardOuts')]
    procedure Card_CloseTriggersSeeStoredRow()
    var
        R: Record "RAC Move Row";
    begin
        Seed(R);
        R.SetRange("Code", 'A');
        Page.RunModal(Page::"RAC Move Card", R);
        Error('OBS %1', Log.Take());
    end;

    [Test]
    [HandlerFunctions('CardCancels')]
    procedure Card_FlowFieldOfRowReadByKey()
    var
        R: Record "RAC Move Row";
        Got: Record "RAC Move Row";
        Card: Page "RAC Move Card";
    begin
        Seed(R);
        R.SetRange("Code", 'A');
        Card.SetRecord(R);
        Card.SetTableView(R);
        Card.LookupMode(true);
        if Card.RunModal() = Action::LookupOK then;
        Card.GetRecord(Got);
        Error('OBS %1/%2/%3', Got."Code", Got.Grp, Got.Total);
    end;

    [Test]
    [HandlerFunctions('CardDeletes')]
    procedure Card_DeletedRow_Result()
    var
        R: Record "RAC Move Row";
        Card: Page "RAC Move Card";
        Result: Action;
    begin
        Seed(R);
        R.SetRange("Code", 'A');
        Card.SetTableView(R);
        Result := Card.RunModal();
        Error('OBS %1', Result);
    end;

    [ModalPageHandler]
    procedure ListReadsAfter(var P: TestPage "RAC Move List")
    begin
        P.Out.Invoke();
        Seen := P."Code".Value();
    end;

    [ModalPageHandler]
    procedure ListOksThenReads(var P: TestPage "RAC Move List")
    begin
        if Runs = 0 then begin
            P.Out.Invoke();
            P.OK().Invoke();
        end else
            Seen := P."Code".Value();
        Runs += 1;
    end;

    [ModalPageHandler]
    procedure ListOks(var P: TestPage "RAC Move List")
    begin
        P.Out.Invoke();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure CloseOks(var P: TestPage "RAC Move Close")
    begin
        P.Out.Invoke();
        P.OK().Invoke();
    end;

    [ModalPageHandler]
    procedure ExtendedReadsAfter(var P: TestPage "RAC Move Extended")
    begin
        P.Out.Invoke();
        Seen := P."Code".Value();
    end;

    [ModalPageHandler]
    procedure SubscribedReadsAfter(var P: TestPage "RAC Move Subscribed")
    begin
        P.Out.Invoke();
        Seen := P."Code".Value();
    end;

    [ModalPageHandler]
    procedure LookupReadsAfter(var P: TestPage "RAC Move Lookup")
    begin
        P.Out.Invoke();
        Seen := P."Code".Value();
    end;

    [ModalPageHandler]
    procedure CardOuts(var P: TestPage "RAC Move Card")
    begin
        P.Out.Invoke();
    end;

    [ModalPageHandler]
    procedure CardDeletes(var P: TestPage "RAC Move Card")
    begin
        P.DelRow.Invoke();
    end;

    [ModalPageHandler]
    procedure CardCancels(var P: TestPage "RAC Move Card")
    var
        Row: Record "RAC Move Row";
    begin
        Row.Get('A');
        Row.Grp := 'X';
        Row.Modify();
        P.Cancel().Invoke();
    end;
}
