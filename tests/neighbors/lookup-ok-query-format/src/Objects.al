table 52200 "LT OC Row"
{
    fields
    {
        field(1; K; Integer) { }
        field(10; P; Option)
        {
            OptionMembers = Draft,Posted;
            OptionCaption = 'P Draft,P Posted';
        }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

table 52201 "NB Ml Row"
{
    fields
    {
        field(1; K; Integer) { }
        field(10; Q; Option)
        {
            OptionMembers = Draft,Posted;
            OptionCaptionML = ENU = 'Q one,Q two';
        }
    }
    keys
    {
        key(PK; K) { Clustered = true; }
    }
}

table 52202 "NB Head"
{
    fields
    {
        field(1; "No."; Code[10]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 52203 "NB Line"
{
    fields
    {
        field(1; HeadNo; Code[10]) { }
        field(2; LineNo; Integer) { }
        field(3; Amount; Integer) { }
        field(4; "Has Sub"; Boolean)
        {
            FieldClass = FlowField;
            CalcFormula = exist("NB Sub" where(HeadNo = field(HeadNo)));
        }
        field(5; "Sub Total"; Integer)
        {
            FieldClass = FlowField;
            CalcFormula = sum("NB Sub".Amount where(HeadNo = field(HeadNo)));
        }
    }
    keys
    {
        key(PK; HeadNo, LineNo) { Clustered = true; }
    }
}

table 52204 "NB Sub"
{
    fields
    {
        field(1; HeadNo; Code[10]) { }
        field(2; Amount; Integer) { }
    }
    keys
    {
        key(PK; HeadNo, Amount) { Clustered = true; }
    }
}

query 52200 "NB Table Filtered"
{
    elements
    {
        dataitem(Head; "NB Head")
        {
            column(No; "No.") { }
            dataitem(Line; "NB Line")
            {
                DataItemLink = HeadNo = Head."No.";
                DataItemTableFilter = Amount = filter(> 0);
                column(HasSub; "Has Sub") { }
                column(Lines)
                {
                    Method = Count;
                }
            }
        }
    }
}

query 52201 "NB Outer Join"
{
    elements
    {
        dataitem(Head; "NB Head")
        {
            column(No; "No.") { }
            dataitem(Line; "NB Line")
            {
                DataItemLink = HeadNo = Head."No.";
                DataItemTableFilter = Amount = filter(> 0);
                SqlJoinType = LeftOuterJoin;
                column(HasSub; "Has Sub") { }
                column(Lines)
                {
                    Method = Count;
                }
            }
        }
    }
}

query 52202 "NB Sum Flow"
{
    elements
    {
        dataitem(Head; "NB Head")
        {
            column(No; "No.") { }
            dataitem(Line; "NB Line")
            {
                DataItemLink = HeadNo = Head."No.";
                DataItemTableFilter = Amount = filter(> 0);
                column(SubTotal; "Sub Total") { }
                column(Lines)
                {
                    Method = Count;
                }
            }
        }
    }
}

codeunit 52201 "NB Close Log"
{
    SingleInstance = true;

    var
        Log: Text;

    procedure Clear()
    begin
        Log := '';
    end;

    procedure Add(Step: Text)
    begin
        Log += Step + ';';
    end;

    procedure Get(): Text
    begin
        exit(Log);
    end;
}

page 52200 "NB Lookup Ws"
{
    PageType = Worksheet;
    SourceTable = "NB Head";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("No."; Rec."No.") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(not AssignFalse);
        if LookupInOpen then
            CurrPage.LookupMode(true);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    var
        CloseLog: Codeunit "NB Close Log";
    begin
        CloseLog.Add('Q ' + Format(CloseAction));
        if RaisesAlways or (Raises and (CloseAction <> Action::LookupCancel)) then
            Error('NB close');
        exit(true);
    end;

    procedure SetRaises()
    begin
        Raises := true;
    end;

    procedure SetRaisesAlways()
    begin
        RaisesAlways := true;
    end;

    procedure SetAssignFalse(Value: Boolean)
    begin
        AssignFalse := Value;
    end;

    procedure SetLookupInOpen()
    begin
        LookupInOpen := true;
    end;

    var
        Raises: Boolean;
        RaisesAlways: Boolean;
        AssignFalse: Boolean;
        LookupInOpen: Boolean;
}

page 52202 "NB Lookup Card No Delete"
{
    PageType = Card;
    SourceTable = "NB Head";
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("No."; Rec."No.") { }
            }
        }
    }

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        if Raises then
            Error('NB close');
        exit(true);
    end;

    procedure SetRaises()
    begin
        Raises := true;
    end;

    var
        Raises: Boolean;
}

page 52201 "NB Lookup Sub Ws"
{
    PageType = Worksheet;
    SourceTable = "NB Head";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("No."; Rec."No.") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Editable(true);
    end;
}

page 52203 "NB Lookup Init Mode Ws"
{
    PageType = Worksheet;
    SourceTable = "NB Head";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("No."; Rec."No.") { }
            }
        }
    }

    trigger OnInit()
    begin
        CurrPage.LookupMode(true);
    end;

    trigger OnOpenPage()
    begin
        CurrPage.Editable(true);
    end;
}

page 52205 "NB Lookup Init Mode Ro Ws"
{
    PageType = Worksheet;
    SourceTable = "NB Head";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("No."; Rec."No.") { }
            }
        }
    }

    trigger OnInit()
    begin
        CurrPage.LookupMode(true);
    end;

    trigger OnOpenPage()
    begin
        CurrPage.Editable(false);
    end;
}

page 52204 "NB Lookup Mode Off Ws"
{
    PageType = Worksheet;
    SourceTable = "NB Head";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("No."; Rec."No.") { }
            }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.LookupMode(false);
        CurrPage.Editable(false);
    end;

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        if not Quiet then
            Error('NB close');
        exit(true);
    end;

    procedure SetQuiet()
    begin
        Quiet := true;
    end;

    var
        Quiet: Boolean;
}

codeunit 52202 "NB Close Subscriber"
{
    [EventSubscriber(ObjectType::Page, Page::"NB Lookup Sub Ws", 'OnQueryClosePageEvent', '', false, false)]
    local procedure RaiseOnClose(var Rec: Record "NB Head"; var AllowClose: Boolean)
    begin
        Error('NB subscriber');
    end;
}
