// Review round 7 of PR 10505 (Stefan's review of 51febb18b9): a subscriber to a page's platform events that validates Rec at the
// moments no cell has (Close, an action's or a SetValue's OnAfterGetCurrRecordEvent, the typed-key SetValue). Head answers as main does.
table 51790 "HE Row"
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

    local procedure Check(Row: Record "HE Row")
    begin
        if Row.GetFilters() <> '' then
            Error('filtered');
    end;
}

codeunit 51791 "HE Flag"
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

codeunit 51792 "HE Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"HE Card", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Cardqc(var Rec: Record "HE Row"; var AllowClose: Boolean)
    var
        F: Codeunit "HE Flag";
    begin
        if F.Take('qc') then
            Rec.Validate(Code, 'X');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HE Card", 'OnClosePageEvent', '', false, false)]
    local procedure Cardcl(var Rec: Record "HE Row")
    var
        F: Codeunit "HE Flag";
    begin
        if F.Take('cl') then
            Rec.Validate(Code, 'X');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HE Card", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure Cardcur(var Rec: Record "HE Row")
    var
        F: Codeunit "HE Flag";
    begin
        if F.Take('cur') then
            Rec.Validate(Code, 'X');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HE Card", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure Cardrec(var Rec: Record "HE Row")
    var
        F: Codeunit "HE Flag";
    begin
        if F.Take('rec') then
            Rec.Validate(Code, 'X');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HE List", 'OnQueryClosePageEvent', '', false, false)]
    local procedure Listqc(var Rec: Record "HE Row"; var AllowClose: Boolean)
    var
        F: Codeunit "HE Flag";
    begin
        if F.Take('qc') then
            Rec.Validate(Code, 'X');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HE List", 'OnClosePageEvent', '', false, false)]
    local procedure Listcl(var Rec: Record "HE Row")
    var
        F: Codeunit "HE Flag";
    begin
        if F.Take('cl') then
            Rec.Validate(Code, 'X');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HE List", 'OnAfterGetCurrRecordEvent', '', false, false)]
    local procedure Listcur(var Rec: Record "HE Row")
    var
        F: Codeunit "HE Flag";
    begin
        if F.Take('cur') then
            Rec.Validate(Code, 'X');
    end;

    [EventSubscriber(ObjectType::Page, Page::"HE List", 'OnAfterGetRecordEvent', '', false, false)]
    local procedure Listrec(var Rec: Record "HE Row")
    var
        F: Codeunit "HE Flag";
    begin
        if F.Take('rec') then
            Rec.Validate(Code, 'X');
    end;
}

page 51793 "HE Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HE Row";
    layout { area(Content) { group(General) { field(Id; Rec.Id) { } field(Status; Rec.Status) { } } } }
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
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    trigger OnClosePage()
    begin
    end;
}

page 51794 "HE List"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "HE Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } field(Status; Rec.Status) { } } } }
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
    end;

    trigger OnAfterGetCurrRecord()
    begin
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        exit(true);
    end;

    trigger OnClosePage()
    begin
    end;
}

codeunit 51795 "HE Test"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "HE Row";
        F: Codeunit "HE Flag";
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

    [Test]
    procedure Card_QueryClosePageEvent()
    var
        P: TestPage "HE Card";
        F: Codeunit "HE Flag";
    begin
        Seed();
        P.OpenEdit();
        F.Arm('qc');
        P.Close();
    end;

    [Test]
    procedure Card_ClosePageEvent()
    var
        P: TestPage "HE Card";
        F: Codeunit "HE Flag";
    begin
        Seed();
        P.OpenEdit();
        F.Arm('cl');
        P.Close();
    end;

    [Test]
    procedure Card_AfterGetCurrRecordEvent_AfterInvoke()
    var
        P: TestPage "HE Card";
        F: Codeunit "HE Flag";
    begin
        Seed();
        P.OpenEdit();
        F.Arm('cur');
        P.Touch.Invoke();
    end;

    [Test]
    procedure Card_AfterGetCurrRecordEvent_TypedKey()
    var
        P: TestPage "HE Card";
        F: Codeunit "HE Flag";
    begin
        Seed();
        P.OpenNew();
        F.Arm('cur');
        P.Id.SetValue(7);
    end;

    [Test]
    procedure Card_AfterGetRecordEvent_TypedKey()
    var
        P: TestPage "HE Card";
        F: Codeunit "HE Flag";
    begin
        Seed();
        P.OpenNew();
        F.Arm('rec');
        P.Id.SetValue(7);
    end;

    [Test]
    procedure List_QueryClosePageEvent()
    var
        P: TestPage "HE List";
        F: Codeunit "HE Flag";
    begin
        Seed();
        P.OpenEdit();
        F.Arm('qc');
        P.Close();
    end;

    [Test]
    procedure List_ClosePageEvent()
    var
        P: TestPage "HE List";
        F: Codeunit "HE Flag";
    begin
        Seed();
        P.OpenEdit();
        F.Arm('cl');
        P.Close();
    end;

    [Test]
    procedure List_AfterGetCurrRecordEvent_AfterInvoke()
    var
        P: TestPage "HE List";
        F: Codeunit "HE Flag";
    begin
        Seed();
        P.OpenEdit();
        F.Arm('cur');
        P.Touch.Invoke();
    end;

    [Test]
    procedure List_AfterGetCurrRecordEvent_TypedKey()
    var
        P: TestPage "HE List";
        F: Codeunit "HE Flag";
    begin
        Seed();
        P.OpenNew();
        F.Arm('cur');
        P.Id.SetValue(7);
    end;

    [Test]
    procedure List_AfterGetRecordEvent_TypedKey()
    var
        P: TestPage "HE List";
        F: Codeunit "HE Flag";
    begin
        Seed();
        P.OpenNew();
        F.Arm('rec');
        P.Id.SetValue(7);
    end;
}
