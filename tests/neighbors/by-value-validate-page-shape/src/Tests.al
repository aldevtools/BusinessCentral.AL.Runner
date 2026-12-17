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
        field(5; Flag; Boolean) { }
        field(6; Mode; Integer) { }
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

page 51878 "PS Card Chain1"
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
                    P1();
                end;
            }
        }
    }

    local procedure P1()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51879 "PS Card Chain2"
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
                    P1();
                end;
            }
        }
    }

    local procedure P1()
    begin
        P2();
    end;

    local procedure P2()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51880 "PS Card Chain3"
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
                    P1();
                end;
            }
        }
    }

    local procedure P1()
    begin
        P2();
    end;

    local procedure P2()
    begin
        P3();
    end;

    local procedure P3()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51881 "PS Card Chain5"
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
                    P1();
                end;
            }
        }
    }

    local procedure P1()
    begin
        P2();
    end;

    local procedure P2()
    begin
        P3();
    end;

    local procedure P3()
    begin
        P4();
    end;

    local procedure P4()
    begin
        P5();
    end;

    local procedure P5()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51882 "PS Card TwoValidates"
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
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51883 "PS Card TwoValidatesChain"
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
                    P1();
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }

    local procedure P1()
    begin
        P2();
    end;

    local procedure P2()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51884 "PS Card AssignBefore"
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
                    Rec.Mode := 1;
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51885 "PS Card AssignAfter"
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
                    Rec.Mode := 1;
                end;
            }
        }
    }
}

page 51886 "PS Card TwoAssign"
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
                    Rec.Mode := 1;
                    Rec.Mode := 2;
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51887 "PS Card Recursive"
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
                    P1();
                end;
            }
        }
    }

    local procedure P1()
    begin
        Rec.Validate(Code, 'X');
        P1();
    end;
}

page 51888 "PS Card OpenGroup4"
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
        Rec.FilterGroup(4);
        Rec.SetRange(Flag, true);
        Rec.FilterGroup(0);
    end;
}

page 51889 "PS Card OpenGroupMinus1"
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
        Rec.FilterGroup(-1);
        Rec.SetRange(Flag, true);
        Rec.FilterGroup(0);
    end;
}

page 51890 "PS Card OpenGroupNotClosed"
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
        Rec.FilterGroup(2);
        Rec.SetRange(Flag, true);
    end;
}

page 51891 "PS Card OpenGroupReversed"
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
        Rec.FilterGroup(0);
        Rec.SetRange(Flag, true);
        Rec.FilterGroup(2);
    end;
}

page 51892 "PS Card OpenSetRangeKeyField"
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
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 1);
        Rec.FilterGroup(0);
    end;
}

page 51893 "PS Card OpenSetRangeOneArg"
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
        Rec.FilterGroup(2);
        Rec.SetRange(Flag);
        Rec.FilterGroup(0);
    end;
}

page 51894 "PS Card OpenSetRangeThreeArgs"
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
        Rec.FilterGroup(2);
        Rec.SetRange(Flag, true, true);
        Rec.FilterGroup(0);
    end;
}

page 51895 "PS Card OpenSetRangeNoGroup"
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
        Rec.SetRange(Flag, true);
    end;
}

page 51896 "PS Card OpenFlagGroups"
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
        Rec.FilterGroup(2);
        Rec.SetRange(Flag, true);
        Rec.FilterGroup(0);
    end;
}

page 51897 "PS List Chain1"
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
                    P1();
                end;
            }
        }
    }

    local procedure P1()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51898 "PS List Chain2"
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
                    P1();
                end;
            }
        }
    }

    local procedure P1()
    begin
        P2();
    end;

    local procedure P2()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51899 "PS List Chain3"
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
                    P1();
                end;
            }
        }
    }

    local procedure P1()
    begin
        P2();
    end;

    local procedure P2()
    begin
        P3();
    end;

    local procedure P3()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51900 "PS List Chain5"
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
                    P1();
                end;
            }
        }
    }

    local procedure P1()
    begin
        P2();
    end;

    local procedure P2()
    begin
        P3();
    end;

    local procedure P3()
    begin
        P4();
    end;

    local procedure P4()
    begin
        P5();
    end;

    local procedure P5()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51901 "PS List TwoValidates"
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
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51902 "PS List TwoValidatesChain"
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
                    P1();
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }

    local procedure P1()
    begin
        P2();
    end;

    local procedure P2()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51903 "PS List AssignBefore"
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
                    Rec.Mode := 1;
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51904 "PS List AssignAfter"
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
                    Rec.Mode := 1;
                end;
            }
        }
    }
}

page 51905 "PS List TwoAssign"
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
                    Rec.Mode := 1;
                    Rec.Mode := 2;
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51906 "PS List Recursive"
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
                    P1();
                end;
            }
        }
    }

    local procedure P1()
    begin
        Rec.Validate(Code, 'X');
        P1();
    end;
}

page 51907 "PS List OpenGroup4"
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
        Rec.FilterGroup(4);
        Rec.SetRange(Flag, true);
        Rec.FilterGroup(0);
    end;
}

page 51908 "PS List OpenGroupMinus1"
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
        Rec.FilterGroup(-1);
        Rec.SetRange(Flag, true);
        Rec.FilterGroup(0);
    end;
}

page 51909 "PS List OpenGroupNotClosed"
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
        Rec.FilterGroup(2);
        Rec.SetRange(Flag, true);
    end;
}

page 51910 "PS List OpenGroupReversed"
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
        Rec.FilterGroup(0);
        Rec.SetRange(Flag, true);
        Rec.FilterGroup(2);
    end;
}

page 51911 "PS List OpenSetRangeKeyField"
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
        Rec.FilterGroup(2);
        Rec.SetRange(Id, 1);
        Rec.FilterGroup(0);
    end;
}

page 51912 "PS List OpenSetRangeOneArg"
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
        Rec.FilterGroup(2);
        Rec.SetRange(Flag);
        Rec.FilterGroup(0);
    end;
}

page 51913 "PS List OpenSetRangeThreeArgs"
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
        Rec.FilterGroup(2);
        Rec.SetRange(Flag, true, true);
        Rec.FilterGroup(0);
    end;
}

page 51914 "PS List OpenSetRangeNoGroup"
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
        Rec.SetRange(Flag, true);
    end;
}

page 51915 "PS List OpenFlagGroups"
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
        Rec.FilterGroup(2);
        Rec.SetRange(Flag, true);
        Rec.FilterGroup(0);
    end;
}

codeunit 51853 "PS Test"
{
    Subtype = Test;

    local procedure Seed()
    var
        R: Record "PS Row";
    begin
        R.DeleteAll();
        R.Flag := true;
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

    [Test]
    procedure Card_OpenEdit_TwoValidatesInBody()
    var
        P: TestPage "PS Card TwoValidates";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_TwoValidatesOverChain()
    var
        P: TestPage "PS Card TwoValidatesChain";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_AssignAfterValidate()
    var
        P: TestPage "PS Card AssignAfter";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_TwoAssignments()
    var
        P: TestPage "PS Card TwoAssign";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_RecursiveChain()
    var
        P: TestPage "PS Card Recursive";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_TwoValidatesInBody()
    var
        P: TestPage "PS List TwoValidates";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_TwoValidatesOverChain()
    var
        P: TestPage "PS List TwoValidatesChain";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_AssignAfterValidate()
    var
        P: TestPage "PS List AssignAfter";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_TwoAssignments()
    var
        P: TestPage "PS List TwoAssign";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_RecursiveChain()
    var
        P: TestPage "PS List Recursive";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenView_GoToKey_OnOpenPageGroup4()
    var
        P: TestPage "PS Card OpenGroup4";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenView_GoToKey_OnOpenPageGroupMinus1()
    var
        P: TestPage "PS Card OpenGroupMinus1";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenView_GoToKey_OnOpenPageGroupNotClosed()
    var
        P: TestPage "PS Card OpenGroupNotClosed";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenView_GoToKey_OnOpenPageGroupReversed()
    var
        P: TestPage "PS Card OpenGroupReversed";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenView_GoToKey_OnOpenPageSetRangeKeyField()
    var
        P: TestPage "PS Card OpenSetRangeKeyField";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenView_GoToKey_OnOpenPageSetRangeOneArg()
    var
        P: TestPage "PS Card OpenSetRangeOneArg";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenView_GoToKey_OnOpenPageSetRangeThreeArgs()
    var
        P: TestPage "PS Card OpenSetRangeThreeArgs";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenView_GoToKey_OnOpenPageSetRangeNoGroup()
    var
        P: TestPage "PS Card OpenSetRangeNoGroup";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenView_GoToKey_OnOpenPageFlagGroups()
    var
        P: TestPage "PS Card OpenFlagGroups";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenView_GoToKey_OnOpenPageGroup4()
    var
        P: TestPage "PS List OpenGroup4";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenView_GoToKey_OnOpenPageGroupMinus1()
    var
        P: TestPage "PS List OpenGroupMinus1";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenView_GoToKey_OnOpenPageGroupNotClosed()
    var
        P: TestPage "PS List OpenGroupNotClosed";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenView_GoToKey_OnOpenPageGroupReversed()
    var
        P: TestPage "PS List OpenGroupReversed";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenView_GoToKey_OnOpenPageSetRangeKeyField()
    var
        P: TestPage "PS List OpenSetRangeKeyField";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenView_GoToKey_OnOpenPageSetRangeOneArg()
    var
        P: TestPage "PS List OpenSetRangeOneArg";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenView_GoToKey_OnOpenPageSetRangeThreeArgs()
    var
        P: TestPage "PS List OpenSetRangeThreeArgs";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenView_GoToKey_OnOpenPageSetRangeNoGroup()
    var
        P: TestPage "PS List OpenSetRangeNoGroup";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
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
        R.Flag := true;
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

    [Test]
    procedure Card_OpenEdit_Chain1()
    var
        P: TestPage "PS Card Chain1";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_Chain2()
    var
        P: TestPage "PS Card Chain2";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_Chain3()
    var
        P: TestPage "PS Card Chain3";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_Chain5()
    var
        P: TestPage "PS Card Chain5";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_AssignBeforeValidate()
    var
        P: TestPage "PS Card AssignBefore";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_Chain1()
    var
        P: TestPage "PS List Chain1";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_Chain2()
    var
        P: TestPage "PS List Chain2";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_Chain3()
    var
        P: TestPage "PS List Chain3";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_Chain5()
    var
        P: TestPage "PS List Chain5";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_AssignBeforeValidate()
    var
        P: TestPage "PS List AssignBefore";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenView_GoToKey_OnOpenPageFlagGroups()
    var
        P: TestPage "PS List OpenFlagGroups";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;
}
