// Neighbors of al-runner issue 10025: Rec of a ListPart that shows no row, when the part has a SourceTableView or a link outside
// the key. The _Served tests are cells of corpus PR 1844 (EmptyPartRecLinkView.al) and assert BC's value; the _KeepsMain and
// _Refused tests are shapes the probe does not measure and raise what they read, as main does.
table 50100 "NB EPV Head"
{
    fields
    {
        field(1; "No."; Code[20]) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

table 50101 "NB EPV Row"
{
    fields
    {
        field(1; "Item No."; Code[20]) { }
        field(2; Line; Integer) { }
        field(3; "Show Line"; Boolean) { }
        field(4; Kind; Code[20]) { }
        field(5; Status; Enum "NB EPV Status") { }
    }
    keys
    {
        key(PK; "Item No.", Line) { Clustered = true; }
    }
}

enum 50104 "NB EPV Status"
{
    value(0; Open) { }
    value(1; Closed) { }
}

table 50102 "NB EPV Entry"
{
    fields
    {
        field(1; "Entry No."; Integer) { }
        field(2; "Item No."; Code[20]) { }
        field(3; Kind; Code[20]) { }
    }
    keys
    {
        key(PK; "Entry No.") { Clustered = true; }
    }
}

codeunit 50103 "NB EPV Log"
{
    SingleInstance = true;

    var
        Line: Text;

    procedure Reset()
    begin
        Line := '';
    end;

    procedure Add(Text: Text)
    begin
        Line := Text;
    end;

    procedure Get(): Text
    begin
        exit(Line);
    end;
}

page 50110 "NB EPV Part View"
{
    PageType = ListPart;
    SourceTable = "NB EPV Row";
    SourceTableTemporary = true;
    SourceTableView = where("Show Line" = const(true));
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB EPV Log";
                begin
                    Log.Add('act=' + Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line", 0, 9) + '/' + Rec.Kind);
                end;
            }
        }
    }
}

page 50111 "NB EPV Part Plain"
{
    PageType = ListPart;
    SourceTable = "NB EPV Row";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB EPV Log";
                begin
                    Log.Add('act=' + Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line", 0, 9) + '/' + Rec.Kind);
                end;
            }
        }
    }
}

page 50112 "NB EPV Part KeyView"
{
    PageType = ListPart;
    SourceTable = "NB EPV Row";
    SourceTableTemporary = true;
    SourceTableView = where(Line = const(7));
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB EPV Log";
                begin
                    Log.Add('act=' + Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line", 0, 9) + '/' + Rec.Kind);
                end;
            }
        }
    }
}

page 50113 "NB EPV Part KeyRange"
{
    PageType = ListPart;
    SourceTable = "NB EPV Row";
    SourceTableTemporary = true;
    SourceTableView = where(Line = filter(1 .. 5));
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB EPV Log";
                begin
                    Log.Add('act=' + Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line", 0, 9) + '/' + Rec.Kind);
                end;
            }
        }
    }
}

page 50114 "NB EPV Part Sorted"
{
    PageType = ListPart;
    SourceTable = "NB EPV Row";
    SourceTableTemporary = true;
    SourceTableView = sorting(Line) order(descending);
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB EPV Log";
                begin
                    Log.Add('act=' + Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line", 0, 9) + '/' + Rec.Kind);
                end;
            }
        }
    }
}

page 50115 "NB EPV Part Entry"
{
    PageType = ListPart;
    SourceTable = "NB EPV Entry";
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(EntryCtl; Rec."Entry No.") { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB EPV Log";
                begin
                    Log.Add('act=' + Format(Rec."Entry No.") + '/' + Rec."Item No." + '/' + Rec.Kind);
                end;
            }
        }
    }
}

page 50116 "NB EPV Part ViewPop"
{
    PageType = ListPart;
    SourceTable = "NB EPV Row";
    SourceTableTemporary = true;
    SourceTableView = where("Show Line" = const(true));
    PopulateAllFields = true;
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB EPV Log";
                begin
                    Log.Add('act=' + Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line", 0, 9) + '/' + Rec.Kind);
                end;
            }
        }
    }
}

page 50117 "NB EPV Part ViewOwn"
{
    PageType = ListPart;
    SourceTable = "NB EPV Row";
    SourceTableTemporary = true;
    SourceTableView = where("Show Line" = const(true));
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB EPV Log";
                begin
                    Log.Add('act=' + Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line", 0, 9) + '/' + Rec.Kind);
                end;
            }
        }
    }
    trigger OnOpenPage()
    begin
        Rec.FilterGroup(2);
        Rec.SetRange(Kind, 'X');
        Rec.FilterGroup(0);
    end;

}

page 50118 "NB EPV Part ViewEnum"
{
    PageType = ListPart;
    SourceTable = "NB EPV Row";
    SourceTableTemporary = true;
    SourceTableView = where(Status = const(Closed));
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB EPV Log";
                begin
                    Log.Add('act=' + Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line", 0, 9) + '/' + Rec.Kind);
                end;
            }
        }
    }
}

page 50119 "NB EPV Part ViewNewRec"
{
    PageType = ListPart;
    SourceTable = "NB EPV Row";
    SourceTableTemporary = true;
    SourceTableView = where("Show Line" = const(true));
    InsertAllowed = false;
    DeleteAllowed = false;
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field(LineCtl; Rec.Line) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(ReadRec)
            {
                ApplicationArea = All;

                trigger OnAction()
                var
                    Log: Codeunit "NB EPV Log";
                begin
                    Log.Add('act=' + Rec."Item No." + '/' + Format(Rec.Line) + '/' + Format(Rec."Show Line", 0, 9) + '/' + Rec.Kind);
                end;
            }
        }
    }

    trigger OnNewRecord(BelowxRec: Boolean)
    begin
    end;
}

page 50120 "NB EPV Card Lines"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part View")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), "Show Line" = const(true);
            }
        }
    }
}

page 50121 "NB EPV Card View"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part View")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }
}

page 50122 "NB EPV Card NonKey"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), "Show Line" = const(true);
            }
        }
    }
}

page 50123 "NB EPV Card Kind"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), Kind = field("No.");
            }
        }
    }
}

page 50124 "NB EPV Card KeyView"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part KeyView")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }
}

page 50125 "NB EPV Card KeyRange"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part KeyRange")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }
}

page 50126 "NB EPV Card Sorted"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part Sorted")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }
}

page 50127 "NB EPV Card Entry"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part Entry")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }
}

page 50128 "NB EPV Document"
{
    PageType = Document;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part View")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), "Show Line" = const(true);
            }
        }
    }
}

page 50129 "NB EPV Card Key"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }
}

page 50130 "NB EPV Card SubView"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), "Show Line" = const(true);
                SubPageView = sorting(Line);
            }
        }
    }
}

page 50131 "NB EPV Card Range"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), Kind = filter('K1..K9');
            }
        }
    }
}

page 50132 "NB EPV Card Pop"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part ViewPop")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), "Show Line" = const(true);
            }
        }
    }
}

page 50133 "NB EPV Card Own"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part ViewOwn")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), "Show Line" = const(true);
            }
        }
    }
}

page 50134 "NB EPV ListPlus"
{
    PageType = ListPlus;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part View")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), "Show Line" = const(true);
            }
        }
    }
}

page 50139 "NB EPV Card Box"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
        }
        area(FactBoxes)
        {
            part(Box; "NB EPV Part KeyView")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
        }
    }
}

page 50142 "NB EPV Card KeyOther"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part KeyView")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), Line = const(3);
            }
        }
    }
}

page 50143 "NB EPV Card KeyRangeLink"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part KeyView")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), Line = filter(5 .. 9);
            }
        }
    }
}

page 50136 "NB EPV Card Enum"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part ViewEnum")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), "Show Line" = const(true);
            }
        }
    }
}

page 50137 "NB EPV Card NewRec"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part ViewNewRec")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), "Show Line" = const(true);
            }
        }
    }
}

page 50138 "NB EPV Card Provider"
{
    PageType = Card;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(First; "NB EPV Part Plain")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No.");
            }
            part(Box; "NB EPV Part View")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("Item No."), "Show Line" = const(true);
                Provider = First;
            }
        }
    }
}

page 50135 "NB EPV List"
{
    PageType = List;
    SourceTable = "NB EPV Head";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Heads)
            {
                field(NoCtl; Rec."No.") { ApplicationArea = All; }
            }
            part(Box; "NB EPV Part View")
            {
                ApplicationArea = All;
                SubPageLink = "Item No." = field("No."), "Show Line" = const(true);
            }
        }
    }
}

codeunit 50140 "NB EPV Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB EPV Log";

    local procedure Initialize()
    var
        Head: Record "NB EPV Head";
    begin
        Head.DeleteAll();
        Head."No." := 'A';
        Head.Insert();
        Head."No." := 'B';
        Head.Insert();
        Log.Reset();
    end;

    [Test]
    procedure ViewAndNonKeyConst_Served()
    var
        Host: TestPage "NB EPV Card Lines";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        if Log.Get() <> 'act=A/0/false/' then
            Error('expected <act=A/0/false/> got <%1>', Log.Get());
    end;

    [Test]
    procedure ViewOnly_Served()
    var
        Host: TestPage "NB EPV Card View";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        if Log.Get() <> 'act=A/0/false/' then
            Error('expected <act=A/0/false/> got <%1>', Log.Get());
    end;

    [Test]
    procedure NonKeyConst_Served()
    var
        Host: TestPage "NB EPV Card NonKey";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        if Log.Get() <> 'act=A/0/false/' then
            Error('expected <act=A/0/false/> got <%1>', Log.Get());
    end;

    [Test]
    procedure NonKeyField_Served()
    var
        Host: TestPage "NB EPV Card Kind";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        if Log.Get() <> 'act=A/0/false/' then
            Error('expected <act=A/0/false/> got <%1>', Log.Get());
    end;

    [Test]
    procedure KeyViewConst_Served()
    var
        Host: TestPage "NB EPV Card KeyView";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        if Log.Get() <> 'act=A/7/false/' then
            Error('expected <act=A/7/false/> got <%1>', Log.Get());
    end;

    [Test]
    procedure KeyViewRange_Served()
    var
        Host: TestPage "NB EPV Card KeyRange";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        if Log.Get() <> 'act=A/0/false/' then
            Error('expected <act=A/0/false/> got <%1>', Log.Get());
    end;

    [Test]
    procedure SortedView_Served()
    var
        Host: TestPage "NB EPV Card Sorted";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        if Log.Get() <> 'act=A/0/false/' then
            Error('expected <act=A/0/false/> got <%1>', Log.Get());
    end;

    [Test]
    procedure EveryLinkFieldOutsideKey_Served()
    var
        Host: TestPage "NB EPV Card Entry";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        if Log.Get() <> 'act=0//' then
            Error('expected <act=0//> got <%1>', Log.Get());
    end;

    [Test]
    procedure DocumentHost_Served()
    var
        Host: TestPage "NB EPV Document";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        if Log.Get() <> 'act=A/0/false/' then
            Error('expected <act=A/0/false/> got <%1>', Log.Get());
    end;

    [Test]
    procedure KeyLinkOnly_Unchanged()
    var
        Host: TestPage "NB EPV Card Key";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        if Log.Get() <> 'act=A/0/false/' then
            Error('expected <act=A/0/false/> got <%1>', Log.Get());
    end;

    [Test]
    procedure SubPageView_KeepsMain()
    var
        Host: TestPage "NB EPV Card SubView";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        Error(Log.Get());
    end;

    [Test]
    procedure NonKeyRangeLink_KeepsMain()
    var
        Host: TestPage "NB EPV Card Range";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        Error(Log.Get());
    end;

    [Test]
    procedure ViewWithPopulateAllFields_KeepsMain()
    var
        Host: TestPage "NB EPV Card Pop";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        Error(Log.Get());
    end;

    [Test]
    procedure ViewAndOwnFilterInGroup2_KeepsMain()
    var
        Host: TestPage "NB EPV Card Own";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        Error(Log.Get());
    end;

    [Test]
    procedure ListPlusHost_KeepsMain()
    var
        Host: TestPage "NB EPV ListPlus";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        Error(Log.Get());
    end;

    [Test]
    procedure FactBoxKeyView_Served()
    var
        Host: TestPage "NB EPV Card Box";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        if Log.Get() <> 'act=A/7/false/' then
            Error('expected <act=A/7/false/> got <%1>', Log.Get());
    end;

    [Test]
    procedure KeyViewAndOtherKeyLink_Served()
    var
        Host: TestPage "NB EPV Card KeyOther";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        if Log.Get() <> 'act=A/0/false/' then
            Error('expected <act=A/0/false/> got <%1>', Log.Get());
    end;

    [Test]
    procedure KeyViewAndKeyRangeLink_KeepsMain()
    var
        Host: TestPage "NB EPV Card KeyRangeLink";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        Error(Log.Get());
    end;

    [Test]
    procedure ViewEnumConst_KeepsMain()
    var
        Host: TestPage "NB EPV Card Enum";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        Error(Log.Get());
    end;

    [Test]
    procedure ViewWithOnNewRecord_KeepsMain()
    var
        Host: TestPage "NB EPV Card NewRec";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        Error(Log.Get());
    end;

    [Test]
    procedure Provider_KeepsMain()
    var
        Host: TestPage "NB EPV Card Provider";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        Error(Log.Get());
    end;

    [Test]
    procedure CardOpenEdit_ViewAndNonKeyConst_Served()
    var
        Host: TestPage "NB EPV Card Lines";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        if Log.Get() <> 'act=A/0/false/' then
            Error('expected <act=A/0/false/> got <%1>', Log.Get());
    end;

    [Test]
    procedure CardNext_ViewAndNonKeyConst_KeepsMain()
    var
        Host: TestPage "NB EPV Card Lines";
    begin
        Initialize();
        Host.OpenView();
        Host.Next();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        Error(Log.Get());
    end;
}

codeunit 50141 "NB EPV List Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NB EPV Log";

    local procedure Initialize()
    var
        Head: Record "NB EPV Head";
    begin
        Head.DeleteAll();
        Head."No." := 'A';
        Head.Insert();
        Head."No." := 'B';
        Head.Insert();
        Log.Reset();
    end;

    [Test]
    procedure ListHost_ViewAndNonKeyConst_Refused()
    var
        Host: TestPage "NB EPV List";
    begin
        Initialize();
        Host.OpenView();
        Host.Box.ReadRec.Invoke();
        Host.Close();
        Error(Log.Get());
    end;
}

