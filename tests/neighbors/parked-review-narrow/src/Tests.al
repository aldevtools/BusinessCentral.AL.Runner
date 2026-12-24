table 50780 "NHL Line"
{
    fields { field(1; "No."; Code[10]) { } field(2; Head; Code[10]) { } field(3; Quantity; Decimal) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

table 50781 "NHL Head"
{
    fields { field(1; "No."; Code[10]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

page 50780 "NHL Lines"
{
    PageType = ListPart;
    SourceTable = "NHL Line";
    layout { area(Content) { repeater(Rows) { field(Quantity; Rec.Quantity) { } field(Note; NoteText) { } } } }
    var NoteText: Text[30];
}

page 50781 "NHL Line Card"
{
    PageType = CardPart;
    SourceTable = "NHL Line";
    layout { area(Content) { field(Quantity; Rec.Quantity) { } field(Note; NoteText) { } } }
    var NoteText: Text[30];
}

page 50782 "NHL Card"
{
    PageType = Card;
    SourceTable = "NHL Head";
    layout
    {
        area(Content)
        {
            group(Off)
            {
                Editable = false;
                part(Const1; "NHL Lines") { SubPageLink = Head = const('H1'); }
                part(View1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = sorting("No."); }
                part(CardView1; "NHL Line Card") { SubPageLink = Head = field("No."); SubPageView = sorting("No."); }
                part(EnTrue; "NHL Lines") { SubPageLink = Head = field("No."); Enabled = true; }
                part(ConstEdTrue; "NHL Lines") { SubPageLink = Head = const('H1'); Editable = true; }
                part(CardConst; "NHL Line Card") { SubPageLink = Head = const('H1'); }
                part(CardEnTrue; "NHL Line Card") { SubPageLink = Head = field("No."); Enabled = true; }
            }
            group(En)
            {
                Enabled = false;
                part(Const2; "NHL Lines") { SubPageLink = Head = const('H1'); }
                part(View2; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = sorting("No."); }
                part(CardView2; "NHL Line Card") { SubPageLink = Head = field("No."); SubPageView = sorting("No."); }
                part(EdTrue; "NHL Lines") { SubPageLink = Head = field("No."); Editable = true; }
                part(ConstEnTrue; "NHL Lines") { SubPageLink = Head = const('H1'); Enabled = true; }
            }
        }
    }
}

page 50783 "NHL Doc"
{
    PageType = Document;
    SourceTable = "NHL Head";
    layout
    {
        area(Content)
        {
            group(Off)
            {
                Editable = false;
                part(Const1; "NHL Lines") { SubPageLink = Head = const('H1'); }
                part(View1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = sorting("No."); }
            }
        }
    }
}

page 50784 "NHL NoSrc"
{
    PageType = Card;
    layout
    {
        area(Content)
        {
            group(Off)
            {
                Editable = false;
                part(Const1; "NHL Lines") { SubPageLink = Head = const('H1'); }
                part(Expr1; "NHL Lines") { Editable = Flag; }
                part(CardConst; "NHL Line Card") { SubPageLink = Head = const('H1'); }
                part(ExprLinked; "NHL Lines") { SubPageLink = Head = const('H1'); Editable = Flag; }
                part(Both; "NHL Lines") { Editable = Flag; Enabled = true; }
            }
            group(En)
            {
                Enabled = false;
                part(Const2; "NHL Lines") { SubPageLink = Head = const('H1'); }
            }
        }
    }
    trigger OnOpenPage() begin Flag := true; end;
    var Flag: Boolean;
}

page 50785 "NHL EdF Card"
{
    PageType = Card;
    Editable = false;
    layout
    {
        area(Content)
        {
            part(Lines; "NHL Lines") {  }
            part(CardP; "NHL Line Card") {  }
            part(LinesTrue; "NHL Lines") { Editable = true; }
            part(CardTrue; "NHL Line Card") { Editable = true; }
            part(Const; "NHL Lines") { SubPageLink = Head = const('H1'); }
            part(LinesEn; "NHL Lines") { Enabled = true; }
        }
    }
}

page 50786 "NHL EdF Doc"
{
    PageType = Document;
    Editable = false;
    layout
    {
        area(Content)
        {
            part(Lines; "NHL Lines") {  }
            part(CardP; "NHL Line Card") {  }
            part(LinesTrue; "NHL Lines") { Editable = true; }
            part(CardTrue; "NHL Line Card") { Editable = true; }
            part(Const; "NHL Lines") { SubPageLink = Head = const('H1'); }
            part(LinesEn; "NHL Lines") { Enabled = true; }
        }
    }
}

page 50787 "NHL EdF Plus"
{
    PageType = ListPlus;
    Editable = false;
    layout
    {
        area(Content)
        {
            part(Lines; "NHL Lines") {  }
            part(CardP; "NHL Line Card") {  }
            part(LinesTrue; "NHL Lines") { Editable = true; }
            part(CardTrue; "NHL Line Card") { Editable = true; }
            part(Const; "NHL Lines") { SubPageLink = Head = const('H1'); }
            part(LinesEn; "NHL Lines") { Enabled = true; }
        }
    }
}

page 50788 "NHL EdF Locked"
{
    PageType = Card;
    Editable = false;
    layout
    {
        area(Content)
        {
            part(Lines; "NHL Lines") {  }
        }
    }
    trigger OnOpenPage() begin CurrPage.Editable(false); end;
}

page 50789 "NHL EdF Src"
{
    PageType = Card;
    SourceTable = "NHL Head";
    Editable = false;
    layout
    {
        area(Content)
        {
            part(Lines; "NHL Lines") {  }
        }
    }
}

// Parts a page extension adds: no cell measures them, main's answer stays.
page 50791 "NHL Ext Card"
{
    PageType = Card;
    SourceTable = "NHL Head";
    layout { area(Content) { group(Off) { Editable = false; field(No; Rec."No.") { } } } }
}

pageextension 50792 "NHL Ext Card Parts" extends "NHL Ext Card"
{
    layout { addlast(Off) { part(Added; "NHL Lines") { SubPageLink = Head = const('H1'); } } }
}

page 50793 "NHL EdF Ext"
{
    PageType = Card;
    Editable = false;
    layout { area(Content) { group(G) { } } }
}

pageextension 50794 "NHL EdF Ext Parts" extends "NHL EdF Ext"
{
    layout { addlast(Content) { part(Added; "NHL Lines") { } } }
}

// A host locked by CurrPage.Editable(false): no cell has a group over these links there.
page 50795 "NHL Locked Group"
{
    PageType = Card;
    SourceTable = "NHL Head";
    layout { area(Content) { group(Off) { Editable = false; part(Const1; "NHL Lines") { SubPageLink = Head = const('H1'); } } } }
    trigger OnOpenPage() begin CurrPage.Editable(false); end;
}

// Served beyond the cells: a `where(..)` view on a ListPart, and a false group that is an expression or an outer group.
page 50796 "NHL Forms"
{
    PageType = Card;
    SourceTable = "NHL Head";
    layout
    {
        area(Content)
        {
            group(Off)
            {
                Editable = false;
                part(ViewWhere; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(<> 99)); }
                group(Inner) { Editable = true; part(Nested; "NHL Lines") { SubPageLink = Head = const('H1'); } }
            }
            group(Expr) { Editable = Flag; part(ExprGroup; "NHL Lines") { SubPageLink = Head = const('H1'); } }
        }
    }
    var Flag: Boolean;
}

// Editable ListPlus without a source table, opened for view: the ListPart behind `Editable = true` is measured, the
// CardPart behind it is not.
page 50797 "NHL Ctl Plus"
{
    PageType = ListPlus;
    layout
    {
        area(Content)
        {
            part(LinesTrue; "NHL Lines") { Editable = true; }
            part(CardTrue; "NHL Line Card") { Editable = true; }
        }
    }
}

// A read-only host Card over the routes and host calls of issue 11094, and next to them ones no cell has.
page 50798 "NHL Ro Part"
{
    PageType = ListPart;
    SourceTable = "NHL Line";
    InsertAllowed = false;
    DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) { field(Note; NoteText) { } } } }
    var NoteText: Text[30];
}

page 50799 "NHL Ro Card"
{
    PageType = Card;
    SourceTable = "NHL Head";
    Editable = false;
    layout { area(Content) { field("No."; Rec."No.") { } part(Lines; "NHL Ro Part") { SubPageLink = Head = field("No."); } } }
    actions { area(Processing) { action(Noop) { trigger OnAction() begin end; } } }
}

page 50800 "NHL Ns Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(UEd; "NHL Line Card") { Editable = true; }
            part(UEn; "NHL Line Card") { Enabled = true; }
            part(CEd; "NHL Line Card") { SubPageLink = Head = const('H1'); Editable = true; }
            part(CNo; "NHL Line Card") { SubPageLink = Head = const('ZZ'); Enabled = true; }
        }
    }
}

page 50801 "NHL Ns Doc"
{
    PageType = Document;

    layout
    {
        area(Content)
        {
            part(UEd; "NHL Line Card") { Editable = true; }
            part(UEn; "NHL Line Card") { Enabled = true; }
            part(CEd; "NHL Line Card") { SubPageLink = Head = const('H1'); Editable = true; }
            part(CNo; "NHL Line Card") { SubPageLink = Head = const('ZZ'); Enabled = true; }
        }
    }
}

page 50802 "NHL Ns Plus"
{
    PageType = ListPlus;

    layout
    {
        area(Content)
        {
            part(UEd; "NHL Line Card") { Editable = true; }
            part(UEn; "NHL Line Card") { Enabled = true; }
            part(CEd; "NHL Line Card") { SubPageLink = Head = const('H1'); Editable = true; }
            part(CNo; "NHL Line Card") { SubPageLink = Head = const('ZZ'); Enabled = true; }
        }
    }
}

page 50803 "NHL Flt Card"
{
    PageType = Card;
    SourceTable = "NHL Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            part(FltCardP; "NHL Line Card") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
            part(FltLines; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
        }
    }
}

page 50804 "NHL Route Doc"
{
    PageType = Document;
    SourceTable = "NHL Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            group(Off)
            {
                Editable = false;
                part(FltLines; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
            }
            part(CEd; "NHL Line Card") { SubPageLink = Head = const('ZZ'); Editable = true; }
            group(OffSorted)
            {
                Editable = false;
                part(SortedFlt; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = sorting("No.") where(Quantity = filter(1 .. 10)); }
            }
        }
    }
}

page 50808 "NHL Off Enabled Part"
{
    PageType = Card;
    SourceTable = "NHL Head";

    layout
    {
        area(Content)
        {
            group(Off)
            {
                Editable = false;
                part(Lines; "NHL Lines") { SubPageLink = Head = field("No."); Enabled = Flag; }
            }
        }
    }

    var
        Flag: Boolean;
}

page 50809 "NHL Cross Card"
{
    PageType = Card;
    SourceTable = "NHL Head";
    layout
    {
        area(Content)
        {
            group(G) { Editable = false;
                part(FieldPlain; "NHL Lines") { SubPageLink = Head = field("No."); }
                part(Served; "NHL Lines") { SubPageLink = Head = const('H1'); }
                part(Unlinked; "NHL Lines") { }
                part(ConstCrossed; "NHL Lines") { SubPageLink = Head = const('H1'); Enabled = true; }
                part(ViewEn; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = sorting("No."); Enabled = true; }
            }
        }
    }
}

page 50810 "NHL Cross Doc"
{
    PageType = Document;
    SourceTable = "NHL Head";
    layout
    {
        area(Content)
        {
            group(G) { Editable = false;
                part(Served; "NHL Lines") { SubPageLink = Head = const('H1'); }
                part(Expr; "NHL Lines") { SubPageLink = Head = field("No."); Enabled = Flag; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        Flag := true;
    end;

    var
        Flag: Boolean;
}

page 50811 "NHL Cross Off Card"
{
    PageType = Card;
    Editable = false;
    layout
    {
        area(Content)
        {
            part(ConstTrue; "NHL Lines") { SubPageLink = Head = const('H1'); Editable = true; }
            part(CardEn; "NHL Line Card") { Enabled = true; }
        }
    }
}

page 50812 "NHL Cross Off Plus"
{
    PageType = ListPlus;
    Editable = false;
    layout
    {
        area(Content)
        {
            part(Lines; "NHL Lines") { }
        }
    }
}

page 50805 "NHL Group Forms"
{
    PageType = Card;
    SourceTable = "NHL Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            group(ByExpr)
            {
                Editable = Flag;
                part(Expr1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                part(Expr0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
            }
            group(Outer)
            {
                Editable = false;
                group(Inner)
                {
                    Editable = true;
                    part(Nest1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                    part(Nest0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
                }
            }
            group(EnByExpr)
            {
                Enabled = Flag;
                part(EnExpr1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                part(EnExpr0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
            }
            group(EnOuter)
            {
                Enabled = false;
                group(EnInner)
                {
                    Enabled = true;
                    part(EnNest1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                    part(EnNest0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
                }
            }
        }
    }

    var
        Flag: Boolean;
}

page 50806 "NHL Group Forms Doc"
{
    PageType = Document;
    SourceTable = "NHL Head";

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { }
            group(ByExpr)
            {
                Editable = Flag;
                part(Expr1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                part(Expr0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
            }
            group(Outer)
            {
                Editable = false;
                group(Inner)
                {
                    Editable = true;
                    part(Nest1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                    part(Nest0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
                }
            }
            group(EnByExpr)
            {
                Enabled = Flag;
                part(EnExpr1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                part(EnExpr0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
            }
            group(EnOuter)
            {
                Enabled = false;
                group(EnInner)
                {
                    Enabled = true;
                    part(EnNest1; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(1 .. 10)); }
                    part(EnNest0; "NHL Lines") { SubPageLink = Head = field("No."); SubPageView = where(Quantity = filter(> 50)); }
                }
            }
        }
    }

    var
        Flag: Boolean;
}

page 50807 "NHL Ctl Card"
{
    PageType = Card;

    layout
    {
        area(Content)
        {
            part(LinesEn; "NHL Lines") { Enabled = true; }
        }
    }
}

page 50813 "NHL Cross Groups"
{
    PageType = Card;
    SourceTable = "NHL Head";

    layout
    {
        area(Content)
        {
            group(Lit)
            {
                Enabled = false;
                part(Served; "NHL Lines") { SubPageLink = Head = const('H1'); }
            }
            group(ByExpr)
            {
                Enabled = Flag;
                part(ExprConst; "NHL Lines") { SubPageLink = Head = const('H1'); }
            }
            group(Outer)
            {
                Enabled = false;
                group(Inner)
                {
                    Enabled = true;
                    part(NestConst; "NHL Lines") { SubPageLink = Head = const('H1'); }
                }
            }
            group(Off)
            {
                Enabled = false;
                part(FieldExpr; "NHL Lines") { SubPageLink = Head = field("No."); Enabled = On; }
            }
        }
    }

    trigger OnOpenPage()
    begin
        On := true;
    end;

    var
        Flag: Boolean;
        On: Boolean;
}

codeunit 50790 "NHL Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    [Test]
    procedure Keep_Cross_ConstCrossed()
    var
        TP: TestPage "NHL Cross Card";
    begin
        Init();
        TP.OpenEdit();
        if TP.Served.Quantity.Editable() then;
        if TP.ConstCrossed.Quantity.Editable() then
            Error('Keep_Cross_ConstCrossed: Yes');
    end;

    [Test]
    procedure Keep_Cross_ViewEnTrue()
    var
        TP: TestPage "NHL Cross Card";
    begin
        Init();
        TP.OpenEdit();
        if TP.Served.Quantity.Editable() then;
        if TP.ViewEn.Quantity.Editable() then
            Error('Keep_Cross_ViewEnTrue: Yes');
    end;

    [Test]
    procedure Keep_Cross_DocExpr()
    var
        TP: TestPage "NHL Cross Doc";
    begin
        Init();
        TP.OpenEdit();
        if TP.Served.Quantity.Editable() then;
        if TP.Expr.Quantity.Editable() then
            Error('Keep_Cross_DocExpr: Yes');
    end;



    [Test]
    procedure Keep_Cross_OffPlusNoRow()
    var
        TP: TestPage "NHL Cross Off Plus";
        Line: Record "NHL Line";
    begin
        Init();
        Line.DeleteAll();
        TP.OpenEdit();
        if TP.Lines.Quantity.Editable() then
            Error('Keep_Cross_OffPlusNoRow: Yes');
    end;

    [Test]
    procedure Keep_Cross_Unlinked()
    var
        TP: TestPage "NHL Cross Card";
    begin
        Init();
        TP.OpenEdit();
        if TP.Unlinked.Quantity.Editable() then
            Error('Keep_Cross_Unlinked: Yes');
    end;

    [Test]
    procedure Keep_NoSrc_ExprLinked()
    var
        TP: TestPage "NHL NoSrc";
    begin
        Init();
        TP.OpenEdit();
        if TP.Const1.Quantity.Editable() then;
        if Format(TP.ExprLinked.Note.Editable()) <> 'No' then
            Error('Keep_NoSrc_ExprLinked: got %1, want No', Format(TP.ExprLinked.Note.Editable()));
    end;

    [Test]
    procedure Keep_Off_CardEnTrue()
    var
        TP: TestPage "NHL Card";
    begin
        Init();
        TP.OpenEdit();
        if TP.Const1.Quantity.Editable() then;
        if Format(TP.CardEnTrue.Note.Editable()) <> 'No' then
            Error('Keep_Off_CardEnTrue: got %1, want No', Format(TP.CardEnTrue.Note.Editable()));
    end;

    [Test]
    procedure Keep_Cross_RunConst()
    var
        Card: Page "NHL Cross Card";
        TP: TestPage "NHL Cross Card";
    begin
        Init();
        TP.Trap();
        Card.Run();
        if TP.FieldPlain.Quantity.Editable() then;
        if TP.Served.Quantity.Editable() then
            Error('Keep_Cross_RunConst: Yes');
    end;

    [Test]
    procedure Served_Ro_ViewManyHostReads()
    var
        TP: TestPage "NHL Ro Card";
        I: Integer;
        Read: Text;
    begin
        Init();
        TP.OpenEdit();
        TP.View().Invoke();
        for I := 1 to 300 do
            Read := TP."No.".Value();
        if TP.Lines.Note.Editable() then
            Error('Served_Ro_ViewManyHostReads: Yes after %1', Read);
    end;

    [Test]
    procedure Keep_Cross_ExprGroup()
    var
        TP: TestPage "NHL Cross Groups";
    begin
        Init();
        TP.OpenView();
        if TP.Served.Quantity.Enabled() then;
        if TP.ExprConst.Quantity.Enabled() then
            Error('Keep_Cross_ExprGroup: Yes');
    end;

    [Test]
    procedure Keep_Cross_NestedGroup()
    var
        TP: TestPage "NHL Cross Groups";
    begin
        Init();
        TP.OpenView();
        if TP.Served.Quantity.Enabled() then;
        if TP.NestConst.Quantity.Enabled() then
            Error('Keep_Cross_NestedGroup: Yes');
    end;

    [Test]
    procedure Keep_Cross_FieldExprEnabled()
    var
        TP: TestPage "NHL Cross Groups";
    begin
        Init();
        TP.OpenView();
        if TP.Served.Quantity.Enabled() then;
        if TP.FieldExpr.Quantity.Enabled() then
            Error('Keep_Cross_FieldExprEnabled: Yes');
    end;

    [Test]
    procedure Keep_Ro_ViewCaption()
    var
        TP: TestPage "NHL Ro Card";
    begin
        Init();
        TP.OpenView();
        if TP.Lines.Quantity.Editable() then;
        if TP."No.".Caption() = '' then
            Error('no caption');
        if TP.Lines.Note.Editable() then
            Error('Keep_Ro_ViewCaption: Yes');
    end;

    local procedure Init()
    var
        Line: Record "NHL Line";
        Head: Record "NHL Head";
    begin
        Line.DeleteAll();
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Line."No." := 'L1';
        Line.Head := 'H1';
        Line.Quantity := 8;
        Line.Insert();
    end;
}
