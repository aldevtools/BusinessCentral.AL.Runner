// Page shape of the by-value Validate hand-on (assumption `by-value-validate-hand-on`): a page is a cell page only when what it
// declares and runs equals the cells' pages (corpus PR 2060 at c8127ce14, ByValueHandOnTableProcedure.al :249-406). One fact
// differs per row from the control page (a card and a list with the cells' SourceTableView): an action that reads another
// row, another sort or filter of the view, Rec moved in OnOpenPage, a control property, a subscriber that moves Rec at the open,
// and a part. Every such row answers as main does; the control rows run the cells.
table 51850 "PS Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
        field(3; Status; Option) { OptionMembers = Open,Posted; }
        field(4; Code; Code[10])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
        key(ByName; Name) { }
    }

    local procedure Check(Row: Record "PS Row")
    begin
        if Row.GetFilters() <> '' then
            Error('filtered');
    end;
}

codeunit 51851 "PS Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"PS Card OpeningSubscriber", 'OnOpenPageEvent', '', false, false)]
    local procedure CardOpening(var Rec: Record "PS Row")
    begin
        if Rec.FindLast() then;
    end;

    [EventSubscriber(ObjectType::Page, Page::"PS List OpeningSubscriber", 'OnOpenPageEvent', '', false, false)]
    local procedure ListOpening(var Rec: Record "PS Row")
    begin
        if Rec.FindLast() then;
    end;
}

page 51852 "PS Part"
{
    PageType = ListPart;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    layout { area(Content) { repeater(Rows) { field(Id; Rec.Id) { } } } }

    trigger OnOpenPage()
    var
        Other: Record "PS Row";
    begin
        Other.Id := 90;
        Other.Status := Other.Status::Open;
        if Other.Insert() then;
    end;
}

page 51860 "PS Card Control"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            group(General) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51861 "PS Card ActionFindLast"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            group(General) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.FindLast();
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51862 "PS Card ActionGet"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            group(General) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Get(2);
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51863 "PS Card ViewOtherSort"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Id) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            group(General) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51864 "PS Card ViewOtherFilter"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Posted));
    layout
    {
        area(Content)
        {
            group(General) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51865 "PS Card OpenFindLast"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            group(General) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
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
        Rec.FindLast();
    end;
}

page 51866 "PS Card ControlProperty"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            group(General) {
                field(Id; Rec.Id) { Visible = true; }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51867 "PS Card OpeningSubscriber"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            group(General) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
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
        Rec.SetRange(Status, Rec.Status::Open);
    end;
}

page 51868 "PS Card PartHost"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            group(General) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
            part(Lines; "PS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51869 "PS List Control"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            repeater(Rows) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51870 "PS List ActionFindLast"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            repeater(Rows) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.FindLast();
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51871 "PS List ActionGet"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            repeater(Rows) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Get(2);
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51872 "PS List ViewOtherSort"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Id) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            repeater(Rows) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51873 "PS List ViewOtherFilter"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Posted));
    layout
    {
        area(Content)
        {
            repeater(Rows) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51874 "PS List OpenFindLast"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            repeater(Rows) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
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
        Rec.FindLast();
    end;
}

page 51875 "PS List ControlProperty"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            repeater(Rows) {
                field(Id; Rec.Id) { Visible = true; }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51876 "PS List OpeningSubscriber"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            repeater(Rows) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
        }
    }
    actions
    {
        area(Processing)
        {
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
        Rec.SetRange(Status, Rec.Status::Open);
    end;
}

page 51877 "PS List PartHost"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableView = sorting(Name) where(Status = const(Open));
    layout
    {
        area(Content)
        {
            repeater(Rows) {
                field(Id; Rec.Id) {  }
                field(Name; Rec.Name) { }
            }
            part(Lines; "PS Part") { ApplicationArea = All; }
        }
    }
    actions
    {
        area(Processing)
        {
            action(ValidateCode)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

codeunit 51853 "PS Test"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "PS Row";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Name := 'A';
        R.Insert();
        R.Id := 2;
        R.Name := 'B';
        R.Insert();
        R.Id := 3;
        R.Name := 'C';
        R.Status := R.Status::Posted;
        R.Insert();
    end;

    [Test]
    procedure Card_OpenEdit_ActionFindLastBeforeValidate()
    var
        P: TestPage "PS Card ActionFindLast";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ActionGetBeforeValidate()
    var
        P: TestPage "PS Card ActionGet";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ViewSortedByOtherKey()
    var
        P: TestPage "PS Card ViewOtherSort";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ViewOtherFilter()
    var
        P: TestPage "PS Card ViewOtherFilter";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_OnOpenPageFindLast()
    var
        P: TestPage "PS Card OpenFindLast";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ControlProperty()
    var
        P: TestPage "PS Card ControlProperty";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_OpeningSubscriber()
    var
        P: TestPage "PS Card OpeningSubscriber";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_PartWritesHost()
    var
        P: TestPage "PS Card PartHost";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ActionFindLastBeforeValidate()
    var
        P: TestPage "PS List ActionFindLast";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ActionGetBeforeValidate()
    var
        P: TestPage "PS List ActionGet";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ViewSortedByOtherKey()
    var
        P: TestPage "PS List ViewOtherSort";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ViewOtherFilter()
    var
        P: TestPage "PS List ViewOtherFilter";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_OnOpenPageFindLast()
    var
        P: TestPage "PS List OpenFindLast";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ControlProperty()
    var
        P: TestPage "PS List ControlProperty";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_OpeningSubscriber()
    var
        P: TestPage "PS List OpeningSubscriber";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_PartWritesHost()
    var
        P: TestPage "PS List PartHost";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    // Runs on main and on head: no Validate statement, so the app compares one test on every version.
    [Test]
    procedure Seed_NoValidate()
    begin
        Seed();
    end;
}

codeunit 51854 "PS Served Test"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "PS Row";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Name := 'A';
        R.Insert();
        R.Id := 2;
        R.Name := 'B';
        R.Insert();
        R.Id := 3;
        R.Name := 'C';
        R.Status := R.Status::Posted;
        R.Insert();
    end;

    [Test]
    procedure Card_OpenEdit_Control()
    var
        P: TestPage "PS Card Control";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_Control()
    var
        P: TestPage "PS List Control";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;
}
