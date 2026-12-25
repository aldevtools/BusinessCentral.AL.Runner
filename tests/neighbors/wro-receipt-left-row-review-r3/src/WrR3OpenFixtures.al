// Fixtures of WrR3OpenTests.al (al-runner issue 6924): one Card, ListPlus and Document page over a temporary record, with a repeater
// (Rep) and without (Plain), with SourceTableTemporary and without (NT: the test hands the page a temporary record). local object:
// each page shape is what its cells measure.

codeunit 50120 "LT WR3 Open Cfg"
{
    SingleInstance = true;
    var
        Mode: Text;
        PageFilter: Text;
        PagePos: Text;

    procedure Set(NewMode: Text; NewPageFilter: Text; NewPagePos: Text)
    begin
        Mode := NewMode;
        PageFilter := NewPageFilter;
        PagePos := NewPagePos;
    end;

    procedure GetMode(): Text
    begin
        exit(Mode);
    end;

    procedure GetPageFilter(): Text
    begin
        exit(PageFilter);
    end;

    procedure GetPagePos(): Text
    begin
        exit(PagePos);
    end;
}

page 50120 "LT WR3 O Card Rep"
{
    PageType = Card;
    SourceTable = "LT WR2 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin Body(); end; }
            }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SeeAction) { ApplicationArea = All; trigger OnAction() begin Log.Add('S'); end; }
        }
    }

    trigger OnOpenPage()
    begin
        case Cfg.GetPageFilter() of
            'doc':
                Rec.SetRange("Document No.", 'P2');
            'line':
                Rec.SetFilter("Line No.", '>=20000');
        end;
        case Cfg.GetPagePos() of
            'first':
                if Rec.FindFirst() then;
            'last':
                if Rec.FindLast() then;
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT WR2 Log";
        Cfg: Codeunit "LT WR3 Open Cfg";
        OrderNo: Code[20];

    procedure SetLinesToDisplay(var TempLine: Record "LT WR2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;

    local procedure Body()
    begin
        Log.Add('[' + Rec.Tag);
        case Cfg.GetMode() of
            'delcur', 'noupd-delcur':
                Rec.Delete();
            'clear':
                Rec.Reset();
        end;
        if not Cfg.GetMode().StartsWith('noupd-') then
            CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;
}

page 50121 "LT WR3 O Card Plain"
{
    PageType = Card;
    SourceTable = "LT WR2 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin Body(); end; }
            }
            group(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SeeAction) { ApplicationArea = All; trigger OnAction() begin Log.Add('S'); end; }
        }
    }

    trigger OnOpenPage()
    begin
        case Cfg.GetPageFilter() of
            'doc':
                Rec.SetRange("Document No.", 'P2');
            'line':
                Rec.SetFilter("Line No.", '>=20000');
        end;
        case Cfg.GetPagePos() of
            'first':
                if Rec.FindFirst() then;
            'last':
                if Rec.FindLast() then;
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT WR2 Log";
        Cfg: Codeunit "LT WR3 Open Cfg";
        OrderNo: Code[20];

    procedure SetLinesToDisplay(var TempLine: Record "LT WR2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;

    local procedure Body()
    begin
        Log.Add('[' + Rec.Tag);
        case Cfg.GetMode() of
            'delcur', 'noupd-delcur':
                Rec.Delete();
            'clear':
                Rec.Reset();
        end;
        if not Cfg.GetMode().StartsWith('noupd-') then
            CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;
}

page 50122 "LT WR3 O LPlus Rep"
{
    PageType = ListPlus;
    SourceTable = "LT WR2 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin Body(); end; }
            }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SeeAction) { ApplicationArea = All; trigger OnAction() begin Log.Add('S'); end; }
        }
    }

    trigger OnOpenPage()
    begin
        case Cfg.GetPageFilter() of
            'doc':
                Rec.SetRange("Document No.", 'P2');
            'line':
                Rec.SetFilter("Line No.", '>=20000');
        end;
        case Cfg.GetPagePos() of
            'first':
                if Rec.FindFirst() then;
            'last':
                if Rec.FindLast() then;
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT WR2 Log";
        Cfg: Codeunit "LT WR3 Open Cfg";
        OrderNo: Code[20];

    procedure SetLinesToDisplay(var TempLine: Record "LT WR2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;

    local procedure Body()
    begin
        Log.Add('[' + Rec.Tag);
        case Cfg.GetMode() of
            'delcur', 'noupd-delcur':
                Rec.Delete();
            'clear':
                Rec.Reset();
        end;
        if not Cfg.GetMode().StartsWith('noupd-') then
            CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;
}

page 50123 "LT WR3 O LPlus Plain"
{
    PageType = ListPlus;
    SourceTable = "LT WR2 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin Body(); end; }
            }
            group(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SeeAction) { ApplicationArea = All; trigger OnAction() begin Log.Add('S'); end; }
        }
    }

    trigger OnOpenPage()
    begin
        case Cfg.GetPageFilter() of
            'doc':
                Rec.SetRange("Document No.", 'P2');
            'line':
                Rec.SetFilter("Line No.", '>=20000');
        end;
        case Cfg.GetPagePos() of
            'first':
                if Rec.FindFirst() then;
            'last':
                if Rec.FindLast() then;
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT WR2 Log";
        Cfg: Codeunit "LT WR3 Open Cfg";
        OrderNo: Code[20];

    procedure SetLinesToDisplay(var TempLine: Record "LT WR2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;

    local procedure Body()
    begin
        Log.Add('[' + Rec.Tag);
        case Cfg.GetMode() of
            'delcur', 'noupd-delcur':
                Rec.Delete();
            'clear':
                Rec.Reset();
        end;
        if not Cfg.GetMode().StartsWith('noupd-') then
            CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;
}

page 50124 "LT WR3 O Card Rep NT"
{
    PageType = Card;
    SourceTable = "LT WR2 Line";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin Body(); end; }
            }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SeeAction) { ApplicationArea = All; trigger OnAction() begin Log.Add('S'); end; }
        }
    }

    trigger OnOpenPage()
    begin
        case Cfg.GetPageFilter() of
            'doc':
                Rec.SetRange("Document No.", 'P2');
            'line':
                Rec.SetFilter("Line No.", '>=20000');
        end;
        case Cfg.GetPagePos() of
            'first':
                if Rec.FindFirst() then;
            'last':
                if Rec.FindLast() then;
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT WR2 Log";
        Cfg: Codeunit "LT WR3 Open Cfg";
        OrderNo: Code[20];

    procedure SetLinesToDisplay(var TempLine: Record "LT WR2 Line" temporary)
    begin
        Rec.Copy(TempLine);
    end;

    local procedure Body()
    begin
        Log.Add('[' + Rec.Tag);
        case Cfg.GetMode() of
            'delcur', 'noupd-delcur':
                Rec.Delete();
            'clear':
                Rec.Reset();
        end;
        if not Cfg.GetMode().StartsWith('noupd-') then
            CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;
}

page 50125 "LT WR3 O LPlus Rep NT"
{
    PageType = ListPlus;
    SourceTable = "LT WR2 Line";
    ApplicationArea = All;
    UsageCategory = None;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin Body(); end; }
            }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SeeAction) { ApplicationArea = All; trigger OnAction() begin Log.Add('S'); end; }
        }
    }

    trigger OnOpenPage()
    begin
        case Cfg.GetPageFilter() of
            'doc':
                Rec.SetRange("Document No.", 'P2');
            'line':
                Rec.SetFilter("Line No.", '>=20000');
        end;
        case Cfg.GetPagePos() of
            'first':
                if Rec.FindFirst() then;
            'last':
                if Rec.FindLast() then;
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT WR2 Log";
        Cfg: Codeunit "LT WR3 Open Cfg";
        OrderNo: Code[20];

    procedure SetLinesToDisplay(var TempLine: Record "LT WR2 Line" temporary)
    begin
        Rec.Copy(TempLine);
    end;

    local procedure Body()
    begin
        Log.Add('[' + Rec.Tag);
        case Cfg.GetMode() of
            'delcur', 'noupd-delcur':
                Rec.Delete();
            'clear':
                Rec.Reset();
        end;
        if not Cfg.GetMode().StartsWith('noupd-') then
            CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;
}

page 50126 "LT WR3 O Doc Rep"
{
    PageType = Document;
    SourceTable = "LT WR2 Line";
    ApplicationArea = All;
    UsageCategory = None;
    SourceTableTemporary = true;
    InsertAllowed = false;
    DeleteAllowed = false;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(OrderNoFld; OrderNo) { ApplicationArea = All; trigger OnValidate() begin Body(); end; }
            }
            repeater(Lines)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; Editable = false; }
                field("Document No."; Rec."Document No.") { ApplicationArea = All; Editable = false; }
                field("Line No."; Rec."Line No.") { ApplicationArea = All; Editable = false; }
            }
        }
    }
    actions
    {
        area(Processing)
        {
            action(SeeAction) { ApplicationArea = All; trigger OnAction() begin Log.Add('S'); end; }
        }
    }

    trigger OnOpenPage()
    begin
        case Cfg.GetPageFilter() of
            'doc':
                Rec.SetRange("Document No.", 'P2');
            'line':
                Rec.SetFilter("Line No.", '>=20000');
        end;
        case Cfg.GetPagePos() of
            'first':
                if Rec.FindFirst() then;
            'last':
                if Rec.FindLast() then;
        end;
    end;

    trigger OnAfterGetRecord()
    begin
        Log.Add(Rec.Tag);
    end;

    var
        Log: Codeunit "LT WR2 Log";
        Cfg: Codeunit "LT WR3 Open Cfg";
        OrderNo: Code[20];

    procedure SetLinesToDisplay(var TempLine: Record "LT WR2 Line" temporary)
    begin
        Rec.Copy(TempLine, true);
    end;

    local procedure Body()
    begin
        Log.Add('[' + Rec.Tag);
        case Cfg.GetMode() of
            'delcur', 'noupd-delcur':
                Rec.Delete();
            'clear':
                Rec.Reset();
        end;
        if not Cfg.GetMode().StartsWith('noupd-') then
            CurrPage.Update(false);
        Log.Add(']' + Rec.Tag);
    end;
}
