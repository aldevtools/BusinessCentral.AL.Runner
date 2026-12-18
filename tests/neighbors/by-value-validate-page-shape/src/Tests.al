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
        field(7; Cnt; Integer) { }
        field(8; Calc; Integer) { FieldClass = FlowField; CalcFormula = count("PS Row"); }
        field(9; Fil; Integer) { FieldClass = FlowFilter; }
        field(10; Qty; Integer)
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
        field(11; Note; Text[30])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
        field(12; Flag2; Boolean) { }
        field(15; Amt; Decimal) { }
        field(16; Dt; Date) { }
        field(17; Kind; Enum "PS Kind") { }
        field(18; KeyCode; Code[10])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
        field(13; Pic; Blob) { }
        field(14; Code2; Code[10])
        {
            trigger OnValidate()
            begin
                Check(xRec);
            end;
        }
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
        key(ByCnt; Cnt) { }
        key(ByKeyCode; KeyCode) { }
        key(ByFlag2; Flag2) { }
    }

    procedure Check(Row: Record "PS Row")
    begin
        if Row.GetFilters() <> '' then
            Error('filtered');
    end;
}

tableextension 51855 "PS Row Ext" extends "PS Row"
{
    fields
    {
        field(51855; ExtInt; Integer) { }
        field(51856; ExtFlag; Boolean) { }
        field(51857; ExtCode; Code[10])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
    }
}

enum 51858 "PS Kind"
{
    Extensible = true;
    value(0; A) { }
    value(1; B) { }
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

page 51916 "PS List AssignFlag"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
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

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Flag, true);
        Rec.FilterGroup(0);
    end;
}

page 51917 "PS Card AssignTrap"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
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

page 51918 "PS List AssignKey"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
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
                    Rec.Cnt := 1;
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

page 51919 "PS List AssignExt"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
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
                    Rec.ExtInt := 1;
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

page 51920 "PS List OpenKeyBool"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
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

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Flag2, true);
        Rec.FilterGroup(0);
    end;
}

page 51921 "PS List OpenExtBool"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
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

    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(ExtFlag, true);
        Rec.FilterGroup(0);
    end;
}

page 51922 "PS List AssignNoFilter"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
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

page 51923 "PS List FilterNoAssign"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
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

page 51924 "PS Card AssignTrapKey"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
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
                    Rec.Cnt := 1;
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51925 "PS Card NoAssignTrap"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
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

page 51926 "PS List OpenFilterEdit"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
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

page 51927 "PS Card InvokeTwice"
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

page 51928 "PS Card TwoActions"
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
            action(ValidateCode2)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51929 "PS Card BoundMode"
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
                field(Mode; Rec.Mode) { }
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

page 51930 "PS Card BoundNote"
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
                field(Note; Rec.Note) { }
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

page 51931 "PS Card BoundCnt"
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
                field(Cnt; Rec.Cnt) { }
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

page 51932 "PS Card BoundFlowField"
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
                field(Calc; Rec.Calc) { }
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

page 51933 "PS Card BoundFlowFilter"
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
                field(Fil; Rec.Fil) { }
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

page 51934 "PS Card BoundBlob"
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
                field(Pic; Rec.Pic) { }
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

page 51935 "PS Card BoundExt"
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
                field(ExtInt; Rec.ExtInt) { }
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

page 51936 "PS Card XrecField"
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
                    Rec.Validate(Code2, 'X');
                end;
            }
        }
    }
}

page 51937 "PS Card DelayedFalse"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    DelayedInsert = false;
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

page 51938 "PS Card DelayedTrue"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    DelayedInsert = true;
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

page 51939 "PS Card ValidateText"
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
                    Rec.Validate(Note, 'X');
                end;
            }
        }
    }
}

page 51940 "PS Card ValidateInt"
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
                    Rec.Validate(Qty, 5);
                end;
            }
        }
    }
}

page 51941 "PS Card ValidateExt"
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
                    Rec.Validate(ExtCode, 'X');
                end;
            }
        }
    }
}

page 51942 "PS List InvokeTwice"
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

page 51943 "PS List TwoActions"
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
            action(ValidateCode2)
            {
                trigger OnAction()
                begin
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51944 "PS List BoundMode"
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
                field(Mode; Rec.Mode) { }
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

page 51945 "PS List BoundNote"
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
                field(Note; Rec.Note) { }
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

page 51946 "PS List BoundCnt"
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
                field(Cnt; Rec.Cnt) { }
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

page 51947 "PS List BoundFlowField"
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
                field(Calc; Rec.Calc) { }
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

page 51948 "PS List BoundFlowFilter"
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
                field(Fil; Rec.Fil) { }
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

page 51949 "PS List BoundBlob"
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
                field(Pic; Rec.Pic) { }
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

page 51950 "PS List BoundExt"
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
                field(ExtInt; Rec.ExtInt) { }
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

page 51951 "PS List XrecField"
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
                    Rec.Validate(Code2, 'X');
                end;
            }
        }
    }
}

page 51952 "PS List DelayedFalse"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    DelayedInsert = false;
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

page 51953 "PS List DelayedTrue"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    DelayedInsert = true;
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

page 51954 "PS List ValidateText"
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
                    Rec.Validate(Note, 'X');
                end;
            }
        }
    }
}

page 51955 "PS List ValidateInt"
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
                    Rec.Validate(Qty, 5);
                end;
            }
        }
    }
}

page 51956 "PS List ValidateExt"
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
                    Rec.Validate(ExtCode, 'X');
                end;
            }
        }
    }
}

table 51859 "PS Code Row"
{
    fields
    {
        field(1; Code; Code[10])
        {
            trigger OnValidate()
            begin
                CheckCode(Rec);
            end;
        }
        field(2; Name; Text[20]) { }
    }
    keys { key(PK; Code) { Clustered = true; } }

    procedure CheckCode(Row: Record "PS Code Row")
    begin
        if Row.GetFilters() <> '' then
            Error('filtered');
    end;
}

page 51995 "PS Code Card"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Code Row";
    layout { area(Content) { group(General) { field(Name; Rec.Name) { } } } }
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

page 51957 "PS Card ChainTry"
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

    [TryFunction]
    local procedure P1()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51958 "PS Card ChainTryDeep"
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

    [TryFunction]
    local procedure P2()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51959 "PS Card ValidateKeyCode"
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
                    Rec.Validate(KeyCode, 'X');
                end;
            }
        }
    }
}

page 51960 "PS Card ValidateY"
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
                    Rec.Validate(Code, 'Y');
                end;
            }
        }
    }
}

page 51961 "PS Card BoundBoolean"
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
                field(Flag; Rec.Flag) { }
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

page 51962 "PS Card BoundCode"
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
                field(Code; Rec.Code) { }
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

page 51963 "PS Card BoundDecimal"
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
                field(Amt; Rec.Amt) { }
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

page 51964 "PS Card BoundOption"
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
                field(Status; Rec.Status) { }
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

page 51965 "PS Card BoundDate"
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
                field(Dt; Rec.Dt) { }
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

page 51966 "PS Card BoundEnum"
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
                field(Kind; Rec.Kind) { }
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

page 51967 "PS List ChainTry"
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

    [TryFunction]
    local procedure P1()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51968 "PS List ChainTryDeep"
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

    [TryFunction]
    local procedure P2()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51969 "PS List ValidateKeyCode"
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
                    Rec.Validate(KeyCode, 'X');
                end;
            }
        }
    }
}

page 51970 "PS List ValidateY"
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
                    Rec.Validate(Code, 'Y');
                end;
            }
        }
    }
}

page 51971 "PS List BoundBoolean"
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
                field(Flag; Rec.Flag) { }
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

page 51972 "PS List BoundCode"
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
                field(Code; Rec.Code) { }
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

page 51973 "PS List BoundDecimal"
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
                field(Amt; Rec.Amt) { }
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

page 51974 "PS List BoundOption"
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
                field(Status; Rec.Status) { }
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

page 51975 "PS List BoundDate"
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
                field(Dt; Rec.Dt) { }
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

page 51976 "PS List BoundEnum"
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
                field(Kind; Rec.Kind) { }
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

page 51977 "PS Card AssignZero"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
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
                    Rec.Mode := 0;
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51978 "PS Card AssignTwo"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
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
                    Rec.Mode := 2;
                    Rec.Validate(Code, 'X');
                end;
            }
        }
    }
}

page 51979 "PS Card TrapY"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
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
                    Rec.Validate(Code, 'Y');
                end;
            }
        }
    }
}

page 51996 "PS Card TempRec"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            group(General) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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

page 51997 "PS List TempRec"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    SourceTableTemporary = true;
    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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

codeunit 51992 "PS Proc Host"
{
    procedure Run(var Row: Record "PS Row")
    begin
        Row.Validate(Code, 'X');
    end;
}

page 51980 "PS Card ProcParams"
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
            group(General) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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
                    P1(1);
                end;
            }
        }
    }
    local procedure P1(N: Integer)
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51981 "PS List ProcParams"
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
            repeater(Rows) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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
                    P1(1);
                end;
            }
        }
    }
    local procedure P1(N: Integer)
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51982 "PS Card ProcLocals"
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
            group(General) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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
    var
        N: Integer;
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51983 "PS List ProcLocals"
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
            repeater(Rows) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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
    var
        N: Integer;
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51984 "PS Card ProcNamedReturn"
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
            group(General) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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
    local procedure P1() R: Integer
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51985 "PS List ProcNamedReturn"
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
            repeater(Rows) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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
    local procedure P1() R: Integer
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51986 "PS Card ProcUnnamedReturn"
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
            group(General) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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
    local procedure P1(): Integer
    begin
        Rec.Validate(Code, 'X');
        exit(0);
    end;
}

page 51987 "PS List ProcUnnamedReturn"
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
            repeater(Rows) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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
    local procedure P1(): Integer
    begin
        Rec.Validate(Code, 'X');
        exit(0);
    end;
}

page 51988 "PS Card ProcPublic"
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
            group(General) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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
    procedure P1()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51989 "PS List ProcPublic"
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
            repeater(Rows) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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
    procedure P1()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 51990 "PS Card ProcOtherObject"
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
            group(General) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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
                    Host.Run(Rec);
                end;
            }
        }
    }
    var
        Host: Codeunit "PS Proc Host";
}

page 51991 "PS List ProcOtherObject"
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
            repeater(Rows) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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
                    Host.Run(Rec);
                end;
            }
        }
    }
    var
        Host: Codeunit "PS Proc Host";
}

page 52000 "PS List GoToKeyMissedChain1"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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

page 52001 "PS List TrapMissedChain1"
{
    PageType = List;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    layout
    {
        area(Content)
        {
            repeater(Rows) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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

page 52002 "PS Card SpreadAssignThenCall"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    layout
    {
        area(Content)
        {
            group(General) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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

page 52003 "PS Card SpreadCallThenValidate"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    layout
    {
        area(Content)
        {
            group(General) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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
        Rec.Mode := 1;
    end;
}

page 52004 "PS Card SpreadForwardAssign"
{
    PageType = Card;
    ApplicationArea = All;
    UsageCategory = None;
    SourceTable = "PS Row";
    layout
    {
        area(Content)
        {
            group(General) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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
        Rec.Mode := 1;
        P2();
    end;

    local procedure P2()
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 52005 "PS Card EmptyProcBefore"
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
            group(General) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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

    end;
}

page 52006 "PS Card ProcUnnamedNoExit"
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
            group(General) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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

    local procedure P1(): Integer
    begin
        Rec.Validate(Code, 'X');
    end;
}

page 52007 "PS List ProcUnnamedNoExit"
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
            repeater(Rows) { field(Id; Rec.Id) { } field(Name; Rec.Name) { } }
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

    local procedure P1(): Integer
    begin
        Rec.Validate(Code, 'X');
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
    procedure Card_OpenEdit_AssignBeforeValidate()
    var
        P: TestPage "PS Card AssignBefore";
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
    procedure List_OpenEdit_AssignBeforeValidate()
    var
        P: TestPage "PS List AssignBefore";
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
    procedure List_OpenEdit_OpenFilterOtherRoute()
    var
        P: TestPage "PS List OpenFilterEdit";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_BoundMode()
    var
        P: TestPage "PS Card BoundMode";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_BoundNote()
    var
        P: TestPage "PS Card BoundNote";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_BoundCnt()
    var
        P: TestPage "PS Card BoundCnt";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_BoundFlowField()
    var
        P: TestPage "PS Card BoundFlowField";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_BoundFlowFilter()
    var
        P: TestPage "PS Card BoundFlowFilter";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_BoundBlob()
    var
        P: TestPage "PS Card BoundBlob";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_BoundExtensionField()
    var
        P: TestPage "PS Card BoundExt";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ValidateXrecField()
    var
        P: TestPage "PS Card XrecField";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_DelayedInsertTrue()
    var
        P: TestPage "PS Card DelayedTrue";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ValidateText()
    var
        P: TestPage "PS Card ValidateText";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ValidateInteger()
    var
        P: TestPage "PS Card ValidateInt";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ValidateExtensionField()
    var
        P: TestPage "PS Card ValidateExt";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_BoundMode()
    var
        P: TestPage "PS List BoundMode";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_BoundNote()
    var
        P: TestPage "PS List BoundNote";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_BoundCnt()
    var
        P: TestPage "PS List BoundCnt";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_BoundFlowField()
    var
        P: TestPage "PS List BoundFlowField";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_BoundFlowFilter()
    var
        P: TestPage "PS List BoundFlowFilter";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_BoundBlob()
    var
        P: TestPage "PS List BoundBlob";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_BoundExtensionField()
    var
        P: TestPage "PS List BoundExt";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ValidateXrecField()
    var
        P: TestPage "PS List XrecField";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_DelayedInsertTrue()
    var
        P: TestPage "PS List DelayedTrue";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ValidateText()
    var
        P: TestPage "PS List ValidateText";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ValidateInteger()
    var
        P: TestPage "PS List ValidateInt";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ValidateExtensionField()
    var
        P: TestPage "PS List ValidateExt";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ChainTryFunction()
    var
        P: TestPage "PS Card ChainTry";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ChainTryFunctionDeep()
    var
        P: TestPage "PS Card ChainTryDeep";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ValidateKeyCode()
    var
        P: TestPage "PS Card ValidateKeyCode";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ValidateValueY()
    var
        P: TestPage "PS Card ValidateY";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_BoundBoolean()
    var
        P: TestPage "PS Card BoundBoolean";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_BoundCode()
    var
        P: TestPage "PS Card BoundCode";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_BoundDecimal()
    var
        P: TestPage "PS Card BoundDecimal";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_BoundOption()
    var
        P: TestPage "PS Card BoundOption";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_BoundDate()
    var
        P: TestPage "PS Card BoundDate";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_BoundEnum()
    var
        P: TestPage "PS Card BoundEnum";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ChainTryFunction()
    var
        P: TestPage "PS List ChainTry";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ChainTryFunctionDeep()
    var
        P: TestPage "PS List ChainTryDeep";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ValidateKeyCode()
    var
        P: TestPage "PS List ValidateKeyCode";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ValidateValueY()
    var
        P: TestPage "PS List ValidateY";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_BoundBoolean()
    var
        P: TestPage "PS List BoundBoolean";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_BoundCode()
    var
        P: TestPage "PS List BoundCode";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_BoundDecimal()
    var
        P: TestPage "PS List BoundDecimal";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_BoundOption()
    var
        P: TestPage "PS List BoundOption";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_BoundDate()
    var
        P: TestPage "PS List BoundDate";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_BoundEnum()
    var
        P: TestPage "PS List BoundEnum";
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

    [Test]
    procedure List_OpenView_GoToKey_AssignKeyField()
    var
        P: TestPage "PS List AssignKey";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenView_GoToKey_AssignExtensionField()
    var
        P: TestPage "PS List AssignExt";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenView_GoToKey_OpenFilterKeyBoolean()
    var
        P: TestPage "PS List OpenKeyBool";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenView_GoToKey_OpenFilterExtensionBoolean()
    var
        P: TestPage "PS List OpenExtBool";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenView_GoToKey_AssignWithoutFilter()
    var
        P: TestPage "PS List AssignNoFilter";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenView_GoToKey_FilterWithoutAssign()
    var
        P: TestPage "PS List FilterNoAssign";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_TrappedRun_AssignKeyField()
    var
        P: TestPage "PS Card AssignTrapKey";
        Row: Record "PS Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Open);
        P.Trap();
        Page.Run(Page::"PS Card AssignTrapKey", Row);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_TrappedRun_NoAssign()
    var
        P: TestPage "PS Card NoAssignTrap";
        Row: Record "PS Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Open);
        P.Trap();
        Page.Run(Page::"PS Card NoAssignTrap", Row);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_TrappedRun_AssignZero()
    var
        P: TestPage "PS Card AssignZero";
        Row: Record "PS Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Open);
        P.Trap();
        Page.Run(Page::"PS Card AssignZero", Row);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_TrappedRun_AssignTwo()
    var
        P: TestPage "PS Card AssignTwo";
        Row: Record "PS Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Open);
        P.Trap();
        Page.Run(Page::"PS Card AssignTwo", Row);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_TrappedRun_ValidateValueY()
    var
        P: TestPage "PS Card TrapY";
        Row: Record "PS Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Open);
        P.Trap();
        Page.Run(Page::"PS Card TrapY", Row);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_InvokeTwice()
    var
        P: TestPage "PS Card InvokeTwice";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_TwoActions()
    var
        P: TestPage "PS Card TwoActions";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
        P.ValidateCode2.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_InvokeTwice()
    var
        P: TestPage "PS List InvokeTwice";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_TwoActions()
    var
        P: TestPage "PS List TwoActions";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
        P.ValidateCode2.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ValidateCodeInPrimaryKey()
    var
        P: TestPage "PS Code Card";
        R: Record "PS Code Row";
    begin
        R.DeleteAll();
        R.Code := 'A';
        R.Name := 'A';
        R.Insert();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    // Runs on main and on head: no Validate statement, so the app compares one test on every version.
    [Test]
    procedure Seed_NoValidate()
    begin
        Seed();
    end;

    // A page whose Rec is temporary has no row of the cells: it keeps main's answer.
    [Test]
    procedure Card_OpenEdit_TemporaryRec()
    var
        P: TestPage "PS Card TempRec";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_TemporaryRec()
    var
        P: TestPage "PS List TempRec";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    // A page procedure the cells' pages do not have (a parameter, a local, a return value, public, another object): main's answer.

    [Test]
    procedure Card_OpenEdit_ProcParams()
    var
        P: TestPage "PS Card ProcParams";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ProcParams()
    var
        P: TestPage "PS List ProcParams";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ProcLocals()
    var
        P: TestPage "PS Card ProcLocals";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ProcLocals()
    var
        P: TestPage "PS List ProcLocals";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ProcNamedReturn()
    var
        P: TestPage "PS Card ProcNamedReturn";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ProcNamedReturn()
    var
        P: TestPage "PS List ProcNamedReturn";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ProcUnnamedReturn()
    var
        P: TestPage "PS Card ProcUnnamedReturn";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ProcUnnamedReturn()
    var
        P: TestPage "PS List ProcUnnamedReturn";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ProcPublic()
    var
        P: TestPage "PS Card ProcPublic";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ProcPublic()
    var
        P: TestPage "PS List ProcPublic";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ProcOtherObject()
    var
        P: TestPage "PS Card ProcOtherObject";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ProcOtherObject()
    var
        P: TestPage "PS List ProcOtherObject";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    // Rows the cells have no procedure twin of, statements spread over routines, an unread return value: main's answer.

    [TryFunction]
    local procedure TryInvokeOpenMissed(var P: TestPage "PS List GoToKeyMissedChain1")
    begin
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_GoToKeyMissed_Chain1()
    var
        P: TestPage "PS List GoToKeyMissedChain1";
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey(99);
        if not TryInvokeOpenMissed(P) then
            Error(GetLastErrorText());
    end;

    [TryFunction]
    local procedure TryInvokeTrapMissed(var P: TestPage "PS List TrapMissedChain1")
    begin
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_TrappedRun_GoToKeyMissed_Chain1()
    var
        P: TestPage "PS List TrapMissedChain1";
        Row: Record "PS Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Open);
        P.Trap();
        Page.Run(Page::"PS List TrapMissedChain1", Row);
        P.GoToKey(99);
        if not TryInvokeTrapMissed(P) then
            Error(GetLastErrorText());
    end;

    [Test]
    procedure Card_TrappedRun_SpreadAssignThenCall()
    var
        P: TestPage "PS Card SpreadAssignThenCall";
        Row: Record "PS Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Open);
        P.Trap();
        Page.Run(Page::"PS Card SpreadAssignThenCall", Row);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_TrappedRun_SpreadCallThenValidate()
    var
        P: TestPage "PS Card SpreadCallThenValidate";
        Row: Record "PS Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Open);
        P.Trap();
        Page.Run(Page::"PS Card SpreadCallThenValidate", Row);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_TrappedRun_SpreadForwardAssign()
    var
        P: TestPage "PS Card SpreadForwardAssign";
        Row: Record "PS Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Open);
        P.Trap();
        Page.Run(Page::"PS Card SpreadForwardAssign", Row);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_EmptyProcBefore()
    var
        P: TestPage "PS Card EmptyProcBefore";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_OpenEdit_ProcUnnamedReturnNoExit()
    var
        P: TestPage "PS Card ProcUnnamedNoExit";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_ProcUnnamedReturnNoExit()
    var
        P: TestPage "PS List ProcUnnamedNoExit";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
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
    procedure Card_OpenEdit_DelayedInsertFalse()
    var
        P: TestPage "PS Card DelayedFalse";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenEdit_DelayedInsertFalse()
    var
        P: TestPage "PS List DelayedFalse";
    begin
        Seed();
        P.OpenEdit();
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure List_OpenView_GoToKey_AssignFlagGroups()
    var
        P: TestPage "PS List AssignFlag";
    begin
        Seed();
        P.OpenView();
        P.GoToKey(2);
        P.ValidateCode.Invoke();
    end;

    [Test]
    procedure Card_TrappedRun_Assign()
    var
        P: TestPage "PS Card AssignTrap";
        Row: Record "PS Row";
    begin
        Seed();
        Row.SetRange(Status, Row.Status::Open);
        P.Trap();
        Page.Run(Page::"PS Card AssignTrap", Row);
        P.ValidateCode.Invoke();
    end;
}
