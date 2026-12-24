// Neighbors of the host-set order reset (review round 2 of 668f204ffe): probe PR 2516 measured a reset that stays whatever the
// OnOpenPage does for a ListPart without an extension under Seq descending alone; on each shape below the host's order comes
// back after the OnOpenPage, unless that wrote a key or direction of its own. The body of the CardPart and primary-key-descending
// FindFirst shapes starts in the reset order (probe PR 2186, S(No.,Yes)); what BC shows after its FindFirst is unmeasured, so
// the open is main's.

page 70989 "NB534R13 Card Part"
{
    PageType = CardPart;
    SourceTable = "NB534N Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 7 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Seq := No;
            Rec.Insert();
        end;
        Rec.FindFirst();
        Walker.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    procedure Prepare()
    begin
        Rec.SetCurrentKey(Seq);
        Rec.Ascending(false);
    end;

    var
        Walker: Codeunit "NB534N Walker";
}

page 70990 "NB534R13 Card Host"
{
    PageType = ListPlus;
    SourceTable = "NB534N Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R13 Card Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Prepare();
    end;
}

page 70991 "NB534R13 Pk Part"
{
    PageType = ListPart;
    SourceTable = "NB534N Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 7 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Seq := No;
            Rec.Insert();
        end;
        Rec.FindFirst();
        Walker.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    procedure Prepare()
    begin
        Rec.Ascending(false);
    end;

    var
        Walker: Codeunit "NB534N Walker";
}

page 70992 "NB534R13 Pk Host"
{
    PageType = ListPlus;
    SourceTable = "NB534N Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R13 Pk Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Prepare();
    end;
}

page 70993 "NB534R13 Extended Part"
{
    PageType = ListPart;
    SourceTable = "NB534N Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 7 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Seq := No;
            Rec.Insert();
        end;
        Rec.FindFirst();
        Walker.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    procedure Prepare()
    begin
        Rec.SetCurrentKey(Seq);
        Rec.Ascending(false);
    end;

    var
        Walker: Codeunit "NB534N Walker";
}

page 70994 "NB534R13 Extended Host"
{
    PageType = ListPlus;
    SourceTable = "NB534N Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R13 Extended Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Prepare();
    end;
}

pageextension 70989 "NB534R13 Extended Part Ext" extends "NB534R13 Extended Part"
{
    actions
    {
        addlast(Processing)
        {
            action(Nothing)
            {
                ApplicationArea = All;
            }
        }
    }
}

page 70904 "NB534R13 Restore Card Part"
{
    PageType = CardPart;
    SourceTable = "NB534N Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 7 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Seq := No;
            Rec.Insert();
        end;
        Rec.SetCurrentKey("No.");
        Rec.Ascending(true);
        Rec.Get(1);
        Walker.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    procedure Prepare()
    begin
        Rec.SetCurrentKey(Seq);
        Rec.Ascending(false);
    end;

    var
        Walker: Codeunit "NB534N Walker";
}

page 70905 "NB534R13 Restore Card Host"
{
    PageType = ListPlus;
    SourceTable = "NB534N Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R13 Restore Card Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Prepare();
    end;
}

page 70906 "NB534R13 Restore Read Part"
{
    PageType = ListPart;
    SourceTable = "NB534N Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 7 downto 1 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Seq := No;
            Rec.Insert();
        end;
        Rec.SetCurrentKey("No.");
        Rec.Ascending(true);
        Walker.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    procedure Prepare()
    begin
        Rec.Ascending(false);
    end;

    var
        Walker: Codeunit "NB534N Walker";
}

page 70907 "NB534R13 Restore Read Host"
{
    PageType = ListPlus;
    SourceTable = "NB534N Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R13 Restore Read Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Prepare();
    end;
}

page 70908 "NB534R13 View Part"
{
    PageType = ListPart;
    SourceTable = "NB534N Seq Row";
    SourceTableTemporary = true;
    SourceTableView = sorting("No.") order(ascending);
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 1 to 7 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Seq := No;
            Rec.Insert();
        end;
        Rec.Get(1);
        Walker.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    procedure Prepare()
    begin
        Rec.SetCurrentKey(Seq);
        Rec.Ascending(false);
    end;

    var
        Walker: Codeunit "NB534N Walker";
}

page 70909 "NB534R13 View Host"
{
    PageType = ListPlus;
    SourceTable = "NB534N Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R13 View Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Prepare();
    end;
}

page 70917 "NB534R13 Marked Card Part"
{
    PageType = CardPart;
    SourceTable = "NB534N Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 7 downto 1 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Seq := No;
            Rec.Insert();
            if No in [2, 4] then
                Rec.Mark(true);
        end;
        Rec.MarkedOnly(true);
        Walker.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    procedure Prepare()
    begin
        Rec.SetCurrentKey(Seq);
        Rec.Ascending(false);
    end;

    var
        Walker: Codeunit "NB534N Walker";
}

page 70918 "NB534R13 Marked Card Host"
{
    PageType = ListPlus;
    SourceTable = "NB534N Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R13 Marked Card Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Prepare();
    end;
}

page 70919 "NB534R13 Marked Pk Part"
{
    PageType = ListPart;
    SourceTable = "NB534N Seq Row";
    SourceTableTemporary = true;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
            }
        }
    }

    trigger OnOpenPage()
    var
        No: Integer;
    begin
        for No := 7 downto 1 do begin
            Rec.Init();
            Rec."No." := No;
            Rec.Seq := No;
            Rec.Insert();
            if No in [2, 4] then
                Rec.Mark(true);
        end;
        Rec.MarkedOnly(true);
        Walker.Add('O' + Format(Rec."No."));
    end;

    trigger OnAfterGetRecord()
    begin
        Walker.Add('P' + Format(Rec."No."));
    end;

    procedure Prepare()
    begin
        Rec.Ascending(false);
    end;

    var
        Walker: Codeunit "NB534N Walker";
}

page 70924 "NB534R13 Marked Pk Host"
{
    PageType = ListPlus;
    SourceTable = "NB534N Host Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Code; Rec.Code) { ApplicationArea = All; }
            part(Lines; "NB534R13 Marked Pk Part") { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    begin
        CurrPage.Lines.Page.Prepare();
    end;
}

codeunit 70989 "NB534R13 Order Tests"
{
    Subtype = Test;

    var
        Observer: Codeunit "Probe Observer";
        Walker: Codeunit "NB534N Walker";

    local procedure Initialize()
    var
        HostRow: Record "NB534N Host Row";
    begin
        HostRow.DeleteAll();
        HostRow.Code := 'A';
        HostRow.Insert();
        Walker.Take();
    end;

    local procedure Cleanup()
    var
        HostRow: Record "NB534N Host Row";
    begin
        HostRow.DeleteAll();
    end;

    [Test]
    procedure CardPart_HostSeqDesc_FindFirst()
    var
        Host: TestPage "NB534R13 Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '7|O1;P7;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure ListPart_HostPkDesc_FindFirst()
    var
        Host: TestPage "NB534R13 Pk Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '7|O1;P7;P6;P5;P4;P3;P2;P1;P7;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure ExtendedListPart_HostSeqDesc_FindFirst()
    var
        Host: TestPage "NB534R13 Extended Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '7|O7;P7;P6;P5;P4;P3;P2;P1;P7;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure CardPart_RestoresKey_GetRow1()
    var
        Host: TestPage "NB534R13 Restore Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '1|O1;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure ListPart_HostPkDesc_RestoresKey_NoRead()
    var
        Host: TestPage "NB534R13 Restore Read Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '1|O1;P1;P2;P3;P4;P5;P6;P7;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure ViewListPart_HostSeqDesc_GetRow1()
    var
        Host: TestPage "NB534R13 View Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '1|O1;P1;P2;P3;P4;P5;P6;P7;P1;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure CardPart_HostSeqDesc_MarkedOnly()
    var
        Host: TestPage "NB534R13 Marked Card Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '4|O1;P4;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;

    [Test]
    procedure ListPart_HostPkDesc_MarkedOnly()
    var
        Host: TestPage "NB534R13 Marked Pk Host";
    begin
        Initialize();
        Host.OpenEdit();
        Host.Close();
        Walker.Take();
        Host.OpenEdit();
        Observer.Observe('open', Host.Lines."No.".Value() + '|' + Walker.Take());
        Host.Close();
        Observer.Observe('close', Walker.Take());
        Cleanup();
        Observer.Expect('open', '4|O1;P4;P2;P4;');
        Observer.Expect('close', '');
        Observer.Verify();
    end;
}
