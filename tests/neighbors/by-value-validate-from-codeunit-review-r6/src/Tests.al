// Review round 9 of PR 10505 (sanity check of ccd502526b): page facts the cells do not have (a control OnValidate on the typed
// key, Editable = false, an OnAfterGetRecord that changes Rec) and subscribers to OnAfterActionEvent and OnAfterValidateEvent
// that validate Rec. Head answers as main does: no row differs, no entry.
table 51810 "HF Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Status; Integer) { }
        field(3; Code; Code[10])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
    }
    keys { key(PK; Id) { Clustered = true; } }

    local procedure Check(Row: Record "HF Row")
    begin
        if Row.GetFilters() <> '' then
            Error('filtered');
    end;
}

codeunit 51811 "HF Flag"
{
    SingleInstance = true;

    var
        Armed: Text;

    procedure Arm(Tag: Text)
    begin
        Armed := Tag;
    end;

    procedure Take(Tag: Text): Boolean
    begin
        if Armed <> Tag then
            exit(false);
        Armed := '';
        exit(true);
    end;
}

codeunit 51812 "HF Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"HF Card Plain", 'OnAfterActionEvent', 'Touch', false, false)]
    local procedure CardAfterAction(var Rec: Record "HF Row")
    var
        F: Codeunit "HF Flag";
    begin
        if F.Take('act') then
            Rec.Validate(Code, 'X');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HF Card Plain", 'OnAfterValidateEvent', 'Id', false, false)]
    local procedure CardAfterValidate(var Rec: Record "HF Row")
    var
        F: Codeunit "HF Flag";
    begin
        if F.Take('val') then
            Rec.Validate(Code, 'X');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HF List Plain", 'OnAfterActionEvent', 'Touch', false, false)]
    local procedure ListAfterAction(var Rec: Record "HF Row")
    var
        F: Codeunit "HF Flag";
    begin
        if F.Take('act') then
            Rec.Validate(Code, 'X');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HF List Plain", 'OnAfterValidateEvent', 'Id', false, false)]
    local procedure ListAfterValidate(var Rec: Record "HF Row")
    var
        F: Codeunit "HF Flag";
    begin
        if F.Take('val') then
            Rec.Validate(Code, 'X');
    end;
}

page 51814 "HF Card ControlOnValidate"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HF Row";
    layout { area(Content) { group(General) { field(Id; Rec.Id) { trigger OnValidate() begin end; } field(Status; Rec.Status) { } } } }
    actions
    {
        area(Processing)
        {
            action(Touch)
            {
                trigger OnAction()
                begin
                end;
            }
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;
}

page 51815 "HF Card NotEditable"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HF Row";
    Editable = false;
    layout { area(Content) { group(General) { field(Id; Rec.Id) {  } field(Status; Rec.Status) { } } } }
    actions
    {
        area(Processing)
        {
            action(Touch)
            {
                trigger OnAction()
                begin
                end;
            }
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;
}

page 51816 "HF Card GetChangesRec"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HF Row";
    layout { area(Content) { group(General) { field(Id; Rec.Id) {  } field(Status; Rec.Status) { } } } }
    actions
    {
        area(Processing)
        {
            action(Touch)
            {
                trigger OnAction()
                begin
                end;
            }
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;

    trigger OnAfterGetRecord()
    begin
        Rec.Code := 'Q';
    end;
}

page 51817 "HF Card Plain"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HF Row";
    layout { area(Content) { group(General) { field(Id; Rec.Id) {  } field(Status; Rec.Status) { } } } }
    actions
    {
        area(Processing)
        {
            action(Touch)
            {
                trigger OnAction()
                begin
                end;
            }
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;
}

page 51818 "HF List ControlOnValidate"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HF Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { trigger OnValidate() begin end; } field(Status; Rec.Status) { } } } }
    actions
    {
        area(Processing)
        {
            action(Touch)
            {
                trigger OnAction()
                begin
                end;
            }
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;
}

page 51819 "HF List NotEditable"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HF Row";
    Editable = false;
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) {  } field(Status; Rec.Status) { } } } }
    actions
    {
        area(Processing)
        {
            action(Touch)
            {
                trigger OnAction()
                begin
                end;
            }
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;
}

page 51820 "HF List GetChangesRec"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HF Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) {  } field(Status; Rec.Status) { } } } }
    actions
    {
        area(Processing)
        {
            action(Touch)
            {
                trigger OnAction()
                begin
                end;
            }
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;

    trigger OnAfterGetRecord()
    begin
        Rec.Code := 'Q';
    end;
}

page 51821 "HF List Plain"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HF Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) {  } field(Status; Rec.Status) { } } } }
    actions
    {
        area(Processing)
        {
            action(Touch)
            {
                trigger OnAction()
                begin
                end;
            }
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.SetRange(Status, 0);
    end;
}

codeunit 51813 "HF Test"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HF Row";
        F: Codeunit "HF Flag";
    begin
        F.Arm('');
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        R.Id := 2;
        R.Insert();
        R.Id := 3;
        R.Status := 1;
        R.Insert();
    end;

    // Runs on main and on head: no Validate statement, so the app compares one test.
    [Test]
    procedure Seed_NoValidate()
    begin
        Seed();
    end;

    [Test]
    procedure Card_OpenNew_TypedKey_ControlOnValidate()
    var
        P: TestPage "HF Card ControlOnValidate";
        F: Codeunit "HF Flag";
    begin
        Seed();
        
        P.OpenNew();
        P.Id.SetValue(7);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_NotEditable()
    var
        P: TestPage "HF Card NotEditable";
        F: Codeunit "HF Flag";
    begin
        Seed();
        
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_OnAfterGetRecordChangesRec()
    var
        P: TestPage "HF Card GetChangesRec";
        F: Codeunit "HF Flag";
    begin
        Seed();
        
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_OnAfterActionEventSubscriber()
    var
        P: TestPage "HF Card Plain";
        F: Codeunit "HF Flag";
    begin
        Seed();
        F.Arm('act');
        P.OpenEdit();
        P.Touch.Invoke();
    end;

    [Test]
    procedure Card_OpenNew_OnAfterValidateEventSubscriber()
    var
        P: TestPage "HF Card Plain";
        F: Codeunit "HF Flag";
    begin
        Seed();
        F.Arm('val');
        P.OpenNew();
        P.Id.SetValue(7);
    end;

    [Test]
    procedure List_OpenNew_TypedKey_ControlOnValidate()
    var
        P: TestPage "HF List ControlOnValidate";
        F: Codeunit "HF Flag";
    begin
        Seed();
        
        P.OpenNew();
        P.Id.SetValue(7);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_NotEditable()
    var
        P: TestPage "HF List NotEditable";
        F: Codeunit "HF Flag";
    begin
        Seed();
        
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_OnAfterGetRecordChangesRec()
    var
        P: TestPage "HF List GetChangesRec";
        F: Codeunit "HF Flag";
    begin
        Seed();
        
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_OnAfterActionEventSubscriber()
    var
        P: TestPage "HF List Plain";
        F: Codeunit "HF Flag";
    begin
        Seed();
        F.Arm('act');
        P.OpenEdit();
        P.Touch.Invoke();
    end;

    [Test]
    procedure List_OpenNew_OnAfterValidateEventSubscriber()
    var
        P: TestPage "HF List Plain";
        F: Codeunit "HF Flag";
    begin
        Seed();
        F.Arm('val');
        P.OpenNew();
        P.Id.SetValue(7);
    end;
}
